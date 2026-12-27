# bench gufo 0.45.0 — profile qwen4-35b

- date: 2026-12-27T16:59:51+0300 | engine: gufo (version 0.45.0)
- profile: qwen4-35b | model: qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 0.71 | 68 | 153 | 215.76 |
| 2 | 0.63 | 68 | 153 | 243.74 |
| 3 | 0.63 | 68 | 153 | 242.73 |

median: wall 0.63s | decode 242.73 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 4.37 | 32 | 400 | 91.56 |
| 2 | 4.33 | 32 | 400 | 92.38 |
| 3 | 4.42 | 32 | 400 | 90.54 |

median: wall 4.37s | decode 91.56 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.07 | 4991 | 61 | 29.47 | 1413.764893 | none |
| 2 | 0.43 | 5076 | 36 | 83.88 | 71.186666 | live |
| 3 | 0.48 | 5130 | 48 | 99.13 | 66.332656 | live |
| 4 | 0.58 | 5202 | 49 | 84.46 | 71.537456 | live |
| 5 | 0.33 | 5279 | 35 | 105.16 | 75.488934 | live |
| 6 | 0.34 | 5337 | 30 | 89.31 | 71.483525 | live |
| 7 | 0.30 | 5393 | 29 | 96.43 | 76.583431 | live |
| 8 | 0.27 | 5443 | 29 | 108.15 | 72.588633 | live |
| 9 | 0.29 | 5495 | 27 | 91.85 | 72.758868 | live |
| 10 | 0.29 | 5544 | 24 | 82.75 | 72.82515 | live |
| 11 | 0.28 | 5591 | 26 | 92.81 | 75.725482 | live |
| 12 | 0.23 | 5640 | 24 | 102.88 | 74.407231 | live |
| 13 | 0.30 | 5691 | 28 | 94.00 | 74.808184 | live |
| 14 | 0.25 | 5742 | 23 | 92.49 | 72.754119 | live |
| 15 | 0.25 | 5791 | 26 | 103.04 | 76.093504 | live |

total: 15 turn(s), wall summed 6.70s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.63 | 4991 | 61 | 97.06 | 0 | ram |
| 2 | 0.35 | 5076 | 36 | 103.52 | 0 | ram |
| 3 | 0.44 | 5130 | 48 | 108.92 | 0 | ram |
| 4 | 0.48 | 5202 | 49 | 102.97 | 0 | ram |
| 5 | 0.31 | 5279 | 35 | 112.18 | 0 | ram |
| 6 | 0.41 | 5337 | 30 | 73.75 | 0 | ram |
| 7 | 0.22 | 5393 | 29 | 129.46 | 0 | ram |
| 8 | 0.20 | 5443 | 29 | 146.27 | 0 | ram |
| 9 | 0.22 | 5495 | 27 | 120.27 | 0 | ram |
| 10 | 0.22 | 5544 | 24 | 107.59 | 0 | ram |
| 11 | 0.20 | 5591 | 26 | 131.43 | 0 | ram |
| 12 | 0.15 | 5640 | 24 | 157.04 | 0 | ram |
| 13 | 0.22 | 5691 | 28 | 128.46 | 0 | ram |
| 14 | 0.18 | 5742 | 23 | 128.79 | 0 | ram |
| 15 | 0.19 | 5791 | 26 | 134.98 | 0 | ram |

total: 15 turn(s), wall summed 4.42s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=9.33s | the same prefix again (turn 2, cache hit)=0.38s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 3.89 | 453 | 116.41 | 48% | 3.89, 0.98 |
| 4 | 4.37 | 906 | 207.48 | 85% | 4.37, 1.02, 4.36, 1.02 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 4
- route_ctx: 300000
- gen_avg: 106.75
- gen_last: 69.19
- prefill_avg: 3156.2
- prefill_last: 299.39
- cache_pct: 85.11
- spec_pct: 65.49
- tau: 1.7
- kv_pct: 0
- kv_peak: 27442
- tok_prompt: 32493
- tok_cached: 185729
- tok_pred: 4382
- q_proc: 0
- q_def: 0
- lookup_pct: 17.86
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
