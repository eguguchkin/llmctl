# shellcheck shell=bash
# ── gufo: agent-check (a port of the legacy agentcheck.sh; the names normalized to
#    LCTL_, container_up→compose recreate) ─────────────────────────────────────
# The engine_agent_check hook (contract §2.3): 4 checks on 25 deterministic
# POST /v1/chat/completions: (a) a session of 15 turns — the total wall;
# (b) the 5k/25k/100k follow-up ladder — the turn2 wall; (c) [doc
# 25k][q1]→[q2] — the q2 wall; (d) the restart-restore — a run of the same
# conversation AFTER a recreate (the disk tier). The HTTP/math —
# py/agent_check.py (the env LCTL_AGENT_STATE/LCTL_SMOKE_RETRY_S —
# renamed in the gufo copy), the orchestration/references/rc — here. The
# comparison — the PURE cmp_ref function (±25% → a WARN); an untaken
 # reference — a WARN "the reference not taken", NOT a FAIL. rc: 0 on all-PASS and on
# WARNs, 1 on FAIL; a structural failure — die before the summary.

# Purpose: a PURE comparison of a measurement against a reference — a
#   verdict line to stdout: an empty ref → "WARN: <label> X.Xs — the
#   reference not taken (EXP-007)"; measured ≤ ref×1.25 → "PASS: …";
#   otherwise "WARN: … a regression >25%" + a hint. A 1:1 cmp_ref port.
#
# @param 1: string          # the check label (into the verdict line)
# @param 2: string          # measured, seconds (a number from python)
# @param 3: string          # the reference, seconds ('' = not taken)
# @param 4: string          # (opt.) the cause hint at the WARN-regression tail
# @stdout string            # «PASS: …» | «WARN: …»
# @returns integer          # always 0 — a pure function
cmp_ref() {
  local label="$1" measured="$2" ref="$3" hint="${4:-}" mf rf
  mf=$(awk -v m="$measured" 'BEGIN{printf "%.1f", m}')
  if [ -z "$ref" ]; then
    printf 'WARN: %s %ss — the reference not taken (EXP-007)\n' "$label" "$mf"
    return 0
  fi
  rf=$(awk -v r="$ref" 'BEGIN{printf "%.1f", r}')
  if awk -v m="$measured" -v r="$ref" 'BEGIN{exit !(m <= r * 1.25)}'; then
    printf 'PASS: %s %ss (the reference %ss)\n' "$label" "$mf" "$rf"
  else
    printf 'WARN: %s %ss — a regression >25%% vs %ss%s\n' \
      "$label" "$mf" "$rf" "${hint:+ ($hint)}"
  fi
  return 0
}

# Purpose: a TCP probe of the server port — 0 when something listens on
#   127.0.0.1:$1. A 1:1 port_open port (a loopback probe,
#   «listening/not listening», not a health check).
#
# @param 1: /^[0-9]+$/       # the port
# @returns integer           # 0 — the connection established; 1 — refused/timeout
port_open() {
  local p="${1:-$PORT}"
  timeout 2 bash -c "exec 3<>/dev/tcp/127.0.0.1/$p" 2>/dev/null
}

# Purpose: the engine_agent_check hook (`lctl agent-check`, the legacy
#   cmd_agentcheck-glue 1:1): the gates (the container running → the port
#   listening → the model in the log) → a restart warn → python stage1 (24
#   requests) → cmp_ref over the CHECK lines → the restart-restore
#   (`compose up -d --force-recreate` — the core's ONLY raise path: a
#   restart restores the current profile's canon) → wait_health 180 →
#   python stage2 (the restore turn, 1 request) → cmp_ref + the reuse
#   verdict → the summary «AGENT-CHECK: PASS=N WARN=M FAIL=K». rc: 0 at
#   FAIL=0, 1 on FAIL; a structural failure — die before the summary.
#
# Side effects: 25 http generation requests; mkdir $LOG_DIR; writing and
#   removing agent-check-restore.json; a compose recreate (KILLS active
#   sessions — a warn before the recreate); the ROUTE_* globals.
#
# Limitations/assumptions: requires ROUTE_* (parse_route), ref_get (the
#   registry), cmp_ref (above), wait_health (the core), compose (the
#   core); the timings are not asserted (machine-dependent) — only the
#   verdict lines; the state file — the env LCTL_AGENT_STATE (the gufo
#   copy of agent_check.py).
#
# @returns integer   # not always — exit 1 on FAIL; die on a structure
engine_agent_check() {
  local st
  st=$(podman inspect -f '{{.State.Status}}' "$CONTAINER" 2>/dev/null || echo missing)
  [ "$st" = running ] || die "the container $CONTAINER is not running (state=$st) — bring it up: lctl start"
  port_open "$PORT" || die "the port $PORT is dead — bring the server up: lctl start"
  gufo_route_fresh "$(cur_profile)"   # fix:route-cache
  [ -n "$ROUTE_MODEL" ] || die "the model is not loaded (no model= from load_completed in the log) — run lctl start first"
  local prof; prof=$(cur_profile)
  warn "agent-check: the restart-restore RESTARTS the container — the active server sessions will be lost (the restart brings up the canon of profile $prof)"
  mkdir -p "$LOG_DIR"
  local port out p=0 w=0 f=0 v session_w k5 k25 k100 docq_w restore_w reuse state
  state="$LOG_DIR/agent-check-restore.json"
  port="$PORT"
  echo "== lctl agent-check — profile $prof, model $ROUTE_MODEL (25 requests, SPEC §7)"
  out=$(LCTL_AGENT_STATE="$state" python3 "$ADAPTER_DIR/py/agent_check.py" stage1 "$port" "$ROUTE_MODEL") \
    || die "agent-check: stage1 failed structurally (transport/timings/JSON — the reason is in the stderr above)"
  printf '%s\n' "$out"
  session_w=$(grep '^CHECK session ' <<<"$out" | grep -oE 'total=[0-9.]+' | head -n1 | cut -d= -f2-) || true
  k5=$(grep '^CHECK followup ' <<<"$out" | grep -oE 'k5=[0-9.]+' | cut -d= -f2-) || true
  k25=$(grep '^CHECK followup ' <<<"$out" | grep -oE 'k25=[0-9.]+' | cut -d= -f2-) || true
  k100=$(grep '^CHECK followup ' <<<"$out" | grep -oE 'k100=[0-9.]+' | cut -d= -f2-) || true
  docq_w=$(grep '^CHECK docq ' <<<"$out" | grep -oE 'q2=[0-9.]+' | head -n1 | cut -d= -f2-) || true
  [ -n "$session_w" ] && [ -n "$k25" ] && [ -n "$k100" ] && [ -n "$docq_w" ] \
    || die "agent-check: the expected CHECK lines (session/followup/docq) are missing from the stage1 output — the python contract is broken"
  v=$(cmp_ref "the 15-turn session" "$session_w" "$(ref_get "$prof" session)"); printf '%s\n' "$v"
  case "$v" in PASS*) p=$((p + 1)) ;; *) w=$((w + 1)) ;; esac
  echo "follow-up 5k: ${k5}s | follow-up 100k: ${k100}s (no comparison — only the 25k has a reference)"
  v=$(cmp_ref "follow-up 25k" "$k25" "$(ref_get "$prof" followup)" "check --cache-ram-bytes/--cache-disk"); printf '%s\n' "$v"
  case "$v" in PASS*) p=$((p + 1)) ;; *) w=$((w + 1)) ;; esac
  v=$(cmp_ref "[doc 25k] q2" "$docq_w" "$(ref_get "$prof" docq)"); printf '%s\n' "$v"
  case "$v" in PASS*) p=$((p + 1)) ;; *) w=$((w + 1)) ;; esac
  echo "restarting the container (the restore checks the disk tier; the canon of profile $prof)…"
  compose up -d --force-recreate 2>&1 | tail -2
  wait_health 180
  out=$(LCTL_AGENT_STATE="$state" python3 "$ADAPTER_DIR/py/agent_check.py" stage2 "$port" "$ROUTE_MODEL") \
    || die "agent-check: stage2 (the restore turn) failed structurally — the reason is in the stderr above"
  printf '%s\n' "$out"
  rm -f "$state"
  restore_w=$(grep '^CHECK restore ' <<<"$out" | grep -oE 'turn2=[0-9.]+' | head -n1 | cut -d= -f2-) || true
  reuse=$(grep '^CHECK restore ' <<<"$out" | grep -oE 'reuse=[a-z]+' | head -n1 | cut -d= -f2-) || true
  [ -n "$restore_w" ] || die "agent-check: the CHECK restore is missing from the stage2 output — the python contract is broken"
  v=$(cmp_ref "restart-restore" "$restore_w" "$(ref_get "$prof" restore)" "check --cache-disk"); printf '%s\n' "$v"
  case "$v" in PASS*) p=$((p + 1)) ;; *) w=$((w + 1)) ;; esac
  case "$reuse" in
    live|disk) echo "restore: reuse=$reuse — the disk-restore works" ;;
    none) printf 'FAIL: the disk-restore did not work (reuse=none) — check the cache tiers of the profile (registry field 8)\n'; f=$((f + 1)) ;;
    *) printf 'FAIL: restore: reuse not recognized (%s)\n' "${reuse:-?}"; f=$((f + 1)) ;;
  esac
  printf 'AGENT-CHECK: PASS=%s WARN=%s FAIL=%s\n' "$p" "$w" "$f"
  if [ "$f" -gt 0 ]; then exit 1; fi
}
