# bench gufo 0.40 — profile flash

- date: 2026-12-05T20:57:01+0300 | engine: gufo (version 0.40)
- profile: flash | model: qwen3.8-flash-next
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.60 | 56 | 165 | 103.23 |
| 2 | 1.43 | 56 | 165 | 115.43 |
| 3 | 1.42 | 56 | 165 | 116.28 |

median: wall 1.43s | decode 115.43 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 7.65 | 21 | 400 | 52.29 |
| 2 | 7.53 | 21 | 400 | 53.12 |
| 3 | 7.52 | 21 | 400 | 53.21 |

median: wall 7.53s | decode 53.12 tok/s (over 3 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 3.21 | 4951 | 25 | 7.79 | 2818.15603 | none |
| 2 | 0.28 | 5002 | 13 | 47.23 | 130.509237 | live |
| 3 | 0.40 | 5035 | 22 | 55.49 | 118.613435 | live |
| 4 | 0.51 | 5083 | 25 | 49.27 | 135.126734 | live |
| 5 | 0.47 | 5138 | 21 | 44.47 | 145.072182 | live |
| 6 | 0.40 | 5184 | 24 | 60.52 | 135.580214 | live |
| 7 | 0.53 | 5236 | 25 | 46.98 | 142.041897 | live |
| 8 | 0.33 | 5284 | 14 | 42.16 | 135.574193 | live |
| 9 | 0.36 | 5323 | 21 | 58.49 | 135.975135 | live |
| 10 | 0.41 | 5368 | 22 | 53.27 | 135.084615 | live |
| 11 | 0.37 | 5415 | 24 | 65.65 | 141.787235 | live |
| 12 | 0.41 | 5464 | 20 | 48.32 | 139.909115 | live |
| 13 | 0.36 | 5513 | 23 | 62.97 | 146.450185 | live |
| 14 | 0.39 | 5561 | 21 | 53.65 | 139.659362 | live |
| 15 | 0.38 | 5610 | 21 | 55.99 | 144.39121 | live |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 8.80s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=15.05s turn2=0.82s reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 6.79 | 465 | 68.47 | 59% | 6.79, 1.95 |
| 4 | 8.57 | 930 | 108.46 | 94% | 8.57, 1.78, 8.56, 1.77 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 262144
- gen_avg: 60.46
- gen_last: 44.31
- prefill_avg: 1547.79
- prefill_last: 182.33
- cache_pct: 75.47
- spec_pct: 67.44
- tau: 2.18
- kv_pct: 0
- kv_peak: 27139
- tok_prompt: 32941
- tok_cached: 101343
- tok_pred: 3491
- q_proc: 0
- q_def: 0
- lookup_pct: 54.79
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
