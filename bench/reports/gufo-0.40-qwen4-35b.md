# bench gufo 0.40 — profile qwen4-35b

- date: 2026-12-05T23:52:34+0300 | engine: gufo (version 0.40)
- profile: qwen4-35b | model: qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.52 | 68 | 153 | 100.49 |
| 2 | 1.41 | 68 | 153 | 108.26 |
| 3 | 1.42 | 68 | 153 | 107.80 |

median: wall 1.42s | decode 107.80 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 5.13 | 32 | 400 | 77.94 |
| 2 | 5.03 | 32 | 400 | 79.52 |
| 3 | 5.03 | 32 | 400 | 79.48 |

median: wall 5.03s | decode 79.48 tok/s (over 3 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.21 | 4962 | 128 | 39.88 | 1748.540886 | none |
| 2 | 0.50 | 5114 | 38 | 76.56 | 79.452255 | live |
| 3 | 0.67 | 5170 | 50 | 75.12 | 73.673586 | live |
| 4 | 0.64 | 5244 | 52 | 81.65 | 79.501373 | live |
| 5 | 0.81 | 5324 | 67 | 82.80 | 82.918036 | live |
| 6 | 0.64 | 5414 | 53 | 83.08 | 79.489983 | live |
| 7 | 0.62 | 5493 | 48 | 77.34 | 82.264656 | live |
| 8 | 0.47 | 5562 | 36 | 76.46 | 78.743707 | live |
| 9 | 0.70 | 5621 | 53 | 76.03 | 79.453885 | live |
| 10 | 0.74 | 5696 | 48 | 65.15 | 79.59535 | live |
| 11 | 0.67 | 5767 | 45 | 67.70 | 79.59142 | live |
| 12 | 0.67 | 5835 | 45 | 67.13 | 85.397278 | live |
| 13 | 0.73 | 5907 | 52 | 71.11 | 84.232375 | live |
| 14 | 0.58 | 5982 | 44 | 76.11 | 80.161042 | live |
| 15 | 0.65 | 6052 | 50 | 76.48 | 82.581686 | live |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 12.28s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=11.45s turn2=0.54s reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 4.93 | 453 | 91.88 | 85% | 4.93, 2.11 |
| 4 | 6.01 | 906 | 150.72 | 140% | 6.01, 2.92, 6.01, 2.93 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: mtp
- route_sessions: 4
- route_ctx: 327680
- gen_avg: 72.32
- gen_last: 50.14
- prefill_avg: 2373.27
- prefill_last: 266.03
- cache_pct: 76.24
- spec_pct: 65.11
- tau: 1.17
- kv_pct: 0
- kv_peak: 27272
- tok_prompt: 32908
- tok_cached: 105595
- tok_pred: 4031
- q_proc: 0
- q_def: 0
- lookup_pct: 0
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
