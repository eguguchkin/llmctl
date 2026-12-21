# bench halogen 0.23.12 — profile flash

- date: 2026-12-22T00:51:58+0300 | engine: halogen (version 0.23.12)
- profile: flash | model: qwen3.8-flash-next
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.38 | 56 | 156 | 112.97 |
| 2 | 1.24 | 56 | 156 | 125.55 |
| 3 | 1.24 | 56 | 156 | 125.51 |

median: wall 1.24s | decode 125.51 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 6.09 | 21 | 400 | 65.65 |
| 2 | 5.95 | 21 | 400 | 67.22 |
| 3 | 5.95 | 21 | 400 | 67.24 |

median: wall 5.95s | decode 67.22 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.74 | 4980 | 26 | 9.49 | 2456.4 | - |
| 2 | 0.26 | 5031 | 14 | 54.87 | 113.2 | - |
| 3 | 0.34 | 5064 | 23 | 67.08 | 100.2 | - |
| 4 | 0.42 | 5112 | 24 | 57.00 | 114.2 | - |
| 5 | 0.35 | 5165 | 22 | 62.85 | 125.1 | - |
| 6 | 0.35 | 5211 | 24 | 68.49 | 112.8 | - |
| 7 | 0.37 | 5262 | 26 | 70.87 | 120.1 | - |
| 8 | 0.28 | 5310 | 15 | 54.09 | 112.2 | - |
| 9 | 0.32 | 5349 | 22 | 69.73 | 111.2 | - |
| 10 | 0.36 | 5394 | 23 | 63.21 | 111.3 | - |
| 11 | 0.33 | 5441 | 25 | 76.18 | 115.2 | - |
| 12 | 0.31 | 5490 | 19 | 61.91 | 119.3 | - |
| 13 | 0.34 | 5537 | 24 | 71.69 | 122.2 | - |
| 14 | 0.31 | 5585 | 21 | 67.33 | 113.2 | - |
| 15 | 0.33 | 5633 | 22 | 67.38 | 120.2 | - |

total: 15 turn(s), wall summed 7.39s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.45 | 4980 | 26 | 58.02 | 171.7 | - |
| 2 | 0.27 | 5031 | 14 | 52.15 | 110.3 | - |
| 3 | 0.34 | 5064 | 23 | 67.75 | 100.3 | - |
| 4 | 0.42 | 5112 | 24 | 57.10 | 112.4 | - |
| 5 | 0.34 | 5165 | 22 | 63.79 | 121.5 | - |
| 6 | 0.37 | 5211 | 24 | 64.72 | 110.3 | - |
| 7 | 0.38 | 5262 | 26 | 68.36 | 116.5 | - |
| 8 | 0.27 | 5310 | 15 | 55.55 | 107.6 | - |
| 9 | 0.31 | 5349 | 22 | 70.08 | 111.0 | - |
| 10 | 0.35 | 5394 | 23 | 65.84 | 110.2 | - |
| 11 | 0.33 | 5441 | 25 | 76.88 | 113.1 | - |
| 12 | 0.30 | 5490 | 19 | 62.79 | 116.2 | - |
| 13 | 0.33 | 5537 | 24 | 72.30 | 120.4 | - |
| 14 | 0.31 | 5585 | 21 | 67.80 | 112.2 | - |
| 15 | 0.32 | 5633 | 22 | 68.35 | 118.1 | - |

total: 15 turn(s), wall summed 5.10s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=12.98s | the same prefix again (turn 2, cache hit)=0.48s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 5.55 | 456 | 82.13 | 65% | 5.55, 2.27 |
| 4 | 7.30 | 912 | 124.89 | 100% | 7.29, 3.16, 7.30, 3.33 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.23.12
- slots: 4
- context: 262144
- engine_up: 1
- requests_total: 46
- busy_for_seconds: 0
- cache_hits_total: 40
- cache_misses_total: 7
- cache_hit_pct: 85.1
- cache_prompt_tokens_saved_total: 180869
- cache_entries: 15
- cache_bytes: 909769260
- cache_evicted_total: 3
- cache_disk_bytes: 1000023232
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 0
- draft_tokens_total: 3013
- draft_tokens_accepted_total: 2409
- draft_accept_pct: 80.0
- kv_pool_positions: 524288
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 0
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
