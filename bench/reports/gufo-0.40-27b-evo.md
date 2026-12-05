# bench gufo 0.40 — profile 27b

- date: 2026-12-05T19:27:56+0300 | engine: gufo (version 0.40)
- profile: 27b | model: qwen3.8-27b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.58 | 56 | 155 | 59.98 |
| 2 | 2.15 | 56 | 155 | 72.11 |
| 3 | 2.26 | 56 | 155 | 68.68 |

median: wall 2.26s | decode 68.68 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 15.65 | 21 | 400 | 25.56 |
| 2 | 15.37 | 21 | 400 | 26.02 |
| 3 | 15.37 | 21 | 400 | 26.03 |

median: wall 15.37s | decode 26.02 tok/s (over 3 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 10.00 | 4951 | 21 | 2.10 | 9321.829093999999 | none |
| 2 | 0.55 | 4998 | 13 | 23.78 | 298.29458999999997 | live |
| 3 | 0.78 | 5031 | 22 | 28.10 | 303.509366 | live |
| 4 | 0.99 | 5079 | 23 | 23.31 | 307.069024 | live |
| 5 | 0.80 | 5132 | 21 | 26.42 | 303.442058 | live |
| 6 | 0.90 | 5178 | 23 | 25.52 | 304.163966 | live |
| 7 | 0.90 | 5229 | 25 | 27.87 | 301.684984 | live |
| 8 | 0.67 | 5277 | 14 | 20.82 | 303.455388 | live |
| 9 | 0.79 | 5316 | 21 | 26.72 | 305.541692 | live |
| 10 | 0.79 | 5361 | 22 | 27.95 | 304.705997 | live |
| 11 | 0.79 | 5408 | 24 | 30.37 | 305.931831 | live |
| 12 | 0.68 | 5457 | 18 | 26.62 | 304.173925 | live |
| 13 | 0.80 | 5504 | 23 | 28.82 | 306.726274 | live |
| 14 | 0.79 | 5552 | 20 | 25.20 | 306.075405 | live |
| 15 | 0.79 | 5600 | 21 | 26.72 | 305.58009100000004 | live |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 21.00s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=54.65s turn2=1.49s reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 14.47 | 455 | 31.44 | 46% | 12.13, 14.47 |
| 4 | 28.40 | 910 | 32.04 | 47% | 16.46, 2.26, 28.40, 4.53 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 1
- route_ctx: 262144
- gen_avg: 32.72
- gen_last: 25.16
- prefill_avg: 488.86
- prefill_last: 64.26
- cache_pct: 75.8
- spec_pct: 50.82
- tau: 2.32
- kv_pct: 0
- kv_peak: 27259
- tok_prompt: 32503
- tok_cached: 101809
- tok_pred: 3536
- q_proc: 0
- q_def: 0
- lookup_pct: 57.14
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
