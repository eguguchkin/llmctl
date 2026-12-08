# bench hipfire 0.4.8 — profile qwen3.8-27b

- date: 2026-12-08T16:38:36+0300 | engine: hipfire (version 0.4.8)
- profile: qwen3.8-27b | model: qwen3.8:27b-mq4-xts
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.36 | 38 | 155 | 114.09 |
| 2 | 1.50 | 38 | 155 | 103.31 |
| 3 | 1.51 | 38 | 155 | 102.90 |

median: wall 1.50s | decode 103.31 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 14.81 | 21 | 400 | 27.02 |
| 2 | 14.81 | 21 | 400 | 27.01 |
| 3 | 14.83 | 21 | 400 | 26.97 |

median: wall 14.81s | decode 27.01 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 6.87 | 4980 | 25 | 3.64 | - | - |
| 2 | 0.53 | 5033 | 13 | 24.45 | - | - |
| 3 | 0.82 | 5068 | 22 | 26.97 | - | - |
| 4 | 1.25 | 5118 | 25 | 19.96 | - | - |
| 5 | 0.68 | 5175 | 21 | 30.70 | - | - |
| 6 | 0.83 | 5223 | 24 | 29.05 | - | - |
| 7 | 0.91 | 5277 | 25 | 27.63 | - | - |
| 8 | 0.54 | 5327 | 14 | 26.06 | - | - |
| 9 | 0.69 | 5368 | 21 | 30.64 | - | - |
| 10 | 0.83 | 5415 | 22 | 26.52 | - | - |
| 11 | 0.84 | 5464 | 24 | 28.68 | - | - |
| 12 | 0.70 | 5515 | 18 | 25.52 | - | - |
| 13 | 0.84 | 5564 | 23 | 27.27 | - | - |
| 14 | 0.70 | 5614 | 20 | 28.75 | - | - |
| 15 | 0.85 | 5664 | 21 | 24.78 | - | - |

total: 15 turn(s), wall summed 17.87s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 6.85 | 4980 | 25 | 3.65 | - | - |
| 2 | 0.53 | 5033 | 13 | 24.63 | - | - |
| 3 | 0.81 | 5068 | 22 | 27.10 | - | - |
| 4 | 1.25 | 5118 | 25 | 19.97 | - | - |
| 5 | 0.68 | 5175 | 21 | 30.84 | - | - |
| 6 | 0.83 | 5223 | 24 | 29.06 | - | - |
| 7 | 0.90 | 5277 | 25 | 27.72 | - | - |
| 8 | 0.53 | 5327 | 14 | 26.20 | - | - |
| 9 | 0.68 | 5368 | 21 | 30.68 | - | - |
| 10 | 0.83 | 5415 | 22 | 26.46 | - | - |
| 11 | 0.84 | 5464 | 24 | 28.69 | - | - |
| 12 | 0.70 | 5515 | 18 | 25.55 | - | - |
| 13 | 0.84 | 5564 | 23 | 27.24 | - | - |
| 14 | 0.69 | 5614 | 20 | 28.82 | - | - |
| 15 | 0.85 | 5664 | 21 | 24.76 | - | - |

total: 15 turn(s), wall summed 17.83s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=53.21s | the same prefix again (turn 2, cache hit)=3.69s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 14.42 | 455 | 31.55 | 31% | 14.42, 4.80 |
| 4 | 29.34 | 910 | 31.02 | 30% | 29.33, 3.19, 29.34, 3.20 |

## Engine metrics (adapter)

- tau_s: -
- tau_note: the last tau= line in the container log (not cumulative)
- route_spec: spec: off 

## Conclusion

> (filled in by a human after the run)
