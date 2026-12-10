# bench gufo edge — profile qwen4-35b

- date: 2026-12-10T17:39:05+0300 | engine: gufo (version edge)
- profile: qwen4-35b | model: qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 5400s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 0.76 | 68 | 153 | 202.25 |
| 2 | 0.69 | 68 | 153 | 220.56 |
| 3 | 0.69 | 68 | 153 | 221.10 |

median: wall 0.69s | decode 220.56 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 4.76 | 32 | 400 | 84.11 |
| 2 | 4.69 | 32 | 400 | 85.28 |
| 3 | 4.68 | 32 | 400 | 85.41 |

median: wall 4.69s | decode 85.28 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.89 | 4991 | 128 | 44.28 | 1488.2330590000001 | none |
| 2 | 0.45 | 5143 | 36 | 79.79 | 76.058828 | live |
| 3 | 0.57 | 5197 | 49 | 85.67 | 71.151297 | live |
| 4 | 0.51 | 5270 | 43 | 83.73 | 76.57845 | live |
| 5 | 0.39 | 5341 | 35 | 88.96 | 79.809455 | live |
| 6 | 0.48 | 5399 | 49 | 100.94 | 74.8079 | live |
| 7 | 0.52 | 5474 | 45 | 86.34 | 77.543998 | live |
| 8 | 0.28 | 5540 | 29 | 103.27 | 74.795558 | live |
| 9 | 0.33 | 5592 | 29 | 87.43 | 77.047769 | live |
| 10 | 0.34 | 5643 | 25 | 73.84 | 77.741665 | live |
| 11 | 0.27 | 5691 | 27 | 99.85 | 75.663656 | live |
| 12 | 0.52 | 5741 | 41 | 79.35 | 78.065234 | live |
| 13 | 0.60 | 5809 | 54 | 90.02 | 81.563374 | live |
| 14 | 0.44 | 5886 | 38 | 85.83 | 77.549078 | live |
| 15 | 0.49 | 5950 | 43 | 87.49 | 78.177622 | live |

total: 15 turn(s), wall summed 9.10s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.30 | 4991 | 128 | 98.55 | 0 | ram |
| 2 | 0.42 | 5143 | 36 | 86.63 | 0 | ram |
| 3 | 0.52 | 5197 | 49 | 94.00 | 0 | ram |
| 4 | 0.47 | 5270 | 43 | 92.54 | 0 | ram |
| 5 | 0.34 | 5341 | 35 | 101.41 | 0 | ram |
| 6 | 0.44 | 5399 | 49 | 110.91 | 0 | ram |
| 7 | 0.46 | 5474 | 45 | 97.29 | 0 | ram |
| 8 | 0.22 | 5540 | 29 | 130.38 | 0 | ram |
| 9 | 0.27 | 5592 | 29 | 108.74 | 0 | ram |
| 10 | 0.25 | 5643 | 25 | 101.46 | 0 | ram |
| 11 | 0.22 | 5691 | 27 | 123.89 | 0 | ram |
| 12 | 0.46 | 5741 | 41 | 89.45 | 0 | ram |
| 13 | 0.55 | 5809 | 54 | 98.15 | 0 | ram |
| 14 | 0.35 | 5886 | 38 | 109.09 | 0 | ram |
| 15 | 0.44 | 5950 | 43 | 98.09 | 0 | ram |

total: 15 turn(s), wall summed 6.70s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=10.35s | the same prefix again (turn 2, cache hit)=0.40s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 4.04 | 453 | 112.14 | 51% | 4.04, 0.97 |
| 4 | 5.76 | 906 | 157.16 | 71% | 5.76, 1.34, 5.60, 1.34 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 4
- route_ctx: 300000
- gen_avg: 93.63
- gen_last: 52.59
- prefill_avg: 2946.08
- prefill_last: 279.52
- cache_pct: 85.29
- spec_pct: 71.16
- tau: 1.84
- kv_pct: 0
- kv_peak: 27440
- tok_prompt: 32487
- tok_cached: 188379
- tok_pred: 4732
- q_proc: 0
- q_def: 0
- lookup_pct: 0
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
