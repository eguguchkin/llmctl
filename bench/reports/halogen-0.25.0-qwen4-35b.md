# bench halogen 0.25.0 — profile qwen4-35b

- date: 2026-12-27T16:57:47+0300 | engine: halogen (version 0.25.0)
- profile: qwen4-35b | model: qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 0.86 | 68 | 154 | 178.84 |
| 2 | 0.71 | 68 | 154 | 217.42 |
| 3 | 0.71 | 68 | 154 | 217.60 |

median: wall 0.71s | decode 217.42 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 4.13 | 32 | 400 | 96.87 |
| 2 | 3.45 | 32 | 400 | 115.90 |
| 3 | 3.45 | 32 | 400 | 115.82 |

median: wall 3.45s | decode 115.82 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.37 | 4991 | 26 | 18.99 | 1200.1 | - |
| 2 | 0.28 | 5040 | 35 | 126.19 | 58.6 | - |
| 3 | 0.26 | 5092 | 25 | 95.92 | 53.1 | - |
| 4 | 0.26 | 5140 | 27 | 102.67 | 58.2 | - |
| 5 | 0.24 | 5194 | 28 | 116.51 | 62.1 | - |
| 6 | 0.22 | 5244 | 26 | 117.69 | 57.8 | - |
| 7 | 0.24 | 5295 | 27 | 112.26 | 59.9 | - |
| 8 | 0.20 | 5342 | 27 | 132.85 | 56.8 | - |
| 9 | 0.18 | 5391 | 22 | 124.12 | 57.8 | - |
| 10 | 0.22 | 5434 | 23 | 104.21 | 57.0 | - |
| 11 | 0.18 | 5479 | 25 | 139.87 | 57.5 | - |
| 12 | 0.18 | 5526 | 21 | 116.42 | 60.9 | - |
| 13 | 0.21 | 5573 | 24 | 116.38 | 61.3 | - |
| 14 | 0.17 | 5619 | 21 | 120.63 | 58.0 | - |
| 15 | 0.18 | 5665 | 22 | 122.33 | 61.0 | - |

total: 15 turn(s), wall summed 4.39s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.24 | 4991 | 26 | 108.04 | 87.9 | - |
| 2 | 0.28 | 5040 | 35 | 125.70 | 57.8 | - |
| 3 | 0.19 | 5092 | 23 | 121.84 | 52.6 | - |
| 4 | 0.20 | 5138 | 25 | 127.84 | 56.9 | - |
| 5 | 0.20 | 5190 | 26 | 127.89 | 60.2 | - |
| 6 | 0.23 | 5238 | 26 | 114.67 | 56.8 | - |
| 7 | 0.20 | 5289 | 26 | 133.11 | 59.2 | - |
| 8 | 0.20 | 5335 | 25 | 124.89 | 54.8 | - |
| 9 | 0.17 | 5382 | 22 | 127.92 | 56.7 | - |
| 10 | 0.17 | 5425 | 23 | 132.05 | 56.4 | - |
| 11 | 0.18 | 5470 | 25 | 141.86 | 56.7 | - |
| 12 | 0.17 | 5517 | 19 | 112.35 | 57.4 | - |
| 13 | 0.18 | 5562 | 24 | 133.00 | 60.7 | - |
| 14 | 0.17 | 5608 | 21 | 123.85 | 56.2 | - |
| 15 | 0.17 | 5654 | 22 | 126.40 | 59.0 | - |

total: 15 turn(s), wall summed 2.94s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=8.05s | the same prefix again (turn 2, cache hit)=0.66s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 3.14 | 454 | 144.57 | 66% | 3.14, 1.12 |
| 4 | 4.26 | 908 | 213.06 | 98% | 4.26, 1.44, 4.21, 1.58 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.25.0
- slots: 4
- context: 300000
- engine_up: 1
- requests_total: 51
- busy_for_seconds: 0
- cache_hits_total: 41
- cache_misses_total: 11
- cache_hit_pct: 78.8
- cache_prompt_tokens_saved_total: 182175
- cache_entries: 19
- cache_bytes: 647345276
- cache_evicted_total: 6
- cache_disk_bytes: 884304064
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 0
- draft_tokens_total: 4287
- draft_tokens_accepted_total: 2763
- draft_accept_pct: 64.5
- kv_pool_positions: 600064
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 0
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
