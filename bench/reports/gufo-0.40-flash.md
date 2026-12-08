# bench gufo 0.40 — profile flash

- date: 2026-12-08T16:30:27+0300 | engine: gufo (version 0.40)
- profile: flash | model: qwen3.8-flash-next
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 3.16 | 56 | 165 | 52.26 |
| 2 | 1.67 | 56 | 165 | 98.66 |
| 3 | 1.77 | 56 | 165 | 93.01 |

median: wall 1.77s | decode 93.01 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 9.43 | 21 | 400 | 42.42 |
| 2 | 8.05 | 21 | 400 | 49.71 |
| 3 | 8.14 | 21 | 400 | 49.14 |

median: wall 8.14s | decode 49.14 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.50 | 4980 | 25 | 7.15 | 2907.528764 | none |
| 2 | 0.41 | 5031 | 13 | 31.99 | 148.50264 | live |
| 3 | 0.52 | 5064 | 22 | 42.12 | 128.556049 | live |
| 4 | 0.56 | 5112 | 25 | 44.46 | 140.693423 | live |
| 5 | 0.41 | 5167 | 21 | 51.07 | 151.946619 | live |
| 6 | 0.41 | 5213 | 24 | 59.17 | 142.453644 | live |
| 7 | 0.41 | 5265 | 18 | 43.64 | 144.448088 | live |
| 8 | 0.34 | 5306 | 14 | 41.52 | 137.511759 | live |
| 9 | 0.36 | 5345 | 21 | 57.59 | 143.839201 | live |
| 10 | 0.35 | 5390 | 17 | 48.48 | 140.463858 | live |
| 11 | 0.37 | 5432 | 24 | 64.88 | 144.710906 | live |
| 12 | 0.36 | 5481 | 20 | 56.04 | 146.124385 | live |
| 13 | 0.57 | 5530 | 23 | 40.03 | 152.007182 | live |
| 14 | 0.51 | 5578 | 21 | 40.84 | 142.464113 | live |
| 15 | 0.36 | 5627 | 12 | 33.39 | 150.495381 | live |

total: 15 turn(s), wall summed 9.45s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.66 | 4980 | 25 | 37.75 | 0 | ram |
| 2 | 0.36 | 5031 | 13 | 36.37 | 0 | ram |
| 3 | 0.57 | 5064 | 22 | 38.76 | 0 | ram |
| 4 | 0.52 | 5112 | 25 | 48.42 | 0 | ram |
| 5 | 0.56 | 5167 | 21 | 37.58 | 0 | ram |
| 6 | 0.45 | 5213 | 24 | 53.02 | 0 | ram |
| 7 | 0.36 | 5265 | 18 | 49.63 | 0 | ram |
| 8 | 0.60 | 5306 | 14 | 23.32 | 0 | ram |
| 9 | 0.35 | 5345 | 21 | 59.93 | 0 | ram |
| 10 | 0.42 | 5390 | 17 | 40.72 | 0 | ram |
| 11 | 0.26 | 5432 | 24 | 94.01 | 0 | ram |
| 12 | 0.36 | 5481 | 20 | 54.94 | 0 | ram |
| 13 | 0.76 | 5530 | 23 | 30.44 | 0 | ram |
| 14 | 0.29 | 5578 | 21 | 72.93 | 0 | ram |
| 15 | 0.24 | 5627 | 12 | 49.50 | 0 | ram |

total: 15 turn(s), wall summed 6.75s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=15.18s | the same prefix again (turn 2, cache hit)=0.83s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 7.13 | 465 | 65.18 | 70% | 7.13, 1.94 |
| 4 | 8.79 | 930 | 105.82 | 114% | 6.92, 8.75, 6.93, 8.79 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 262144
- gen_avg: 53.91
- gen_last: 89.72
- prefill_avg: 1519.25
- prefill_last: 175.64
- cache_pct: 84.82
- spec_pct: 68.53
- tau: 2.24
- kv_pct: 0
- kv_peak: 27139
- tok_prompt: 32506
- tok_cached: 181653
- tok_pred: 3770
- q_proc: 0
- q_def: 0
- lookup_pct: 76.19
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
