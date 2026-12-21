# bench gufo 0.44.0 — profile qwen4-35b

- date: 2026-12-22T01:04:14+0300 | engine: gufo (version 0.44.0)
- profile: qwen4-35b | model: qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 0.77 | 68 | 153 | 199.79 |
| 2 | 0.67 | 68 | 153 | 227.84 |
| 3 | 0.68 | 68 | 153 | 225.93 |

median: wall 0.68s | decode 225.93 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 4.84 | 32 | 400 | 82.66 |
| 2 | 4.68 | 32 | 400 | 85.53 |
| 3 | 4.68 | 32 | 400 | 85.54 |

median: wall 4.68s | decode 85.53 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.13 | 4991 | 56 | 26.25 | 1482.4412670000002 | none |
| 2 | 0.41 | 5071 | 36 | 87.99 | 72.760324 | live |
| 3 | 0.46 | 5125 | 40 | 87.53 | 68.412589 | live |
| 4 | 0.47 | 5189 | 38 | 81.25 | 72.571684 | live |
| 5 | 0.34 | 5255 | 31 | 91.22 | 76.597373 | live |
| 6 | 0.32 | 5309 | 32 | 100.49 | 73.491249 | live |
| 7 | 0.31 | 5367 | 29 | 93.57 | 75.901634 | live |
| 8 | 0.28 | 5417 | 30 | 108.41 | 69.7142 | live |
| 9 | 0.30 | 5470 | 30 | 99.28 | 73.094714 | live |
| 10 | 0.31 | 5522 | 25 | 81.03 | 72.258584 | live |
| 11 | 0.30 | 5570 | 27 | 90.86 | 73.95109 | live |
| 12 | 0.28 | 5620 | 24 | 85.55 | 74.515806 | live |
| 13 | 0.29 | 5671 | 30 | 102.89 | 75.376391 | live |
| 14 | 0.29 | 5724 | 24 | 83.74 | 73.511986 | live |
| 15 | 0.24 | 5774 | 26 | 107.50 | 75.067038 | live |

total: 15 turn(s), wall summed 6.72s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.65 | 4991 | 56 | 86.58 | 0 | ram |
| 2 | 0.34 | 5071 | 36 | 104.64 | 0 | ram |
| 3 | 0.39 | 5125 | 40 | 102.03 | 0 | ram |
| 4 | 0.40 | 5189 | 38 | 96.07 | 0 | ram |
| 5 | 0.28 | 5255 | 31 | 112.88 | 0 | ram |
| 6 | 0.27 | 5309 | 32 | 118.85 | 0 | ram |
| 7 | 0.26 | 5367 | 29 | 113.18 | 0 | ram |
| 8 | 0.23 | 5417 | 30 | 129.44 | 0 | ram |
| 9 | 0.23 | 5470 | 30 | 132.12 | 0 | ram |
| 10 | 0.24 | 5522 | 25 | 102.78 | 0 | ram |
| 11 | 0.22 | 5570 | 27 | 121.63 | 0 | ram |
| 12 | 0.21 | 5620 | 24 | 115.96 | 0 | ram |
| 13 | 0.21 | 5671 | 30 | 141.50 | 0 | ram |
| 14 | 0.20 | 5724 | 24 | 116.98 | 0 | ram |
| 15 | 0.19 | 5774 | 26 | 139.48 | 0 | ram |

total: 15 turn(s), wall summed 4.31s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=10.17s | the same prefix again (turn 2, cache hit)=0.38s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 3.96 | 453 | 114.49 | 51% | 3.96, 0.84 |
| 4 | 4.67 | 906 | 194.11 | 86% | 4.67, 1.03, 4.67, 1.04 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 4
- route_ctx: 300000
- gen_avg: 100.94
- gen_last: 64.71
- prefill_avg: 2864.92
- prefill_last: 295.98
- cache_pct: 84.87
- spec_pct: 73.35
- tau: 1.89
- kv_pct: 0
- kv_peak: 27440
- tok_prompt: 32937
- tok_cached: 184745
- tok_pred: 4346
- q_proc: 0
- q_def: 0
- lookup_pct: 14.29
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
