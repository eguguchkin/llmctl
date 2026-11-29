# bench hipfire 0.4.8 — profile flash

- date: 2026-11-28T00:55:41+0300 | engine: hipfire (version 0.4.8)
- profile: flash | model: qwen3.8:flash-next-mq4-xts
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=1, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.06 | 38 | 156 | 75.91 |

median: wall 2.06s | decode 75.91 tok/s (over 1 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 8.81 | 25 | 400 | 45.41 |

median: wall 8.81s | decode 45.41 tok/s (over 1 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.75 | 6419 | 33 | 8.79 | - | - |
| 2 | 0.68 | 6479 | 22 | 32.26 | - | - |
| 3 | 0.68 | 6523 | 28 | 41.27 | - | - |
| 4 | 0.75 | 6580 | 37 | 49.09 | - | - |
| 5 | 0.83 | 6648 | 37 | 44.38 | - | - |
| 6 | 0.67 | 6710 | 30 | 44.59 | - | - |
| 7 | 0.80 | 6773 | 36 | 44.99 | - | - |
| 8 | 0.47 | 6833 | 17 | 36.43 | - | - |
| 9 | 0.66 | 6875 | 29 | 44.17 | - | - |
| 10 | 0.61 | 6932 | 19 | 30.88 | - | - |
| 11 | 0.66 | 6978 | 29 | 44.13 | - | - |
| 12 | 0.64 | 7035 | 32 | 49.68 | - | - |
| 13 | 0.84 | 7096 | 32 | 38.12 | - | - |
| 14 | 0.65 | 7156 | 34 | 52.26 | - | - |
| 15 | 0.72 | 7220 | 31 | 42.85 | - | - |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 13.43s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=15.19s turn2=1.24s reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 8.47 | 456 | 53.80 | 71% | 8.47, 3.50 |
| 4 | 16.04 | 912 | 56.86 | 75% | 15.98, 5.40, 16.04, 5.40 |

## Engine metrics (adapter)

- route_spec: spec: qwen4 native mtp 
- tau_note: the last tau= line in the container logs (not cumulative)
- tau_s: 0.82

## Conclusion

> (filled in by a human after the run)
