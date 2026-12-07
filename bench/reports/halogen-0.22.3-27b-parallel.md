# bench halogen 0.22.3 — profile 27b-parallel

- date: 2026-12-08T00:08:10+0300 | engine: halogen (version 0.22.3)
- profile: 27b-parallel | model: halogen-qwen3.8-27b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.00 | 56 | 156 | 78.08 |
| 2 | 2.00 | 56 | 156 | 78.10 |
| 3 | 2.00 | 56 | 156 | 78.06 |

median: wall 2.00s | decode 78.08 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 12.83 | 21 | 400 | 31.18 |
| 2 | 12.85 | 21 | 400 | 31.13 |
| 3 | 12.85 | 21 | 400 | 31.13 |

median: wall 12.85s | decode 31.13 tok/s (over 3 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.58 | 4951 | 26 | 44.64 | 122.7 | - |
| 2 | 0.40 | 5002 | 14 | 35.08 | 125.5 | - |
| 3 | 0.55 | 5035 | 23 | 41.68 | 120.6 | - |
| 4 | 0.76 | 5083 | 26 | 34.15 | 125.8 | - |
| 5 | 0.57 | 5138 | 26 | 45.63 | 128.4 | - |
| 6 | 0.44 | 5188 | 25 | 56.91 | 125.5 | - |
| 7 | 0.52 | 5240 | 27 | 51.82 | 128.3 | - |
| 8 | 0.40 | 5289 | 15 | 37.21 | 124.1 | - |
| 9 | 0.56 | 5328 | 22 | 39.62 | 126.2 | - |
| 10 | 0.59 | 5373 | 23 | 39.20 | 124.7 | - |
| 11 | 0.52 | 5420 | 27 | 52.10 | 124.7 | - |
| 12 | 0.50 | 5471 | 21 | 41.87 | 126.7 | - |
| 13 | 0.56 | 5520 | 24 | 42.51 | 130.2 | - |
| 14 | 0.42 | 5568 | 21 | 49.41 | 126.7 | - |
| 15 | 0.56 | 5616 | 22 | 39.29 | 129.8 | - |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 7.94s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=49.93s turn2=1.48s reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 10.56 | 456 | 43.17 | 55% | 10.56, 3.62 |
| 4 | 15.30 | 912 | 59.60 | 76% | 14.92, 3.28, 15.30, 3.73 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.22.3
- slots: 2
- context: 210000
- engine_up: 1
- requests_total: 66
- busy_for_seconds: 0
- cache_hits_total: 55
- cache_misses_total: 12
- cache_hit_pct: 82.1
- cache_prompt_tokens_saved_total: 208287
- cache_entries: 14
- cache_bytes: 2170269976
- cache_evicted_total: 23
- cache_disk_bytes: 4910909208
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 0
- draft_tokens_total: 7818
- draft_tokens_accepted_total: 4841
- draft_accept_pct: 61.9
- kv_pool_positions: 420096
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 4
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
