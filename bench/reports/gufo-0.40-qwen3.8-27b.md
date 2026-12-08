# bench gufo 0.40 — profile qwen3.8-27b

- date: 2026-12-08T16:27:58+0300 | engine: gufo (version 0.40)
- profile: qwen3.8-27b | model: qwen3.8-27b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.41 | 56 | 155 | 64.40 |
| 2 | 2.08 | 56 | 155 | 74.63 |
| 3 | 2.15 | 56 | 155 | 72.03 |

median: wall 2.15s | decode 72.03 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 14.63 | 21 | 400 | 27.35 |
| 2 | 14.32 | 21 | 400 | 27.94 |
| 3 | 14.33 | 21 | 400 | 27.92 |

median: wall 14.33s | decode 27.92 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 9.33 | 4980 | 21 | 2.25 | 8693.518073 | none |
| 2 | 0.50 | 5027 | 13 | 25.89 | 280.518409 | live |
| 3 | 0.72 | 5060 | 22 | 30.38 | 280.931193 | live |
| 4 | 1.00 | 5108 | 25 | 25.10 | 359.926953 | live |
| 5 | 0.73 | 5163 | 21 | 28.93 | 281.945912 | live |
| 6 | 0.72 | 5209 | 24 | 33.23 | 280.22273 | live |
| 7 | 0.92 | 5261 | 25 | 27.29 | 280.61138 | live |
| 8 | 0.61 | 5309 | 14 | 22.85 | 280.263065 | live |
| 9 | 0.72 | 5348 | 21 | 29.16 | 279.528074 | live |
| 10 | 0.81 | 5393 | 22 | 27.25 | 278.598932 | live |
| 11 | 0.72 | 5440 | 24 | 33.14 | 282.727842 | live |
| 12 | 0.72 | 5489 | 18 | 24.83 | 284.46519 | live |
| 13 | 0.72 | 5536 | 23 | 31.96 | 283.65049 | live |
| 14 | 0.72 | 5584 | 20 | 27.78 | 282.942809 | live |
| 15 | 0.71 | 5632 | 21 | 29.36 | 284.03384 | live |

total: 15 turn(s), wall summed 19.66s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.62 | 4980 | 21 | 33.77 | 0 | ram |
| 2 | 0.22 | 5027 | 13 | 59.56 | 0 | ram |
| 3 | 0.43 | 5060 | 22 | 50.83 | 0 | ram |
| 4 | 0.62 | 5108 | 25 | 40.13 | 0 | ram |
| 5 | 0.43 | 5163 | 21 | 48.89 | 0 | ram |
| 6 | 0.43 | 5209 | 24 | 56.02 | 0 | ram |
| 7 | 0.63 | 5261 | 25 | 39.88 | 0 | ram |
| 8 | 0.32 | 5309 | 14 | 43.33 | 0 | ram |
| 9 | 0.44 | 5348 | 21 | 47.97 | 0 | ram |
| 10 | 0.52 | 5393 | 22 | 42.08 | 0 | ram |
| 11 | 0.43 | 5440 | 24 | 55.51 | 0 | ram |
| 12 | 0.43 | 5489 | 18 | 41.75 | 0 | ram |
| 13 | 0.43 | 5536 | 23 | 53.09 | 0 | ram |
| 14 | 0.43 | 5584 | 20 | 46.55 | 0 | ram |
| 15 | 0.43 | 5632 | 21 | 49.31 | 0 | ram |

total: 15 turn(s), wall summed 6.82s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=54.09s | the same prefix again (turn 2, cache hit)=1.49s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 12.54 | 455 | 36.27 | 50% | 12.54, 3.26 |
| 4 | 17.97 | 910 | 50.64 | 70% | 17.97, 3.44, 17.97, 3.44 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 210000
- gen_avg: 32.74
- gen_last: 20.67
- prefill_avg: 521.63
- prefill_last: 63.4
- cache_pct: 84.63
- spec_pct: 54.57
- tau: 2.42
- kv_pct: 0
- kv_peak: 27432
- tok_prompt: 32970
- tok_cached: 181514
- tok_pred: 4026
- q_proc: 0
- q_def: 0
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
