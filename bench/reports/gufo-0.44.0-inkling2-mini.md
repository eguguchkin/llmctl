# bench gufo 0.44.0 — profile inkling2-mini

- date: 2026-12-22T01:43:42+0300 | engine: gufo (version 0.44.0)
- profile: inkling2-mini | model: inkling-2-mini
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 3.63 | 65 | 400 | 110.26 |
| 2 | 3.54 | 65 | 400 | 113.15 |
| 3 | 3.46 | 65 | 400 | 115.64 |

median: wall 3.54s | decode 113.15 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 5.68 | 23 | 400 | 70.46 |
| 2 | 5.57 | 23 | 400 | 71.85 |
| 3 | 5.58 | 23 | 400 | 71.66 |

median: wall 5.58s | decode 71.66 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.31 | 5175 | 108 | 32.64 | 2036.6959829999998 | none |
| 2 | 1.27 | 5218 | 101 | 79.61 | 115.43113 | ram |
| 3 | 1.27 | 5259 | 91 | 71.70 | 109.364931 | ram |
| 4 | 1.71 | 5299 | 128 | 74.81 | 108.086793 | ram |
| 5 | 1.47 | 5337 | 121 | 82.19 | 109.812921 | ram |
| 6 | 1.15 | 5376 | 91 | 79.01 | 111.011382 | ram |
| 7 | 0.94 | 5421 | 77 | 82.30 | 111.234235 | ram |
| 8 | 0.88 | 5463 | 67 | 75.87 | 109.613312 | ram |
| 9 | 1.49 | 5494 | 119 | 79.97 | 104.160308 | ram |
| 10 | 1.36 | 5534 | 112 | 82.13 | 113.012599 | ram |
| 11 | 1.37 | 5580 | 104 | 75.81 | 116.088909 | ram |
| 12 | 1.24 | 5622 | 78 | 62.89 | 115.596808 | ram |
| 13 | 1.69 | 5660 | 128 | 75.70 | 109.871509 | ram |
| 14 | 1.49 | 5805 | 120 | 80.41 | 164.843081 | ram |
| 15 | 1.61 | 5842 | 114 | 70.68 | 111.629807 | ram |

total: 15 turn(s), wall summed 22.26s
turn(s) 13 ended in the reasoning span (answer_source=reasoning): the wall and the usage are the turn's, the carried answer is the thought

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.21 | 5175 | 108 | 89.62 | 0 | ram |
| 2 | 1.13 | 5218 | 101 | 89.65 | 0 | ram |
| 3 | 1.07 | 5259 | 91 | 84.72 | 0 | ram |
| 4 | 1.60 | 5299 | 128 | 79.90 | 0 | ram |
| 5 | 1.39 | 5337 | 121 | 87.33 | 0 | ram |
| 6 | 1.02 | 5376 | 91 | 89.15 | 0 | ram |
| 7 | 0.79 | 5421 | 77 | 98.12 | 0 | ram |
| 8 | 0.78 | 5463 | 67 | 86.46 | 0 | ram |
| 9 | 1.40 | 5494 | 119 | 85.09 | 0 | ram |
| 10 | 1.24 | 5534 | 112 | 90.43 | 0 | ram |
| 11 | 1.27 | 5580 | 104 | 82.08 | 0 | ram |
| 12 | 1.09 | 5622 | 78 | 71.34 | 0 | ram |
| 13 | 1.59 | 5660 | 128 | 80.45 | 0 | ram |
| 14 | 1.28 | 5805 | 120 | 93.35 | 0 | ram |
| 15 | 1.42 | 5842 | 114 | 80.08 | 0 | ram |

total: 15 turn(s), wall summed 18.27s
turn(s) 13 ended in the reasoning span (answer_source=reasoning): the wall and the usage are the turn's, the carried answer is the thought

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=15.71s | the same prefix again (turn 2, cache hit)=2.20s | reuse=ram — turn 1,2 answered in the reasoning span

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 5.87 | 600 | 102.25 | 90% | 5.87, 3.99 |
| 4 | 10.40 | 1200 | 115.42 | 102% | 10.30, 4.45, 10.40, 4.57 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 262144
- gen_avg: 77.65
- gen_last: 51.54
- prefill_avg: 2154.86
- prefill_last: 1215.16
- cache_pct: 84.86
- spec_pct: 69.21
- tau: 2.28
- kv_pct: 0
- kv_peak: 27510
- tok_prompt: 33232
- tok_cached: 186201
- tok_pred: 8131
- q_proc: 0
- q_def: 0
- lookup_pct: 54.74
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
