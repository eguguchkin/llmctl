# bench gufo 0.37 — profile 27b

- date: 2026-11-28T00:43:17+0300 | engine: gufo (version 0.37)
- profile: 27b | model: qwen3.8-27b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=1, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.18 | 56 | 155 | 71.04 |

median: wall 2.18s | decode 71.04 tok/s (over 1 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 19.52 | 25 | 400 | 20.49 |

median: wall 19.52s | decode 20.49 tok/s (over 1 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.30 | 6419 | 32 | 24.55 | 0 | disk |
| 2 | 0.93 | 6479 | 21 | 22.57 | 0 | disk |
| 3 | 1.07 | 6523 | 19 | 17.69 | 302.551121 | live |
| 4 | 1.06 | 6572 | 24 | 22.68 | 296.01482599999997 | live |
| 5 | 1.47 | 6628 | 33 | 22.39 | 300.141058 | live |
| 6 | 0.95 | 6687 | 20 | 21.06 | 294.867092 | live |
| 7 | 0.76 | 6741 | 21 | 27.65 | 299.643858 | live |
| 8 | 0.84 | 6787 | 12 | 14.20 | 299.94705899999997 | live |
| 9 | 0.94 | 6825 | 17 | 18.02 | 295.051392 | live |
| 10 | 0.95 | 6871 | 20 | 21.11 | 298.287156 | live |
| 11 | 0.76 | 6919 | 15 | 19.69 | 300.877032 | live |
| 12 | 1.09 | 6963 | 23 | 21.16 | 303.886284 | live |
| 13 | 0.87 | 7016 | 13 | 14.98 | 301.105595 | live |
| 14 | 0.78 | 7058 | 22 | 28.05 | 305.658387 | live |
| 15 | 0.77 | 7111 | 18 | 23.33 | 303.141195 | live |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 14.56s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=50.77s turn2=1.92s reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 16.40 | 455 | 27.74 | 39% | 16.40, 2.19 |
| 4 | 32.53 | 910 | 27.98 | 39% | 16.27, 2.12, 32.52, 18.37 |

## Engine metrics (adapter)

- cache_pct: 83.31
- device_lost: 0
- gen_avg: 27.82
- gen_last: 21.22
- kv_pct: 0
- kv_peak: 25277
- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- prefill_avg: 499.46
- prefill_last: 63.51
- q_def: 0
- q_proc: 0
- route_ctx: 262144
- route_sessions: 1
- route_spec: dflash2
- spec_pct: 41.5
- tau: 1.64
- tok_cached: 127242
- tok_pred: 2431
- tok_prompt: 25496

## Conclusion

> (filled in by a human after the run)
