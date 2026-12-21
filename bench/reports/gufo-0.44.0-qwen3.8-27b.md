# bench gufo 0.44.0 — profile qwen3.8-27b

- date: 2026-12-22T01:07:40+0300 | engine: gufo (version 0.44.0)
- profile: qwen3.8-27b | model: qwen3.8-27b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.38 | 56 | 155 | 65.21 |
| 2 | 2.10 | 56 | 155 | 73.72 |
| 3 | 2.10 | 56 | 155 | 73.94 |

median: wall 2.10s | decode 73.72 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 14.64 | 21 | 400 | 27.33 |
| 2 | 14.36 | 21 | 400 | 27.85 |
| 3 | 14.35 | 21 | 400 | 27.87 |

median: wall 14.36s | decode 27.85 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 9.30 | 4980 | 21 | 2.26 | 8667.227959 | none |
| 2 | 0.51 | 5027 | 13 | 25.39 | 283.471992 | live |
| 3 | 0.73 | 5060 | 22 | 30.29 | 287.481811 | live |
| 4 | 0.90 | 5108 | 25 | 27.69 | 284.421401 | live |
| 5 | 0.73 | 5163 | 21 | 28.91 | 292.698716 | live |
| 6 | 0.71 | 5209 | 24 | 33.56 | 284.677495 | live |
| 7 | 0.93 | 5261 | 25 | 26.85 | 288.676274 | live |
| 8 | 0.62 | 5309 | 14 | 22.48 | 285.907644 | live |
| 9 | 0.73 | 5348 | 21 | 28.68 | 288.412364 | live |
| 10 | 0.91 | 5393 | 22 | 24.26 | 286.691507 | live |
| 11 | 0.74 | 5440 | 24 | 32.43 | 289.46688900000004 | live |
| 12 | 0.73 | 5489 | 18 | 24.52 | 289.842876 | live |
| 13 | 0.73 | 5536 | 23 | 31.28 | 291.617012 | live |
| 14 | 0.73 | 5584 | 20 | 27.26 | 290.312044 | live |
| 15 | 0.73 | 5632 | 21 | 28.79 | 289.496183 | live |

total: 15 turn(s), wall summed 19.75s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.63 | 4980 | 21 | 33.37 | 0 | ram |
| 2 | 0.22 | 5027 | 13 | 58.75 | 0 | ram |
| 3 | 0.43 | 5060 | 22 | 51.33 | 0 | ram |
| 4 | 0.61 | 5108 | 25 | 40.65 | 0 | ram |
| 5 | 0.43 | 5163 | 21 | 48.99 | 0 | ram |
| 6 | 0.43 | 5209 | 24 | 56.26 | 0 | ram |
| 7 | 0.62 | 5261 | 25 | 40.13 | 0 | ram |
| 8 | 0.32 | 5309 | 14 | 43.26 | 0 | ram |
| 9 | 0.43 | 5348 | 21 | 48.82 | 0 | ram |
| 10 | 0.61 | 5393 | 22 | 36.29 | 0 | ram |
| 11 | 0.43 | 5440 | 24 | 55.52 | 0 | ram |
| 12 | 0.43 | 5489 | 18 | 41.82 | 0 | ram |
| 13 | 0.43 | 5536 | 23 | 53.52 | 0 | ram |
| 14 | 0.43 | 5584 | 20 | 46.61 | 0 | ram |
| 15 | 0.42 | 5632 | 21 | 49.46 | 0 | ram |

total: 15 turn(s), wall summed 6.88s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=53.07s | the same prefix again (turn 2, cache hit)=1.43s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 12.54 | 455 | 36.29 | 49% | 12.54, 3.32 |
| 4 | 18.47 | 910 | 49.28 | 67% | 15.57, 3.08, 18.47, 18.46 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 210000
- gen_avg: 32.77
- gen_last: 53.63
- prefill_avg: 522.77
- prefill_last: 63.08
- cache_pct: 84.63
- spec_pct: 54.67
- tau: 2.43
- kv_pct: 0
- kv_peak: 27431
- tok_prompt: 32970
- tok_cached: 181513
- tok_pred: 4030
- q_proc: 0
- q_def: 0
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
