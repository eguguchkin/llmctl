# bench hipfire 0.4.8 — profile flash

- date: 2026-12-08T16:45:24+0300 | engine: hipfire (version 0.4.8)
- profile: flash | model: qwen3.8:flash-next-mq4-xts
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.08 | 38 | 156 | 75.16 |
| 2 | 2.04 | 38 | 156 | 76.32 |
| 3 | 2.04 | 38 | 156 | 76.35 |

median: wall 2.04s | decode 76.32 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 8.38 | 21 | 400 | 47.75 |
| 2 | 8.36 | 21 | 400 | 47.87 |
| 3 | 8.36 | 21 | 400 | 47.87 |

median: wall 8.36s | decode 47.87 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.94 | 4980 | 26 | 8.86 | - | - |
| 2 | 0.55 | 5031 | 21 | 38.46 | - | - |
| 3 | 0.49 | 5071 | 23 | 46.58 | - | - |
| 4 | 0.68 | 5119 | 21 | 30.80 | - | - |
| 5 | 0.61 | 5169 | 26 | 42.73 | - | - |
| 6 | 0.58 | 5219 | 25 | 43.09 | - | - |
| 7 | 0.46 | 5271 | 19 | 41.51 | - | - |
| 8 | 0.44 | 5312 | 15 | 34.13 | - | - |
| 9 | 0.55 | 5351 | 22 | 40.08 | - | - |
| 10 | 0.53 | 5396 | 24 | 45.66 | - | - |
| 11 | 0.64 | 5444 | 27 | 42.45 | - | - |
| 12 | 0.60 | 5495 | 21 | 35.09 | - | - |
| 13 | 0.65 | 5544 | 29 | 44.82 | - | - |
| 14 | 0.58 | 5597 | 23 | 39.42 | - | - |
| 15 | 0.54 | 5647 | 23 | 42.61 | - | - |

total: 15 turn(s), wall summed 10.82s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.94 | 4980 | 26 | 8.83 | - | - |
| 2 | 0.54 | 5031 | 21 | 38.75 | - | - |
| 3 | 0.50 | 5071 | 23 | 46.11 | - | - |
| 4 | 0.63 | 5119 | 21 | 33.38 | - | - |
| 5 | 0.60 | 5169 | 26 | 42.99 | - | - |
| 6 | 0.58 | 5219 | 25 | 43.22 | - | - |
| 7 | 0.46 | 5271 | 19 | 41.72 | - | - |
| 8 | 0.44 | 5312 | 15 | 34.08 | - | - |
| 9 | 0.55 | 5351 | 22 | 40.26 | - | - |
| 10 | 0.52 | 5396 | 24 | 46.44 | - | - |
| 11 | 0.64 | 5444 | 27 | 42.47 | - | - |
| 12 | 0.59 | 5495 | 21 | 35.31 | - | - |
| 13 | 0.63 | 5544 | 29 | 45.83 | - | - |
| 14 | 0.58 | 5597 | 23 | 39.46 | - | - |
| 15 | 0.54 | 5647 | 23 | 42.75 | - | - |

total: 15 turn(s), wall summed 10.74s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=13.94s | the same prefix again (turn 2, cache hit)=0.60s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 8.34 | 456 | 54.70 | 72% | 8.34, 3.20 |
| 4 | 15.88 | 912 | 57.43 | 75% | 15.85, 5.50, 15.88, 5.50 |

## Engine metrics (adapter)

- tau_s: 0.71
- tau_note: the last tau= line in the container log (not cumulative)
- route_spec: spec: qwen4 native mtp 

## Conclusion

> (filled in by a human after the run)
