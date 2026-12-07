# bench halogen 0.22.3 — profile flash

- date: 2026-12-07T23:33:07+0300 | engine: halogen (version 0.22.3)
- profile: flash | model: qwen3.8-flash-next
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.37 | 56 | 156 | 113.70 |
| 2 | 1.24 | 56 | 156 | 126.14 |
| 3 | 1.24 | 56 | 156 | 126.14 |

median: wall 1.24s | decode 126.14 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 6.07 | 21 | 400 | 65.92 |
| 2 | 5.95 | 21 | 400 | 67.22 |
| 3 | 5.96 | 21 | 400 | 67.13 |

median: wall 5.96s | decode 67.13 tok/s (over 3 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.75 | 4951 | 26 | 9.45 | 2472.8 | - |
| 2 | 0.27 | 5002 | 14 | 52.29 | 111.2 | - |
| 3 | 0.38 | 5035 | 23 | 60.41 | 100.1 | - |
| 4 | 0.39 | 5083 | 26 | 66.12 | 111.6 | - |
| 5 | 0.35 | 5138 | 22 | 63.46 | 121.2 | - |
| 6 | 0.34 | 5184 | 25 | 72.93 | 110.4 | - |
| 7 | 0.39 | 5236 | 26 | 66.80 | 115.9 | - |
| 8 | 0.27 | 5284 | 15 | 55.37 | 110.9 | - |
| 9 | 0.31 | 5323 | 22 | 70.69 | 110.5 | - |
| 10 | 0.34 | 5368 | 23 | 68.13 | 110.0 | - |
| 11 | 0.32 | 5415 | 25 | 77.30 | 114.0 | - |
| 12 | 0.30 | 5464 | 21 | 68.84 | 118.2 | - |
| 13 | 0.35 | 5513 | 24 | 68.05 | 123.4 | - |
| 14 | 0.31 | 5561 | 21 | 67.87 | 111.8 | - |
| 15 | 0.32 | 5609 | 22 | 68.72 | 118.3 | - |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 7.40s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=12.97s turn2=0.32s reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 5.55 | 456 | 82.18 | 65% | 5.55, 2.13 |
| 4 | 7.74 | 912 | 117.83 | 93% | 7.73, 3.15, 7.74, 3.44 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.22.3
- slots: 4
- context: 262144
- engine_up: 1
- requests_total: 31
- busy_for_seconds: 0
- cache_hits_total: 26
- cache_misses_total: 6
- cache_hit_pct: 81.2
- cache_prompt_tokens_saved_total: 130329
- cache_entries: 18
- cache_bytes: 1091723112
- cache_evicted_total: 3
- cache_disk_bytes: 6621588732
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 1
- draft_tokens_total: 2754
- draft_tokens_accepted_total: 2168
- draft_accept_pct: 78.7
- kv_pool_positions: 524288
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 0
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
