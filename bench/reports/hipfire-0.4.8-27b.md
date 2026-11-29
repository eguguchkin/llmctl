# bench hipfire 0.4.8 — profile 27b

- date: 2026-11-28T00:49:09+0300 | engine: hipfire (version 0.4.8)
- profile: 27b | model: qwen3.8:27b-mq4-xts
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=1, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.55 | 38 | 156 | 100.61 |

median: wall 1.55s | decode 100.61 tok/s (over 1 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 20.35 | 25 | 400 | 19.65 |

median: wall 20.35s | decode 19.65 tok/s (over 1 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 7.04 | 6419 | 33 | 4.69 | - | - |
| 2 | 1.05 | 6479 | 19 | 18.17 | - | - |
| 3 | 1.02 | 6520 | 20 | 19.69 | - | - |
| 4 | 1.13 | 6569 | 24 | 21.30 | - | - |
| 5 | 1.54 | 6624 | 39 | 25.39 | - | - |
| 6 | 0.92 | 6688 | 21 | 22.74 | - | - |
| 7 | 0.96 | 6742 | 22 | 23.00 | - | - |
| 8 | 1.01 | 6788 | 13 | 12.81 | - | - |
| 9 | 0.95 | 6826 | 29 | 30.61 | - | - |
| 10 | 0.83 | 6883 | 21 | 25.35 | - | - |
| 11 | 0.94 | 6931 | 16 | 17.11 | - | - |
| 12 | 0.93 | 6975 | 24 | 25.84 | - | - |
| 13 | 0.82 | 7028 | 14 | 17.06 | - | - |
| 14 | 0.83 | 7070 | 16 | 19.38 | - | - |
| 15 | 0.72 | 7116 | 15 | 20.69 | - | - |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 20.67s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=26.98s turn2=1.62s reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 16.96 | 456 | 26.89 | 27% | 16.96, 1.53 |
| 4 | 33.99 | 912 | 26.83 | 27% | 17.02, 1.53, 32.46, 33.98 |

## Engine metrics (adapter)

- route_spec: spec: dflash 
- tau_note: the last tau= line in the container logs (not cumulative)
- tau_s: 6.59

## Conclusion

> (filled in by a human after the run)
