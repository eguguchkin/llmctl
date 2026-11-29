# bench hipfire 0.4.8 — profile 27b-parallel

- date: 2026-11-28T00:52:32+0300 | engine: hipfire (version 0.4.8)
- profile: 27b-parallel | model: qwen3.8:27b-mq4-xts
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=1, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.67 | 38 | 155 | 92.86 |

median: wall 1.67s | decode 92.86 tok/s (over 1 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 25.95 | 25 | 400 | 15.41 |

median: wall 25.95s | decode 15.41 tok/s (over 1 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 9.12 | 6419 | 32 | 3.51 | - | - |
| 2 | 1.52 | 6481 | 17 | 11.20 | - | - |
| 3 | 1.05 | 6523 | 19 | 18.13 | - | - |
| 4 | 2.00 | 6574 | 35 | 17.52 | - | - |
| 5 | 1.77 | 6643 | 30 | 16.95 | - | - |
| 6 | 1.69 | 6701 | 27 | 15.95 | - | - |
| 7 | 2.10 | 6764 | 35 | 16.65 | - | - |
| 8 | 1.07 | 6826 | 12 | 11.23 | - | - |
| 9 | 1.39 | 6866 | 28 | 20.18 | - | - |
| 10 | 1.04 | 6925 | 20 | 19.24 | - | - |
| 11 | 1.72 | 6975 | 27 | 15.74 | - | - |
| 12 | 1.24 | 7033 | 29 | 23.36 | - | - |
| 13 | 1.25 | 7094 | 30 | 24.03 | - | - |
| 14 | 1.41 | 7155 | 31 | 21.93 | - | - |
| 15 | 1.66 | 7219 | 28 | 16.90 | - | - |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 30.02s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=34.55s turn2=3.00s reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 22.73 | 455 | 20.02 | 22% | 22.73, 5.52 |
| 4 | 34.58 | 910 | 26.32 | 28% | 32.70, 6.77, 34.58, 3.45 |

## Engine metrics (adapter)

- route_spec: spec: off 
- tau_note: the last tau= line in the container logs (not cumulative)
- tau_s: -

## Conclusion

> (filled in by a human after the run)
