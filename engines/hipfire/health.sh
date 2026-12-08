# shellcheck shell=bash
# ── hipfire: the health dialect (the smoke, the actual route, the status lines) ──
# The healthy-/health predicate, the smoke dialect, the route predicates
# (the engine log texts: fn-lanes staged/refused, spec) and the status
# lines — all engine-owned (contract §2.3 task 1.1). A port from the legacy
# lib/health.sh.

# Purpose: the «server healthy» predicate over the GET /health body (stdin):
#   status ok, a non-empty model, loading_model unset. (a port of
#   health.sh:30 + health_ok.py)
#
# Side effects: a python3 subprocess; changes nothing.
#
# @stdin string    # the /health body
# @returns integer # 0 — healthy; 1 — not JSON or not healthy
engine_health_ok() { python3 "$ADAPTER_DIR/py/health_ok.py"; }

# Purpose: the health line for `lctl status` — a human-readable summary of
#   the status/model/mode. (a port of status_hline.py)
#
# @stdin string    # the /health body ('' — the server not answering)
# @stdout string   # one line «health: … | model: … | mode: …»
# @returns integer # python3's rc
engine_status_health() { python3 "$ADAPTER_DIR/py/status_hline.py"; }

# Purpose: the machine-readable status for `lctl status --json`; the core
#   passes the PROFILE/AUTO/WDOG env. (a port of status_json.py)
#
# @stdin string    # the /health body ('' → health: null)
# @stdout string   # a JSON object
# @returns integer # python3's rc
engine_status_json() { python3 "$ADAPTER_DIR/py/status_json.py"; }

# Purpose: the smoke check of a live server — delegated to the core's
#   core_smoke (audit-fix: the header described the pre-w42 smoke —
#   2 requests, the local validator; fix:w42-smoke-core made the hook
#   thin). The dialect — only the model: the canon from .env (LCTL_MODEL >
#   field 1, fix:env-model: the canon is accepted by the served-model-name
#   aliases, no need to read the log) + the vision gate (the set's vision
#   tower on disk).
#
# Side effects: up to 12 real generation requests to the model on
#   127.0.0.1:$PORT (5 core_smoke requests × the single retry, with its
#   LCTL_SMOKE_RETRY_S sleep and its smoke_resp.py validator); stdout —
 #   the "answer: …" lines and "SMOKE: OK"; warns to stderr on retries; on a
#   failure — a FATAL die() line to stderr. Touches no files or config.
#
# Limitations/assumptions: no parameters; requires the PORT and log/warn/
#   die/cur_model globals (dispatcher/core) + core_smoke (the core). The
#   callers — cmd_bootstrap (after wait_health 900) and cmd_use (after
#   wait_health 600), both interactive. A failure — die(): the process
#   terminates with code 1.
#
# @returns integer # always 0 on return — a failure terminates the process via die() (exit 1)
# @stderr string   # a warn line per each first failed attempt; a FATAL on the final failure
engine_smoke() {
  # fix:w42-smoke-core — the requests/validation/retries moved into the
  #   frame's core_smoke (5 requests: 3 texts + a stream + tools; the
  #   frame prints «SMOKE: OK»); the dialect left is one — the model: the
  #   canon from .env (LCTL_MODEL > field 1, fix:env-model: the canon is
  #   accepted by the served-model-name aliases, no need to read the log).
  # fix:w43-smoke-vision — the 6th request (a photo) only when the set's
  #   vision tower is really on disk (the registry declares
  #   qwen3.8-27b-vision.hfq for all the qwen3.8:27b* tiers and the pull
  #   fetches it itself; the text tiers (flash) have no file — the smoke
  #   does not pay for the vision).
  local vision=""
  if ls "$MODELS_DIR"/*vision.hfq >/dev/null 2>&1; then vision=1; fi
  core_smoke "$(cur_model)" "$vision"
}

 # Purpose: one snapshot of the actual route (the engine's "actual
#   route»): reads the container log fully, streaming, and extracts the
#   engine predicates (lanes staged / lanes refused / spec) + the health
#   slots mode.
#
# Side effects: ONE podman logs read (the full log, stderr merged into
#   stdout; staged/refused/spec — three pattern passes over that single
#   read, fix:route-cache-hipfire), a curl GET /health (5 s) + python3
#   health_mode.py; WRITES the
#   ROUTE_STAGED/ROUTE_REFUSED/ROUTE_SPEC/ROUTE_HEALTH globals; prints
#   nothing to stdout.
#
# Limitations/assumptions: requires the CONTAINER, PORT globals
#   (dispatcher). The globals (strings; '' = no match; ROUTE_HEALTH on an
#   unavailable/unrecognized /health = '?'): ROUTE_STAGED — the last
#   staged match, ZEROED when refused stands lower (a fresh refusal on a
#   restarted container overrides the accepted staged — the route = a
#   refusal); ROUTE_REFUSED/ROUTE_SPEC — the last pattern match (tail -1).
#   The positions are compared by the grep -n line numbers (the «NN:»
#   prefix, stripped by «${s#*:}»/«${s%%:*}»). The grep patterns are the
#   accepted engine seams (the engine texts are edited here, not
#   «patched»). The «|| true» at grep is mandatory under set -e+pipefail:
#   no match is normal.
#
# @returns integer # always 0 — refusals silenced; empty snapshot fields are normal
route_health_fetch() {
  ROUTE_HEALTH=$(curl -fsS -m 5 "http://127.0.0.1:$PORT/health" 2>/dev/null \
    | python3 "$ADAPTER_DIR/py/health_mode.py" 2>/dev/null || echo '?')
}

route_snapshot() {
  # fix:route-cache-hipfire — ONE read, three pattern passes over it (was:
  # three separate streaming passes of the full log, ~0.4 s per 7k lines
  # each). The staged/refused line numbers now come from the SAME read —
  # the «who said it last» comparison becomes exact. The remaining cost
  # (still grows with the log) is the cache-miss path only — see
  # hipfire_route_fresh below. tau= (bench) and ROUTE_HEALTH stay
  # live-read-every-time by design.
  local log staged refused
  log=$(podman logs "$CONTAINER" 2>&1) || true
  staged=$(printf '%s\n' "$log" \
    | grep -noE "fn-lanes staged: topology=[a-z]+ lanes=[0-9]+[^\"]*spec=[a-z0-9]+" | tail -1) || true
  refused=$(printf '%s\n' "$log" \
    | grep -noE "qwen4 lanes refused:[^-—]*" | tail -1) || true
  ROUTE_STAGED=${staged#*:}
  ROUTE_REFUSED=${refused#*:}
  # «who said it last»: a fresh refusal lower than the accepted staged clears the lanes
  if [ -n "$ROUTE_STAGED" ] && [ -n "$ROUTE_REFUSED" ] && \
     [ "${staged%%:*}" -lt "${refused%%:*}" ]; then ROUTE_STAGED=; fi
  ROUTE_SPEC=$(printf '%s\n' "$log" \
    | grep -oE "spec: [a-z0-9 ]+" | tail -1 | head -c 60) || true
  route_health_fetch
  return 0
}

# ── the route cache (fix:route-cache-hipfire, EXP-018; mirrors gufo's, aec8962) ──
# The snapshot (staged/refused/spec) is a STARTUP fact: the admission
# events print during the load and do not change until the container
# restarts — the resolved state is cached in $STATE_BASE/canon.env under
# the container's StartedAt stamp, exactly like the gufo route.
# HIPFIRE_ROUTE_<prof>=<stamp>|<staged>|<refused>|<spec>; the stamp is
# the only validity key (any restart/recreate invalidates by definition).
# NOT cached on purpose: tau= (changes per bench run) and ROUTE_HEALTH
# (the live /health). No usable stamp (an inspect failure / a
# non-timestamp — the battery's faux podman answers "running") → the
# single-pass route_snapshot only, NO store — the former behavior.

# Purpose: write one KEY=value line into $STATE_BASE/canon.env — an upsert
#   (foreign keys kept, no key duplicates), an atomic tmp+mv replacement.
#   (The hipfire twin of gufo_canon_set: the hf subshell sources ONE
#   adapter, so the helpers cannot be shared across dialects.)
#
# @param 1: /^[A-Z][A-Z0-9_]*$/  # the key (the grep template is not escaped)
# @param 2: string                # the value (may contain spaces and '|')
# @returns integer               # 0 on return — a write failure terminates (set -e)
hipfire_canon_set() {
  mkdir -p "$STATE_BASE"
  { grep -vE "^$1=" "$STATE_BASE/canon.env" 2>/dev/null || true; printf '%s=%s\n' "$1" "$2"; } \
    > "$STATE_BASE/canon.env.tmp"
  mv -f "$STATE_BASE/canon.env.tmp" "$STATE_BASE/canon.env"
}

# Purpose: the cached route — a hit only while the stored stamp matches
#   the live container's StartedAt.
#
# @param 1: profile_id      # the canonical id (the cache key)
# @param 2: string          # the live stamp (podman inspect .State.StartedAt)
# @globals out              # ROUTE_STAGED/ROUTE_REFUSED/ROUTE_SPEC
# @returns integer          # 0 — a hit; 1 — a miss/stale/broken (the globals zeroed)
hipfire_route_cache_load() {
  ROUTE_STAGED=""; ROUTE_REFUSED=""; ROUTE_SPEC=""
  local key="HIPFIRE_ROUTE_$(printf '%s' "$1" | tr '-' '_')" line want got rest
  [ -f "$STATE_BASE/canon.env" ] || return 1
  want="$2"; [ -n "$want" ] || return 1
  line=$(grep -E "^$key=" "$STATE_BASE/canon.env" 2>/dev/null | tail -n 1 | cut -d= -f2-) || true
  [ -n "$line" ] || return 1
  got="${line%%|*}"; [ "$got" = "$want" ] || return 1
  rest="${line#*|}"
  ROUTE_STAGED="${rest%%|*}"; rest="${rest#*|}"
  ROUTE_REFUSED="${rest%%|*}"; rest="${rest#*|}"
  ROUTE_SPEC="${rest%%|*}"
  return 0
}

# Purpose: store the resolved snapshot (see the block comment above).
#
# @param 1: profile_id      # the canonical id (the cache key)
# @param 2: string          # the live stamp (podman inspect .State.StartedAt)
# @returns integer          # 0 on return — a write failure terminates (set -e)
hipfire_route_cache_store() {
  hipfire_canon_set "HIPFIRE_ROUTE_$(printf '%s' "$1" | tr '-' '_')" \
    "$2|${ROUTE_STAGED:-}|${ROUTE_REFUSED:-}|${ROUTE_SPEC:-}"
}

# Purpose: fill ROUTE_* with the CURRENT container's resolved route — the
#   canon.env cache first (a stamp hit: ZERO log reads; ROUTE_HEALTH is
#   still fetched live), then the single-pass route_snapshot (a stamp
#   mismatch) with a re-store; no usable stamp — the snapshot only, no
#   store (byte-for-byte the former behavior).
#
# @param 1: profile_id      # the canonical id (optional; the default — cur_profile)
# @globals out              # ROUTE_STAGED/ROUTE_REFUSED/ROUTE_SPEC/ROUTE_HEALTH
# @returns integer          # always 0 — an empty snapshot is a normal "not staged yet"
hipfire_route_fresh() {
  local prof="${1:-$(cur_profile)}" stamp
  stamp=$(podman inspect -f '{{.State.StartedAt}}' "$CONTAINER" 2>/dev/null || true)
  # podman 5.7 prints the HUMAN Go form ("2026-11-30 10:32:18.9… +0300 MSK",
  # 2026-11-30 live find), not RFC3339 — normalize (the 9-digit nanoseconds
  # break GNU date, strip the fraction); the battery seam sends RFC3339
  case "$stamp" in
    20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]T*) ;;
    20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]\ ?*)
      set -- $stamp
      stamp=$(date -u -d "$1 ${2%%.*} $3" '+%Y-%m-%dT%H:%M:%SZ' 2>/dev/null) || stamp="" ;;
    *) stamp="" ;;
  esac
  if [ -n "$stamp" ]; then
    hipfire_route_cache_load "$prof" "$stamp" && { route_health_fetch; return 0; }
  fi
  route_snapshot
  # a store only on a non-empty snapshot: an empty one (the admission
  # lines not flushed yet) must not poison later hits within the stamp
  if [ -n "$stamp" ] && { [ -n "$ROUTE_STAGED" ] || [ -n "$ROUTE_REFUSED" ] || [ -n "$ROUTE_SPEC" ]; }; then
    hipfire_route_cache_store "$prof" "$stamp"
  fi
  return 0
}

# Purpose: show the profile's actual route: the engine may politely
#   degrade (vmm lanes refused → serial) — we show the reality. The
#   sources — hipfire_route_fresh (the canon.env cache under the
#   container's StartedAt stamp → the single-pass snapshot;
#   fix:route-cache-hipfire): the resolved state is authoritative,
#   ROUTE_HEALTH is the live /health.
#
# Side effects: via hipfire_route_fresh — podman inspect / podman logs /
#   curl / python3; a canon.env write on a fresh snapshot;
#   stdout — the route line («lanes: …», «route: multi_slot (…)» or
#   «route: singleton+DFlash (…)»); a warn() to stderr on a lanes refusal.
#   Changes nothing.
#
# Limitations/assumptions: requires warn (the dispatcher) and this file's
#   hipfire_route_fresh. The mismatch priority is decided by the snapshot:
#   ROUTE_STAGED is already cleared there by a fresh refusal, then
#   staged → refused → «no data». Best-effort by design: empty snapshot
#   fields are normal branches; an unknown prof falls into the case's
#   default branch (singleton+DFlash). The output texts are a contract —
#   do not change.
#
# @param 1: string   # the canonical profile id (unknown → the singleton branch)
# @returns integer  # always 0 — informational printing, the search refusals silenced
engine_check_route() {
  local prof="$1"
  hipfire_route_fresh "$prof"   # fix:route-cache-hipfire — the cache under the StartedAt stamp → the single-pass snapshot
  case "$prof" in
    flash)
      if [ -n "$ROUTE_STAGED" ]; then
        echo "lanes: $ROUTE_STAGED"
        echo "      → true batching accepted (requests share the trunk step)"
      elif [ -n "$ROUTE_REFUSED" ]; then
        warn "vmm lanes REFUSED: $ROUTE_REFUSED — server runs serial (fallback)"
        warn "eligible request texts still execute correctly (singleton)"
      else
        echo "lanes: no data (neither staged nor refused in the logs) — check 'lctl logs'"
      fi
      ;;
    27b-parallel|qwen3.8-27b) echo "route: multi_slot ($ROUTE_HEALTH)" ;;
    *)          echo "route: singleton+DFlash ($ROUTE_SPEC)" ;;
  esac
}
