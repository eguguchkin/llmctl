# bench gufo 0.40 — profile inkling2-mini

- date: 2026-12-08T16:49:20+0300 | engine: gufo (version 0.40)
- profile: inkling2-mini | model: inkling-2-mini
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 3.58 | 65 | 400 | 111.57 |
| 2 | 3.43 | 65 | 400 | 116.57 |
| 3 | 3.39 | 65 | 400 | 118.03 |

median: wall 3.43s | decode 116.57 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 5.80 | 23 | 400 | 68.98 |
| 2 | 5.88 | 23 | 400 | 68.02 |
| 3 | 5.71 | 23 | 400 | 70.10 |

median: wall 5.80s | decode 68.98 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.39 | 5175 | 108 | 31.83 | 2060.916812 | none |
| 2 | 1.32 | 5218 | 103 | 78.01 | 113.647721 | ram |
| 3 | 1.09 | 5245 | 81 | 74.12 | 97.128439 | ram |
| 4 | 1.75 | 5285 | 119 | 68.20 | 107.392173 | ram |
| 5 | 1.57 | 5331 | 128 | 81.47 | 112.179382 | ram |
| 6 | 1.52 | 5368 | 116 | 76.22 | 110.042302 | ram |
| 7 | 0.85 | 5413 | 76 | 89.56 | 112.189961 | ram |
| 8 | 0.92 | 5454 | 67 | 72.94 | 108.595252 | ram |
| 9 | 1.17 | 5485 | 99 | 84.95 | 103.055149 | ram |
| 10 | 1.31 | 5525 | 108 | 82.27 | 109.316007 | ram |
| 11 | 1.31 | 5567 | 106 | 80.93 | 113.842683 | ram |
| 12 | 0.97 | 5610 | 74 | 76.01 | 113.471565 | ram |
| 13 | 1.64 | 5648 | 123 | 75.20 | 107.403845 | ram |
| 14 | 0.94 | 5689 | 76 | 80.79 | 108.738287 | ram |
| 15 | 1.39 | 5726 | 98 | 70.33 | 122.810145 | ram |

total: 15 turn(s), wall summed 21.14s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.24 | 5175 | 108 | 87.30 | 0 | ram |
| 2 | 1.18 | 5218 | 103 | 87.58 | 0 | ram |
| 3 | 0.91 | 5245 | 81 | 88.99 | 0 | ram |
| 4 | 1.55 | 5285 | 119 | 76.82 | 0 | ram |
| 5 | 1.48 | 5331 | 128 | 86.60 | 0 | ram |
| 6 | 1.40 | 5368 | 116 | 83.16 | 0 | ram |
| 7 | 0.73 | 5413 | 76 | 104.46 | 0 | ram |
| 8 | 0.81 | 5454 | 67 | 83.07 | 0 | ram |
| 9 | 1.07 | 5485 | 99 | 92.69 | 0 | ram |
| 10 | 1.18 | 5525 | 108 | 91.51 | 0 | ram |
| 11 | 1.10 | 5567 | 106 | 96.11 | 0 | ram |
| 12 | 0.87 | 5610 | 74 | 84.75 | 0 | ram |
| 13 | 1.44 | 5648 | 123 | 85.63 | 0 | ram |
| 14 | 0.80 | 5689 | 76 | 95.00 | 0 | ram |
| 15 | 1.25 | 5726 | 98 | 78.33 | 0 | ram |

total: 15 turn(s), wall summed 16.99s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: not run (no successful runs)

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 5.83 | 600 | 102.96 | 88% | 5.83, 3.88 |
| 4 | 10.70 | 1200 | 112.14 | 96% | 10.70, 10.60, 6.78, 3.93 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 262144
- gen_avg: 77.41
- gen_last: 44.65
- prefill_avg: 2146.67
- prefill_last: 2374.76
- cache_pct: 82.86
- spec_pct: 69.99
- tau: 2.41
- kv_pct: 0
- kv_peak: 27367
- tok_prompt: 32801
- tok_cached: 158558
- tok_pred: 7842
- q_proc: 0
- q_def: 0
- lookup_pct: 53.12
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
