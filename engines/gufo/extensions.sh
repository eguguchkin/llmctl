# shellcheck shell=bash
# ── gufo: a profile's source extension (the engine_pull_extras hook) ───────
# A profile served through a source extension (P_EXTENSION="name=<url>@<rev>"
# in its profile file) needs the extension's MODULE in the gufo store before
# the first serve. The runtime image carries the extension SDK and the
# toolchain, so the module is built INSIDE the pinned image (the documented
# install — gufo docs/extensions.md) and stored under
# ENGINE_EXTENSIONS_DIR (the host side of the store; the serving container
# gets it at ENGINE_EXTENSIONS_MOUNT). A module matches ONE engine build —
# the compiler, ROCm, flags and API it was built against — so the stamp
# GUFO_EXT_<NAME>=<ENGINE_VERSION>|<rev> in canon.env is valid only for the
# pinned engine version: an image bump means a rebuild at the next
# start/pull (gufo skips a module built for another build). The hook runs
# in the pull phase (core pull_profile_models): every start/use/pull path
# delivers the module BEFORE any `compose up`, and a failed build stops the
# command before a container is raised.

# Purpose: the extension stamp — the last GUFO_EXT_<NAME>=… line in
#   $STATE_BASE/canon.env (the name upper-cased); '' = no stamp.
#
# @param 1: /^[a-z][a-z0-9_]*$/ # the extension name (gufo's manifest rule)
# @stdout string             # '<ENGINE_VERSION>|<rev>' or ''
# @returns integer          # always 0 — a grep refusal silenced
gufo_ext_stamp() {
  local key="GUFO_EXT_$(printf '%s' "$1" | tr '[:lower:]' '[:upper:]')"
  [ -f "$STATE_BASE/canon.env" ] || return 0
  grep -E "^$key=" "$STATE_BASE/canon.env" 2>/dev/null | tail -n 1 | cut -d= -f2- || true
}

# Purpose: the engine_pull_extras hook — deliver the profile's source
#   extension module: the stamp matches the pinned engine version and
#   revision AND the store holds the extension → a skip without a
#   container; otherwise a one-shot container of the pinned image builds
#   the module into the store (the documented install: the keep-id mapping
#   of the serving container, the store mounted; a Git source is
#   unvalidated code for gufo — `--yes`, the pinned revision is the
#   review), then the stamp is written. A profile without P_EXTENSION has
#   nothing to deliver.
#
# Side effects: mkdir -p of the store; the network (a Git clone of the
#   source at the pinned revision) and the build inside the image (minutes
#   of the machine's CPU); a canon.env upsert on success; log lines and the
#   build output to stdout/stderr; a failed build — die (exit 1) BEFORE the
#   stamp.
#
# Limitations/assumptions: the IMAGE is local (pull_profile_models
#   guarantees it before the hook); requires ENGINE_EXTENSIONS_DIR /
#   ENGINE_EXTENSIONS_MOUNT (adapter.sh) and gufo_canon_set (engine.sh).
#   The store's layout is gufo's (installed.json + <name>/): only the
#   <name>/ directory is checked on the host side — the load in the serving
#   container is the final verification.
#
# @param 1: string   # the canonical profile id
# @returns integer  # 0 — the module is in place (or nothing to deliver); a
#   malformed declaration or a failed build — die (exit 1)
engine_pull_extras() {
  local prof="$1" ext name rest url rev dir
  ext=$(profile_extension "$prof")
  [ -n "$ext" ] || return 0
  name="${ext%%=*}"; rest="${ext#*=}"
  url="${rest%@*}"; rev="${rest##*@}"
  [[ "$name" =~ ^[a-z][a-z0-9_]*$ ]] && [ "$name" != "$ext" ] && [[ "$url" == https://* ]] \
    && [ -n "$rev" ] && [ "$url" != "$rest" ] \
    || die "profile $prof: P_EXTENSION must be name=<https-url>@<revision> (got: $ext)"
  dir="$ENGINE_EXTENSIONS_DIR"
  if [ "$(gufo_ext_stamp "$name")" = "$ENGINE_VERSION|$rev" ] && [ -d "$dir/$name" ]; then
    log "extension $name: the module is built for gufo $ENGINE_VERSION at $rev — skip"
    return 0
  fi
  mkdir -p "$dir"
  log "extension $name: building the module for gufo $ENGINE_VERSION at $rev inside $IMAGE (the SDK and the toolchain of the image; about a minute on Strix Halo)"
  if ! podman run --rm --userns=keep-id:uid=1000,gid=1000 \
       -v "$dir:$ENGINE_EXTENSIONS_MOUNT" \
       "$IMAGE" gufo extension install --yes "$url@$rev"; then
    die "extension $name: the module build failed — nothing was started; fix the cause and retry: lctl pull $ENGINE $prof"
  fi
  gufo_canon_set "GUFO_EXT_$(printf '%s' "$name" | tr '[:lower:]' '[:upper:]')" "$ENGINE_VERSION|$rev"
  echo "extension $name: the module is built for gufo $ENGINE_VERSION ($rev) — the store $dir"
}

# Purpose: the doctor's extensions section — every profile that names an
#   extension with its state seen from the host (the stamp in canon.env +
#   the store directory): built for this engine / STALE (another engine
#   build — gufo skips the module until the next start/pull rebuilds it) /
#   not built; then the store's size.
#
# @stdout string   # the section's lines
# @returns integer # always 0
gufo_extensions_report() {
  local p ext name rev stamp state
  echo "── extensions ──"
  for p in $PROFILE_LIST; do
    ext=$(profile_extension "$p"); [ -n "$ext" ] || continue
    name="${ext%%=*}"; rev="${ext##*@}"; stamp=$(gufo_ext_stamp "$name")
    if [ "$stamp" = "$ENGINE_VERSION|$rev" ] && [ -d "$ENGINE_EXTENSIONS_DIR/$name" ]; then
      state="built for gufo $ENGINE_VERSION ($rev)"
    elif [ -d "$ENGINE_EXTENSIONS_DIR/$name" ]; then
      state="STALE (built for ${stamp:-an unknown engine build}; gufo skips it until the next start/pull of $p rebuilds it)"
    else
      state="not built (lands at the first start/pull of $p)"
    fi
    printf '  %s: %s\n' "$name" "$state"
  done
  if [ -d "$ENGINE_EXTENSIONS_DIR" ]; then
    printf 'store: %s (%s)\n' "$ENGINE_EXTENSIONS_DIR" "$(du -sh "$ENGINE_EXTENSIONS_DIR" 2>/dev/null | cut -f1)"
  else
    echo "store: $ENGINE_EXTENSIONS_DIR (not created yet)"
  fi
  return 0
}
