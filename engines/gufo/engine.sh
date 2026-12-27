# shellcheck shell=bash
# ── gufo: canon.env (the engine canon beyond .env) + the probe context search ──
# gufo without a cfgset: engine_apply_profile = the context resolver (§1.5
# task 3.1). The core canon in .env (LCTL_*) is a reproducible document; the
# probe canons (= STATE, found by search) live in $STATE_BASE/canon.env
# (R4, the GUFO_CONTEXT_<profile> keys), the core neither reads nor
# overwrites them. The only writer is the adapter (apply_profile/probe), an
# atomic tmp+mv write (the write_canon pattern). A manual canon.env
# edit = state — it survives use. The <profile>_<sessions> pairs
# degenerate into GUFO_CONTEXT_<prof>: the R1 surface has no sessions — a
# table constant (OQ-1; the env LCTL_SESSIONS is read ONLY by this file —
# zero core surface).

# Purpose: the profile's canon context — the last GUFO_CONTEXT_<norm-profile>=…
#   line in $STATE_BASE/canon.env; no file/key → empty (the caller decides:
#   the table's field 7 or a probe).
#
# Side effects: only reading the file and printing to stdout.
#
# @param 1: profile_id      # the canonical id (hyphens → underscores in the key)
# @stdout /^[0-9]*$/        # the context or ''
# @returns integer          # always 0 — a grep refusal silenced
gufo_canon_context() {
  local key="GUFO_CONTEXT_$(printf '%s' "$1" | tr '-' '_')"
  [ -f "$STATE_BASE/canon.env" ] || return 0
  grep -E "^$key=" "$STATE_BASE/canon.env" 2>/dev/null | tail -n 1 | cut -d= -f2- || true
}

# Purpose: write one KEY=value line into $STATE_BASE/canon.env — an upsert
#   (foreign keys kept, no key duplicates), an atomic tmp+mv replacement
#   (a parallel reader — the render — never sees a half-file).
#
# Side effects: mkdir -p $STATE_BASE; an OVERWRITE of canon.env (mv, the
#   inode changes). Prints nothing to stdout.
#
# @param 1: /^[A-Z][A-Z0-9_]*$/ # the canon key (letters/digits/underscore —
#                              the grep template is not escaped)
# @param 2: string           # the value (may contain spaces and '|')
# @returns integer           # 0 on return — a write failure terminates (set -e)
gufo_canon_set() {
  mkdir -p "$STATE_BASE"
  { grep -vE "^$1=" "$STATE_BASE/canon.env" 2>/dev/null || true; printf '%s=%s\n' "$1" "$2"; } \
    > "$STATE_BASE/canon.env.tmp"
  mv -f "$STATE_BASE/canon.env.tmp" "$STATE_BASE/canon.env"
}

# Purpose: the profile's canon request — the last
#   GUFO_CONTEXT_REQ_<norm-profile>=… line: the field-7 request the accepted
#   GUFO_CONTEXT_<norm-profile> answers (the stickiness stamp of the pair
#   canon). No file/key → empty (the caller treats the pair as not sticky).
#
# Side effects: only reading the file and printing to stdout.
#
# @param 1: profile_id      # the canonical id (hyphens → underscores in the key)
# @stdout /^[0-9]*$/        # the request or ''
# @returns integer          # always 0 — a grep refusal silenced
gufo_canon_context_req() {
  local key="GUFO_CONTEXT_REQ_$(printf '%s' "$1" | tr '-' '_')"
  [ -f "$STATE_BASE/canon.env" ] || return 0
  grep -E "^$key=" "$STATE_BASE/canon.env" 2>/dev/null | tail -n 1 | cut -d= -f2- || true
}

# Purpose: accept a probed context — the pair canon: the accepted context
#   AND the request it answers (the stickiness stamp). The stamp is what
#   makes a profile's field-7 change re-open the ladder instead of
#   silently keeping the old accepted context (fix:canon-req — the host
#   acceptance of the glimmer 524288 bump, 2026-12-27).
#
# @param 1: profile_id      # the canonical profile id
# @param 2: /^[0-9]+$/      # the accepted context (in tokens)
# @returns integer          # 0 on return — a write failure terminates (set -e)
gufo_canon_accept() {
  gufo_write_canon "$1" "$2"
  gufo_canon_set "GUFO_CONTEXT_REQ_$(printf '%s' "$1" | tr '-' '_')" \
    "$(profile_field "$1" 7)"
}

# Purpose: write the profile's context canon into $STATE_BASE/canon.env.
#
# @param 1: profile_id      # the canonical profile id
# @param 2: /^[0-9]+$/      # the canon's context (in tokens)
# @returns integer          # 0 on return — a write failure terminates (set -e)
gufo_write_canon() {
  gufo_canon_set "GUFO_CONTEXT_$(printf '%s' "$1" | tr '-' '_')" "$2"
}

# Purpose: the cached route — GUFO_ROUTE_<prof>=<stamp>|<spec>|<sessions>|<ctx>|<model>
#   in canon.env (gufo_canon_set). <stamp> — the container's StartedAt: the
#   entry is valid ONLY while the stamp matches the live container (any
#   restart/recreate changes StartedAt and invalidates it by definition).
#
# @param 1: profile_id      # the canonical profile id (the cache key)
# @param 2: string          # the live stamp (podman inspect .State.StartedAt)
# @globals out              # ROUTE_SPEC/ROUTE_SESSIONS/ROUTE_CTX/ROUTE_MODEL
# @returns integer          # 0 — a hit (the globals filled); 1 — a miss /
#                           # a stale stamp / a broken entry (the globals zeroed)
gufo_route_cache_load() {
  ROUTE_SPEC=""; ROUTE_SESSIONS=""; ROUTE_CTX=""; ROUTE_MODEL=""
  local key="GUFO_ROUTE_$(printf '%s' "$1" | tr '-' '_')" line want got rest
  [ -f "$STATE_BASE/canon.env" ] || return 1
  want="$2"
  [ -n "$want" ] || return 1
  line=$(grep -E "^$key=" "$STATE_BASE/canon.env" 2>/dev/null | tail -n 1 | cut -d= -f2-) || true
  [ -n "$line" ] || return 1
  got="${line%%|*}"; [ "$got" = "$want" ] || return 1
  rest="${line#*|}"
  ROUTE_SPEC="${rest%%|*}"; rest="${rest#*|}"
  ROUTE_SESSIONS="${rest%%|*}"; rest="${rest#*|}"
  ROUTE_CTX="${rest%%|*}"; ROUTE_MODEL="${rest#*|}"
  [ -n "$ROUTE_SPEC" ] || { ROUTE_SPEC=""; return 1; }
}

# Purpose: store the current ROUTE_* into the cache (see the loader).
#
# @param 1: profile_id      # the canonical profile id (the cache key)
# @param 2: string          # the live stamp (podman inspect .State.StartedAt)
# @returns integer          # 0 on return — a write failure terminates (set -e)
gufo_route_cache_store() {
  gufo_canon_set "GUFO_ROUTE_$(printf '%s' "$1" | tr '-' '_')" \
    "$2|${ROUTE_SPEC:-}|${ROUTE_SESSIONS:-}|${ROUTE_CTX:-}|${ROUTE_MODEL:-}"
}

# Purpose: the probe context search (2.1 1:1 in spirit, the adapter's
#   body) — iterate the ladder in DESCENDING order: per step — a compose
#   re-render (gufo_render_compose), `compose up -d --force-recreate`,
#   gufo_wait_load. The attempt verdicts: load_failed (an early exit), a
#   timeout, success. A success is cross-checked with the order: ROUTE_CTX
#   (the fact from load_completed) ≠ the ordered step → the canon = the FACT
#   + a WARN, the ladder STOPS (the 2.1-F4 insurance; the engine does NOT
#   truncate — F21). A success/fact → gufo_canon_accept (the pair: the context + the REQ stamp) + rc 0. A failure of
#   the WHOLE ladder → the attempts table (the journal) to stderr + die
#   "this too is a result" (OQ-2: loud, NOT the rc 1 "partial key refusal"
#   branch).
#
# Side effects: mkdir -p $LOG_DIR; the attempts journal
#   $LOG_DIR/probe-<profile>-<sessions>.log (truncated at the start); up to
#   N compose up --force-recreate (per steps); WRITES GUFO_CONTEXT_<prof>
#   into canon.env on success; die (exit 1) on a full failure.
#
# Limitations/assumptions: called from engine_apply_profile only when the
#   profile has no ladder = '-' → rc 1 without actions (single — not an
#   error); requires CONTAINER/LOG_DIR (dispatcher), compose (the core),
#   parse_route/gufo_wait_load (health.sh), gufo_canon_accept (above). The
#   poll step/early-exit — env LCTL_HEALTH_POLL/LCTL_LOADFAIL_AFTER (the
#   battery speeds them up).
#
# @param 1: profile_id      # the canonical profile id
# @param 2: /^[0-9]+$/      # sessions (the attempts' admission)
# @param 3: string          # the ladder (space-separated, descending)
# @returns integer          # 0 — a step loaded (the canon written);
#   1 — no ladder; die (exit 1) on a full failure
gufo_probe() {
  local prof="$1" sessions="$2" ladder="$3" step verdict
  if [ -z "$ladder" ] || [ "$ladder" = "-" ]; then return 1; fi
  mkdir -p "$LOG_DIR"
  local journal="$LOG_DIR/probe-$prof-$sessions.log"
  : > "$journal"
  for step in $ladder; do
    printf '%s\n' "step $step: a load attempt (sessions $sessions)" | tee -a "$journal"
    gufo_render_compose "$prof" "$step"
    compose up -d --force-recreate 2>&1 | tail -2
    if gufo_wait_load 180; then
      # parse_route filled the ROUTE_* on the last gufo_wait_load call
      if [ -n "$ROUTE_CTX" ] && [ "$ROUTE_CTX" != "$step" ]; then
        # 2.1-F4 — the «canon = fact» insurance: the fact IS the server's
        # actual state; we do not continue with the bigger steps
        printf '%s\n' "step $step: the engine came up with the actual $ROUTE_CTX — accepting the fact" | tee -a "$journal"
        warn "probe: requested context $step, the server came up at $ROUTE_CTX — the request diverges from the fact; the engine does NOT downsize (F21: only validation with an explicit refusal) — a typical cause: the machine runs an old dispatcher, update the tree (git pull of the clone); canon $ROUTE_CTX, not continuing with the bigger ladder steps"
        gufo_canon_accept "$prof" "$ROUTE_CTX"
        return 0
      fi
      gufo_canon_accept "$prof" "$step"
      printf '%s\n' "step $step: OK — canon" | tee -a "$journal"
      return 0
    fi
    # fix:failpattern-pipe (core mirror): without -q — see health.sh: the rc must
    # answer "found / not found", not "the producer died by SIGPIPE"
    if podman logs "$CONTAINER" 2>&1 | grep 'load_failed' >/dev/null 2>&1; then
      verdict="load_failed (admission/load refusal)"
    else
      verdict="timeout 180s"
    fi
    printf '%s\n' "step $step: REFUSED — $verdict" | tee -a "$journal"
    # the admission numbers/failure cause live in the engine log — a tail
    # into the journal, otherwise the next attempt overwrites the container
    # log and the numbers are lost
    podman logs --tail 12 "$CONTAINER" 2>&1 | sed 's/^/  log: /' >> "$journal" || true
  done
  echo "probe attempts (journal: $journal):" >&2
  sed 's/^/  /' "$journal" >&2
  die "probe: all the ladder steps refused (profile $prof × sessions $sessions) — this too is a result (PLAN); set the context manually: env LCTL_CONTEXT is not provided — add a step to probe_ladder_$prof (engines/gufo/profiles.sh) or relax the engine admission"
}

# Purpose: the engine_apply_profile hook (contract §2.3; the gufo version is
#   a context resolver, gufo has no cfgset): a ladder exists AND no canon-env
#   pair AND the server is not healthy (no load_completed in the log) → a
#   ladder probe; a canon exists → "probe skipped"; single/healthy → the
#   table's field 7. Then a canon.env upsert and a compose re-render for the
#   final context (the core does the final --force-recreate right after).
#
# Side effects: gufo_canon_accept; on a probe — up to N recreates (see
#   gufo_probe); gufo_render_compose (compose.yml for the final context);
#   log lines; podman logs (the parse_route/healthy gate).
#
# Limitations/assumptions: prof — a canonical id (the resolve_profile
#   normalization at the caller). A full probe failure → die (exit 1) — a
#   loud result, not a silent rc 1 (OQ-2). A healthy server is not disturbed
#   by the probe (the install parity: "healthy — no recreate needed");
#   sessions — the LCTL_SESSIONS env (OQ-1) or the table's field 6.
#
# @param 1: string   # the canonical profile id
# @returns integer  # 0 — the context resolved and the compose rendered;
#   1 — a full ladder failure (rc, not death: the caller's recreate +
#   wait_health fail rolls the switch back per cmd_use)
engine_apply_profile() {
  local prof="$1" sessions ladder ctx req reqc
  sessions="${LCTL_SESSIONS:-$(profile_field "$prof" 6)}"
  ladder=$(profile_ladder "$prof")
  req=$(profile_field "$prof" 7)
  ctx=$(gufo_canon_context "$prof")
  reqc=$(gufo_canon_context_req "$prof")
  gufo_route_fresh "$prof"   # fix:route-cache — the cache → the window → the full scan (the healthy gate reads ROUTE_SPEC)
  # the pair canon is runtime state of the ladder for THIS request: the
  # accepted context sticks while its REQ stamp equals the profile's field
  # 7 (a restart or an engine switch without a re-probe); an empty or
  # divergent pair — a profile's field-7 change — re-opens the ladder from
  # the request's top (a stale accepted step of an older request must not
  # hide the new one)
  if [ -n "$ladder" ] && [ "$ladder" != "-" ] \
     && { [ -z "$ctx" ] || [ "$reqc" != "$req" ]; }; then
    if [ -z "$ctx" ]; then
      log "gufo: no pair canon ($prof × $sessions) — probing the ladder: $ladder"
    else
      log "gufo: the pair canon ($prof × $sessions) answers a ctx-$reqc request, the profile asks $req — re-probing the ladder: $ladder"
    fi
    ( gufo_probe "$prof" "$sessions" "$ladder" ) || return 1   # the subshell turns the probe's die into rc 1 (the contract: not death)
    ctx=$(gufo_canon_context "$prof")
  elif [ -n "$ctx" ]; then
    log "gufo: the pair canon ($prof × $sessions): context $ctx — probe skipped"
  else
    ctx=$req
  fi
  gufo_canon_accept "$prof" "$ctx"
  gufo_render_compose "$prof" "$ctx"
}
