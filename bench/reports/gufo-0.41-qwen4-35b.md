# bench gufo 0.41 — profile qwen4-35b

- date: 2026-12-10T18:03:04+0300 | engine: gufo (version 0.41)
- profile: qwen4-35b | model: qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 5400s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 0.72 | 68 | 153 | 213.25 |
| 2 | 0.72 | 68 | 153 | 212.56 |
| 3 | 0.71 | 68 | 153 | 214.15 |

median: wall 0.72s | decode 213.25 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 4.76 | 32 | 400 | 84.10 |
| 2 | 4.85 | 32 | 400 | 82.52 |
| 3 | 4.81 | 32 | 400 | 83.16 |

median: wall 4.81s | decode 83.16 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.19 | 4991 | 54 | 24.66 | 1525.18413 | none |
| 2 | 0.48 | 5069 | 38 | 79.84 | 83.591209 | live |
| 3 | 0.73 | 5125 | 50 | 68.66 | 68.727777 | live |
| 4 | 0.49 | 5199 | 42 | 84.80 | 73.741875 | live |
| 5 | 0.39 | 5269 | 35 | 90.31 | 75.918285 | live |
| 6 | 0.51 | 5327 | 49 | 95.52 | 73.875131 | live |
| 7 | 0.54 | 5402 | 47 | 87.58 | 76.103229 | live |
| 8 | 0.28 | 5470 | 30 | 105.71 | 72.469859 | live |
| 9 | 0.37 | 5523 | 35 | 93.67 | 72.753815 | live |
| 10 | 0.54 | 5580 | 37 | 68.09 | 73.612755 | live |
| 11 | 0.33 | 5640 | 27 | 82.43 | 73.916088 | live |
| 12 | 0.54 | 5690 | 40 | 73.92 | 76.75218 | live |
| 13 | 0.50 | 5757 | 47 | 93.67 | 79.870066 | live |
| 14 | 0.42 | 5827 | 34 | 79.92 | 77.123839 | live |
| 15 | 0.48 | 5887 | 41 | 85.15 | 81.934611 | live |

total: 15 turn(s), wall summed 8.81s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.61 | 4991 | 54 | 88.90 | 0 | ram |
| 2 | 0.41 | 5069 | 38 | 93.38 | 0 | ram |
| 3 | 0.53 | 5125 | 50 | 93.96 | 0 | ram |
| 4 | 0.42 | 5199 | 42 | 100.87 | 0 | ram |
| 5 | 0.34 | 5269 | 35 | 101.83 | 0 | ram |
| 6 | 0.46 | 5327 | 49 | 107.33 | 0 | ram |
| 7 | 0.45 | 5402 | 47 | 104.57 | 0 | ram |
| 8 | 0.23 | 5470 | 30 | 130.88 | 0 | ram |
| 9 | 0.29 | 5523 | 35 | 119.21 | 0 | ram |
| 10 | 0.43 | 5580 | 37 | 86.29 | 0 | ram |
| 11 | 0.27 | 5640 | 27 | 99.44 | 0 | ram |
| 12 | 0.44 | 5690 | 40 | 91.15 | 0 | ram |
| 13 | 0.45 | 5757 | 47 | 104.61 | 0 | ram |
| 14 | 0.37 | 5827 | 34 | 91.96 | 0 | ram |
| 15 | 0.41 | 5887 | 41 | 99.82 | 0 | ram |

total: 15 turn(s), wall summed 6.10s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=10.66s | the same prefix again (turn 2, cache hit)=0.45s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 4.15 | 453 | 109.18 | 51% | 4.15, 1.02 |
| 4 | 5.71 | 906 | 158.72 | 74% | 5.71, 1.36, 5.67, 1.35 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 4
- route_ctx: 300000
- gen_avg: 92.07
- gen_last: 53.23
- prefill_avg: 2874.61
- prefill_last: 286.24
- cache_pct: 85.04
- spec_pct: 74.47
- tau: 1.93
- kv_pct: 0
- kv_peak: 27440
- tok_prompt: 65370
- tok_cached: 371626
- tok_pred: 8882
- q_proc: 0
- q_def: 0
- lookup_pct: 64.71
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
