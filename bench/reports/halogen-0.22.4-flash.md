# bench halogen 0.22.4 — profile flash

- date: 2026-12-08T12:50:55+0300 | engine: halogen (version 0.22.4)
- profile: flash | model: qwen3.8-flash-next
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.38 | 56 | 156 | 112.88 |
| 2 | 1.24 | 56 | 156 | 125.41 |
| 3 | 1.24 | 56 | 156 | 125.40 |

median: wall 1.24s | decode 125.40 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 6.15 | 21 | 400 | 65.03 |
| 2 | 6.03 | 21 | 400 | 66.35 |
| 3 | 6.03 | 21 | 400 | 66.33 |

median: wall 6.03s | decode 66.33 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.78 | 4980 | 26 | 9.34 | 2501.3 | - |
| 2 | 0.27 | 5031 | 14 | 52.13 | 111.3 | - |
| 3 | 0.34 | 5064 | 23 | 67.12 | 101.5 | - |
| 4 | 0.42 | 5112 | 24 | 56.97 | 114.3 | - |
| 5 | 0.35 | 5165 | 22 | 63.31 | 123.8 | - |
| 6 | 0.35 | 5211 | 24 | 69.28 | 112.1 | - |
| 7 | 0.38 | 5262 | 26 | 68.23 | 120.5 | - |
| 8 | 0.28 | 5310 | 15 | 53.11 | 108.5 | - |
| 9 | 0.31 | 5349 | 22 | 70.21 | 111.6 | - |
| 10 | 0.35 | 5394 | 23 | 64.96 | 110.1 | - |
| 11 | 0.32 | 5441 | 25 | 77.24 | 114.7 | - |
| 12 | 0.30 | 5490 | 19 | 62.74 | 118.4 | - |
| 13 | 0.33 | 5537 | 24 | 72.38 | 122.0 | - |
| 14 | 0.31 | 5585 | 21 | 68.17 | 111.9 | - |
| 15 | 0.32 | 5633 | 22 | 68.05 | 119.7 | - |

total: 15 turn(s), wall summed 7.43s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.44 | 4980 | 26 | 58.50 | 172.3 | - |
| 2 | 0.26 | 5031 | 14 | 52.95 | 110.1 | - |
| 3 | 0.34 | 5064 | 23 | 68.30 | 99.9 | - |
| 4 | 0.39 | 5112 | 24 | 61.47 | 111.4 | - |
| 5 | 0.34 | 5165 | 22 | 64.27 | 120.5 | - |
| 6 | 0.34 | 5211 | 24 | 69.69 | 110.4 | - |
| 7 | 0.38 | 5262 | 26 | 68.99 | 116.3 | - |
| 8 | 0.28 | 5310 | 15 | 53.95 | 107.2 | - |
| 9 | 0.31 | 5349 | 22 | 71.42 | 110.1 | - |
| 10 | 0.35 | 5394 | 23 | 65.58 | 109.4 | - |
| 11 | 0.32 | 5441 | 25 | 77.93 | 112.1 | - |
| 12 | 0.30 | 5490 | 19 | 63.52 | 116.0 | - |
| 13 | 0.33 | 5537 | 24 | 73.27 | 120.1 | - |
| 14 | 0.30 | 5585 | 21 | 68.79 | 111.3 | - |
| 15 | 0.32 | 5633 | 22 | 69.20 | 117.2 | - |

total: 15 turn(s), wall summed 5.01s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=13.01s | the same prefix again (turn 2, cache hit)=0.33s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 5.62 | 456 | 81.08 | 65% | 5.62, 2.17 |
| 4 | 8.08 | 912 | 112.86 | 90% | 8.08, 3.33, 8.01, 3.51 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.22.4
- slots: 4
- context: 262144
- engine_up: 1
- requests_total: 51
- busy_for_seconds: 0
- cache_hits_total: 43
- cache_misses_total: 9
- cache_hit_pct: 82.7
- cache_prompt_tokens_saved_total: 181205
- cache_entries: 21
- cache_bytes: 1273676964
- cache_evicted_total: 6
- cache_disk_bytes: 10555797852
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 2
- draft_tokens_total: 3017
- draft_tokens_accepted_total: 2427
- draft_accept_pct: 80.4
- kv_pool_positions: 524288
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 0
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
