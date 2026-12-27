# shellcheck shell=bash
# adapter_checks.sh — llmctl battery's halogen section (sourced by the
# tests/run_checks.sh runner; registers halogen_scenarios in
# ADAPTER_FUNCS). The halogen-dialect faux curl — a SEPARATE $FAUX_HAL dir
# (the FAUX_GUFO pattern): /health → JSON (engine_version/vision),
# /v1/models → the modalities, /slots → 2×262144, chat-completions → the
# model echo + SSE on stream:true (the core_smoke seams). The scenarios:
# the registry/pins (H1), the delivery (H2), the vision-on/off compose
# render (H3), the env render (H4), the health dialect/statuses (H5), the
# 5/6-request smoke (H6).

# the halogen-dialect faux curl — the $FAUX_HAL dir (see the header)
FAUX_HAL="$TMP/faux-hal"; mkdir -p "$FAUX_HAL"
for b in "$FAUX_FULL"/*; do ln -sf "$b" "$FAUX_HAL/$(basename "$b")" 2>/dev/null || true; done
cp "$ROOT/engines/halogen/tests/shims/curl" "$FAUX_HAL/curl"
chmod +x "$FAUX_HAL/curl"

# ── H1: the registry/pins — the ids, the fields 1-9, the ladder, the pin sums ──
scen_h1_registry() {
  local out
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$(resolve_profile flash)/$(resolve_profile qwen3.8-27b)/$(resolve_profile qwen4-35b)/$(resolve_profile inkling2-mini)/$(resolve_profile glimmer)"') || return 1
  [ "$out" = "flash/qwen3.8-27b/qwen4-35b/inkling2-mini/glimmer" ] || return 1
  LCTL_TEST_ENGINE=halogen hf 'resolve_profile 27b' >/dev/null 2>&1 && return 1   # a non-canonical id — rc 1
  LCTL_TEST_ENGINE=halogen hf 'resolve_profile nope' >/dev/null 2>&1 && return 1   # unknown — rc 1
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$PROFILE_DEFAULT|$PROFILE_LIST"') || return 1
  [ "$out" = "flash|flash qwen3.8-27b qwen4-35b inkling2-mini glimmer" ] || return 1   # the stubs listed (fix:stub-gate)
  # qwen3.8-27b: the fields (draft '-', the gate 56 = the 55.4 ledger EXP-015,
  # 2 slots, ctx 210000), the halogen_27b set, the refs not taken, the model
  # canon, the pool force FIT=0
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$(resolve_profile qwen3.8-27b)|$(profile_field qwen3.8-27b 1)|$(profile_field qwen3.8-27b 3)|$(profile_field qwen3.8-27b 4)|$(profile_field qwen3.8-27b 6)|$(profile_field qwen3.8-27b 7)|$(profile_field qwen3.8-27b 9)"') || return 1
  [ "$out" = "qwen3.8-27b|qwen38-27b-ht4.hgn|-|56|2|210000|-" ] || return 1
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$(profile_field qwen3.8-27b 2 | wc -w)|$(engine_model_set qwen3.8-27b)|$(ref_get qwen3.8-27b session)|$(model_id_canon qwen3.8-27b)"') || return 1
  [ "$out" = "8|halogen_27b||qwen3.8-27b" ] || return 1
  out=$(LCTL_TEST_ENGINE=halogen hf 'profile_src qwen3.8-27b; printf %s "${P_KV_POOL_FIT:-1}"') || return 1
  [ "$out" = "0" ] || return 1
  out=$(LCTL_TEST_ENGINE=halogen hf 'profile_src qwen3.8-27b; printf %s "${P_MAX_TOK:-32768}/${P_ADMIT_CHUNK:-0}"') || return 1
  [ "$out" = "16384/0" ] || return 1   # F45 (MAX_TOK) + F47 (ADMIT 0: an explicit value breaks the write-behind)
  # the solo 27b id is not resolvable (only the canonical ids resolve);
  # profile_ladder of a nonexistent file reads '-'
  LCTL_TEST_ENGINE=halogen hf 'resolve_profile nope2' >/dev/null 2>&1 && return 1
  out=$(LCTL_TEST_ENGINE=halogen hf 'profile_ladder 27b') || return 1
  [ "$out" = "-" ] || return 1
  out=$(LCTL_TEST_ENGINE=halogen hf 'weights_for halogen_27b | awk -F"|" "{s+=\$2} END{printf \"%.0f\", s+0}"') || return 1
  [ "$out" = "14730644964" ] || return 1
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$(set_file_role halogen_27b main)|$(set_file_role halogen_27b draft 2>/dev/null)|$(set_file_role halogen_27b mmproj)"') || return 1
  [ "$out" = "qwen38-27b-ht4.hgn||qwen38-27b-vision.hgn" ] || return 1
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$(model_id_canon qwen3.8-27b)|$(model_id_canon flash)"') || return 1
  [ "$out" = "qwen3.8-27b|qwen3.8-flash-next" ] || return 1
  # the sets are disjoint by file name — the cross-profile pull
  # (engine_pull_model scans halogen_flash + halogen_27b) relies on it
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$(weights_for halogen_flash | grep -c "^qwen38-27b-ht4")|$(weights_for halogen_27b | grep -c "^qwen38-flash-next-v2")"') || return 1
  [ "$out" = "0|0" ] || return 1
  # the registry fields: 1 main, 4 the 110 gate, 6 sessions=KV_SLOTS, 7 ctx, 8 the cache tiers, 9 '-' (an env config)
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$(profile_field flash 1)|$(profile_field flash 3)|$(profile_field flash 4)|$(profile_field flash 6)|$(profile_field flash 7)|$(profile_field flash 8)|$(profile_field flash 9)"') || return 1
  [ "$out" = "qwen38-flash-next-v2.hgn|qwen38-flash-next-drafter-r2-ht4.hgn|110|4|262144|0/68719476736|-" ] || return 1
  # field 2 — exactly 10 files (4 weights + 6 tokenizer), ladder '-', the ref not taken
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$(profile_field flash 2 | wc -w)|$(profile_ladder flash)|$(ref_get flash session)"') || return 1
  [ "$out" = "10|-|17.69" ] || return 1   # the refs taken 2026-11-26 (the agent-check live)
  # the model set is isolated from the gufo sets
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$(engine_model_set flash)"') || return 1
  [ "$out" = "halogen_flash" ] || return 1
  # the API model canon — an adapter constant (the agent's card does not change)
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$HALOGEN_MODEL_CANON"') || return 1
  [ "$out" = "qwen3.8-flash-next" ] || return 1
  # the pins: an int size, a 64-hex sha, the extended-set roles; the set's
  # sum — a carry trap: 120 297 030 276 B (4 weights + 6 tokenizer, HF
  # 2026-11-25)
  out=$(LCTL_TEST_ENGINE=halogen hf 'weights_for halogen_flash | awk -F"|" "{s+=\$2} END{printf \"%.0f\", s+0}"') || return 1
  [ "$out" = "120297030276" ] || return 1
  LCTL_TEST_ENGINE=halogen hf 'weights_for halogen_flash | awk -F"|" "{ if (\$2 !~ /^[0-9]+\$/ || \$3 !~ /^[0-9a-f]{64}\$/ || \$5 !~ /^(main|draft|mmproj|ngram|tokenizer)\$/) exit 1 }" || exit 1' >/dev/null 2>&1 || return 1
  # the roles: exactly one main (v2), exactly one mmproj, draft = drafter-r2-ht4
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$(set_file_role halogen_flash main)|$(set_file_role halogen_flash draft)|$(set_file_role halogen_flash mmproj)"') || return 1
  [ "$out" = "qwen38-flash-next-v2.hgn|qwen38-flash-next-drafter-r2-ht4.hgn|qwen38-flash-next-vision.hgn" ] || return 1
  # the contract globals: the image pin = the version (not latest), a fail-pattern set
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$ENGINE_VERSION|$ENGINE_IMAGE|$ENGINE_HEALTH_PATH|$ENGINE_FAIL_PATTERN"') || return 1
  [ "$out" = "0.25.0|ghcr.io/peonist-ai/halogen-flash-server:0.25.0|/health|fatal|refusing" ] || return 1
  return 0
}

# ── H2: the delivery — a file:// sha PASS, a SKIP by size, the tokenizer/ dirname,
#     an unknown pull → die; a SHA-MISMATCH with removal ──────────────────────
scen_h2_pins_download() {
  new_stack h2pins; fresh_log   # the own stack: do not inherit other scenarios' LCTL_TEST_STACK (G18 etc.)
  local d="$TMP/hpins" out rc
  rm -rf "$d"; mkdir -p "$d"
  local src="$d/src.bin"; printf 'halogen-pin-bytes' > "$src"
  local sha; sha=$(sha256sum "$src" | awk '{print $1}')
  LCTL_TEST_ENGINE=halogen MODELS_DIR="$d" hf "download_file \"file://$src\" \"$d/tok/pin.bin\" \$(stat -c %s \"$src\") $sha" >/dev/null 2>&1 || return 1
  cmp -s "$d/tok/pin.bin" "$src" || return 1            # the dirname (tok/) created by the pre-flight
  out=$(LCTL_TEST_ENGINE=halogen MODELS_DIR="$d" hf "download_file \"file://$src\" \"$d/tok/pin.bin\" \$(stat -c %s \"$src\") $sha" 2>&1) || return 1
  grep -qF 'SKIP: pin.bin' <<<"$out" || return 1          # a SKIP by size — no network
  local badsha; badsha="0000000000000000000000000000000000000000000000000000000000000000"
  LCTL_TEST_ENGINE=halogen MODELS_DIR="$d" hf "download_file \"file://$src\" \"$d/bad.bin\" 6 $badsha" >/dev/null 2>&1 && return 1
  [ ! -f "$d/bad.bin" ] || return 1                       # a SHA-MISMATCH → the file removed
  # a pull by name (the halogen_flash table) with a file:// mirror — fully
  #   offline: mirror-first substitutes the basename → the local
  #   chat_template.jinja fixture (the HF sha), the file lands in
  #   MODELS_DIR/tokenizer/; a PASS (sha OK)
  rm -rf "$d"; mkdir -p "$d/mirror" "$d/models"
  cp "$ROOT/engines/halogen/tests/fixtures/tokenizer_chat_template.jinja" "$d/mirror/chat_template.jinja"
  out=$(LCTL_TEST_ENGINE=halogen MODELS_DIR="$d/models" LCTL_MIRROR_BASE="file://$d/mirror" \
    hf 'engine_pull_model tokenizer/chat_template.jinja' 2>&1); rc=$?
  [ "$rc" = 0 ] && grep -qF 'PASS: chat_template.jinja (sha OK)' <<<"$out" \
    && cmp -s "$LCTL_TEST_STACK/.data/halogen/models/halogen_flash/tokenizer/chat_template.jinja" "$ROOT/engines/halogen/tests/fixtures/tokenizer_chat_template.jinja" || return 1
  # the cross-profile pull (fix:pull-set-resolution, 12-08): the ACTIVE
  #   profile is flash, the MODELS_DIR basename is halogen_qwen4_35b → the
  #   tokenizer file resolves over the QWEN4 table (its own bytes), not the
  #   flash one: the qwen4 generation_config.json is 201 B (flash's is 202)
  #   — the mirror fixture (the qwen4 bytes) passes only against the qwen4
  #   pin; the file lands in the qwen4 set dir, not the flash one
  rm -rf "$LCTL_TEST_STACK/.data/halogen/models/halogen_qwen4_35b" "$d/mirror2"; mkdir -p "$d/mirror2"
  cp "$ROOT/engines/halogen/tests/fixtures/tokenizer_generation_config_q4.json" "$d/mirror2/generation_config.json"
  out=$(LCTL_TEST_ENGINE=halogen LCTL_MIRROR_BASE="file://$d/mirror2" \
    hf 'set_models_dir qwen4-35b; engine_pull_model tokenizer/generation_config.json' 2>&1); rc=$?
  [ "$rc" = 0 ] && grep -qF 'PASS: generation_config.json (sha OK)' <<<"$out" \
    && cmp -s "$LCTL_TEST_STACK/.data/halogen/models/halogen_qwen4_35b/tokenizer/generation_config.json" "$ROOT/engines/halogen/tests/fixtures/tokenizer_generation_config_q4.json" \
    && [ ! -e "$LCTL_TEST_STACK/.data/halogen/models/halogen_flash/tokenizer/generation_config.json" ] || return 1
  # the 51.2G pin (ngram) — the pre-flight "low disk" BEFORE the traffic
  # (the pin resolved; curl was not called: the TMP disk is always < 51G)
  fresh_log
  out=$(LCTL_TEST_ENGINE=halogen MODELS_DIR="$d/models" hf 'engine_pull_model qwen38-flash-next-ngram.hgn' 2>&1); rc=$?
  [ "$rc" = 1 ] && grep -q 'low disk' <<<"$out" || return 1
  ! grep -q '^curl' "$FAUXLOG" || return 1
  # an unknown name → die
  LCTL_TEST_ENGINE=halogen MODELS_DIR="$d/models" hf 'engine_pull_model net-takogo.hgn' >/dev/null 2>&1 && return 1
  return 0
}

# ── H3: the compose render — the golden with env, the vision off/on (a file on disk),
#     the determinism, the target dir (the stage-8 contract) ─────────────────
scen_h3_compose() {
  local out
  new_stack h3; fresh_log
  # vision off: the sidecar not downloaded → an empty VISION_TOWER (a text-only raise)
  out=$(LCTL_TEST_ENGINE=halogen hf 'set_models_dir flash; halogen_render_compose flash; cat "$STACK_DIR/compose.yml"' 2>&1) || return 1
  printf '%s' "$out" | grep -qF 'name: halogen' || return 1
  printf '%s' "$out" | grep -qF 'ghcr.io/peonist-ai/halogen-flash-server:0.25.0' || return 1
  printf '%s' "$out" | grep -qF 'driver: journald' || return 1   # fix:log-pin (EXP-018/F48)
  printf '%s' "$out" | grep -qF 'HALOGEN_API_PORT: "11435"' || return 1   # fix:halogen-api-port — the inner front = the outer one (otherwise the health leads nowhere)
  printf '%s' "$out" | grep -qF 'HALOGEN_CHECKPOINT: "/models/qwen38-flash-next-v2.hgn"' || return 1
  printf '%s' "$out" | grep -qF 'HALOGEN_MODEL_ID: "qwen3.8-flash-next"' || return 1
  printf '%s' "$out" | grep -qF 'HALOGEN_KV_SLOTS: "4"' || return 1
  printf '%s' "$out" | grep -qF 'HALOGEN_CTX: "262144"' || return 1            # the explicit image default — the flash render does not change the behavior
  printf '%s' "$out" | grep -qF 'HALOGEN_KV_POOL_POSITIONS: "524288"' || return 1
  printf '%s' "$out" | grep -qF 'HALOGEN_KV_POOL_FIT: "1"' || return 1
  printf '%s' "$out" | grep -qF 'HALOGEN_MAX_TOK: "32768"' || return 1           # the explicit image default — the flash render does not change the behavior
  printf '%s' "$out" | grep -qF 'HALOGEN_ADMIT_CHUNK: "0"' || return 1            # 0 = the own chunk — otherwise the engine does not write the disk (F47)
  printf '%s' "$out" | grep -qF 'HALOGEN_VISION_TOWER: ""' || return 1
  printf '%s' "$out" | grep -qF '__BIND__:__PORT__:__PORT__' && return 1   # the placeholder unexpanded → the die branch did not pass
  printf '%s' "$out" | grep -qF '11435:11435' || return 1
  printf '%s' "$out" | grep -qF '/models:ro' || return 1
  # determinism: a re-render is byte-for-byte (the hook takes a DIR — stage 8)
  mkdir -p "$TMP/h3-t1" "$TMP/h3-t2"
  LCTL_TEST_ENGINE=halogen LCTL_FAUX_TMP="$TMP" hf 'halogen_render_compose flash "$LCTL_FAUX_TMP/h3-t1"' >/dev/null 2>&1 || return 1
  LCTL_TEST_ENGINE=halogen LCTL_FAUX_TMP="$TMP" hf 'halogen_render_compose flash "$LCTL_FAUX_TMP/h3-t2"' >/dev/null 2>&1 || return 1
  cmp -s "$TMP/h3-t1/compose.yml" "$TMP/h3-t2/compose.yml" || return 1
  # vision on: the sidecar on disk → VISION_TOWER "1"; the engine_write_compose target dir
  mkdir -p "$TMP/h3-target"
  out=$(LCTL_TEST_ENGINE=halogen LCTL_FAUX_TMP="$TMP" hf 'set_models_dir flash; : > "$MODELS_DIR/qwen38-flash-next-vision.hgn"; engine_write_compose "$LCTL_FAUX_TMP/h3-target"; cat "$LCTL_FAUX_TMP/h3-target/compose.yml"' 2>&1) || return 1
  printf '%s' "$out" | grep -qF 'HALOGEN_VISION_TOWER: "1"' || return 1
  # qwen3.8-27b: the pool force — ctx 210000, a 2×CTX pool, FIT=0 (EXP-015/F41)
  out=$(LCTL_TEST_ENGINE=halogen hf 'set_models_dir qwen3.8-27b; halogen_render_compose qwen3.8-27b; cat "$STACK_DIR/compose.yml"' 2>&1) || return 1
  printf '%s' "$out" | grep -qF 'HALOGEN_KV_SLOTS: "2"' || return 1
  printf '%s' "$out" | grep -qF 'HALOGEN_CTX: "210000"' || return 1
  printf '%s' "$out" | grep -qF 'HALOGEN_KV_POOL_POSITIONS: "420000"' || return 1
  printf '%s' "$out" | grep -qF 'HALOGEN_KV_POOL_FIT: "0"' || return 1
  printf '%s' "$out" | grep -qF 'HALOGEN_MAX_TOK: "16384"' || return 1
  printf '%s' "$out" | grep -qF 'HALOGEN_ADMIT_CHUNK: "0"' || return 1            # F47: 0 = the disk write-behind lives
  printf '%s' "$out" | grep -qF 'HALOGEN_MODEL_ID: "qwen3.8-27b"' || return 1
  return 0
}

# ── H4: the env render — the core LCTL_* canon + the HALOGEN_* display ───────
scen_h4_env() {
  new_stack h4; fresh_log
  local out
  out=$(LCTL_TEST_ENGINE=halogen hf 'set_models_dir flash; write_env flash qwen38-flash-next-v2.hgn; cat "$STACK_DIR/.env"' 2>&1) || return 1
  printf '%s' "$out" | grep -qF 'LCTL_ENGINE=halogen' || return 1
  printf '%s' "$out" | grep -qF 'LCTL_PROFILE=flash' || return 1
  printf '%s' "$out" | grep -qF 'LCTL_MODEL=qwen38-flash-next-v2.hgn' || return 1
  printf '%s' "$out" | grep -qF 'HALOGEN_MODELS=' || return 1
  printf '%s' "$out" | grep -qF 'HALOGEN_IMAGE=ghcr.io/peonist-ai/halogen-flash-server:0.25.0' || return 1
  return 0
}

# ── H5: the health dialect — engine_health_ok, route-info, the status lines ──
scen_h5_health() {
  local out rc
  # engine_health_ok: a non-empty body — ok, empty — a refusal (curl -f has already filtered the 5xx)
  LCTL_TEST_ENGINE=halogen hf 'printf "{\"status\":\"ok\"}" | engine_health_ok' >/dev/null 2>&1 || return 1
  LCTL_TEST_ENGINE=halogen hf 'printf "" | engine_health_ok' >/dev/null 2>&1 && return 1
  # route-info: the JSON /health + /v1/models + /slots → a line with the version/slots/ctx/vision
  out=$(LCTL_TEST_ENGINE=halogen LCTL_TEST_PATH="$FAUX_HAL:$PATH" hf 'halogen_route_info' 2>&1) || return 1
  printf '%s' "$out" | grep -qF 'route: halogen 0.25.0, slots 2, ctx 262144, vision on, input: text,image' || return 1
  # a nested version (the live /health 0.25.0: version.engine) — not a dict-repr in the line
  printf '{"status":"ok","version":{"api":"0.25.0","engine":"0.25.0"},"vision":{"enabled":true}}' > "$TMP/hal-health-nested.json"
  LCTL_FAUX_HAL_HEALTH_BODY="$TMP/hal-health-nested.json" \
    out=$(LCTL_TEST_ENGINE=halogen LCTL_TEST_PATH="$FAUX_HAL:$PATH" hf 'halogen_route_info' 2>&1) || return 1
  printf '%s' "$out" | grep -qF 'route: halogen 0.25.0,' || return 1
  printf '%s' "$out" | grep -qF "'api'" && return 1   # the dict-repr did not leak
  # engine_check_route: printing without die
  out=$(LCTL_TEST_ENGINE=halogen LCTL_TEST_PATH="$FAUX_HAL:$PATH" hf 'engine_check_route flash' 2>&1) || return 1
  printf '%s' "$out" | grep -qF 'route: halogen 0.25.0' || return 1
  # the server not answering → a warn, not die
  out=$(LCTL_TEST_ENGINE=halogen LCTL_FAUX_CURL_FAILALL=1 LCTL_TEST_PATH="$FAUX_HAL:$PATH" hf 'engine_check_route flash' 2>&1); rc=$?
  [ "$rc" = 0 ] && printf '%s' "$out" | grep -qF 'route unreachable' || return 1
  # the status line + JSON
  new_stack h5; fresh_log
  mkdir -p "$LCTL_TEST_STACK/.data/halogen/profiles/flash"
  out=$(LCTL_TEST_ENGINE=halogen LCTL_TEST_PATH="$FAUX_HAL:$PATH" hf 'engine_status_health' 2>&1) || return 1
  printf '%s' "$out" | grep -qF 'health: ok | profile: flash |' || return 1
  out=$(LCTL_TEST_ENGINE=halogen LCTL_TEST_PATH="$FAUX_HAL:$PATH" \
    PROFILE="flash" AUTO="enabled" WDOG="disabled" hf 'engine_status_json' 2>&1) || return 1
  printf '%s' "$out" | python3 -c '
import json, sys
d = json.load(sys.stdin)
assert d["engine"] == "halogen", d
assert d["profile"] == "flash", d
assert d["health"] == "ok", d
assert d["route"]["model"] == "qwen3.8-flash-next", d
assert d["route"]["slots"] == 2, d
assert d["route"]["context"] == 262144, d
assert d["autostart"] is True, d' || return 1
  return 0
}

# ── H6: the smoke — the model from the canon (not the log), the vision off → 5 requests,
#     the vision on (a sidecar on disk) → the 6th with image_url, SMOKE: OK ──
scen_h6_smoke() {
  local out rc n
  # vision off: the sidecar not downloaded — exactly 5 core_smoke requests (the fix:w42 pattern)
  new_stack h6off; fresh_log
  out=$(LCTL_TEST_ENGINE=halogen LCTL_SMOKE_RETRY_S=0 LCTL_TEST_PATH="$FAUX_HAL:$PATH" \
    hf 'set_models_dir flash; engine_smoke' 2>&1); rc=$?
  [ "$rc" = 0 ] && printf '%s' "$out" | grep -q 'SMOKE: OK' || return 1
  n=$(grep -c 'chat/completions' "$FAUXLOG")
  [ "$n" = 5 ] || return 1
  # the reasoning dialect: core_smoke carries none (ENGINE_SMOKE_REASONING), not off
  grep -qF '"reasoning_effort":"none"' "$FAUXLOG" || return 1
  ! grep -qF '"reasoning_effort":"off"' "$FAUXLOG" || return 1
  # the canon echo: the faux answers with the payload's model — the smoke validator cross-checked it
  grep -q '"model":"qwen3.8-flash-next"' "$FAUXLOG" || return 1
  # vision on: the sidecar on disk — the 6th request with image_url
  new_stack h6on; fresh_log
  out=$(LCTL_TEST_ENGINE=halogen LCTL_SMOKE_RETRY_S=0 LCTL_TEST_PATH="$FAUX_HAL:$PATH" \
    hf 'set_models_dir flash; : > "$MODELS_DIR/qwen38-flash-next-vision.hgn"; engine_smoke' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'SMOKE: OK' \
    && grep -q 'image_url' "$FAUXLOG" \
    && [ "$(grep -c 'chat/completions' "$FAUXLOG")" = 6 ]
}

# ── B1/B2 (F3): the bench hooks — the model from the canon; the extras — a /metrics snapshot ─
scen_h7_bench() {
  local out
  # bench_model: the canon constant (halogen has no load_completed in its log)
  out=$(LCTL_TEST_ENGINE=halogen hf 'engine_bench_model') || return 1
  [ "$out" = "qwen3.8-flash-next" ] || return 1
  # bench_extras: a /metrics snapshot + the ROUTE_* → JSON with the derivatives
  new_stack h7b; fresh_log
  out=$(LCTL_TEST_ENGINE=halogen LCTL_TEST_PATH="$FAUX_HAL:$PATH" \
    hf 'engine_bench_extras "$LCTL_FAUX_TMP"' 2>&1) || return 1
  printf '%s\n' "$out" | python3 -c '
import json, sys
d = json.load(sys.stdin)
assert d["route_spec"] == "halogen 0.25.0", d
assert d["slots"] == 2 and d["context"] == 262144, d
assert d["requests_total"] == 42, d
assert d["cache_hits_total"] == 30 and d["cache_misses_total"] == 10, d
assert d["cache_hit_pct"] == 75.0, d
assert d["draft_accept_pct"] == 80.0, d
assert d["kv_reserved_pct"] == 25.0, d
assert d["cache_disk_budget_bytes"] == 68719476736, d
assert "cumulative" in d["metrics_note"], d' || return 1
  grep -q '/metrics' "$FAUXLOG" || return 1
  return 0
}

# ── D1 (F3): doctor — the inventory, the honest .hgn types, the prompt cache, the gpu-lock ──
scen_h8_doctor() {
  local out d
  new_stack h8d; fresh_log
  d="$LCTL_TEST_STACK/.data/halogen/models/halogen_flash"
  mkdir -p "$d/tokenizer"
  cp "$ROOT/engines/halogen/tests/fixtures/tokenizer_chat_template.jinja" "$d/tokenizer/chat_template.jinja"
  out=$(LCTL_TEST_ENGINE=halogen LCTL_TEST_PATH="$FAUX_HAL:$PATH" hf 'engine_doctor' 2>&1) || return 1
  printf '%s' "$out" | grep -qF 'weights (set halogen_flash): inventory' || return 1
  printf '%s' "$out" | grep -qF 'present, size OK, sha OK' || return 1          # the honest sha (the fixture = the pin size)
  printf '%s' "$out" | grep -qF 'MISSING (pull: lctl pull halogen flash)' || return 1
  printf '%s' "$out" | grep -qF 'types are not checked: the .hgn format is closed' || return 1
  printf '%s' "$out" | grep -qF 'prompt-cache: entries 2 | RAM 114 MB | disk 1.0 / 64.0 GiB | hits 30 / misses 10' || return 1
  printf '%s' "$out" | grep -qF 'kv/queue: reserved 131072 / 524288 positions' || return 1
  printf '%s' "$out" | grep -qF 'gpu-lock' || return 1
  # an empty set — "no weights" without die
  out=$(LCTL_TEST_ENGINE=halogen LCTL_MODELS="$TMP/h8empty" LCTL_TEST_PATH="$FAUX_HAL:$PATH" \
    hf 'set_models_dir flash; engine_doctor' 2>&1) || return 1
  printf '%s' "$out" | grep -qF '(no weights — the type check skipped)' || return 1
  return 0
}

# ── W1h (F3b): the watch panel — a plain stream on the fixtures, dead, the selfcheck, ─
#     a run through the real dispatcher
LOGHAL="$TMP/glog-hal-tz"
cp "$ROOT/engines/halogen/tests/fixtures/glog-hal-tz.txt" "$LOGHAL"   # not with printf — the log contains "%"
M1="$ROOT/engines/halogen/tests/fixtures/hal-metrics-1.txt"
M2="$ROOT/engines/halogen/tests/fixtures/hal-metrics-2.txt"
HALHEALTH="$ROOT/engines/halogen/tests/fixtures/hal-health.json"
HALCACHE="$ROOT/engines/halogen/tests/fixtures/hal-cache.json"

wrun_hal() {  # stdout+stderr out; the env prefix set by the caller
  env PATH="$FAUX_HAL:$PATH" PYTHONPATH="$ROOT/core/py/watch" \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_WATCH_CONTAINER=halogen \
    "$@" python3 "$ROOT/engines/halogen/py/watch.py" 2>&1
}

scen_w1h_plain() {
  : # DBG
  new_stack w1h; fresh_log
  local out rc m1 m2
  out=$(wrun_hal LCTL_FAUX_HAL_HEALTH_BODY="$HALHEALTH" \
    LCTL_FAUX_HAL_CACHE_BODY="$HALCACHE" \
    LCTL_FAUX_METRICS_SEQ="$M1:$M2:$M2" LCTL_FAUX_PODMAN_LOGS="$LOGHAL" \
    LCTL_WATCH_PORT=8080 LCTL_WATCH_INTERVAL=0.01 LCTL_WATCH_TICKS=3 \
    LCTL_WATCH_CLOCK_BASE=995 LCTL_WATCH_CLOCK_STEP=5); rc=$?
  printf '%s' "$out" > /tmp/w1h-plain.out; cat "$FAUXLOG" >> /tmp/w1h-plain.out
  [ "$rc" = 0 ] || { echo "DBG-w1h rc=$rc: $(tail -3 <<<"$out")" >&2; return 1; }
  [ "$(grep -c '/metrics' "$FAUXLOG")" = 3 ] || return 1
  [ "$(grep -c '/health' "$FAUXLOG")" = 3 ] || return 1
  [ "$(grep -c '/cache' "$FAUXLOG")" = 1 ] || return 1   # the max_entries reserve — 1 request per session (an idle log without GET /cache)
  grep -q 'podman logs --tail 200 -t' "$FAUXLOG" || return 1   # the seed WITH -t (W3.2.1-D1)
  grep -q 'podman logs -t halogen' "$FAUXLOG" || return 1   # _boot_merge: the full scan without a limit, the reduction after (the gufo w38 mirror)
  local e1=$(grep ' \[engine\] ' <<<"$out" | sed -n 1p)
  printf '%s' "$e1" | grep -q 'uptime ' || return 1            # from the first -t stamp (the pin by presence)
  printf '%s' "$e1" | grep -qF 'spec mtp+ngram K=7 | ctx 4 × 262 144 tok | kv bf16 (16 bit)' || return 1
  printf '%s' "$e1" | grep -qF 'cache-ram 14 of 28 entries · 809 of ~1624 MB | cache-disk 3.7 / 64.0 GiB' || return 1   # the cap from the boot line (28×58 MiB)
  m1=$(grep ' \[metrics\] ' <<<"$out" | sed -n 1p)
  # tick1: (last) already alive (a line in the log seed — the «new line»
  #     gate, not a hold); (avg) — a session, no base → «—»
  printf '%s' "$m1" | grep -qF 'gen — (avg) · 67.0 (last) tok/s' || { printf '%s' "$out" > /tmp/w1h-plain.out; return 1; }
  printf '%s' "$m1" | grep -qF 'prefill — (avg) · 177.8 (last) tok/s' || { printf '%s' "$out" > /tmp/w1h-plain.out; return 1; }
  printf '%s' "$m1" | grep -qF 'cache 30.0k of 67.1k tok from cache (44.7 %)' || { printf '%s' "$out" > /tmp/w1h-plain.out; return 1; }
  printf '%s' "$m1" | grep -qF 'spec accepted 80.0 % · τ 2.3 tok/cycle' || { printf '%s' "$out" > /tmp/w1h-plain.out; return 1; }
  printf '%s' "$m1" | grep -qF 'ttft 1.00 s (avg) · — (win)' || { printf '%s' "$out" > /tmp/w1h-plain.out; return 1; }
  printf '%s' "$m1" | grep -qF 'generated 1.6k tok · prompt 67.1k' || { printf '%s' "$out" > /tmp/w1h-plain.out; return 1; }   # both cumulative (the gufo semantics)
  printf '%s' "$m1" | grep -qF 'queue 0 of 4 requests' || return 1
  m2=$(grep ' \[metrics\] ' <<<"$out" | sed -n 2p)
  # tick2: (avg) — the machine aggregate: Δtokens per wall second (the
  #     fake clock: the wall step is 5 s; fix:avg-wall)
  printf '%s' "$m2" | grep -qF 'gen 80.0 (avg) · 67.0 (last) tok/s' || { printf '%s' "$out" > /tmp/w1h-plain.out; return 1; }   # Δ400/wall Δ5s
  printf '%s' "$m2" | grep -qF 'prefill 3200.0 (avg) · 177.8 (last) tok/s' || { printf '%s' "$out" > /tmp/w1h-plain.out; return 1; }   # Δ16000/wall Δ5s — the aggregate
  printf '%s' "$m2" | grep -qF 'cache 46.0k of 99.1k tok from cache (46.4 %)' || { printf '%s' "$out" > /tmp/w1h-plain.out; return 1; }
  printf '%s' "$m2" | grep -qF 'accepted 83.3 % · τ 2.3 tok/cycle' || { printf '%s' "$out" > /tmp/w1h-plain.out; return 1; }   # the 2040/2450 cumulative
  printf '%s' "$m2" | grep -qF 'ttft 1.64 s (avg) · 8.00 s (win)' || { printf '%s' "$out" > /tmp/w1h-plain.out; return 1; }   # Δ8s/Δ1req
  printf '%s' "$m2" | grep -qF 'generated 2.0k tok · prompt 99.1k' || { printf '%s' "$out" > /tmp/w1h-plain.out; return 1; }
  printf '%s' "$m2" | grep -qF 'queue 1 of 4 requests' || return 1
  grep -qF 'decode +400 · prefill +16000 (tok/tick) · drafts +400 (draft tok/tick)' \
    <<<"$(grep ' \[speed\] ' <<<"$out" | sed -n 2p)" || return 1   # Δaccepted/prompt/draft
  ! grep -q '?' <<<"$out" || return 1                        # the W3 invariant: a "?" does not exist
  return 0
}

scen_w1h_dead() {
  new_stack w1hd; fresh_log
  local out rc
  out=$(wrun_hal LCTL_FAUX_CURL_FAILALL=1 \
    LCTL_WATCH_PORT=8080 LCTL_WATCH_INTERVAL=0.01 LCTL_WATCH_TICKS=3); rc=$?
  [ "$rc" = 0 ] || { printf '%s' "$out" > /tmp/w1h-dead.out; return 1; }
  [ "$(grep -c 'unreachable' <<<"$out")" = 3 ] || { printf '%s' "$out" > /tmp/w1h-dead.out; return 1; }   # exactly one line per tick
  [ "$(grep -c '/health' "$FAUXLOG")" = 3 ] || { printf '%s' "$out" > /tmp/w1h-dead.out; return 1; }   # a tick = 1 curl (health-first)
  [ "$(grep -c '/metrics' "$FAUXLOG")" = 0 ] || { printf '%s' "$out" > /tmp/w1h-dead.out; return 1; }  # fail-fast: a dead health → /metrics is not called
  [ "$(grep -c '/cache' "$FAUXLOG")" = 0 ] || { printf '%s' "$out" > /tmp/w1h-dead.out; return 1; }
  ! grep -qi 'traceback' <<<"$out" || { printf '%s' "$out" > /tmp/w1h-dead.out; return 1; }
  return 0
}

scen_w1h_selfcheck() {
  local troot="${LCTL_TREE:-$ROOT}" out rc
  out=$(LCTL_WATCH_SELFCHECK=1 PYTHONPATH="$troot/core/py/watch" \
    timeout 120 python3 "$troot/engines/halogen/py/watch.py" 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'selfcheck: 109/109 ok' \
    && printf '%s' "$out" | grep -q 'selfcheck engine: 46/46 ok' || return 1
  return 0
}

scen_w1h_dispatcher() {
  new_stack w1disp; fresh_log
  local out rc
  out=$(env PATH="$FAUX_HAL:$PATH" HOME="$TMP/home" USER=tester \
    LCTL_DIR="$LCTL_TEST_STACK" LCTL_ENGINE=halogen \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" \
    LCTL_FAUX_PODMAN_LOGS="$LOGHAL" LCTL_FAUX_HAL_HEALTH_BODY="$HALHEALTH" \
    LCTL_FAUX_METRICS="$M1" \
    LCTL_WATCH_TICKS=1 \
    bash "$ROOT/lctl" watch --interval 1 2>&1); rc=$?
  [ "$rc" = 0 ] || { echo "DBG-w1hdisp rc=$rc: $(tail -4 <<<"$out")" >&2; return 1; }
  printf '%s' "$out" | grep -q ' \[engine\] ' || return 1
  return 0
}

# ── G3h (F3c): agent-check — cmp_ref, happy (the references not taken → WARNs), ──
#     fail (cache_n=0 → FAIL rc 1)
scen_g3h_cmp_ref() {
  local v
  v=$(LCTL_TEST_ENGINE=halogen hf 'cmp_ref "label" "3.20" ""') || return 1
  [[ "$v" == 'WARN: label 3.2s — the reference not taken (EXP-007)' ]] || return 1
  v=$(LCTL_TEST_ENGINE=halogen hf 'cmp_ref "label" "3.20" "3.00"') || return 1
  [[ "$v" == 'PASS: label 3.2s (the reference 3.0s)' ]] || return 1
  v=$(LCTL_TEST_ENGINE=halogen hf 'cmp_ref "label" "4.50" "3.00" "check cache"') || return 1
  [[ "$v" == 'WARN: label 4.5s — a regression >25% vs 3.0s (check cache)' ]] || return 1
  return 0
}

scen_g3h_agent() {
  new_stack g3hac1; fresh_log
  LCTL_TEST_ENGINE=halogen hf 'hf_up_locked' >/dev/null 2>&1 || return 1
  local out rc
  out=$(LCTL_TEST_ENGINE=halogen LCTL_SMOKE_RETRY_S=0 \
    LCTL_FAUX_CURL_CACHEN=42 LCTL_FAUX_PORTOPEN=1 LCTL_TEST_PATH="$FAUX_HAL:$PATH" \
    hf 'engine_agent_check' 2>&1); rc=$?
  [ "$rc" = 0 ] || { printf '%s\n' "$out" | tail -25 >&2; return 1; }
  printf '%s' "$out" | grep -q 'AGENT-CHECK: PASS=4 WARN=0 FAIL=0' || return 1   # the flash refs taken (2026-11-26) — the facade walls 0.0 in the ±25% window
  printf '%s' "$out" | grep -q 'PASS: the 15-turn session' \
    && printf '%s' "$out" | grep -q 'PASS: follow-up 25k' \
    && printf '%s' "$out" | grep -q 'PASS: \[doc 25k\] q2' \
    && printf '%s' "$out" | grep -q 'PASS: restart-restore' || return 1
  printf '%s' "$out" | grep -q 'restore: cache_n=42 — the disk-restore works' || return 1
  printf '%s' "$out" | grep -q 'restart-restore RESTARTS the container' || return 1
  printf '%s' "$out" | grep -q 'CHECK followup k5=' && printf '%s' "$out" | grep -q 'CHECK docq q2=' || return 1
  [ "$(grep -c 'chat/completions' "$FAUXLOG")" = 25 ] || return 1   # stage1 24 + stage2 1
  [ ! -f "$LCTL_TEST_STACK/.data/halogen/logs/agent-check-restore.json" ] || return 1
  return 0
}

scen_g3h_agent_fail() {
  new_stack g3hac2; fresh_log
  LCTL_TEST_ENGINE=halogen hf 'hf_up_locked' >/dev/null 2>&1 || return 1
  local out rc
  out=$(LCTL_TEST_ENGINE=halogen LCTL_SMOKE_RETRY_S=0 \
    LCTL_FAUX_CURL_CACHEN=0 LCTL_FAUX_PORTOPEN=1 LCTL_TEST_PATH="$FAUX_HAL:$PATH" \
    hf 'engine_agent_check' 2>&1); rc=$?
  [ "$rc" = 1 ] || { printf '%s\n' "$out" | tail -8 >&2; return 1; }
  printf '%s' "$out" | grep -q 'AGENT-CHECK: PASS=4 WARN=0 FAIL=1' || return 1
  printf '%s' "$out" | grep -q 'FAIL: the disk-restore did not work (cache_n=0)' || return 1
  return 0
}

# the section registration (the runner calls by the ADAPTER_FUNCS list)
# H9 the stub profiles (fix:stub-gate, the adapter side): the stubs are in
#     PROFILE_LIST, resolve to themselves, their files carry P_UNSUPPORTED
#     with the halogen-specific reasons; the real profiles — no reason.
scen_h_stubs() {
  local out
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$PROFILE_LIST"') || return 1
  case "$out" in *qwen4-35b*inkling2-mini*) ;; *) return 1 ;; esac
  # qwen4-35b is REAL since 2026-12-08 (the halogen_qwen4_35b set) — no reason, RAM 58 (the start ledger)
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$(resolve_profile qwen4-35b)/$(resolve_profile inkling2-mini)/$(profile_unsupported_reason flash)|$(profile_field qwen4-35b 4)|$(engine_model_set qwen4-35b)"') || return 1
  [ "$out" = "qwen4-35b/inkling2-mini/|58|halogen_qwen4_35b" ] || return 1
  out=$(LCTL_TEST_ENGINE=halogen hf 'profile_unsupported_reason qwen4-35b') || return 1
  [ -z "$out" ] || return 1   # qwen4-35b is a real profile now — no reason
  out=$(LCTL_TEST_ENGINE=halogen hf 'profile_unsupported_reason inkling2-mini') || return 1
  printf '%s' "$out" | grep -q '0.20.7-inkling-preview' || return 1
  # glimmer — a stub with the halogen reason (no Muse Glimmer engine), the RAM gate 40
  out=$(LCTL_TEST_ENGINE=halogen hf 'echo "$(resolve_profile glimmer)|$(profile_field glimmer 4)|$(profile_unsupported_reason glimmer)"') || return 1
  [ "$out" = "glimmer|48|halogen has no Muse Glimmer engine (its checkpoints are flash-next, qwen3.8-27b and qwen4-35b); a Loom package of the model is not wired in llmctl" ] || return 1
}

ADAPTER_FUNCS+=" halogen_scenarios"
# ── H10: the canon engine switch — the panel re-execs `lctl watch` when the
#    canon's LCTL_ENGINE changes (fix:watch-canon-switch; the frame stops in
#    tick_done, main_loop re-execs LCTL_SELF after the streamer is stopped,
#    --interval preserved) ──
scen_w0_canon_switch() {
  local d stub canon out rc troot="${LCTL_TREE:-$ROOT}"
  d="$TMP/w0-canon"; rm -rf "$d"; mkdir -p "$d"
  canon="$d/env"; stub="$d/stub-lctl"
  printf 'LCTL_ENGINE=gufo\nLCTL_PROFILE=flash\n' > "$canon"
  printf '#!/bin/sh\nprintf "%%s\\n" "$*" > "%s/exec.args"\n' "$d" > "$stub"
  chmod +x "$stub"
  out=$(PATH="$FAUX_HAL:$PATH" PYTHONPATH="$troot/core/py/watch" \
    LCTL_WATCH_ENGINE=halogen LCTL_WATCH_CANON="$canon" LCTL_SELF="$stub" \
    LCTL_WATCH_CONTAINER=halogen LCTL_WATCH_PORT=11435 LCTL_WATCH_INTERVAL=0.01 \
    LCTL_WATCH_TICKS=1 timeout 60 python3 "$troot/engines/halogen/py/watch.py" 2>&1); rc=$?
  [ "$rc" = 0 ] || { echo "rc=$rc"; printf '%s\n' "$out" | tail -3; return 1; }
  printf '%s' "$out" | grep -q 'restarting lctl watch' || return 1
  [ -f "$d/exec.args" ] || return 1   # the stub was exec'd (the process replacement)
  grep -q 'watch' "$d/exec.args" && grep -q 'interval' "$d/exec.args" || return 1
  return 0
}

halogen_scenarios() {
  # on LCTL_HDBG=1 a failed scenario is re-run with an output tail (stderr)
  local _d=${LCTL_HDBG:-}
  if scen_h1_registry; then ok "H1: the halogen registry — the flash+qwen3.8-27b profiles (the aliases, the fields 1-9 of both, the 110/90 gates, the 120297030276/14730644964 sets, the roles, the flash/qwen3.8-27b model_id_canon), the image pin = 0.25.0"; else bad "H1 registry/pins"; [ -n "$_d" ] && scen_h1_registry 2>&1 | tail -20 >&2; fi
  if scen_h2_pins_download; then ok "H2: the delivery — file:// PASS sha, a SKIP by size, the tokenizer/ dirname by the pre-flight, a SHA-MISMATCH with removal, a pull by name (unknown → die), a cross-profile pull (fix:pull-set-resolution — the MODELS_DIR set wins over cur_profile: the qwen4 tokenizer is not the flash bytes)"; else bad "H2 delivery"; [ -n "$_d" ] && scen_h2_pins_download 2>&1 | tail -15 >&2; fi
  if scen_h3_compose; then ok "H3: the compose golden — name: halogen, the journald log pin (fix:log-pin), the env literals (CHECKPOINT/MODEL_ID/KV_SLOTS), the port 11435:11435, /models:ro, vision off→empty/on→\"1\" (a file on disk), the determinism, a target directory (stage 8)"; else bad "H3 compose render"; [ -n "$_d" ] && scen_h3_compose 2>&1 | tail -15 >&2; fi
  if scen_h4_env; then ok "H4: the env render — the LCTL_* canon + the HALOGEN_* display (MODELS/IMAGE)"; else bad "H4 env"; fi
  if scen_h5_health; then ok "H5: the health dialect — engine_health_ok (an empty body = a refusal), the route info from /health+/v1/models+/slots (the version/slots/ctx/vision/modalities), no answer → a warn, hline+JSON"; else bad "H5 health"; [ -n "$_d" ] && scen_h5_health 2>&1 | tail -25 >&2; fi
  if scen_h6_smoke; then ok "H6: the smoke — the model from the canon (the HALOGEN_MODEL_ID echo), vision off → 5 requests, vision on → the 6th with an image_url (the w43 parity), SMOKE: OK"; else bad "H6 smoke"; fi
  if scen_h7_bench; then ok "B1/B2 (F3): the bench — the model from the canon constant; the extras — a /metrics snapshot + the ROUTE_* with the derivatives (cache 75.0, draft 80.0, kv 25.0), the curl in the journal"; else bad "B1/B2 bench"; [ -n "$_d" ] && scen_h7_bench 2>&1 | tail -20 >&2; fi
  if scen_h8_doctor; then ok "D1 (F3): the doctor — the sha inventory (PASS/MISSING), the honest .hgn types, the live prompt-cache (/metrics: entries/RAM/disk 1.0/64.0/hits), kv/queue, the gpu-lock, an empty set without die"; else bad "D1 doctor"; [ -n "$_d" ] && scen_h8_doctor 2>&1 | tail -20 >&2; fi
  if scen_w1h_plain; then ok "W1h (F3b, the calibration): the panel plain ×3 ticks — the engine (mtp+ngram K=7, the cache-ram N of 28 entries·a reserve from /cache once per session, the gauges from /metrics), the metrics tick1 (last) alive from the req line (gen 67.0/prefill 177.8/τ 2.3/cache 44.7 %/the ttft cumulative 1.00s), tick2 (avg) — the wall aggregate (fix:avg-wall) (80.0/3200.0/cache 46.4 %/the ttft window 8.00s/generated 400), the pulses decode+400/prefill+16000/drafts+400 (draft tok/tick), no \"?\""; else bad "W1h plain"; [ -n "$_d" ] && scen_w1h_plain 2>&1 | tail -20 >&2; fi
  if scen_w1h_dead; then ok "W1h dead — exactly 3 \"unreachable\" lines, no traceback"; else bad "W1h dead"; fi
  if scen_w1h_selfcheck; then ok "W1h selfcheck — the frame 109/109 + the engine 46/46 (fix:queue-deferred + fix:avg-wall cks)"; else bad "W1h selfcheck"; fi
  if scen_w1h_dispatcher; then ok "W1h dispatcher — lctl watch exec's the panel (ENGINE_WATCH_TUI, engine_watch_env → the frame PYTHONPATH), the stream rc 0"; else bad "W1h dispatcher"; [ -n "$_d" ] && scen_w1h_dispatcher 2>&1 | tail -12 >&2; fi
  if scen_g3h_cmp_ref; then ok "G3h (F3c): cmp_ref halogen — a reference not taken → WARN, the ±25% window → PASS, a regression → WARN+hint"; else bad "G3h cmp_ref"; fi
  if scen_g3h_agent; then ok "G3h the agent-check happy — 25 chat POSTs (stage1 24 + stage2 1), the flash refs → PASS=4 WARN=0 FAIL=0 rc 0, the state file removed, the restore cache_n verdict"; else bad "G3h agent"; [ -n "$_d" ] && scen_g3h_agent 2>&1 | tail -20 >&2; fi
  if scen_g3h_agent_fail; then ok "G3h the agent-check fail — cache_n=0 → a FAIL line, rc 1"; else bad "G3h agent-fail"; [ -n "$_d" ] && scen_g3h_agent_fail 2>&1 | tail -12 >&2; fi
  if scen_h_stubs; then ok "H9: the stub-gate data (fix:stub-gate) — qwen4-35b is REAL since 2026-12-08 (the halogen_qwen4_35b set, no reason, RAM 58 = the start ledger), inkling2-mini stays the stub (the inkling preview tag), the real profiles without a reason"; else bad "H9 stubs"; fi
  if scen_w0_canon_switch; then ok "H10: the canon switch — the watch panel re-execs lctl watch when the canon's LCTL_ENGINE changes (fix:watch-canon-switch: tick_done stops, main_loop execs LCTL_SELF with --interval after the streamer is stopped)"; else bad "H10 canon switch"; fi
}
