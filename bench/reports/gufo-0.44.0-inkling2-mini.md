# bench gufo 0.44.0 — profile inkling2-mini

- date: 2026-12-22T01:10:03+0300 | engine: gufo (version 0.44.0)
- profile: inkling2-mini | model: inkling-2-mini
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 3.53 | 65 | 400 | 113.40 |
| 2 | 3.35 | 65 | 400 | 119.46 |
| 3 | 3.43 | 65 | 400 | 116.52 |

median: wall 3.43s | decode 116.52 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 5.91 | 23 | 400 | 67.73 |
| 2 | 5.68 | 23 | 400 | 70.41 |
| 3 | 5.61 | 23 | 400 | 71.31 |

median: wall 5.68s | decode 70.41 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.21 | 5175 | 108 | 33.60 | 2033.601568 | none |
| 2 | 1.21 | 5218 | 100 | 82.95 | 116.039307 | ram |
| 3 | 1.15 | 5259 | 91 | 78.94 | 109.819845 | ram |
| 4 | 1.75 | 5299 | 119 | 68.12 | 108.461869 | ram |
| 5 | 1.34 | 5345 | 106 | 79.29 | 112.76431 | ram |
| 6 | 1.17 | 5386 | 91 | 77.54 | 112.601038 | ram |
| 7 | 0.85 | 5431 | 76 | 89.56 | 110.72429 | ram |
| 8 | 0.97 | 5472 | 73 | 75.43 | 107.654192 | ram |
| 9 | 1.24 | 5503 | 103 | 83.01 | 103.735041 | ram |
| 10 | 1.32 | 5543 | 116 | 87.62 | 110.67043 | ram |
| 11 | 1.24 | 5587 | 106 | 85.56 | 114.614227 | ram |
| 12 | 1.19 | 5630 | 99 | 83.04 | 114.573812 | ram |
| 13 | 1.47 | 5668 | 113 | 76.73 | 107.927348 | ram |
| 14 | 0.94 | 5709 | 85 | 90.22 | 108.252611 | ram |
| 15 | 1.40 | 5755 | 103 | 73.57 | 116.11617 | ram |

total: 15 turn(s), wall summed 20.46s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.12 | 5175 | 108 | 96.00 | 0 | ram |
| 2 | 1.11 | 5218 | 100 | 90.00 | 0 | ram |
| 3 | 1.02 | 5259 | 91 | 89.27 | 0 | ram |
| 4 | 1.56 | 5299 | 119 | 76.16 | 0 | ram |
| 5 | 1.21 | 5345 | 106 | 87.87 | 0 | ram |
| 6 | 1.06 | 5386 | 91 | 86.18 | 0 | ram |
| 7 | 0.73 | 5431 | 76 | 103.82 | 0 | ram |
| 8 | 0.86 | 5472 | 73 | 85.11 | 0 | ram |
| 9 | 1.12 | 5503 | 103 | 92.29 | 0 | ram |
| 10 | 1.23 | 5543 | 116 | 94.05 | 0 | ram |
| 11 | 1.11 | 5587 | 106 | 95.57 | 0 | ram |
| 12 | 1.07 | 5630 | 99 | 92.68 | 0 | ram |
| 13 | 1.37 | 5668 | 113 | 82.49 | 0 | ram |
| 14 | 0.82 | 5709 | 85 | 103.44 | 0 | ram |
| 15 | 1.24 | 5755 | 103 | 82.89 | 0 | ram |

total: 15 turn(s), wall summed 16.63s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=15.98s | the same prefix again (turn 2, cache hit)=2.07s | reuse=ram — turn 1,2 answered in the reasoning span

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 5.78 | 600 | 103.74 | 89% | 5.78, 3.88 |
| 4 | 9.79 | 1200 | 122.56 | 105% | 9.59, 3.62, 9.79, 3.98 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 262144
- gen_avg: 79.75
- gen_last: 51.72
- prefill_avg: 2182.54
- prefill_last: 1195.64
- cache_pct: 84.86
- spec_pct: 70.42
- tau: 2.45
- kv_pct: 0
- kv_peak: 27510
- tok_prompt: 33140
- tok_cached: 185820
- tok_pred: 7622
- q_proc: 0
- q_def: 0
- lookup_pct: 56.19
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
