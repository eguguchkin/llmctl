# bench gufo 0.42.0 — profile qwen4-35b

- date: 2026-12-12T17:27:46+0300 | engine: gufo (version 0.42.0)
- profile: qwen4-35b | model: qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 5400s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 0.71 | 68 | 153 | 216.75 |
| 2 | 0.71 | 68 | 153 | 214.84 |
| 3 | 0.72 | 68 | 153 | 211.66 |

median: wall 0.71s | decode 214.84 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 4.76 | 32 | 400 | 84.05 |
| 2 | 4.70 | 32 | 400 | 85.06 |
| 3 | 4.72 | 32 | 400 | 84.77 |

median: wall 4.72s | decode 84.77 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.28 | 4991 | 61 | 26.76 | 1528.4817560000001 | none |
| 2 | 0.46 | 5076 | 36 | 77.52 | 72.482739 | live |
| 3 | 0.54 | 5130 | 47 | 86.73 | 66.826784 | live |
| 4 | 0.65 | 5201 | 49 | 75.48 | 73.161356 | live |
| 5 | 0.78 | 5278 | 65 | 83.35 | 76.786069 | live |
| 6 | 0.54 | 5366 | 52 | 97.24 | 74.415919 | live |
| 7 | 0.54 | 5444 | 45 | 83.59 | 76.654716 | live |
| 8 | 0.55 | 5510 | 49 | 89.56 | 72.419672 | live |
| 9 | 0.56 | 5582 | 47 | 84.25 | 73.473985 | live |
| 10 | 0.60 | 5651 | 49 | 81.81 | 73.569572 | live |
| 11 | 0.49 | 5723 | 46 | 94.06 | 73.002581 | live |
| 12 | 0.64 | 5792 | 45 | 70.15 | 77.288199 | live |
| 13 | 0.74 | 5864 | 53 | 71.97 | 80.847622 | live |
| 14 | 0.52 | 5940 | 44 | 83.94 | 78.521724 | live |
| 15 | 0.81 | 6010 | 62 | 77.01 | 79.945531 | live |

total: 15 turn(s), wall summed 10.69s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.74 | 4991 | 61 | 82.17 | 0 | ram |
| 2 | 0.39 | 5076 | 36 | 92.16 | 0 | ram |
| 3 | 0.48 | 5130 | 47 | 98.15 | 0 | ram |
| 4 | 0.55 | 5201 | 49 | 88.95 | 0 | ram |
| 5 | 0.74 | 5278 | 65 | 88.08 | 0 | ram |
| 6 | 0.47 | 5366 | 52 | 109.64 | 0 | ram |
| 7 | 0.45 | 5444 | 45 | 100.68 | 0 | ram |
| 8 | 0.46 | 5510 | 49 | 106.82 | 0 | ram |
| 9 | 0.48 | 5582 | 47 | 98.31 | 0 | ram |
| 10 | 0.53 | 5651 | 49 | 92.26 | 0 | ram |
| 11 | 0.38 | 5723 | 46 | 122.18 | 0 | ram |
| 12 | 0.51 | 5792 | 45 | 89.14 | 0 | ram |
| 13 | 0.54 | 5864 | 53 | 99.03 | 0 | ram |
| 14 | 0.41 | 5940 | 44 | 107.71 | 0 | ram |
| 15 | 0.71 | 6010 | 62 | 87.61 | 0 | ram |

total: 15 turn(s), wall summed 7.82s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=9.97s | the same prefix again (turn 2, cache hit)=0.46s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 4.17 | 453 | 108.76 | 51% | 4.16, 1.00 |
| 4 | 5.43 | 906 | 166.87 | 78% | 5.43, 1.36, 5.43, 1.32 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 4
- route_ctx: 300000
- gen_avg: 91.39
- gen_last: 55.7
- prefill_avg: 2984.18
- prefill_last: 281.58
- cache_pct: 85.2
- spec_pct: 73.5
- tau: 1.87
- kv_pct: 0
- kv_peak: 27445
- tok_prompt: 64926
- tok_cached: 373674
- tok_pred: 9162
- q_proc: 0
- q_def: 0
- lookup_pct: 60.81
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
