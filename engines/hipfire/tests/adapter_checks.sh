# shellcheck shell=bash
# adapter_checks.sh — llmctl battery's hipfire section (sourced by the
# tests/run_checks.sh runner). The engine faux curl (the hipfire answer
# dialect of /health, /v1/chat/completions) and the §2.3 adapter-contract
# scenarios: registry/ids, the health dialect, the smoke,
# apply_profile (cfgset), the route, the status lines, the compose files
# (goldens + the DFlash wiring).

# a faux curl with live answers: /health → ok-JSON (wait_health,
# route_snapshot, engine_doctor), /stats → the /stats fixture (W3; the
# LCTL_FAUX_STATS env — a file), /metrics → the prometheus fixture (W3;
# the LCTL_FAUX_METRICS env — a file, or LCTL_FAUX_METRICS_SEQ —
# «file1:file2:…» per the call count), /v1/chat/completions → chat-JSON
# (engine_smoke); the other calls — empty, rc 0. The failure seams:
# LCTL_FAUX_CURL_FAILALL=1 — all GETs rc 7 (a dead server);
# LCTL_FAUX_STATSFAIL=1 — only /stats rc 7 (a dead tick);
# LCTL_FAUX_METRICSFAIL=1 — only /metrics rc 7 (a live tick, «—» in the
# cache/spec). The core's N-scenarios run a full bootstrap on these
# answers (the wave-1 dependency on the adapter — the R-1 risk of task
# 1.1, the final greenness — on wave 3).
cp "$ROOT/engines/hipfire/tests/shims/curl" "$FAUX_FULL/curl"
chmod +x "$FAUX_FULL/curl"

# ── the adapter scenarios (return 0 = all the asserts hold) ─────────────────

# A-registry: the resolve_profile ids, the default, the format fields (the core contract §2.2)
scen_a_registry() {
  local out
  out=$(hf 'echo "$(resolve_profile qwen3.8-27b)/$(resolve_profile flash)/$(resolve_profile qwen4-35b)/$(resolve_profile inkling2-mini)/$(resolve_profile glimmer)"') || return 1
  [ "$out" = "qwen3.8-27b/flash/qwen4-35b/inkling2-mini/glimmer" ] || return 1
  hf 'resolve_profile slots' >/dev/null 2>&1 && return 1   # a non-canonical id — rc 1
  hf 'resolve_profile nope' >/dev/null 2>&1 && return 1   # unknown — rc 1
  out=$(hf 'echo "$PROFILE_DEFAULT"') || return 1
  [ "$out" = "qwen3.8-27b" ] || return 1
  out=$(hf 'echo "$(profile_field qwen3.8-27b 1) $(profile_field qwen3.8-27b 3) $(profile_field flash 4)"') || return 1
  [ "$out" = "qwen3.8:27b-mq4-xts qwen3.8:27b-draft-mq4 80" ] || return 1
}

# A-health-dialect: ok-JSON → healthy; loading_model → not healthy; not-JSON → 1
scen_a_health() {
  hf 'printf "%s" "{\"status\":\"ok\",\"model\":\"m\"}" | engine_health_ok' >/dev/null 2>&1 || return 1
  hf 'printf "%s" "{\"status\":\"ok\",\"model\":\"m\",\"loading_model\":\"x\"}" | engine_health_ok' >/dev/null 2>&1 && return 1
  hf 'printf "garbage" | engine_health_ok' >/dev/null 2>&1 && return 1
  return 0
}

# A-smoke: engine_smoke (core_smoke, 5 requests) via the faux curl → SMOKE: OK; the assert — ≥2 chat/completions in the journal
scen_a_smoke() {
  new_stack a-smoke; fresh_log
  printf 'LCTL_MODEL=qwen3.8:27b-mq4-xts\n' > "$LCTL_TEST_STACK/.env"   # fix:w42-smoke-core — the validator echoes the model, it must be non-empty (in prod cur_model is always set)
  local out rc
  out=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" hf 'engine_smoke' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'SMOKE: OK' \
    && [ "$(grep -c 'chat/completions' "$FAUXLOG")" -ge 2 ]
}

# A3-vision/novision (fix:w43-smoke-vision): the core_smoke gate — with a
#     vision.hfq in the set the 6th request is sent (image_url in the faux
#     log), without — not sent
scen_a_smoke_vision() {
  new_stack a-smokev; fresh_log
  printf 'LCTL_MODEL=qwen3.8:27b-mq4-xts\n' > "$LCTL_TEST_STACK/.env"
  out=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" hf 'mkdir -p "$MODELS_DIR"; : > "$MODELS_DIR/qwen3.8-27b-vision.hfq"; engine_smoke' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'SMOKE: OK' \
    && grep -q 'image_url' "$FAUXLOG"
}
scen_a_smoke_novision() {
  new_stack a-smokenv; fresh_log
  printf 'LCTL_MODEL=qwen3.8:27b-mq4-xts\n' > "$LCTL_TEST_STACK/.env"
  out=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" hf 'engine_smoke' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'SMOKE: OK' \
    && ! grep -q 'image_url' "$FAUXLOG"
}

# A-apply_profile: the qwen3.8-27b branch's cfgset keys in the podman
# journal (dflash on, the slots from SLOTS, the ctx from MAX_SEQ), rc 0
scen_a_apply_profile() {
  new_stack a-apply; fresh_log
  local out rc cat
  cat="$LCTL_TEST_STACK/$(grep '^HIPFIRE_STATE_DIR' "$LCTL_TEST_STACK/.env" | cut -d= -f2)/config/models.toml"
  out=$(hf 'engine_apply_profile qwen3.8-27b' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && grep -qF 'config set speculation.dflash on' "$FAUXLOG" \
    && grep -qF 'config set serve.multi_slot_slots 2' "$FAUXLOG" \
    && grep -qF 'config set serve.multi_slot_ctx 262144' "$FAUXLOG" \
    && grep -qF 'config set serve.vmm_batch false' "$FAUXLOG" \
    && grep -qF '[models."qwen3.8-27b"]' "$cat" \
    && grep -qF 'registry_tag = "qwen3.8:27b-mq4-xts"' "$cat"
}

# A-route: engine_check_route qwen3.8-27b — the multi_slot line (faux /health)
scen_a_route() {
  local out rc
  out=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" hf 'engine_check_route qwen3.8-27b' 2>&1); rc=$?
  [ "$rc" = 0 ] && printf '%s' "$out" | grep -q 'route: multi_slot'
}

# A-status lines: engine_status_health (hline) and engine_status_json
scen_a_status_lines() {
  local out rc
  out=$(hf 'printf "%s" "{\"status\":\"ok\",\"model\":\"m\",\"capabilities\":{\"mode\":\"multi-slot\",\"multi_slot_slots\":2}}" | engine_status_health' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'health: ok' \
    && printf '%s' "$out" | grep -q 'model: m' \
    && printf '%s' "$out" | grep -q 'slots: 2' || return 1
  out=$(hf 'printf "%s" "{\"status\":\"ok\",\"model\":\"m\"}" | PROFILE="qwen3.8-27b" AUTO="enabled" WDOG="enabled" engine_status_json' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q '"profile": "qwen3.8-27b"' \
    && printf '%s' "$out" | grep -q '"autostart": true'
}

# A-compose: engine_write_compose — the goldens (name: hipfire — the
#     project pin) + the DFlash wiring by the draft profile; the stage-8
#     contract: with a target dir the triple is written there (the buffer
#     is not read), without an argument — the former place
scen_a_compose() {
  new_stack a-compose
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  grep -qF 'name: hipfire' "$LCTL_TEST_STACK/compose.yml" || return 1
  grep -qF 'driver: journald' "$LCTL_TEST_STACK/compose.yml" || return 1   # fix:log-pin (EXP-018/F48) — the anchor: both services
  # OPS1 (W3.2.2): the ports line — the LCTL_BIND env-model canon (the
  #     podman-compose interp: a key in .env → its value; none → the
  #     0.0.0.0 default — the ratified LAN-bind); the HIPFIRE_BIND key is
  #     gone — a live outward bind is checked by a recreate + an external
  #     probe (the orchestrator window)
  grep -qF '${LCTL_BIND:-0.0.0.0}:${HIPFIRE_PORT:-11435}:11435' "$LCTL_TEST_STACK/compose.yml" || return 1
  ! grep -rq 'HIPFIRE_BIND' "$LCTL_TEST_STACK"/compose*.yml || return 1
  grep -qE '^LCTL_BIND=' "$LCTL_TEST_STACK/.env" || return 1
  [ -f "$LCTL_TEST_STACK/compose.halo.yml" ] || return 1
  grep -qF 'HIPFIRE_DFLASH_DRAFT: /home/hipfire/.hipfire/models/qwen38-27b-dflash-mq4.hfq' "$LCTL_TEST_STACK/compose.local.yml" || return 1
  local d="$TMP/wt-hipfire"; rm -rf "$d"; mkdir -p "$d"
  hf "engine_write_compose '$d'" >/dev/null 2>&1 || return 1
  [ -f "$d/compose.yml" ] && [ -f "$d/compose.halo.yml" ] && [ -f "$d/compose.local.yml" ] || return 1
  grep -qF 'name: hipfire' "$d/compose.yml" || return 1
  grep -qF 'HIPFIRE_DFLASH_DRAFT:' "$d/compose.local.yml" || return 1
  return 0
}

# A-bench-extras (stage 7): engine_bench_extras — the τ from the container
#     logs (the last tau=/τ= line) + ROUTE_SPEC → one JSON line; no tau in
#     the logs → a null tau_s (not made up — the report section is honest)
scen_a_bench_extras() {
  local taulog="$TMP/hipfire-tau-log" out
  printf '2026-11-22 10:00:00 [INFO] inference τ=13.18 tok/s\n' > "$taulog"
  out=$(LCTL_FAUX_PODMAN_LOGS="$taulog" hf 'engine_bench_extras bench-runs-x' 2>&1) || return 1
  printf '%s' "$out" | python3 -c '
import json, sys
d = json.load(sys.stdin)
assert d["tau_s"] == 13.18, d
assert d["route_spec"] is None, d' || return 1
  out=$(hf 'engine_bench_extras bench-runs-x' 2>&1) || return 1
  printf '%s' "$out" | python3 -c '
import json, sys
d = json.load(sys.stdin)
assert d["tau_s"] is None, d' || return 1
  return 0
}

# A9 (fix:route-cache-hipfire, EXP-018): the resolved route snapshot cached
#     in canon.env under the container's StartedAt — a stamp hit: the route
#     from the cache, ZERO log reads (ROUTE_HEALTH still live); a stamp
#     mismatch: ONE single-pass read + a re-store (the refusal LATER than
#     staged → the stored snapshot has staged cleared); a non-stamp: the
#     legacy snapshot, no store
scen_a_route_cache() {
  new_stack arc
  fresh_log
  local T1="2026-11-30T09:00:00.000000000Z" T2="2026-11-30T10:00:00.000000000Z" out
  local staged="fn-lanes staged: topology=vmm lanes=2 spec=dflash"
  LCTL_TEST_ENGINE=hipfire hf "hipfire_canon_set HIPFIRE_ROUTE_flash '$T1|$staged||spec: dflash'" >/dev/null 2>&1 || return 1
  out=$(LCTL_FAUX_STARTED_AT="$T1" LCTL_TEST_ENGINE=hipfire LCTL_TEST_PATH="$FAUX_FULL:$PATH" \
    hf 'engine_check_route flash' 2>&1) || return 1
  printf '%s' "$out" | grep -qF "lanes: $staged" || return 1          # from the cache
  grep -q 'podman logs' "$FAUXLOG" && return 1                        # the hit — ZERO log reads
  fresh_log
  printf 'fn-lanes staged: topology=vmm lanes=2 spec=dflash\nqwen4 lanes refused: vmm budget\nspec: dflash\n' > "$TMP/hip-rc-log"
  LCTL_FAUX_PODMAN_LOGS="$TMP/hip-rc-log" LCTL_FAUX_STARTED_AT="$T2" LCTL_TEST_ENGINE=hipfire LCTL_TEST_PATH="$FAUX_FULL:$PATH" \
    hf 'engine_check_route flash' >/dev/null 2>&1 || return 1
  [ "$(grep -c 'podman logs' "$FAUXLOG")" = 1 ] || return 1           # exactly ONE read (was 3)
  grep -q "HIPFIRE_ROUTE_flash=$T2||qwen4 lanes refused: vmm budget|spec: dflash" \
    "$LCTL_TEST_STACK/.data/hipfire/profiles/canon.env" || return 1   # re-stored, resolved (staged cleared by the later refusal)
  fresh_log
  LCTL_TEST_ENGINE=hipfire hf "hipfire_canon_set HIPFIRE_ROUTE_flash sentinel" >/dev/null 2>&1 || return 1
  LCTL_TEST_ENGINE=hipfire hf 'hipfire_route_fresh flash' >/dev/null 2>&1 || true
  grep -q '^HIPFIRE_ROUTE_flash=sentinel$' \
    "$LCTL_TEST_STACK/.data/hipfire/profiles/canon.env" || return 1   # a non-stamp — no store
  # the podman 5.7 HUMAN stamp form (2026-11-30 live find): normalized to
  # RFC3339 → the same cache, a hit (the seam sends the raw human form)
  fresh_log
  LCTL_TEST_ENGINE=hipfire hf "hipfire_canon_set HIPFIRE_ROUTE_flash '2026-11-30T06:00:00Z|staged-from-cache||'" >/dev/null 2>&1 || return 1
  out=$(LCTL_FAUX_STARTED_AT="2026-11-30 09:00:00.123456789 +0300 MSK" LCTL_TEST_ENGINE=hipfire \
    hf 'hipfire_route_fresh flash; printf "%s" "$ROUTE_STAGED"') || return 1
  [ "$out" = "staged-from-cache" ] || return 1
  grep -q 'podman logs' "$FAUXLOG" && return 1                        # normalized → the cache hit, ZERO reads
  return 0
}

# A10: the single-pass merge positional semantics — a refusal LATER than
#     staged clears the lanes; a refusal EARLIER leaves staged standing
scen_a_route_merge() {
  local out
  printf 'qwen4 lanes refused: vmm budget\nfn-lanes staged: topology=vmm lanes=2 spec=dflash\n' > "$TMP/hip-merge-log"
  out=$(LCTL_FAUX_PODMAN_LOGS="$TMP/hip-merge-log" LCTL_TEST_ENGINE=hipfire \
    hf 'route_snapshot; printf "%s" "$ROUTE_STAGED"') || return 1
  [ -n "$out" ] || return 1                                           # the earlier refusal — staged survives
  printf 'fn-lanes staged: topology=vmm lanes=2 spec=dflash\nqwen4 lanes refused: vmm budget\n' > "$TMP/hip-merge-log"
  out=$(LCTL_FAUX_PODMAN_LOGS="$TMP/hip-merge-log" LCTL_TEST_ENGINE=hipfire \
    hf 'route_snapshot; printf "%s" "$ROUTE_STAGED"') || return 1
  [ -z "$out" ] || return 1                                           # the later refusal — staged cleared
  return 0
}

# ── W2: the hipfire watch panel (ENGINE_WATCH_TUI exists + the selfcheck on
#     the fixtures rc 0, the counter in the ok line; like gufo's W1) + a
#     plain stream on the W3.2 fixtures (the scheme v2 from
#     /stats+/metrics, the ` | ` parser, the pulses, the long log-line
#     clip). The selfcheck runs by the --selfcheck flag (it terminates rc
#     0/1, the live loop is unreachable) under timeout 120 — the timeout
#     rule; the plain stream — the battery seam LCTL_WATCH_TICKS. The tree
#     under test — LCTL_TREE (the mutations substitute a copy) ────────────
W2_CNT=''
scen_w2_panel() {
  local troot="${LCTL_TREE:-$ROOT}" out rc
  [ -f "$troot/engines/hipfire/py/watch_tui.py" ] || return 1
  grep -qF 'ENGINE_WATCH_TUI="$ADAPTER_DIR/py/watch_tui.py"' "$ROOT/engines/hipfire/adapter.sh" || return 1
  grep -qF 'engine_watch_env()' "$ROOT/engines/hipfire/adapter.sh" || return 1   # the frame's PYTHONPATH hook
  out=$(PYTHONPATH="$troot/core/py/watch" timeout 120 \
    python3 "$troot/engines/hipfire/py/watch_tui.py" --selfcheck 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'selfcheck: 109/109 ok' \
    && printf '%s' "$out" | grep -q 'selfcheck engine: 72/72 ok' || return 1
  W2_CNT=$(printf '%s' "$out" | awk '/^selfcheck engine: /{print $3}')
  [ "${W2_CNT%%/*}" = "${W2_CNT##*/}" ] || return 1   # N/N with no failures
  return 0
}

# running the frame's python panel (common to the W2 scenarios; the
#     container is set by the scenario — the frame has had no engine
#     default since fix-round 2, R6)
wrun2() {
  timeout 120 env PATH="$FAUX_FULL:$PATH" PYTHONPATH="$ROOT/core/py/watch" \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_WATCH_CONTAINER=hipfire \
    "$@" python3 "$ROOT/engines/hipfire/py/watch_tui.py" 2>&1
}

# W2-plain (W3.2): 3 ticks on the fixtures — tick 1 the base (the scheme
#     v2 from /health+/stats+/metrics, the « | » parser, the uptime
#     «52 min», the queue 0 of 4, «τ 4.9 tok/cycle», «ttft 0.24 s»), tick 2
 #     the live pulse of the done counters (gen-avg 1.7 — a ratio-of-sums
#     over uptime), tick 3 the drafts done-pulse (+10 = the Δspec_cycles
#     from the /stats SEQ); a long log line does not crash plain; a dead
#     /stats → a dead line; a dead /metrics → «—» in the metrics with the
#     config alive (queue «0 requests» — the capacity from /metrics)
scen_w2_plain() {
  : # DBG
  new_stack w2plain; fresh_log
  local fx="$ROOT/engines/hipfire/tests/fixtures" out rc e1 m1 q1
  # tick2 = the done tick: the counters + the histograms moved (the v2
  #     session formulas: Δcompletion 300, Δ(lat−ttft) = 6480−480 = 6000 ms
  #     → gen-avg exactly 50.0; Δpf 1000/1 → prefill 1000.0; Δttft 480 ms
  #     → the window 0.48; Δtau 5.0)
  sed 's/^hipfire_completion_tokens_total 5000$/hipfire_completion_tokens_total 5300/; s/^hipfire_prompt_tokens_total 12000$/hipfire_prompt_tokens_total 12500/; s/^hipfire_request_latency_milliseconds_sum 12000$/hipfire_request_latency_milliseconds_sum 18480/; s/^hipfire_request_latency_milliseconds_count 2$/hipfire_request_latency_milliseconds_count 3/; s/^hipfire_ttft_milliseconds_sum 480$/hipfire_ttft_milliseconds_sum 960/; s/^hipfire_ttft_milliseconds_count 2$/hipfire_ttft_milliseconds_count 3/; s/^hipfire_prefill_tokens_per_second_sum 800$/hipfire_prefill_tokens_per_second_sum 1800/; s/^hipfire_prefill_tokens_per_second_count 2$/hipfire_prefill_tokens_per_second_count 3/; s/^hipfire_spec_tau_sum 9.82$/hipfire_spec_tau_sum 14.82/; s/^hipfire_spec_tau_count 2$/hipfire_spec_tau_count 3/' \
    "$fx/watch_metrics.txt" > "$TMP/w2-m2.txt"
  # the draft pulse — from /stats (R-1): no spec_cycles in /metrics,
  #     tick 3 — the done pulse via the stats SEQ (0 → 10 → +10)
  sed 's/"spec_cycles":0/"spec_cycles":10/' \
    "$fx/watch_stats.json" > "$TMP/w2-s3.json"
  out=$(wrun2 LCTL_FAUX_PODMAN_LOGS="$fx/watch_log.txt" \
    LCTL_FAUX_STATS_SEQ="$fx/watch_stats.json:$fx/watch_stats.json:$TMP/w2-s3.json" \
    LCTL_FAUX_METRICS_SEQ="$fx/watch_metrics.txt:$TMP/w2-m2.txt:$TMP/w2-m2.txt" \
    LCTL_WATCH_PORT=11435 LCTL_WATCH_INTERVAL=0.01 LCTL_WATCH_TICKS=3); rc=$?
  [ "$rc" = 0 ] || { echo "DBG-w2plain rc=$rc: $(tail -3 <<<"$out")" >&2; return 1; }
  [ "$(grep -c '/stats' "$FAUXLOG")" = 3 ] || return 1   # 1 call per tick
  [ "$(grep -c '/metrics' "$FAUXLOG")" = 3 ] || return 1
  grep -q 'podman logs --tail 200 -t' "$FAUXLOG" || return 1  # F1: the seed WITH -t, the 200 window (W3.2.1-D1)
  e1=$(grep ' \[engine\] ' <<<"$out" | sed -n 1p)
  printf '%s' "$e1" | grep -qF 'uptime 52 min | spec mtp K=7 | ctx 1 × 262 144 tok (tape 4) | kv q8 (vmm)' || return 1
  printf '%s' "$e1" | grep -qF 'cache-ram — | cache-disk —' || return 1   # the swap family empty (solo prod, §5); lost hidden (no source)
  ! grep -q 'qwen4 native mtp' <<<"$out" || return 1      # the facet compacted to "mtp K=7" (the full one stays only in the log buffer)
  ! grep -q 'ready\.' <<<"$out" || return 1              # D4: no Status row
  ! grep -qE '\[(queue|route|counters)\]' <<<"$out" || return 1   # the row-2 specificity removed (the §1 layout)
  m1=$(grep ' \[metrics\] ' <<<"$out" | sed -n 1p)
  # W3.3 v2: tick1 — the session base → gen/prefill-avg/τ «—» (the seed
   #     (a)); gen-last = the done-line 55.6 from the log buffer (the
   #     SEED parse, NOT recent_tok_s 24.6 — the source anti-pin);
  #     prefill-last «—» (no work); the ttft dual: the lifetime 0.24 s
  #     (avg) · «—» (the window — an empty session)
  printf '%s' "$m1" | grep -qF 'gen — (avg) · 55.6 (last) tok/s | prefill — (avg) · — (last) tok/s' || return 1
  printf '%s' "$m1" | grep -qF 'cache 9.0k of 12.0k tok from cache (75.0 %)' || return 1
  printf '%s' "$m1" | grep -qF 'spec accepted 70.1 % · τ — tok/cycle | queue 0 of 4 requests' || return 1   # accepted = tau/K (the serial fallback: done tau 4.91, K=7 — fix:w33-spec-pct); τ — the session base
  printf '%s' "$m1" | grep -qF 'queue 0 of 4 requests | ttft 0.24 s (avg) · — (win)' || return 1
  printf '%s' "$m1" | grep -qF 'generated 5.0k tok' || return 1
  m2l=$(grep ' \[metrics\] ' <<<"$out" | sed -n 2p)
  m3l=$(grep ' \[metrics\] ' <<<"$out" | sed -n 3p)
   # W3.3 v2 tick2 (the done tick, Δcount>0): gen-avg exactly 50.0
  #     (300/(18480−960−11520)/1000 — Σtokens/Σdecode-time, NOT
   #     300/uptime); prefill-avg/last = 1000.0 (Δpf 1000/1); τ 5.0
  #     (Δ5.0/1); the ttft dual «0.32 s (avg) · 0.48 s (win)»
  #     (the lifetime 960/3 · the session 480/1)
  printf '%s' "$m2l" | grep -qF 'gen 50.0 (avg) · 55.6 (last) tok/s | prefill 1000.0 (avg) · 1000.0 (last) tok/s' || return 1
  printf '%s' "$m2l" | grep -qF 'cache 9.0k of 12.5k tok from cache (72.0 %)' || return 1
  printf '%s' "$m2l" | grep -qF 'spec accepted 70.1 % · τ 5.0 tok/cycle' || return 1
  printf '%s' "$m2l" | grep -qF 'ttft 0.32 s (avg) · 0.48 s (win)' || return 1
  printf '%s' "$m2l" | grep -qF 'generated 5.3k tok' || return 1
  # the W3.3 hold pin tick3 (Δcount=0 — raw «—»): all the rows HOLD exactly
  printf '%s' "$m3l" | grep -qF 'gen 50.0 (avg) · 55.6 (last) tok/s | prefill 1000.0 (avg) · 1000.0 (last) tok/s' || return 1
  printf '%s' "$m3l" | grep -qF 'τ 5.0 tok/cycle' || return 1
  printf '%s' "$m3l" | grep -qF 'ttft 0.32 s (avg) · 0.48 s (win)' || return 1
  grep -qF 'decode +300 · prefill +500 (tok/tick) · drafts +0 (cycles/tick)' \
    <<<"$(grep ' \[speed\] ' <<<"$out" | sed -n 2p)" || return 1
  grep -qF 'drafts +10 (cycles/tick)' \
    <<<"$(grep ' \[speed\] ' <<<"$out" | sed -n 3p)" || return 1  # Δspec_cycles 0→10 (fix:w3-r1-cycles)
  lg=$(grep ' \[logs\] ' <<<"$out" | tail -1)
  printf '%s' "$lg" | grep -qE '\[logs\] [0-9]{2}:[0-9]{2}:[0-9]{2} \[INFO\] \[req chatcmpl' || return 1
  ! printf '%s' "$lg" | grep -q '2026-11-23' || return 1   # a podman stamp → HH:MM:SS, the engine stamp cut off (F1)
  ! grep -q '?' <<<"$out" || return 1                     # the invariant: a "?" does not exist
  # a dead /stats → a dead line on every tick, no [engine]
  out=$(wrun2 LCTL_FAUX_STATSFAIL=1 LCTL_WATCH_PORT=11435 \
    LCTL_WATCH_INTERVAL=0.01 LCTL_WATCH_TICKS=2); rc=$?
  [ "$rc" = 0 ] || return 1
  [ "$(grep -c 'unreachable' <<<"$out")" = 2 ] || return 1
  ! grep -q ' \[engine\] ' <<<"$out" || return 1
  # a dead /metrics with the rest alive → «—» in the metrics, the config
  #     alive, the queue depth-only («0 requests» — the capacity from
  #     /metrics)
  out=$(wrun2 LCTL_FAUX_PODMAN_LOGS="$fx/watch_log.txt" \
    LCTL_FAUX_STATS="$fx/watch_stats.json" LCTL_FAUX_METRICSFAIL=1 \
    LCTL_WATCH_PORT=11435 LCTL_WATCH_INTERVAL=0.01 LCTL_WATCH_TICKS=1); rc=$?
  [ "$rc" = 0 ] || return 1
  m1=$(grep ' \[metrics\] ' <<<"$out" | sed -n 1p)
  printf '%s' "$m1" | grep -qF 'gen — (avg) · 55.6 (last) tok/s | prefill — (avg) · — (last) tok/s | cache —' || return 1   # W3.3: gen-last = the done-line alive (the tick is not dead)
  printf '%s' "$m1" | grep -qF 'spec accepted 70.1 % · τ — tok/cycle | queue 0 requests | ttft — | generated —' || return 1
  e1=$(grep ' \[engine\] ' <<<"$out" | sed -n 1p)
  printf '%s' "$e1" | grep -qF 'uptime 52 min' || return 1
  ! grep -qi 'traceback' <<<"$out" || return 1
  return 0
}

# W2-cache-env (W3.2.1 p.5): the adapter's env seam — the cache budgets
#     «from the config» (the LCTL_WATCH_HIPFIRE_CACHE_RAM/DISK stub keys,
#     the way engine_watch_env delivers them from config.toml) + the disk
#     used BY SCANNING the fixture dir (a sparse file 3435973837 B =
#     3.2 GiB st_size + a 10 B file in a subdir — recursion); the render
#     «12.0 GiB (budget)» and «3.2 / 32.0 GiB (budget)». No keys → «—»
#     (covers scen_w2_plain). The w321-cache-env mutation (a cut of the
#     env line in collect) fails the scenario
scen_w2_cache_env() {
  new_stack w2cache; fresh_log
  # the tree under test — LCTL_TREE (the w321-cache-env mutation
  #     substitutes a copy): the panel runs from troot, the frame/fixtures
  #     — from ROOT
  local troot="${LCTL_TREE:-$ROOT}" \
        fx="$ROOT/engines/hipfire/tests/fixtures" out rc e1
  mkdir -p "$TMP/w2-cache/sub"
  python3 "$ROOT/engines/hipfire/tests/shims/make_w2_cache.py" "$TMP/w2-cache" || return 1
  out=$(timeout 120 env PATH="$FAUX_FULL:$PATH" \
    PYTHONPATH="$ROOT/core/py/watch" \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" \
    LCTL_WATCH_CONTAINER=hipfire \
    LCTL_FAUX_PODMAN_LOGS="$fx/watch_log.txt" \
    LCTL_FAUX_STATS="$fx/watch_stats.json" \
    LCTL_FAUX_METRICS="$fx/watch_metrics.txt" \
    LCTL_WATCH_PORT=11435 LCTL_WATCH_INTERVAL=0.01 LCTL_WATCH_TICKS=1 \
    LCTL_WATCH_HIPFIRE_CACHE_RAM=12884901888 \
    LCTL_WATCH_HIPFIRE_CACHE_DISK=34359738368 \
    LCTL_WATCH_HIPFIRE_CACHE_DIR="$TMP/w2-cache" \
    python3 "$troot/engines/hipfire/py/watch_tui.py" 2>&1); rc=$?
  [ "$rc" = 0 ] || { echo "DBG-w2cache rc=$rc: $(tail -3 <<<"$out")" >&2; return 1; }
  e1=$(grep ' \[engine\] ' <<<"$out" | sed -n 1p)
  printf '%s' "$e1" | grep -qF 'cache-ram 12.0 GiB (budget)' || return 1
  printf '%s' "$e1" | grep -qF 'cache-disk 3.2 / 32.0 GiB (budget)' || return 1
  return 0
}

# the section registration (the runner calls by the ADAPTER_FUNCS list)
# A11 the stub profiles (fix:stub-gate, the adapter side): the stubs are in
#     PROFILE_LIST, resolve to themselves, their files carry P_UNSUPPORTED
#     with the hipfire-specific reasons; the real profiles — no reason.
scen_a_stubs() {
  local out
  out=$(LCTL_TEST_ENGINE=hipfire hf 'echo "$PROFILE_LIST"') || return 1
  case "$out" in *qwen4-35b*inkling2-mini*) ;; *) return 1 ;; esac
  out=$(LCTL_TEST_ENGINE=hipfire hf 'echo "$(resolve_profile qwen4-35b)/$(resolve_profile inkling2-mini)/$(profile_unsupported_reason qwen3.8-27b)|$(profile_field inkling2-mini 4)"') || return 1
  [ "$out" = "qwen4-35b/inkling2-mini/|48" ] || return 1
  out=$(LCTL_TEST_ENGINE=hipfire hf 'profile_unsupported_reason qwen4-35b') || return 1
  printf '%s' "$out" | grep -q 'does not register Qwen4-35B-A3B' || return 1
  out=$(LCTL_TEST_ENGINE=hipfire hf 'profile_unsupported_reason inkling2-mini') || return 1
  printf '%s' "$out" | grep -q 'no Inkling-2 carrier' || return 1
  # glimmer — a stub with the hipfire reason (the 1.0 registry only), the RAM gate 40
  out=$(LCTL_TEST_ENGINE=hipfire hf 'echo "$(resolve_profile glimmer)|$(profile_field glimmer 4)|$(profile_unsupported_reason glimmer)"') || return 1
  [ "$out" = "glimmer|48|hipfire registers Muse Glimmer 1.0 only (muse-glimmer, arch 14); the 1.5 weights fail the Onyx chat-template rewrite at load (warpfront/hipfire#1392)" ] || return 1
}

ADAPTER_FUNCS+=" hipfire_scenarios"
hipfire_scenarios() {
  if scen_a_registry; then ok "A1: the registry/ids — resolve_profile canon+refusal, PROFILE_DEFAULT, the format fields"; else bad "A1 registry/ids"; fi
  if scen_a_health; then ok "A2: the health dialect — ok→healthy, loading_model→not healthy, garbage→1"; else bad "A2 health dialect"; fi
  if scen_a_smoke; then ok "A3: engine_smoke — 5 core_smoke requests (3 texts + stream + tools, fix:w42) via the faux curl, SMOKE: OK"; else bad "A3 smoke"; fi
  if scen_a_smoke_vision; then ok "A3v: the smoke vision gate — a vision.hfq in the set → the 6th request with an image_url, SMOKE: OK (fix:w43)"; else bad "A3v smoke-vision"; fi
  if scen_a_smoke_novision; then ok "A3n: the smoke without the tower — NO image_url (a text profile is not made more expensive, fix:w43; the w43 mutation stands on this scenario)"; else bad "A3n smoke-novision"; fi
  if scen_a_apply_profile; then ok "A4: engine_apply_profile qwen3.8-27b — the cfgset dflash/slots/ctx/vmm in the journal, rc 0"; else bad "A4 apply_profile"; fi
  if scen_a_route; then ok "A5: engine_check_route qwen3.8-27b — the \"route: multi_slot\" line"; else bad "A5 route"; fi
  if scen_a_status_lines; then ok "A6: the status lines — the hline (health/model/slots) and the JSON (profile/autostart)"; else bad "A6 status lines"; fi
  if scen_a_compose; then ok "A7: engine_write_compose — the goldens with name: hipfire, the journald log pin (fix:log-pin) + the DFlash wiring in compose.local.yml; the stage-8 contract: with a target directory the triple is written there, without an argument — the old place; OPS1: the ports line on the LCTL_BIND canon (the default 0.0.0.0, HIPFIRE_BIND removed), the .env carries LCTL_BIND"; else bad "A7 compose files"; fi
  if scen_a_bench_extras; then ok "A8: engine_bench_extras (stage 7) — the τ=13.18 from the logs into the JSON tau_s, ROUTE_SPEC, no tau → null"; else bad "A8 bench-extras"; fi
  if scen_a_route_cache; then ok "A9: the route cache (fix:route-cache-hipfire, EXP-018) — a stamp hit: ZERO log reads (ROUTE_HEALTH live); a stamp mismatch: ONE single-pass read + a re-store of the resolved snapshot; a non-stamp: the legacy snapshot, no store"; else bad "A9 route cache"; fi
  if scen_a_route_merge; then ok "A10: the single-pass merge positional semantics — a refusal LATER than staged clears the lanes, an earlier refusal leaves staged standing"; else bad "A10 route merge"; fi
  if scen_w2_panel; then ok "W2: the hipfire watch panel — ENGINE_WATCH_TUI exists (adapter.sh + the file + the engine_watch_env hook), the frame selfcheck 94/94 + the engine ${W2_CNT:-?} on the fixtures (health/stats/metrics, the \" | \" parser, the v2 scheme W3.3: the active window — gen-avg lat−ttft, the mean-of-rates prefill, the ttft dual, the τ window, the done-line gen-last + the done-parse, the hold semantics of the Δcount gates, the slot branch e1, the draft aggregate, the budgets, dead/an empty container)"; else bad "W2 panel selfcheck"; fi
  if scen_w2_plain; then ok "W2: the plain stream W3.2 — 3 ticks: [engine] (the uptime 52 min from /stats, mtp K=7, ctx 1 × 262 144 tok (tape 4), q8 (vmm), the budgets "-", lost hidden), [metrics] the shared block (gen —→1.7 and prefill-avg —→1.1: the W3.2.2/W3.2.4 freezes — type 1 "-", type 2 a recalculation on work, type 3 holds; prefill-last: an active >0 → a quiet one holds; cache 9.0k of 12.0k (75.0 %), τ 4.9 tok/cycle, queue 0 of 4, ttft 0.24 s, generated 5.0k), the live pulse +300/+500, the done pulse drafts +10 cycles/tick, the logs with -t (the stamp cut off), no "?"; a dead /stats → a dead line ×2; a dead /metrics → the metrics "-", queue "0 requests""; else bad "W2 plain stream W3.2"; fi
  if scen_w2_cache_env; then ok "W2-cache-env (W3.2.1 item 5): the adapter env seam — the cache budgets from the config (a RAM/DISK stub, the way engine_watch_env delivers them from config.toml) + the disk used BY SCANNING the fixture directory (a sparse 3.2 GiB st_size + a subdirectory): \"cache-ram 12.0 GiB (budget)\", \"cache-disk 3.2 / 32.0 GiB (budget)\"; without the keys — \"-\" (W2-plain)"; else bad "W2 cache-env budgets"; fi
  if scen_a_stubs; then ok "A11: the stubs (fix:stub-gate) — qwen4-35b/inkling2-mini in PROFILE_LIST, resolved as themselves, P_UNSUPPORTED with the hipfire reasons (qwen4 = flash-next only; no Inkling-2 carrier), the real profile without a reason"; else bad "A11 stubs"; fi
}
