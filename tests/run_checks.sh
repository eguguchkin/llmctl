#!/usr/bin/env bash
# run_checks.sh — the llmctl internal-check battery (stage 2, waves 0–3;
# stage 8 — the render convergence: S2/S7 updated, S2a/S2b/S2c + the
# render-converge/no-recreate mutations): the frame from
# battery skeleton adapted to the core/ + engines/
# layout and the core↔adapter contract (§2 task 1.1): the F1–F5 scenarios
# (self-healing), P-A…P-H (preflight: the apt five + the GPU prep), N1–N7
# (the .data/<engine>/ layout + the root .env), N10 (a faux end-to-end
# `lctl on --engine hipfire` through the real dispatcher), N11 (a switch:
# on with another engine active = off→on), N12 (a port conflict → a die
# hint), N13 (env-model) + the adapter sections
# engines/<name>/tests/*.sh (included by the runner).
#
# FIXED a known battery bug (task 1.1 §6, confirmed empirically):
# `bash -n a.sh b.sh` reads only the FIRST file as the script, the rest
# become positional parameters → a syntax error of the second file is
# invisible. Both legacy multi-file calls replaced with a PER-FILE loop
# (mutant_parses — the mutations' guard, and section 0 — the whole tree),
# a MANDATORY negative test of the fix added (a mutant with a broken
# SECOND file must be caught by the guard).
#
# Purpose: one call — the syntax (per file), py_compile, the usage
#   contract, a status refusal on a chunked port; the # fix:<name> marker
#   inventory; FOR EACH ONE (a scenario fails on a tree copy → the
 #   protection holds; the marker not found → a FAIL "the mutation did
#   not apply", the marker-drift protection). A deliberate exception
#   (2026-11-25): w38-bootlines / w41 / w33-spec-pulse
#   (engines/hipfire/py/watch_tui.py) are covered by the panel's
#   selfcheck pins — no mutations for them on purpose. The SR section —
#   the gufo/flash smoke race (fix:smoke-race, task 3.2): a late log flush
#   + a poll-cut mutation. The PASS/FAIL count;
#   rc 0 only at FAIL=0.
#
# Side effects: only an mktemp temp dir (removed on EXIT) with tree copies
#   for the mutants/switches. No real podman/systemctl/sudo/machines —
#   everything via a faux PATH; HOME/USER — inside $TMP. F3 runs with the
#   REAL flock/ps/fuser (the core provides the lock semantics): the holder
#   — a python3 process with the argv0 «podman-compose» (the cmdline
#   matches the reclaim predicate; the container's busybox flock cannot
#   do the fd+command form).
#
# Limitations/assumptions: bash + python3 in PATH; /dev/kfd and /dev/dri
#   are not needed here (the battery's up paths are called directly, the
#   GPU gate only in _boot; the P scenarios hook them via
#   LCTL_KFD/LCTL_DRI). The sandbox is not Ubuntu/Debian, but the
#   preflight requires ubuntu|debian from /etc/os-release: the battery
#   (except the chunked checks of section 0 on the real path) re-runs
#   itself under `unshare -rm` with a bind-swap of /etc/os-release to a
#   fake ID=ubuntu — only inside its own namespace, the real /etc is not
#   touched; if userns is unavailable, the battery runs without the swap
#   and the P scenarios fail honestly on the os check. Runs from any dir.
#   The exit code = the verdict.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# a re-exec under a user+mount namespace (see Limitations): before $TMP is created, no leftovers
if [ "${LCTL_CHECKS_UNSHARED:-0}" != 1 ] && command -v unshare >/dev/null 2>&1 \
   && command -v mount >/dev/null 2>&1 && unshare -rm true 2>/dev/null; then
  exec unshare -rm env LCTL_CHECKS_UNSHARED=1 bash "$0" "$@"
fi
TMP="$(mktemp -d "${TMPDIR:-/tmp}/lctl-checks.XXXXXX")" || { echo "run_checks: mktemp unreachable" >&2; exit 1; }
trap '[ -n "${TMP:-}" ] && rm -rf "$TMP"' EXIT
# the /etc/os-release swap inside the namespace (the product reads the absolute path)
if [ "${LCTL_CHECKS_UNSHARED:-0}" = 1 ]; then
  printf 'ID=ubuntu\nVERSION_ID="24.04"\nPRETTY_NAME="Ubuntu 24.04 LTS"\n' > "$TMP/fake-os-release"
  mount -o bind "$TMP/fake-os-release" /etc/os-release 2>/dev/null || true
fi
PASS=0 FAIL=0
ok()  { PASS=$((PASS + 1)); printf 'PASS: %s\n' "$*"; }
bad() { FAIL=$((FAIL + 1)); printf 'FAIL: %s\n' "$*"; }
unset CONTAINERS_CONF || true   # env hygiene: the scenario "no file → the env clean"

ORPHAN_ID="dccea132feedbeef00112233445566778899aabbccddeeff00112233445566"

# ── faux-bin: PATH stubs of the external binaries ────────────────────────────
# Each writes «<cmd> <args…>» line by line into $LCTL_FAUX_LOG and is
# scripted by the LCTL_FAUX_* env flags; they play no roles (no real
# podman/systemd/loginctl/sudo — the AGENTS hygiene). The scripts:
#   podman  — per call also «env CONTAINERS_CONF=<v|UNSET>» into the
#             journal (the F5 assert); compose up: LCTL_FAUX_UP=ok |
#             orphan-once (the first up prints an orphan error with
#             LCTL_FAUX_ORPHAN_ID, rc 1; then rc 0) | orphan-always; the up
#             counters in the $LCTL_FAUX_CNT.up / .upok files; inspect: the
#             last target argument — a hipfire_* container (running after
#             the first successful up, else rc 1) or the orphan guard's
#             hex-ID (LCTL_FAUX_INSPECT_ID=running → rc 0);
#             pod inspect → LCTL_FAUX_POD_INFRA=absent(rc 1, default) |
#             empty(rc 0, empty) | full(rc 0, an ID); pod rm / ps / rm /
#             stop rc 0; run (a one-shot container — the extension module
#             build) rc 0, LCTL_FAUX_RUN_FAIL=1 → rc 1; compose stop —
#             LCTL_FAUX_STOPFAIL=1 → rc 1 with
#             an error.
#   containers-storage — journals delete-container <ID>;
#             LCTL_FAUX_CS_FAIL=1 → rc 1; a missing binary = not putting
#             it into PATH (FAUX_NS).
#   systemctl/loginctl/sudo/ss — journaling, rc 0; the sudo form
#             install -m 0644 SRC DST makes a REAL copy only when DST is
#             inside $TMP (the P-E/P-F limits asserts).
FAUX="$TMP/faux"; mkdir -p "$FAUX"
FAUXLOG="$TMP/faux.log"; FAUXCNT="$TMP/faux.cnt"
: > "$FAUXLOG"

# The shim bodies live as FILES in tests/shims/ (the 0-inline-fixture
# canon, the fixture rule: a heredoc -> cp of a file): shim()
# installs one into the faux PATH.
SHIMS="$ROOT/tests/shims"
shim() { cp "$SHIMS/$1" "$2" && chmod +x "$2"; }
shim podman "$FAUX/podman"
shim containers-storage "$FAUX/containers-storage"
shim systemctl "$FAUX/systemctl"
# loginctl: with LCTL_FAUX_LINGER=1 prints Linger=yes (the «linger already
#   on» branch), else empty (the preflight's enable-linger branch)
shim loginctl "$FAUX/loginctl"
# sudo: a journal + rc 0; the install -m 0644 SRC DST form — additionally a
#   REAL copy by install into the target, only when DST is inside $TMP
#   (the P-E/P-F limits asserts; no real sudo mutations — LCTL_LIMITS is
#   always hooked into $TMP)
shim sudo "$FAUX/sudo"
# id/usermod: id -u → 1000 (the preflight root check), id -nG →
#   LCTL_FAUX_GROUPS (the default tester render video); usermod — a
#   journal, rc 0
shim id "$FAUX/id"
shim usermod "$FAUX/usermod"
shim ss "$FAUX/ss"
chmod +x "$FAUX"/*
# FAUX_FULL: FAUX + a faux podman-compose/fuser — the P/N scenarios «all
#   in place»; curl is NOT created here — that is the engine faux (the
#   hipfire-answer dialect), the adapter file
#   engines/hipfire/tests/adapter_checks.sh puts it in (wave 2).
FAUX_FULL="$TMP/faux-full"; mkdir -p "$FAUX_FULL"
for b in "$FAUX"/*; do ln -sf "$b" "$FAUX_FULL/$(basename "$b")"; done
shim podman-compose "$FAUX_FULL/podman-compose"
shim fuser "$FAUX_FULL/fuser"
chmod +x "$FAUX_FULL"/*
# STRIPPED: the base utils + mktemp/cmp/install WITHOUT
#   podman/podman-compose/containers-storage/fuser/curl — the P-A «all
#   missing» (the apt five in full); faux id/loginctl/sudo/usermod —
#   journaling stubs
STRIPPED="$TMP/faux-stripped"; mkdir -p "$STRIPPED"
for b in bash python3 flock ps tail grep awk sed head cat cut date sleep touch mkdir rm ls env dirname mktemp cmp install; do
  src=$(command -v "$b" 2>/dev/null) && ln -sf "$src" "$STRIPPED/$b"
done
for b in id usermod loginctl sudo; do ln -sf "$FAUX/$b" "$STRIPPED/$b"; done
# existing path targets for LCTL_KFD/LCTL_DRI (the gpu_prep gate: [ -e ])
: > "$TMP/kfd-node"; : > "$TMP/dri-node"
# FAUX_NS: the same WITHOUT containers-storage (the «no binary» scenario, Variant B)
FAUX_NS="$TMP/faux-nostor"; mkdir -p "$FAUX_NS"
for b in podman systemctl loginctl sudo; do ln -sf "$FAUX/$b" "$FAUX_NS/$b"; done
# FAUX_BENCH: the bench faux (stage 7.1) — the base binaries + a curl with
#   the /health, /ready, /metrics and /v1/chat/completions dialects WITH
#   usage+timings (the bench_run.py runner measures the wall and writes
#   the JSONL); the POST bodies are logged into $LCTL_FAUX_BENCH_BODY (the
#   model asserts), the gate seams —
#   LCTL_FAUX_BENCH_HEALTHFAIL (a curl rc 7) / LCTL_FAUX_BENCH_HEALTHFILE
#   (a /health body from a file, e.g. loading_model)
FAUX_BENCH="$TMP/faux-bench"; mkdir -p "$FAUX_BENCH"
for b in "$FAUX_FULL"/*; do ln -sf "$b" "$FAUX_BENCH/$(basename "$b")"; done
shim curl_bench "$FAUX_BENCH/curl"
shim bench_body_model.py "$FAUX_BENCH/bench_body_model.py"   # next to curl: the shim calls "$(dirname "$0")/bench_body_model.py"
chmod +x "$FAUX_BENCH/curl"
# NOFU: a strict PATH without fuser/lsof and without the system one (the
#   «no fuser» scenario — a silent degradation); the F3 holder and the up
#   path must work with this set
NOFU="$TMP/faux-nofu"; mkdir -p "$NOFU"
for b in bash python3 flock ps tail grep awk sed head cat cut date sleep touch mkdir rm ls env dirname; do
  src=$(command -v "$b" 2>/dev/null) && ln -sf "$src" "$NOFU/$b"
done
ln -sf "$FAUX/podman" "$NOFU/podman"

# ── the battery's adapter sections: each engines/<name>/tests/*.sh is sourced
#    by the runner and registers its scenario function in ADAPTER_FUNCS (the
#    engine faux binaries — e.g. a curl with hipfire answers — the file
#    creates itself) ────
ADAPTER_FUNCS=""
for tf in "$ROOT"/engines/*/tests/*.sh; do
  [ -e "$tf" ] || continue
  # shellcheck disable=SC1090
  source "$tf"
done

# ── hf — a harness: a subshell with the core globals + the adapter's engine_load + a faux PATH ─
# (the source order mirrors the lctl dispatcher: the globals → core/*.sh →
#  engine_load; the tree under test — LCTL_TREE, the repo by default).
LCTL_TEST_STACK="$TMP/stack"
hf() {  # hf <bash code> — stdout+stderr and rc out
  local tree="${LCTL_TREE:-$ROOT}"
  (
    set -euo pipefail
    export PATH="${LCTL_TEST_PATH:-$FAUX:$PATH}"
    export LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_FAUX_ORPHAN_ID="$ORPHAN_ID"
    export HOME="$TMP/home" USER="tester" LCTL_FAUX_TMP="$TMP"
    SELF="$tree/lctl" STACK_DIR="$LCTL_TEST_STACK" DATA_DIR="$STACK_DIR/.data"
    CORE_DIR="$tree/core" CORE_TPL="$tree/core/tpl" CORE_PY="$tree/core/py"
    log()  { printf '\n== %s\n' "$*"; }
    warn() { printf 'WARN: %s\n' "$*" >&2; }
    die()  { printf 'FATAL: %s\n' "$*" >&2; exit 1; }
    ask()  { return 0; }
    isint() { case "$1" in ''|*[!0-9]*) return 1 ;; *) return 0 ;; esac; }
    source "$CORE_DIR/profiles.sh"
    source "$CORE_DIR/stack.sh"
    source "$CORE_DIR/state.sh"
    source "$CORE_DIR/stack_files.sh"
    source "$CORE_DIR/health.sh"
    source "$CORE_DIR/models.sh"
    source "$CORE_DIR/commands.sh"
    source "$CORE_DIR/bench.sh"
    source "$CORE_DIR/autostart.sh"
    engine_load() {   # a mirror copy of the dispatcher's engine_load (see lctl)
      local e="$1"
      ADAPTER_DIR="$(dirname "$SELF")/engines/$e"
      [ -f "$ADAPTER_DIR/adapter.sh" ] || die "adapter '$e' not found ($ADAPTER_DIR/adapter.sh missing)"
      source "$ADAPTER_DIR/adapter.sh"
      [ "$ENGINE" = "$e" ] || die "adapter '$e' declared ENGINE='$ENGINE' — must match the directory name"
      UNIT_NAME="$ENGINE-compose"
      STOP_MARKER="$DATA_DIR/$ENGINE/.stopped"
      LOCK_FILE="$DATA_DIR/.lctl.lock"
      MODELS_BASE="${LCTL_MODELS:-$DATA_DIR/$ENGINE/models}"
      STATE_BASE="${LCTL_STATE:-$DATA_DIR/$ENGINE/profiles}"
      LOG_DIR="$DATA_DIR/$ENGINE/logs"
      LIMITS_FILE="/etc/security/limits.d/99-lctl-$ENGINE-memlock.conf"
      IMAGE="${LCTL_IMAGE:-$ENGINE_IMAGE}"
      PORT="${LCTL_PORT:-$ENGINE_PORT_DEFAULT}"
      BIND="${LCTL_BIND:-0.0.0.0}"
      MEMLOCK="${LCTL_TEST_MEMLOCK:-$ENGINE_MEMLOCK}"
      CONTAINER="$ENGINE_CONTAINER"
      HEALTH_PATH="${ENGINE_HEALTH_PATH:-/health}"
      # an ulimit shim (fix:memlock-gate K-4): the gate reads the BUILTIN
      # ulimit - — not taken by a PATH substitute; the gate scenarios set
      # LCTL_FAUX_ULIMIT
      if [ -n "${LCTL_FAUX_ULIMIT:-}" ]; then ulimit() { printf '%s\n' "$LCTL_FAUX_ULIMIT"; }; fi
      MODELS_DIR="$MODELS_BASE/$(engine_model_set "$(cur_profile)")"
    }
    engine_load "${LCTL_TEST_ENGINE:-hipfire}"
    # a port_open shim (the adapter's agent-check): a real /dev/tcp probe
    # is always dead in the sandbox; the scenario sets LCTL_FAUX_PORTOPEN=1
    if [ "${LCTL_FAUX_PORTOPEN:-0}" = 1 ]; then port_open() { return 0; }; fi
    eval "$1"
  )
}

# ── the scenario seams ──────────────────────────────────────────────────────
new_stack() { LCTL_TEST_STACK="$TMP/stack-$1"; rm -rf "$LCTL_TEST_STACK"; mkdir -p "$LCTL_TEST_STACK/.data"; }
fresh_log() { : > "$FAUXLOG"; rm -f "$FAUXCNT"* 2>/dev/null || true; }
ups_count()     { local n; n=$(grep -c 'up -d' "$FAUXLOG" 2>/dev/null); echo "${n:-0}"; }
deletes_count() { local n; n=$(grep -c 'containers-storage delete-container' "$FAUXLOG" 2>/dev/null); echo "${n:-0}"; }
is_dead() { local s; s="$(ps -o stat= -p "$1" 2>/dev/null)"; [ -z "$s" ] || [ "${s#*Z}" != "$s" ]; }

# the F3 holder: a real flock holder — a python3 with the argv0
# «podman-compose» (the cmdline matches the product's predicate; the
# etimes real; this container's busybox flock cannot do «flock FD
# command», so python takes the lock itself).
HOLDER_CODE='import fcntl,sys,time
f=open(sys.argv[1],"a+")
fcntl.flock(f, fcntl.LOCK_EX|fcntl.LOCK_NB)
sys.stderr.write("held\n")
time.sleep(600)'
spawn_holder() {  # spawn_holder <lock-path> — prints the holder's pid
  ( exec -a podman-compose python3 -c "$HOLDER_CODE" "$1" ) >/dev/null 2>&1 &
  echo $!
}
lock_is_held() {  # lock_is_held <lock-path> — 0 if flock -n cannot take it
  ( flock -n 9 ) 9>"$1" 2>/dev/null
  [ $? -ne 0 ]
}

limits_bytes() {  # limits_bytes <user> <memlock> — the expected bytes of the limits file
  printf '%s soft memlock %s\n%s hard memlock %s\n' "$1" "$2" "$1" "$2"
}

# ── the positive scenarios (return 0 = all the asserts hold) ────────────────

# F1: a compose stop failed → the main container's podman stop is called
 #     anyway, the off reached "OFF…" with rc 0
scen_f1_fail() {
  new_stack f1fail; fresh_log
  local out rc
  out=$(LCTL_FAUX_STOPFAIL=1 hf 'cmd_off' 2>&1); rc=$?
  grep -qF 'podman stop hipfire_hipfire_1' "$FAUXLOG" \
    && grep -qE 'compose .* stop' "$FAUXLOG" \
    && [ "$rc" = 0 ] && printf '%s' "$out" | grep -q 'OFF'
}

# F1 happy: a compose stop ok → a podman stop called too (harmless by the contract)
scen_f1_happy() {
  new_stack f1happy; fresh_log
  local out rc
  out=$(hf 'cmd_off' 2>&1); rc=$?
  grep -qF 'podman stop hipfire_hipfire_1' "$FAUXLOG" \
    && grep -qE 'compose .* stop' "$FAUXLOG" \
    && [ "$rc" = 0 ] && printf '%s' "$out" | grep -q 'OFF'
}

# F2 locked: up#1 — an orphan error, the heal removes the ID, up#2 ok → rc 0, exactly 2 ups
scen_f2_locked() {
  new_stack f2locked; fresh_log
  local out rc
  out=$(LCTL_FAUX_UP=orphan-once hf 'hf_up_locked' 2>&1); rc=$?
  grep -qF "containers-storage delete-container $ORPHAN_ID" "$FAUXLOG" \
    && [ "$(ups_count)" = 2 ] && [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'retrying up'
}

# F2 devsafe: the same scenario via the boot/watchdog path
scen_f2_devsafe() {
  new_stack f2devsafe; fresh_log
  local out rc
  out=$(LCTL_FAUX_UP=orphan-once hf 'hf_up_devsafe' 2>&1); rc=$?
  grep -qF "containers-storage delete-container $ORPHAN_ID" "$FAUXLOG" \
    && [ "$(ups_count)" = 2 ] && [ "$rc" = 0 ]
}

# F2 happy: a clean up — exactly 1 compose up call, rc 0 (a contract without anomalies)
scen_up_happy() {
  new_stack uhappy; fresh_log
  local out rc
  out=$(hf 'hf_up_locked' 2>&1); rc=$?
  [ "$(ups_count)" = 1 ] && [ "$rc" = 0 ] && [ "$(deletes_count)" = 0 ]
}

# F2 the cap: both orphan errors at HEAL_MAX=1 → the second heal does NOT happen
scen_f2_cap() {
  new_stack f2cap; fresh_log
  local out rc
  out=$(LCTL_HEAL_MAX=1 LCTL_FAUX_UP=orphan-always hf 'hf_up_locked' 2>&1); rc=$?
  [ "$(deletes_count)" = 1 ] && [ "$(ups_count)" = 2 ] && [ "$rc" != 0 ]
}

# F2 no binary: a WARN with the manual command, delete-container NOT
# called, the behavior as before (one up, rc 1)
scen_f2_nobin() {
  new_stack f2nobin; fresh_log
  local out rc
  out=$(LCTL_FAUX_UP=orphan-once LCTL_TEST_PATH="$FAUX_NS:$PATH" hf 'hf_up_locked' 2>&1); rc=$?
  printf '%s' "$out" | grep -qF "containers-storage delete-container $ORPHAN_ID" \
    && [ "$(deletes_count)" = 0 ] && [ "$(ups_count)" = 1 ] && [ "$rc" != 0 ]
}

# F2 guard: libpod sees the ID → not an orphan, delete NOT called
scen_f2_guard() {
  new_stack f2guard; fresh_log
  local out rc
  out=$(LCTL_FAUX_UP=orphan-once LCTL_FAUX_INSPECT_ID=running hf 'hf_up_locked' 2>&1); rc=$?
  printf '%s' "$out" | grep -q 'not an orphan, self-heal cancelled' \
    && [ "$(deletes_count)" = 0 ] && [ "$(ups_count)" = 1 ]
}

# F3 stale: a stuck holder (the argv0 podman-compose, older than the
# threshold) killed, the up passed, no «skip»
scen_f3_stale() {
  new_stack f3stale; fresh_log
  local lock="$LCTL_TEST_STACK/.data/.lctl.lock" hp out rc
  hp=$(spawn_holder "$lock")
  sleep 2
  is_dead "$hp" && { echo "the holder did not survive to the scenario"; return 1; }
  lock_is_held "$lock" || { echo "the holder does not hold the lock (the scenario empty)"; return 1; }
  out=$(LCTL_LOCK_STALE=1 hf 'hf_up_locked' 2>&1); rc=$?
  is_dead "$hp" \
    && ! printf '%s' "$out" | grep -q 'already in progress' \
    && [ "$(ups_count)" = 1 ] && [ "$rc" = 0 ]
}

# F3 fresh: a healthy parallel holder (younger than the threshold) NOT touched — a «skip»
scen_f3_fresh() {
  new_stack f3fresh; fresh_log
  local lock="$LCTL_TEST_STACK/.data/.lctl.lock" hp out rc
  hp=$(spawn_holder "$lock")
  sleep 2
  lock_is_held "$lock" || { echo "the holder does not hold the lock (the scenario empty)"; return 1; }
  out=$(hf 'hf_up_locked' 2>&1); rc=$?
  ! is_dead "$hp" \
    && printf '%s' "$out" | grep -q 'up already in progress — skipping' \
    && [ "$(ups_count)" = 0 ] && [ "$rc" = 0 ]
}

# F3 no fuser in PATH: a silent degradation to the former behavior (a skip, no kill)
scen_f3_nofuser() {
  new_stack f3nofu; fresh_log
  local lock="$LCTL_TEST_STACK/.data/.lctl.lock" hp out rc
  hp=$(spawn_holder "$lock")
  sleep 2
  lock_is_held "$lock" || { echo "the holder does not hold the lock (the scenario empty)"; return 1; }
  out=$(LCTL_LOCK_STALE=1 LCTL_TEST_PATH="$NOFU" hf 'hf_up_locked' 2>&1); rc=$?
  ! is_dead "$hp" \
    && printf '%s' "$out" | grep -q 'up already in progress — skipping' \
    && [ "$(ups_count)" = 0 ] && [ "$rc" = 0 ]
}

# F4 a pod with an empty INFRA ID: a pod rm -f BEFORE the first compose up, the up passed
scen_f4_empty() {
  new_stack f4empty; fresh_log
  local out rc rm_line up_line
  out=$(LCTL_FAUX_POD_INFRA=empty hf 'hf_up_locked' 2>&1); rc=$?
  rm_line=$(grep -n 'podman pod rm -f pod_hipfire' "$FAUXLOG" | head -1 | cut -d: -f1)
  up_line=$(grep -n 'up -d' "$FAUXLOG" | head -1 | cut -d: -f1)
  printf '%s' "$out" | grep -q 'an empty INFRA ID' \
    && [ -n "$rm_line" ] && [ -n "$up_line" ] && [ "$rm_line" -lt "$up_line" ] \
    && [ "$(ups_count)" = 1 ] && [ "$rc" = 0 ]
}

# F4 a healthy pod (a non-empty INFRA ID): no rm, the up passed
scen_f4_full() {
  new_stack f4full; fresh_log
  local rc
  LCTL_FAUX_POD_INFRA=full hf 'hf_up_locked' >/dev/null 2>&1; rc=$?
  ! grep -q 'podman pod rm -f pod_hipfire' "$FAUXLOG" && [ "$(ups_count)" = 1 ] && [ "$rc" = 0 ]
}

# F4 no pod (an inspect rc 1): a no-op, the up passed
scen_f4_absent() {
  new_stack f4absent; fresh_log
  local rc
  hf 'hf_up_locked' >/dev/null 2>&1; rc=$?
  ! grep -q 'podman pod rm -f pod_hipfire' "$FAUXLOG" && [ "$(ups_count)" = 1 ] && [ "$rc" = 0 ]
}

# F5 the delivery (the layout: a clone = the stack): the conf — a tracked
#     file of the clone's core/tpl (no copy), the units rendered with an
#     Environment pointing at the core/tpl path (cmd_autostart)
scen_f5_deliver() {
  new_stack f5deliver; fresh_log
  rm -rf "$TMP/home"; mkdir -p "$TMP/home"
  local rc tree="${LCTL_TREE:-$ROOT}"
  hf 'cmd_autostart' >/dev/null 2>&1; rc=$?
  [ "$rc" = 0 ] \
    && [ -f "$tree/core/tpl/lctl-containers.conf" ] \
    && grep -q "Environment=CONTAINERS_CONF=$LCTL_TEST_STACK/core/tpl/lctl-containers.conf" "$TMP/home/.config/systemd/user/hipfire-compose.service" \
    && grep -q "Environment=CONTAINERS_CONF=$LCTL_TEST_STACK/core/tpl/lctl-containers.conf" "$TMP/home/.config/systemd/user/hipfire-compose-watchdog.service" \
    && grep -q "Environment=LCTL_ENGINE=hipfire" "$TMP/home/.config/systemd/user/hipfire-compose.service"
}

# F5 the compose() env contract: the clone's file in place (a clone = the
#     stack — we mirror core/tpl into the fake stack) → the env set; a
#     broken tree (no tpl file) → the env clean
scen_f5_env() {
  local tree="${LCTL_TREE:-$ROOT}"
  new_stack f5env; fresh_log
  mkdir -p "$LCTL_TEST_STACK/core/tpl"; cp -a "$tree/core/tpl/lctl-containers.conf" "$LCTL_TEST_STACK/core/tpl/" || return 1
  hf 'write_stack_files' >/dev/null 2>&1 || return 1
  fresh_log
  hf 'hf_up_locked' >/dev/null 2>&1 || return 1
  grep -qF "env CONTAINERS_CONF=$LCTL_TEST_STACK/core/tpl/lctl-containers.conf" "$FAUXLOG" || return 1
  new_stack f5noconf; fresh_log
  hf 'hf_up_locked' >/dev/null 2>&1 || return 1
  grep -q 'env CONTAINERS_CONF=UNSET' "$FAUXLOG" || return 1
  return 0
}

# ── preflight — the apt five + the GPU prep (the gate/groups/limits.d) ──────
# Hooks: LCTL_KFD/LCTL_DRI (existing/non-existing paths), LCTL_LIMITS
#   (always in $TMP), LCTL_FAUX_GROUPS (the user's groups),
#   LCTL_FAUX_LINGER, LCTL_TEST_MEMLOCK (the session limit: the sandbox's
#   hard limit cannot be raised — a «sufficient session» is emulated by
#   MEMLOCK=2097152 ≤ the hard).

# P-A pkgs-missing: a stripped PATH (all five missing), a GPU present, the
# groups ok, the limits pre-set equal to the render → exactly one apt
# install with the five names, an update before it, rc 0
scen_p_a() {
  new_stack pa; fresh_log
  local lim="$TMP/limits-pa.conf" rc n_upd n_inst
  limits_bytes tester 1318060032 > "$lim"
  LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
    LCTL_TEST_PATH="$STRIPPED" hf 'preflight' >/dev/null 2>&1; rc=$?
  n_inst=$(grep -c 'apt-get install -y -qq podman podman-compose containers-storage psmisc curl' "$FAUXLOG" || true)
  n_upd=$(grep -n 'apt-get update -qq' "$FAUXLOG" | head -1 | cut -d: -f1)
  local n_ln; n_ln=$(grep -n 'apt-get install -y -qq podman' "$FAUXLOG" | head -1 | cut -d: -f1)
  [ "${n_inst:-0}" = 1 ] && [ -n "$n_upd" ] && [ -n "$n_ln" ] \
    && [ "$n_upd" -lt "$n_ln" ] && [ "$rc" = 0 ]
}

# P-B pkgs-present: FAUX_FULL (all five present) → rc 0, apt-get 0 times in the journal
scen_p_b() {
  new_stack pb; fresh_log
  local lim="$TMP/limits-pb.conf" rc n_apt
  limits_bytes tester 1318060032 > "$lim"
  LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
    LCTL_TEST_PATH="$FAUX_FULL:$PATH" hf 'preflight' >/dev/null 2>&1; rc=$?
  n_apt=$(grep -c 'apt-get' "$FAUXLOG" || true)
  [ "$rc" = 0 ] && [ "${n_apt:-0}" = 0 ]
}

# P-C no GPU: the hooks → non-existing paths → an info skip, then the
# hardware die; zero mutations (usermod/install-limits/enable-linger/apt
# NOT in the journal)
scen_p_c() {
  new_stack pc; fresh_log
  local out rc
  out=$(LCTL_KFD="$TMP/no-kfd" LCTL_DRI="$TMP/no-dri" hf 'preflight' 2>&1); rc=$?
  printf '%s' "$out" | grep -q 'GPU prep skipped' \
    && printf '%s' "$out" | grep -q '/dev/kfd missing' \
    && [ "$rc" != 0 ] \
    && ! grep -qE 'usermod|install -m 0644|enable-linger|apt-get' "$FAUXLOG"
}

# P-D fresh groups: kfd present, video missing from id -nG → usermod
 # render,video in the journal, the honest "after a re-login" output, rc
# 42; limits/linger/apt not reached
scen_p_d() {
  new_stack pd; fresh_log
  local out rc
  out=$(LCTL_FAUX_GROUPS="tester render" LCTL_KFD="$TMP/kfd-node" \
    LCTL_DRI="$TMP/dri-node" hf 'preflight' 2>&1); rc=$?
  grep -qF 'sudo usermod -aG render,video tester' "$FAUXLOG" \
    && printf '%s' "$out" | grep -q 'after a re-login' \
    && [ "$rc" = 42 ] \
    && ! grep -qE 'install -m 0644|enable-linger|apt-get' "$FAUXLOG"
}

# P-E no limits file: created, the bytes == the render (tester/2097152), a
# session with a sufficient limit → rc 0, linger called
scen_p_e() {
  new_stack pe; fresh_log
  local lim="$TMP/limits-pe.conf" rc
  rm -f "$lim"
  LCTL_FAUX_ULIMIT=unlimited LCTL_TEST_MEMLOCK=2097152 LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" \
    LCTL_DRI="$TMP/dri-node" hf 'preflight' >/dev/null 2>&1; rc=$?
  [ -f "$lim" ] || return 1
  limits_bytes tester 2097152 > "$TMP/limits-pe.expected"
  cmp -s "$TMP/limits-pe.expected" "$lim" || return 1
  grep -q 'enable-linger' "$FAUXLOG" && [ "$rc" = 0 ]
}

# P-F idempotence: the file pre-set equal to the render → install 0 times
# in the journal; a «foreign» content → rewritten (the journal + the bytes)
scen_p_f() {
  new_stack pf; fresh_log
  local lim="$TMP/limits-pf.conf" rc
  limits_bytes tester 2097152 > "$lim"
  LCTL_FAUX_ULIMIT=unlimited LCTL_TEST_MEMLOCK=2097152 LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" \
    LCTL_DRI="$TMP/dri-node" hf 'preflight' >/dev/null 2>&1; rc=$?
  [ "$rc" = 0 ] || return 1
  [ "$(grep -c 'install -m 0644' "$FAUXLOG" || true)" = 0 ] || return 1
  fresh_log
  printf 'someone soft memlock 64\n' > "$lim"
  LCTL_FAUX_ULIMIT=unlimited LCTL_TEST_MEMLOCK=2097152 LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" \
    LCTL_DRI="$TMP/dri-node" hf 'preflight' >/dev/null 2>&1; rc=$?
  [ "$rc" = 0 ] || return 1
  grep -q 'install -m 0644' "$FAUXLOG" || return 1
  limits_bytes tester 2097152 > "$TMP/limits-pf.expected"
  cmp -s "$TMP/limits-pf.expected" "$lim"
}

# P-G a low session memlock: no file + a subshell with a real builtin
#   ulimit -l 65536 (hard=65536; a lone `ulimit -Hl` in the sandbox gives
 #   EINVAL: cur>max) → rc 42, a warn "A reboot is required", the file written,
#   linger not reached
scen_p_g() {
  new_stack pg; fresh_log
  local lim="$TMP/limits-pg.conf" out rc
  rm -f "$lim"
  out=$( ( ulimit -l 65536; \
           LCTL_TEST_MEMLOCK=2097152 LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
           hf 'preflight' ) 2>&1 ); rc=$?
  printf '%s' "$out" | grep -q 'A reboot is required' \
    && [ -f "$lim" ] && [ "$rc" = 42 ] \
    && ! grep -q 'enable-linger' "$FAUXLOG"
}

# P-H a full no-op: everything in place, the groups ok, the limits equal,
# the linger already on → rc 0; no apt/usermod/install-limits/enable-linger
# in the journal
scen_p_h() {
  new_stack ph; fresh_log
  local lim="$TMP/limits-ph.conf" rc n_bad
  limits_bytes tester 1318060032 > "$lim"
  LCTL_FAUX_LINGER=1 LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" \
    LCTL_DRI="$TMP/dri-node" LCTL_TEST_PATH="$FAUX_FULL:$PATH" \
    hf 'preflight' >/dev/null 2>&1; rc=$?
  n_bad=$(grep -cE 'apt-get|usermod|install -m 0644|enable-linger' "$FAUXLOG" || true)
  [ "$rc" = 0 ] && [ "${n_bad:-0}" = 0 ]
}

# ── the .data/<engine>/ layout + the root .env + wave 3 (N1–N7, N10–N12) ────
# The preflight hooks (as in the P scenarios): LCTL_LIMITS — a file
#   pre-set equal to the render (gpu_prep without a write and without
#   exit 42), LCTL_KFD/LCTL_DRI — existing paths, LCTL_FAUX_LINGER=1 (a
#   preflight without sudo mutations).
#   PATH — FAUX_FULL: the podman five in place + the adapter's curl with
#   live answers (/health ok-JSON, /v1/chat/completions chat-JSON) —
#   wait_health/smoke pass without the network and without a real server.

# N1 bootstrap-happy: the first `on` on a clean clone — the pipeline in
#     order, the units LAST (R1: enable after smoke/check_route), the
#     marker taken, the .env — the LCTL_* canon + the .data/hipfire/…
#     paths (root, relative)
scen_n1_bootstrap() {
  new_stack n1; fresh_log
  rm -rf "$TMP/home"; mkdir -p "$TMP/home"
  local lim="$TMP/limits-n1.conf"
  limits_bytes tester 1318060032 > "$lim"
  local out rc en recreate smoke_ln logs_ln
  out=$(LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
    LCTL_FAUX_LINGER=1 LCTL_TEST_PATH="$FAUX_FULL:$PATH" \
    hf 'cmd_start qwen3.8-27b --yes --force' 2>&1); rc=$?
  en=$(grep -n 'systemctl --user enable' "$FAUXLOG" | head -1 | cut -d: -f1)
  recreate=$(grep -n 'up -d --force-recreate' "$FAUXLOG" | head -1 | cut -d: -f1)
  smoke_ln=$(grep -n 'chat/completions' "$FAUXLOG" | tail -1 | cut -d: -f1)
  logs_ln=$(grep -n 'podman logs' "$FAUXLOG" | tail -1 | cut -d: -f1)
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'SMOKE: OK' \
    && printf '%s' "$out" | grep -q 'HEALTHY' \
    && printf '%s' "$out" | grep -q 'autostart ON' \
    && printf '%s' "$out" | grep -q 'active: hipfire/qwen3.8-27b' \
    && [ -n "$en" ] && [ -n "$recreate" ] && [ -n "$smoke_ln" ] && [ -n "$logs_ln" ] \
    && [ "$recreate" -lt "$en" ] && [ "$smoke_ln" -lt "$en" ] && [ "$logs_ln" -lt "$en" ] \
    && [ "$(ups_count)" = 3 ] \
    && [ ! -e "$LCTL_TEST_STACK/.data/hipfire/.stopped" ] \
    && [ -f "$LCTL_TEST_STACK/.env" ] \
    && grep -qF 'LCTL_ENGINE=hipfire' "$LCTL_TEST_STACK/.env" \
    && grep -qF 'LCTL_PROFILE=qwen3.8-27b' "$LCTL_TEST_STACK/.env" \
    && grep -qF 'LCTL_PORT=11435' "$LCTL_TEST_STACK/.env" \
    && [ -f "$LCTL_TEST_STACK/compose.yml" ] && [ -f "$LCTL_TEST_STACK/compose.local.yml" ] \
    && [ -d "$LCTL_TEST_STACK/.data/hipfire/models/27b" ] \
    && [ -L "$TMP/home/.local/bin/lctl" ] \
    && grep -q "Environment=CONTAINERS_CONF=$LCTL_TEST_STACK/core/tpl/lctl-containers.conf" "$TMP/home/.config/systemd/user/hipfire-compose.service" \
    && grep -qF 'HIPFIRE_MODELS_PATH=.data/hipfire/models/27b' "$LCTL_TEST_STACK/.env" \
    && grep -qF 'HIPFIRE_STATE_DIR=.data/hipfire/profiles/qwen3.8-27b' "$LCTL_TEST_STACK/.env"
}

# N2 bootstrap-idempotent: a second `on` on a deployed stack — WITHOUT the
#     pipeline (a journal without apt/usermod/sudo-install and without a
#     podman run), the units+up
scen_n2_idempotent() {
  new_stack n2; fresh_log
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  fresh_log
  local out rc
  out=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" hf 'cmd_start' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && ! grep -qE 'apt-get|usermod|sudo install' "$FAUXLOG" \
    && ! grep -q 'podman run' "$FAUXLOG" \
    && printf '%s' "$out" | grep -q 'autostart ON' \
    && [ "$(ups_count)" = 1 ]
}

# N3 the on-mutators guard: on a deployed stack --profile and
#     --no-autostart → a die with a hint ('use' / 'lctl up'), zero actions
#     in the journal
scen_n3_guard() {
  new_stack n3; fresh_log
  hf 'write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  fresh_log
  local out1 rc1 out2 rc2
  out1=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" hf 'cmd_start --port 1234' 2>&1); rc1=$?
  out2=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" hf 'cmd_start --no-autostart' 2>&1); rc2=$?
  [ "$rc1" != 0 ] && printf '%s' "$out1" | grep -q "is changed by 'stop' + a repeated 'start'" \
    && [ "$rc2" != 0 ] && printf '%s' "$out2" | grep -q "to raise without it: 'lctl up'" \
    && [ "$(ups_count)" = 0 ] && ! grep -q 'systemctl --user enable' "$FAUXLOG"
}

# N4 a bootstrap with a ready .data/hipfire/models (the §M migration
#     scenario): the mv move — the podman run mount points into
#     .data/hipfire/models/27b, the files in place are not wiped, the
#     image pull skipped (image exists), the .env — the .data paths
scen_n4_prepopulated() {
  new_stack n4; fresh_log
  mkdir -p "$LCTL_TEST_STACK/.data/hipfire/models/27b" "$LCTL_TEST_STACK/.data/hipfire/profiles/qwen3.8-27b/config"
  printf 'dummy-model-bytes' > "$LCTL_TEST_STACK/.data/hipfire/models/27b/qwen38-27b-mq4-xts.safetensors"
  local lim="$TMP/limits-n4.conf"
  limits_bytes tester 1318060032 > "$lim"
  local out rc
  out=$(LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
    LCTL_FAUX_LINGER=1 LCTL_TEST_PATH="$FAUX_FULL:$PATH" \
    hf 'cmd_start qwen3.8-27b --yes --force' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && ! grep -q 'podman pull' "$FAUXLOG" \
    && grep -qF -- "-v $LCTL_TEST_STACK/.data/hipfire/models/27b:/home/hipfire/.hipfire/models" "$FAUXLOG" \
    && [ -f "$LCTL_TEST_STACK/.data/hipfire/models/27b/qwen38-27b-mq4-xts.safetensors" ] \
    && grep -qF 'HIPFIRE_STATE_DIR=.data/hipfire/profiles/qwen3.8-27b' "$LCTL_TEST_STACK/.env"
}

# N5 the uninstall-v2 gentle: the units/linger/limits.d/compose down
#     removed; the clone (.env, compose.yml) and .data/hipfire (the
#     models, the profiles) INTACT; without a purge — neither an rmi nor
#     an rm of the models
scen_n5_uninstall() {
  new_stack n5; fresh_log
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  mkdir -p "$LCTL_TEST_STACK/.data/hipfire/models/27b"; printf x > "$LCTL_TEST_STACK/.data/hipfire/models/27b/keep-me.bin"
  local out rc
  out=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" hf 'cmd_uninstall --yes' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && grep -qE 'compose .* down' "$FAUXLOG" \
    && { [ ! -f /etc/security/limits.d/99-lctl-hipfire-memlock.conf ] \
         || grep -qF 'rm -f /etc/security/limits.d/99-lctl-hipfire-memlock.conf' "$FAUXLOG"; } \
    && grep -q 'disable-linger' "$FAUXLOG" \
    && grep -q 'systemctl --user disable' "$FAUXLOG" \
    && [ -f "$LCTL_TEST_STACK/.data/hipfire/models/27b/keep-me.bin" ] \
    && [ -f "$LCTL_TEST_STACK/.env" ] && [ -f "$LCTL_TEST_STACK/compose.yml" ] \
    && ! grep -q 'podman rmi' "$FAUXLOG" \
    && printf '%s' "$out" | grep -q 'uninstall DONE'
}

# N6 the uninstall purge flags: --purge-models → .data/hipfire/models
#     removed (the profiles intact), --purge-image → a podman rmi in the
#     journal
scen_n6_purge() {
  new_stack n6; fresh_log
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  mkdir -p "$LCTL_TEST_STACK/.data/hipfire/models/27b" "$LCTL_TEST_STACK/.data/hipfire/profiles/qwen3.8-27b/config"
  local out rc
  out=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" hf 'cmd_uninstall --purge-models --purge-image --yes' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && [ ! -e "$LCTL_TEST_STACK/.data/hipfire/models" ] \
    && [ -d "$LCTL_TEST_STACK/.data/hipfire/profiles" ] \
    && grep -qF 'podman rmi ghcr.io/warpfront/hipfire:0.4.8' "$FAUXLOG" \
    && printf '%s' "$out" | grep -q 'models deleted' \
    && printf '%s' "$out" | grep -q 'image deleted'
}

# N7 the layout statics (.gitignore, the engine_load .data globals, the
#     lock in .data, the conf tpl path, the watchdog log in logs/, no
#     sync_tree) + a run from the clone's subdir (STACK_DIR = the
#     dispatcher's dirname, the cwd not read)
scen_n7_layout_statics() {
  local tree="${LCTL_TREE:-$ROOT}"
  grep -qx '.data/' "$ROOT/.gitignore" && grep -qx '.env' "$ROOT/.gitignore" \
    && grep -qF 'STACK_DIR="${LCTL_DIR:-$(dirname "$SELF")}"' "$tree/lctl" \
    && grep -qF 'DATA_DIR="$STACK_DIR/.data"' "$tree/lctl" \
    && grep -qF 'UNIT_NAME="$ENGINE-compose"' "$tree/lctl" \
    && grep -qF 'STOP_MARKER="$DATA_DIR/$ENGINE/.stopped"' "$tree/lctl" \
    && grep -qF 'LOCK_FILE="$DATA_DIR/.lctl.lock"' "$tree/lctl" \
    && grep -qF 'MODELS_BASE="${LCTL_MODELS:-$DATA_DIR/$ENGINE/models}"' "$tree/lctl" \
    && grep -qF 'STATE_BASE="${LCTL_STATE:-$DATA_DIR/$ENGINE/profiles}"' "$tree/lctl" \
    && grep -qF '$STACK_DIR/core/tpl/lctl-containers.conf' "$tree/core/stack.sh" \
    && grep -qF '$LOG_DIR/watchdog.log' "$tree/core/autostart.sh" \
    && [ "$(grep -cF '$LOCK_FILE' "$tree/core/autostart.sh")" = 8 ] \
    && ! grep -q 'sync_tree' "$tree/core/stack_files.sh" \
    && [ ! -e "$tree/install.sh" ] || return 1
  local sub="$TMP/subtree" dout
  rm -rf "$sub"; mkdir -p "$sub"
  cp -a "$tree/lctl" "$tree/core" "$tree/engines" "$sub/" || return 1
  dout=$(cd "$sub/core" && env PATH="$FAUX_FULL:$PATH" HOME="$TMP/home" USER=tester \
    LCTL_ENGINE=hipfire \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_FAUX_ORPHAN_ID="$ORPHAN_ID" \
    LCTL_FAUX_TMP="$TMP" bash "$sub/lctl" doctor 2>&1)
  printf '%s' "$dout" | grep -qF "NOT INSTALLED ($sub/.env missing)" \
    && printf '%s' "$dout" | grep -q "run 'lctl start' first"
}

# N10 a faux end-to-end through the REAL dispatcher: `lctl start hipfire
#     qwen3.8-27b` on a clean clone (LCTL_DIR=a fake stack) — the positional
#     engine/profile, the pipeline, the units last, the .env canon
scen_n10_e2e_dispatcher() {
  new_stack n10; fresh_log
  rm -rf "$TMP/home"; mkdir -p "$TMP/home"
  local lim="$TMP/limits-n10.conf"
  limits_bytes tester 1318060032 > "$lim"
  local out rc en recreate smoke_ln
  out=$(env PATH="$FAUX_FULL:$PATH" HOME="$TMP/home" USER=tester \
    LCTL_DIR="$LCTL_TEST_STACK" LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
    LCTL_FAUX_LINGER=1 \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_FAUX_ORPHAN_ID="$ORPHAN_ID" LCTL_FAUX_TMP="$TMP" \
    bash "$ROOT/lctl" start hipfire qwen3.8-27b --yes --force 2>&1); rc=$?
  en=$(grep -n 'systemctl --user enable' "$FAUXLOG" | head -1 | cut -d: -f1)
  recreate=$(grep -n 'up -d --force-recreate' "$FAUXLOG" | head -1 | cut -d: -f1)
  smoke_ln=$(grep -n 'chat/completions' "$FAUXLOG" | tail -1 | cut -d: -f1)
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'SMOKE: OK' \
    && printf '%s' "$out" | grep -q 'autostart ON' \
    && printf '%s' "$out" | grep -q 'active: hipfire/qwen3.8-27b' \
    && [ -n "$en" ] && [ -n "$recreate" ] && [ -n "$smoke_ln" ] \
    && [ "$recreate" -lt "$en" ] && [ "$smoke_ln" -lt "$en" ] \
    && [ -f "$LCTL_TEST_STACK/.env" ] \
    && grep -qF 'LCTL_ENGINE=hipfire' "$LCTL_TEST_STACK/.env" \
    && grep -qF 'LCTL_PROFILE=qwen3.8-27b' "$LCTL_TEST_STACK/.env" \
    && [ -f "$TMP/home/.config/systemd/user/hipfire-compose.service" ]
}

# N11 the switch (§A-1): `lctl start hipfire qwen3.8-27b` with ANOTHER engine
#     active (the canon .env=LCTL_ENGINE=stub) = an honest stub off (its
#     container/units) → the hipfire bootstrap; a podman stop stub in the
#     journal before the first hipfire up; the final canon — hipfire; the
#     units — hipfire-compose
scen_n11_switch() {
  new_stack n11; fresh_log
  rm -rf "$TMP/home"; mkdir -p "$TMP/home"
  # a tree copy with a fictitious second adapter «stub»
  local tree="$TMP/sw-tree"
  rm -rf "$tree"; mkdir -p "$tree"
  cp -a "$ROOT/lctl" "$ROOT/core" "$ROOT/engines" "$tree/" || return 1
  mkdir -p "$tree/engines/stub"
  shim stub_adapter.sh "$tree/engines/stub/adapter.sh"
  mkdir -p "$tree/engines/stub/profiles"
  shim stub_profile.env "$tree/engines/stub/profiles/stub-p.env"
  # the canon: stub active (as after a switch to stub)
  printf 'LCTL_ENGINE=stub\nLCTL_PROFILE=stub-p\nLCTL_PORT=11999\nLCTL_BIND=0.0.0.0\n' > "$LCTL_TEST_STACK/.env"
  local lim="$TMP/limits-n11.conf"
  limits_bytes tester 1318060032 > "$lim"
  local out rc stop_ln up1_ln
  out=$(env PATH="$FAUX_FULL:$PATH" HOME="$TMP/home" USER=tester \
    LCTL_DIR="$LCTL_TEST_STACK" LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
    LCTL_FAUX_LINGER=1 \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_FAUX_ORPHAN_ID="$ORPHAN_ID" LCTL_FAUX_TMP="$TMP" \
    bash "$tree/lctl" start hipfire qwen3.8-27b --yes --force 2>&1); rc=$?
  stop_ln=$(grep -n 'podman stop stub_stub_1' "$FAUXLOG" | head -1 | cut -d: -f1)
  up1_ln=$(grep -n 'up -d' "$FAUXLOG" | head -1 | cut -d: -f1)
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'OFF' \
    && printf '%s' "$out" | grep -q 'SMOKE: OK' \
    && printf '%s' "$out" | grep -q 'active: hipfire/qwen3.8-27b' \
    && [ -n "$stop_ln" ] && [ -n "$up1_ln" ] && [ "$stop_ln" -lt "$up1_ln" ] \
    && grep -qF 'LCTL_ENGINE=hipfire' "$LCTL_TEST_STACK/.env" \
    && [ -f "$TMP/home/.config/systemd/user/hipfire-compose.service" ] \
    && [ ! -e "$TMP/home/.config/systemd/user/stub-compose.service" ]
}

# N11b the validation BEFORE the off (fix:gate-before-off): `lctl start
#     hipfire nosuchprofile` with the stub active — the unknown-profile
#     refusal happens BEFORE the §A-1 off: no `podman stop` in the log,
#     the stub canon (.env) intact, rc != 0. (The evo live case 12-01: a
#     failed gate used to leave the machine engineless.)
scen_n11b_gate_first() {
  new_stack n11b; fresh_log
  rm -rf "$TMP/home"; mkdir -p "$TMP/home"
  local tree="$TMP/sw-tree-b"
  rm -rf "$tree"; mkdir -p "$tree"
  cp -a "$ROOT/lctl" "$ROOT/core" "$ROOT/engines" "$tree/" || return 1
  mkdir -p "$tree/engines/stub"
  shim stub_adapter.sh "$tree/engines/stub/adapter.sh"
  mkdir -p "$tree/engines/stub/profiles"
  shim stub_profile.env "$tree/engines/stub/profiles/stub-p.env"
  printf 'LCTL_ENGINE=stub\nLCTL_PROFILE=stub-p\nLCTL_PORT=11999\nLCTL_BIND=0.0.0.0\n' > "$LCTL_TEST_STACK/.env"
  local lim="$TMP/limits-n11b.conf"
  limits_bytes tester 1318060032 > "$lim"
  local out rc
  out=$(env PATH="$FAUX_FULL:$PATH" HOME="$TMP/home" USER=tester \
    LCTL_DIR="$LCTL_TEST_STACK" LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
    LCTL_FAUX_LINGER=1 \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_FAUX_ORPHAN_ID="$ORPHAN_ID" LCTL_FAUX_TMP="$TMP" \
    bash "$tree/lctl" start hipfire nosuchprofile --yes --force 2>&1); rc=$?
  [ "$rc" != 0 ] \
    && printf '%s' "$out" | grep -q 'unknown profile' \
    && ! grep -q 'podman stop stub_stub_1' "$FAUXLOG" \
    && grep -qF 'LCTL_ENGINE=stub' "$LCTL_TEST_STACK/.env"
}

# N13 the stub profiles (fix:stub-gate): every adapter lists qwen4-35b /
#     inkling2-mini in PROFILE_LIST, but the profile files carry
#     P_UNSUPPORTED — start/use/pull refuse with the adapter's reason
#     BEFORE any action (no §A-1 off of the active stack, no download),
#     --force does NOT bypass (a stub is not a resource question), and the
#     listings (doctor / models) show a STUB marker instead of "available".
scen_n13_stub_gate() {
  new_stack n13; fresh_log
  rm -rf "$TMP/home"; mkdir -p "$TMP/home"
  local tree="${LCTL_TREE:-$ROOT}"   # the mutation engine swaps the tree (LCTL_TREE)
  rm -rf "$tree-run"; mkdir -p "$tree-run"
  local run="$tree-run"
  cp -a "$tree/lctl" "$tree/core" "$tree/engines" "$run/" || return 1
  printf 'LCTL_ENGINE=hipfire\nLCTL_PROFILE=flash\nLCTL_PORT=11998\nLCTL_BIND=0.0.0.0\n' > "$LCTL_TEST_STACK/.env"
  local lim="$TMP/limits-n13.conf"
  limits_bytes tester 1318060032 > "$lim"
  local out rc
  # 1) start on the stub with the OWN stack active — the refusal BEFORE the §A phases
  out=$(env PATH="$FAUX_FULL:$PATH" HOME="$TMP/home" USER=tester \
    LCTL_DIR="$LCTL_TEST_STACK" LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
    LCTL_FAUX_LINGER=1 \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_FAUX_ORPHAN_ID="$ORPHAN_ID" LCTL_FAUX_TMP="$TMP" \
    bash "$run/lctl" start hipfire qwen4-35b --yes --force 2>&1); rc=$?
  [ "$rc" != 0 ] \
    && printf '%s' "$out" | grep -q 'is a stub' \
    && printf '%s' "$out" | grep -q 'hipfire does not register Qwen4-35B-A3B' \
    && printf '%s' "$out" | grep -q 'Runnable profiles:' \
    && ! grep -q 'podman stop hipfire_hipfire_1' "$FAUXLOG" \
    && grep -qF 'LCTL_ENGINE=hipfire' "$LCTL_TEST_STACK/.env" \
    && grep -qF 'LCTL_PROFILE=flash' "$LCTL_TEST_STACK/.env" \
    || return 1
  # 2) pull of a stub — the same refusal (there are no pins to prefetch)
  out=$(env PATH="$FAUX_FULL:$PATH" HOME="$TMP/home" USER=tester \
    LCTL_DIR="$LCTL_TEST_STACK" \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_FAUX_ORPHAN_ID="$ORPHAN_ID" LCTL_FAUX_TMP="$TMP" \
    bash "$run/lctl" pull hipfire inkling2-mini 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'is a stub' || return 1
  # 2b) glimmer — a stub on hipfire AND halogen: pull refuses with the
  #     engine's own reason (hipfire: the 1.0 registry only; halogen: no
  #     Muse Glimmer engine)
  local e
  for e in hipfire halogen; do
    out=$(env PATH="$FAUX_FULL:$PATH" HOME="$TMP/home" USER=tester \
      LCTL_DIR="$LCTL_TEST_STACK" \
      LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_FAUX_ORPHAN_ID="$ORPHAN_ID" LCTL_FAUX_TMP="$TMP" \
      bash "$run/lctl" pull "$e" glimmer 2>&1); rc=$?
    [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'is a stub' || return 1
  done
  printf '%s' "$out" | grep -q 'halogen has no Muse Glimmer engine' || return 1
  # 3) the listings: doctor / models show the STUB marker, not "available"
  out=$(env PATH="$FAUX_FULL:$PATH" HOME="$TMP/home" USER=tester \
    LCTL_DIR="$LCTL_TEST_STACK" \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_FAUX_ORPHAN_ID="$ORPHAN_ID" LCTL_FAUX_TMP="$TMP" \
    bash "$run/lctl" doctor 2>&1)
  printf '%s' "$out" | grep -q 'qwen4-35b: STUB' || return 1
  printf '%s' "$out" | grep -q 'glimmer: STUB' || return 1
  out=$(env PATH="$FAUX_FULL:$PATH" HOME="$TMP/home" USER=tester \
    LCTL_DIR="$LCTL_TEST_STACK" \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_FAUX_ORPHAN_ID="$ORPHAN_ID" LCTL_FAUX_TMP="$TMP" \
    bash "$run/lctl" models 2>&1)
  printf '%s' "$out" | grep -q 'inkling2-mini → STUB'
}

# N12 a port conflict via start (§A-2): a faux ss (LCTL_FAUX_SS_LISTEN=1)
#     shows a foreign listener on PORT → the bootstrap phase dies with a
#     hint BEFORE the first up; without a listener — the pipeline goes
scen_n12_port_conflict() {
  new_stack n12; fresh_log
  local out1 rc1 out2 rc2 lim="$TMP/limits-n12.conf"
  limits_bytes tester 1318060032 > "$lim"
  out1=$(LCTL_FAUX_SS_LISTEN=1 LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
    LCTL_FAUX_LINGER=1 LCTL_TEST_PATH="$FAUX_FULL:$PATH" \
    hf 'cmd_start qwen3.8-27b --yes --force' 2>&1); rc1=$?
  local ups1; ups1=$(ups_count)
  fresh_log
  out2=$(LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
    LCTL_FAUX_LINGER=1 LCTL_TEST_PATH="$FAUX_FULL:$PATH" \
    hf 'cmd_start qwen3.8-27b --yes --force' 2>&1); rc2=$?
  [ "$rc1" != 0 ] && printf '%s' "$out1" | grep -q 'is already taken by another process' \
    && printf '%s' "$out1" | grep -q 'lctl start <engine> <profile> --port' \
    && [ "$ups1" = 0 ] \
    && [ "$rc2" = 0 ] && [ "$(ups_count)" -ge 1 ]
}

# N13 env-model (fix:env-model, a live window hotfix): write_env hipfire
#     flash — the engine key HIPFIRE_MODEL in .env == LCTL_MODEL == the
#     flash profile's registry model (not the compose default
#     ${HIPFIRE_MODEL:-…qwen3.8-27b}); on qwen3.8-27b the defect is invisible (the profile
#     == the compose default), on gufo it is not needed (a literal
#     compose)
scen_n13_env_model() {
  new_stack n13
  hf 'write_env flash "$(profile_field flash 1)"' >/dev/null 2>&1 || return 1
  local m
  m="$(sed -n 's/^LCTL_MODEL=//p' "$LCTL_TEST_STACK/.env")"
  [ "$m" = "qwen3.8:flash-next-mq4-xts" ] || return 1
  [ "$m" = "$(sed -n 's/^HIPFIRE_MODEL=//p' "$LCTL_TEST_STACK/.env")" ]
}

# ── 1.2: the §A automat — the use absorption, a no-op, stop, pull, the verb aliases ─

# S1 the use absorption: a start with a profile FOREIGN to the canon = §A-4
#     (apply_profile + a recreate, the former use): the canon rewritten,
#     the cfgset keys in the journal, the units last (R1), a status line
scen_s1_use_absorbed() {
  new_stack s1; fresh_log
  # the canon = flash, the start = qwen3.8-27b — the §A-4 absorption (the former use)
  hf 'set_models_dir flash; write_stack_files; write_env flash "$(profile_field flash 1)"' >/dev/null 2>&1 || return 1
  local lim="$TMP/limits-s1.conf"
  limits_bytes tester 1318060032 > "$lim"
  local out rc en recreate
  out=$(LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
    LCTL_FAUX_LINGER=1 LCTL_TEST_PATH="$FAUX_FULL:$PATH" \
    hf 'cmd_start qwen3.8-27b --force' 2>&1); rc=$?
  en=$(grep -n 'systemctl --user enable' "$FAUXLOG" | head -1 | cut -d: -f1)
  recreate=$(grep -n 'up -d --force-recreate' "$FAUXLOG" | head -1 | cut -d: -f1)
  [ "$rc" = 0 ] \
    && grep -qF 'LCTL_PROFILE=qwen3.8-27b' "$LCTL_TEST_STACK/.env" \
    && grep -qF 'config set serve.multi_slot true' "$FAUXLOG" \
    && printf '%s' "$out" | grep -q 'SMOKE: OK' \
    && printf '%s' "$out" | grep -q 'active: hipfire/qwen3.8-27b' \
    && [ -n "$en" ] && [ -n "$recreate" ] && [ "$recreate" -lt "$en" ]
}

# S2 a start no-op (stage 8): deployed, the canon == the profile, the
 #     container running, the render MATCHES → "already running … — render
#     matches", ZERO actions: no up call, the units not re-created, the
#     files byte-identical before/after
scen_s2_start_noop() {
  new_stack s2; fresh_log
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  local md5_before; md5_before=$(md5sum "$LCTL_TEST_STACK/.env" "$LCTL_TEST_STACK"/compose*.yml)
  echo 1 > "$FAUXCNT.upok"      # faux inspect: the container running
  : > "$FAUXLOG"
  local out rc
  out=$(hf 'cmd_start qwen3.8-27b' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'already running: hipfire/qwen3.8-27b' \
    && printf '%s' "$out" | grep -q '— render matches' \
    && [ "$md5_before" = "$(md5sum "$LCTL_TEST_STACK/.env" "$LCTL_TEST_STACK"/compose*.yml)" ] \
    && [ "$(ups_count)" = 0 ] \
    && ! grep -q 'up -d' "$FAUXLOG" \
    && ! grep -q 'systemctl --user enable' "$FAUXLOG"
}

# S2-heal (autostart-heal, 5558e28): deployed, running, the render
#     matches, BUT the STOP_MARKER is in place (after an lctl stop the
#     container was raised by hand) → the start FINISHES the autostart
 #     (the units in the faux-systemctl journal, "autostart ON") and
#     still answers «already running» — live 2026-11-24
scen_s2_autostart_heal() {
  new_stack s2heal; fresh_log
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  echo 1 > "$FAUXCNT.upok"      # faux inspect: the container running
  : > "$FAUXLOG"
  touch "$LCTL_TEST_STACK/.data/hipfire/.stopped"   # the STOP_MARKER (the core layout)
  local out rc
  out=$(hf 'cmd_start qwen3.8-27b' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'already running: hipfire/qwen3.8-27b' \
    && printf '%s' "$out" | grep -q 'autostart ON' \
    && grep -q 'systemctl --user enable' "$FAUXLOG" \
    && [ "$(ups_count)" = 0 ]
}

# S2a the convergence + a recreate (stage 8): running, .env and
 #     compose.local.yml diverge from the render → a WARN "render
#     changed", the files rewritten (the bytes == a fresh render: an
#     independent render into a buffer, cmp), apply_profile + up -d
#     --force-recreate (exactly 1, no plain up) + wait_health (HEALTHY),
 #     the units last, "active:"
scen_s2a_render_converge() {
  new_stack s2a; fresh_log
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  printf 'garbage: a manual edit does not survive a start\n' >> "$LCTL_TEST_STACK/.env"
  printf 'garbage: not-a-compose\n' > "$LCTL_TEST_STACK/compose.local.yml"
  echo 1 > "$FAUXCNT.upok"      # faux inspect: the container running
  : > "$FAUXLOG"
  local out rc
  out=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" hf 'cmd_start qwen3.8-27b' 2>&1); rc=$?
  # the files == a fresh render (an independent render into a buffer + cmp)
  local ref="$TMP/s2a-ref"; rm -rf "$ref"; mkdir -p "$ref"
  hf "set_models_dir qwen3.8-27b; render_env_to '$ref/.env' qwen3.8-27b \"\$(profile_field qwen3.8-27b 1)\"; engine_write_compose '$ref'" >/dev/null 2>&1 || return 1
  cmp -s "$ref/.env" "$LCTL_TEST_STACK/.env" || return 1
  cmp -s "$ref/compose.yml" "$LCTL_TEST_STACK/compose.yml" || return 1
  cmp -s "$ref/compose.halo.yml" "$LCTL_TEST_STACK/compose.halo.yml" || return 1
  cmp -s "$ref/compose.local.yml" "$LCTL_TEST_STACK/compose.local.yml" || return 1
  grep -qF 'LCTL_PROFILE=qwen3.8-27b' "$LCTL_TEST_STACK/.env" || return 1
  ! grep -q 'garbage' "$LCTL_TEST_STACK/.env" || return 1
  [ "$(grep -c 'up -d --force-recreate' "$FAUXLOG")" = 1 ] || return 1
  [ "$(grep -cE 'up -d$' "$FAUXLOG")" = 0 ] || return 1
  grep -qF 'config set memory.max_seq' "$FAUXLOG" || return 1   # the apply_profile passed
  printf '%s' "$out" | grep -q 'pulling model' || return 1      # fix:pull-converge — the set delivered before the recreate
  printf '%s' "$out" | grep -q 'render changed' || return 1
  printf '%s' "$out" | grep -q 'HEALTHY' || return 1
  printf '%s' "$out" | grep -q 'autostart ON' || return 1
  printf '%s' "$out" | grep -q 'active: hipfire/qwen3.8-27b' || return 1
  [ "$rc" = 0 ]
}

# S2b --no-recreate (stage 8): running + a .env diff → the render and the
#     WRITE done (canonical bytes), a recreate NOT called (neither up -d
#     nor cfgset/apply_profile), the WARN honestly names the «stop &&
#     start» path; a repeated start without the flag → «the render
#     matches», no recreate (the documented flag gap)
scen_s2b_no_recreate() {
  new_stack s2b; fresh_log
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  printf 'garbage: a manual edit\n' >> "$LCTL_TEST_STACK/.env"
  echo 1 > "$FAUXCNT.upok"      # faux inspect: the container running
  : > "$FAUXLOG"
  local out rc
  out=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" hf 'cmd_start qwen3.8-27b --no-recreate' 2>&1); rc=$?
  [ "$rc" = 0 ] || return 1     # the flag on a deployed stack does NOT die (not a mutator)
  local ref="$TMP/s2b-ref"; rm -rf "$ref"; mkdir -p "$ref"
  hf "set_models_dir qwen3.8-27b; render_env_to '$ref/.env' qwen3.8-27b \"\$(profile_field qwen3.8-27b 1)\"; engine_write_compose '$ref'" >/dev/null 2>&1 || return 1
  cmp -s "$ref/.env" "$LCTL_TEST_STACK/.env" || return 1        # the write done
  [ "$(grep -c 'up -d --force-recreate' "$FAUXLOG")" = 0 ] || return 1
  [ "$(ups_count)" = 0 ] || return 1
  ! grep -q 'config set' "$FAUXLOG" || return 1                 # apply_profile not called
  printf '%s' "$out" | grep -q 'render changed' || return 1
  printf '%s' "$out" | grep -q 'stack not recreated' || return 1
  printf '%s' "$out" | grep -q 'stop && lctl start' || return 1
  # a repeated start WITHOUT the flag: «the render matches», no recreate (the flag gap)
  : > "$FAUXLOG"
  out=$(hf 'cmd_start qwen3.8-27b' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q '— render matches' \
    && [ "$(ups_count)" = 0 ]
}

# S2c a cold one + a diff (stage 8): the stack not running, .env diverges
 #     → a WARN "the stack will come up with the new render", a write, exactly 1
#     PLAIN up (cmd_up; without
#     force-recreate), HEALTHY
scen_s2c_cold_diff() {
  new_stack s2c; fresh_log
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  printf 'garbage: a manual edit\n' >> "$LCTL_TEST_STACK/.env"
  : > "$FAUXLOG"                # the upok reset → the container NOT running
  local out rc
  out=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" hf 'cmd_start qwen3.8-27b' 2>&1); rc=$?
  local ref="$TMP/s2c-ref"; rm -rf "$ref"; mkdir -p "$ref"
  hf "set_models_dir qwen3.8-27b; render_env_to '$ref/.env' qwen3.8-27b \"\$(profile_field qwen3.8-27b 1)\"" >/dev/null 2>&1 || return 1
  cmp -s "$ref/.env" "$LCTL_TEST_STACK/.env" || return 1
  ! grep -q 'garbage' "$LCTL_TEST_STACK/.env" || return 1
  printf '%s' "$out" | grep -q 'render changed' || return 1
  printf '%s' "$out" | grep -q 'the stack will come up with the new render' || return 1
  printf '%s' "$out" | grep -q 'pulling model' || return 1      # fix:pull-converge — the set delivered before the raise
  [ "$(grep -cE 'up -d$' "$FAUXLOG")" = 1 ] || return 1         # exactly 1 ordinary up
  [ "$(grep -c 'force-recreate' "$FAUXLOG")" = 0 ] || return 1
  printf '%s' "$out" | grep -q 'HEALTHY' || return 1
  [ "$rc" = 0 ]
}

# S3 a stop on an empty machine: no units (an empty LCTL_FAUX_UNITS) →
#     «not running», rc 0, zero actions
scen_s3_stop_empty() {
  new_stack s3; fresh_log
  local out rc
  out=$(LCTL_FAUX_UNITS="" hf 'cmd_stop' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'not running' \
    && ! grep -q 'podman stop' "$FAUXLOG" \
    && ! grep -q 'disable-linger' "$FAUXLOG"
}

# S4 a stop of an active one: the hipfire-compose unit enabled
#     (LCTL_FAUX_UNITS) → an honest off by its adapter (an explicit podman
#     stop + linger off), rc 0
scen_s4_stop_active() {
  new_stack s4; fresh_log
  local out rc
  out=$(LCTL_FAUX_UNITS="hipfire-compose" hf 'cmd_stop' 2>&1); rc=$?
  grep -qF 'podman stop hipfire_hipfire_1' "$FAUXLOG" \
    && grep -q 'disable-linger' "$FAUXLOG" \
    && grep -q 'systemctl --user disable' "$FAUXLOG" \
    && [ "$rc" = 0 ] && printf '%s' "$out" | grep -q 'OFF'
}

# S5 a pull prefetch: a pull WITHOUT .env/units/a start — the set in place, 0 ups
scen_s5_pull_prefetch() {
  new_stack s5; fresh_log
  local out rc
  out=$(hf 'cmd_pull flash' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && [ ! -f "$LCTL_TEST_STACK/.env" ] \
    && [ -d "$LCTL_TEST_STACK/.data/hipfire/models/flash" ] \
    && grep -qF -- "-v $LCTL_TEST_STACK/.data/hipfire/models/flash:/home/hipfire/.hipfire/models" "$FAUXLOG" \
    && [ "$(ups_count)" = 0 ] \
    && ! grep -q 'systemctl --user enable' "$FAUXLOG"
}

# S6 the transitional verb aliases: one mapping assert each in the router
#     (on/install → cmd_start, use → cmd_start, switch → cmd_start,
#      off [--engine] → engine_off_foreign, stop → cmd_stop)
scen_s6_verb_aliases() {
  grep -qF 'on|install)    cmd_start' "$ROOT/lctl" \
    && grep -qF 'use)           cmd_start' "$ROOT/lctl" \
    && grep -qF 'switch)        cmd_start' "$ROOT/lctl" \
    && grep -qF 'engine_off_foreign "$engine_opt"' "$ROOT/lctl" \
    && grep -qF 'cmd_stop' "$ROOT/lctl"
}

# S5b a pull through the REAL dispatcher: the positional <engine>
#     <profile> (the round-2 regression — the router parsed the profile
#     only at start)
scen_s5b_pull_dispatcher() {
  new_stack s5b; fresh_log
  rm -rf "$TMP/home"; mkdir -p "$TMP/home"
  local out rc
  out=$(env PATH="$FAUX_FULL:$PATH" HOME="$TMP/home" USER=tester \
    LCTL_DIR="$LCTL_TEST_STACK" \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_FAUX_ORPHAN_ID="$ORPHAN_ID" LCTL_FAUX_TMP="$TMP" \
    bash "$ROOT/lctl" pull hipfire flash 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -qF "done: $LCTL_TEST_STACK/.data/hipfire/models/flash" \
    && [ ! -f "$LCTL_TEST_STACK/.env" ] \
    && [ -d "$LCTL_TEST_STACK/.data/hipfire/models/flash" ] \
    && [ "$(ups_count)" = 0 ] \
    && ! grep -q 'systemctl --user enable' "$FAUXLOG"
}

# S7 the §A-1 fix + the stage-8 rework: foreign units with OUR canon — an
#     off of the foreign one by the units; a canon with a custom port/bind
#     set by a LEGITIMATE mechanism (the PORT/BIND globals before
#     write_env — as in use) and it SURVIVES a start as the canonical
#     render: the convergence sees a match (WITHOUT a false recreate),
#     the §A-3 ensure — one up, no re-bootstrap
scen_s7_own_canon_survives() {
  new_stack s7; fresh_log
  rm -rf "$TMP/home"; mkdir -p "$TMP/home"
  local tree="$TMP/s7-tree"
  rm -rf "$tree"; mkdir -p "$tree"
  cp -a "$ROOT/lctl" "$ROOT/core" "$ROOT/engines" "$tree/" || return 1
  mkdir -p "$tree/engines/stub"
  shim stub_adapter.sh "$tree/engines/stub/adapter.sh"
  mkdir -p "$tree/engines/stub/profiles"
  shim stub_profile.env "$tree/engines/stub/profiles/stub-p.env"
  # a deployed canon of the TARGET engine with a custom port/bind — a
  # legitimate mechanism (the PORT/BIND globals → write_env), not a manual
  # .env edit
  hf 'set_models_dir qwen3.8-27b; PORT=11444 BIND=0.0.0.9; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  local lim="$TMP/limits-s7.conf"
  limits_bytes tester 1318060032 > "$lim"
  local out rc
  out=$(env PATH="$FAUX_FULL:$PATH" HOME="$TMP/home" USER=tester \
    LCTL_DIR="$LCTL_TEST_STACK" LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
    LCTL_FAUX_LINGER=1 LCTL_FAUX_UNITS="stub-compose" \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_FAUX_ORPHAN_ID="$ORPHAN_ID" LCTL_FAUX_TMP="$TMP" \
    bash "$tree/lctl" start hipfire qwen3.8-27b --yes --force 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && grep -qF 'podman stop stub_stub_1' "$FAUXLOG" \
    && grep -q '^LCTL_PORT=11444$' "$LCTL_TEST_STACK/.env" \
    && grep -q '^LCTL_BIND=0.0.0.9$' "$LCTL_TEST_STACK/.env" \
    && [ "$(grep -c '^LCTL_PORT=' "$LCTL_TEST_STACK/.env")" = 1 ] \
    && grep -qF 'LCTL_PROFILE=qwen3.8-27b' "$LCTL_TEST_STACK/.env" \
    && ! grep -q 'apt-get' "$FAUXLOG" \
    && ! grep -q 'up -d --force-recreate' "$FAUXLOG" \
    && ! grep -q 'render changed' <<<"$out" \
    && [ "$(ups_count)" = 1 ] \
    && printf '%s' "$out" | grep -q 'active: hipfire/qwen3.8-27b' \
    && printf '%s' "$out" | grep -q 'http://0.0.0.9:11444'
}

# ── W0: the watch frame (the core) — the cmd_watch guards + the frame's selfcheck ─

# W0 the cmd_watch guards: a crooked interval/argument → die; with W2 the
#     panel EXISTS — the exec branch is finite by the battery seam
#     LCTL_WATCH_TICKS=1 (one tick — the frame's loop terminates itself;
#     no eternal waits — the timeout rule):
#     a faux curl answers /health on :11435 → [engine] in plain
scen_w0_cmd_watch() {
  new_stack w0; fresh_log
  local out rc
  out=$(hf 'cmd_watch --interval abc' 2>&1); rc=$?
  [ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'the interval must be an integer' || return 1
  out=$(hf 'cmd_watch --interval 0' 2>&1); rc=$?
  [ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'the interval must be ≥ 1 s' || return 1
  out=$(hf 'cmd_watch --interval' 2>&1); rc=$?
  [ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'usage: lctl watch' || return 1
  out=$(hf 'cmd_watch --garbage' 2>&1); rc=$?
  [ "$rc" = 1 ] && printf '%s' "$out" | grep -q "unknown argument '--garbage'" || return 1
  out=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" LCTL_WATCH_TICKS=1 \
    hf 'cmd_watch --interval=1' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q '\[engine\]' \
    && grep -qF 'http://127.0.0.1:11435/health' "$FAUXLOG" \
    && grep -qF 'http://127.0.0.1:11435/stats' "$FAUXLOG" \
    && grep -qF 'http://127.0.0.1:11435/metrics' "$FAUXLOG" || return 1
  # the W3 env seam: the core passes LCTL_WATCH_ENGINE="$ENGINE" (a
  #     variable, not a value — R6), the frame reads it into Watch.engine
  grep -qF 'LCTL_WATCH_ENGINE="$ENGINE"' "$ROOT/core/commands.sh" || return 1
  LCTL_WATCH_ENGINE=engine-x PYTHONPATH="$ROOT/core/py/watch" \
    python3 -c 'import watch_frame, sys; w = watch_frame.Watch([], eng=None); sys.exit(0 if w.engine == "engine-x" else 1)' || return 1
  # the W3.2.2 header seam: the LCTL_WATCH_IP stub is read without a socket call
  LCTL_WATCH_IP=10.0.0.9 LCTL_WATCH_PORT=11435 \
    PYTHONPATH="$ROOT/core/py/watch" \
    python3 -c 'import watch_frame, sys; w = watch_frame.Watch([], eng=None); sys.exit(0 if w.watch_ip == "10.0.0.9" and w.port == 11435 else 1)' || return 1
  # a long log line via the faux: plain does not crash (the clip is in
  #     the TUI frame, the frame's log_clip; plain prints as is)
  printf '2026-11-23 09:00:00 [INFO] %s\n' "$(printf 'x%.0s' $(seq 1 300))" > "$TMP/w0-longlog"
  out=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" LCTL_WATCH_TICKS=1 \
    LCTL_FAUX_PODMAN_LOGS="$TMP/w0-longlog" \
    hf 'cmd_watch --interval=1' 2>&1); rc=$?
  [ "$rc" = 0 ] && printf '%s' "$out" | grep -q '\[logs\]' || return 1
  # the router: watch in the command list + the ENGINE_WATCH_TUI guard in the core
  grep -q 'watch)' "$ROOT/lctl" && grep -q 'ENGINE_WATCH_TUI' "$ROOT/core/commands.sh" || return 1
  return 0
}

# W0 the frame's selfcheck: the glyphs/colors/formatters (the W3 «—»
#     invariant: fmt_pct «58.0 %», fmt_uptime, fmt_int_sep), a dead line,
#     the status-bar (incl. the engine name), log_clip + log_lines_fit
#     (the D3 vertical clip), the D5 constants, the v2 scheme of the
#     CommonEnginePanel (the flat §1 rows) + the MetricsPanel (the 7 §1
#     rows), the hardware (CPU first)/speed ('Speed' title) panels,
#     dir_size_bytes (a recursive used-scan of a dir), the wire primitives
#     (parse_metrics/Deltas/sparkline/TZ + the podman RFC3339 F1),
#     watch_hw on fake trees, the LogStreamer (no podman /
#     stderr→stdout / args WITH -t in the seed and live, a dedup of the
#     stamped seed)
scen_w0_selfcheck() {
  local out rc
  out=$(LCTL_WATCH_SELFCHECK=1 timeout 120 python3 "$ROOT/core/py/watch/watch_frame.py" 2>&1); rc=$?
  [ "$rc" = 0 ] && printf '%s' "$out" | grep -q 'selfcheck: 109/109 ok' || return 1
  return 0
}

# W0 the R6 statics (W3): the frame has neither engine names nor their
#     dialects — the boundary invariant for the future (a new R6 check of
#     the battery)
scen_w0_r6_watch() {
  # the source invariant: bytecode is not source — a stale __pycache__ pyc
  # of an older tree must not fail it (the hosts' GNU grep reads binaries:
  # "Binary file …\.pyc: matches" carries the name)
  local m
  m=$(grep -rniE 'gufo|hipfire' "$ROOT/core/py/watch/" 2>/dev/null || true)
  ! printf '%s' "$m" | grep -qv '\.pyc'
}

# the Core-R6 statics (the 2026-11-25 audit): the shell core (lctl +
#     core/*.sh) and the tpls not covered by the waves (smoke_resp,
#     systemd, containers.conf) WITHOUT engine names. A cheap trap against
#     copy-pasting dialects into the core; the full boundary is proven by
#     the adapters (two implementations on one core), not by a grep.
#     Comments count the same as code: the names are allowed only in
#     engines/<name>/.
scen_core_r6_static() {
  ! grep -rniE 'gufo|hipfire|halogen' "$ROOT/lctl" "$ROOT/core/"*.sh \
    "$ROOT/core/py/smoke_resp.py" "$ROOT/core/tpl/systemd/" \
    "$ROOT/core/tpl/lctl-containers.conf" || return 1
  return 0
}

# ── the K wave (task 3.1 §2): health-path / off-now / memlock-gate / compose-rerender ─

# K-1 the hipfire surface unchanged: wait_health curls the DEFAULT /health
#     (HEALTH_PATH — a mirror of ENGINE_HEALTH_PATH; the hipfire global
#     does not set it)
scen_k1_health_default() {
  new_stack k1; fresh_log
  local out rc
  out=$(LCTL_TEST_PATH="$FAUX_FULL:$PATH" hf 'wait_health 5' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'HEALTHY' \
    && grep -qF 'curl -fsS -m 5 http://127.0.0.1:11435/health' "$FAUXLOG" \
    && ! grep -qF '/ready' "$FAUXLOG"
}

# K-3 off-now: cmd_off → a systemctl disable --now in the journal (the
#     timer goes out immediately, without a race window to daemon-reload)
scen_k3_off_now() {
  new_stack k3; fresh_log
  hf 'cmd_off' >/dev/null 2>&1 || return 1
  grep -qF 'systemctl --user disable --now hipfire-compose.service hipfire-compose-watchdog.timer' "$FAUXLOG"
}

 # K-4 the "enough" branch: the session exactly at the 8388608
#     threshold → the file written, a WARN "enough", rc 0 (we
#     continue), linger reached
scen_k4_enough() {
  new_stack k4a; fresh_log
  local lim="$TMP/limits-k4a.conf" out rc
  rm -f "$lim"
  out=$(LCTL_FAUX_ULIMIT=8388608 LCTL_TEST_MEMLOCK=2097152 LCTL_LIMITS="$lim" \
    LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" hf 'preflight' 2>&1); rc=$?
  [ -f "$lim" ] && [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'enough (threshold 8388608 kB)' \
    && grep -q 'enable-linger' "$FAUXLOG"
}

 # K-4 the "unlimited" branch: a PASS without any WARN (neither "enough" nor "reboot")
scen_k4_unlimited() {
  new_stack k4b; fresh_log
  local lim="$TMP/limits-k4b.conf" out rc
  rm -f "$lim"
  out=$(LCTL_FAUX_ULIMIT=unlimited LCTL_TEST_MEMLOCK=2097152 LCTL_LIMITS="$lim" \
    LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" hf 'preflight' 2>&1); rc=$?
  [ -f "$lim" ] && [ "$rc" = 0 ] \
    && ! printf '%s' "$out" | grep -qE 'enough|reboot is required|RE-LOGIN' \
    && grep -q 'enable-linger' "$FAUXLOG"
}

# K-4 the «below the threshold» branch DISTINGUISHING from the old gate: a
#     4194304 session at MEMLOCK=2097152 — the old gate (a comparison
#     against MEMLOCK) would have passed it (rc 0), the new one (the
 #     8388608 threshold) → a file + a WARN "reboot" + exit 42
scen_k4_below() {
  new_stack k4c; fresh_log
  local lim="$TMP/limits-k4c.conf" out rc
  rm -f "$lim"
  out=$(LCTL_FAUX_ULIMIT=4194304 LCTL_TEST_MEMLOCK=2097152 LCTL_LIMITS="$lim" \
    LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" hf 'preflight' 2>&1); rc=$?
  [ -f "$lim" ] && [ "$rc" = 42 ] \
    && printf '%s' "$out" | grep -q 'A reboot is required' \
    && ! grep -q 'enable-linger' "$FAUXLOG"
}

# K-4 the «?» branch: an unreadable ulimit → a file + a WARN + exit 42 (conservatively)
scen_k4_unknown() {
  new_stack k4d; fresh_log
  local lim="$TMP/limits-k4d.conf" out rc
  rm -f "$lim"
  out=$(LCTL_FAUX_ULIMIT='?' LCTL_TEST_MEMLOCK=2097152 LCTL_LIMITS="$lim" \
    LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" hf 'preflight' 2>&1); rc=$?
  [ -f "$lim" ] && [ "$rc" = 42 ] \
    && printf '%s' "$out" | grep -q 'RE-LOGIN'
}

# K-2 the compose-rerender in use: a spoiled compose.yml on a deployed
#     stack is restored by a re-render at a profile change (§A-4 →
#     cmd_use)
scen_k2_rerender() {
  new_stack k2; fresh_log
  # the canon = flash, the start = qwen3.8-27b — the §A-4 absorption (the former use)
  hf 'set_models_dir flash; write_stack_files; write_env flash "$(profile_field flash 1)"' >/dev/null 2>&1 || return 1
  printf 'garbage: not-a-compose\n' > "$LCTL_TEST_STACK/compose.yml"
  local lim="$TMP/limits-k2.conf" out rc
  limits_bytes tester 1318060032 > "$lim"
  out=$(LCTL_LIMITS="$lim" LCTL_KFD="$TMP/kfd-node" LCTL_DRI="$TMP/dri-node" \
    LCTL_FAUX_LINGER=1 LCTL_TEST_PATH="$FAUX_FULL:$PATH" \
    hf 'cmd_start qwen3.8-27b --force' 2>&1); rc=$?
  grep -qF 'name: hipfire' "$LCTL_TEST_STACK/compose.yml" \
    && grep -qF 'LCTL_PROFILE=qwen3.8-27b' "$LCTL_TEST_STACK/.env" \
    && [ "$rc" = 0 ] && printf '%s' "$out" | grep -q 'SMOKE: OK'
}

# the marker inventory: the names in place, the per-location count right
check_markers() {
  local m
  for m in off-stop orphan-heal lock-reclaim pod-infra containers-conf preflight-pkgs gpu-gate gpu-groups gpu-limits bootstrap-guard uninstall-v2 health-path off-now memlock-gate compose-rerender render-converge no-recreate autostart-heal bench-version bench-gate bench-md5 bench-model bench-report bench-overwrite; do
    grep -rq "# fix:$m" "$ROOT/core" || { echo "the # fix:$m marker missing"; return 1; }
  done
  [ "$(grep -c '# fix:off-stop'    "$ROOT/core/autostart.sh")" = 1 ] || return 1
  [ "$(grep -c '# fix:orphan-heal' "$ROOT/core/autostart.sh")" = 2 ] || return 1
  [ "$(grep -c '# fix:lock-reclaim' "$ROOT/core/autostart.sh")" = 2 ] || return 1
  [ "$(grep -c '# fix:pod-infra'   "$ROOT/core/autostart.sh")" = 2 ] || return 1
  local s=0 f c
  for f in stack.sh stack_files.sh autostart.sh; do
    c=$(grep -c '# fix:containers-conf' "$ROOT/core/$f" 2>/dev/null) || c=0
    s=$((s + c))
  done
  [ "$s" = 1 ] || return 1   # only the export in core/stack.sh — the conf copies abolished
  [ "$(grep -c '# fix:preflight-pkgs' "$ROOT/core/stack.sh")" = 2 ] || return 1
  [ "$(grep -c '# fix:gpu-gate'       "$ROOT/core/stack.sh")" = 1 ] || return 1
  [ "$(grep -c '# fix:gpu-groups'     "$ROOT/core/stack.sh")" = 1 ] || return 1
  [ "$(grep -c '# fix:gpu-limits'     "$ROOT/core/stack.sh")" = 1 ] || return 1
  [ "$(grep -c '# fix:bootstrap-guard' "$ROOT/core/commands.sh")" = 2 ] || return 1
  [ "$(grep -c '# fix:uninstall-v2'    "$ROOT/core/commands.sh")" = 1 ] || return 1
  local h=0
  for f in health.sh commands.sh; do
    c=$(grep -c '# fix:health-path' "$ROOT/core/$f" 2>/dev/null) || c=0
    h=$((h + c))
  done
  [ "$h" = 2 ] || return 1   # a curl in wait_health + a curl in cmd_status
  [ "$(grep -c '# fix:off-now'        "$ROOT/core/autostart.sh")" = 1 ] || return 1
  [ "$(grep -c '# fix:memlock-gate'   "$ROOT/core/stack.sh")" = 7 ] || return 1
  [ "$(grep -c '# fix:compose-rerender' "$ROOT/core/commands.sh")" = 1 ] || return 1
  [ "$(grep -c '# fix:render-converge' "$ROOT/core/stack_files.sh")" = 1 ] || return 1
  [ "$(grep -c '# fix:render-converge' "$ROOT/core/commands.sh")"  = 1 ] || return 1
  [ "$(grep -c '# fix:no-recreate'      "$ROOT/core/commands.sh")" = 2 ] || return 1
  [ "$(grep -c '# fix:bench-version'   "$ROOT/core/bench.sh")" = 1 ] || return 1
  [ "$(grep -c '# fix:bench-gate'      "$ROOT/core/bench.sh")" = 1 ] || return 1
  [ "$(grep -c '# fix:bench-md5'       "$ROOT/core/bench.sh")" = 1 ] || return 1
  [ "$(grep -c '# fix:bench-model'     "$ROOT/core/bench.sh")" = 1 ] || return 1
  [ "$(grep -c '# fix:bench-report'    "$ROOT/core/bench.sh")" = 1 ] || return 1
  [ "$(grep -c '# fix:bench-overwrite' "$ROOT/core/bench.sh")" = 1 ] || return 1
}

# ── the mutation engine ─────────────────────────────────────────────────────
# A tree copy (lctl+core+engines) into $TMP, a sed removal of the lines
# with the marker (or an explicit sed expression for a unit mutant), a
# PER-FILE bash -n of the mutant (mutant_parses — the multi-file bug
# fix), the scenario must FAIL.
tree_sh_list() {  # tree_sh_list <dir> — all the tree's scripts (.sh + the lctl dispatcher), NUL-separated
  find "$1" -name .git -prune -o -type f \( -name '*.sh' -o -name lctl \) -print0
}
mutant_parses() {  # mutant_parses <dir> — rc 0 = EVERY .sh of the tree parses
  # (the known battery bug: `bash -n a.sh b.sh` validated only the first file)
  local f
  while IFS= read -r -d '' f; do bash -n "$f" 2>/dev/null || return 1; done < <(tree_sh_list "$1")
  return 0
}
mutant_marker() {  # mutant_marker <name> <marker> → the mutant path | '' (no marker found)
  local dst="$TMP/mut-$1"
  rm -rf "$dst"; mkdir -p "$dst"
  cp -a "$ROOT/lctl" "$ROOT/core" "$ROOT/engines" "$dst/" || { echo ''; return; }
  grep -rq "# fix:$2" "$dst/core" || { echo ''; return; }
  find "$dst/core" -name '*.sh' -exec sed -i "/# fix:$2/d" {} +
  echo "$dst"
}
mutant_sed() {  # mutant_sed <name> <file-from-ROOT> <sed-expr> → the path | '' (no target)
  local dst="$TMP/mut-$1" rel="$2"
  rm -rf "$dst"; mkdir -p "$dst"
  cp -a "$ROOT/lctl" "$ROOT/core" "$ROOT/engines" "$dst/" || { echo ''; return; }
  [ -f "$ROOT/$rel" ] || { echo ''; return; }
  sed -i "$3" "$dst/$rel"
  echo "$dst"
}
check_mutation() {  # check_mutation <label> <path|''> <scenario…>
  local label="$1" dst="$2"; shift 2
  if [ -z "$dst" ]; then bad "mutation $label: no marker found (a marker drift)"; return; fi
  if ! mutant_parses "$dst"; then
    bad "mutation $label: the mutant does not parse"; return
  fi
  local prev="${LCTL_TREE:-$ROOT}"; LCTL_TREE="$dst"   # $ROOT is equivalent to unset for hf
  if "$@"; then bad "mutation $label: the scenario passed on the mutant — the protection does not hold"; else ok "mutation $label: the scenario fell — the protection holds"; fi
  LCTL_TREE="$prev"
}

# a negative test of the bash -n fix (mandatory, task 1.1 §6): a tree with
# a syntax error in a NON-first file must be caught by the mutant_parses
# guard (the former multi-file call gave rc 0).
scen_bashn_second() {
  local dst="$TMP/syn2" first f
  rm -rf "$dst"; mkdir -p "$dst"
  cp -a "$ROOT/lctl" "$ROOT/core" "$ROOT/engines" "$dst/" || return 1
  printf 'then\n' >> "$dst/engines/hipfire/adapter.sh"   # an unpaired then — an honest syntax error
  first=$(find "$dst" -type f \( -name '*.sh' -o -name lctl \) -print | sort | head -1)
  [ "$first" = "$dst/engines/hipfire/adapter.sh" ] && { echo "the negative test degenerated: the broken file turned out to be the first"; return 1; }
  mutant_parses "$ROOT" || return 1        # the healthy tree parses whole
  ! mutant_parses "$dst"                   # a non-first file's breakage is visible to the guard
}

# ═════════════════════════════════════════════════════════════════════════════
echo "== 0. the AGENTS four: bash -n PER-FILE / py_compile / the usage rc=1 / status --json on a bogus port"
n_sh=0 syn_err=0
while IFS= read -r -d '' f; do
  n_sh=$((n_sh + 1))
  if ! bash -n "$f" 2>"$TMP/syn.err"; then syn_err=1; bad "bash -n $f: $(cat "$TMP/syn.err")"; fi
done < <(tree_sh_list "$ROOT")
[ "$syn_err" = 0 ] && ok "bash -n per-file: all the tree's scripts ($n_sh files; the battery's multi-file bug fixed)"
py_err=0
while IFS= read -r -d '' f; do
  if ! PYTHONPYCACHEPREFIX="$TMP/pycache" python3 -m py_compile "$f" 2>"$TMP/py.err"; then
    py_err=1; bad "py_compile $f: $(tail -1 "$TMP/py.err")"
  fi
done < <(find "$ROOT"/core "$ROOT"/engines -type f -name '*.py' -print0)
[ "$py_err" = 0 ] && ok "python3 -m py_compile {core,engines}/*/py/*.py (per-file, incl. the watch frame)"
out=$(bash "$ROOT/lctl" 2>&1); rc=$?
if [ "$rc" = 1 ] && [ -n "$out" ]; then ok "the bare call: the usage printed, rc=1"; else bad "the bare call: rc=$rc (1 + the usage needed)"; fi
out=$(HOME="$TMP/home" LCTL_ENGINE=hipfire LCTL_PORT=1 bash "$ROOT/lctl" status --json 2>&1); rc=$?
if [ -n "$out" ] && ! printf '%s' "$out" | grep -qiE 'traceback|internal error|syntax error'; then
  ok "status --json on a bogus port: a correct refusal, no crash (rc=$rc)"
else
  bad "status --json on a bogus port: a suspicious output (rc=$rc)"; printf '%s\n' "$out" | tail -3
fi

echo "== 1. the # fix:<name> marker inventory (the drift protection)"
if check_markers; then ok "23 marker names in place, the per-location counts correct (containers-conf: 1 — the export in core/stack.sh; health-path: 2 — wait_health+cmd_status; memlock-gate: 7; render-converge: stack_files+commands 1 each; no-recreate: commands ×2; the bench six: 1 each in core/bench.sh)"; else bad "the marker inventory: $(check_markers 2>&1)"; fi

echo "== 2. F1 off: an explicit podman stop of the main container"
if scen_f1_fail; then ok "F1: a compose stop rc 1 → podman stop hipfire_hipfire_1 called, the off reached \"OFF\" rc 0"; else bad "F1 positive (a compose stop fail)"; fi
if scen_f1_happy; then ok "F1: a happy compose stop rc 0 → podman stop also called (harmless)"; else bad "F1 positive (happy)"; fi

echo "== 3. F2 the storage orphan: self-heal + a retry up"
if scen_f2_locked; then ok "F2: hf_up_locked — the orphan removed (delete-container ID), exactly 2 ups, rc 0"; else bad "F2 positive (hf_up_locked)"; fi
if scen_f2_devsafe; then ok "F2: hf_up_devsafe — the orphan removed, exactly 2 ups, rc 0"; else bad "F2 positive (hf_up_devsafe)"; fi
if scen_up_happy; then ok "F2: a happy up without anomalies — exactly 1 up, rc 0, the heal not called"; else bad "F2 positive (a happy up)"; fi
if scen_f2_cap; then ok "F2: the HEAL_MAX=1 cap — the second heal did NOT happen (1 delete, 2 ups, rc≠0)"; else bad "F2 cap"; fi
if scen_f2_nobin; then ok "F2: containers-storage missing — a WARN with the manual command, delete NOT called"; else bad "F2 variant B (no binary)"; fi
if scen_f2_guard; then ok "F2: the ID is seen by libpod — \"not an orphan\", delete NOT called"; else bad "F2 guard (libpod sees the ID)"; fi

echo "== 4. F3 the lock: reclaiming stuck holders (real flock/fuser/ps)"
if scen_f3_stale; then ok "F3: the stale holder killed (kill -9), the up passed, no \"skip\""; else bad "F3 positive (stale)"; fi
if scen_f3_fresh; then ok "F3: the fresh holder not touched — \"up already in progress — skipping\", the up not called"; else bad "F3 positive (fresh)"; fi
if scen_f3_nofuser; then ok "F3: no fuser in PATH — a silent degradation to the old skip"; else bad "F3 positive (no fuser)"; fi

echo "== 5. F4 the pod: an empty INFRA ID → a recreation before the up"
if scen_f4_empty; then ok "F4: a pod rm -f pod_hipfire BEFORE the compose up, the up passed rc 0"; else bad "F4 positive (an empty INFRA)"; fi
if scen_f4_full; then ok "F4: the INFRA ID non-empty — no rm, the up passed"; else bad "F4 positive (a healthy pod)"; fi
if scen_f4_absent; then ok "F4: no pod (an inspect rc 1) — a no-op, the up passed"; else bad "F4 positive (the pod absent)"; fi

echo "== 6. F5 CONTAINERS_CONF: the delivery + the compose() env contract"
if scen_f5_deliver; then ok "F5: cmd_autostart rendered the units with an Environment at core/tpl-conf and LCTL_ENGINE"; else bad "F5 positive (cmd_autostart)"; fi
if scen_f5_env; then ok "F5: compose() — the env set with the file, UNSET without it"; else bad "F5 positive (the env contract)"; fi

echo "== 7. preflight: the apt five + the GPU prep (the gate/the groups/limits.d)"
if scen_p_a; then ok "P-A: pkgs-missing — the apt five in one list (5 names), an update before the install, rc 0"; else bad "P-A positive (the apt five)"; fi
if scen_p_b; then ok "P-B: pkgs-present — apt-get 0 times in the journal, rc 0"; else bad "P-B positive (everything in place — apt not called)"; fi
if scen_p_c; then ok "P-C: a non-GPU — an info skip + a die, zero mutations"; else bad "P-C positive (the gate)"; fi
if scen_p_d; then ok "P-D: fresh groups — usermod render,video, \"after a re-login\", rc 42"; else bad "P-D positive (the groups)"; fi
if scen_p_e; then ok "P-E: no limits file — created, the bytes == the render, rc 0, linger called"; else bad "P-E positive (the limits write)"; fi
if scen_p_f; then ok "P-F: the limits idempotent — equal → install 0 times; foreign → rewritten"; else bad "P-F positive (the cmp idempotence)"; fi
if scen_p_g; then ok "P-G: a low session memlock (a real ulimit) — rc 42, a warn \"reboot\", the file written"; else bad "P-G positive (a low ulimit)"; fi
if scen_p_h; then ok "P-H: a full no-op — rc 0, no apt/usermod/install/linger in the journal"; else bad "P-H positive (a happy no-op)"; fi

echo "== 8. the mutations: cutting by the markers on a COPY of the tree → the scenario falls (the mutant's bash -n PER-FILE)"
check_mutation "off-stop" "$(mutant_marker off-stop off-stop)" scen_f1_fail
d=$(mutant_marker orphan-heal orphan-heal)
if [ -n "$d" ]; then
  check_mutation "orphan-heal" "$d" scen_f2_locked
  check_mutation "orphan-heal(devsafe)" "$d" scen_f2_devsafe
else
  bad "mutation orphan-heal: no marker found (a marker drift)"
fi
check_mutation "lock-reclaim" "$(mutant_marker lock-reclaim lock-reclaim)" scen_f3_stale
check_mutation "pod-infra" "$(mutant_marker pod-infra pod-infra)" scen_f4_empty
check_mutation "containers-conf" "$(mutant_marker containers-conf containers-conf)" scen_f5_env
if grep -q 'Environment=CONTAINERS_CONF' "$ROOT/core/tpl/systemd/lctl-compose.service.tpl"; then
  check_mutation "containers-conf-unit" "$(mutant_sed containers-conf-unit core/tpl/systemd/lctl-compose.service.tpl '/Environment=CONTAINERS_CONF/d')" scen_f5_deliver
else
  bad "mutation containers-conf-unit: no Environment line in the tpl (a drift)"
fi
check_mutation "preflight-pkgs" "$(mutant_marker preflight-pkgs preflight-pkgs)" scen_p_a
check_mutation "gpu-gate" "$(mutant_marker gpu-gate gpu-gate)" scen_p_c
check_mutation "gpu-groups" "$(mutant_marker gpu-groups gpu-groups)" scen_p_d
check_mutation "gpu-limits" "$(mutant_marker gpu-limits gpu-limits)" scen_p_e
check_mutation "health-path" "$(mutant_marker health-path health-path)" scen_k1_health_default
check_mutation "off-now" "$(mutant_marker off-now off-now)" scen_k3_off_now
check_mutation "memlock-gate" "$(mutant_marker memlock-gate memlock-gate)" scen_k4_below
check_mutation "compose-rerender" "$(mutant_marker compose-rerender compose-rerender)" scen_k2_rerender
check_mutation "render-converge" "$(mutant_marker render-converge render-converge)" scen_s2a_render_converge
check_mutation "no-recreate"     "$(mutant_marker no-recreate no-recreate)"     scen_s2b_no_recreate
check_mutation "stub-gate"       "$(mutant_marker stub-gate stub-gate)"         scen_n13_stub_gate
check_mutation "autostart-heal"  "$(mutant_marker autostart-heal autostart-heal)" scen_s2_autostart_heal
check_mutation "in-pod" "$(mutant_sed in-pod engines/gufo/adapter.sh '/# fix:in-pod/d')" scen_g19_inpod
# the glimmer extension mutations (the pull-phase delivery of a profile's
#     source extension): the core's hook call cut (the module is never
#     delivered), the stamp never written (a rebuild on every start), the
#     store fact ignored (a gone module is never rebuilt), a failed build
#     not fatal (a start without the module)
check_mutation "ext-hook"  "$(mutant_sed ext-hook  core/models.sh            's/then engine_pull_extras "\$prof"/then true/')" scen_g_extensions
check_mutation "ext-stamp" "$(mutant_sed ext-stamp engines/gufo/extensions.sh '/gufo_canon_set "GUFO_EXT_/d')" scen_g_extensions
check_mutation "ext-store" "$(mutant_sed ext-store engines/gufo/extensions.sh 's/ && \[ -d "$dir\/$name" \]//')" scen_g_extensions
check_mutation "ext-die"   "$(mutant_sed ext-die   engines/gufo/extensions.sh 's/die "extension \$name: the module build failed/warn "extension $name: the module build failed/')" scen_g_extensions
# the W2 mutation: a cut of the hipfire panel's health-parser json.loads
#     (the marker in a py — the marker Inventory does not count it: it is
#     over core/) → the panel's selfcheck fails
if grep -q '# fix:w2-health-parse' "$ROOT/engines/hipfire/py/watch_tui.py"; then
  check_mutation "w2-health-parse" "$(mutant_sed w2-health-parse engines/hipfire/py/watch_tui.py '/# fix:w2-health-parse/d')" scen_w2_panel
else
  bad "mutation w2-health-parse: no marker in watch_tui.py (a drift)"
fi
# the W3 mutation: a cut of the REAL ` | ` load-summary format regexps
 #     (the "Route: no data" defect) → the summary pins of the
#     selfcheck/scenario fail
if grep -q '# fix:w3-summary-parse' "$ROOT/engines/hipfire/py/watch_tui.py"; then
  check_mutation "w3-summary-parse" "$(mutant_sed w3-summary-parse engines/hipfire/py/watch_tui.py '/# fix:w3-summary-parse/d')" scen_w2_panel
else
  bad "mutation w3-summary-parse: no marker in watch_tui.py (a drift)"
fi
# the W3.2 mutations (the §5 layout): a cut of the draft_positions
#     aggregate (accepted %) — the aggregate's selfcheck pins fail; a cut
#     of uptime_from_log (the gufo uptime from the first -t stamp) — the
 #     uptime/avg pins of the selfcheck fail
if grep -q '# fix:w32-draft-agg' "$ROOT/engines/hipfire/py/watch_tui.py"; then
  check_mutation "w32-draft-agg" "$(mutant_sed w32-draft-agg engines/hipfire/py/watch_tui.py '/# fix:w32-draft-agg/d')" scen_w2_panel
else
  bad "mutation w32-draft-agg: no marker in watch_tui.py (a drift)"
fi
if grep -q '# fix:watch-canon-switch' "$ROOT/core/py/watch/watch_frame.py"; then
  check_mutation "watch-canon-switch" "$(mutant_sed watch-canon-switch core/py/watch/watch_frame.py '/if self.canon_engine_changed():/,+2d')" scen_w0_canon_switch
else
  bad "mutation watch-canon-switch: no marker in watch_frame.py (a drift)"
fi
# the A mutation: a cut of the canon_catalog call (the canon-ID not
#     written into the hipfire local catalog's models.toml) → the catalog
#     pins in A-apply_profile fail
if grep -q '# fix:canon-alias' "$ROOT/engines/hipfire/engine.sh"; then
  check_mutation "canon-alias" "$(mutant_sed canon-alias engines/hipfire/engine.sh '/# fix:canon-alias/d')" scen_a_apply_profile
else
  bad "mutation canon-alias: no marker in engine.sh (a drift)"
fi
if grep -q '# fix:w42-smoke-core' "$ROOT/core/commands.sh"; then
  check_mutation "w42-smoke-core" "$(mutant_marker w42-smoke-core w42-smoke-core)" scen_a_smoke
else
  bad "mutation w42-smoke-core: no marker in core/commands.sh (a drift)"
fi
if grep -q '# fix:w43-smoke-vision' "$ROOT/core/commands.sh"; then
  check_mutation "w43-smoke-vision" "$(mutant_marker w43-smoke-vision w43-smoke-vision)" scen_a_smoke_novision
else
  bad "mutation w43-smoke-vision: no marker in core/commands.sh (a drift)"
fi
# the W mutation: a cut of the lanes override (compose_scheme ignores
#     summary.lanes — «1 ×» instead of the real fn-lanes parallelism) →
#     the selfcheck lanes case fails
if grep -q '# fix:w40-lanes' "$ROOT/engines/hipfire/py/watch_tui.py"; then
  check_mutation "w40-lanes" "$(mutant_sed w40-lanes engines/hipfire/py/watch_tui.py '/# fix:w40-lanes/d')" scen_w2_panel
else
  bad "mutation w40-lanes: no marker in watch_tui.py (a drift)"
fi
if grep -q '# fix:w32-uptime' "$ROOT/engines/gufo/py/watch_engine.py"; then
  check_mutation "w32-uptime" "$(mutant_sed w32-uptime engines/gufo/py/watch_engine.py '/# fix:w32-uptime/d')" scen_w1_selfcheck
else
  bad "mutation w32-uptime: no marker in watch_engine.py (a drift)"
fi
# the W3.2.1 mutation (p.5): a cut of the cache budgets' env seam (the
#     cache_dir from LCTL_WATCH_HIPFIRE_CACHE_DIR) → collect dead → the
 #     the env-stub scenario "12 GiB (budget) / a used scan" fails
if grep -q '# fix:w321-cache-env' "$ROOT/engines/hipfire/py/watch_tui.py"; then
  check_mutation "w321-cache-env" "$(mutant_sed w321-cache-env engines/hipfire/py/watch_tui.py '/# fix:w321-cache-env/d')" scen_w2_cache_env
else
  bad "mutation w321-cache-env: no marker in watch_tui.py (a drift)"
fi
# the W3.3 mutations (the methodologies revision, dashboard-layout §5 v2):
#     SessionBase (the active window's base not pinned → all the session
#     rows «—»), hold (the W3.2.2/3/4 consolidation: a cut of the hold
 #     patches → a quiet tick melts), done (gen-last not parsed from the
#     log), slot-branch (the multi_slot «—» removed), gufo-window (the
 #     session ratio-of-sums cut), the K_LAT pairs (the hipfire gen-avg
#     degrades — a NameError, the protection is not silent)
if grep -q '# fix:w33-session-base' "$ROOT/core/py/watch/watch_frame.py"; then
  check_mutation "w33-session-base" "$(mutant_sed w33-session-base core/py/watch/watch_frame.py '/# fix:w33-session-base/d')" scen_w2_panel
else
  bad "mutation w33-session-base: no marker in watch_frame.py (a drift)"
fi
if grep -q '# fix:w33-hold' "$ROOT/engines/gufo/py/watch.py"; then
  check_mutation "w33-hold-gufo" "$(mutant_sed w33-hold-gufo engines/gufo/py/watch.py '/# fix:w33-hold/d')" scen_w1_selfcheck
else
  bad "mutation w33-hold-gufo: no marker in watch.py (a drift)"
fi
if grep -q '# fix:w33-hold' "$ROOT/engines/hipfire/py/watch_tui.py"; then
  check_mutation "w33-hold-hipfire" "$(mutant_sed w33-hold-hipfire engines/hipfire/py/watch_tui.py '/# fix:w33-hold/d')" scen_w2_panel
else
  bad "mutation w33-hold-hipfire: no marker in watch_tui.py (a drift)"
fi
if grep -q '# fix:w33-done-parse' "$ROOT/engines/hipfire/py/watch_tui.py"; then
  check_mutation "w33-done-parse" "$(mutant_sed w33-done-parse engines/hipfire/py/watch_tui.py '/# fix:w33-done-parse/d')" scen_w2_panel
else
  bad "mutation w33-done-parse: no marker in watch_tui.py (a drift)"
fi
if grep -q '# fix:w33-slot-branch' "$ROOT/engines/hipfire/py/watch_tui.py"; then
  check_mutation "w33-slot-branch" "$(mutant_sed w33-slot-branch engines/hipfire/py/watch_tui.py '/# fix:w33-slot-branch/d')" scen_w2_panel
else
  bad "mutation w33-slot-branch: no marker in watch_tui.py (a drift)"
fi
if grep -q '# fix:w33-gufo-window' "$ROOT/engines/gufo/py/watch_engine.py"; then
  check_mutation "w33-gufo-window" "$(mutant_sed w33-gufo-window engines/gufo/py/watch_engine.py '/# fix:w33-gufo-window/d')" scen_w1_selfcheck
else
  bad "mutation w33-gufo-window: no marker in watch_engine.py (a drift)"
fi
if grep -q '# fix:w33-lat-keys' "$ROOT/engines/hipfire/py/watch_tui.py"; then
  check_mutation "w33-lat-keys" "$(mutant_sed w33-lat-keys engines/hipfire/py/watch_tui.py '/# fix:w33-lat-keys/d')" scen_w2_panel
else
  bad "mutation w33-lat-keys: no marker in watch_tui.py (a drift)"
fi

echo "== 9. the .data/<engine>/ layout + the §A start/stop automat: N1–N7, the e2e dispatcher, the switch, the port conflict, env-model"
if scen_n1_bootstrap; then ok "N1: the first start's bootstrap — the pipeline, the units AFTER the smoke/check_route (R1), the marker taken, the .env LCTL_*/.data paths/units/symlink/status line"; else bad "N1 bootstrap-happy"; fi
if scen_n2_idempotent; then ok "N2: a repeated start on a deployed stack — no pipeline (no apt/usermod/sudo-install and podman run), the units+up"; else bad "N2 bootstrap-idempotent"; fi
if scen_n3_guard; then ok "N3: the cmd_start guard on a deployed stack — --port/--bind and --no-autostart → a die with a hint, zero actions"; else bad "N3 start mutators guard"; fi
if scen_n4_prepopulated; then ok "N4: a bootstrap with a ready .data/hipfire/models (the migration mechanics) — the .data mounted, the files intact, the image pull skipped"; else bad "N4 ready models"; fi
if scen_n5_uninstall; then ok "N5: the uninstall v2 — the units/linger/limits/down removed; the clone and .data/hipfire intact; without a purge — no rmi and no model rm"; else bad "N5 uninstall-v2"; fi
if scen_n6_purge; then ok "N6: uninstall --purge-models --purge-image — .data/hipfire/models deleted, the profiles intact, rmi called"; else bad "N6 purge flags"; fi
if scen_n7_layout_statics; then ok "N7: the layout statics (.gitignore/the .data globals/the engine_load lock in .data/the tpl-conf/the watchdog in logs/no sync_tree) + a run from a clone subdirectory"; else bad "N7 statics+subdirectory"; fi
if scen_n10_e2e_dispatcher; then ok "N10: a faux end-to-end via the real dispatcher — start hipfire qwen3.8-27b: the positional arguments, the pipeline, the units last, the .env canon"; else bad "N10 e2e dispatcher"; fi
if scen_n11_switch; then ok "N11: the §A-1 switch — a start with another one active = an honest off stub (its container) BEFORE the first up, the canon rewritten to hipfire"; else bad "N11 switch"; fi
if scen_n11b_gate_first; then ok "N11b: the target validation BEFORE the §A-1 off (fix:gate-before-off) — an unknown profile with the stub active refuses without off-ing (no podman stop, the stub canon intact)"; else bad "N11b gate-first"; fi
if scen_n12_port_conflict; then ok "N12: a foreign listener on the port → the start's bootstrap phase dies with a hint before the first up; a free port — the pipeline goes"; else bad "N12 port conflict"; fi
if scen_n13_stub_gate; then ok "N13: the stub profiles (fix:stub-gate) — start/use/pull of qwen4-35b/inkling2-mini/glimmer refuse with the adapter's reason BEFORE any action (--force does not bypass), doctor/models show the STUB marker"; else bad "N13 stub gate"; fi
if scen_n13_env_model; then ok "N13: env-model (fix:env-model) — the write_env hipfire flash: HIPFIRE_MODEL in .env == LCTL_MODEL == the profile's registry model (not the compose default)"; else bad "N13 env-model"; fi

echo "== 10. the layout mutations + the negative test of the bash -n fix"
check_mutation "bootstrap-guard" "$(mutant_marker bootstrap-guard bootstrap-guard)" scen_n3_guard
check_mutation "uninstall-v2" "$(mutant_marker uninstall-v2 uninstall-v2)" scen_n6_purge
check_mutation "uninstall-v1-clone-rm" "$(mutant_sed uninstall-rm core/commands.sh 's/^  cmd_off || true$/&\n  rm -rf "${STACK_DIR:?}"/')" scen_n5_uninstall
if grep -q '^HIPFIRE_MODEL=' "$ROOT/engines/hipfire/tpl/env/env.tpl"; then
  check_mutation "env-model" "$(mutant_sed env-model engines/hipfire/tpl/env/env.tpl '/^HIPFIRE_MODEL=/d')" scen_n13_env_model
else
  bad "mutation env-model: no HIPFIRE_MODEL line in env.tpl (a drift)"
fi
if scen_bashn_second; then ok "the bash -n negative: a SECOND file's breakage caught by the mutant_parses guard (the legacy skipped it, rc 0)"; else bad "the bash -n negative (the syntax error not in the first file)"; fi

echo "== 11. the 1.2 §A automat: the use absorption / a no-op / stop / pull / the verb aliases"
if scen_s1_use_absorbed; then ok "S1: a start with another profile = the §A-4 use absorption — the canon rewritten, a cfgset, a recreate, the units last, the status line"; else bad "S1 use absorption"; fi
if scen_s2_start_noop; then ok "S2: a start no-op — canon==profile, running, the render matches → \"already running — render matches\", zero compose/systemctl, the files md5-identical before/after"; else bad "S2 start no-op"; fi
if scen_s2_autostart_heal; then ok "S2-heal: the autostart heal — running + a STOP_MARKER (a manual start after a stop) → cmd_start finishes the autostart (a systemctl enable in the journal, \"autostart ON\") and answers \"already running\", without an up"; else bad "S2-heal autostart-heal"; fi
if scen_s2a_render_converge; then ok "S2a: the render convergence (stage 8) — running + a diff (.env/compose.local.yml) → a WARN \"render changed\", the files == a fresh render (a cmp with an independent buffer), an apply_profile + a force-recreate (exactly 1, no ordinary up), HEALTHY, the units last, \"active:\""; else bad "S2a render-converge"; fi
if scen_s2b_no_recreate; then ok "S2b: --no-recreate — the canonical bytes written, a recreate NOT called (0 ups, 0 cfgsets, 0 units), a WARN with \"stop && start\" and the honest reason (an env drift), a repeated start without the flag → \"render matches\" (the flag gap), the flag on a deployed stack does NOT die"; else bad "S2b no-recreate"; fi
if scen_s2c_cold_diff; then ok "S2c: a cold one + a diff — a WARN \"the stack will come up with the new render\", the .env rewritten (the garbage gone), exactly 1 ordinary up (without a force-recreate), HEALTHY"; else bad "S2c cold-diff"; fi
if scen_s3_stop_empty; then ok "S3: a stop on an empty machine — \"not running\", rc 0, zero actions"; else bad "S3 stop empty"; fi
if scen_s4_stop_active; then ok "S4: a stop of the active one — an honest off by its adapter (a podman stop + linger off + the units)"; else bad "S4 stop of the active"; fi
if scen_s5_pull_prefetch; then ok "S5: a pull prefetch — the set in place WITHOUT a .env/units/start (0 ups)"; else bad "S5 pull prefetch"; fi
if scen_s5b_pull_dispatcher; then ok "S5b: a pull via the dispatcher — the positional <engine> <profile>, a prefetch without a .env/units (the round-2 regression)"; else bad "S5b pull dispatcher"; fi
if scen_s6_verb_aliases; then ok "S6: the transitional verb aliases — on/install|use|switch → cmd_start, off --engine → engine_off_foreign, stop → cmd_stop"; else bad "S6 verb aliases"; fi
if scen_s7_own_canon_survives; then ok "S7: foreign units with the own canon — the foreign off by the units; a custom port/bind set legitimately (the PORT/BIND globals → write_env) and surviving a start as the canonical render WITHOUT a false recreate (no WARN), the §A-3 ensure: 1 up, \"active:\" with 0.0.9:11444 (stage 8)"; else bad "S7 the own canon survives the start"; fi

echo "== 12. the K wave (task 3.1 §2): health-path / off-now / memlock-gate / compose-rerender"
if scen_k1_health_default; then ok "K-1: the wait_health hipfire curls the DEFAULT /health (the HEALTH_PATH mirror; the gufo override — an adapter test)"; else bad "K-1 the default health path"; fi
if scen_k3_off_now; then ok "K-3: cmd_off → systemctl --user disable --now (the unit+timer go out immediately, mirror 95bf4e4)"; else bad "K-3 off-now"; fi
if scen_k4_enough; then ok "K-4: the memlock exactly at the 8388608 threshold → a file + a WARN \"enough\", rc 0, the linger reached"; else bad "K-4 enough"; fi
if scen_k4_unlimited; then ok "K-4: a memlock unlimited → a PASS without a WARN, rc 0"; else bad "K-4 unlimited"; fi
if scen_k4_below; then ok "K-4: the session below the threshold (4194304 < 8388608; the old gate compared against MEMLOCK and would have passed) → a file + a WARN \"reboot\" + rc 42"; else bad "K-4 below the threshold"; fi
if scen_k4_unknown; then ok "K-4: the memlock unreadable (\"?\") → a file + a WARN \"RE-LOGIN\" + rc 42"; else bad "K-4 unreadable"; fi
if scen_k2_rerender; then ok "K-2: use — a corrupted compose.yml restored by an engine_write_compose re-render before the compose up"; else bad "K-2 compose-rerender"; fi

# ── 2.2 the render_tpl die cosmetics (sub-stage 2.2): an unexpanded
#     placeholder → die prints the TEMPLATE PATH (after the shift 2 the
#     positional $1 is the first KV pair, the path saved into tpl_path
#     before the shift). One ok: the positive + the «tpl_path= cut (die
#     back onto $1)» mutation inside — the 2.2 contract: the counter
#     133→134.
scen_render_die_tplpath() {
  local out rc dst prev="${LCTL_TREE:-$ROOT}"
  new_stack die22
  printf 'canon: __RENDER_DIE__ tail\n' > "$LCTL_TEST_STACK/broken.tpl"
  out=$(hf 'render_tpl "$STACK_DIR/broken.tpl" "$STACK_DIR/out.yml" MODELS_DIR=models STATE_DIR=prof' 2>&1); rc=$?
  [ "$rc" != 0 ] || return 1                                  # a die → the process exited
  printf '%s' "$out" | grep -q 'unexpanded placeholders' || return 1
  printf '%s' "$out" | grep -q 'broken\.tpl' || return 1      # the template file name in the message
  ! printf '%s' "$out" | grep -qE '[A-Z0-9_]+=' || return 1   # no KV pair leaked after the shift
  # the mutation: a cut of tpl_path="$1" + die back onto $1 (the old bug)
#     → the message must degrade to the KV pair → the scenario on the
#     mutant must fail
  dst=$(mutant_sed tpl-path core/stack_files.sh 's/tpl_path="\$1"; //; s/in template \$tpl_path/in template $1/')
  [ -n "$dst" ] || return 1
  mutant_parses "$dst" || return 1
  LCTL_TREE="$dst"
  out=$(hf 'render_tpl "$STACK_DIR/broken.tpl" "$STACK_DIR/out.yml" MODELS_DIR=models STATE_DIR=prof' 2>&1); rc=$?
  LCTL_TREE="$prev"
  [ "$rc" != 0 ] || return 1
  printf '%s' "$out" | grep -qE 'MODELS_DIR=models' || return 1   # the old bug reproduced by the mutant
}

echo "== 12a. 2.2 the render_tpl die cosmetics: the template path in the die (a positive + a mutation — one ok, the counter 133→134)"
if scen_render_die_tplpath; then ok "2.2: a die at an unexpanded __KEY__ prints broken.tpl (not a KV pair); the mutation \"the tpl_path= cut\" — the scenario fell"; else bad "2.2 the template die path"; fi

echo "== 13. W0 the watch frame (the core): the cmd_watch guards + the frame selfcheck + the R6 statics"
if scen_w0_cmd_watch; then ok "W0: cmd_watch — a broken --interval/argument → a die; the W2 exec branch (TICKS=1 — one tick): faux /health+/stats+/metrics on :11435 → [engine] plain rc 0; the LCTL_WATCH_ENGINE env seam (a core grep + Watch.engine=engine-x); a long log line does not drop the plain; the router+the guards in place"; else bad "W0 the cmd_watch guards"; fi
if scen_w0_selfcheck; then ok "W0: the frame selfcheck 94/94 — the glyphs/the colors/the \"-\" invariant (all the fmt*, incl. fmt_uptime/fmt_int_sep/fmt_pct \"58.0 %\"), the status bar with the engine name, log_clip + log_lines_fit (D3), the D5 constants (an indent of 1 before the bullet), dir_size_bytes, the v2 'Engine' scheme (the flat §1 rows) + 'Metrics' (7 §1 rows), the hardware (the CPU first)/the speed (the 'Speed' title), the wire primitives (parse_metrics/Deltas/sparkline/TZ + podman-RFC3339), the LogStreamer with -t, the header \"engine · ip:port · model\" as the addr segment (W3.2.2, primary_ip + the LCTL_WATCH_IP seam)"; else bad "W0 the frame selfcheck"; fi
if scen_w0_r6_watch; then ok "W0: the R6 statics W3 — the gufo|hipfire grep over core/py/watch/ empty (the frame↔adapter boundary)"; else bad "W0 the frame R6 statics"; fi
if scen_core_r6_static; then ok "Core-R6: the gufo|hipfire|halogen grep over lctl + core/*.sh + smoke_resp/systemd/containers.tpl empty (the engine names — only engines/<name>/)"; else bad "Core-R6 the core statics"; fi

# ── the B wave (task 7.1): bench — the router/gates/e2e+rewrite/md5 gate/deadline/ ─
#    the golden snapshot/R6 hygiene. The faux server — $FAUX_BENCH (a curl
#    with usage+timings, the POST bodies → $LCTL_FAUX_BENCH_BODY); the
#    stack — write_env qwen3.8-27b (the LCTL_* canon); the report under the fake
#    stack $LCTL_TEST_STACK/bench/reports/.

# B the router: the usage line/case list/arm/source in place; on a clean
 #     clone the real dispatcher → rc!=0 with a clear "engine not resolved
#     … lctl start"
scen_b_router_usage() {
  sed -n '/^# === USAGE-BEGIN ===$/,/^# === USAGE-END ===$/p' "$ROOT/lctl" | grep -q 'bench' || return 1
  grep -qF '|watch|bench) ;;' "$ROOT/lctl" || return 1
  grep -qE 'bench\)\s+cmd_bench "\$@" ;;' "$ROOT/lctl" || return 1
  grep -qF 'source "$CORE_DIR/bench.sh"' "$ROOT/lctl" || return 1
  new_stack b0r; rm -rf "$TMP/home"; mkdir -p "$TMP/home"
  local out rc
  out=$(env PATH="$FAUX_FULL:$PATH" HOME="$TMP/home" USER=tester \
    LCTL_DIR="$LCTL_TEST_STACK" \
    LCTL_FAUX_LOG="$FAUXLOG" LCTL_FAUX_CNT="$FAUXCNT" LCTL_FAUX_ORPHAN_ID="$ORPHAN_ID" LCTL_FAUX_TMP="$TMP" \
    bash "$ROOT/lctl" bench 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'engine not resolved'
}

# B the flags: --runs (a non-number/0/21), --parallel (9/a non-number),
#     an unknown flag → a die with a clear text; --help → rc 0 + usage
scen_b_flags() {
  new_stack b0f
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  local out rc
  out=$(hf 'cmd_bench --runs abc' 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'an integer 1–20' || return 1
  out=$(hf 'cmd_bench --runs 0' 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'an integer 1–20' || return 1
  out=$(hf 'cmd_bench --runs 21' 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'an integer 1–20' || return 1
  out=$(hf 'cmd_bench --parallel 9' 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'integers 1..8' || return 1
  out=$(hf 'cmd_bench --parallel 2,x' 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'integers 1..8' || return 1
  out=$(hf 'cmd_bench --wat' 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'unknown bench flag' || return 1
  out=$(hf 'cmd_bench --help' 2>&1); rc=$?
  [ "$rc" = 0 ] && printf '%s' "$out" | grep -q 'usage: lctl bench' || return 1
  return 0
}

 # B the gates: no .env → die "stack not installed"; a health failure (a
#     curl rc 7) → die "stack not up" and ZERO generation requests;
#     loading_model → die "the model is still loading" (a gate WITHOUT
#     waiting — lctl start/up's business)
scen_b_gate_noenv() {
  new_stack b1noenv
  local out rc
  out=$(LCTL_TEST_PATH="$FAUX_BENCH:$PATH" hf 'cmd_bench --runs 1' 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q "stack not installed — run 'lctl start' first"
}

scen_b_gate_dead() {
  new_stack b1dead; fresh_log
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  local out rc
  out=$(LCTL_FAUX_BENCH_HEALTHFAIL=1 LCTL_TEST_PATH="$FAUX_BENCH:$PATH" hf 'cmd_bench --runs 1' 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'stack not up' || return 1
  ! grep -q 'chat/completions' "$FAUXLOG"   # zero generation requests — the bench did not start
}

scen_b_gate_loading() {
  new_stack b1load
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  printf '{"status":"ok","model":"qwen3.8:27b-mq4-xts","loading_model":"draft"}' > "$TMP/bench-loading.json"
  local out rc
  out=$(LCTL_FAUX_BENCH_HEALTHFILE="$TMP/bench-loading.json" LCTL_TEST_PATH="$FAUX_BENCH:$PATH" \
    hf 'cmd_bench --runs 1' 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'the model is still loading'
}

# B the e2e+rewrite (a FILE-based assert): a healthy faux → the report
#     written to bench/reports/hipfire-0.4.8-qwen3.8-27b.md, the header (the
#     date/engine/version/profile/model/md5/parameters), all the sections,
 #     the I-hygiene (no host), the requests' model = the canon; a repeated
#     run — a REWRITE (one header, no timestamp copies)
scen_b_e2e_overwrite() {
  new_stack b2e2e
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  : > "$TMP/bench-body.log"
  local out rc report="$LCTL_TEST_STACK/bench/reports/hipfire-0.4.8-qwen3.8-27b.md"
  out=$(LCTL_FAUX_BENCH_BODY="$TMP/bench-body.log" LCTL_TEST_PATH="$FAUX_BENCH:$PATH" \
    hf 'cmd_bench --runs 1' 2>&1); rc=$?
  [ "$rc" = 0 ] || return 1
  [ -f "$report" ] || return 1
  printf '%s' "$out" | grep -q 'report: ' || return 1
  printf '%s' "$out" | grep -q 'brief: ' || return 1
  grep -q '^# bench hipfire 0.4.8 — profile qwen3.8-27b' "$report" || return 1
  grep -q 'engine: hipfire (version 0.4.8)' "$report" || return 1
  grep -q 'profile: qwen3.8-27b | model: qwen3.8:27b-mq4-xts' "$report" || return 1
  grep -q 'md5 253c7ac50857fe6d0e10fb0d2c5e35c0' "$report" || return 1
  grep -q 'parameters: runs=1, parallel=2,4' "$report" || return 1
  grep -q '^## 1. Solo decode' "$report" || return 1
  grep -q '^## 2. Short prose request' "$report" || return 1
  grep -q '^## 3. Agent session' "$report" || return 1
  grep -q '^## 4. Parallel load' "$report" || return 1
  grep -q 'pass 1 — the nonce.d memo' "$report" || return 1   # the session miss/hit tables: bench_pass survives the Journal (fix:bench-pass-field, 12-08)
  grep -q 'pass 2 — the same memo' "$report" || return 1
  ! grep -q 'legacy' "$report" || return 1        # the live rows always carry bench_pass — a "legacy" table here = the field was dropped
  grep -qE '^\| 2 \| [0-9]' "$report" || return 1   # the parallel-2 measured: a batch line with numbers
  grep -qE '^\| 4 \| [0-9]' "$report" || return 1   # the parallel-4 measured
  ! grep -q 'not run' "$report" || return 1      # a full run: ALL the sections with data (catches a silent scenario skip — the T1 class)
  ! grep -q 'bench_run:' <<<"$out" || return 1       # the runner did not complain about the broken argv (an rc 2 without set -e in a conditional context — T1)
  grep -q '^## Engine metrics (adapter)' "$report" || return 1
  ! grep -qE '192\.168\.|hostname|HOSTNAME' "$report" || return 1
  grep -q 'qwen3.8:27b-mq4-xts' "$TMP/bench-body.log" || return 1
  out=$(LCTL_FAUX_BENCH_BODY="$TMP/bench-body.log" LCTL_TEST_PATH="$FAUX_BENCH:$PATH" \
    hf 'cmd_bench --runs 1' 2>&1); rc=$?
  [ "$rc" = 0 ] || return 1
  [ "$(grep -c '^# bench ' "$report")" = 1 ] || return 1
  [ "$(grep -c '^- date: ' "$report")" = 1 ] || return 1
  [ "$(ls -1 "$LCTL_TEST_STACK/bench/reports" | wc -l)" = 2 ] || return 1   # the .md + the .json snapshot
  [ -f "${report%.md}.json" ] || return 1
  printf '%s' "$out" | grep -q 'matrix: ' || return 1
  grep -q '^# bench matrix' "$LCTL_TEST_STACK/bench/MATRIX.md" || return 1
  grep -q '^| hipfire 0.4.8 ' "$LCTL_TEST_STACK/bench/MATRIX.md" || return 1   # the combination in the matrix
  [ "$(grep -c '^# bench matrix' "$LCTL_TEST_STACK/bench/MATRIX.md")" = 1 ] || return 1
  return 0
}

# B the md5 gate: a byte edit of a fixture IN A TREE COPY → a WARN (not a
#     die), the run reaches the report, the comparability marked. The
#     copy — OF THE TREE UNDER TEST (LCTL_TREE: the battery substitutes
#     the mutant — check_mutation)
scen_b_md5_warn() {
  local src="${LCTL_TREE:-$ROOT}" tree="$TMP/bench-md5-tree"
  rm -rf "$tree"; mkdir -p "$tree"
  cp -a "$src/lctl" "$src/core" "$src/engines" "$tree/" || return 1
  printf 'X' | dd of="$tree/core/tpl/bench/merge_sort_thinking_off.txt" bs=1 seek=20 conv=notrunc 2>/dev/null || return 1
  new_stack b3md5
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  local out rc
  out=$(LCTL_TREE="$tree" LCTL_TEST_PATH="$FAUX_BENCH:$PATH" hf 'cmd_bench --runs 1' 2>&1); rc=$?
  [ "$rc" = 0 ] \
    && printf '%s' "$out" | grep -q 'comparability is in question' \
    && [ -f "$LCTL_TEST_STACK/bench/reports/hipfire-0.4.8-qwen3.8-27b.md" ]
}

# B the model (the engine_bench_model hook, the gufo dialect): the
#     requests go with the name from load_completed, NOT with LCTL_MODEL
#     (a gguf file name); the extras hook puts the gen_avg from /metrics
#     into the report
scen_b_model_hook() {
  new_stack b3model
  LCTL_TEST_ENGINE=gufo hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  # W3.2: a podman stamp on the first line (the uptime for the
  #     ratio-of-sums); LCTL_BENCH_UPTIME — a deterministic seam (2500 s →
  #     a gen_avg 20.0)
  printf '2026-11-23T09:00:00.000000000Z event=listening address=http://0.0.0.0:8080\n' > "$TMP/bench-glog"
  printf 'event=load_completed speculative=dflash2 sessions=1 context_tokens=262144 model=qwen3.8-27b-IQ4_XS-pure\n' >> "$TMP/bench-glog"
  : > "$TMP/bench-body.log"
  local out rc
  out=$(LCTL_TEST_ENGINE=gufo LCTL_BENCH_UPTIME=2500 LCTL_FAUX_PODMAN_LOGS="$TMP/bench-glog" \
    LCTL_FAUX_METRICS="$ROOT/engines/gufo/tests/fixtures/metrics_snap1.txt" \
    LCTL_FAUX_BENCH_BODY="$TMP/bench-body.log" LCTL_TEST_PATH="$FAUX_BENCH:$PATH" \
    hf 'cmd_bench --runs 1' 2>&1); rc=$?
  [ "$rc" = 0 ] || return 1
  grep -q 'qwen3.8-27b-IQ4_XS-pure' "$TMP/bench-body.log" || return 1   # the name from load_completed
  ! grep -q '\.gguf' "$TMP/bench-body.log" || return 1                  # NOT a gguf name (LCTL_MODEL)
  grep -q 'gen_avg: 20' "$LCTL_TEST_STACK/bench/reports/gufo-0.45.0-qwen3.8-27b.md" || return 1
  grep -q 'route_spec: dflash2' "$LCTL_TEST_STACK/bench/reports/gufo-0.45.0-qwen3.8-27b.md" || return 1
  ! grep -q 'not run' "$LCTL_TEST_STACK/bench/reports/gufo-0.45.0-qwen3.8-27b.md" || return 1   # a full gufo run (the T1 class)
  ! grep -q 'bench_run:' <<<"$out" || return 1
}

# B the version guard: an ENGINE_VERSION outside ^[A-Za-z0-9._-]+$ → die
#     (it goes into the report file's name)
scen_b_version_guard() {
  new_stack b3ver
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  local out rc
  out=$(LCTL_TEST_PATH="$FAUX_BENCH:$PATH" hf 'ENGINE_VERSION="bad version"; cmd_bench --runs 1' 2>&1); rc=$?
  [ "$rc" != 0 ] && printf '%s' "$out" | grep -q 'ENGINE_VERSION'
}

# B the deadline: LCTL_BENCH_MAX_S=0 → the deadline before the first
 #     request: rc 0, a report with the truncation mark, the "not run"
#     sections, no measurement tables
scen_b_deadline() {
  new_stack b4dl
  hf 'set_models_dir qwen3.8-27b; write_stack_files; write_env qwen3.8-27b "$(profile_field qwen3.8-27b 1)"' >/dev/null 2>&1 || return 1
  local out rc report="$LCTL_TEST_STACK/bench/reports/hipfire-0.4.8-qwen3.8-27b.md"
  out=$(LCTL_BENCH_MAX_S=0 LCTL_TEST_PATH="$FAUX_BENCH:$PATH" hf 'cmd_bench --runs 1' 2>&1); rc=$?
  [ "$rc" = 0 ] || return 1
  [ -f "$report" ] || return 1
  grep -q 'RUN CUT OFF BY THE LIMIT — partial numbers' "$report" || return 1
  grep -q 'not run' "$report" || return 1
  ! grep -q '^| run |' "$report" || return 1
  printf '%s' "$out" | grep -q 'CUT OFF' || return 1
  return 0
}

# B the golden: bench_report.py on the fixed fixtures/bench_runs →
#     byte-for-byte tests/fixtures/bench_golden_report.md (the
#     determinism: the date from the env)
scen_b_golden_snapshot() {
  B_TS=2026-11-22T00:00:00+00 B_ENGINE=engine-x B_VERSION=1.0 B_PROFILE=prof-x \
  B_MODEL=model-x B_MD5=253c7ac50857fe6d0e10fb0d2c5e35c0 \
  B_PARAMS="runs=2, parallel=2,4" LCTL_BENCH_MAX_S=3600 \
    python3 "$ROOT/core/py/bench/bench_report.py" "$ROOT/tests/fixtures/bench_runs" \
    > "$TMP/golden.out" 2>/dev/null
  cmp -s "$TMP/golden.out" "$ROOT/tests/fixtures/bench_golden_report.md"
}

# B the R6 hygiene: the bodies of core/bench.sh and
#     core/py/bench/* WITHOUT the engine names/dialects
#     (gufo|hipfire|tau|/metrics) and WITHOUT a host — the engine part
#     lives in engines/<name>/bench.sh, the host does not get into the
#     report
scen_b_r6_hygiene() {
  ! grep -rqE 'gufo|hipfire|tau|/metrics' "$ROOT/core/bench.sh" "$ROOT/core/py/bench/" || return 1
  ! grep -rqE '192\.168\.|hostname|HOSTNAME' "$ROOT/core/bench.sh" "$ROOT/core/py/bench/" || return 1
  # the directory canon (the 2026-11-27 audit): tpl — only the render_tpl
  # templates and the static assets; the executable python lives in py/ —
  # not a single .py in tpl
  ! find "$ROOT/core/tpl" "$ROOT"/engines/*/tpl -name '*.py' | grep -q . || return 1
  return 0
}

# B the JSON snapshot: bench_report.py argv[1] → a valid <combo>.json
#     (meta = the B_* env, the scenario rows verbatim, extras) — the
#     machine-readable artifact for bench_matrix.py
scen_b_json_snapshot() {
  B_TS=2026-11-22T00:00:00+00 B_ENGINE=engine-x B_VERSION=1.0 B_PROFILE=prof-x \
  B_MODEL=model-x B_MD5=253c7ac50857fe6d0e10fb0d2c5e35c0 \
  B_PARAMS="runs=2, parallel=2,4" LCTL_BENCH_MAX_S=3600 \
    python3 "$ROOT/core/py/bench/bench_report.py" "$ROOT/tests/fixtures/bench_runs" \
    "$TMP/snap.json" >/dev/null 2>&1 || return 1
  python3 "$ROOT/tests/shims/bench_json_check.py" "$TMP/snap.json" >/dev/null
}

# B the matrix: bench_matrix.py takes the LATEST snapshot per combination
#     (max meta.date — the stale one loses), renders the prefill/par
#     columns, marks a date mismatch, warns on a broken file, and is
#     deterministic (two renders byte-identical)
scen_b_matrix() {
  mkdir -p "$TMP/mx"
  printf '%s\n' '{"meta": {"date": "2026-11-26T00:00:00+00", "engine": "engine-a", "version": "0.9", "profile": "prof-x", "model": "m", "fixture_md5": "x", "params": "p", "truncated": false}, "solo": [{"run": 1, "wall_s": 1.0, "prompt_tokens": 140, "completion_tokens": 40, "tok_s": 99.99, "timings": null, "error": null}], "prose": [], "session": [], "followup": [], "parallel": [], "extras": null}' > "$TMP/mx/engine-a-0.9-prof-x.json"
  printf '%s\n' '{"meta": {"date": "2026-11-27T10:00:00+00", "engine": "engine-a", "version": "1.0", "profile": "prof-x", "model": "m", "fixture_md5": "x", "params": "p", "truncated": false}, "solo": [{"run": 1, "wall_s": 1.0, "prompt_tokens": 140, "completion_tokens": 40, "tok_s": 111.11, "timings": null, "error": null}], "prose": [], "session": [{"turn": 1, "bench_pass": 1, "wall_s": 3.0, "prompt_tokens": 5000, "completion_tokens": 100, "tok_s": 33.3, "timings": null, "error": null}, {"turn": 2, "bench_pass": 1, "wall_s": 0.5, "prompt_tokens": 5100, "completion_tokens": 100, "tok_s": 200.0, "timings": null, "error": null}, {"turn": 1, "bench_pass": 2, "wall_s": 0.4, "prompt_tokens": 5000, "completion_tokens": 100, "tok_s": 250.0, "timings": null, "error": null}, {"turn": 2, "bench_pass": 2, "wall_s": 0.5, "prompt_tokens": 5100, "completion_tokens": 100, "tok_s": 200.0, "timings": null, "error": null}], "followup": [{"turn": 1, "wall_s": 10.0, "prompt_tokens": 25000, "completion_tokens": 128, "tok_s": 5.12, "timings": null, "error": null}, {"turn": 2, "wall_s": 0.25, "prompt_tokens": 25100, "completion_tokens": 128, "tok_s": 512.0, "timings": null, "error": null}], "parallel": [{"n": 2, "wall_s": 4.0, "agg_tok_s": 42.0, "error": null}], "extras": null}' > "$TMP/mx/engine-a-1.0-prof-x.json"
  printf '%s\n' '{"meta": {"date": "2026-11-26T09:00:00+00", "engine": "engine-b", "version": "2.0", "profile": "prof-x", "model": "m", "fixture_md5": "x", "params": "p", "truncated": false}, "solo": [{"run": 1, "wall_s": 1.0, "prompt_tokens": 140, "completion_tokens": 40, "tok_s": 55.0, "timings": null, "error": null}], "prose": [], "session": [], "followup": [], "parallel": [], "extras": null}' > "$TMP/mx/engine-b-2.0-prof-x.json"
  printf 'not json\n' > "$TMP/mx/broken.json"
  python3 "$ROOT/core/py/bench/bench_matrix.py" "$TMP/mx" > "$TMP/mx1.md" 2> "$TMP/mx1.err" || return 1
  grep -q '111.11' "$TMP/mx1.md" || return 1                 # latest by date won
  grep -q 'engine-a 0.9\|99.99' "$TMP/mx1.md" && return 1    # the stale snapshot lost
  grep -q 'session miss, s' "$TMP/mx1.md" || return 1
  grep -q 'session hit, s' "$TMP/mx1.md" || return 1
  grep -q '| 3.50 | 0.90 |' "$TMP/mx1.md" || return 1        # miss = Σ pass 1 (3.0+0.5), hit = Σ pass 2 (0.4+0.5)
  grep -q '25k prefill (miss), s → tok/s' "$TMP/mx1.md" || return 1
  grep -q '10.00 → 2 500 tok/s' "$TMP/mx1.md" || return 1    # prompt_tokens/wall of follow-up turn 1
  grep -q '25k cache hit, s' "$TMP/mx1.md" || return 1
  grep -q '| 0.25 |' "$TMP/mx1.md" || return 1               # the follow-up turn 2 wall (the cache-hit latency)
  grep -q '| 42.00 |' "$TMP/mx1.md" || return 1              # the par-2 column
  grep -q 'snapshot dates span several days' "$TMP/mx1.md" || return 1
  grep -q 'broken.json — non-JSON/broken, skipped' "$TMP/mx1.err" || return 1
  python3 "$ROOT/core/py/bench/bench_matrix.py" "$TMP/mx" > "$TMP/mx2.md" 2>/dev/null || return 1
  cmp -s "$TMP/mx1.md" "$TMP/mx2.md" || return 1             # determinism
  return 0
}

echo "== B. the bench (stage 7.1): the router/the flags/the gates/the e2e+overwrite/the md5/the model/the version/the deadline/the golden/the R6"
if scen_b_router_usage; then ok "B0: bench in the dispatcher's usage/case/arm/source; an empty clone → rc!=0 \"engine not resolved … lctl start\""; else bad "B0 router"; fi
if scen_b_flags; then ok "B0: the flags — --runs abc/0/21, --parallel 9/2,x, an unknown one → a die; --help → rc 0"; else bad "B0 flags"; fi
if scen_b_gate_noenv; then ok "B1: no .env → die \"stack not installed — run 'lctl start' first\""; else bad "B1 the no-env gate"; fi
if scen_b_gate_dead; then ok "B1: a health failure → die \"stack not up…\", zero generation requests"; else bad "B1 the dead gate"; fi
if scen_b_gate_loading; then ok "B1: loading_model → die \"the model is still loading\" (WITHOUT waiting — the bench does not hang silently)"; else bad "B1 the loading gate"; fi
if scen_b_e2e_overwrite; then ok "B2: an e2e on the faux — the hipfire-0.4.8-qwen3.8-27b.md report (+ a .json snapshot + a bench/MATRIX.md with the combination), the header/4 sections/extras/no-host hygiene, the model=canon, a repeated run OVERWRITES"; else bad "B2 e2e+overwrite"; fi
if scen_b_md5_warn; then ok "B3: a broken fixture (a tree copy) → a WARN \"comparability is in question\", the run reached the report"; else bad "B3 the md5 gate"; fi
if scen_b_model_hook; then ok "B3: the gufo hooks — the requests with the name from load_completed (NOT the gguf), the extras gen_avg/route_spec in the gufo-0.45.0-qwen3.8-27b.md report"; else bad "B3 the gufo bench hooks"; fi
if scen_b_version_guard; then ok "B3: an ENGINE_VERSION outside ^[A-Za-z0-9._-]+$ → a die (the version goes into the report name)"; else bad "B3 the version guard"; fi
if scen_b_deadline; then ok "B4: LCTL_BENCH_MAX_S=0 → rc 0, a report with \"RUN CUT OFF\", the sections \"not run\", no measurements"; else bad "B4 deadline"; fi
if scen_b_golden_snapshot; then ok "B5: the bench_report.py golden snapshot — byte-for-byte (the date from env — the determinism)"; else bad "B5 the golden snapshot"; fi
if scen_b_json_snapshot; then ok "B6: bench_report argv[1] → a .json snapshot (meta=env, the lines verbatim, the extras)"; else bad "B6 the json snapshot"; fi
if scen_b_matrix; then ok "B6: bench_matrix — the latest by date (a stale one loses), an English output (the prefill/par columns), a day scatter marked, a broken file → a warn, the render deterministic"; else bad "B6 matrix"; fi
if scen_b_r6_hygiene; then ok "B5: the R6 hygiene — core/bench.sh + core/py/bench without gufo|hipfire|tau|/metrics and without a host"; else bad "B5 the R6 hygiene"; fi

echo "== B7. the bench mutations (the core/bench.sh markers → the matching B scenario falls)"
check_mutation "bench-version"   "$(mutant_marker bench-version bench-version)"   scen_b_version_guard
check_mutation "bench-gate"      "$(mutant_marker bench-gate bench-gate)"          scen_b_gate_dead
check_mutation "bench-md5"       "$(mutant_marker bench-md5 bench-md5)"            scen_b_md5_warn
check_mutation "bench-model"     "$(mutant_marker bench-model bench-model)"        scen_b_model_hook
check_mutation "bench-report"    "$(mutant_marker bench-report bench-report)"      scen_b_e2e_overwrite
check_mutation "bench-overwrite" "$(mutant_marker bench-overwrite bench-overwrite)" scen_b_e2e_overwrite
check_mutation "bench-matrix"    "$(mutant_marker bench-matrix bench-matrix)"      scen_b_e2e_overwrite

# ── SR (task 3.2): the gufo/flash smoke race — the parse_route poll in engine_smoke ─
# The live window defect (2026-11-23): HEALTHY after 95 s, then a FATAL
 # "no model= from load_completed in the log" on a HEALTHY server (a bench
# passed on it): the load_completed line is flushed exactly at the ready
# boundary, the smoke read the log in one read before the flush (the
# ready↔log race). The fix — a poll in the adapter
# (engines/gufo/health.sh), the core untouched (R6).

# SR the «late flush» (a positive + a mutation — one ok, the counter
#     136→137): an empty ROUTE_MODEL (as after the ready↔log race), the
#     podman logs by SEQ: the 1st read — a log without load_completed,
#     the 2nd — with model= → the poll fills ROUTE_MODEL in, the smoke
#     passes (die NOT called). The mutation: a cut of the poll lines (the
#     # fix:smoke-race marker) on a tree copy → a die on the first empty
#     read → the same run must fail. Wrapped in timeout 120 (the 4.1
#     lesson: no hanging scenarios); hf is a battery function, so the
#     subshell is assembled by declare -f + an env prefix.
scen_sr1_late_flush() {
  new_stack sr1; fresh_log
  # W3.2: the `podman logs -t` podman prefixes (parse_route — substrings, not broken)
  printf '2026-11-18T08:00:00.100000000Z event=listening address=http://0.0.0.0:8080\n' > "$TMP/glog-sr-empty"
  printf '2026-11-18T08:00:01.200000000Z event=load_completed speculative=dflash2 sessions=1 context_tokens=262144 model=qwen3.8-27b-IQ4_XS-pure\n' > "$TMP/glog-sr-ok"
  local out rc dst
  out=$(timeout 120 env TMP="$TMP" FAUX="$FAUX" FAUXLOG="$FAUXLOG" FAUXCNT="$FAUXCNT" \
    ORPHAN_ID="$ORPHAN_ID" ROOT="$ROOT" LCTL_TREE="${LCTL_TREE:-$ROOT}" LCTL_TEST_STACK="$LCTL_TEST_STACK" \
    LCTL_TEST_ENGINE=gufo LCTL_TEST_PATH="$FAUX_GUFO:$PATH" \
    LCTL_SMOKE_ROUTE_WAIT_S=6 LCTL_SMOKE_RETRY_S=0 \
    LCTL_FAUX_LOGS_SEQ="$TMP/glog-sr-empty:$TMP/glog-sr-ok" \
    bash -c "$(declare -f hf); hf 'engine_smoke'" 2>&1); rc=$?
  [ "$rc" = 0 ] || { echo "DBG-sr1 rc=$rc: $(tail -3 <<<"$out")" >&2; return 1; }
  printf '%s' "$out" | grep -q 'SMOKE: OK' || return 1
  [ "$(grep -c 'podman logs' "$FAUXLOG")" = 2 ] || return 1   # exactly 2 reads: empty → model=
  # the mutation: the poll cut → a die on the first empty read → the run fails
  dst=$(mutant_sed smoke-race engines/gufo/health.sh '/# fix:smoke-race/d')
  [ -n "$dst" ] || return 1
  mutant_parses "$dst" || return 1
  out=$(timeout 120 env TMP="$TMP" FAUX="$FAUX" FAUXLOG="$FAUXLOG" FAUXCNT="$FAUXCNT" \
    ORPHAN_ID="$ORPHAN_ID" ROOT="$ROOT" LCTL_TREE="$dst" LCTL_TEST_STACK="$LCTL_TEST_STACK" \
    LCTL_TEST_ENGINE=gufo LCTL_TEST_PATH="$FAUX_GUFO:$PATH" \
    LCTL_SMOKE_ROUTE_WAIT_S=6 LCTL_SMOKE_RETRY_S=0 \
    LCTL_FAUX_LOGS_SEQ="$TMP/glog-sr-empty:$TMP/glog-sr-ok" \
    bash -c "$(declare -f hf); hf 'engine_smoke'" 2>&1); rc=$?
  [ "$rc" != 0 ] || return 1
  printf '%s' "$out" | grep -q 'health not done' || return 1
  return 0
}

echo "== SR. the gufo/flash smoke race (fix:smoke-race, task 3.2): a late flush + a mutation — one ok"
if scen_sr1_late_flush; then ok "SR: a late flush — the poll parse_route filled ROUTE_MODEL in (the 1st log read empty, the 2nd with model=), SMOKE: OK, no die called, timeout 120; the mutation \"the poll cut\" — a die at the first empty read, the run fell"; else bad "SR the smoke race (a positive+mutation)"; fi

echo "== A. the adapter sections (engines/*/tests/*.sh)"
for fn in $ADAPTER_FUNCS; do
  "$fn"
done

printf 'TOTAL: PASS=%s FAIL=%s\n' "$PASS" "$FAIL"
[ "$FAIL" = 0 ]
