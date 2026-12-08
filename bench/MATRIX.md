# bench matrix — the latest run of every combination

- snapshot dates: 2026-11-28; 2026-12-05/06; 2026-12-07/08 (evo: qwen4-35b — канон 300000×4, inkling2-mini — 2×262144, окна 12-05/06; FAEX: 27b/27b-parallel/flash/qwen4-35b — flash и 27b-parallel на halogen 0.22.3 (12-07/08), qwen4-35b — новый профиль halogen 12-08; evo-строки 27b вставлены вручную — их json-ы проиграли ключ даты)
- WARNING: snapshot dates span several days — a cross-session comparison is conditional (cache/warm hardware)
- methodology and caveats: bench/README.md

## profile 27b

| engine | solo tok/s | prose tok/s | session 15, s | 25k prefill (miss), s → tok/s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|
| gufo 0.40 FAEX | 73.55 | 27.90 | 19.30 | 50.47 → 537 tok/s | 34.08 | 34.52 |
| gufo 0.40 evo | 68.68 | 26.02 | 21.00 | 54.65 → 496 tok/s | 31.44 | 32.04 |
| halogen 0.21.0 | 71.11 | 30.92 | 19.39 | 40.17 → 625 tok/s | 44.04 | 65.86 |
| hipfire 0.4.8 | 100.61 | 19.65 | 20.67 | 26.98 → 930 tok/s | 26.89 | 26.83 |

## profile 27b-parallel

| engine | solo tok/s | prose tok/s | session 15, s | 25k prefill (miss), s → tok/s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|
| gufo 0.40 FAEX | 72.87 | 27.90 | 19.33 | 50.64 → 535 tok/s | 36.18 | 46.66 |
| gufo 0.40 evo | 69.65 | 25.92 | 20.82 | 54.33 → 498 tok/s | 33.63 | 45.60 |
| halogen 0.22.3 | 78.08 | 31.13 | 7.94 | 49.93 → 542 tok/s | 43.17 | 59.60 |
| hipfire 0.4.8 | 92.86 | 15.41 | 30.02 | 34.55 → 726 tok/s | 20.02 | 26.32 |

## profile flash

| engine | solo tok/s | prose tok/s | session 15, s | 25k prefill (miss), s → tok/s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|
| gufo 0.40 FAEX | 115.43 | 53.12 | 8.80 | 15.05 → 1 799 tok/s | 68.47 | 108.46 |
| halogen 0.22.3 | 126.14 | 67.13 | 7.40 | 12.97 → 2 087 tok/s | 82.18 | 117.83 |
| hipfire 0.4.8 | 75.91 | 45.41 | 13.43 | 15.19 → 1 652 tok/s | 53.80 | 56.86 |

## profile inkling2-mini

| engine | solo tok/s | prose tok/s | session 15, s | 25k prefill (miss), s → tok/s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|
| gufo 0.40 evo | 108.13 | 66.98 | 20.22 | 17.01 → 1 591 tok/s | 96.20 | 117.77 |

## profile qwen4-35b

| engine | solo tok/s | prose tok/s | session 15, s | 25k prefill (miss), s → tok/s | par-2 tok/s | par-4 tok/s |
|---|---|---|---|---|---|---|
| gufo 0.40 evo | 103.71 | 77.67 | 11.57 | 11.29 → 2 399 tok/s | 97.55 | 152.24 |
| halogen 0.22.3 FAEX | 166.11 | 110.74 | 3.61 | 10.02 → 2 704 tok/s | 136.03 | 193.46 |

## How to read

- the 15-turn session is **warm-cache** (the session document is not nonce'd): compare sessions within one matrix session only; the prefill column is not affected (the nonce = a guaranteed miss)
- multi-slot profiles do not beat the solo profiles at parallel-2 — the multi-slot win appears at parallel-4
- engines that emit no reuse marker ("-") are still measured honestly — the nonce guarantees the miss without the marker; a "live" on turn 2 additionally confirms the live cache
- prefill: s → tok/s = prompt_tokens/wall of turn 1 (a guaranteed cache miss); the methodology and the cache trap — bench/README.md
