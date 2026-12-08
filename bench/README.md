# bench/ — engine benchmarks

`lctl bench` measures the **running** engine and nothing else: it never
starts, stops or re-configures the stack (a stopped stack produces a
clear error). Everything in this directory is produced by it.

The bench answers four questions, in this order:

1. how fast does the engine decode on a real prompt (solo);
2. how much of that is the prompt's weight vs the bare "typewriter" rate
   (prose);
3. how does a multi-turn agent session behave — cold vs warm (session ×2
   passes + the 25k follow-up);
4. what does concurrency give (parallel).

## What a run produces

- `reports/<engine>-<version>-<profile>.md` — the human report of one
  engine+profile combination, rewritten on the next run of the same
  combination. The header carries the date, engine, engine version,
  profile, model, the fixture md5 and the run parameters — and
  deliberately **no host information**: the machines are identical in
  speed, only engine+model identify a row.
- `reports/<combo>.json` — the raw measurements snapshot: `meta` (date,
  engine, version, profile, model, fixture md5, params, truncated) plus
  the scenario rows **verbatim** (solo/prose/session/followup/parallel +
  the adapter extras). The rows are the runner's own lines, no
  recomputation — the single source for every derived number. Session
  rows carry `bench_pass: 1|2` (see scenario 3).
- `MATRIX.md` — the comparison tables, regenerated after EVERY run by
  `core/py/bench/bench_matrix.py` from the **latest snapshot per
  combination** (max `meta.date`; a stale version of the same
  combination silently loses). Deterministic: same snapshots, same
  bytes. The measurement history lives in git (each report file is
  overwritten per combination; commits are the archive).

## The scenarios

Every run executes the same four scenarios in this order. Cross-engine
comparison is valid **only** scenario-to-scenario, on the same fixture
md5.

### 1. Solo decode — the canonical fixture

A merge_sort prompt with reasoning off
(`core/tpl/bench/merge_sort_thinking_off.txt`, md5 `253c7ac5…` — the
canon: same prompt bytes for every engine). `--runs N` repeats the
request; the report prints per-run wall time, prompt and completion
tokens, and the **decode throughput** (completion tokens / wall of the
completion phase) with the median. This is the headline decode number: a
long generation on a fixed context, no cache reuse involved.

### 2. Short prose request

A short prompt (~25 tokens), 400 completion tokens forced. Measures the
decode throughput on a trivial context — the "typewriter" rate without
prefill weight. Compared with scenario 1 it shows how much a real prompt
context costs the decoder.

### 3. Agent session — 15 turns ×2 passes (miss → hit) + follow-up cache

The agent-workload emulation. The fixture is a working memo (a facts
document, ~6.6k tokens) plus 15 questions: each turn appends the previous
answer, so the prompt grows turn over turn. The scenario runs **two
passes over the same memo**:

- **pass 1 — miss.** The memo is prefixed with a per-run nonce
  (`time_ns`), so no cache tier (RAM or disk) has ever seen these bytes:
  turn 1 prefills the whole document cold. Turns 2–15 then ride the
  prefix cache pass 1 builds.
- **pass 2 — hit.** The same memo bytes are sent again immediately:
  turn 1 hits the prefix cache pass 1 left behind, turns 2–15 are warm
  exactly as in pass 1.

The report renders a table per pass; the headline numbers are the two
session totals — **miss** (what a cold first turn costs) and **hit**
(what it costs once the cache has the document). The gap between them is
what the prefix cache buys; turns 2–15 are near-identical in both passes,
so the gap is turn-1's prefill difference, not a decode difference. Rows
carry `bench_pass: 1|2`; snapshots taken before 2026-12-08 have a single
non-nonce'd session (warm numbers, no guarantee either way) — the matrix
shows `-` in both session columns for them until re-run.

**Follow-up cache** (same section, after the 15 turns): a ~25k-token
document is sent in two turns. Turn 1 is nonce'd (since 2026-11-27) — a
**guaranteed prefill miss**, the data source for the prefill column (see
the trap below). Turn 2 re-sends the same prefix — the cache-hit latency:
how long the engine takes to accept an already-cached 25k prompt. Per
turn the report prints wall time, tokens, decode tok/s and — when the
engine supplies timings — `prompt_ms` and the `reuse` marker.

### 4. Parallel load

`--parallel N[,M…]` (default `2,4`, 1..8 possible): N concurrent clients
each issue the merge_sort request; the report prints the aggregate
throughput (Σ completion tokens / wall — a ratio of sums), each request's
own wall, and the aggregate as a percentage of the solo decode. 100 %+ is
a batching/queueing win; far below 100 % means the engine serializes
clients.

## Prefill — read the numbers carefully

The honest prefill rate is measurable **only on a cache miss**. The bench
documents are byte-identical between runs and the disk cache tier
survives server restarts, so a "first" turn is often a cache hit in
disguise.

**The trap, demonstrated live (halogen/flash, 2026-11-27)**: the same
25k-token prompt was sent twice, the second time after the first had
populated the cache:

- cold (unique prompt prefix → guaranteed miss): `prompt_ms` = **11 746
  ms** for 25 121 tokens → **~2 140 tok/s**;
- warm (the identical prompt, immediately repeated): `prompt_ms` =
  **122 ms**.

Dividing the full 25k prompt length by the warm 122 ms gives the absurd
"200 000 tok/s" — that is the cache talking, not the engine. This is why
every miss-measuring spot in the bench carries a per-run nonce: the
follow-up turn 1 (since 11-27) and session pass 1 (since 12-08). **Every
prefill number in the matrix is an honest cache miss** (confirmed: the
halogen nonce run reproduced the probe within 4 % — 12.13 s vs 11.75 s).

## Reading MATRIX.md

One table per profile, the latest run of every engine on it. The columns:

| column | what it measures |
|---|---|
| solo tok/s | median decode throughput on the canon fixture (scenario 1) |
| prose tok/s | decode on a trivial context (scenario 2) |
| session miss, s | Σwall of pass 1 — a cold session, turn-1 prefills the nonce'd memo |
| session hit, s | Σwall of pass 2 — the same memo from cache |
| 25k prefill (miss), s → tok/s | follow-up turn 1: wall, and prompt_tokens/wall — the honest prefill rate |
| 25k cache hit, s | follow-up turn 2: re-sending the cached 25k prefix — cache latency, not decode |
| par-N tok/s | aggregate throughput with N concurrent clients (scenario 4) |

Standing caveats (also printed under the tables):

- **miss vs hit**: both session numbers are honest — miss is a guaranteed
  miss (nonce), hit a guaranteed hit (the same bytes a second later).
  Compare miss-to-miss and hit-to-hit across engines; the miss/hit *gap*
  within one engine shows what its prefix cache buys. A `-` in both
  session columns = a legacy snapshot (pre-12-08), re-run to fill.
- the 25k cache-hit column is a **latency** (a near-zero-decode request),
  not a throughput — do not divide tokens by it;
- multi-slot profiles do not beat the solo profiles at parallel-2 — the
  multi-slot win appears at parallel-4;
- engines that emit no `reuse` marker are still honestly measured (the
  nonce guarantees the miss); a `reuse=live` on turn 2 additionally
  confirms the engine's live cache;
- snapshot dates spanning several days make a cross-combination
  comparison conditional (cache state, warm hardware) — the matrix marks
  it;
- the prefill column is a guaranteed cache miss for every engine (the
  nonce), so it compares honestly — see the trap above.
