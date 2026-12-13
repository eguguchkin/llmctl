# bench halogen 0.23.4 — profile qwen4-35b

- date: 2026-12-13T14:47:38+0300 | engine: halogen (version 0.23.4)
- profile: qwen4-35b | model: qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 5400s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 0.67 | 68 | 154 | 228.54 |
| 2 | 0.67 | 68 | 154 | 228.47 |
| 3 | 0.67 | 68 | 154 | 228.76 |

median: wall 0.67s | decode 228.54 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 3.70 | 32 | 400 | 108.11 |
| 2 | 3.70 | 32 | 400 | 108.17 |
| 3 | 3.70 | 32 | 400 | 108.19 |

median: wall 3.70s | decode 108.17 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.41 | 4991 | 26 | 18.41 | 1249.8 | - |
| 2 | 0.29 | 5040 | 35 | 120.29 | 57.7 | - |
| 3 | 0.25 | 5092 | 25 | 101.17 | 52.8 | - |
| 4 | 0.20 | 5140 | 25 | 127.71 | 57.9 | - |
| 5 | 0.22 | 5192 | 27 | 120.93 | 60.3 | - |
| 6 | 0.23 | 5241 | 26 | 114.33 | 56.8 | - |
| 7 | 0.24 | 5292 | 27 | 112.64 | 59.4 | - |
| 8 | 0.21 | 5339 | 25 | 120.64 | 54.7 | - |
| 9 | 0.18 | 5386 | 22 | 125.23 | 57.0 | - |
| 10 | 0.18 | 5429 | 23 | 129.67 | 57.2 | - |
| 11 | 0.18 | 5474 | 25 | 139.72 | 56.8 | - |
| 12 | 0.17 | 5521 | 19 | 110.13 | 57.8 | - |
| 13 | 0.21 | 5566 | 24 | 114.78 | 60.9 | - |
| 14 | 0.17 | 5612 | 21 | 121.27 | 57.9 | - |
| 15 | 0.18 | 5658 | 22 | 123.29 | 59.1 | - |

total: 15 turn(s), wall summed 4.31s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.24 | 4991 | 26 | 106.48 | 87.9 | - |
| 2 | 0.31 | 5040 | 35 | 113.26 | 58.0 | - |
| 3 | 0.26 | 5092 | 25 | 95.69 | 53.0 | - |
| 4 | 0.20 | 5140 | 25 | 127.58 | 57.9 | - |
| 5 | 0.22 | 5192 | 27 | 121.14 | 60.0 | - |
| 6 | 0.23 | 5241 | 26 | 111.40 | 56.8 | - |
| 7 | 0.23 | 5292 | 27 | 116.45 | 59.8 | - |
| 8 | 0.20 | 5339 | 25 | 123.69 | 54.8 | - |
| 9 | 0.17 | 5386 | 22 | 125.90 | 57.2 | - |
| 10 | 0.18 | 5429 | 23 | 129.90 | 57.0 | - |
| 11 | 0.18 | 5474 | 25 | 139.34 | 57.0 | - |
| 12 | 0.17 | 5521 | 19 | 111.16 | 57.8 | - |
| 13 | 0.21 | 5566 | 24 | 114.35 | 61.9 | - |
| 14 | 0.17 | 5612 | 21 | 121.26 | 57.4 | - |
| 15 | 0.18 | 5658 | 22 | 124.09 | 59.3 | - |

total: 15 turn(s), wall summed 3.16s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=8.94s | the same prefix again (turn 2, cache hit)=0.55s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 3.27 | 454 | 138.78 | 61% | 3.27, 1.08 |
| 4 | 4.38 | 908 | 207.52 | 91% | 4.37, 1.71, 4.33, 1.68 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.23.4
- slots: 4
- context: 300000
- engine_up: 1
- requests_total: 135
- busy_for_seconds: 0
- cache_hits_total: 126
- cache_misses_total: 10
- cache_hit_pct: 92.6
- cache_prompt_tokens_saved_total: 546695
- cache_entries: 26
- cache_bytes: 885840904
- cache_evicted_total: 14
- cache_disk_bytes: 2435091744
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 0
- draft_tokens_total: 11967
- draft_tokens_accepted_total: 8011
- draft_accept_pct: 66.9
- kv_pool_positions: 600064
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 0
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
