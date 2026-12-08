# bench halogen 0.22.3 — profile 27b-parallel

- date: 2026-12-08T12:08:56+0300 | engine: halogen (version 0.22.3)
- profile: 27b-parallel | model: halogen-qwen3.8-27b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.12 | 56 | 156 | 73.67 |
| 2 | 1.98 | 56 | 156 | 78.91 |
| 3 | 1.98 | 56 | 156 | 78.91 |

median: wall 1.98s | decode 78.91 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 12.88 | 21 | 400 | 31.04 |
| 2 | 12.80 | 21 | 400 | 31.25 |
| 3 | 12.81 | 21 | 400 | 31.22 |

median: wall 12.81s | decode 31.22 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 7.54 | 4980 | 26 | 3.45 | 7049.3 | - |
| 2 | 0.40 | 5031 | 14 | 35.03 | 125.9 | - |
| 3 | 0.55 | 5064 | 23 | 41.57 | 120.5 | - |
| 4 | 0.75 | 5112 | 26 | 34.84 | 125.9 | - |
| 5 | 0.54 | 5167 | 22 | 40.80 | 128.8 | - |
| 6 | 0.44 | 5213 | 25 | 56.96 | 124.9 | - |
| 7 | 0.58 | 5265 | 26 | 44.95 | 128.8 | - |
| 8 | 0.40 | 5313 | 15 | 37.21 | 124.1 | - |
| 9 | 0.55 | 5352 | 22 | 39.68 | 126.4 | - |
| 10 | 0.62 | 5397 | 23 | 37.05 | 124.5 | - |
| 11 | 0.56 | 5444 | 25 | 44.79 | 125.9 | - |
| 12 | 0.48 | 5493 | 19 | 39.31 | 126.7 | - |
| 13 | 0.56 | 5540 | 24 | 42.53 | 130.5 | - |
| 14 | 0.48 | 5588 | 21 | 43.40 | 126.5 | - |
| 15 | 0.56 | 5636 | 22 | 39.22 | 130.2 | - |

total: 15 turn(s), wall summed 15.03s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.66 | 4980 | 26 | 39.17 | 184.2 | - |
| 2 | 0.40 | 5031 | 14 | 34.96 | 125.6 | - |
| 3 | 0.55 | 5064 | 23 | 41.61 | 120.2 | - |
| 4 | 0.74 | 5112 | 26 | 34.89 | 126.1 | - |
| 5 | 0.54 | 5167 | 22 | 40.81 | 128.9 | - |
| 6 | 0.44 | 5213 | 25 | 57.03 | 124.6 | - |
| 7 | 0.58 | 5265 | 26 | 45.02 | 128.7 | - |
| 8 | 0.40 | 5313 | 15 | 37.17 | 124.2 | - |
| 9 | 0.56 | 5352 | 22 | 39.62 | 126.5 | - |
| 10 | 0.62 | 5397 | 23 | 37.05 | 124.4 | - |
| 11 | 0.56 | 5444 | 25 | 44.77 | 125.5 | - |
| 12 | 0.48 | 5493 | 19 | 39.30 | 127.1 | - |
| 13 | 0.56 | 5540 | 24 | 42.51 | 130.4 | - |
| 14 | 0.48 | 5588 | 21 | 43.36 | 127.1 | - |
| 15 | 0.56 | 5636 | 22 | 39.22 | 130.5 | - |

total: 15 turn(s), wall summed 8.15s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=50.26s | the same prefix again (turn 2, cache hit)=1.47s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 10.66 | 456 | 42.78 | 54% | 10.66, 3.26 |
| 4 | 15.26 | 912 | 59.75 | 76% | 15.26, 15.12, 11.63, 3.60 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.22.3
- slots: 2
- context: 210000
- engine_up: 1
- requests_total: 51
- busy_for_seconds: 0
- cache_hits_total: 43
- cache_misses_total: 9
- cache_hit_pct: 82.7
- cache_prompt_tokens_saved_total: 181490
- cache_entries: 13
- cache_bytes: 2015250692
- cache_evicted_total: 13
- cache_disk_bytes: 9987683320
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 2
- draft_tokens_total: 4188
- draft_tokens_accepted_total: 2667
- draft_accept_pct: 63.7
- kv_pool_positions: 420096
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 2
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
