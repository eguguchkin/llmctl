# bench gufo 0.40 — profile 27b-parallel

- date: 2026-12-05T19:24:32+0300 | engine: gufo (version 0.40)
- profile: 27b-parallel | model: qwen3.8-27b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.35 | 56 | 155 | 65.87 |
| 2 | 2.21 | 56 | 155 | 70.10 |
| 3 | 2.23 | 56 | 155 | 69.65 |

median: wall 2.23s | decode 69.65 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 15.58 | 21 | 400 | 25.68 |
| 2 | 15.43 | 21 | 400 | 25.92 |
| 3 | 15.34 | 21 | 400 | 26.08 |

median: wall 15.43s | decode 25.92 tok/s (over 3 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 10.01 | 4951 | 21 | 2.10 | 9306.687851 | none |
| 2 | 0.54 | 4998 | 13 | 24.19 | 299.624888 | live |
| 3 | 0.77 | 5031 | 22 | 28.47 | 308.434101 | live |
| 4 | 0.96 | 5079 | 23 | 23.94 | 299.454233 | live |
| 5 | 0.78 | 5132 | 21 | 26.78 | 311.98525 | live |
| 6 | 0.88 | 5178 | 23 | 26.30 | 299.58127 | live |
| 7 | 0.90 | 5229 | 25 | 27.84 | 308.979425 | live |
| 8 | 0.66 | 5277 | 14 | 21.39 | 301.22524799999997 | live |
| 9 | 0.78 | 5316 | 21 | 27.00 | 308.266618 | live |
| 10 | 0.77 | 5361 | 22 | 28.56 | 303.016751 | live |
| 11 | 0.78 | 5408 | 24 | 30.64 | 307.58878699999997 | live |
| 12 | 0.66 | 5457 | 18 | 27.37 | 300.783742 | live |
| 13 | 0.79 | 5504 | 23 | 29.05 | 315.989594 | live |
| 14 | 0.77 | 5552 | 20 | 26.12 | 300.217149 | live |
| 15 | 0.79 | 5600 | 21 | 26.67 | 319.41051600000003 | live |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 20.82s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=54.33s turn2=1.48s reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 13.53 | 455 | 33.63 | 48% | 13.53, 3.58 |
| 4 | 19.96 | 910 | 45.60 | 65% | 19.96, 4.09, 19.95, 4.09 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 210000
- gen_avg: 29.44
- gen_last: 19.12
- prefill_avg: 489.76
- prefill_last: 65.88
- cache_pct: 75.76
- spec_pct: 52.87
- tau: 2.29
- kv_pct: 0
- kv_peak: 27259
- tok_prompt: 32552
- tok_cached: 101760
- tok_pred: 3536
- q_proc: 0
- q_def: 0
- lookup_pct: 57.14
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
