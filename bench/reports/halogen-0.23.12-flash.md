# bench halogen 0.23.12 — profile flash

- date: 2026-12-22T01:27:10+0300 | engine: halogen (version 0.23.12)
- profile: flash | model: qwen3.8-flash-next
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.38 | 56 | 156 | 113.20 |
| 2 | 1.24 | 56 | 156 | 125.63 |
| 3 | 1.24 | 56 | 156 | 125.85 |

median: wall 1.24s | decode 125.63 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 6.07 | 21 | 400 | 65.91 |
| 2 | 5.94 | 21 | 400 | 67.32 |
| 3 | 5.94 | 21 | 400 | 67.36 |

median: wall 5.94s | decode 67.32 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.75 | 4980 | 26 | 9.45 | 2466.1 | - |
| 2 | 0.25 | 5031 | 14 | 55.04 | 112.3 | - |
| 3 | 0.34 | 5064 | 23 | 67.49 | 100.1 | - |
| 4 | 0.42 | 5112 | 24 | 56.94 | 114.4 | - |
| 5 | 0.35 | 5165 | 22 | 62.81 | 124.5 | - |
| 6 | 0.37 | 5211 | 24 | 64.48 | 112.2 | - |
| 7 | 0.39 | 5262 | 26 | 67.11 | 120.9 | - |
| 8 | 0.29 | 5310 | 15 | 52.42 | 109.2 | - |
| 9 | 0.32 | 5349 | 22 | 69.50 | 112.2 | - |
| 10 | 0.35 | 5394 | 23 | 65.76 | 110.4 | - |
| 11 | 0.33 | 5441 | 25 | 76.10 | 115.5 | - |
| 12 | 0.31 | 5490 | 19 | 62.09 | 119.4 | - |
| 13 | 0.34 | 5537 | 24 | 71.64 | 122.2 | - |
| 14 | 0.31 | 5585 | 21 | 67.12 | 112.5 | - |
| 15 | 0.33 | 5633 | 22 | 67.74 | 119.2 | - |

total: 15 turn(s), wall summed 7.44s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.45 | 4980 | 26 | 57.87 | 171.6 | - |
| 2 | 0.27 | 5031 | 14 | 52.24 | 110.3 | - |
| 3 | 0.34 | 5064 | 23 | 67.79 | 100.0 | - |
| 4 | 0.43 | 5112 | 24 | 55.91 | 111.7 | - |
| 5 | 0.34 | 5165 | 22 | 63.97 | 121.0 | - |
| 6 | 0.37 | 5211 | 24 | 64.76 | 110.6 | - |
| 7 | 0.39 | 5262 | 26 | 66.01 | 117.9 | - |
| 8 | 0.27 | 5310 | 15 | 55.11 | 109.4 | - |
| 9 | 0.31 | 5349 | 22 | 70.28 | 110.6 | - |
| 10 | 0.36 | 5394 | 23 | 63.17 | 110.2 | - |
| 11 | 0.33 | 5441 | 25 | 76.90 | 112.7 | - |
| 12 | 0.30 | 5490 | 19 | 63.08 | 115.9 | - |
| 13 | 0.33 | 5537 | 24 | 72.54 | 120.6 | - |
| 14 | 0.31 | 5585 | 21 | 67.92 | 111.2 | - |
| 15 | 0.32 | 5633 | 22 | 68.47 | 117.5 | - |

total: 15 turn(s), wall summed 5.13s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=13.05s | the same prefix again (turn 2, cache hit)=0.48s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 5.54 | 456 | 82.35 | 66% | 5.54, 2.14 |
| 4 | 8.08 | 912 | 112.81 | 90% | 8.02, 3.21, 8.08, 3.44 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.23.12
- slots: 4
- context: 262144
- engine_up: 1
- requests_total: 51
- busy_for_seconds: 0
- cache_hits_total: 41
- cache_misses_total: 11
- cache_hit_pct: 78.8
- cache_prompt_tokens_saved_total: 180884
- cache_entries: 21
- cache_bytes: 1273676964
- cache_evicted_total: 6
- cache_disk_bytes: 2130137152
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 0
- draft_tokens_total: 3042
- draft_tokens_accepted_total: 2432
- draft_accept_pct: 79.9
- kv_pool_positions: 524288
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 0
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
