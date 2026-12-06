# bench gufo 0.40 — profile inkling2-mini

- date: 2026-12-06T03:07:15+0300 | engine: gufo (version 0.40)
- profile: inkling2-mini | model: inkling-2-mini
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 3.75 | 65 | 400 | 106.68 |
| 2 | 3.63 | 65 | 400 | 110.31 |
| 3 | 3.70 | 65 | 400 | 108.13 |

median: wall 3.70s | decode 108.13 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 6.08 | 23 | 400 | 65.75 |
| 2 | 5.97 | 23 | 400 | 66.98 |
| 3 | 5.91 | 23 | 400 | 67.70 |

median: wall 5.97s | decode 66.98 tok/s (over 3 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.43 | 5158 | 108 | 75.30 | 48.12725 | disk |
| 2 | 1.37 | 5201 | 106 | 77.18 | 117.263826 | ram |
| 3 | 1.12 | 5242 | 90 | 80.65 | 115.819702 | ram |
| 4 | 1.71 | 5281 | 118 | 69.16 | 114.547522 | ram |
| 5 | 1.41 | 5329 | 109 | 77.09 | 120.722837 | ram |
| 6 | 1.25 | 5374 | 91 | 72.51 | 120.150936 | ram |
| 7 | 1.37 | 5421 | 106 | 77.56 | 122.361465 | ram |
| 8 | 1.11 | 5462 | 73 | 65.48 | 113.746217 | ram |
| 9 | 1.34 | 5493 | 103 | 76.94 | 108.27386 | ram |
| 10 | 1.42 | 5533 | 107 | 75.28 | 117.307404 | ram |
| 11 | 1.24 | 5577 | 103 | 83.25 | 119.800126 | ram |
| 12 | 1.08 | 5620 | 73 | 67.45 | 122.374645 | ram |
| 13 | 1.55 | 5658 | 113 | 72.98 | 113.98001 | ram |
| 14 | 1.03 | 5698 | 84 | 81.73 | 114.428086 | ram |
| 15 | 1.78 | 5744 | 128 | 71.76 | 120.797114 | ram |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 20.22s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=17.01s turn2=2.22s reuse=ram

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 6.24 | 600 | 96.20 | 89% | 6.24, 4.23 |
| 4 | 10.19 | 1200 | 117.77 | 109% | 5.95, 10.19, 6.11, 10.01 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 262144
- gen_avg: 73.3
- gen_last: 73.57
- prefill_avg: 1955.46
- prefill_last: 234.39
- cache_pct: 79.75
- spec_pct: 71.45
- tau: 2.27
- kv_pct: 0
- kv_peak: 27367
- tok_prompt: 27690
- tok_cached: 109077
- tok_pred: 6524
- q_proc: 0
- q_def: 0
- lookup_pct: 51.77
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
