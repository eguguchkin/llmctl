# bench halogen 0.23.2 — profile qwen4-35b

- date: 2026-12-12T17:11:14+0300 | engine: halogen (version 0.23.2)
- profile: qwen4-35b | model: qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 5400s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 0.68 | 68 | 154 | 227.31 |
| 2 | 0.68 | 68 | 154 | 227.74 |
| 3 | 0.68 | 68 | 154 | 227.19 |

median: wall 0.68s | decode 227.31 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 3.71 | 32 | 400 | 107.82 |
| 2 | 3.71 | 32 | 400 | 107.87 |
| 3 | 3.71 | 32 | 400 | 107.89 |

median: wall 3.71s | decode 107.87 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.49 | 4991 | 26 | 17.51 | 1318.0 | - |
| 2 | 0.25 | 5040 | 35 | 140.02 | 58.3 | - |
| 3 | 0.19 | 5092 | 23 | 120.44 | 53.1 | - |
| 4 | 0.23 | 5138 | 25 | 109.27 | 59.0 | - |
| 5 | 0.20 | 5190 | 26 | 127.41 | 61.9 | - |
| 6 | 0.23 | 5238 | 26 | 112.51 | 57.9 | - |
| 7 | 0.20 | 5289 | 26 | 128.37 | 61.0 | - |
| 8 | 0.21 | 5335 | 25 | 119.57 | 55.9 | - |
| 9 | 0.18 | 5382 | 22 | 122.88 | 58.2 | - |
| 10 | 0.18 | 5425 | 23 | 127.05 | 57.7 | - |
| 11 | 0.19 | 5470 | 25 | 134.77 | 58.5 | - |
| 12 | 0.19 | 5517 | 19 | 101.99 | 58.7 | - |
| 13 | 0.22 | 5562 | 24 | 111.05 | 62.0 | - |
| 14 | 0.18 | 5608 | 21 | 117.51 | 58.3 | - |
| 15 | 0.18 | 5654 | 22 | 120.42 | 59.8 | - |

total: 15 turn(s), wall summed 4.31s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.24 | 4991 | 26 | 106.17 | 89.3 | - |
| 2 | 0.29 | 5040 | 35 | 120.65 | 59.8 | - |
| 3 | 0.25 | 5092 | 25 | 100.69 | 53.5 | - |
| 4 | 0.23 | 5140 | 25 | 109.94 | 57.9 | - |
| 5 | 0.23 | 5192 | 27 | 118.10 | 61.8 | - |
| 6 | 0.23 | 5241 | 26 | 112.92 | 57.8 | - |
| 7 | 0.21 | 5292 | 27 | 128.78 | 59.7 | - |
| 8 | 0.21 | 5339 | 25 | 120.19 | 55.4 | - |
| 9 | 0.18 | 5386 | 22 | 122.04 | 57.9 | - |
| 10 | 0.18 | 5429 | 23 | 125.39 | 58.1 | - |
| 11 | 0.18 | 5474 | 25 | 135.87 | 58.0 | - |
| 12 | 0.18 | 5521 | 19 | 104.82 | 59.3 | - |
| 13 | 0.21 | 5566 | 24 | 112.41 | 61.8 | - |
| 14 | 0.18 | 5612 | 21 | 116.38 | 59.0 | - |
| 15 | 0.19 | 5658 | 22 | 118.56 | 60.0 | - |

total: 15 turn(s), wall summed 3.19s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=9.46s | the same prefix again (turn 2, cache hit)=0.54s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 3.23 | 454 | 140.60 | 62% | 3.23, 1.17 |
| 4 | 4.46 | 908 | 203.61 | 90% | 4.46, 1.69, 4.38, 1.65 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.23.2
- slots: 4
- context: 300000
- engine_up: 1
- requests_total: 141
- busy_for_seconds: 0
- cache_hits_total: 127
- cache_misses_total: 15
- cache_hit_pct: 89.4
- cache_prompt_tokens_saved_total: 546572
- cache_entries: 26
- cache_bytes: 885840904
- cache_evicted_total: 23
- cache_disk_bytes: 2507698560
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 0
- draft_tokens_total: 11868
- draft_tokens_accepted_total: 8018
- draft_accept_pct: 67.6
- kv_pool_positions: 600064
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 0
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
