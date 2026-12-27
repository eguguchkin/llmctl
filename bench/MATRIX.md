# bench matrix — the latest run of every combination

- snapshot dates: 2026-12-08, 2026-12-22, 2026-12-27
- WARNING: snapshot dates span several days — a cross-session comparison is conditional (cache/warm hardware)
- methodology and caveats: bench/README.md

## profile flash

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.44.0 | 116.42 | 52.69 | 8.82 | 4.09 | 14.70 → 1 842 tok/s | 0.73 | 69.46 | 87.32 |
| halogen 0.23.12 | 125.63 | 67.32 | 7.44 | 5.13 | 13.05 → 2 075 tok/s | 0.48 | 82.35 | 112.81 |
| hipfire 0.4.8 | 76.32 | 47.87 | 10.82 | 10.74 | 13.94 → 1 942 tok/s | 0.60 | 54.70 | 57.43 |

## profile glimmer

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.45.0 | 156.15 | 25.86 | 14.49 | 2.88 | 63.07 → 431 tok/s | 1.68 | 35.36 | 65.91 |

## profile inkling2-mini

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.44.0 | 113.15 | 71.66 | 22.26 | 18.27 | 15.71 → 1 723 tok/s | 2.20 | 102.25 | 115.42 |

## profile qwen3.8-27b

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.44.0 | 72.80 | 27.73 | 19.63 | 6.79 | 53.41 → 507 tok/s | 1.43 | 36.32 | 46.62 |
| halogen 0.23.12 | 78.23 | 31.20 | 15.12 | 8.23 | 51.21 → 529 tok/s | 2.13 | 42.72 | 59.59 |
| hipfire 0.4.8 | 103.31 | 27.01 | 17.87 | 17.83 | 53.21 → 509 tok/s | 3.69 | 31.55 | 31.02 |

## profile qwen4-35b

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.45.0 | 242.73 | 91.56 | 6.70 | 4.42 | 9.33 → 2 903 tok/s | 0.38 | 116.41 | 207.48 |
| halogen 0.25.0 | 217.42 | 115.82 | 4.39 | 2.94 | 8.05 → 3 366 tok/s | 0.66 | 144.57 | 213.06 |

## How to read

- the session runs TWICE over the same memo: **miss** = a nonce'd document (turn-1 is a guaranteed cache miss), **hit** = the same memo again (turn-1 rides the prefix cache pass 1 built); turns 2-15 are warm in both. A legacy snapshot (pre-12-08, no nonce) shows "-" in both session columns until re-run
- the 25k prefill column is a guaranteed miss (the nonce); **25k cache hit, s** is the same prefix re-sent (the follow-up turn 2) — the prompt-cache latency, not a decode metric
- multi-slot profiles do not beat the solo profiles at parallel-2 — the multi-slot win appears at parallel-4
- engines that emit no reuse marker ("-") are still measured honestly — the nonce guarantees the miss without the marker; a "live" on turn 2 additionally confirms the live cache
- prefill: s → tok/s = prompt_tokens/wall of turn 1 (a guaranteed cache miss); the methodology and the cache trap — bench/README.md

