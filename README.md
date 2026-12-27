# llmctl — one control panel for LLM inference engines

This project exists because running local LLM engines on one machine is a
pile of fiddly, machine-specific decisions — quants, draft models, session
counts, context sizes, cache budgets, ROCm memlock limits — that get
re-derived by hand for every engine and then lost. `lctl` turns that tribal
knowledge into named, engine-agnostic profiles and one command vocabulary:
a single command installs, starts, stops, switches, monitors and
benchmarks local LLM inference engines, with **exactly one engine active at
any moment**.

The tuning is done once per workload class (solo code, prose, agent
sessions, parallel load), recorded in the profile, and never re-derived per
run. Switching engines becomes a comparison operation: the same canonical
fixture, the same four scenarios, reports that are comparable across
engines. Deployment is deliberately boring — a bare Ubuntu machine becomes
a working stack with one command, all state lives inside the git clone,
and the engine canon is a generated, reproducible document rather than
hand-maintained state.

The lifecycle machinery (preflight → GPU prep → bootstrap → systemd units
→ container → health/smoke) is engine-independent code in `core/`;
everything engine-specific (profiles, health dialect, metrics, watch
panels, model pins) lives in per-engine adapters under `engines/`. The
boundary is a design rule: if an adapter needs a core edit, the boundary
is mis-designed.

## Install

On a bare Ubuntu/Debian machine (nothing preinstalled is required):

```sh
git clone https://github.com/eguguchkin/llmctl
cd llmctl
./lctl start <engine> <profile>
```

The first start installs the prerequisites itself, idempotently and with
point-use of sudo: podman, podman-compose, containers-storage, psmisc,
curl — plus GPU preparation (render/video groups, `/etc/security/limits.d`
memlock for ROCm/KFD, only when `/dev/kfd` or `/dev/dri` exists; an honest
"re-login required" when group membership changes; a no-op on non-GPU
machines). Model weights are pulled automatically on the first start.

The clone **is** the deployment: state lives in `.data/` inside the clone,
the active-engine canon in `.env` at the clone root. Deployments and runs
always go through a git clone (`git pull` to update) — never tar/cp copies.

## Usage

```sh
lctl start <engine> <profile> [--port N] [--bind A] [--no-autostart]
                              [--no-recreate] [--force] [--yes]
lctl stop
lctl pull <engine> <profile>               # prefetch the profile's weights and its engine extension, touch nothing else
lctl status | logs [-f] | doctor | models  # diagnostics
lctl agent-check                           # regression vs. the recorded references
lctl watch [--interval N]                  # live dashboard (TUI in a terminal, plain stream in a pipe)
lctl bench [--runs N] [--parallel N[,M…]]  # benchmark the RUNNING engine (read-only)
lctl uninstall [--purge]
```

- `start` is exclusive and idempotent: starting another engine performs an
  honest stop of the active one first; starting the same engine+profile
  with an unchanged render is a no-op ("already running — render matches");
  a changed render or canon re-creates the container (render convergence).
- `stop` on nothing active says "not running" and exits 0.
- `start --force` bypasses the RAM gate (with a warning); the gate refuses
  a profile before any download when the machine's memory pool is below
  the profile's threshold.

## Supported engines

| adapter | engine | profiles | note |
|---|---|---|---|
| `engines/gufo/` | gufo 0.45.0 (llama.cpp lineage, DFlash2/MTP speculation, per-request LoRA, source extension modules) | `qwen3.8-27b`, `flash`, `qwen4-35b`, `inkling2-mini`, `glimmer` (all real; glimmer through a source extension) | the 27B-class engine (the fullest adapter coverage) |
| `engines/halogen/` | halogen-flash-server 0.25.0 (MTP draft + ngram lookup; qwen4 drafts up to 64 sessions, live prompt metrics; 0.21.0+ also serves the 27b ht4 checkpoint) | `flash`, `qwen3.8-27b`, `qwen4-35b` (all real); `inkling2-mini`, `glimmer` stubs | the flash-class engine; `qwen3.8-27b` — the 60 GiB machine profile |
| `engines/hipfire/` | hipfire 0.4.8 (VMM batching, mq4-xts quants) | `qwen3.8-27b`, `flash` (real); `qwen4-35b`, `inkling2-mini`, `glimmer` stubs | the VMM-batching engine; the adapter is kept current |

Adapters that do not carry the weights yet list not-yet-runnable stub
ids: halogen keeps the `inkling2-mini` and `glimmer` stubs, hipfire the
`qwen4-35b` + `inkling2-mini` + `glimmer` stubs (gufo serves them all for
real — qwen4-35b needs engine 0.40+, inkling2-mini the 0.37+ build and the
0.39 DFlash2 drafter, glimmer a source extension module of engine 0.44.0+;
halogen serves qwen4-35b for real since 0.22.x). A stub resolves but is not
runnable — `start`/`use`/`pull` refuse it with the adapter's reason (which
engine build supports the model, what is missing in llmctl), `--force`
does not bypass, and `doctor`/`models` mark it STUB.

All engines target the same hardware class: an AMD Strix Halo APU
(Radeon gfx1151, unified LPDDR) on Ubuntu/Debian — a 60 GiB machine is the
27B minimum, 128 GiB is comfortable for every profile; ROCm/KFD memlock
limits are prepared automatically.

## Scenarios and profiles

### Profiles

A profile is a fixed, named recipe — the model, the context, the number of
concurrent contexts (sessions) and the parallel-load behavior it is tuned
for. Profiles are engine-agnostic: `lctl start <engine> <profile>` takes
any engine with the same profile name. One file per profile:
`engines/<engine>/profiles/<id>.env`; the gate refuses a profile before
any download if the machine has less memory.

| profile | model | context | sessions | parallel load |
|---|---|---|---|---|
| `flash` | Qwen3.8 Flash-Next | 262144 | 2–4 | 2–4 clients |
| `qwen3.8-27b` | Qwen3.8 27B | 210000+ | 2 | 2–4 clients |
| `qwen4-35b` | Qwen4 35B-A3B | 262144–300000 | 4 | 2–4 clients |
| `inkling2-mini` | Inkling-2 Mini (26B MoE) | 262144 | 2 | 2 clients |
| `glimmer` | Muse Glimmer 1.5 30B (dense, vision) | 524288 | 4 | 4 clients |
| `glimmer_int4` | Muse Glimmer 1.5 30B — Meta's own INT4 | 524288 | 4 | 4 clients |

The `qwen3.8-27b` and `inkling2-mini` profiles are calibrated for a
**60–64 GB** machine; the `flash` profile expects **128 GB**;
`qwen4-35b` fits both engines on the 60 GiB class (gufo's UD-Q4 at a
40 GiB gate; halogen's ht4 set at 58 — the start ledger, the engine
shrinking the pool to one full-length session; the full pool on 128 GB);
`glimmer` is a gufo profile of the 60 GiB class (a dense 30B:
~46 GiB of GPU memory at load with 4 sessions × 524288 and the 12 GiB RAM
cache; the 4×262144 form measured ~41, a live window 2026-12-27 — KV
2.45 GB a session at 524288, 4.7 at the native 1048576). `glimmer_int4`
is the same form from Meta's native QAT weights, read as released from
**directories** (a dir set: the pin field 1 carries a path inside the
set, `--model` points at the `INT4` dir, the vision tower lives inside —
no `mmproj`); the prefill is ~1.5× of the GGUF build. Meta region-blocks
huggingface from our machines, so the set's pins carry the ModelScope
mirror URLs (rev-pinned, verified byte-identical by sha256); the pull's
SHA-MISMATCH check keeps the honesty. A profile that would not fit the
machine's memory pool is refused before any download; `--force` bypasses
with a warning. Sessions vary slightly per engine (2–4) and the exact
weights, draft models, cache budgets and probe ladders live in the
profile files (`engines/<engine>/profiles/<id>.env`).

### Engine extensions (gufo)

A gufo profile may be served through a **source extension** — the model's
code and HIP kernels live outside the engine image. The profile names it
(`P_EXTENSION="name=<https-url>@<revision>"` in its profile file), and
`lctl` delivers it automatically in the pull phase, with no command of
its own: the first `start` or `pull` of such a profile builds the
extension module **inside the pinned runtime image** (the image carries
the SDK and the toolchain — nothing is built on the host) with the
engine's documented `gufo extension install`, stores it under
`.data/gufo/extensions` and mounts that store only into the profiles that
name an extension. The build is stamped against the engine version in the
gufo canon: a repeated `start`/`pull` skips it, an engine image bump
means one rebuild (a module matches one engine build). The state is
visible in `lctl doctor` (`── extensions ──`); `glimmer` is the first such
profile.

### Scenarios

- **First deploy / re-deploy after a version bump** — `git pull` then
  `lctl start <engine> <profile>`; the render convergence decides
  whether the container is re-created (a hotfix to an env template lands
  on the live stack).
- **Engine A/B on one machine** — `lctl stop` (or just `start` the other
  engine), compare `bench` reports; both engines keep their own
  `.data/<engine>/` state and their own canon.
- **Prefetch weights without touching the running stack** — `lctl pull`
  (a profile with an engine extension builds the module in the same run).
- **Is the engine healthy and sane** — `lctl status --json`, `lctl doctor`,
  `lctl logs -f`.
- **Live monitoring** — `lctl watch`: throughput, cache tiers, prefill
  gauges, speculative-decoding counters, budgets — the panel layout is
  shared, the data sources are the adapter's.
- **Regression check after an engine update** — `lctl agent-check`: a
  scripted 15-turn session + follow-up/doc/restore probes compared
  against the recorded reference values (±25 % → WARN).

## Benchmarks

`lctl bench` benchmarks the **running** engine over the OpenAI-compatible
API (read-only: it never starts, stops or re-configures anything; a stopped
stack produces a clear error). Four scenarios in one report: solo decode on
a canonical fixture (merge_sort, thinking off — the comparable-tau canon),
a short prose request, the 15-turn agent session, and a parallel-load
ladder (2 and 4 concurrent clients; 1..8 possible). One engine+profile
combination rewrites its own report in `bench/reports/`, and the latest
run of every combination is folded into the auto-generated comparative
matrix — **the scenario methodology, the honest-prefill rules (cache
misses only) and the numbers: [bench/README.md](bench/README.md)**.
