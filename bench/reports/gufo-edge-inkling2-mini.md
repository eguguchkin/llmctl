# bench gufo edge — profile inkling2-mini

- date: 2026-12-10T17:47:46+0300 | engine: gufo (version edge)
- profile: inkling2-mini | model: inkling-2-mini
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 5400s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 3.50 | 65 | 400 | 114.23 |
| 2 | 3.33 | 65 | 400 | 120.10 |
| 3 | 3.35 | 65 | 400 | 119.24 |

median: wall 3.35s | decode 119.24 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 5.79 | 23 | 400 | 69.07 |
| 2 | 5.80 | 23 | 400 | 68.93 |
| 3 | 5.77 | 23 | 400 | 69.31 |

median: wall 5.79s | decode 69.07 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.24 | 5175 | 107 | 33.02 | 2025.9887679999997 | none |
| 2 | 1.18 | 5218 | 100 | 84.77 | 113.792421 | ram |
| 3 | 1.17 | 5259 | 91 | 77.77 | 109.073951 | ram |
| 4 | 1.75 | 5299 | 128 | 72.99 | 107.341001 | ram |
| 5 | 1.72 | 5330 | 123 | 71.42 | 103.898074 | ram |
| 6 | 1.17 | 5369 | 89 | 75.83 | 111.820078 | ram |
| 7 | 1.08 | 5414 | 87 | 80.61 | 112.411633 | ram |
| 8 | 1.75 | 5455 | 116 | 66.09 | 110.112314 | ram |
| 9 | 1.51 | 5486 | 128 | 84.60 | 103.357262 | ram |
| 10 | 1.61 | 5526 | 128 | 79.39 | 111.422933 | ram |
| 11 | 1.31 | 5562 | 106 | 80.86 | 109.100741 | ram |
| 12 | 1.06 | 5605 | 75 | 70.46 | 113.845811 | ram |
| 13 | 1.58 | 5643 | 128 | 80.74 | 108.552485 | ram |
| 14 | 1.77 | 5788 | 128 | 72.44 | 162.386814 | ram |
| 15 | 1.33 | 5830 | 96 | 72.30 | 115.160255 | ram |

total: 15 turn(s), wall summed 23.25s
turn(s) 13 ended in the reasoning span (answer_source=reasoning): the wall and the usage are the turn's, the carried answer is the thought

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.18 | 5175 | 107 | 90.91 | 0 | ram |
| 2 | 1.13 | 5218 | 100 | 88.23 | 0 | ram |
| 3 | 1.06 | 5259 | 91 | 86.02 | 0 | ram |
| 4 | 1.63 | 5299 | 128 | 78.31 | 0 | ram |
| 5 | 1.61 | 5330 | 123 | 76.42 | 0 | ram |
| 6 | 1.06 | 5369 | 89 | 84.06 | 0 | ram |
| 7 | 0.89 | 5414 | 87 | 97.95 | 0 | ram |
| 8 | 1.65 | 5455 | 116 | 70.26 | 0 | ram |
| 9 | 1.40 | 5486 | 128 | 91.20 | 0 | ram |
| 10 | 1.50 | 5526 | 128 | 85.63 | 0 | ram |
| 11 | 1.15 | 5562 | 106 | 92.28 | 0 | ram |
| 12 | 0.95 | 5605 | 75 | 79.08 | 0 | ram |
| 13 | 1.46 | 5643 | 128 | 87.63 | 0 | ram |
| 14 | 1.60 | 5788 | 128 | 80.11 | 0 | ram |
| 15 | 1.25 | 5830 | 96 | 76.67 | 0 | ram |

total: 15 turn(s), wall summed 19.52s
turn(s) 13 ended in the reasoning span (answer_source=reasoning): the wall and the usage are the turn's, the carried answer is the thought

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=15.07s | the same prefix again (turn 2, cache hit)=1.97s | reuse=ram — turn 2 answered in the reasoning span

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 5.81 | 600 | 103.25 | 87% | 5.81, 3.97 |
| 4 | 8.94 | 1200 | 134.31 | 113% | 5.00, 8.93, 5.00, 8.91 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 262144
- gen_avg: 79.82
- gen_last: 76.51
- prefill_avg: 2156.33
- prefill_last: 463.23
- cache_pct: 84.94
- spec_pct: 70.56
- tau: 2.25
- kv_pct: 0
- kv_peak: 27358
- tok_prompt: 32970
- tok_cached: 185961
- tok_pred: 8261
- q_proc: 0
- q_def: 0
- lookup_pct: 53.32
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
