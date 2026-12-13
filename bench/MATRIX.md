# bench matrix — the latest run of every combination

- snapshot dates: 2026-12-08, 2026-12-10, 2026-12-12, 2026-12-13
- WARNING: snapshot dates span several days — a cross-session comparison is conditional (cache/warm hardware)
- methodology and caveats: bench/README.md

## profile flash

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.41 | 115.40 | 52.85 | 8.88 | 4.83 | 14.90 → 1 817 tok/s | 0.81 | 68.23 | 105.39 |
| halogen 0.22.4 | 125.40 | 66.33 | 7.43 | 5.01 | 13.01 → 2 081 tok/s | 0.33 | 81.08 | 112.86 |
| hipfire 0.4.8 | 76.32 | 47.87 | 10.82 | 10.74 | 13.94 → 1 942 tok/s | 0.60 | 54.70 | 57.43 |

## profile inkling2-mini

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo edge | 119.24 | 69.07 | 23.25 | 19.52 | 15.07 → 1 796 tok/s | 1.97 | 103.25 | 134.31 |

## profile qwen3.8-27b

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo edge | 73.74 | 27.84 | 20.01 | 6.83 | 53.58 → 505 tok/s | 1.49 | 36.00 | 50.44 |
| halogen 0.22.4 | 79.45 | 31.27 | 15.04 | 8.15 | 50.69 → 534 tok/s | 2.12 | 43.20 | 52.33 |
| hipfire 0.4.8 | 103.31 | 27.01 | 17.87 | 17.83 | 53.21 → 509 tok/s | 3.69 | 31.55 | 31.02 |

## profile qwen4-35b

| engine | solo tok/s | prose tok/s | session miss, s | session hit, s | 25k prefill (miss), s → tok/s | 25k cache hit, s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|---|---|
| gufo 0.42.0 | 214.84 | 84.77 | 10.69 | 7.82 | 9.97 → 2 717 tok/s | 0.46 | 108.76 | 166.87 |
| halogen 0.23.4 | 228.54 | 108.17 | 4.31 | 3.16 | 8.94 → 3 032 tok/s | 0.55 | 138.78 | 207.52 |

## How to read

- the session runs TWICE over the same memo: **miss** = a nonce'd document (turn-1 is a guaranteed cache miss), **hit** = the same memo again (turn-1 rides the prefix cache pass 1 built); turns 2-15 are warm in both. A legacy snapshot (pre-12-08, no nonce) shows "-" in both session columns until re-run
- the 25k prefill column is a guaranteed miss (the nonce); **25k cache hit, s** is the same prefix re-sent (the follow-up turn 2) — the prompt-cache latency, not a decode metric
- multi-slot profiles do not beat the solo profiles at parallel-2 — the multi-slot win appears at parallel-4
- engines that emit no reuse marker ("-") are still measured honestly — the nonce guarantees the miss without the marker; a "live" on turn 2 additionally confirms the live cache
- prefill: s → tok/s = prompt_tokens/wall of turn 1 (a guaranteed cache miss); the methodology and the cache trap — bench/README.md

