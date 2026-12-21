# bench gufo 0.44.0 — profile flash

- date: 2026-12-22T01:02:40+0300 | engine: gufo (version 0.44.0)
- profile: flash | model: qwen3.8-flash-next
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.97 | 56 | 165 | 83.91 |
| 2 | 1.42 | 56 | 165 | 116.19 |
| 3 | 1.42 | 56 | 165 | 116.04 |

median: wall 1.42s | decode 116.04 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 8.12 | 21 | 400 | 49.24 |
| 2 | 7.63 | 21 | 400 | 52.43 |
| 3 | 7.49 | 21 | 400 | 53.37 |

median: wall 7.63s | decode 52.43 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.46 | 4980 | 25 | 7.22 | 2939.3557389999996 | none |
| 2 | 0.37 | 5031 | 13 | 35.24 | 134.530817 | live |
| 3 | 0.47 | 5064 | 22 | 46.81 | 115.286212 | live |
| 4 | 0.56 | 5112 | 25 | 44.88 | 134.883901 | live |
| 5 | 0.41 | 5167 | 21 | 51.58 | 145.022675 | live |
| 6 | 0.40 | 5213 | 24 | 59.67 | 133.517008 | live |
| 7 | 0.59 | 5265 | 26 | 44.26 | 138.64038 | live |
| 8 | 0.34 | 5314 | 14 | 41.64 | 131.09949 | live |
| 9 | 0.36 | 5353 | 21 | 57.78 | 134.344292 | live |
| 10 | 0.34 | 5398 | 17 | 50.13 | 133.83647 | live |
| 11 | 0.37 | 5440 | 24 | 65.53 | 136.682773 | live |
| 12 | 0.35 | 5489 | 20 | 56.54 | 135.818373 | live |
| 13 | 0.65 | 5538 | 23 | 35.55 | 144.437892 | live |
| 14 | 0.42 | 5586 | 21 | 49.68 | 136.445394 | live |
| 15 | 0.40 | 5635 | 12 | 30.34 | 141.584004 | live |

total: 15 turn(s), wall summed 9.47s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.58 | 4980 | 25 | 42.75 | 0 | ram |
| 2 | 0.29 | 5031 | 13 | 44.34 | 0 | ram |
| 3 | 0.29 | 5064 | 22 | 76.15 | 0 | ram |
| 4 | 0.36 | 5112 | 25 | 69.54 | 0 | ram |
| 5 | 0.27 | 5167 | 21 | 77.40 | 0 | ram |
| 6 | 0.38 | 5213 | 24 | 63.83 | 0 | ram |
| 7 | 0.45 | 5265 | 26 | 57.23 | 0 | ram |
| 8 | 0.21 | 5314 | 14 | 65.98 | 0 | ram |
| 9 | 0.38 | 5353 | 21 | 55.26 | 0 | ram |
| 10 | 0.21 | 5398 | 17 | 80.95 | 0 | ram |
| 11 | 0.24 | 5440 | 24 | 101.34 | 0 | ram |
| 12 | 0.23 | 5489 | 20 | 86.79 | 0 | ram |
| 13 | 0.51 | 5538 | 23 | 45.41 | 0 | ram |
| 14 | 0.29 | 5586 | 21 | 72.41 | 0 | ram |
| 15 | 0.40 | 5635 | 12 | 30.10 | 0 | ram |

total: 15 turn(s), wall summed 5.09s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=14.94s | the same prefix again (turn 2, cache hit)=0.52s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 6.89 | 465 | 67.47 | 58% | 6.89, 1.97 |
| 4 | 8.17 | 930 | 113.87 | 98% | 6.50, 8.17, 6.50, 8.16 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 262144
- gen_avg: 60.56
- gen_last: 100.12
- prefill_avg: 1481.61
- prefill_last: 185.18
- cache_pct: 84.61
- spec_pct: 68.67
- tau: 2.23
- kv_pct: 0
- kv_peak: 27129
- tok_prompt: 32970
- tok_cached: 181317
- tok_pred: 3776
- q_proc: 0
- q_def: 0
- lookup_pct: 50.88
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
