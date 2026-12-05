# bench gufo 0.40 — profile flash

- date: 2026-12-05T19:26:25+0300 | engine: gufo (version 0.40)
- profile: flash | model: qwen3.8-flash-next
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.86 | 56 | 165 | 88.55 |
| 2 | 1.73 | 56 | 165 | 95.20 |
| 3 | 1.73 | 56 | 165 | 95.19 |

median: wall 1.73s | decode 95.19 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 8.21 | 21 | 400 | 48.74 |
| 2 | 8.08 | 21 | 400 | 49.52 |
| 3 | 8.07 | 21 | 400 | 49.55 |

median: wall 8.08s | decode 49.52 tok/s (over 3 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.22 | 4951 | 25 | 7.76 | 2887.270728 | none |
| 2 | 0.31 | 5002 | 13 | 42.48 | 131.196875 | live |
| 3 | 0.35 | 5035 | 22 | 62.95 | 118.764072 | live |
| 4 | 0.49 | 5083 | 25 | 51.20 | 135.310335 | live |
| 5 | 0.42 | 5138 | 21 | 49.74 | 145.222927 | live |
| 6 | 0.42 | 5184 | 24 | 57.53 | 135.163272 | live |
| 7 | 0.45 | 5236 | 25 | 56.18 | 141.683281 | live |
| 8 | 0.33 | 5284 | 14 | 42.81 | 133.343311 | live |
| 9 | 0.37 | 5323 | 21 | 56.38 | 136.140162 | live |
| 10 | 0.43 | 5368 | 22 | 51.52 | 136.673059 | live |
| 11 | 0.38 | 5415 | 24 | 63.91 | 139.0595 | live |
| 12 | 0.37 | 5464 | 20 | 54.56 | 139.017072 | live |
| 13 | 0.44 | 5513 | 23 | 52.22 | 148.355902 | live |
| 14 | 0.46 | 5561 | 21 | 45.87 | 139.04827 | live |
| 15 | 0.42 | 5610 | 21 | 50.03 | 143.562552 | live |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 8.84s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=15.33s turn2=0.86s reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 7.60 | 465 | 61.15 | 64% | 7.60, 3.23 |
| 4 | 9.86 | 930 | 94.30 | 99% | 7.24, 9.86, 7.24, 9.86 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: mtp
- route_sessions: 2
- route_ctx: 262144
- gen_avg: 53.52
- gen_last: 63.35
- prefill_avg: 1556.57
- prefill_last: 176.59
- cache_pct: 75.8
- spec_pct: 67.26
- tau: 2.0
- kv_pct: 0
- kv_peak: 27136
- tok_prompt: 32501
- tok_cached: 101783
- tok_pred: 3488
- q_proc: 0
- q_def: 0
- lookup_pct: 65.62
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
