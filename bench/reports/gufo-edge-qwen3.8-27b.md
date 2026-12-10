# bench gufo edge — profile qwen3.8-27b

- date: 2026-12-10T17:42:18+0300 | engine: gufo (version edge)
- profile: qwen3.8-27b | model: qwen3.8-27b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 5400s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.35 | 56 | 155 | 66.04 |
| 2 | 2.08 | 56 | 155 | 74.52 |
| 3 | 2.10 | 56 | 155 | 73.74 |

median: wall 2.10s | decode 73.74 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 14.37 | 21 | 400 | 27.84 |
| 2 | 14.36 | 21 | 400 | 27.85 |
| 3 | 14.50 | 21 | 400 | 27.58 |

median: wall 14.37s | decode 27.84 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 9.56 | 4980 | 21 | 2.20 | 8809.35266 | none |
| 2 | 0.59 | 5027 | 13 | 21.97 | 368.345445 | live |
| 3 | 0.74 | 5060 | 22 | 29.86 | 302.05987000000005 | live |
| 4 | 0.97 | 5108 | 25 | 25.85 | 334.01873 | live |
| 5 | 0.72 | 5163 | 21 | 29.20 | 284.42891199999997 | live |
| 6 | 0.78 | 5209 | 24 | 30.88 | 329.111901 | live |
| 7 | 0.92 | 5261 | 25 | 27.11 | 286.184063 | live |
| 8 | 0.62 | 5309 | 14 | 22.61 | 281.54495000000003 | live |
| 9 | 0.72 | 5348 | 21 | 29.09 | 281.846848 | live |
| 10 | 0.81 | 5393 | 22 | 27.21 | 279.036934 | live |
| 11 | 0.72 | 5440 | 24 | 33.13 | 279.698088 | live |
| 12 | 0.72 | 5489 | 18 | 25.06 | 280.628622 | live |
| 13 | 0.72 | 5536 | 23 | 31.94 | 282.459043 | live |
| 14 | 0.72 | 5584 | 20 | 27.79 | 280.542073 | live |
| 15 | 0.71 | 5632 | 21 | 29.46 | 283.17892600000005 | live |

total: 15 turn(s), wall summed 20.01s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.63 | 4980 | 21 | 33.43 | 0 | ram |
| 2 | 0.22 | 5027 | 13 | 58.78 | 0 | ram |
| 3 | 0.43 | 5060 | 22 | 51.23 | 0 | ram |
| 4 | 0.62 | 5108 | 25 | 40.40 | 0 | ram |
| 5 | 0.43 | 5163 | 21 | 48.56 | 0 | ram |
| 6 | 0.43 | 5209 | 24 | 55.75 | 0 | ram |
| 7 | 0.63 | 5261 | 25 | 39.81 | 0 | ram |
| 8 | 0.33 | 5309 | 14 | 43.04 | 0 | ram |
| 9 | 0.43 | 5348 | 21 | 48.45 | 0 | ram |
| 10 | 0.53 | 5393 | 22 | 41.84 | 0 | ram |
| 11 | 0.43 | 5440 | 24 | 55.17 | 0 | ram |
| 12 | 0.43 | 5489 | 18 | 41.68 | 0 | ram |
| 13 | 0.43 | 5536 | 23 | 53.57 | 0 | ram |
| 14 | 0.43 | 5584 | 20 | 46.31 | 0 | ram |
| 15 | 0.43 | 5632 | 21 | 49.19 | 0 | ram |

total: 15 turn(s), wall summed 6.83s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=53.58s | the same prefix again (turn 2, cache hit)=1.49s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 12.64 | 455 | 36.00 | 49% | 12.64, 3.37 |
| 4 | 18.04 | 910 | 50.44 | 68% | 18.04, 3.54, 18.04, 3.54 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 210000
- gen_avg: 32.67
- gen_last: 20.7
- prefill_avg: 532.97
- prefill_last: 63.27
- cache_pct: 84.86
- spec_pct: 54.84
- tau: 2.44
- kv_pct: 0
- kv_peak: 27431
- tok_prompt: 32469
- tok_cached: 182014
- tok_pred: 4025
- q_proc: 0
- q_def: 0
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
