# bench gufo 0.40 — profile inkling2-mini

- date: 2026-12-06T02:49:26+0300 | engine: gufo (version 0.40)
- profile: inkling2-mini | model: inkling-2-mini
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 3.70 | 65 | 400 | 108.14 |
| 2 | 3.56 | 65 | 400 | 112.39 |
| 3 | 3.58 | 65 | 400 | 111.61 |

median: wall 3.58s | decode 111.61 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 6.14 | 23 | 400 | 65.19 |
| 2 | 5.98 | 23 | 400 | 66.92 |
| 3 | 6.00 | 23 | 400 | 66.70 |

median: wall 6.00s | decode 66.70 tok/s (over 3 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.42 | 5158 | 108 | 31.58 | 2162.656503 | none |
| 2 | 1.32 | 5201 | 106 | 80.27 | 122.247673 | ram |
| 3 | 1.12 | 5242 | 90 | 80.35 | 114.591447 | ram |
| 4 | 1.72 | 5281 | 118 | 68.55 | 113.146263 | ram |
| 5 | 1.44 | 5329 | 109 | 75.48 | 120.046143 | ram |
| 6 | 1.25 | 5374 | 91 | 72.67 | 120.115421 | ram |
| 7 | 1.40 | 5421 | 106 | 75.90 | 120.440021 | ram |
| 8 | 1.13 | 5462 | 73 | 64.69 | 113.679186 | ram |
| 9 | 1.35 | 5493 | 103 | 76.04 | 111.811785 | ram |
| 10 | 1.42 | 5533 | 107 | 75.27 | 114.924136 | ram |
| 11 | 1.24 | 5577 | 103 | 83.36 | 121.865106 | ram |
| 12 | 1.08 | 5620 | 73 | 67.72 | 119.730624 | ram |
| 13 | 1.55 | 5658 | 113 | 73.11 | 112.473834 | ram |
| 14 | 1.03 | 5698 | 84 | 81.35 | 114.643385 | ram |
| 15 | 1.79 | 5744 | 128 | 71.32 | 121.346272 | ram |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 22.27s

follow-up 25k: not run (no successful runs)

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 6.18 | 600 | 97.08 | 87% | 6.18, 4.25 |
| 4 | 11.03 | 1200 | 108.82 | 98% | 7.22, 11.03, 10.67, 3.82 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 262144
- gen_avg: 72.23
- gen_last: 78.96
- prefill_avg: 2045.85
- prefill_last: 2257.3
- cache_pct: 69.91
- spec_pct: 71.2
- tau: 2.36
- kv_pct: 0
- kv_peak: 27195
- tok_prompt: 32922
- tok_cached: 76487
- tok_pred: 5856
- q_proc: 0
- q_def: 0
- lookup_pct: 52.29
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
