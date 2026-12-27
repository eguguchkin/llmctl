# shellcheck shell=bash
# ── gufo: the profile registry (the format is the core contract, core/profiles.sh) ─
# Format v2 — ONE FILE per profile: profiles/<id>.env, sourced into P_*
# variables by profile_src (core/profiles.sh). This file keeps only the
# registry's skeleton: the list, the default, the id normalization and
# the P_*-file readers (ref_get / profile_ladder). The values and their
# comments live in the profile files themselves.
# The 27B-class profile is qwen3.8-27b (2 sessions × 210k — the 60 GiB
# machine form). The values are the lib/profiles.sh lineage
# (AGENT-CONFIGS pp.3–4; a divergence without a new window is forbidden).
#
# @typedef profile_id: 'qwen3.8-27b' | 'flash' | 'qwen4-35b' | 'inkling2-mini' | 'glimmer' | 'glimmer_int4'
# @typedef weight_set: '27b' | 'flash' | 'qwen4_35b' | 'inkling2_mini' | 'glimmer' | 'glimmer_int4'

PROFILE_LIST="qwen3.8-27b flash qwen4-35b inkling2-mini glimmer glimmer_int4"
# @type profile_id PROFILE_DEFAULT=qwen3.8-27b
PROFILE_DEFAULT=qwen3.8-27b
# qwen4-35b, inkling2-mini and glimmer are REAL on gufo (the weights pinned
# in models.sh); glimmer is served through a source extension — its module
# is delivered at pull (P_EXTENSION in the profile file, extensions.sh).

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

# Purpose: the source engine extension a profile is served through —
#   P_EXTENSION from the profile file: 'name=<https-url>@<revision>' (the
#   name — gufo's extension name rule ^[a-z][a-z0-9_]*$; the module is
#   built from the pinned revision, extensions.sh); '' = the profile needs
#   no extension.
#
# @param 1: profile_id      # the canonical profile id
# @stdout string            # 'name=<url>@<rev>' or ''
# @returns integer          # always 0
profile_extension() {
  (
    profile_src "$1" || exit 0
    printf '%s\n' "${P_EXTENSION:-}"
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
    flash|qwen3.8-27b|qwen4-35b|inkling2-mini|glimmer|glimmer_int4) echo "$1" ;;
    *) return 1 ;;
  esac
}
