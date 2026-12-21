# bench gufo 0.44.0 — profile qwen4-35b

- date: 2026-12-22T01:38:00+0300 | engine: gufo (version 0.44.0)
- profile: qwen4-35b | model: qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 0.75 | 68 | 153 | 203.68 |
| 2 | 0.67 | 68 | 153 | 227.61 |
| 3 | 0.68 | 68 | 153 | 226.48 |

median: wall 0.68s | decode 226.48 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 4.85 | 32 | 400 | 82.48 |
| 2 | 4.68 | 32 | 400 | 85.47 |
| 3 | 4.68 | 32 | 400 | 85.52 |

median: wall 4.68s | decode 85.47 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.20 | 4991 | 57 | 25.90 | 1488.655296 | none |
| 2 | 0.43 | 5072 | 37 | 85.44 | 70.957851 | live |
| 3 | 0.46 | 5127 | 40 | 86.72 | 68.347804 | live |
| 4 | 0.49 | 5191 | 42 | 84.82 | 72.569546 | live |
| 5 | 0.39 | 5261 | 35 | 90.55 | 75.818496 | live |
| 6 | 0.54 | 5319 | 52 | 95.56 | 71.015277 | live |
| 7 | 0.50 | 5397 | 45 | 90.12 | 75.764396 | live |
| 8 | 0.26 | 5463 | 30 | 115.62 | 71.012642 | live |
| 9 | 0.35 | 5516 | 35 | 100.24 | 73.286365 | live |
| 10 | 0.46 | 5573 | 41 | 88.50 | 73.93737 | live |
| 11 | 0.32 | 5637 | 27 | 83.33 | 74.672943 | live |
| 12 | 0.45 | 5687 | 40 | 88.27 | 73.544142 | live |
| 13 | 0.36 | 5754 | 35 | 97.20 | 78.493823 | live |
| 14 | 0.29 | 5812 | 25 | 86.54 | 74.673805 | live |
| 15 | 0.47 | 5863 | 41 | 86.97 | 75.614889 | live |

total: 15 turn(s), wall summed 7.99s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.72 | 4991 | 57 | 79.33 | 0 | ram |
| 2 | 0.37 | 5072 | 37 | 99.88 | 0 | ram |
| 3 | 0.40 | 5127 | 40 | 100.71 | 0 | ram |
| 4 | 0.44 | 5191 | 42 | 95.86 | 0 | ram |
| 5 | 0.35 | 5261 | 35 | 101.21 | 0 | ram |
| 6 | 0.49 | 5319 | 52 | 105.08 | 0 | ram |
| 7 | 0.45 | 5397 | 45 | 100.46 | 0 | ram |
| 8 | 0.19 | 5463 | 30 | 157.17 | 0 | ram |
| 9 | 0.29 | 5516 | 35 | 120.34 | 0 | ram |
| 10 | 0.40 | 5573 | 41 | 101.52 | 0 | ram |
| 11 | 0.25 | 5637 | 27 | 108.40 | 0 | ram |
| 12 | 0.38 | 5687 | 40 | 105.62 | 0 | ram |
| 13 | 0.31 | 5754 | 35 | 111.98 | 0 | ram |
| 14 | 0.21 | 5812 | 25 | 121.23 | 0 | ram |
| 15 | 0.44 | 5863 | 41 | 93.77 | 0 | ram |

total: 15 turn(s), wall summed 5.68s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=10.12s | the same prefix again (turn 2, cache hit)=0.60s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 3.97 | 453 | 114.01 | 50% | 3.97, 0.83 |
| 4 | 4.67 | 906 | 193.87 | 86% | 4.67, 1.04, 4.67, 1.04 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 4
- route_ctx: 300000
- gen_avg: 99.62
- gen_last: 64.66
- prefill_avg: 2962.2
- prefill_last: 296.28
- cache_pct: 85.15
- spec_pct: 72.51
- tau: 1.86
- kv_pct: 0
- kv_peak: 27457
- tok_prompt: 32493
- tok_cached: 186365
- tok_pred: 4571
- q_proc: 0
- q_def: 0
- lookup_pct: 20.83
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
