# shellcheck shell=bash
# ── halogen: the profile registry (the format is the core contract, core/profiles.sh) ──
# Format v2 — ONE FILE per profile: profiles/<id>.env, sourced into P_*.
# The profiles: flash (Flash-Next, the 0.20.7+ lineage), qwen3.8-27b (the
# ht4 4-bit 27B checkpoint — halogen 0.21.0+ serves it; 2 slots × 210000 —
# the 60 GiB machine form), qwen4-35b (the halogen-qwen4-35b set, the
# 0.22.0+ checkpoint line), the inkling2-mini stub and the glimmer stub.
# This file keeps
# only the registry's skeleton: the list, the default, the id
# normalization and the P_*-file readers (ref_get / profile_ladder). The
# values and their «why» comments live in the profile file itself.
#
# @typedef profile_id: 'flash' | 'qwen3.8-27b' | 'qwen4-35b' | 'inkling2-mini' | 'glimmer'
# @typedef weight_set: 'halogen_flash' | 'halogen_27b' | 'halogen_qwen4_35b'

PROFILE_LIST="flash qwen3.8-27b qwen4-35b inkling2-mini glimmer"
# @type profile_id PROFILE_DEFAULT=flash
PROFILE_DEFAULT=flash
# inkling2-mini and glimmer — the STUBS (P_UNSUPPORTED in their profile
# files): listed for every engine (R1), refused by start/use/pull (core
# profile_stub_gate); the refusal stays until a separate-image preview is
# wired (inkling2-mini) / halogen serves the model (glimmer).

# Purpose: a profile's agent-check reference value — P_REF_<METRIC> from
#   the profile file (metrics: session | followup | restore | docq). A 1:1
#   ref_get port.
#
# @param 1: profile_id      # the canonical profile id
# @param 2: string          # the metric (session|followup|restore|docq)
# @stdout string            # seconds ('' = the reference not taken)
# @returns integer          # always 0
ref_get() {
  (
    profile_src "$1" || exit 0
    local var="P_REF_$(printf '%s' "$2" | tr '[:lower:]' '[:upper:]')"
    printf '%s\n' "${!var:-}"
  )
}

# Purpose: the profile's probe ladder — P_PROBE_LADDER from the profile
#   file; halogen is always '-' (the pool is adjusted by the engine,
#   KV_POOL_FIT=1).
#
# @param 1: profile_id      # the canonical profile id
# @stdout string            # the ladder or '-'
# @returns integer          # always 0
profile_ladder() {
  (
    profile_src "$1" || { printf -- '-\n'; exit 0; }
    printf '%s\n' "${P_PROBE_LADDER:--}"
  )
}

# Purpose: normalize a profile id to the canonical id: a PROFILE_LIST id
#   passes as is, anything else is refused.
#
# @param 1: string          # a profile id
# @stdout profile_id        # the canonical id (only on rc 0)
# @returns integer          # 0 — the canon printed; 1 — an unknown value
resolve_profile() {
  case "$1" in
    flash|qwen3.8-27b|qwen4-35b|inkling2-mini|glimmer) echo "$1" ;;
    *) return 1 ;;
  esac
}
