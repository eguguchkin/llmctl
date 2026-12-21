# bench halogen 0.23.12 — profile qwen4-35b

- date: 2026-12-22T01:29:23+0300 | engine: halogen (version 0.23.12)
- profile: qwen4-35b | model: qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 0.84 | 68 | 154 | 183.64 |
| 2 | 0.68 | 68 | 154 | 227.38 |
| 3 | 0.68 | 68 | 154 | 227.93 |

median: wall 0.68s | decode 227.38 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 4.42 | 32 | 400 | 90.54 |
| 2 | 3.69 | 32 | 400 | 108.49 |
| 3 | 3.69 | 32 | 400 | 108.53 |

median: wall 3.69s | decode 108.49 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.47 | 4991 | 26 | 17.74 | 1288.7 | - |
| 2 | 0.31 | 5040 | 35 | 113.51 | 60.4 | - |
| 3 | 0.25 | 5092 | 25 | 101.48 | 53.6 | - |
| 4 | 0.21 | 5140 | 25 | 119.40 | 59.0 | - |
| 5 | 0.24 | 5192 | 27 | 113.26 | 63.0 | - |
| 6 | 0.24 | 5241 | 26 | 109.20 | 58.8 | - |
| 7 | 0.21 | 5292 | 27 | 125.94 | 60.4 | - |
| 8 | 0.21 | 5339 | 25 | 120.91 | 56.3 | - |
| 9 | 0.18 | 5386 | 22 | 120.79 | 59.8 | - |
| 10 | 0.18 | 5429 | 23 | 124.81 | 59.0 | - |
| 11 | 0.18 | 5474 | 25 | 135.80 | 58.9 | - |
| 12 | 0.18 | 5521 | 19 | 105.25 | 60.9 | - |
| 13 | 0.21 | 5566 | 24 | 112.83 | 62.2 | - |
| 14 | 0.18 | 5612 | 21 | 119.00 | 58.2 | - |
| 15 | 0.18 | 5658 | 22 | 119.91 | 61.3 | - |

total: 15 turn(s), wall summed 4.43s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.25 | 4991 | 26 | 105.43 | 88.1 | - |
| 2 | 0.29 | 5040 | 35 | 120.74 | 58.0 | - |
| 3 | 0.25 | 5092 | 25 | 100.63 | 52.7 | - |
| 4 | 0.26 | 5140 | 27 | 104.79 | 57.1 | - |
| 5 | 0.24 | 5194 | 28 | 118.19 | 61.1 | - |
| 6 | 0.22 | 5244 | 26 | 120.12 | 56.7 | - |
| 7 | 0.20 | 5295 | 27 | 132.08 | 59.8 | - |
| 8 | 0.21 | 5342 | 27 | 131.27 | 55.2 | - |
| 9 | 0.18 | 5391 | 22 | 125.26 | 56.8 | - |
| 10 | 0.21 | 5434 | 23 | 107.61 | 56.9 | - |
| 11 | 0.18 | 5479 | 25 | 138.13 | 57.1 | - |
| 12 | 0.18 | 5526 | 19 | 104.41 | 58.1 | - |
| 13 | 0.21 | 5571 | 24 | 114.81 | 61.1 | - |
| 14 | 0.17 | 5617 | 21 | 121.00 | 57.8 | - |
| 15 | 0.18 | 5663 | 22 | 123.89 | 59.3 | - |

total: 15 turn(s), wall summed 3.22s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=8.61s | the same prefix again (turn 2, cache hit)=0.67s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 3.21 | 454 | 141.61 | 62% | 3.21, 1.15 |
| 4 | 4.21 | 908 | 215.69 | 95% | 4.19, 1.61, 4.21, 1.43 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.23.12
- slots: 4
- context: 300000
- engine_up: 1
- requests_total: 51
- busy_for_seconds: 0
- cache_hits_total: 43
- cache_misses_total: 9
- cache_hit_pct: 82.7
- cache_prompt_tokens_saved_total: 182403
- cache_entries: 21
- cache_bytes: 715486884
- cache_evicted_total: 8
- cache_disk_bytes: 1696001312
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 2
- draft_tokens_total: 4273
- draft_tokens_accepted_total: 2743
- draft_accept_pct: 64.2
- kv_pool_positions: 600064
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 0
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
