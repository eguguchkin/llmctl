# shellcheck shell=bash
# ── bench (stage 7): a client-side read-only benchmark over the ACTIVE engine ─
# The core owns the orchestration: flags → gates (.env, engine version, live
# health) → context (profile/model/fixture md5) → running the 4 scenarios by
# the runner (core/py/bench/bench_run.py, JSONL in a mktemp dir) →
# the adapter's extras hook → report render (bench_report.py) + a JSON
# snapshot (<combo>.json) → the matrix render (bench_matrix.py from the
# latest snapshots of ALL local combinations → bench/MATRIX.md) → writing
# bench/reports/ (the same engine-version-profile combination OVERWRITES the
# files; the run history is the lab's git, the machine does not commit). The
# bench raises/switches nothing: the only effects are HTTP requests, log
# reading by the adapter and the report file. The core knows no engine
# specifics (R6): the version — ENGINE_VERSION, the model — the
# engine_bench_model hook (none — cur_model), the metrics —
# engine_bench_extras. The run deadline — LCTL_BENCH_MAX_S (default 3600):
# the runner starts no new requests after the deadline, the report is written
# with an honest truncation mark.

# @type /^[\da-f]{32}$/ # the canonical md5 of the solo-scenario fixture
#   (core/tpl/bench/merge_sort_thinking_off.txt, 1:1); a mismatch
#   at run time — warn, measurement comparability is in question
BENCH_FIXTURE_MD5=253c7ac50857fe6d0e10fb0d2c5e35c0

# Purpose: the INT/TERM handler (the cmd_bench trap): kill the child
#   processes (the scenario python runners and their curl children), exit
#   with rc 130/143 — the report is NOT written (writing happens only by
#   passing the full render). The temp dir is cleaned by cmd_bench's EXIT
#   trap.
#
# Side effects: SIGTERM to the direct background jobs and to the processes
#   holding an fd in the measurements dir (a unique mktemp — no false
#   matches); terminates the process (exit), which runs the EXIT trap with
#   the cleanup.
#
# Limitations/assumptions: installed ONLY after $BENCH_RUNS is created.
#   While bash waits for a foreground child, the trap is postponed until
#   its death — on Ctrl-C the whole process group gets the signal (curl
#   dies immediately).
#
# @param 1: 'INT' | 'TERM'  # the signal name for the message
# @param 2: '130' | '143'   # the rc (128+signum)
# @returns integer          # does not return — exit
bench_abort() {
  local sig="$1" rc="$2" p fd pid
  trap - INT TERM
  for p in $(jobs -p 2>/dev/null); do pkill -TERM -P "$p" 2>/dev/null || true; done
  for fd in /proc/[0-9]*/fd/*; do
    case "$(readlink -f "$fd" 2>/dev/null)" in "$BENCH_RUNS"|"$BENCH_RUNS"/*) ;; *) continue ;; esac
    pid="${fd#/proc/}"; kill -TERM "${pid%%/*}" 2>/dev/null || true
  done
  printf 'bench: interrupted (%s) — the unfinished run is NOT saved\n' "$sig" >&2
  exit "$rc"
}

# Purpose: `lctl bench [--runs N] [--parallel N[,M…]] [--help]` — run the 4
#   scenarios (solo decode on the canon fixture with a warm-up, a short prose
#   request, an agent session of 15 turns + the follow-up cache, a parallel
#   load by the ladder) against the live server of the active engine and
#   write a markdown report.
#
# Side effects:
#   Gates (read-only): .env, curl GET $HEALTH_PATH + engine_health_ok,
#   the fixture md5sum, reading the canon (env_val), the adapter hooks.
#   Network: REAL generations by the runner (warm-up + measurements; the
#   LCTL_BENCH_MAX_S deadline), the adapter's extras hook (engine metrics —
#   adapter dialect, the core does not interpret them).
#   Files: the BENCH_RUNS mktemp dir (measurement JSONL + extras.json,
#   trap rm -rf EXIT); OVERWRITE of
#   bench/reports/<engine>-<version>-<profile>.md + the same-named .json
#   (the machine-readable snapshot) and of bench/MATRIX.md (the comparative
#   matrix of the latest local snapshots). INT/TERM — bench_abort:
#   a partial run is not saved.
#
# Limitations/assumptions: the stack is installed (.env) and healthy (the
#   gate has NO load waiting — waiting for the model is lctl start/up's
#   job); CONFIG is not touched; ENGINE_VERSION is valid (it goes into the
#   report file name); the fixture is read FROM THE REPO (no copies);
#   a deadline cut-off is not an interruption (the remaining scenarios are
#   skipped, the report is rendered with a mark); a failed run — warn + a
#   line with error, medians over the successful ones. Locals: runs — an
#   integer 1–20; par_list/par_nums — the parallelism N list; ts_iso — the
#   report date (env for bench_report determinism); truncated — '' | '1'
#   (the cut-off mark); model/prof/md5_real/report — the context and the
#   report path; fixture/deadline/runner/report_dir — internal paths and
#   the run deadline; v/body — the .env value and the /health body of the
#   gates.
#
# @param 1..N: string[] # flags: --runs <integer 1–20> (default 3) |
#   --parallel <N[,M…]> integers 1..8 (default "2,4") | --help
# @returns integer     # always 0 on return — refusals terminate the process via die
cmd_bench() {
  local runs=3 par_list="2,4" pn a
  while [ $# -gt 0 ]; do
    case "$1" in
      --runs)
        case "${2:-}" in ''|*[!0-9]*) die "bench --runs: an integer 1–20 (got '${2:-}')" ;; esac
        [ "$2" -ge 1 ] && [ "$2" -le 20 ] || die "bench --runs: an integer 1–20 (got '$2')"
        runs="$2"; shift 2 ;;
      --parallel)
        [ -n "${2:-}" ] || die "bench --parallel: integers 1..8 comma-separated (got '')"
        for pn in ${2//,/ }; do
          case "$pn" in ''|*[!0-9]*) die "bench --parallel: integers 1..8 comma-separated (got '$2')" ;; esac
          [ "$pn" -ge 1 ] && [ "$pn" -le 8 ] || die "bench --parallel: integers 1..8 comma-separated (got '$2')"
        done
        par_list="$2"; shift 2 ;;
      --help|-h)
        echo "usage: lctl bench [--runs N] [--parallel N[,M…]]"
        echo "  a benchmark of the live engine (read-only): solo decode on the canon"
        echo "  fixture (warm-up + $runs timed runs by default), prose, a 15-turn"
        echo "  session + follow-up, parallel load. Report: bench/reports/<engine>-<version>-<profile>.md"
        echo "  (+ a .json snapshot; the summary matrix of recent runs — bench/MATRIX.md)."
        echo "  Run deadline: LCTL_BENCH_MAX_S (s, default 3600)."
        return 0 ;;
      *) die "unknown bench flag: $1 (available: --runs --parallel --help)" ;;
    esac
  done

  [ -f "$STACK_DIR/.env" ] || die "stack not installed — run 'lctl start' first"
  local v
  v=$(env_val LCTL_PORT); [ -n "$v" ] && PORT="$v"
  v=$(env_val LCTL_BIND); [ -n "$v" ] && BIND="$v"
  case "$ENGINE_VERSION" in ''|*[!A-Za-z0-9._-]*) die "adapter $ENGINE: ENGINE_VERSION='${ENGINE_VERSION:-}' does not match ^[A-Za-z0-9._-]+$ (the build version goes into the bench report file name)" ;; esac   # fix:bench-version
  local body
  body=$(curl -fsS -m 5 "http://127.0.0.1:$PORT$HEALTH_PATH" 2>/dev/null) && printf '%s' "$body" | engine_health_ok 2>/dev/null || die "stack not up or the model is still loading — check 'lctl status'; bench runs against a live engine (waiting for the load is lctl start/up's job)"   # fix:bench-gate

  local fixture="$CORE_TPL/bench/merge_sort_thinking_off.txt"
  [ -f "$fixture" ] || die "bench fixture not found: $fixture (incomplete clone tree?)"
  local prof model md5_real
  prof=$(cur_profile)
  if declare -F engine_bench_model >/dev/null 2>&1; then model=$(engine_bench_model); else model=$(cur_model); fi   # fix:bench-model — no hook → the LCTL_MODEL canon (the core knows no name dialects)
  md5_real=$(md5sum "$fixture" | cut -d' ' -f1)
  [ "$md5_real" = "$BENCH_FIXTURE_MD5" ] || warn "fixture md5 $md5_real ≠ the reference $BENCH_FIXTURE_MD5 — cross-run comparability is in question (the fixture bytes changed)"   # fix:bench-md5

  BENCH_RUNS="$(mktemp -d "${TMPDIR:-/tmp}/lctl-bench.XXXXXX")"
  trap 'rm -rf "$BENCH_RUNS"' EXIT
  trap 'bench_abort INT 130' INT
  trap 'bench_abort TERM 143' TERM
  local deadline=$(( $(date +%s) + ${LCTL_BENCH_MAX_S:-3600} ))
  local runner="$CORE_PY/bench/bench_run.py" truncated=""
  local par_nums="${par_list//,/ }"
  log "bench: $ENGINE $ENGINE_VERSION | profile $prof | model $model | runs=$runs parallel=$par_list"

  python3 "$runner" solo "$PORT" "$model" "$runs" "$deadline" "$BENCH_RUNS/solo.jsonl" "$fixture"
  grep -q '"truncated":true' "$BENCH_RUNS/solo.jsonl" 2>/dev/null && truncated=1
  if [ -z "$truncated" ]; then
    python3 "$runner" prose "$PORT" "$model" "$runs" "$deadline" "$BENCH_RUNS/prose.jsonl"
    grep -q '"truncated":true' "$BENCH_RUNS/prose.jsonl" 2>/dev/null && truncated=1
  fi
  if [ -z "$truncated" ]; then
    python3 "$runner" session "$PORT" "$model" 1 "$deadline" "$BENCH_RUNS/session.jsonl"
    grep -q '"truncated":true' "$BENCH_RUNS/session.jsonl" 2>/dev/null && truncated=1
  fi
  if [ -z "$truncated" ]; then
    python3 "$runner" followup "$PORT" "$model" 1 "$deadline" "$BENCH_RUNS/followup.jsonl"
    grep -q '"truncated":true' "$BENCH_RUNS/followup.jsonl" 2>/dev/null && truncated=1
  fi
  if [ -z "$truncated" ]; then
    for pn in $par_nums; do
      python3 "$runner" parallel "$PORT" "$model" "$pn" "$deadline" "$BENCH_RUNS/parallel-$pn.jsonl" "$fixture"
      grep -q '"truncated":true' "$BENCH_RUNS/parallel-$pn.jsonl" 2>/dev/null && { truncated=1; break; }
    done
  fi

  # extras: the engine metrics of the report as one JSON line (the adapter
  # hook; a failure / non-JSON — warn, the report section is honestly marked)
  if declare -F engine_bench_extras >/dev/null 2>&1; then
    if ! engine_bench_extras "$BENCH_RUNS" > "$BENCH_RUNS/extras.json" 2>/dev/null; then
      warn "engine_bench_extras failed — the engine metrics section will have no data"
    fi
  fi

  # report: a render from the JSONL + env headers (the date from env —
  # determinism) + a JSON snapshot for bench_matrix; the write
  local report_dir="$STACK_DIR/bench/reports" report matrix ts_iso
  mkdir -p "$report_dir"   # fix:bench-overwrite — the report dir; the same engine-version-profile combination is overwritten ('>'), no timestamp copies (the run history is the lab's git)
  report="$report_dir/$ENGINE-$ENGINE_VERSION-$prof.md"
  matrix="$STACK_DIR/bench/MATRIX.md"
  ts_iso=$(date +%Y-%m-%dT%H:%M:%S%z)
  B_TS="$ts_iso" B_ENGINE="$ENGINE" B_VERSION="$ENGINE_VERSION" \
  B_PROFILE="$prof" B_MODEL="$model" B_MD5="$md5_real" \
  B_PARAMS="runs=$runs, parallel=$par_list" LCTL_BENCH_MAX_S="${LCTL_BENCH_MAX_S:-3600}" \
    python3 "$CORE_PY/bench/bench_report.py" "$BENCH_RUNS" "${report%.md}.json" > "$report"   # fix:bench-report — a markdown render + a <combo>.json snapshot; the short summary is the runner's stderr
  python3 "$CORE_PY/bench/bench_matrix.py" "$report_dir" > "$matrix" 2>/dev/null || warn "the matrix did not render — bench/MATRIX.md left as is (broken .json snapshots?)"   # fix:bench-matrix — the derived artifact: a failure does not cancel the run
  log "bench finished$([ -n "$truncated" ] && echo ' (CUT OFF by the LCTL_BENCH_MAX_S limit — partial numbers)')"
  echo "report: $report"
  echo "matrix: $matrix"
  return 0
}
