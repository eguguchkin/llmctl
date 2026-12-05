# bench gufo 0.40 — profile 27b-parallel

- date: 2026-12-05T19:32:41+0300 | engine: gufo (version 0.40)
- profile: 27b-parallel | model: qwen3.8-27b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.14 | 56 | 155 | 72.33 |
| 2 | 2.10 | 56 | 155 | 73.90 |
| 3 | 2.13 | 56 | 155 | 72.87 |

median: wall 2.13s | decode 72.87 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 14.60 | 21 | 400 | 27.40 |
| 2 | 14.34 | 21 | 400 | 27.90 |
| 3 | 14.34 | 21 | 400 | 27.90 |

median: wall 14.34s | decode 27.90 tok/s (over 3 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 9.31 | 4951 | 21 | 2.26 | 8673.815621 | none |
| 2 | 0.50 | 4998 | 13 | 25.92 | 280.137469 | live |
| 3 | 0.71 | 5031 | 22 | 31.09 | 280.487458 | live |
| 4 | 0.90 | 5079 | 23 | 25.55 | 283.676165 | live |
| 5 | 0.73 | 5132 | 21 | 28.93 | 286.085349 | live |
| 6 | 0.82 | 5178 | 23 | 27.96 | 279.89862700000003 | live |
| 7 | 0.82 | 5229 | 25 | 30.37 | 279.789034 | live |
| 8 | 0.61 | 5277 | 14 | 22.91 | 278.484418 | live |
| 9 | 0.71 | 5316 | 21 | 29.50 | 280.680845 | live |
| 10 | 0.71 | 5361 | 22 | 30.76 | 279.501451 | live |
| 11 | 0.73 | 5408 | 24 | 33.07 | 281.277802 | live |
| 12 | 0.62 | 5457 | 18 | 29.21 | 282.452999 | live |
| 13 | 0.72 | 5504 | 23 | 31.97 | 283.01498 | live |
| 14 | 0.72 | 5552 | 20 | 27.72 | 285.16524300000003 | live |
| 15 | 0.71 | 5600 | 21 | 29.44 | 284.547468 | live |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 19.33s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=50.64s turn2=1.36s reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 12.58 | 455 | 36.18 | 50% | 12.58, 3.20 |
| 4 | 19.50 | 910 | 46.66 | 64% | 16.33, 3.08, 19.50, 6.02 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 210000
- gen_avg: 31.59
- gen_last: 22.27
- prefill_avg: 528.61
- prefill_last: 54.74
- cache_pct: 75.81
- spec_pct: 52.44
- tau: 2.29
- kv_pct: 0
- kv_peak: 27259
- tok_prompt: 32489
- tok_cached: 101823
- tok_pred: 3536
- q_proc: 0
- q_def: 0
- lookup_pct: 57.14
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
