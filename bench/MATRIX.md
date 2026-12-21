# bench matrix — the latest run of every combination

- snapshot dates: 2026-12-08, 2026-12-22
- WARNING: snapshot dates span several days — a cross-session comparison is conditional (cache/warm hardware)
- methodology and caveats: bench/README.md

## profile flash

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.44.0 | 116.04 | 52.43 | 9.47 | 5.09 | 14.94 → 1 813 tok/s | 0.52 | 67.47 | 113.87 |
| halogen 0.23.12 | 125.51 | 67.22 | 7.39 | 5.10 | 12.98 → 2 087 tok/s | 0.48 | 82.13 | 124.89 |
| hipfire 0.4.8 | 76.32 | 47.87 | 10.82 | 10.74 | 13.94 → 1 942 tok/s | 0.60 | 54.70 | 57.43 |

## profile inkling2-mini

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.44.0 | 116.52 | 70.41 | 20.46 | 16.63 | 15.98 → 1 694 tok/s | 2.07 | 103.74 | 122.56 |

## profile qwen3.8-27b

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.44.0 | 73.72 | 27.85 | 19.75 | 6.88 | 53.07 → 510 tok/s | 1.43 | 36.29 | 49.28 |
| halogen 0.23.12 | 78.63 | 31.25 | 15.08 | 8.21 | 50.01 → 542 tok/s | 1.51 | 43.26 | 59.82 |
| hipfire 0.4.8 | 103.31 | 27.01 | 17.87 | 17.83 | 53.21 → 509 tok/s | 3.69 | 31.55 | 31.02 |

## profile qwen4-35b

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.44.0 | 225.93 | 85.53 | 6.72 | 4.31 | 10.17 → 2 663 tok/s | 0.38 | 114.49 | 194.11 |
| halogen 0.23.12 | 227.32 | 108.04 | 4.48 | 3.03 | 8.84 → 3 066 tok/s | 0.46 | 123.27 | 207.38 |

## How to read

- the session runs TWICE over the same memo: **miss** = a nonce'd document (turn-1 is a guaranteed cache miss), **hit** = the same memo again (turn-1 rides the prefix cache pass 1 built); turns 2-15 are warm in both. A legacy snapshot (pre-12-08, no nonce) shows "-" in both session columns until re-run
- the 25k prefill column is a guaranteed miss (the nonce); **25k cache hit, s** is the same prefix re-sent (the follow-up turn 2) — the prompt-cache latency, not a decode metric
- multi-slot profiles do not beat the solo profiles at parallel-2 — the multi-slot win appears at parallel-4
- engines that emit no reuse marker ("-") are still measured honestly — the nonce guarantees the miss without the marker; a "live" on turn 2 additionally confirms the live cache
- prefill: s → tok/s = prompt_tokens/wall of turn 1 (a guaranteed cache miss); the methodology and the cache trap — bench/README.md

