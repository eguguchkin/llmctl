# bench matrix — the latest run of every combination

- snapshot dates: 2026-11-28, 2026-12-05, 2026-12-08
- WARNING: snapshot dates span several days — a cross-session comparison is conditional (cache/warm hardware)
- methodology and caveats: bench/README.md

## profile 27b

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.40 | 73.55 | 27.90 | - | - | 50.47 → 537 tok/s | 1.45 | 34.08 | 34.52 |
| halogen 0.21.0 | 71.11 | 30.92 | - | - | 40.17 → 625 tok/s | 3.15 | 44.04 | 65.86 |
| hipfire 0.4.8 | 100.61 | 19.65 | - | - | 26.98 → 930 tok/s | 1.62 | 26.89 | 26.83 |

## profile 27b-parallel

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.40 | 72.87 | 27.90 | - | - | 50.64 → 535 tok/s | 1.36 | 36.18 | 46.66 |
| halogen 0.22.3 | 78.91 | 31.22 | 15.03 | 8.15 | 50.26 → 539 tok/s | 1.47 | 42.78 | 59.75 |
| hipfire 0.4.8 | 92.86 | 15.41 | - | - | 34.55 → 726 tok/s | 3.00 | 20.02 | 26.32 |

## profile flash

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.40 | 93.01 | 49.14 | 9.45 | 6.75 | 15.18 → 1 784 tok/s | 0.83 | 65.18 | 105.82 |
| halogen 0.22.4 | 125.40 | 66.33 | 7.43 | 5.01 | 13.01 → 2 081 tok/s | 0.33 | 81.08 | 112.86 |
| hipfire 0.4.8 | 76.32 | 47.87 | 10.82 | 10.74 | 13.94 → 1 942 tok/s | 0.60 | 54.70 | 57.43 |

## profile inkling2-mini

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.40 | 116.57 | 68.98 | 21.14 | 16.99 | - | - | 102.96 | 112.14 |

## profile qwen3.8-27b

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.40 | 72.03 | 27.92 | 19.66 | 6.82 | 54.09 → 501 tok/s | 1.49 | 36.27 | 50.64 |
| halogen 0.22.4 | 79.45 | 31.27 | 15.04 | 8.15 | 50.69 → 534 tok/s | 2.12 | 43.20 | 52.33 |
| hipfire 0.4.8 | 103.31 | 27.01 | 17.87 | 17.83 | 53.21 → 509 tok/s | 3.69 | 31.55 | 31.02 |

## profile qwen4-35b

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.40 | 113.04 | 83.41 | 9.54 | 6.77 | 12.22 → 2 217 tok/s | 0.59 | 101.90 | 158.84 |
| halogen 0.22.4 | 199.69 | 107.42 | 4.46 | 3.15 | 9.80 → 2 763 tok/s | 0.43 | 136.37 | 202.24 |

## How to read

- the session runs TWICE over the same memo: **miss** = a nonce'd document (turn-1 is a guaranteed cache miss), **hit** = the same memo again (turn-1 rides the prefix cache pass 1 built); turns 2-15 are warm in both. A legacy snapshot (pre-12-08, no nonce) shows "-" in both session columns until re-run
- the 25k prefill column is a guaranteed miss (the nonce); **25k cache hit, s** is the same prefix re-sent (the follow-up turn 2) — the prompt-cache latency, not a decode metric
- multi-slot profiles do not beat the solo profiles at parallel-2 — the multi-slot win appears at parallel-4
- engines that emit no reuse marker ("-") are still measured honestly — the nonce guarantees the miss without the marker; a "live" on turn 2 additionally confirms the live cache
- prefill: s → tok/s = prompt_tokens/wall of turn 1 (a guaranteed cache miss); the methodology and the cache trap — bench/README.md

