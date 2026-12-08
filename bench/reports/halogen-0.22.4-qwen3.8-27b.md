# bench halogen 0.22.4 — profile qwen3.8-27b

- date: 2026-12-08T13:32:52+0300 | engine: halogen (version 0.22.4)
- profile: qwen3.8-27b | model: halogen-qwen3.8-27b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.11 | 56 | 156 | 73.89 |
| 2 | 1.96 | 56 | 156 | 79.49 |
| 3 | 1.96 | 56 | 156 | 79.45 |

median: wall 1.96s | decode 79.45 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 12.85 | 21 | 400 | 31.13 |
| 2 | 12.79 | 21 | 400 | 31.28 |
| 3 | 12.79 | 21 | 400 | 31.27 |

median: wall 12.79s | decode 31.27 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 7.53 | 4980 | 26 | 3.45 | 7041.0 | - |
| 2 | 0.40 | 5031 | 14 | 35.00 | 125.6 | - |
| 3 | 0.55 | 5064 | 23 | 41.64 | 120.0 | - |
| 4 | 0.74 | 5112 | 26 | 34.93 | 125.8 | - |
| 5 | 0.57 | 5167 | 26 | 45.72 | 128.9 | - |
| 6 | 0.44 | 5217 | 25 | 56.87 | 125.7 | - |
| 7 | 0.57 | 5269 | 26 | 45.41 | 129.2 | - |
| 8 | 0.40 | 5317 | 15 | 37.13 | 123.7 | - |
| 9 | 0.56 | 5356 | 22 | 39.62 | 126.2 | - |
| 10 | 0.62 | 5401 | 23 | 37.07 | 124.9 | - |
| 11 | 0.56 | 5448 | 25 | 44.87 | 125.1 | - |
| 12 | 0.48 | 5497 | 19 | 39.29 | 126.4 | - |
| 13 | 0.56 | 5544 | 24 | 42.49 | 130.5 | - |
| 14 | 0.48 | 5592 | 21 | 43.32 | 127.0 | - |
| 15 | 0.56 | 5640 | 22 | 39.42 | 129.5 | - |

total: 15 turn(s), wall summed 15.04s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.66 | 4980 | 26 | 39.22 | 184.1 | - |
| 2 | 0.40 | 5031 | 14 | 35.12 | 125.5 | - |
| 3 | 0.55 | 5064 | 23 | 41.57 | 120.3 | - |
| 4 | 0.75 | 5112 | 26 | 34.85 | 125.7 | - |
| 5 | 0.54 | 5167 | 22 | 40.82 | 129.0 | - |
| 6 | 0.44 | 5213 | 25 | 56.82 | 124.4 | - |
| 7 | 0.58 | 5265 | 26 | 44.97 | 128.8 | - |
| 8 | 0.40 | 5313 | 15 | 37.13 | 124.5 | - |
| 9 | 0.55 | 5352 | 22 | 39.69 | 126.4 | - |
| 10 | 0.62 | 5397 | 23 | 37.07 | 124.6 | - |
| 11 | 0.56 | 5444 | 25 | 44.73 | 125.6 | - |
| 12 | 0.48 | 5493 | 19 | 39.22 | 127.0 | - |
| 13 | 0.56 | 5540 | 24 | 42.45 | 130.7 | - |
| 14 | 0.48 | 5588 | 21 | 43.45 | 126.7 | - |
| 15 | 0.56 | 5636 | 22 | 39.35 | 129.7 | - |

total: 15 turn(s), wall summed 8.15s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=50.69s | the same prefix again (turn 2, cache hit)=2.12s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 10.56 | 456 | 43.20 | 54% | 10.56, 3.61 |
| 4 | 17.43 | 912 | 52.33 | 66% | 17.43, 6.75, 11.83, 3.26 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.22.4
- slots: 2
- context: 210000
- engine_up: 1
- requests_total: 51
- busy_for_seconds: 0
- cache_hits_total: 43
- cache_misses_total: 9
- cache_hit_pct: 82.7
- cache_prompt_tokens_saved_total: 181555
- cache_entries: 14
- cache_bytes: 2170269976
- cache_evicted_total: 14
- cache_disk_bytes: 15064457432
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 2
- draft_tokens_total: 4338
- draft_tokens_accepted_total: 2707
- draft_accept_pct: 62.4
- kv_pool_positions: 420096
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 2
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
