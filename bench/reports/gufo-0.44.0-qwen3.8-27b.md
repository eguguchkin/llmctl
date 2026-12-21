# bench gufo 0.44.0 — profile qwen3.8-27b

- date: 2026-12-22T01:41:25+0300 | engine: gufo (version 0.44.0)
- profile: qwen3.8-27b | model: qwen3.8-27b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.27 | 56 | 155 | 68.23 |
| 2 | 2.09 | 56 | 155 | 74.07 |
| 3 | 2.13 | 56 | 155 | 72.80 |

median: wall 2.13s | decode 72.80 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 14.69 | 21 | 400 | 27.24 |
| 2 | 14.36 | 21 | 400 | 27.85 |
| 3 | 14.42 | 21 | 400 | 27.73 |

median: wall 14.42s | decode 27.73 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 9.29 | 4980 | 21 | 2.26 | 8661.339662 | none |
| 2 | 0.50 | 5027 | 13 | 26.01 | 279.653962 | live |
| 3 | 0.72 | 5060 | 22 | 30.53 | 286.064761 | live |
| 4 | 0.91 | 5108 | 25 | 27.49 | 288.685586 | live |
| 5 | 0.73 | 5163 | 21 | 28.70 | 295.082808 | live |
| 6 | 0.72 | 5209 | 24 | 33.26 | 288.809385 | live |
| 7 | 0.92 | 5261 | 25 | 27.25 | 285.40546800000004 | live |
| 8 | 0.62 | 5309 | 14 | 22.74 | 283.435698 | live |
| 9 | 0.73 | 5348 | 21 | 28.63 | 287.943159 | live |
| 10 | 0.83 | 5393 | 22 | 26.63 | 287.970301 | live |
| 11 | 0.73 | 5440 | 24 | 32.69 | 288.75411199999996 | live |
| 12 | 0.73 | 5489 | 18 | 24.53 | 289.801333 | live |
| 13 | 0.74 | 5536 | 23 | 31.18 | 290.961763 | live |
| 14 | 0.73 | 5584 | 20 | 27.37 | 288.897869 | live |
| 15 | 0.72 | 5632 | 21 | 29.13 | 288.04274499999997 | live |

total: 15 turn(s), wall summed 19.63s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.63 | 4980 | 21 | 33.51 | 0 | ram |
| 2 | 0.22 | 5027 | 13 | 59.13 | 0 | ram |
| 3 | 0.43 | 5060 | 22 | 51.10 | 0 | ram |
| 4 | 0.62 | 5108 | 25 | 40.61 | 0 | ram |
| 5 | 0.43 | 5163 | 21 | 49.04 | 0 | ram |
| 6 | 0.43 | 5209 | 24 | 56.25 | 0 | ram |
| 7 | 0.63 | 5261 | 25 | 39.93 | 0 | ram |
| 8 | 0.32 | 5309 | 14 | 43.34 | 0 | ram |
| 9 | 0.43 | 5348 | 21 | 48.69 | 0 | ram |
| 10 | 0.52 | 5393 | 22 | 42.27 | 0 | ram |
| 11 | 0.43 | 5440 | 24 | 55.68 | 0 | ram |
| 12 | 0.43 | 5489 | 18 | 42.09 | 0 | ram |
| 13 | 0.43 | 5536 | 23 | 53.26 | 0 | ram |
| 14 | 0.43 | 5584 | 20 | 46.58 | 0 | ram |
| 15 | 0.42 | 5632 | 21 | 49.73 | 0 | ram |

total: 15 turn(s), wall summed 6.79s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=53.41s | the same prefix again (turn 2, cache hit)=1.43s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 12.53 | 455 | 36.32 | 50% | 12.52, 3.31 |
| 4 | 19.52 | 910 | 46.62 | 64% | 16.34, 3.08, 19.52, 6.03 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 210000
- gen_avg: 33.0
- gen_last: 22.25
- prefill_avg: 535.93
- prefill_last: 62.42
- cache_pct: 84.86
- spec_pct: 54.43
- tau: 2.43
- kv_pct: 0
- kv_peak: 27432
- tok_prompt: 32469
- tok_cached: 182015
- tok_pred: 4031
- q_proc: 0
- q_def: 0
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
