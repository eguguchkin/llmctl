# bench gufo 0.44.0 — profile flash

- date: 2026-12-22T01:36:25+0300 | engine: gufo (version 0.44.0)
- profile: flash | model: qwen3.8-flash-next
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.54 | 56 | 165 | 106.99 |
| 2 | 1.42 | 56 | 165 | 116.42 |
| 3 | 1.41 | 56 | 165 | 116.85 |

median: wall 1.42s | decode 116.42 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 7.77 | 21 | 400 | 51.49 |
| 2 | 7.59 | 21 | 400 | 52.69 |
| 3 | 7.49 | 21 | 400 | 53.40 |

median: wall 7.59s | decode 52.69 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.21 | 4980 | 25 | 7.78 | 2848.6215970000003 | none |
| 2 | 0.45 | 5031 | 20 | 44.16 | 129.286842 | live |
| 3 | 0.39 | 5071 | 22 | 55.81 | 117.02325 | live |
| 4 | 0.46 | 5119 | 20 | 43.39 | 136.125743 | live |
| 5 | 0.41 | 5169 | 25 | 60.78 | 143.187828 | live |
| 6 | 0.45 | 5219 | 26 | 58.36 | 133.08549 | live |
| 7 | 0.42 | 5273 | 18 | 42.57 | 139.682384 | live |
| 8 | 0.33 | 5314 | 14 | 41.97 | 130.989307 | live |
| 9 | 0.40 | 5353 | 21 | 52.55 | 131.134676 | live |
| 10 | 0.34 | 5398 | 17 | 50.13 | 135.54632 | live |
| 11 | 0.42 | 5440 | 26 | 62.51 | 136.230447 | live |
| 12 | 0.35 | 5491 | 20 | 56.29 | 139.109772 | live |
| 13 | 0.47 | 5540 | 23 | 49.33 | 146.183619 | live |
| 14 | 0.36 | 5588 | 20 | 55.38 | 136.470382 | live |
| 15 | 0.35 | 5636 | 12 | 34.26 | 139.797256 | live |

total: 15 turn(s), wall summed 8.82s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.34 | 4980 | 25 | 73.74 | 0 | ram |
| 2 | 0.34 | 5031 | 20 | 58.38 | 0 | ram |
| 3 | 0.28 | 5071 | 22 | 77.67 | 0 | ram |
| 4 | 0.29 | 5119 | 20 | 68.57 | 0 | ram |
| 5 | 0.27 | 5169 | 25 | 92.25 | 0 | ram |
| 6 | 0.32 | 5219 | 26 | 80.75 | 0 | ram |
| 7 | 0.28 | 5273 | 18 | 64.08 | 0 | ram |
| 8 | 0.20 | 5314 | 14 | 68.67 | 0 | ram |
| 9 | 0.28 | 5353 | 21 | 76.39 | 0 | ram |
| 10 | 0.21 | 5398 | 17 | 81.84 | 0 | ram |
| 11 | 0.28 | 5440 | 26 | 91.35 | 0 | ram |
| 12 | 0.22 | 5491 | 20 | 90.16 | 0 | ram |
| 13 | 0.32 | 5540 | 23 | 72.82 | 0 | ram |
| 14 | 0.23 | 5588 | 20 | 88.19 | 0 | ram |
| 15 | 0.22 | 5636 | 12 | 54.76 | 0 | ram |

total: 15 turn(s), wall summed 4.09s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=14.70s | the same prefix again (turn 2, cache hit)=0.73s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 6.70 | 465 | 69.46 | 60% | 6.69, 1.84 |
| 4 | 10.65 | 930 | 87.32 | 75% | 9.01, 1.81, 10.65, 3.57 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 262144
- gen_avg: 59.31
- gen_last: 42.43
- prefill_avg: 1615.16
- prefill_last: 185.07
- cache_pct: 84.84
- spec_pct: 69.14
- tau: 2.27
- kv_pct: 0
- kv_peak: 27136
- tok_prompt: 32506
- tok_cached: 181855
- tok_pred: 3785
- q_proc: 0
- q_def: 0
- lookup_pct: 52.38
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
