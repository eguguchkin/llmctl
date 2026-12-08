# bench halogen 0.22.3 — profile flash

- date: 2026-12-08T12:05:08+0300 | engine: halogen (version 0.22.3)
- profile: flash | model: qwen3.8-flash-next
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.38 | 56 | 156 | 113.04 |
| 2 | 1.25 | 56 | 156 | 125.31 |
| 3 | 1.24 | 56 | 156 | 125.58 |

median: wall 1.25s | decode 125.31 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 6.12 | 21 | 400 | 65.40 |
| 2 | 6.00 | 21 | 400 | 66.72 |
| 3 | 6.01 | 21 | 400 | 66.53 |

median: wall 6.01s | decode 66.53 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.74 | 4980 | 26 | 9.49 | 2459.5 | - |
| 2 | 0.27 | 5031 | 14 | 52.37 | 112.2 | - |
| 3 | 0.34 | 5064 | 23 | 67.84 | 100.8 | - |
| 4 | 0.42 | 5112 | 24 | 57.28 | 112.0 | - |
| 5 | 0.35 | 5165 | 22 | 63.49 | 124.3 | - |
| 6 | 0.37 | 5211 | 24 | 64.97 | 112.1 | - |
| 7 | 0.36 | 5262 | 26 | 71.63 | 120.0 | - |
| 8 | 0.27 | 5310 | 15 | 55.65 | 108.4 | - |
| 9 | 0.31 | 5349 | 22 | 70.31 | 111.0 | - |
| 10 | 0.35 | 5394 | 23 | 65.03 | 110.0 | - |
| 11 | 0.32 | 5441 | 25 | 77.09 | 114.7 | - |
| 12 | 0.30 | 5490 | 19 | 62.80 | 118.0 | - |
| 13 | 0.33 | 5537 | 24 | 72.49 | 121.6 | - |
| 14 | 0.31 | 5585 | 21 | 68.02 | 112.1 | - |
| 15 | 0.32 | 5633 | 22 | 68.26 | 119.5 | - |

total: 15 turn(s), wall summed 7.37s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.44 | 4980 | 26 | 58.50 | 172.4 | - |
| 2 | 0.26 | 5031 | 14 | 53.34 | 109.5 | - |
| 3 | 0.34 | 5064 | 23 | 68.54 | 99.4 | - |
| 4 | 0.42 | 5112 | 24 | 57.11 | 111.0 | - |
| 5 | 0.34 | 5165 | 22 | 64.87 | 119.9 | - |
| 6 | 0.34 | 5211 | 24 | 69.74 | 110.0 | - |
| 7 | 0.38 | 5262 | 26 | 69.19 | 115.9 | - |
| 8 | 0.28 | 5310 | 15 | 53.62 | 107.2 | - |
| 9 | 0.31 | 5349 | 22 | 71.03 | 110.0 | - |
| 10 | 0.35 | 5394 | 23 | 65.38 | 109.4 | - |
| 11 | 0.32 | 5441 | 25 | 77.61 | 112.1 | - |
| 12 | 0.30 | 5490 | 19 | 63.74 | 115.6 | - |
| 13 | 0.33 | 5537 | 24 | 73.20 | 120.6 | - |
| 14 | 0.31 | 5585 | 21 | 68.67 | 111.0 | - |
| 15 | 0.32 | 5633 | 22 | 69.06 | 117.0 | - |

total: 15 turn(s), wall summed 5.04s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=12.99s | the same prefix again (turn 2, cache hit)=0.33s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 5.59 | 456 | 81.62 | 65% | 5.59, 2.27 |
| 4 | 8.05 | 912 | 113.30 | 90% | 7.98, 3.31, 8.05, 3.49 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.22.3
- slots: 4
- context: 262144
- engine_up: 1
- requests_total: 51
- busy_for_seconds: 0
- cache_hits_total: 43
- cache_misses_total: 9
- cache_hit_pct: 82.7
- cache_prompt_tokens_saved_total: 181204
- cache_entries: 21
- cache_bytes: 1273676964
- cache_evicted_total: 6
- cache_disk_bytes: 9555774620
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 2
- draft_tokens_total: 3024
- draft_tokens_accepted_total: 2424
- draft_accept_pct: 80.2
- kv_pool_positions: 524288
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 0
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
