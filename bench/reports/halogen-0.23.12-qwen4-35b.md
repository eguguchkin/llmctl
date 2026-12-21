# bench halogen 0.23.12 — profile qwen4-35b

- date: 2026-12-22T00:54:11+0300 | engine: halogen (version 0.23.12)
- profile: qwen4-35b | model: qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 0.83 | 68 | 154 | 185.24 |
| 2 | 0.68 | 68 | 154 | 227.32 |
| 3 | 0.68 | 68 | 154 | 228.20 |

median: wall 0.68s | decode 227.32 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 4.42 | 32 | 400 | 90.59 |
| 2 | 3.70 | 32 | 400 | 108.04 |
| 3 | 3.70 | 32 | 400 | 108.09 |

median: wall 3.70s | decode 108.04 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.63 | 4991 | 26 | 15.93 | 1456.1 | - |
| 2 | 0.28 | 5040 | 35 | 122.99 | 60.1 | - |
| 3 | 0.19 | 5092 | 23 | 118.86 | 53.6 | - |
| 4 | 0.22 | 5138 | 25 | 113.65 | 58.6 | - |
| 5 | 0.21 | 5190 | 26 | 126.30 | 62.2 | - |
| 6 | 0.24 | 5238 | 26 | 109.10 | 58.9 | - |
| 7 | 0.20 | 5289 | 26 | 126.68 | 60.9 | - |
| 8 | 0.21 | 5335 | 25 | 120.05 | 57.0 | - |
| 9 | 0.18 | 5382 | 22 | 121.38 | 58.1 | - |
| 10 | 0.18 | 5425 | 23 | 125.41 | 58.8 | - |
| 11 | 0.18 | 5470 | 25 | 135.03 | 59.2 | - |
| 12 | 0.18 | 5517 | 19 | 107.52 | 60.8 | - |
| 13 | 0.21 | 5562 | 24 | 112.78 | 62.9 | - |
| 14 | 0.18 | 5608 | 21 | 118.75 | 58.0 | - |
| 15 | 0.18 | 5654 | 22 | 120.86 | 60.8 | - |

total: 15 turn(s), wall summed 4.48s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.25 | 4991 | 26 | 105.69 | 88.4 | - |
| 2 | 0.31 | 5040 | 35 | 111.76 | 57.8 | - |
| 3 | 0.18 | 5092 | 23 | 130.61 | 52.9 | - |
| 4 | 0.21 | 5138 | 25 | 120.88 | 57.1 | - |
| 5 | 0.20 | 5190 | 26 | 132.33 | 60.8 | - |
| 6 | 0.23 | 5238 | 26 | 114.22 | 57.0 | - |
| 7 | 0.20 | 5289 | 26 | 131.94 | 59.3 | - |
| 8 | 0.20 | 5335 | 25 | 123.57 | 55.0 | - |
| 9 | 0.17 | 5382 | 22 | 126.07 | 56.9 | - |
| 10 | 0.18 | 5425 | 23 | 130.51 | 57.0 | - |
| 11 | 0.18 | 5470 | 25 | 139.44 | 57.0 | - |
| 12 | 0.18 | 5517 | 19 | 106.04 | 57.5 | - |
| 13 | 0.21 | 5562 | 24 | 115.37 | 60.9 | - |
| 14 | 0.17 | 5608 | 21 | 122.41 | 57.2 | - |
| 15 | 0.18 | 5654 | 22 | 124.38 | 58.9 | - |

total: 15 turn(s), wall summed 3.03s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=8.84s | the same prefix again (turn 2, cache hit)=0.46s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 3.68 | 454 | 123.27 | 54% | 3.68, 1.61 |
| 4 | 4.38 | 908 | 207.38 | 91% | 4.34, 1.50, 4.37, 1.62 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.23.12
- slots: 4
- context: 300000
- engine_up: 1
- requests_total: 51
- busy_for_seconds: 0
- cache_hits_total: 41
- cache_misses_total: 11
- cache_hit_pct: 78.8
- cache_prompt_tokens_saved_total: 182080
- cache_entries: 19
- cache_bytes: 647345276
- cache_evicted_total: 6
- cache_disk_bytes: 884304064
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 0
- draft_tokens_total: 4188
- draft_tokens_accepted_total: 2697
- draft_accept_pct: 64.4
- kv_pool_positions: 600064
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 0
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
