# bench gufo edge — profile flash

- date: 2026-12-10T17:45:17+0300 | engine: gufo (version edge)
- profile: flash | model: qwen3.8-flash-next
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 5400s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.94 | 56 | 165 | 85.05 |
| 2 | 1.50 | 56 | 165 | 110.15 |
| 3 | 1.53 | 56 | 165 | 107.98 |

median: wall 1.53s | decode 107.98 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 8.31 | 21 | 400 | 48.14 |
| 2 | 7.68 | 21 | 400 | 52.06 |
| 3 | 7.90 | 21 | 400 | 50.60 |

median: wall 7.90s | decode 50.60 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.85 | 4980 | 25 | 6.49 | 3189.911421 | none |
| 2 | 0.67 | 5031 | 20 | 29.81 | 212.8396 | live |
| 3 | 0.45 | 5071 | 22 | 48.62 | 116.46921 | live |
| 4 | 0.58 | 5119 | 20 | 34.28 | 133.611704 | live |
| 5 | 0.41 | 5169 | 25 | 60.64 | 144.038567 | live |
| 6 | 0.50 | 5219 | 26 | 52.13 | 141.829416 | live |
| 7 | 0.41 | 5273 | 18 | 43.74 | 138.544911 | live |
| 8 | 0.35 | 5314 | 14 | 39.62 | 137.848682 | live |
| 9 | 0.38 | 5353 | 21 | 54.81 | 130.48397 | live |
| 10 | 0.38 | 5398 | 17 | 45.11 | 134.510298 | live |
| 11 | 0.41 | 5440 | 26 | 63.43 | 136.286889 | live |
| 12 | 0.37 | 5491 | 20 | 54.35 | 138.821744 | live |
| 13 | 0.51 | 5540 | 23 | 45.56 | 152.368367 | live |
| 14 | 0.38 | 5588 | 20 | 52.43 | 136.470068 | live |
| 15 | 0.39 | 5636 | 12 | 31.11 | 139.435611 | live |

total: 15 turn(s), wall summed 10.04s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.43 | 4980 | 25 | 57.91 | 0 | ram |
| 2 | 0.57 | 5031 | 20 | 35.35 | 0 | ram |
| 3 | 0.39 | 5071 | 22 | 56.21 | 0 | ram |
| 4 | 0.57 | 5119 | 20 | 35.16 | 0 | ram |
| 5 | 0.66 | 5169 | 25 | 37.79 | 0 | ram |
| 6 | 0.46 | 5219 | 26 | 56.72 | 0 | ram |
| 7 | 0.35 | 5273 | 18 | 50.72 | 0 | ram |
| 8 | 0.47 | 5314 | 14 | 30.07 | 0 | ram |
| 9 | 0.57 | 5353 | 21 | 36.77 | 0 | ram |
| 10 | 1.00 | 5398 | 17 | 16.98 | 0 | ram |
| 11 | 4.88 | 5440 | 26 | 5.33 | 0 | ram |
| 12 | 3.46 | 5491 | 20 | 5.78 | 0 | ram |
| 13 | 1.42 | 5540 | 23 | 16.20 | 0 | ram |
| 14 | 1.71 | 5588 | 20 | 11.71 | 0 | ram |
| 15 | 1.05 | 5636 | 12 | 11.39 | 0 | ram |

total: 15 turn(s), wall summed 17.99s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=15.88s | the same prefix again (turn 2, cache hit)=0.69s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 8.10 | 465 | 57.43 | 53% | 8.10, 2.31 |
| 4 | 13.18 | 930 | 70.55 | 65% | 9.64, 12.65, 13.18, 2.10 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 262144
- gen_avg: 44.33
- gen_last: 29.79
- prefill_avg: 1497.52
- prefill_last: 170.18
- cache_pct: 84.62
- spec_pct: 69.32
- tau: 2.23
- kv_pct: 0
- kv_peak: 27129
- tok_prompt: 32970
- tok_cached: 181391
- tok_pred: 3778
- q_proc: 0
- q_def: 0
- lookup_pct: 61.9
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
