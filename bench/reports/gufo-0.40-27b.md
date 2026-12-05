# bench gufo 0.40 — profile 27b

- date: 2026-12-05T19:29:36+0300 | engine: gufo (version 0.40)
- profile: 27b | model: qwen3.8-27b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.14 | 56 | 155 | 72.51 |
| 2 | 2.08 | 56 | 155 | 74.41 |
| 3 | 2.11 | 56 | 155 | 73.55 |

median: wall 2.11s | decode 73.55 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 14.59 | 21 | 400 | 27.41 |
| 2 | 14.31 | 21 | 400 | 27.94 |
| 3 | 14.34 | 21 | 400 | 27.90 |

median: wall 14.34s | decode 27.90 tok/s (over 3 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 9.29 | 4951 | 21 | 2.26 | 8660.020056 | none |
| 2 | 0.50 | 4998 | 13 | 26.02 | 278.63137900000004 | live |
| 3 | 0.71 | 5031 | 22 | 30.89 | 282.4803 | live |
| 4 | 0.90 | 5079 | 23 | 25.55 | 283.18976399999997 | live |
| 5 | 0.72 | 5132 | 21 | 29.10 | 284.026875 | live |
| 6 | 0.82 | 5178 | 23 | 28.04 | 281.212641 | live |
| 7 | 0.82 | 5229 | 25 | 30.39 | 280.947431 | live |
| 8 | 0.61 | 5277 | 14 | 23.00 | 278.445696 | live |
| 9 | 0.71 | 5316 | 21 | 29.62 | 280.171412 | live |
| 10 | 0.71 | 5361 | 22 | 30.79 | 280.129585 | live |
| 11 | 0.74 | 5408 | 24 | 32.50 | 285.32665199999997 | live |
| 12 | 0.61 | 5457 | 18 | 29.25 | 281.057765 | live |
| 13 | 0.72 | 5504 | 23 | 32.00 | 282.804891 | live |
| 14 | 0.72 | 5552 | 20 | 27.73 | 282.567661 | live |
| 15 | 0.71 | 5600 | 21 | 29.45 | 283.344531 | live |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 19.30s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=50.47s turn2=1.45s reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 13.35 | 455 | 34.08 | 46% | 11.19, 13.35 |
| 4 | 26.36 | 910 | 34.52 | 47% | 13.19, 2.09, 24.28, 26.36 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 1
- route_ctx: 262144
- gen_avg: 35.23
- gen_last: 74.78
- prefill_avg: 529.6
- prefill_last: 54.93
- cache_pct: 75.81
- spec_pct: 50.96
- tau: 2.33
- kv_pct: 0
- kv_peak: 27266
- tok_prompt: 32489
- tok_cached: 101823
- tok_pred: 3548
- q_proc: 0
- q_def: 0
- lookup_pct: 57.14
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
