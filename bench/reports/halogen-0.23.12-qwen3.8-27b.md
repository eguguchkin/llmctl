# bench halogen 0.23.12 — profile qwen3.8-27b

- date: 2026-12-22T01:33:24+0300 | engine: halogen (version 0.23.12)
- profile: qwen3.8-27b | model: qwen3.8-27b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.13 | 56 | 156 | 73.27 |
| 2 | 1.99 | 56 | 156 | 78.23 |
| 3 | 1.99 | 56 | 156 | 78.46 |

median: wall 1.99s | decode 78.23 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 12.90 | 21 | 400 | 31.00 |
| 2 | 12.82 | 21 | 400 | 31.20 |
| 3 | 12.81 | 21 | 400 | 31.23 |

median: wall 12.82s | decode 31.20 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 7.57 | 4980 | 26 | 3.43 | 7068.0 | - |
| 2 | 0.41 | 5031 | 14 | 34.57 | 128.5 | - |
| 3 | 0.56 | 5064 | 23 | 41.38 | 121.0 | - |
| 4 | 0.75 | 5112 | 26 | 34.68 | 126.4 | - |
| 5 | 0.54 | 5167 | 22 | 40.49 | 129.2 | - |
| 6 | 0.45 | 5213 | 25 | 56.08 | 126.2 | - |
| 7 | 0.58 | 5265 | 26 | 44.57 | 129.4 | - |
| 8 | 0.41 | 5313 | 15 | 36.83 | 124.8 | - |
| 9 | 0.56 | 5352 | 22 | 39.46 | 126.5 | - |
| 10 | 0.64 | 5397 | 23 | 36.16 | 125.2 | - |
| 11 | 0.56 | 5444 | 25 | 44.36 | 125.8 | - |
| 12 | 0.49 | 5493 | 19 | 39.05 | 127.2 | - |
| 13 | 0.57 | 5540 | 24 | 42.28 | 130.6 | - |
| 14 | 0.49 | 5588 | 21 | 42.97 | 128.1 | - |
| 15 | 0.56 | 5636 | 22 | 39.04 | 130.2 | - |

total: 15 turn(s), wall summed 15.12s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.67 | 4980 | 26 | 39.06 | 185.8 | - |
| 2 | 0.41 | 5031 | 14 | 34.40 | 128.1 | - |
| 3 | 0.56 | 5064 | 23 | 41.26 | 122.2 | - |
| 4 | 0.75 | 5112 | 26 | 34.65 | 126.6 | - |
| 5 | 0.54 | 5167 | 22 | 40.51 | 129.4 | - |
| 6 | 0.44 | 5213 | 25 | 56.33 | 125.5 | - |
| 7 | 0.58 | 5265 | 26 | 44.65 | 129.5 | - |
| 8 | 0.41 | 5313 | 15 | 36.32 | 125.9 | - |
| 9 | 0.56 | 5352 | 22 | 39.27 | 128.9 | - |
| 10 | 0.63 | 5397 | 23 | 36.25 | 124.8 | - |
| 11 | 0.56 | 5444 | 25 | 44.49 | 125.8 | - |
| 12 | 0.49 | 5493 | 19 | 38.90 | 127.5 | - |
| 13 | 0.57 | 5540 | 24 | 42.25 | 130.9 | - |
| 14 | 0.49 | 5588 | 21 | 42.87 | 127.8 | - |
| 15 | 0.56 | 5636 | 22 | 39.09 | 130.0 | - |

total: 15 turn(s), wall summed 8.23s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=51.21s | the same prefix again (turn 2, cache hit)=2.13s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 10.67 | 456 | 42.72 | 55% | 10.67, 3.27 |
| 4 | 15.30 | 912 | 59.59 | 76% | 14.92, 3.75, 15.30, 3.29 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.23.12
- slots: 2
- context: 210000
- engine_up: 1
- requests_total: 51
- busy_for_seconds: 0
- cache_hits_total: 43
- cache_misses_total: 9
- cache_hit_pct: 82.7
- cache_prompt_tokens_saved_total: 181530
- cache_entries: 14
- cache_bytes: 2170269976
- cache_evicted_total: 13
- cache_disk_bytes: 5409092944
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 2
- draft_tokens_total: 4275
- draft_tokens_accepted_total: 2710
- draft_accept_pct: 63.4
- kv_pool_positions: 420096
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 2
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
