# bench halogen 0.22.3 — profile qwen4-35b

- date: 2026-12-08T09:55:20+0300 | engine: halogen (version 0.22.3)
- profile: qwen4-35b | model: halogen-qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 0.93 | 68 | 154 | 166.11 |
| 2 | 0.93 | 68 | 154 | 166.02 |
| 3 | 0.93 | 68 | 154 | 166.13 |

median: wall 0.93s | decode 166.11 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 3.61 | 32 | 400 | 110.79 |
| 2 | 3.61 | 32 | 400 | 110.73 |
| 3 | 3.61 | 32 | 400 | 110.74 |

median: wall 3.61s | decode 110.74 tok/s (over 3 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.25 | 4962 | 26 | 102.42 | 68.9 | - |
| 2 | 0.30 | 5011 | 35 | 118.12 | 57.9 | - |
| 3 | 0.27 | 5063 | 25 | 92.33 | 53.0 | - |
| 4 | 0.32 | 5111 | 27 | 84.32 | 57.6 | - |
| 5 | 0.27 | 5165 | 28 | 105.17 | 60.6 | - |
| 6 | 0.22 | 5215 | 26 | 118.88 | 56.6 | - |
| 7 | 0.23 | 5266 | 27 | 115.87 | 60.1 | - |
| 8 | 0.24 | 5313 | 27 | 111.25 | 55.9 | - |
| 9 | 0.23 | 5362 | 22 | 93.55 | 58.0 | - |
| 10 | 0.21 | 5405 | 23 | 107.61 | 57.0 | - |
| 11 | 0.23 | 5450 | 25 | 109.91 | 58.0 | - |
| 12 | 0.20 | 5497 | 21 | 103.33 | 58.4 | - |
| 13 | 0.22 | 5544 | 24 | 108.14 | 60.1 | - |
| 14 | 0.19 | 5590 | 21 | 110.16 | 58.1 | - |
| 15 | 0.22 | 5636 | 22 | 101.08 | 59.6 | - |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 3.61s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=10.02s turn2=0.51s reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 3.34 | 454 | 136.03 | 82% | 3.34, 1.15 |
| 4 | 4.69 | 908 | 193.46 | 116% | 4.69, 1.76, 4.65, 1.88 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.22.3
- slots: 4
- context: 300000
- engine_up: 1
- requests_total: 66
- busy_for_seconds: 0
- cache_hits_total: 57
- cache_misses_total: 10
- cache_hit_pct: 85.1
- cache_prompt_tokens_saved_total: 209583
- cache_entries: 25
- cache_bytes: 851770100
- cache_evicted_total: 14
- cache_disk_bytes: 5994578496
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 2
- draft_tokens_total: 6831
- draft_tokens_accepted_total: 4591
- draft_accept_pct: 67.2
- kv_pool_positions: 600064
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 0
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
