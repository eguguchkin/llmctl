# shellcheck shell=bash
# ── gufo: the profile registry (the format is the core contract, core/profiles.sh) ─
# Format v2 — ONE FILE per profile: profiles/<id>.env, sourced into P_*
# variables by profile_src (core/profiles.sh). This file keeps only the
# registry's skeleton: the list, the default, the alias normalization and
# the P_*-file readers (ref_get / profile_ladder). The values and their
# comments live in the profile files themselves.
# The canon names are R1 (agnostic): flash-multi→flash; the 27b profile is
# ONE since 2026-12-08 — qwen3.8-27b (renamed from 27b-parallel; the solo
# 27b profile deleted, the owner's call). The values are the legacy
# lib/profiles.sh lineage (AGENT-CONFIGS pp.3–4; a divergence
# without a new window is forbidden).
#
# @typedef profile_id: 'qwen3.8-27b' | 'flash' | 'qwen4-35b' | 'inkling2-mini'
# @typedef weight_set: '27b' | 'flash' | 'qwen4_35b' | 'inkling2_mini'

PROFILE_LIST="qwen3.8-27b flash qwen4-35b inkling2-mini"
# @type profile_id PROFILE_DEFAULT=qwen3.8-27b
PROFILE_DEFAULT=qwen3.8-27b
# qwen4-35b and inkling2-mini are REAL on gufo (the weights pinned in
# models.sh); the stub ids remain on halogen/hipfire only (their adapters'
# profile files carry P_UNSUPPORTED).

# Purpose: a profile's agent-check reference value — P_REF_<METRIC> from
#   the profile file (metrics: session | followup | restore | docq). The
#   1:1 ref_get lineage.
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
#   file; '-' = no probe (single), the values space-separated in DESCENDING
#   order (the first that loads = the canon).
#
# @param 1: profile_id      # the canonical profile id
# @stdout string            # the ladder ('196608 163840 131072') or '-'
# @returns integer          # always 0
profile_ladder() {
  (
    profile_src "$1" || { printf -- '-\n'; exit 0; }
    printf '%s\n' "${P_PROBE_LADDER:--}"
  )
}

# Purpose: normalize a profile alias to the canonical id (R1): every 27b
#   name (canon qwen3.8-27b, legacy 27b/27b-parallel/27b-single/27b-multi/
#   single/multi) → qwen3.8-27b; flash and legacy flash-multi → flash;
#   a canon passes as is.
#
# @param 1: string          # an alias (incl. legacy) or a canonical id
# @stdout profile_id        # the canonical id (only on rc 0)
# @returns integer          # 0 — the canon printed; 1 — an unknown value
resolve_profile() {
  case "$1" in
    27b|27b-single|single|27b-parallel|27b-multi|multi|qwen3.8-27b) echo qwen3.8-27b ;;
    flash|flash-multi)             echo flash ;;
    qwen4-35b|inkling2-mini)       echo "$1" ;;   # pass-through: the qwen4-35b and inkling2-mini profiles resolve by name
    *) return 1 ;;
  esac
}
