# bench gufo 0.40 — profile inkling2-mini

- date: 2026-12-08T19:20:56+0300 | engine: gufo (version 0.40)
- profile: inkling2-mini | model: inkling-2-mini
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 3.49 | 65 | 400 | 114.53 |
| 2 | 3.46 | 65 | 400 | 115.47 |
| 3 | 3.46 | 65 | 400 | 115.58 |

median: wall 3.46s | decode 115.47 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 5.77 | 23 | 400 | 69.33 |
| 2 | 5.66 | 23 | 400 | 70.66 |
| 3 | 5.66 | 23 | 400 | 70.66 |

median: wall 5.66s | decode 70.66 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.29 | 5175 | 107 | 32.53 | 2018.605279 | none |
| 2 | 1.28 | 5218 | 102 | 79.96 | 114.981341 | ram |
| 3 | 1.24 | 5259 | 91 | 73.15 | 109.124591 | ram |
| 4 | 1.68 | 5299 | 119 | 70.74 | 107.190408 | ram |
| 5 | 1.33 | 5345 | 106 | 79.75 | 112.512367 | ram |
| 6 | 1.12 | 5386 | 91 | 81.39 | 111.119296 | ram |
| 7 | 0.93 | 5431 | 77 | 82.59 | 109.70173 | ram |
| 8 | 1.00 | 5473 | 76 | 75.76 | 107.270046 | ram |
| 9 | 1.29 | 5504 | 104 | 80.82 | 103.818151 | ram |
| 10 | 1.33 | 5544 | 110 | 82.65 | 109.270853 | ram |
| 11 | 1.23 | 5588 | 106 | 86.03 | 113.837722 | ram |
| 12 | 1.42 | 5631 | 99 | 69.87 | 112.175643 | ram |
| 13 | 1.42 | 5669 | 114 | 80.29 | 107.637667 | ram |
| 14 | 1.02 | 5709 | 84 | 82.68 | 106.533621 | ram |
| 15 | 1.34 | 5755 | 103 | 77.00 | 114.053812 | ram |

total: 15 turn(s), wall summed 20.91s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.23 | 5175 | 107 | 86.98 | 0 | ram |
| 2 | 1.09 | 5218 | 102 | 93.88 | 0 | ram |
| 3 | 1.10 | 5259 | 91 | 82.78 | 0 | ram |
| 4 | 1.50 | 5299 | 119 | 79.37 | 0 | ram |
| 5 | 1.25 | 5345 | 106 | 84.89 | 0 | ram |
| 6 | 1.01 | 5386 | 91 | 90.27 | 0 | ram |
| 7 | 0.80 | 5431 | 77 | 95.82 | 0 | ram |
| 8 | 0.90 | 5473 | 76 | 84.56 | 0 | ram |
| 9 | 1.17 | 5504 | 104 | 88.82 | 0 | ram |
| 10 | 1.22 | 5544 | 110 | 90.24 | 0 | ram |
| 11 | 1.13 | 5588 | 106 | 94.04 | 0 | ram |
| 12 | 1.31 | 5631 | 99 | 75.61 | 0 | ram |
| 13 | 1.33 | 5669 | 114 | 85.58 | 0 | ram |
| 14 | 0.89 | 5709 | 84 | 94.44 | 0 | ram |
| 15 | 1.13 | 5755 | 103 | 91.07 | 0 | ram |

total: 15 turn(s), wall summed 17.05s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=15.64s | the same prefix again (turn 2, cache hit)=2.10s | reuse=ram — turn 1,2 answered in the reasoning span

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 5.69 | 600 | 105.48 | 91% | 5.69, 3.88 |
| 4 | 11.52 | 1200 | 104.16 | 90% | 7.09, 3.82, 11.52, 7.68 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 262144
- gen_avg: 79.55
- gen_last: 67.75
- prefill_avg: 2154.73
- prefill_last: 1222.06
- cache_pct: 84.88
- spec_pct: 70.44
- tau: 2.37
- kv_pct: 0
- kv_peak: 27510
- tok_prompt: 33145
- tok_cached: 186090
- tok_pred: 7985
- q_proc: 0
- q_def: 0
- lookup_pct: 49.11
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
