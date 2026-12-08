# bench halogen 0.22.4 — profile qwen4-35b

- date: 2026-12-08T12:44:41+0300 | engine: halogen (version 0.22.4)
- profile: qwen4-35b | model: halogen-qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 0.86 | 68 | 154 | 178.59 |
| 2 | 0.77 | 68 | 154 | 199.84 |
| 3 | 0.77 | 68 | 154 | 199.69 |

median: wall 0.77s | decode 199.69 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 3.84 | 32 | 400 | 104.12 |
| 2 | 3.72 | 32 | 400 | 107.42 |
| 3 | 3.72 | 32 | 400 | 107.43 |

median: wall 3.72s | decode 107.42 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.53 | 4991 | 26 | 16.99 | 1342.9 | - |
| 2 | 0.28 | 5040 | 35 | 125.27 | 58.9 | - |
| 3 | 0.20 | 5092 | 23 | 117.75 | 53.5 | - |
| 4 | 0.22 | 5138 | 25 | 115.40 | 59.2 | - |
| 5 | 0.21 | 5190 | 26 | 123.13 | 62.8 | - |
| 6 | 0.24 | 5238 | 26 | 106.38 | 57.9 | - |
| 7 | 0.21 | 5289 | 26 | 122.76 | 60.7 | - |
| 8 | 0.22 | 5335 | 25 | 113.88 | 56.6 | - |
| 9 | 0.19 | 5382 | 22 | 115.69 | 60.4 | - |
| 10 | 0.19 | 5425 | 23 | 121.06 | 57.9 | - |
| 11 | 0.19 | 5470 | 25 | 130.34 | 58.9 | - |
| 12 | 0.18 | 5517 | 19 | 105.57 | 59.9 | - |
| 13 | 0.23 | 5562 | 24 | 105.96 | 62.8 | - |
| 14 | 0.18 | 5608 | 21 | 114.47 | 59.0 | - |
| 15 | 0.19 | 5654 | 22 | 115.24 | 61.0 | - |

total: 15 turn(s), wall summed 4.46s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.26 | 4991 | 26 | 101.01 | 88.1 | - |
| 2 | 0.27 | 5040 | 35 | 127.51 | 57.3 | - |
| 3 | 0.20 | 5092 | 23 | 117.60 | 53.8 | - |
| 4 | 0.21 | 5138 | 25 | 117.87 | 57.4 | - |
| 5 | 0.21 | 5190 | 26 | 125.73 | 61.2 | - |
| 6 | 0.24 | 5238 | 26 | 106.62 | 57.3 | - |
| 7 | 0.21 | 5289 | 26 | 124.41 | 59.4 | - |
| 8 | 0.22 | 5335 | 25 | 115.35 | 55.8 | - |
| 9 | 0.18 | 5382 | 22 | 118.68 | 57.8 | - |
| 10 | 0.19 | 5425 | 23 | 123.05 | 57.0 | - |
| 11 | 0.19 | 5470 | 25 | 131.64 | 57.2 | - |
| 12 | 0.18 | 5517 | 19 | 107.45 | 57.8 | - |
| 13 | 0.22 | 5562 | 24 | 106.95 | 61.3 | - |
| 14 | 0.18 | 5608 | 21 | 115.90 | 57.7 | - |
| 15 | 0.19 | 5654 | 22 | 116.04 | 59.4 | - |

total: 15 turn(s), wall summed 3.15s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=9.80s | the same prefix again (turn 2, cache hit)=0.43s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 3.33 | 454 | 136.37 | 68% | 3.33, 1.22 |
| 4 | 4.49 | 908 | 202.24 | 101% | 4.47, 1.58, 4.49, 1.76 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.22.4
- slots: 4
- context: 300000
- engine_up: 1
- requests_total: 51
- busy_for_seconds: 0
- cache_hits_total: 41
- cache_misses_total: 11
- cache_hit_pct: 78.8
- cache_prompt_tokens_saved_total: 182082
- cache_entries: 19
- cache_bytes: 647345276
- cache_evicted_total: 6
- cache_disk_bytes: 884304064
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 0
- draft_tokens_total: 3952
- draft_tokens_accepted_total: 2706
- draft_accept_pct: 68.5
- kv_pool_positions: 600064
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 0
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
