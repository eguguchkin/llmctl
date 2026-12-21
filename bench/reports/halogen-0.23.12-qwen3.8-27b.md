# bench halogen 0.23.12 — profile qwen3.8-27b

- date: 2026-12-22T00:58:11+0300 | engine: halogen (version 0.23.12)
- profile: qwen3.8-27b | model: qwen3.8-27b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.12 | 56 | 156 | 73.55 |
| 2 | 1.98 | 56 | 156 | 78.66 |
| 3 | 1.98 | 56 | 156 | 78.63 |

median: wall 1.98s | decode 78.63 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 12.88 | 21 | 400 | 31.04 |
| 2 | 12.80 | 21 | 400 | 31.25 |
| 3 | 12.78 | 21 | 400 | 31.29 |

median: wall 12.80s | decode 31.25 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 7.53 | 4980 | 26 | 3.45 | 7029.6 | - |
| 2 | 0.41 | 5031 | 14 | 34.55 | 127.9 | - |
| 3 | 0.56 | 5064 | 23 | 41.07 | 123.0 | - |
| 4 | 0.75 | 5112 | 26 | 34.77 | 126.6 | - |
| 5 | 0.55 | 5167 | 22 | 40.21 | 130.3 | - |
| 6 | 0.44 | 5213 | 25 | 56.31 | 125.9 | - |
| 7 | 0.58 | 5265 | 26 | 44.41 | 130.2 | - |
| 8 | 0.41 | 5313 | 15 | 36.83 | 125.1 | - |
| 9 | 0.56 | 5352 | 22 | 39.36 | 127.8 | - |
| 10 | 0.63 | 5397 | 23 | 36.68 | 125.7 | - |
| 11 | 0.56 | 5444 | 25 | 44.29 | 127.7 | - |
| 12 | 0.49 | 5493 | 19 | 39.03 | 127.4 | - |
| 13 | 0.57 | 5540 | 24 | 42.34 | 130.8 | - |
| 14 | 0.49 | 5588 | 21 | 42.99 | 127.3 | - |
| 15 | 0.56 | 5636 | 22 | 39.05 | 130.7 | - |

total: 15 turn(s), wall summed 15.08s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.67 | 4980 | 26 | 38.97 | 185.9 | - |
| 2 | 0.40 | 5031 | 14 | 34.76 | 127.3 | - |
| 3 | 0.56 | 5064 | 23 | 41.41 | 120.6 | - |
| 4 | 0.74 | 5112 | 26 | 34.91 | 126.9 | - |
| 5 | 0.54 | 5167 | 22 | 40.52 | 129.9 | - |
| 6 | 0.45 | 5213 | 25 | 55.58 | 126.5 | - |
| 7 | 0.58 | 5265 | 26 | 44.49 | 130.9 | - |
| 8 | 0.41 | 5313 | 15 | 36.82 | 125.0 | - |
| 9 | 0.56 | 5352 | 22 | 39.39 | 127.7 | - |
| 10 | 0.62 | 5397 | 23 | 36.85 | 125.3 | - |
| 11 | 0.56 | 5444 | 25 | 44.47 | 126.4 | - |
| 12 | 0.49 | 5493 | 19 | 38.95 | 127.4 | - |
| 13 | 0.57 | 5540 | 24 | 42.30 | 131.0 | - |
| 14 | 0.49 | 5588 | 21 | 43.12 | 127.4 | - |
| 15 | 0.57 | 5636 | 22 | 38.85 | 132.4 | - |

total: 15 turn(s), wall summed 8.21s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=50.01s | the same prefix again (turn 2, cache hit)=1.51s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 10.54 | 456 | 43.26 | 55% | 10.54, 3.60 |
| 4 | 15.25 | 912 | 59.82 | 76% | 14.92, 3.26, 11.78, 15.24 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.23.12
- slots: 2
- context: 210000
- engine_up: 1
- requests_total: 51
- busy_for_seconds: 0
- cache_hits_total: 41
- cache_misses_total: 11
- cache_hit_pct: 78.8
- cache_prompt_tokens_saved_total: 181170
- cache_entries: 13
- cache_bytes: 2015250692
- cache_evicted_total: 13
- cache_disk_bytes: 2870705888
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 0
- draft_tokens_total: 4188
- draft_tokens_accepted_total: 2670
- draft_accept_pct: 63.8
- kv_pool_positions: 420096
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 2
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
