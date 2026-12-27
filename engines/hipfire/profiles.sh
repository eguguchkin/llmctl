# shellcheck shell=bash
# ── hipfire: the profile registry (the format is the core contract, core/profiles.sh) ──
# Format v2 — ONE FILE per profile: profiles/<id>.env, sourced into P_*
# variables. The hipfire files carry the 5 core-contract fields only (no
# adapter dialect fields). The profile names are engine-agnostic (1.2):
# qwen3.8-27b / flash / qwen4-35b / inkling2-mini / glimmer.
#
# @typedef profile_id: 'qwen3.8-27b' | 'flash' | 'qwen4-35b' | 'inkling2-mini' | 'glimmer'

PROFILE_LIST="qwen3.8-27b flash qwen4-35b inkling2-mini glimmer"
# @type profile_id PROFILE_DEFAULT=qwen3.8-27b
PROFILE_DEFAULT=qwen3.8-27b
# qwen4-35b / inkling2-mini / glimmer — STUBS (P_UNSUPPORTED in their profile
# files): listed for every engine (R1), refused by start/use/pull (core
# profile_stub_gate) — hipfire registers neither Inkling-2 nor Qwen4-35B-A3B,
# and its Muse Glimmer carrier serves the 1.0 model only.
# the flash RAM-gate threshold (P_RAM_GIB=80) is checked by profile_field 4;
# 80 = 72 (the registry minimum) + a margin (the lane store + the OS);
# calibrated on a 128 GB machine.

# Purpose: normalize a profile id to the canonical id: a PROFILE_LIST id
#   passes as is, anything else is refused.
#
# Side effects: only printing the id to stdout; touches no files, globals
#   or env.
#
# Limitations/assumptions: the argument — the string as is (the live calls
#   pass the user's lctl start <engine> <profile> / pull / use input);
#   an unrecognized value is refused by rc 1 without output, the refusal
#   text is the caller's (die with PROFILE_LIST).
#
# @param 1: string          # a profile id
# @stdout profile_id        # the canonical id (only on rc 0)
# @returns integer          # 0 — the canon printed; 1 — an unknown value (empty stdout)
resolve_profile() {
  case "$1" in
    flash|qwen3.8-27b|qwen4-35b|inkling2-mini|glimmer) echo "$1" ;;
    *) return 1 ;;
  esac
}
