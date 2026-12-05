# bench gufo 0.40 — profile qwen4-35b

- date: 2026-12-06T02:50:56+0300 | engine: gufo (version 0.40)
- profile: qwen4-35b | model: qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.60 | 68 | 153 | 95.79 |
| 2 | 1.47 | 68 | 153 | 103.86 |
| 3 | 1.48 | 68 | 153 | 103.71 |

median: wall 1.48s | decode 103.71 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 5.54 | 32 | 400 | 72.15 |
| 2 | 5.15 | 32 | 400 | 77.67 |
| 3 | 5.12 | 32 | 400 | 78.08 |

median: wall 5.15s | decode 77.67 tok/s (over 3 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.58 | 4962 | 128 | 81.04 | 0 | disk |
| 2 | 0.54 | 5114 | 38 | 70.79 | 104.091721 | live |
| 3 | 0.78 | 5170 | 50 | 63.98 | 0 | disk |
| 4 | 0.67 | 5244 | 52 | 77.85 | 85.778183 | live |
| 5 | 0.91 | 5324 | 67 | 73.90 | 0 | disk |
| 6 | 0.88 | 5414 | 53 | 60.08 | 260.681512 | live |
| 7 | 0.65 | 5493 | 48 | 73.64 | 0 | disk |
| 8 | 0.49 | 5562 | 36 | 73.41 | 79.129124 | live |
| 9 | 0.87 | 5621 | 53 | 60.77 | 107.809992 | live |
| 10 | 0.95 | 5696 | 48 | 50.46 | 88.632762 | live |
| 11 | 0.64 | 5767 | 45 | 70.46 | 80.353975 | live |
| 12 | 0.64 | 5835 | 45 | 70.88 | 81.796679 | live |
| 13 | 0.70 | 5907 | 52 | 74.55 | 87.601184 | live |
| 14 | 0.58 | 5982 | 44 | 75.71 | 92.300445 | live |
| 15 | 0.70 | 6052 | 50 | 71.84 | 88.365961 | live |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 11.57s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=11.29s turn2=0.55s reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 4.64 | 453 | 97.55 | 94% | 4.64, 2.07 |
| 4 | 5.95 | 906 | 152.24 | 147% | 5.95, 2.90, 5.95, 2.90 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: mtp
- route_sessions: 4
- route_ctx: 300000
- gen_avg: 71.15
- gen_last: 50.62
- prefill_avg: 2381.13
- prefill_last: 264.68
- cache_pct: 80.2
- spec_pct: 64.66
- tau: 1.16
- kv_pct: 0
- kv_peak: 27269
- tok_prompt: 27430
- tok_cached: 111073
- tok_pred: 4028
- q_proc: 0
- q_def: 0
- lookup_pct: 0
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
