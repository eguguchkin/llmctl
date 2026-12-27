# bench gufo 0.45.0 — profile glimmer

- date: 2026-12-27T17:03:49+0300 | engine: gufo (version 0.45.0)
- profile: glimmer | model: muse-glimmer-1.5-30b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.37 | 195 | 134 | 98.07 |
| 2 | 0.86 | 195 | 134 | 156.43 |
| 3 | 0.86 | 195 | 134 | 156.15 |

median: wall 0.86s | decode 156.15 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 15.94 | 164 | 400 | 25.10 |
| 2 | 15.47 | 164 | 400 | 25.86 |
| 3 | 15.46 | 164 | 400 | 25.88 |

median: wall 15.47s | decode 25.86 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 10.56 | 4849 | 21 | 1.99 | 10371.038657 | none |
| 2 | 0.19 | 4891 | 12 | 63.67 | 89.897941 | live |
| 3 | 0.35 | 4919 | 22 | 63.45 | 75.567921 | live |
| 4 | 0.36 | 4964 | 23 | 63.80 | 92.219761 | live |
| 5 | 0.28 | 5013 | 20 | 72.68 | 91.665284 | live |
| 6 | 0.28 | 5054 | 23 | 83.56 | 90.269519 | live |
| 7 | 0.28 | 5101 | 25 | 90.44 | 91.485311 | live |
| 8 | 0.28 | 5145 | 23 | 83.49 | 89.574421 | live |
| 9 | 0.27 | 5189 | 20 | 73.03 | 90.689066 | live |
| 10 | 0.28 | 5229 | 22 | 79.86 | 90.101609 | live |
| 11 | 0.28 | 5272 | 25 | 90.42 | 90.663409 | live |
| 12 | 0.27 | 5318 | 18 | 65.78 | 90.224286 | live |
| 13 | 0.28 | 5361 | 23 | 82.96 | 91.785557 | live |
| 14 | 0.28 | 5405 | 20 | 72.72 | 90.33981 | live |
| 15 | 0.28 | 5449 | 21 | 75.70 | 92.485443 | live |

total: 15 turn(s), wall summed 14.49s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.18 | 4849 | 21 | 114.46 | 0 | ram |
| 2 | 0.10 | 4891 | 12 | 120.87 | 0 | ram |
| 3 | 0.27 | 4919 | 22 | 81.21 | 0 | ram |
| 4 | 0.27 | 4964 | 23 | 85.46 | 0 | ram |
| 5 | 0.18 | 5013 | 20 | 108.70 | 0 | ram |
| 6 | 0.19 | 5054 | 23 | 123.33 | 0 | ram |
| 7 | 0.19 | 5101 | 25 | 133.83 | 0 | ram |
| 8 | 0.19 | 5145 | 23 | 122.37 | 0 | ram |
| 9 | 0.19 | 5189 | 20 | 107.73 | 0 | ram |
| 10 | 0.19 | 5229 | 22 | 116.87 | 0 | ram |
| 11 | 0.19 | 5272 | 25 | 132.24 | 0 | ram |
| 12 | 0.19 | 5318 | 18 | 96.71 | 0 | ram |
| 13 | 0.19 | 5361 | 23 | 122.22 | 0 | ram |
| 14 | 0.19 | 5405 | 20 | 106.75 | 0 | ram |
| 15 | 0.19 | 5449 | 21 | 112.35 | 0 | ram |

total: 15 turn(s), wall summed 2.88s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=63.07s | the same prefix again (turn 2, cache hit)=1.68s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 12.27 | 434 | 35.36 | 23% | 12.27, 0.91 |
| 4 | 13.17 | 868 | 65.91 | 42% | 13.17, 1.25, 13.17, 1.25 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 4
- route_ctx: 524288
- gen_avg: 37.03
- gen_last: 22.81
- prefill_avg: 408.63
- prefill_last: 184.88
- cache_pct: 83.88
- spec_pct: 36.13
- tau: 2.16
- kv_pct: 0
- kv_peak: 27399
- tok_prompt: 34308
- tok_cached: 178466
- tok_pred: 3807
- q_proc: 0
- q_def: 0
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
