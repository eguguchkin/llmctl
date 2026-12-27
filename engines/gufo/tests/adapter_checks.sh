# shellcheck shell=bash
# adapter_checks.sh — llmctl battery's gufo section (sourced by the
# tests/run_checks.sh runner; the engines/*/ order does not matter: the
# gufo faux curl lives in a SEPARATE $FAUX_GUFO dir — symlinks to
# $FAUX_FULL + its own curl superset; the scenarios call it via
# LCTL_TEST_PATH="$FAUX_GUFO:$PATH", the hipfire FAUX_FULL is not
# clobbered). The gufo curl — a SUPERSET of the hipfire dialect: /health →
# the hipfire ok-JSON, /ready → rc 0, /metrics → fixtures/SEQ,
# chat-completions → content-JSON (+TIMINGS/reuse/EMPTYN — the
# agent-check/smoke seams). The adapter scenarios: the 9-field registry/
# aliases/pins (G0), compose+serve_args+the probe ladder (G1), the health
# dialect+doctor (G2), agent-check+switch (G3), the watch stream (W1) —
# the task 3.1 §4 contracts.

# the gufo-dialect faux curl — the $FAUX_GUFO dir (see the header)
FAUX_GUFO="$TMP/faux-gufo"; mkdir -p "$FAUX_GUFO"
for b in "$FAUX_FULL"/*; do ln -sf "$b" "$FAUX_GUFO/$(basename "$b")"; done
cp "$ROOT/engines/gufo/tests/shims/curl" "$FAUX_GUFO/curl"
chmod +x "$FAUX_GUFO/curl"

# ── the engine fixture logs (the IX/FX windows format: event=load_completed …) ─
GLOGOK="$TMP/glog-ok"
printf 'event=listening address=http://0.0.0.0:8080\nspeculative=dflash2 draft ready\n' > "$GLOGOK"
printf 'event=load_completed speculative=dflash2 sessions=1 context_tokens=262144 model=qwen3.8-27b-IQ4_XS-pure\n' >> "$GLOGOK"
GLOG1638="$TMP/glog-1638"    # the successful 163840 step (the request vs fact reconciliation)
printf 'event=load_completed speculative=dflash2 sessions=2 context_tokens=163840 model=qwen3.8-27b-IQ4_XS-pure\n' > "$GLOG1638"
GLOG196="$TMP/glog-196"
printf 'event=load_completed speculative=dflash2 sessions=2 context_tokens=196608 model=qwen3.8-27b-IQ4_XS-pure\n' > "$GLOG196"
GLOGFAIL="$TMP/glog-fail"    # a refused step (load_failed → the early probe exit)
printf 'event=listening address=http://0.0.0.0:8080\nmodel load error: OOM\n event=load_failed reason=oom\n' > "$GLOGFAIL"
# 2.1-F3 (EXP-005 live): a name WITH SPACES in the middle of a load_completed line
GLOGSP="$TMP/glog-spaces"
printf 'event=listening address=http://0.0.0.0:8080\n' > "$GLOGSP"
printf '2026-11-17 [INFO] [loader] event=load_completed kind=text elapsed_ms=97399 monotonic_us=622886939311 model=Qwen3.8 Flash Next sessions=2 context_tokens=262144 speculative=mtp draft_limit=7 disk_cache=enabled rss_mib=2648\n' >> "$GLOGSP"
GLOGCONF="$TMP/glog-conf"    # a configured line (doctor/status)
printf '2026-11-18 07:27:02 [INFO] [cache] schema=component-cache-v1 event=configured sessions=1 ram_cache=on capacity_bytes=12884901888 automatic_bytes=4294967296 disk_capacity_bytes=68719476736\n' > "$GLOGCONF"

# ── the adapter scenarios (return 0 = all the asserts hold) ─────────────────

# G0-registry: the fields 1–9 = the task 3.1 §1.1 literals; the resolve
# (canonical only); the ladders; ref_get (EXP-007 verbatim); the
# default; the pin sums (OQ-3: flash = 111 334 654 778 B — catches a pin
# carry typo)
scen_g0_registry() {
  local out
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "$(resolve_profile qwen3.8-27b)/$(resolve_profile flash)/$(resolve_profile qwen4-35b)/$(resolve_profile inkling2-mini)/$(resolve_profile glimmer)"') || return 1
  [ "$out" = "qwen3.8-27b/flash/qwen4-35b/inkling2-mini/glimmer" ] || return 1
  LCTL_TEST_ENGINE=gufo hf 'resolve_profile 27b-parallel' >/dev/null 2>&1 && return 1   # a non-canonical id — rc 1
  LCTL_TEST_ENGINE=gufo hf 'resolve_profile nope' >/dev/null 2>&1 && return 1   # unknown — rc 1
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "$PROFILE_DEFAULT"') || return 1
  [ "$out" = "qwen3.8-27b" ] || return 1
  # qwen3.8-27b — the identity fields 1|2|9 (w43-vision: field 2 carries the mmproj,
  # field 9 — @MMPROJ@; the fields 6-8 are checked above)
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "$(profile_field qwen3.8-27b 1)|$(profile_field qwen3.8-27b 2)|$(profile_field qwen3.8-27b 9)"') || return 1
  [ "$out" = "qwen3.8-27b-IQ4_XS-pure.gguf|qwen3.8-27b-IQ4_XS-pure.gguf mmproj-BF16.gguf|--speculative dflash2 --dflash-model @DRAFT@ --mmproj @MMPROJ@ --log-progress --served-model-name qwen3.8-27b --served-model-name Qwen3.8-27B --served-model-name qwen3.8:27b-mq4-xts" ] || return 1
  # qwen3.8-27b — the key fields
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "$(profile_field qwen3.8-27b 6)|$(profile_field qwen3.8-27b 7)|$(profile_field qwen3.8-27b 8)"') || return 1
  [ "$out" = "2|210000|12884901888/68719476736" ] || return 1
  # flash — the shard list (6 files with the mmproj), the draft in field 3, the 110 threshold
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "$(profile_field flash 4)|$(profile_field flash 6)|$(profile_field flash 7)|$(profile_field flash 2 | wc -w)"') || return 1
  [ "$out" = "110|2|131072|6" ] || return 1
  # the ladders
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "[$(profile_ladder 27b)] [$(profile_ladder qwen3.8-27b)] [$(profile_ladder flash)]"') || return 1
  [ "$out" = "[-] [210000 196608 163840 131072] [262144 229376 196608 163840 131072]" ] || return 1
  # the EXP-007 references verbatim; the deleted solo 27b and qwen3.8-27b — not taken ('')
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "$(ref_get 27b session)/$(ref_get 27b followup)/$(ref_get 27b docq)/$(ref_get 27b restore)/$(ref_get flash session)/$(ref_get qwen3.8-27b session)"') || return 1
  [ "$out" = "////17.22/" ] || return 1
  # the pin sums: the flash main roles = 111 334 654 778 B (SPEC §5, OQ-3 —
  # catches a pin carry typo); with mmproj+dflash2-draft = 112 604 322 426; the full 27b = 15 677 391 456 + mmproj 931 146 432 = 16 608 537 888
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "$(weights_for flash | awk -F"|" "\$5==\"main\"{s+=\$2} END{printf \"%.0f\", s+0}")|$(set_total_bytes flash)|$(set_total_bytes 27b)"') || return 1
  [ "$out" = "111334654778|112604322426|16608537888" ] || return 1
  LCTL_TEST_ENGINE=gufo hf 'for s in 27b flash qwen4_35b inkling2_mini glimmer; do weights_for "$s" | awk -F"|" "{ if (\$2 !~ /^[0-9]+\$/ || \$3 !~ /^[0-9a-f]{64}\$/ || \$5 !~ /^(main|draft|mtp|mmproj)\$/) exit 1 }" || exit 1; done' >/dev/null 2>&1 || return 1
  # qwen4_35b: 2 shards + mmproj + draft = 37 382 543 136 B; the serve
  #     line — dflash2 with --dflash-model, 4 sessions
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "$(set_total_bytes qwen4_35b)|$(serve_args qwen4-35b 4 262144 | grep -cE "speculative dflash2|dflash-model")"') || return 1
  [ "$out" = "37382543136|1" ] || return 1
  # glimmer: main + dflash2 draft + mmproj = 21 423 047 072 B (catches a
  #     pin carry typo); the RAM gate 53, the glimmer set
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "$(set_total_bytes glimmer)|$(profile_field glimmer 4)|$(engine_model_set glimmer)|$(profile_ladder glimmer)"') || return 1
  [ "$out" = "21423047072|56|glimmer|524288 393216 262144 196608 163840" ] || return 1
  return 0
}

# G0-pins/delivery: download_file file:// — a sha PASS / a SKIP by size /
 #     a SHA-MISMATCH with removal / the pre-flight "low disk";
#     engine_pull_model resolves the pin by name (an unknown → die)
scen_g0_pins_download() {
  local d="$TMP/gdl" out rc sha1 sha2
  rm -rf "$d"; mkdir -p "$d"
  printf 'pin-content-fixture-bytes' > "$d/pin.gguf"
  sha1=$(sha256sum "$d/pin.gguf" | awk '{print $1}')
  printf 'other-content' > "$d/other.gguf"
  sha2=$(sha256sum "$d/other.gguf" | awk '{print $1}')
  # a PASS: file:// + the right sha
  out=$(LCTL_TEST_ENGINE=gufo hf "download_file 'file://$d/pin.gguf' '$d/D1.gguf' 25 $sha1" 2>&1); rc=$?
  [ "$rc" = 0 ] && grep -q 'PASS: D1.gguf (sha OK)' <<<"$out" && cmp -s "$d/pin.gguf" "$d/D1.gguf" || return 1
  # a SKIP: the dest is already pin-sized — the network not touched (no curl in the log)
  fresh_log
  out=$(LCTL_TEST_ENGINE=gufo hf "download_file 'file://$d/pin.gguf' '$d/D1.gguf' 25 $sha1" 2>&1); rc=$?
  [ "$rc" = 0 ] && grep -q 'SKIP: D1.gguf' <<<"$out" && ! grep -q curl <<<"$out" || return 1
  # a SHA-MISMATCH: the content is wrong → dest+part removed, rc 1
  out=$(LCTL_TEST_ENGINE=gufo hf "download_file 'file://$d/other.gguf' '$d/D2.gguf' 13 $sha1" 2>&1); rc=$?
  [ "$rc" = 1 ] && grep -q 'SHA-MISMATCH' <<<"$out" && [ ! -f "$d/D2.gguf" ] && [ ! -f "$d/D2.gguf.part" ] || return 1
  # a space shortage: the pin exceeds the free space — a refusal BEFORE the traffic (curl not called)
  fresh_log
  out=$(LCTL_TEST_ENGINE=gufo hf "download_file 'file://$d/pin.gguf' '$d/D3.gguf' 999999999999 $sha1" 2>&1); rc=$?
  [ "$rc" = 1 ] && grep -q 'low disk' <<<"$out" && ! grep -q '^curl' "$FAUXLOG" || return 1
  # engine_pull_model: a pin by name — the profile resolves to the set and
  # the pin to the delivery (download_file's mechanics — covered above);
  # the delivery result itself is not asserted (the hf frame re-derives
  # MODELS_DIR from the canon, so the destination depends on the box).
  out=$(LCTL_TEST_ENGINE=gufo hf 'engine_pull_model Qwen3.8-27B-DFlash2-Q4_K_M.gguf 27b' 2>&1 || true)
  grep -q 'pulling model Qwen3.8-27B-DFlash2-Q4_K_M.gguf (set 27b)' <<<"$out" || return 1
  out=$(LCTL_TEST_ENGINE=gufo hf 'engine_pull_model net-takogo.gguf 27b' 2>&1); rc=$?
  [ "$rc" = 1 ] && grep -q 'not found in the 27b set' <<<"$out" || return 1
  return 0
}

 # G0-check_types: green (ffn IQ4_XS)/red (ffn IQ2_S)/"nothing to check"
#     on the gguf_* fixtures (legacy copies)
scen_g0_check_types() {
  local d="$TMP/gct" out rc
  rm -rf "$d"; mkdir -p "$d/27b"
  cp "$ROOT/engines/gufo/tests/fixtures/gguf_ffn_iq4_xs.gguf" "$d/27b/qwen3.8-27b-IQ4_XS-pure.gguf"
  out=$(LCTL_TEST_ENGINE=gufo LCTL_MODELS="$d" hf 'check_types 27b' 2>&1); rc=$?
  [ "$rc" = 0 ] && grep -q 'green — set 27b is loadable' <<<"$out" || return 1
  cp "$ROOT/engines/gufo/tests/fixtures/gguf_ffn_iq2_s.gguf" "$d/27b/qwen3.8-27b-IQ4_XS-pure.gguf"
  out=$(LCTL_TEST_ENGINE=gufo LCTL_MODELS="$d" hf 'check_types 27b' 2>&1); rc=$?
  [ "$rc" = 1 ] && grep -q 'RED' <<<"$out" || return 1
  rm -rf "$d/27b"; mkdir -p "$d/27b"
  out=$(LCTL_TEST_ENGINE=gufo LCTL_MODELS="$d" hf 'check_types 27b' 2>&1); rc=$?
  [ "$rc" = 1 ] && grep -q 'nothing to check' <<<"$out" || return 1
  return 0
}

# G1-serve_args: the qwen3.8-27b canon byte-for-byte (task 3.1 §1.3);
#     flash — the role tokens and the cache tiers; purity; a
#     foreign token → die
scen_g1_serve_args() {
  local a1 a2 r out
  a1=$(LCTL_TEST_ENGINE=gufo hf 'serve_args qwen3.8-27b 2 196608') || return 1
  [ "$a1" = "gufo serve llm --host 0.0.0.0 --port 11435 --model /models/qwen3.8-27b-IQ4_XS-pure.gguf --speculative dflash2 --dflash-model /models/Qwen3.8-27B-DFlash2-Q4_K_M.gguf --mmproj /models/mmproj-BF16.gguf --log-progress --served-model-name qwen3.8-27b --served-model-name Qwen3.8-27B --served-model-name qwen3.8:27b-mq4-xts --sessions 2 --context 196608 --cache-ram-bytes 12884901888 --cache-disk /cache --cache-disk-bytes 68719476736" ] || return 1
  a2=$(LCTL_TEST_ENGINE=gufo hf 'serve_args qwen3.8-27b 2 196608') || return 1
  [ "$a1" = "$a2" ] || return 1   # clean (two calls — an identical output)
  a1=$(LCTL_TEST_ENGINE=gufo hf 'serve_args flash 2 131072') || return 1
  grep -q -- '--model /models/Qwen3.8-Flash-Next-UD-Q4_K_XL-00001-of-00004.gguf' <<<"$a1" || return 1
  grep -q -- '--dflash-model /models/Qwen3.8-Flash-Next-DFlash2-Q4_K_M.gguf' <<<"$a1" || return 1
  grep -q -- '--mmproj /models/mmproj-flash-next-BF16.gguf' <<<"$a1" || return 1
  # a foreign token → die (v2: the registry is file-based, the former
  #     profile_bad="..." variable is not read; the temp profile = a qwen3.8-27b
  #     copy with @BOGUS@ in the serve flags)
  { grep -v '^P_SERVE_ARGS=' "$ROOT/engines/gufo/profiles/qwen3.8-27b.env"; printf 'P_SERVE_ARGS="--speculative x --foo @BOGUS@"\n'; } > "$ROOT/engines/gufo/profiles/bad.env"
  out=$(LCTL_TEST_ENGINE=gufo hf 'serve_args bad 1 1024' 2>&1); r=$?
  rm -f "$ROOT/engines/gufo/profiles/bad.env"
  [ "$r" = 1 ] && grep -q 'unknown token' <<<"$out" || return 1
  return 0
}


# G1-canon.env: an upsert (foreign keys kept, no duplicates), a read, an
#     unknown profile → ''
scen_g1_canon() {
  new_stack g1canon
  local c f
  LCTL_TEST_ENGINE=gufo hf 'gufo_write_canon qwen3.8-27b 196608' >/dev/null 2>&1 || return 1
  f="$LCTL_TEST_STACK/.data/gufo/profiles/canon.env"
  [ "$(cat "$f")" = "GUFO_CONTEXT_qwen3.8_27b=196608" ] || return 1
  LCTL_TEST_ENGINE=gufo hf 'gufo_write_canon flash 262144' >/dev/null 2>&1 || return 1
  LCTL_TEST_ENGINE=gufo hf 'gufo_write_canon qwen3.8-27b 163840' >/dev/null 2>&1 || return 1
  [ "$(grep -c '=' "$f")" = 2 ] || return 1                       # no key duplicates
  grep -q '^GUFO_CONTEXT_qwen3.8_27b=163840$' "$f" || return 1   # an upsert by value
  grep -q '^GUFO_CONTEXT_flash=262144$' "$f" || return 1
  c=$(LCTL_TEST_ENGINE=gufo hf 'echo "$(gufo_canon_context qwen3.8-27b)/$(gufo_canon_context flash)"') || return 1
  [ "$c" = "163840/262144" ] || return 1
  return 0
}

# G1-compose: the render (name: gufo — the project pin; the F9 flags; the
#     mounts; the port) + the canon.env context in engine_write_compose +
#     the field-7 fallback + the LCTL_SESSIONS override (OQ-1, an adapter
#     env)
scen_g1_compose() {
  new_stack g1comp
  local y="$LCTL_TEST_STACK/compose.yml" c="$LCTL_TEST_STACK/.data/gufo/profiles/canon.env"
  LCTL_TEST_ENGINE=gufo hf 'set_models_dir qwen3.8-27b; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"; write_stack_files' >/dev/null 2>&1 || return 1
  grep -q '^name: gufo$' "$y" || return 1
  grep -qF 'ghcr.io/gufo-org/toolboxes/gufo-runtime:0.45.0' "$y" || return 1
  grep -q '^    logging:$' "$y" && grep -q '^      driver: journald' "$y" || return 1   # fix:log-pin (EXP-018/F48)
  grep -q '      - /dev/kfd' "$y" && grep -q '      - /dev/dri' "$y" || return 1
  grep -q '      - keep-groups' "$y" || return 1
  grep -q '^    ipc: host$' "$y" || return 1
  grep -q '        soft: -1' "$y" && grep -q '        hard: -1' "$y" || return 1
  grep -q 'keep-id:uid=1000,gid=1000' "$y" || return 1
  grep -qF '"0.0.0.0:11435:11435"' "$y" || return 1
  grep -qF '".data/gufo/models/27b:/models:ro"' "$y" || return 1
  grep -qF '".data/gufo/profiles/qwen3.8-27b:/cache"' "$y" || return 1
  grep -qF -e '--sessions 2 --context 210000' "$y" || return 1       # the field-7 fallback (no canon.env)
  # the canon.env accepted context is sticky only for the same request:
  # 196608 (an accepted step of an older request) does NOT hide the
  # profile's 210000 — the re-render re-opens the probe ladder
  printf 'GUFO_CONTEXT_qwen3.8_27b=196608\n' > "$c"
  LCTL_TEST_ENGINE=gufo hf 'set_models_dir qwen3.8-27b; engine_write_compose' >/dev/null 2>&1 || return 1
  grep -qF -e '--sessions 2 --context 210000' "$y" || return 1
  # the equal canon sticks — a plain restart without a re-probe
  printf 'GUFO_CONTEXT_qwen3.8_27b=210000\nGUFO_CONTEXT_REQ_qwen3.8_27b=210000\n' > "$c"
  LCTL_TEST_ENGINE=gufo hf 'set_models_dir qwen3.8-27b; engine_write_compose' >/dev/null 2>&1 || return 1
  grep -qF -e '--sessions 2 --context 210000' "$y" || return 1
  # LCTL_SESSIONS — an adapter env override (OQ-1), zero core surface
  LCTL_SESSIONS=4 LCTL_TEST_ENGINE=gufo hf 'gufo_render_compose qwen3.8-27b 163840' >/dev/null 2>&1 || return 1
  grep -qF -- '--sessions 4 --context 163840' "$y" || return 1
  # the stage-8 contract: the hook with a target dir renders compose.yml
  # THERE (the inputs — the tpl + the stack's canon.env, the canon left
  # untouched); without an argument — the former place (checked above:
  # "$y" == "$STACK_DIR/compose.yml")
  local d="$TMP/wt-gufo"; rm -rf "$d"; mkdir -p "$d"
  LCTL_TEST_ENGINE=gufo hf "engine_write_compose '$d'" >/dev/null 2>&1 || return 1
  grep -q '^name: gufo$' "$d/compose.yml" || return 1
  grep -qF -e '--sessions 2 --context 210000' "$d/compose.yml" || return 1
  grep -qF '".data/gufo/profiles/qwen3.8-27b:/cache"' "$d/compose.yml" || return 1
  return 0
}

# G1-probe ok: qwen3.8-27b without a canon — the 210000 step (load_failed) →
#     196608 (the engine raised the 163840 fact — accepted, the ladder
#     STOPS): EXACTLY 2 ups, the 163840 canon, a journal with two
#     verdicts, the third steps (163840/131072) not reached
scen_g1_probe_ok() {
  new_stack g1probe1; fresh_log
  local out rc j="$LCTL_TEST_STACK/.data/gufo/logs/probe-qwen3.8-27b-2.log"
  out=$(LCTL_TEST_ENGINE=gufo LCTL_LOADFAIL_AFTER=0 LCTL_FAUX_UP_LOGS="$GLOGFAIL:$GLOG1638" \
    hf 'engine_apply_profile qwen3.8-27b' 2>&1); rc=$?
  [ "$rc" = 0 ] || { echo "DBG-probe-ok rc=$rc: $(tail -3 <<<"$out")" >&2; return 1; }
  grep -q 'no pair canon (qwen3.8-27b × 2) — probing the ladder: 210000 196608 163840 131072' <<<"$out" || return 1
  [ "$(ups_count)" = 2 ] || return 1
  grep -q '^GUFO_CONTEXT_qwen3.8_27b=163840$' "$LCTL_TEST_STACK/.data/gufo/profiles/canon.env" || return 1
  grep -q '^GUFO_CONTEXT_REQ_qwen3.8_27b=210000$' "$LCTL_TEST_STACK/.data/gufo/profiles/canon.env" || return 1
  grep -q 'step 210000: a load attempt (sessions 2)' "$j" && \
    grep -q 'step 210000: REFUSED — load_failed (admission/load refusal)' "$j" && \
    grep -q 'step 196608: the engine came up with the actual 163840 — accepting the fact' "$j" || return 1
  ! grep -q 'step 131072' "$j" || return 1
  return 0
}

# G1-probe fact≠order (2.1-F4): the ordered 210000 (the ladder head), the
#     engine raised 163840 → the canon = the FACT + a WARN, the ladder
#     STOPS (exactly 1 up)
scen_g1_probe_fact() {
  new_stack g1probe2; fresh_log
  local out rc j="$LCTL_TEST_STACK/.data/gufo/logs/probe-qwen3.8-27b-2.log"
  out=$(LCTL_TEST_ENGINE=gufo LCTL_LOADFAIL_AFTER=0 LCTL_FAUX_UP_LOGS="$GLOG1638" \
    hf 'engine_apply_profile qwen3.8-27b' 2>&1); rc=$?
  [ "$rc" = 0 ] || return 1
  grep -q 'step 210000: the engine came up with the actual 163840 — accepting the fact' <<<"$out" || return 1
  grep -q 'WARN: probe: requested context 210000, the server came up at 163840' <<<"$out" || return 1
  grep -qF 'F21' <<<"$out" || return 1                            # the WARN does not blame the engine
  grep -q '^GUFO_CONTEXT_qwen3.8_27b=163840$' "$LCTL_TEST_STACK/.data/gufo/profiles/canon.env" || return 1
  grep -q '^GUFO_CONTEXT_REQ_qwen3.8_27b=210000$' "$LCTL_TEST_STACK/.data/gufo/profiles/canon.env" || return 1
  [ "$(ups_count)" = 1 ] || return 1                              # the ladder STOPS
  ! grep -q 'step 196608: a load attempt' "$j" || return 1            # no smaller steps were made
  return 0
}

 # G1-probe a full failure: the whole ladder load_failed → die ("this too
#     is a result", OQ-2 — NOT the rc 1 branch), canon.env NOT created, a
#     journal with 4 refusals
scen_g1_probe_die() {
  new_stack g1probe3; fresh_log
  local out rc j="$LCTL_TEST_STACK/.data/gufo/logs/probe-qwen3.8-27b-2.log"
  out=$(LCTL_TEST_ENGINE=gufo LCTL_LOADFAIL_AFTER=0 LCTL_FAUX_UP_LOGS="$GLOGFAIL" \
    hf 'engine_apply_profile qwen3.8-27b' 2>&1); rc=$?
  [ "$rc" != 0 ] || return 1
  grep -q 'this too is a result' <<<"$out" || return 1
  grep -q 'FATAL: probe: all the ladder steps refused' <<<"$out" || return 1
  [ ! -f "$LCTL_TEST_STACK/.data/gufo/profiles/canon.env" ] || return 1
  [ "$(grep -c 'REFUSED' "$j")" = 4 ] || return 1
  return 0
}

# G1-probe single: no ladder → the probe NOT called (0 ups), the canon =
#     field 7, the compose rendered for the final context
scen_g1_probe_single() {
  new_stack g1probe4; fresh_log
  local out rc
  # a ladder-less profile (the solo 27b is deleted — a temp qwen3.8-27b copy without a ladder)
  { grep -v '^P_PROBE_LADDER=' "$ROOT/engines/gufo/profiles/qwen3.8-27b.env"; printf "P_PROBE_LADDER='-'\n"; } > "$ROOT/engines/gufo/profiles/probe.env" || return 1
  out=$(LCTL_TEST_ENGINE=gufo hf 'engine_apply_profile probe' 2>&1); rc=$?
  rm -f "$ROOT/engines/gufo/profiles/probe.env"
  [ "$rc" = 0 ] && [ "$(ups_count)" = 0 ] || return 1
  grep -q '^GUFO_CONTEXT_probe=210000$' "$LCTL_TEST_STACK/.data/gufo/profiles/canon.env" || return 1
  grep -q '^GUFO_CONTEXT_REQ_probe=210000$' "$LCTL_TEST_STACK/.data/gufo/profiles/canon.env" || return 1
  grep -qF -e '--context 210000' "$LCTL_TEST_STACK/compose.yml" || return 1
  return 0
}

# G1-probe re-open (fix:canon-req): a pair canon of an OLDER request
#     (163840 of a ctx-163840 request) does not answer the profile's
#     210000 — the ladder re-opens from the request's head and the stamp
#     moves to the new request (the glimmer 524288 bump case)
scen_g1_probe_reopen() {
  new_stack g1probe5; fresh_log
  local out rc j="$LCTL_TEST_STACK/.data/gufo/logs/probe-qwen3.8-27b-2.log"
  mkdir -p "$LCTL_TEST_STACK/.data/gufo/profiles"
  printf 'GUFO_CONTEXT_qwen3.8_27b=163840\nGUFO_CONTEXT_REQ_qwen3.8_27b=163840\n' \
    > "$LCTL_TEST_STACK/.data/gufo/profiles/canon.env"
  out=$(LCTL_TEST_ENGINE=gufo LCTL_LOADFAIL_AFTER=0 LCTL_FAUX_UP_LOGS="$GLOG1638" \
    hf 'engine_apply_profile qwen3.8-27b' 2>&1); rc=$?
  [ "$rc" = 0 ] || return 1
  grep -q 'answers a ctx-163840 request, the profile asks 210000 — re-probing the ladder: 210000 196608 163840 131072' <<<"$out" || return 1
  grep -q '^GUFO_CONTEXT_qwen3.8_27b=163840$' "$LCTL_TEST_STACK/.data/gufo/profiles/canon.env" || return 1
  grep -q '^GUFO_CONTEXT_REQ_qwen3.8_27b=210000$' "$LCTL_TEST_STACK/.data/gufo/profiles/canon.env" || return 1
  [ "$(ups_count)" = 1 ] || return 1     # step 210000: the fact 163840 accepted (2.1-F4)
  return 0
}

# ── G2: the health dialect (/ready + load_completed) + doctor ───────────────

# the gufo side of K-1: wait_health via the gufo adapter curls /ready (not /health)
scen_g2_health_path_gufo() {
  new_stack g2hp; fresh_log
  local out rc
  out=$(LCTL_TEST_ENGINE=gufo LCTL_TEST_PATH="$FAUX_GUFO:$PATH" hf 'wait_health 5' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'HEALTHY' \
    && grep -qF 'curl -fsS -m 5 http://127.0.0.1:11435/ready' "$FAUXLOG" \
    && ! grep -qF 'http://127.0.0.1:11435/health' "$FAUXLOG"
}

# G2-dialect: parse_route (a name with spaces!) + engine_check_route +
#     engine_health_ok (a /ready body unconditionally) + the smoke
#     (exactly 1 retry) + the die branches + the status lines (hline + JSON)
scen_g2_health() {
  local out rc n
  # parse_route: a name with spaces in full (EXP-005 live — the GLOGSP fixture)
  LCTL_TEST_ENGINE=gufo LCTL_FAUX_PODMAN_LOGS="$GLOGSP" hf 'engine_check_route qwen3.8-27b' >/dev/null 2>&1 || return 1
  out=$(LCTL_TEST_ENGINE=gufo LCTL_FAUX_PODMAN_LOGS="$GLOGSP" LCTL_TEST_PATH="$FAUX_GUFO:$PATH" hf 'engine_check_route qwen3.8-27b' 2>&1) || return 1
  printf '%s' "$out" | grep -qF 'route: mtp, sessions 2, ctx 262144 (model: Qwen3.8 Flash Next)' || return 1
  # engine_health_ok: any /ready body — healthy (curl -f filtered the 5xx)
  LCTL_TEST_ENGINE=gufo hf 'printf "OK" | engine_health_ok' >/dev/null 2>&1 || return 1
  LCTL_TEST_ENGINE=gufo hf 'printf "" | engine_health_ok' >/dev/null 2>&1 || return 1
  # the smoke: 5 requests (3 texts + a stream + tools); a second empty one →
  #     EXACTLY ONE retry (the calls 2,3), SMOKE OK
  new_stack g2smoke; fresh_log
  out=$(LCTL_TEST_ENGINE=gufo ROUTE_MODEL="qwen3.8-27b-IQ4_XS-pure" ROUTE_SPEC=dflash2 ROUTE_SESSIONS=1 ROUTE_CTX=262144 \
    LCTL_SMOKE_RETRY_S=0 LCTL_FAUX_CURL_EMPTYN=2 LCTL_TEST_PATH="$FAUX_GUFO:$PATH" \
    hf 'engine_smoke' 2>&1); rc=$?
  [ "$rc" = 0 ] && printf '%s' "$out" | grep -q 'SMOKE: OK' || return 1
  n=$(grep -c 'chat/completions' "$FAUXLOG")
  [ "$n" = 6 ] || return 1   # 5 requests (fix:w42-smoke-core) + 1 retry
  printf '%s' "$out" | grep -q 'retrying in 0s' || return 1
  # the smoke: both prompt answers empty (EMPTYN 1,2) → die rc 1
  new_stack g2smoke2; fresh_log
  out=$(LCTL_TEST_ENGINE=gufo ROUTE_MODEL="qwen3.8-27b-IQ4_XS-pure" ROUTE_SPEC=dflash2 ROUTE_SESSIONS=1 ROUTE_CTX=262144 \
    LCTL_SMOKE_RETRY_S=0 LCTL_FAUX_CURL_EMPTYN=1,2 LCTL_TEST_PATH="$FAUX_GUFO:$PATH" \
    hf 'engine_smoke' 2>&1); rc=$?
  [ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'smoke failed' || return 1
   # the smoke without health (an empty ROUTE_MODEL) → die "health not done"
  out=$(LCTL_TEST_ENGINE=gufo LCTL_TEST_PATH="$FAUX_GUFO:$PATH" hf 'engine_smoke' 2>&1); rc=$?
  [ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'health not done' || return 1
  # the status lines: the hline ("health/profile/route/cache") and the JSON (valid, route/autostart)
  cat "$GLOGOK" "$GLOGCONF" > "$TMP/glog-full"
  mkdir -p "$LCTL_TEST_STACK/.data/gufo/profiles/qwen3.8-27b"
  truncate -s 104857600 "$LCTL_TEST_STACK/.data/gufo/profiles/qwen3.8-27b/cache.bin"   # 0.1 GiB of cache for the JSON assert
  echo 1 > "$FAUXCNT.upok"   # faux inspect: the container running (the status gate reads .State.Status, fix:route-cache)
  out=$(LCTL_TEST_ENGINE=gufo LCTL_FAUX_PODMAN_LOGS="$TMP/glog-full" LCTL_TEST_PATH="$FAUX_GUFO:$PATH" \
    hf 'engine_status_health' 2>&1) || return 1
  printf '%s' "$out" | grep -q 'health: ok | profile: qwen3.8-27b | route: dflash2, sessions 1, ctx 262144' || return 1
  printf '%s' "$out" | grep -q 'cache: .*/qwen3.8-27b (' || return 1
  out=$(LCTL_TEST_ENGINE=gufo LCTL_FAUX_PODMAN_LOGS="$TMP/glog-full" LCTL_TEST_PATH="$FAUX_GUFO:$PATH" \
    PROFILE="qwen3.8-27b" AUTO="enabled" WDOG="disabled" hf 'engine_status_json' 2>&1) || return 1
  printf '%s' "$out" | python3 -c '
import json, sys
d = json.load(sys.stdin)
assert d["engine"] == "gufo", d
assert d["profile"] == "qwen3.8-27b", d
assert d["health"] == "ok", d
assert d["route"] == {"speculative": "dflash2", "sessions": 1, "context": 262144,
                      "model": "qwen3.8-27b-IQ4_XS-pure"}, d
assert d["autostart"] is True and d["watchdog"] is False, d
assert d["cache"] and d["cache"]["gib"] > 0, d
' || return 1
  return 0
}

# G2-doctor: the inventory/types on a fixture (green), the configured line,
 #     a best-effort /metrics, an empty set — "no weights" without die, the
#     gpu-lock branch
# G2-vision (fix:w43-smoke-vision): an mmproj file in the set → the 6th
#     request (image_url in the faux log), SMOKE OK, exactly 6 calls (no
#     retry)
scen_g_smoke_vision() {
  new_stack g-smokev; fresh_log
  out=$(LCTL_TEST_ENGINE=gufo ROUTE_MODEL="qwen3.8-27b-IQ4_XS-pure" ROUTE_SPEC=dflash2 ROUTE_SESSIONS=1 ROUTE_CTX=262144 \
    LCTL_SMOKE_RETRY_S=0 LCTL_TEST_PATH="$FAUX_GUFO:$PATH" \
    hf 'mkdir -p "$MODELS_DIR"; : > "$MODELS_DIR/mmproj-BF16.gguf"; engine_smoke' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'SMOKE: OK' \
    && grep -q 'image_url' "$FAUXLOG" \
    && [ "$(grep -c 'chat/completions' "$FAUXLOG")" = 6 ]
}

scen_g2_doctor() {
  local d="$TMP/gdoc" out rc
  rm -rf "$d"; mkdir -p "$d/27b"
  cp "$ROOT/engines/gufo/tests/fixtures/gguf_ffn_iq4_xs.gguf" "$d/27b/qwen3.8-27b-IQ4_XS-pure.gguf"
  cat "$GLOGOK" "$GLOGCONF" > "$TMP/glog-doc"
  out=$(LCTL_TEST_ENGINE=gufo LCTL_MODELS="$d" LCTL_FAUX_PODMAN_LOGS="$TMP/glog-doc" \
    LCTL_FAUX_METRICS="$ROOT/engines/gufo/tests/fixtures/metrics_snap1.txt" \
    LCTL_TEST_PATH="$FAUX_GUFO:$PATH" hf 'engine_doctor' 2>&1); rc=$?
  [ "$rc" = 0 ] || return 1
  printf '%s' "$out" | grep -q 'present, SIZE ≠' || return 1             # inventory: the fixture ≠ the pin size (the honest branch)
  printf '%s' "$out" | grep -q 'green — set 27b is loadable' || return 1
  printf '%s' "$out" | grep -q 'configured: sessions 1 | ram-cache on | capacity 12.0 GiB | automatic 4.0 GiB | disk 64.0 GiB' || return 1
  printf '%s' "$out" | grep -q 'prompt_tokens_cached_total: 990000' || return 1   # /metrics best-effort
  printf '%s' "$out" | grep -q 'gpu-lock: no podman containers' || return 1
  # an empty set → "no weights", rc 0 (check_types' die not reached)
  rm -rf "$d/27b"; mkdir -p "$d/27b"
  out=$(LCTL_TEST_ENGINE=gufo LCTL_MODELS="$d" LCTL_TEST_PATH="$FAUX_GUFO:$PATH" hf 'engine_doctor' 2>&1); rc=$?
  [ "$rc" = 0 ] && printf '%s' "$out" | grep -q '(no weights — the type check skipped)' || return 1
  return 0
}

# ── G3: agent-check (cmp_ref + engine_agent_check) + switch hipfire↔gufo ────

# G3-cmp_ref: a pure function — an untaken reference → a WARN; within the
#     ±25% window → a PASS; a regression → a WARN with a hint
scen_g3_cmp_ref() {
  local v
  v=$(LCTL_TEST_ENGINE=gufo hf 'cmp_ref "label" "3.20" ""') || return 1
  [[ "$v" == 'WARN: label 3.2s — the reference not taken (EXP-007)' ]] || return 1
  v=$(LCTL_TEST_ENGINE=gufo hf 'cmp_ref "label" "3.20" "3.00"') || return 1
  [[ "$v" == 'PASS: label 3.2s (the reference 3.0s)' ]] || return 1
  v=$(LCTL_TEST_ENGINE=gufo hf 'cmp_ref "label" "4.50" "3.00" "check cache"') || return 1
  [[ "$v" == 'WARN: label 4.5s — a regression >25% vs 3.0s (check cache)' ]] || return 1
  return 0
}

# G3-agent-check happy: the container running, the /ready+log fixtures —
#     exactly 25 chat POSTs, the PASS=4 WARN=0 FAIL=0 summary, the state
#     file removed
scen_g3_agent_happy() {
  new_stack g3ac1; fresh_log
  hf 'hf_up_locked' >/dev/null 2>&1 || return 1   # faux inspect: running after the up
  local out rc
  out=$(LCTL_TEST_ENGINE=gufo ROUTE_MODEL="qwen3.8-27b-IQ4_XS-pure" ROUTE_SPEC=dflash2 ROUTE_SESSIONS=1 ROUTE_CTX=262144 \
    LCTL_SMOKE_RETRY_S=0 LCTL_FAUX_PODMAN_LOGS="$GLOGOK" LCTL_FAUX_CURL_TIMINGS=1 LCTL_FAUX_CURL_REUSE=live \
    LCTL_FAUX_PORTOPEN=1 LCTL_TEST_PATH="$FAUX_GUFO:$PATH" \
    hf 'engine_agent_check' 2>&1); rc=$?
  [ "$rc" = 0 ] || { printf '%s\n' "$out" | tail -25 >&2; return 1; }
  printf '%s' "$out" | grep -q 'AGENT-CHECK: PASS=0 WARN=4 FAIL=0' || return 1
  printf '%s' "$out" | grep -q 'WARN: the 15-turn session' && \
    printf '%s' "$out" | grep -q 'WARN: follow-up 25k' && \
    printf '%s' "$out" | grep -q 'WARN: \[doc 25k\] q2' && \
    printf '%s' "$out" | grep -q 'WARN: restart-restore' || return 1
  printf '%s' "$out" | grep -q 'restore: reuse=live — the disk-restore works' || return 1
  printf '%s' "$out" | grep -q 'restart-restore RESTARTS the container' || return 1
  [ "$(grep -c 'chat/completions' "$FAUXLOG")" = 25 ] || return 1   # stage1 24 + stage2 1
  [ ! -f "$LCTL_TEST_STACK/.data/gufo/logs/agent-check-restore.json" ] || return 1
  return 0
}

# G3-agent-check WARN references: the qwen3.8-27b profile — the references not taken →
#     PASS=0 WARN=4 FAIL=0, rc 0 (WARN ≠ FAIL)
scen_g3_agent_warn() {
  new_stack g3ac2; fresh_log
  hf 'hf_up_locked; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  local out rc
  out=$(LCTL_TEST_ENGINE=gufo ROUTE_MODEL="qwen3.8-27b-IQ4_XS-pure" ROUTE_SPEC=dflash2 ROUTE_SESSIONS=2 ROUTE_CTX=163840 \
    LCTL_SMOKE_RETRY_S=0 LCTL_FAUX_PODMAN_LOGS="$GLOGOK" LCTL_FAUX_CURL_TIMINGS=1 LCTL_FAUX_CURL_REUSE=disk \
    LCTL_FAUX_PORTOPEN=1 LCTL_TEST_PATH="$FAUX_GUFO:$PATH" \
    hf 'engine_agent_check' 2>&1); rc=$?
  [ "$rc" = 0 ] || return 1
  printf '%s' "$out" | grep -q 'AGENT-CHECK: PASS=0 WARN=4 FAIL=0' || return 1
  printf '%s' "$out" | grep -q 'WARN: the 15-turn session .* — the reference not taken (EXP-007)' || return 1
  printf '%s' "$out" | grep -q 'restore: reuse=disk — the disk-restore works' || return 1
  return 0
}

# G3-agent-check FAIL: a restore reuse=none → a FAIL line, rc 1 (the structure intact)
scen_g3_agent_fail() {
  new_stack g3ac3; fresh_log
  hf 'hf_up_locked' >/dev/null 2>&1 || return 1
  local out rc
  out=$(LCTL_TEST_ENGINE=gufo ROUTE_MODEL="qwen3.8-27b-IQ4_XS-pure" ROUTE_SPEC=dflash2 ROUTE_SESSIONS=1 ROUTE_CTX=262144 \
    LCTL_SMOKE_RETRY_S=0 LCTL_FAUX_PODMAN_LOGS="$GLOGOK" LCTL_FAUX_CURL_TIMINGS=1 LCTL_FAUX_CURL_REUSE=none \
    LCTL_FAUX_PORTOPEN=1 LCTL_TEST_PATH="$FAUX_GUFO:$PATH" \
    hf 'engine_agent_check' 2>&1); rc=$?
  [ "$rc" = 1 ] || return 1
  printf '%s' "$out" | grep -q 'AGENT-CHECK: PASS=0 WARN=4 FAIL=1' || return 1
  printf '%s' "$out" | grep -q 'FAIL: the disk-restore did not work (reuse=none)' || return 1
  return 0
}

# G3-switch (§A-1, the faux hipfire↔gufo): the hipfire units active, the
#     hipfire canon → `lctl start gufo flash` = an honest hipfire off (a
#     podman stop BEFORE the first gufo up) → the gufo bootstrap (the pin
#     weights SKIP by size — sparse fixtures, a pre-seeded canon.env = the
#     probe skipped) → the gufo-compose units
scen_g3_switch() {
  new_stack g3sw; fresh_log
  rm -rf "$TMP/home"; mkdir -p "$TMP/home"
  local tree="$TMP/gsw-tree"
  rm -rf "$tree"; mkdir -p "$tree"
  cp -a "$ROOT/lctl" "$ROOT/core" "$ROOT/engines" "$tree/" || return 1
  # the canon: hipfire deployed (a former window), the units active
  printf 'LCTL_ENGINE=hipfire\nLCTL_PROFILE=qwen3.8-27b\nLCTL_MODEL=qwen3.8:27b-mq4-xts\nLCTL_PORT=11435\nLCTL_BIND=0.0.0.0\n' > "$LCTL_TEST_STACK/.env"
  # the weights in place (sparse fixtures of the pin sizes: a fetch = a SKIP without the network)
  local m="$LCTL_TEST_STACK/.data/gufo/models"
  mkdir -p "$m/27b" "$m/flash"
  truncate -s 14534384640 "$m/27b/qwen3.8-27b-IQ4_XS-pure.gguf"
  truncate -s 1143006816 "$m/27b/Qwen3.8-27B-DFlash2-Q4_K_M.gguf"
  truncate -s 10946618    "$m/flash/Qwen3.8-Flash-Next-UD-Q4_K_XL-00001-of-00004.gguf"
  truncate -s 49720539552 "$m/flash/Qwen3.8-Flash-Next-UD-Q4_K_XL-00002-of-00004.gguf"
  truncate -s 32803030176 "$m/flash/Qwen3.8-Flash-Next-UD-Q4_K_XL-00003-of-00004.gguf"
  truncate -s 28800138432 "$m/flash/Qwen3.8-Flash-Next-UD-Q4_K_XL-00004-of-00004.gguf"
  truncate -s 907542944   "$m/flash/mmproj-flash-next-BF16.gguf"   # fix:w43-vision — the 5th file of the flash pull list
  truncate -s 362124704   "$m/flash/Qwen3.8-Flash-Next-DFlash2-Q4_K_M.gguf"   # the 6th file of the flash pull list — the flash draft
  # the former window's probe canon: the state survives a switch (§1.6)
  mkdir -p "$LCTL_TEST_STACK/.data/gufo/profiles"
  printf 'GUFO_CONTEXT_flash=131072\nGUFO_CONTEXT_REQ_flash=131072\n' > "$LCTL_TEST_STACK/.data/gufo/profiles/canon.env"
  local lim="$TMP/limits-g3sw.conf"
  limits_bytes tester 1318060032 > "$lim"
  local out rc stop_ln up1_ln
  out=$(env PATH="$FAUX_GUFO:$PATH" HOME="$TMP/home" USER=tester \
    LCTL_DIR="$LCTL_TEST_STACK" LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
    LCTL_FAUX_LINGER=1 LCTL_FAUX_UNITS="hipfire-compose" LCTL_FAUX_PODMAN_LOGS="$GLOGOK" \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_FAUX_ORPHAN_ID="$ORPHAN_ID" LCTL_FAUX_TMP="$TMP" \
    bash "$tree/lctl" start gufo flash --yes --force 2>&1); rc=$?
  [ "$rc" = 0 ] || { echo "DBG-switch rc=$rc: $(tail -6 <<<"$out")" >&2; return 1; }
  printf '%s' "$out" | grep -q 'SMOKE: OK' || return 1
  printf '%s' "$out" | grep -q 'active: gufo/flash' || return 1
  stop_ln=$(grep -n 'podman stop hipfire_hipfire_1' "$FAUXLOG" | head -1 | cut -d: -f1)
  up1_ln=$(grep -n 'up -d' "$FAUXLOG" | head -1 | cut -d: -f1)
  [ -n "$stop_ln" ] && [ -n "$up1_ln" ] && [ "$stop_ln" -lt "$up1_ln" ] || return 1
  grep -qF 'LCTL_ENGINE=gufo' "$LCTL_TEST_STACK/.env" && \
    grep -qF 'LCTL_PROFILE=flash' "$LCTL_TEST_STACK/.env" || return 1
  grep -q '^GUFO_CONTEXT_flash=131072$' "$LCTL_TEST_STACK/.data/gufo/profiles/canon.env" || return 1
  [ -f "$TMP/home/.config/systemd/user/gufo-compose.service" ] || return 1
  [ ! -e "$TMP/home/.config/systemd/user/hipfire-compose.service" ] || return 1
  grep -q 'the pair canon (flash × 2): context 131072 — probe skipped' <<<"$out" || return 1
  return 0
}

# ── W1: the gufo watch panel (a plain stream on the /metrics fixtures, a dead server,
#     the selfcheck aggregate, a run through the real dispatcher) ────────────
# W3.2: LOGTZ — the `podman logs -t` podman prefixes (F1: RFC3339 →
#     HH:MM:SS at the render, the engine stamp cut off); the buffer's
#     first stamp = the uptime source (fix:w32-uptime, the number is real
#     time → a presence pin)
LOGTZ="$TMP/glog-tz"
printf '2026-11-18T07:26:54.100000000Z 2026-11-18 07:26:54 [INFO] [gpu] event=queue_budget kind=llm observed=0 budget=8 expected_max=3 cap=2\n' > "$LOGTZ"
printf '2026-11-18T07:27:01.200000000Z 2026-11-18 07:27:01 [INFO] [loader] event=load_completed kind=text elapsed_ms=15234 model=qwen3.8-27b-IQ4_XS-pure sessions=1 context_tokens=262144 speculative=dflash2 draft_limit=7\n' >> "$LOGTZ"
printf '2026-11-18T07:27:02.300000000Z 2026-11-18 07:27:02 [INFO] [cache] schema=component-cache-v1 event=configured sessions=1 ram_cache=on capacity_bytes=12884901888 automatic_bytes=4294967296 disk_capacity_bytes=68719476736\n' >> "$LOGTZ"

# running the frame's python panel (common to the W1 scenarios); the
#     container is set by the scenario — the frame has had no engine
#     default since fix-round 2 (R6)
wrun() {  # wrun <the env prefix already set by the caller> — stdout+stderr out
  env PATH="$FAUX_GUFO:$PATH" PYTHONPATH="$ROOT/core/py/watch" \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_WATCH_CONTAINER=gufo \
    "$@" python3 "$ROOT/engines/gufo/py/watch.py" 2>&1
}

scen_w1_plain() {
  : # DBG
  new_stack w1; fresh_log
  local out rc lg e1 m1
  out=$(wrun LCTL_FAUX_PODMAN_LOGS="$LOGTZ" \
    LCTL_FAUX_METRICS_SEQ="$ROOT/engines/gufo/tests/fixtures/metrics_snap1.txt:$ROOT/engines/gufo/tests/fixtures/metrics_snap2.txt:$ROOT/engines/gufo/tests/fixtures/metrics_snap3.txt" \
    LCTL_WATCH_PORT=8080 LCTL_WATCH_INTERVAL=0.01 LCTL_WATCH_TICKS=3); rc=$?
  [ "$rc" = 0 ] || { echo "DBG-w1 rc=$rc: $(tail -3 <<<"$out")" >&2; return 1; }
  [ "$(grep -c '/metrics' "$FAUXLOG")" = 3 ] || return 1   # 1 call per tick
  [ "$(grep -c '/ready' "$FAUXLOG")" = 3 ] || return 1     # readiness
  grep -q 'podman logs --tail 200 -t' "$FAUXLOG" || return 1  # F1: the seed WITH -t, the 200 window (W3.2.1-D1)
  lg=$(grep ' \[logs\] ' <<<"$out" | tail -1)
  printf '%s' "$lg" | grep -qE '\[logs\] [0-9]{2}:[0-9]{2}:[0-9]{2} \[INFO\] \[cache\]' || return 1
  ! printf '%s' "$lg" | grep -q '2026-11-18' || return 1   # a podman stamp → HH:MM:SS, the engine stamp cut off (F1)
  e1=$(grep ' \[engine\] ' <<<"$out" | sed -n 1p)
  printf '%s' "$e1" | grep -q 'uptime ' || return 1        # from the first -t stamp (the value is real time, the pin by presence)
  printf '%s' "$e1" | grep -q 'spec dflash2 K=7 | ctx 1 × 262 144 tok | kv f16 (16 bit)' || return 1
  printf '%s' "$e1" | grep -q 'cache-ram 12.0 GiB (budget) | cache-disk 64.0 GiB (budget) | lost 0' || return 1
  ! grep -q 'ready\.' <<<"$out" || return 1               # D4: no Status row — the header bullet is the only indicator
  ! grep -qE '\[(route|counters|queue)\]' <<<"$out" || return 1  # the row-2 specificity removed (the §1 layout)
  m1=$(grep ' \[metrics\] ' <<<"$out" | sed -n 1p)
  printf '%s' "$m1" | grep -q '· 21.4 (last) tok/s' || return 1    # gen_last gauge
  printf '%s' "$m1" | grep -q '· 98.7 (last) tok/s' || return 1    # prefill_last gauge
  printf '%s' "$m1" | grep -q 'cache 990.0k of 1.0M tok from cache (99.0 %)' || return 1
  printf '%s' "$m1" | grep -q 'accepted 60.0 % · τ — tok/cycle' || return 1  # W3.3 v2: tick1 — the session base → τ "-" (seed (a))
  printf '%s' "$m1" | grep -q 'queue 0 of 1 requests | ttft — | generated 50.0k tok' || return 1
  grep -q '| RAM ' <<<"$(grep ' \[hardware\] ' <<<"$out" | head -1)" || return 1
  ! grep -q 'lost' <<<"$(grep ' \[hardware\] ' <<<"$out" | head -1)" || return 1  # W3: lost — in the Engine panel, not hardware
  ! grep -qi 'lookup' <<<"$out" || return 1                # prompt-lookup — no row in the scheme
  ! grep -q 'prompt_state' <<<"$out" || return 1           # not read (the claim runners)
  ! grep -q '?' <<<"$out" || return 1                      # the W3 invariant: a "?" does not exist
  grep -q '· 53.3 (last) tok/s' <<<"$(grep ' \[metrics\] ' <<<"$out" | sed -n 3p)" || return 1  # a done tick: the gauge changed
  grep -q 'decode +300 · prefill +512 (tok/tick) · drafts +0 (cycles/tick)' \
    <<<"$(grep ' \[speed\] ' <<<"$out" | sed -n 2p)" || return 1
  grep -q 'decode +0 · prefill +0 (tok/tick) · drafts +60 (cycles/tick)' \
    <<<"$(grep ' \[speed\] ' <<<"$out" | sed -n 3p)" || return 1  # ΔK_ROUNDS 5000→5060
  return 0
}

scen_w1_dead() {
  new_stack w1d; fresh_log
  local out rc
  out=$(wrun LCTL_FAUX_CURL_FAILALL=1 \
    LCTL_WATCH_PORT=8080 LCTL_WATCH_INTERVAL=0.01 LCTL_WATCH_TICKS=3); rc=$?
  [ "$rc" = 0 ] || return 1
  [ "$(grep -c 'unreachable' <<<"$out")" = 3 ] || return 1  # exactly one line per tick
  [ "$(grep -c '/metrics' "$FAUXLOG")" = 3 ] || return 1
  ! grep -qi 'traceback' <<<"$out" || return 1
  return 0
}

scen_w1_selfcheck() {
  local troot="${LCTL_TREE:-$ROOT}" out rc
  out=$(LCTL_WATCH_SELFCHECK=1 PYTHONPATH="$troot/core/py/watch" \
    timeout 120 python3 "$troot/engines/gufo/py/watch.py" 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'selfcheck: 109/109 ok' \
    && printf '%s' "$out" | grep -q 'selfcheck engine: 63/63 ok' || return 1
  return 0
}

scen_w1_dispatcher() {
  new_stack w1disp; fresh_log
  local out rc
  out=$(env PATH="$FAUX_GUFO:$PATH" HOME="$TMP/home" USER=tester \
    LCTL_DIR="$LCTL_TEST_STACK" LCTL_ENGINE=gufo \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" \
    LCTL_FAUX_PODMAN_LOGS="$LOGTZ" \
    LCTL_FAUX_METRICS="$ROOT/engines/gufo/tests/fixtures/metrics_snap1.txt" \
    LCTL_WATCH_TICKS=1 \
    bash "$ROOT/lctl" watch --interval 1 2>&1); rc=$?
  [ "$rc" = 0 ] || { echo "DBG-w1disp rc=$rc: $(tail -4 <<<"$out")" >&2; return 1; }
  printf '%s' "$out" | grep -q ' \[engine\] ' || return 1
  return 0
}

# fix-r1 (EXP-002): the engine's global compose options — gufo calls
#     `podman compose --in-pod false -f compose.yml <cmd>` (the flag
#     BEFORE -f and the subcommand, one seam on up/stop/down), hipfire —
#     WITHOUT the flag
scen_g19_inpod() {
  new_stack g19; fresh_log
  # hipfire: no global set → a call without --in-pod
  hf 'compose up -d; compose down' >/dev/null 2>&1 || return 1
  grep -q -- '--in-pod' "$FAUXLOG" && return 1
  grep -q 'podman compose -f compose.yml -f compose.halo.yml -f compose.local.yml up -d' "$FAUXLOG" || return 1
  # gufo: --in-pod false BEFORE -f, the stack paths on every compose call
  fresh_log
  LCTL_TEST_ENGINE=gufo hf 'compose up -d; compose stop; compose down' >/dev/null 2>&1 || return 1
  [ "$(grep -c 'podman compose --in-pod false -f compose.yml up -d' "$FAUXLOG")" = 1 ] || return 1
  grep -q 'podman compose --in-pod false -f compose.yml stop' "$FAUXLOG" || return 1
  grep -q 'podman compose --in-pod false -f compose.yml down' "$FAUXLOG" || return 1
  return 0
}

# G-bench hooks (stage 7): engine_bench_model — the name from
#     load_completed (on GLOGSP — with spaces as one value), an empty
#     route → die; engine_bench_extras — a /metrics snapshot
#     (metrics_snap1) + the uptime (LCTL_BENCH_UPTIME — the battery seam)
#     → JSON with a gen_avg 20.0 + the route_spec from the log; W3.2: the
#     -t log capture for the ratio-of-sums in the faux journal
scen_g_bench_hooks() {
  local out
  out=$(LCTL_TEST_ENGINE=gufo LCTL_FAUX_PODMAN_LOGS="$GLOGOK" hf 'engine_bench_model') || return 1
  [ "$out" = "qwen3.8-27b-IQ4_XS-pure" ] || return 1
  out=$(LCTL_TEST_ENGINE=gufo LCTL_FAUX_PODMAN_LOGS="$GLOGSP" hf 'engine_bench_model') || return 1
  [ "$out" = "Qwen3.8 Flash Next" ] || return 1
  LCTL_TEST_ENGINE=gufo hf 'engine_bench_model' >/dev/null 2>&1 && return 1   # an empty route must die
  fresh_log
  out=$(LCTL_TEST_ENGINE=gufo LCTL_FAUX_PODMAN_LOGS="$GLOGOK" \
    LCTL_FAUX_METRICS="$ROOT/engines/gufo/tests/fixtures/metrics_snap1.txt" \
    LCTL_BENCH_UPTIME=2500 \
    LCTL_TEST_PATH="$FAUX_GUFO:$PATH" hf 'engine_bench_extras bench-runs-x' 2>&1) || return 1
  grep -q 'podman logs -t --tail 50' "$FAUXLOG" || return 1  # the W3.2 uptime capture (the ratio-of-sums §5)
  printf '%s' "$out" | python3 -c '
import json, sys
d = json.load(sys.stdin)
assert d["gen_avg"] == 20.0, d
assert d["tau"] == 12, d
assert d["route_spec"] == "dflash2", d
assert "cumulative" in d["metrics_note"], d' || return 1
  return 0
}

# G12c (fix:route-cache): the route canon GUFO_ROUTE_<prof> in canon.env —
#     a stamp hit: the route from the cache, ZERO log reads; a stamp
#     mismatch: the windowed `podman logs --since <stamp>` + a re-store; a
#     non-stamp (the legacy faux "running"): the legacy full parse and NO
#     store — the degeneration is byte-for-byte the former behavior
scen_g2_route_cache() {
  new_stack g2rc
  fresh_log
  local T1="2026-11-29T09:00:00.000000000Z" T2="2026-11-29T10:00:00.000000000Z" out
  LCTL_TEST_ENGINE=gufo hf "gufo_canon_set GUFO_ROUTE_qwen3.8_27b '$T1|dflash2|2|210000|model-cached'" >/dev/null 2>&1 || return 1
  out=$(LCTL_FAUX_STARTED_AT="$T1" LCTL_TEST_ENGINE=gufo \
    hf 'gufo_route_fresh qwen3.8-27b; printf "%s|%s" "$ROUTE_MODEL" "$ROUTE_CTX"') || return 1
  [ "$out" = "model-cached|210000" ] || return 1
  grep -q 'podman logs' "$FAUXLOG" && return 1                        # the hit — ZERO log reads
  fresh_log
  LCTL_FAUX_PODMAN_LOGS="$GLOGOK" LCTL_FAUX_STARTED_AT="$T2" LCTL_TEST_ENGINE=gufo \
    hf 'gufo_route_fresh qwen3.8-27b' >/dev/null 2>&1 || return 1
  [ "$(grep -c 'podman logs' "$FAUXLOG")" = 1 ] || return 1           # exactly one read
  grep -q "podman logs --since $T2" "$FAUXLOG" || return 1            # the WINDOW, not a full scan
  grep -q "GUFO_ROUTE_qwen3.8_27b=$T2|dflash2|1|262144|qwen3.8-27b-IQ4_XS-pure" \
    "$LCTL_TEST_STACK/.data/gufo/profiles/canon.env" || return 1      # re-stored under the new stamp
  fresh_log
  LCTL_TEST_ENGINE=gufo hf "gufo_canon_set GUFO_ROUTE_qwen3.8_27b sentinel" >/dev/null 2>&1 || return 1
  LCTL_TEST_ENGINE=gufo hf 'gufo_route_fresh qwen3.8-27b' >/dev/null 2>&1 || true
  grep -q 'podman logs --since' "$FAUXLOG" && return 1                # a non-stamp — no window (the full parse only)
  grep -q '^GUFO_ROUTE_qwen3.8_27b=sentinel$' \
    "$LCTL_TEST_STACK/.data/gufo/profiles/canon.env" || return 1      # and no store over the sentinel
  # the podman 5.7 HUMAN stamp form (2026-11-30 live find): normalized to
  # RFC3339 → the same cache, a hit (the seam sends the raw human form)
  fresh_log
  LCTL_TEST_ENGINE=gufo hf "gufo_canon_set GUFO_ROUTE_qwen3.8_27b '2026-11-30T06:00:00Z|dflash2|2|210000|model-human'" >/dev/null 2>&1 || return 1
  out=$(LCTL_FAUX_STARTED_AT="2026-11-30 09:00:00.123456789 +0300 MSK" LCTL_TEST_ENGINE=gufo \
    hf 'gufo_route_fresh qwen3.8-27b; printf "%s" "$ROUTE_MODEL"') || return 1
  [ "$out" = "model-human" ] || return 1
  grep -q 'podman logs' "$FAUXLOG" && return 1                        # normalized → the cache hit, ZERO reads
  return 0
}

# the section registration (the runner calls by the ADAPTER_FUNCS list)
# G21 the stub profiles (fix:stub-gate, the adapter side): the stubs are in
#     PROFILE_LIST, resolve to themselves, and their files carry
#     P_UNSUPPORTED (the core gate's data) + a numeric RAM field; the real
#     profiles carry no reason.
scen_g_stubs() {
  local out
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "$PROFILE_LIST"') || return 1
  case "$out" in *qwen4-35b*inkling2-mini*) ;; *) return 1 ;; esac
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "$(resolve_profile qwen4-35b)/$(resolve_profile inkling2-mini)/$(profile_unsupported_reason qwen3.8-27b)|$(engine_model_set inkling2-mini)|$(profile_field inkling2-mini 4)"') || return 1
  [ "$out" = "qwen4-35b/inkling2-mini/|inkling2_mini|50" ] || return 1
  out=$(LCTL_TEST_ENGINE=gufo hf 'profile_unsupported_reason qwen4-35b') || return 1
  [ -z "$out" ] || return 1   # qwen4-35b is a real profile — no reason
  out=$(LCTL_TEST_ENGINE=gufo hf 'profile_unsupported_reason inkling2-mini') || return 1
  [ -z "$out" ] || return 1   # inkling2-mini is a real profile now — no reason
  # glimmer is real on gufo (through its source extension) — no reason, the RAM gate 56
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "[$(profile_unsupported_reason glimmer)]|$(profile_field glimmer 4)|$(resolve_profile glimmer)"') || return 1
  [ "$out" = "[]|56|glimmer" ] || return 1
}

# G22 the glimmer profile + its source extension: the declaration; the
#     serve line (dflash2 + --mmproj, the model canon); the store mount
#     ONLY in its compose render (a profile without an extension — no
#     store line); engine_pull_extras: a profile without P_EXTENSION —
#     nothing; the first build — ONE one-shot container (the documented
#     install: keep-id, the store mounted, --yes, the pinned url@rev) +
#     the stamp; the stamp + the store dir — a skip without a container;
#     the store dir gone or another engine build — a rebuild, the stamp
#     moves; a failed build — die before the stamp; a malformed
#     declaration — die naming the profile
scen_g_extensions() {
  new_stack gext; fresh_log
  local ext="$LCTL_TEST_STACK/.data/gufo/extensions" c="$LCTL_TEST_STACK/.data/gufo/profiles/canon.env" y="$LCTL_TEST_STACK/compose.yml" out rc
  local url='https://github.com/franzmoca/muse-glimmer-gufo-extension@d13081140a96c32a291b989871da3e7aee9a6361'
  local run="podman run --rm --userns=keep-id:uid=1000,gid=1000 -v $ext:/home/gufo/.local/share/gufo/extensions"
  # the declaration + the render (the store mount only here)
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "$(profile_extension glimmer)|$(profile_extension qwen4-35b)|$(profile_unsupported_reason glimmer)~"') || return 1
  [ "$out" = "muse_glimmer=$url||~" ] || return 1
  LCTL_TEST_ENGINE=gufo hf 'set_models_dir glimmer; gufo_render_compose glimmer 262144' >/dev/null 2>&1 || return 1
  grep -qF -- '- ".data/gufo/models/glimmer:/models:ro"' "$y" || return 1
  grep -qF -- '- ".data/gufo/extensions:/home/gufo/.local/share/gufo/extensions"' "$y" || return 1
  grep -qF -- '--model /models/Muse-Glimmer-1.5-30B-UD-Q4_K_XL.gguf --speculative dflash2 --dflash-model /models/dflash-Muse-Glimmer-1.5-30B-Q4_K_M.gguf --mmproj /models/mmproj-Muse-Glimmer-1.5-30B-BF16.gguf --log-progress --served-model-name muse-glimmer-1.5-30b --sessions 4 --context 262144' "$y" || return 1
  LCTL_TEST_ENGINE=gufo hf 'set_models_dir qwen4-35b; gufo_render_compose qwen4-35b 262144' >/dev/null 2>&1 || return 1
  ! grep -q 'extensions' "$y" || return 1   # a profile without an extension — no store line
  # a profile without an extension — nothing to deliver, no container
  out=$(LCTL_TEST_ENGINE=gufo hf 'engine_pull_extras qwen4-35b' 2>&1); rc=$?
  [ "$rc" = 0 ] && ! grep -q 'podman' "$FAUXLOG" || return 1
  # the first build: one one-shot container of the pinned image, the stamp written
  out=$(LCTL_TEST_ENGINE=gufo hf 'engine_pull_extras glimmer' 2>&1); rc=$?
  [ "$rc" = 0 ] && printf '%s' "$out" | grep -q 'building the module for gufo 0.45.0' || return 1
  [ "$(grep -c 'podman run' "$FAUXLOG")" = 1 ] || return 1
  grep -qF "$run ghcr.io/gufo-org/toolboxes/gufo-runtime:0.45.0 gufo extension install --yes $url" "$FAUXLOG" || return 1
  [ "$(cat "$c")" = "GUFO_EXT_MUSE_GLIMMER=0.45.0|d13081140a96c32a291b989871da3e7aee9a6361" ] || return 1
  # the module in the store + the stamp → a skip without a container
  mkdir -p "$ext/muse_glimmer"; fresh_log
  out=$(LCTL_TEST_ENGINE=gufo hf 'engine_pull_extras glimmer' 2>&1); rc=$?
  [ "$rc" = 0 ] && printf '%s' "$out" | grep -q '— skip' && ! grep -q 'podman' "$FAUXLOG" || return 1
  # the store directory gone → a rebuild, the same stamp after it
  rmdir "$ext/muse_glimmer"; fresh_log
  LCTL_TEST_ENGINE=gufo hf 'engine_pull_extras glimmer' >/dev/null 2>&1 || return 1
  [ "$(grep -c 'podman run' "$FAUXLOG")" = 1 ] || return 1
  grep -q '^GUFO_EXT_MUSE_GLIMMER=0.45.0|' "$c" || return 1
  # another engine build → a rebuild by that image, the stamp moves
  mkdir -p "$ext/muse_glimmer"; fresh_log
  out=$(LCTL_TEST_ENGINE=gufo hf 'ENGINE_VERSION=9.9.9; IMAGE=ghcr.io/gufo-org/toolboxes/gufo-runtime:9.9.9; engine_pull_extras glimmer' 2>&1); rc=$?
  [ "$rc" = 0 ] && grep -qF "$run ghcr.io/gufo-org/toolboxes/gufo-runtime:9.9.9 gufo extension install --yes $url" "$FAUXLOG" || return 1
  grep -q '^GUFO_EXT_MUSE_GLIMMER=9.9.9|' "$c" || return 1
  # a failed build — die naming the retry, the stamp untouched
  fresh_log
  out=$(LCTL_FAUX_RUN_FAIL=1 LCTL_TEST_ENGINE=gufo hf 'ENGINE_VERSION=8.8.8; engine_pull_extras glimmer' 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'the module build failed' && printf '%s' "$out" | grep -q 'lctl pull gufo glimmer' \
    && grep -q '^GUFO_EXT_MUSE_GLIMMER=9.9.9|' "$c" || return 1
  # a malformed declaration — die naming the profile and the field
  out=$(LCTL_TEST_ENGINE=gufo hf 'profile_extension() { printf "%s\n" "muse_glimmer=https://x/y"; }; engine_pull_extras glimmer' 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'profile glimmer: P_EXTENSION must be' || return 1
  # the doctor's section: the stale state (the stamp names another build than the store's fact can confirm) + the store size line
  out=$(LCTL_TEST_ENGINE=gufo hf 'ENGINE_VERSION=7.7.7; gufo_extensions_report' 2>&1); rc=$?
  [ "$rc" = 0 ] && printf '%s' "$out" | grep -q '^  muse_glimmer: STALE (built for 9.9.9|' \
    && printf '%s' "$out" | grep -q '^store: '"$ext"' (' || return 1
  # through the core: pull_profile_models ENDS with the hook — pin-sized
  #     (sparse) files make the weights SKIP, the stamp of another build
  #     makes the module build (the ext-hook mutation stands on this)
  LCTL_TEST_ENGINE=gufo hf 'set_models_dir glimmer; weights_for glimmer | while IFS="|" read -r f size _r; do truncate -s "$size" "$MODELS_DIR/$f"; done' >/dev/null 2>&1 || return 1
  fresh_log
  LCTL_TEST_ENGINE=gufo hf 'set_models_dir glimmer; pull_profile_models glimmer' >/dev/null 2>&1 || return 1
  [ "$(grep -c 'podman run' "$FAUXLOG")" = 1 ] || return 1
  grep -q '^GUFO_EXT_MUSE_GLIMMER=0.45.0|' "$c" || return 1
  # the doctor's section now: built for this engine
  out=$(LCTL_TEST_ENGINE=gufo hf 'gufo_extensions_report' 2>&1); rc=$?
  [ "$rc" = 0 ] && printf '%s' "$out" | grep -q '^  muse_glimmer: built for gufo 0.45.0 (d13081140a96c32a291b989871da3e7aee9a6361)$' || return 1
  return 0
}

# G23 the dir set (glimmer_int4): the declaration resolves (field 1 = the
#     INT4 dir, the gate 56), the serve line points at /models/INT4 and
#     /models/assistant with no --mmproj, the pull delivers the nested
#     paths (every pin SKIPs on the size, without the network), check_types
#     is green on a full dir set without a gguf trunk and dies on a hole
scen_g_dirset() {
  new_stack dirset; fresh_log
  local y="$LCTL_TEST_STACK/compose.yml" out rc
  out=$(LCTL_TEST_ENGINE=gufo hf 'echo "$(resolve_profile glimmer_int4)|$(engine_model_set glimmer_int4)|$(profile_field glimmer_int4 1)|$(profile_field glimmer_int4 4)|$(profile_unsupported_reason glimmer_int4)~"') || return 1
  [ "$out" = "glimmer_int4|glimmer_int4|INT4|56|~" ] || return 1
  LCTL_TEST_ENGINE=gufo hf 'set_models_dir glimmer_int4; gufo_render_compose glimmer_int4 262144' >/dev/null 2>&1 || return 1
  grep -qF -- '--model /models/INT4 --speculative dflash2 --dflash-model /models/assistant --log-progress --served-model-name muse-glimmer-1.5-30b --sessions 4 --context 262144' "$y" || return 1
  ! grep -q -- '--mmproj' "$y" || return 1
  # the pull: fake the full set at the nested paths — every pin SKIPs without the network
  LCTL_TEST_ENGINE=gufo hf 'set_models_dir glimmer_int4; weights_for glimmer_int4 | while IFS="|" read -r f size _s _u _r; do mkdir -p "$MODELS_DIR/$(dirname "$f")"; truncate -s "$size" "$MODELS_DIR/$f"; done' >/dev/null 2>&1 || return 1
  fresh_log
  out=$(LCTL_TEST_ENGINE=gufo hf 'set_models_dir glimmer_int4; pull_profile_models glimmer_int4' 2>&1) || return 1
  [ "$(printf '%s' "$out" | grep -c '^SKIP:')" = 17 ] || return 1
  [ "$(grep -c 'curl' "$FAUXLOG")" = 0 ] || return 1
  # check_types: a full dir set is green without a gguf trunk; a hole dies
  out=$(LCTL_TEST_ENGINE=gufo hf 'set_models_dir glimmer_int4; check_types glimmer_int4' 2>&1); rc=$?
  [ "$rc" = 0 ] && printf '%s' "$out" | grep -q 'dir set' || return 1
  LCTL_TEST_ENGINE=gufo hf 'set_models_dir glimmer_int4; rm -f "$MODELS_DIR/INT4/config.json"' >/dev/null 2>&1
  out=$(LCTL_TEST_ENGINE=gufo hf 'set_models_dir glimmer_int4; check_types glimmer_int4' 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'not downloaded' || return 1
  # an unknown name (with a path shape) — die
  LCTL_TEST_ENGINE=gufo hf 'set_models_dir glimmer_int4; engine_pull_model bogus/path glimmer_int4' >/dev/null 2>&1 && return 1
  return 0
}

ADAPTER_FUNCS+=" gufo_scenarios"

gufo_scenarios() {
  if scen_g0_registry; then ok "G1: the gufo registry — 9 fields × 3 profiles by the task 3.1 literals, the R1+legacy aliases, the ladders, the EXP-007 ref, the pin sums (flash=111334654778)"; else bad "G1 registry/pins"; fi
  if scen_g0_pins_download; then ok "G2: the pins/delivery — file:// PASS sha, a SKIP without the network, a SHA-MISMATCH with removal, a 'low disk' preflight before the traffic, a pull by name (unknown → die)"; else bad "G2 pins/delivery"; fi
  if scen_g0_check_types; then ok "G3: check_types on the gguf fixtures — green/RED/'nothing to check'"; else bad "G3 check_types"; fi
  if scen_g1_serve_args; then ok "G4: serve_args — the qwen3.8-27b canon byte-for-byte (with --mmproj, fix:w43), the parallel/flash role tokens + the cache tiers, the cleanliness, a foreign token → die"; else bad "G4 serve_args"; fi
  if scen_g1_canon; then ok "G5: canon.env — an upsert without duplicates, foreign keys intact, a read, unknown → ''"; else bad "G5 canon.env"; fi
  if scen_g1_compose; then ok "G6: the compose golden — name: gufo, the journald log pin (fix:log-pin), the F9 flags, the mounts/port, the field-7 fallback, the pair-canon stickiness (the REQ stamp), the LCTL_SESSIONS override; the stage-8 contract: a target directory gets compose.yml (the tpl+canon.env inputs), without an argument — \$STACK_DIR"; else bad "G6 compose render"; fi
  if scen_g1_probe_ok; then ok "G7: the probe ladder ok — 196608(load_failed)→163840(ok): exactly 2 ups, the canon 163840, the journal with verdicts, 131072 not reached"; else bad "G7 probe ok"; fi
  if scen_g1_probe_fact; then ok "G8: the probe fact≠request (2.1-F4) — the canon = the fact 163840 + the WARN F21, the ladder STOPS (1 up)"; else bad "G8 probe fact"; fi
  if scen_g1_probe_die; then ok "G9: the probe full refusal — die \"this too is a result\" (not the rc1 branch), canon.env not created, the journal 3 refusals"; else bad "G9 probe die"; fi
  if scen_g1_probe_single; then ok "G10: single (the ladder '-') — the probe not called (0 ups), the canon = field 7, the compose rendered"; else bad "G10 probe single"; fi
  if scen_g1_probe_reopen; then ok "G10b: the pair canon re-open (fix:canon-req) — an older request's canon does not answer the new one: the ladder re-probes, the REQ stamp moves"; else bad "G10b probe reopen"; fi
  if scen_g2_health_path_gufo; then ok "G11: the K-1 gufo side — wait_health curls /ready (ENGINE_HEALTH_PATH), /health not called"; else bad "G11 health-path gufo"; fi
  if scen_g2_health; then ok "G12: the health dialect — parse_route a name with spaces, engine_health_ok unconditional, the smoke 3 prompts + exactly 1 retry + the die branches, hline+JSON"; else bad "G12 health dialect"; fi
  if scen_g2_route_cache; then ok "G12c: the route cache (fix:route-cache) — a stamp hit: ZERO log reads; a mismatch: the windowed --since read + a re-store; a non-stamp: the legacy full parse, no store"; else bad "G12c route cache"; fi
  if scen_g2_doctor; then ok "G13: the gufo doctor — the inventory+types green, the configured line, the best-effort /metrics, an empty set without die, the gpu-lock"; else bad "G13 doctor"; fi
  if scen_g_smoke_vision; then ok "G2v: the smoke vision — an mmproj in the set → the 6th request with an image_url, SMOKE: OK, exactly 6 calls (fix:w43)"; else bad "G2v smoke-vision"; fi
  if scen_g3_cmp_ref; then ok "G14: cmp_ref — not taken → a WARN, the ±25% window → PASS, a regression → WARN+hint"; else bad "G14 cmp_ref"; fi
  if scen_g3_agent_happy; then ok "G15: the agent-check happy — 25 chat POSTs, the summary PASS=0 WARN=4 FAIL=0 (the qwen3.8-27b refs are not taken — EXP-007), the state removed, the restart-restore reuse=live"; else bad "G15 agent-check happy"; fi
  if scen_g3_agent_warn; then ok "G16: the agent-check qwen3.8-27b — the references not taken: PASS=0 WARN=4 FAIL=0 rc 0, reuse=disk"; else bad "G16 agent-check WARN"; fi
  if scen_g3_agent_fail; then ok "G17: the agent-check reuse=none — FAIL=1 rc 1 (the disk-restore did not work)"; else bad "G17 agent-check FAIL"; fi
  if scen_g3_switch; then ok "G18: the switch hipfire↔gufo — the hipfire off BEFORE the first up, the gufo flash bootstrap (the pins SKIP, the canon pre-seeded → the probe skipped), the gufo-compose units, the gufo canon"; else bad "G18 switch"; fi
  if scen_w1_plain; then ok "W1: the gufo panel plain W3.2 — 3 ticks over the metrics fixtures: [engine] (the uptime from the -t stamp presence, dflash2 K=7, f16 (16 bit), the 12/64 GiB budgets, lost 0; no Status row — D4), [metrics] the shared block (the last 21.4/98.7 gauge, cache 990.0k of 1.0M (99.0 %), accepted 60.0 % · τ — (tick1 — the session base, v2), queue 0 of 1 requests (fix:queue-deferred-gufo), ttft -, generated 50.0k), the row-2 specificity removed, the live pulse +300/+512, the done pulse drafts +60 cycles/tick (ΔK_ROUNDS), the logs with -t (the stamp cut off), no \"?\""; else bad "W1 plain stream"; fi
  if scen_w1_dead; then ok "W1: a dead server — exactly 3 \"unreachable\" lines (one per tick), /metrics = the ticks, no traceback"; else bad "W1 dead-server"; fi
  if scen_w1_selfcheck; then ok "W1: the gufo panel selfcheck — the frame 109/109 + the engine 60/60 (the §5 v2 method W3.3: the active window — the session ratio-of-sums over the per-second counters (gen/prefill/τ), the anti-wall \"2 min of 5\", the gauges-\"last\", uptime_from_log, the v2 scheme, the draft pulse ΔK_ROUNDS, the hold semantics (the Δseconds gates: a seed \"-\", a done → cache, a quiet one → holds, a recreate → a reset), the parsers+draft_limit, the plain pins)"; else bad "W1 selfcheck"; fi
  if scen_w1_dispatcher; then ok "W1: lctl watch via the real dispatcher — exec python ENGINE_WATCH_TUI (engine_watch_env → the frame PYTHONPATH, LCTL_WATCH_ENGINE from the core), the stream rc 0"; else bad "W1 watch dispatcher"; fi
  if scen_g19_inpod; then ok "fix-r1: the adapter compose global — gufo: '--in-pod false' BEFORE -f on up/stop/down; hipfire: a call without the flag (EXP-002: the pod wrapper × --userns are incompatible)"; else bad "fix-r1 in-pod"; fi
  if scen_g_stubs; then ok "G21: the stub-gate data (fix:stub-gate) — the former stubs qwen4-35b/inkling2-mini are REAL on gufo (resolved as themselves, no reason, numeric RAM 50), glimmer real through its extension; the stubs remain on halogen (inkling2+glimmer) /hipfire (qwen4+inkling2+glimmer)"; else bad "G21 stubs"; fi
  if scen_g_extensions; then ok "G22: glimmer + its source extension — the declaration, the serve line (dflash2 + --mmproj, the muse-glimmer-1.5-30b canon), the store mount ONLY in its render; engine_pull_extras — no extension: nothing; the first build: ONE one-shot container (keep-id, the store mounted, --yes, url@rev) + the stamp; the stamp + the store dir: a skip without a container; the store gone / another engine build: a rebuild; a failed build: die before the stamp; a malformed declaration: die; pull_profile_models ends with the hook (the weights SKIP, the module builds); the doctor's extensions section (STALE → built)"; else bad "G22 extensions"; fi
  if scen_g_dirset; then ok "G23: the dir set (glimmer_int4) — field 1 carries paths (the INT4 dir), the serve line /models/INT4 + /models/assistant with no --mmproj, the pull delivers the nested paths (17 SKIP without the network), check_types green on a full dir set / dies on a hole, an unknown path → die"; else bad "G23 dir set"; fi
  if scen_g_bench_hooks; then ok "G20: the bench hooks (stage 7) — engine_bench_model the name from load_completed (including one with spaces), an empty route → die; engine_bench_extras the gen_avg 20.0 (the W3.2 uptime seam, the -t capture in the journal) + tau 12 + the route_spec from the log"; else bad "G20 bench hooks"; fi
}
