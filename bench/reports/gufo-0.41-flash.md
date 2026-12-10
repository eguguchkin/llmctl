# bench gufo 0.41 — profile flash

- date: 2026-12-10T18:06:42+0300 | engine: gufo (version 0.41)
- profile: flash | model: qwen3.8-flash-next
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 5400s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.43 | 56 | 165 | 115.81 |
| 2 | 1.44 | 56 | 165 | 114.83 |
| 3 | 1.43 | 56 | 165 | 115.40 |

median: wall 1.43s | decode 115.40 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 7.57 | 21 | 400 | 52.85 |
| 2 | 7.54 | 21 | 400 | 53.01 |
| 3 | 7.57 | 21 | 400 | 52.85 |

median: wall 7.57s | decode 52.85 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.20 | 4980 | 25 | 7.80 | 2841.3926880000004 | none |
| 2 | 0.31 | 5031 | 13 | 41.45 | 130.838026 | live |
| 3 | 0.41 | 5064 | 22 | 53.78 | 122.698148 | live |
| 4 | 0.55 | 5112 | 25 | 45.42 | 135.200175 | live |
| 5 | 0.42 | 5167 | 21 | 50.37 | 142.852511 | live |
| 6 | 0.40 | 5213 | 24 | 59.97 | 135.642124 | live |
| 7 | 0.51 | 5265 | 25 | 49.22 | 138.193381 | live |
| 8 | 0.33 | 5313 | 14 | 42.32 | 131.545126 | live |
| 9 | 0.36 | 5352 | 21 | 58.84 | 135.311462 | live |
| 10 | 0.41 | 5397 | 22 | 53.27 | 134.632955 | live |
| 11 | 0.42 | 5444 | 24 | 57.27 | 136.720773 | live |
| 12 | 0.41 | 5493 | 20 | 49.17 | 139.611527 | live |
| 13 | 0.37 | 5542 | 23 | 62.64 | 144.899883 | live |
| 14 | 0.41 | 5590 | 21 | 51.16 | 136.204286 | live |
| 15 | 0.38 | 5639 | 21 | 55.87 | 142.421773 | live |

total: 15 turn(s), wall summed 8.88s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.45 | 4980 | 25 | 55.96 | 85.092419 | ram |
| 2 | 0.27 | 5031 | 13 | 47.84 | 0 | disk |
| 3 | 0.40 | 5064 | 22 | 54.65 | 87.678931 | ram |
| 4 | 0.51 | 5112 | 25 | 48.78 | 89.061251 | ram |
| 5 | 0.39 | 5167 | 21 | 54.07 | 85.916496 | ram |
| 6 | 0.29 | 5213 | 24 | 81.88 | 0 | ram |
| 7 | 0.39 | 5265 | 25 | 63.85 | 0 | ram |
| 8 | 0.22 | 5313 | 14 | 63.88 | 0 | ram |
| 9 | 0.24 | 5352 | 21 | 86.48 | 0 | ram |
| 10 | 0.29 | 5397 | 22 | 74.52 | 0 | ram |
| 11 | 0.30 | 5444 | 24 | 79.86 | 0 | ram |
| 12 | 0.29 | 5493 | 20 | 69.96 | 0 | ram |
| 13 | 0.24 | 5542 | 23 | 94.92 | 0 | ram |
| 14 | 0.29 | 5590 | 21 | 71.98 | 0 | ram |
| 15 | 0.25 | 5639 | 21 | 85.34 | 0 | ram |

total: 15 turn(s), wall summed 4.83s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=14.90s | the same prefix again (turn 2, cache hit)=0.81s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 6.82 | 465 | 68.23 | 59% | 6.81, 1.89 |
| 4 | 8.82 | 930 | 105.39 | 91% | 7.09, 8.82, 7.09, 8.82 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 262144
- gen_avg: 59.16
- gen_last: 95.67
- prefill_avg: 1587.35
- prefill_last: 183.77
- cache_pct: 84.72
- spec_pct: 69.27
- tau: 2.23
- kv_pct: 0
- kv_peak: 27139
- tok_prompt: 65442
- tok_cached: 362792
- tok_pred: 7563
- q_proc: 0
- q_def: 0
- lookup_pct: 51.02
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
