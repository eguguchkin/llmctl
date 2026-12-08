# bench halogen 0.22.3 — profile qwen4-35b

- date: 2026-12-08T12:10:58+0300 | engine: halogen (version 0.22.3)
- profile: qwen4-35b | model: halogen-qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.02 | 68 | 154 | 150.42 |
| 2 | 0.93 | 68 | 154 | 166.22 |
| 3 | 0.93 | 68 | 154 | 166.53 |

median: wall 0.93s | decode 166.22 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 3.72 | 32 | 400 | 107.65 |
| 2 | 3.60 | 32 | 400 | 111.12 |
| 3 | 3.60 | 32 | 400 | 111.06 |

median: wall 3.60s | decode 111.06 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.53 | 4991 | 26 | 17.00 | 1334.3 | - |
| 2 | 0.30 | 5040 | 35 | 116.65 | 58.6 | - |
| 3 | 0.23 | 5092 | 23 | 102.13 | 53.9 | - |
| 4 | 0.26 | 5138 | 25 | 94.89 | 59.1 | - |
| 5 | 0.25 | 5190 | 26 | 105.51 | 62.0 | - |
| 6 | 0.21 | 5238 | 26 | 120.73 | 57.7 | - |
| 7 | 0.25 | 5289 | 26 | 105.14 | 60.2 | - |
| 8 | 0.21 | 5335 | 25 | 119.24 | 58.0 | - |
| 9 | 0.21 | 5382 | 22 | 102.63 | 59.5 | - |
| 10 | 0.21 | 5425 | 23 | 107.45 | 58.2 | - |
| 11 | 0.23 | 5470 | 25 | 107.87 | 58.6 | - |
| 12 | 0.19 | 5517 | 19 | 101.79 | 59.2 | - |
| 13 | 0.23 | 5562 | 24 | 104.02 | 62.2 | - |
| 14 | 0.19 | 5608 | 21 | 110.24 | 58.7 | - |
| 15 | 0.22 | 5654 | 22 | 100.05 | 61.3 | - |

total: 15 turn(s), wall summed 4.72s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.27 | 4991 | 26 | 95.18 | 88.0 | - |
| 2 | 0.30 | 5040 | 35 | 116.86 | 57.4 | - |
| 3 | 0.22 | 5092 | 23 | 104.59 | 52.8 | - |
| 4 | 0.26 | 5138 | 25 | 97.72 | 58.0 | - |
| 5 | 0.25 | 5190 | 26 | 103.50 | 61.1 | - |
| 6 | 0.21 | 5238 | 26 | 121.43 | 57.9 | - |
| 7 | 0.25 | 5289 | 26 | 105.17 | 59.9 | - |
| 8 | 0.21 | 5335 | 25 | 120.57 | 56.0 | - |
| 9 | 0.21 | 5382 | 22 | 105.47 | 57.3 | - |
| 10 | 0.20 | 5425 | 23 | 116.89 | 57.8 | - |
| 11 | 0.23 | 5470 | 25 | 109.38 | 57.8 | - |
| 12 | 0.18 | 5517 | 19 | 103.17 | 58.2 | - |
| 13 | 0.23 | 5562 | 24 | 104.18 | 60.5 | - |
| 14 | 0.19 | 5608 | 21 | 109.96 | 58.1 | - |
| 15 | 0.22 | 5654 | 22 | 100.80 | 59.9 | - |

total: 15 turn(s), wall summed 3.43s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=9.54s | the same prefix again (turn 2, cache hit)=0.49s | reuse=-

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 3.39 | 454 | 133.87 | 81% | 3.39, 1.20 |
| 4 | 4.77 | 908 | 190.24 | 114% | 4.77, 1.84, 4.71, 1.87 |

## Engine metrics (adapter)

- metrics_note: halogen /metrics — cumulative counters since the server start
- route_spec: halogen 0.22.3
- slots: 4
- context: 300000
- engine_up: 1
- requests_total: 51
- busy_for_seconds: 0
- cache_hits_total: 43
- cache_misses_total: 9
- cache_hit_pct: 82.7
- cache_prompt_tokens_saved_total: 182203
- cache_entries: 19
- cache_bytes: 647345276
- cache_evicted_total: 6
- cache_disk_bytes: 7617972992
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 2
- draft_tokens_total: 3688
- draft_tokens_accepted_total: 2535
- draft_accept_pct: 68.7
- kv_pool_positions: 600064
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 0
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Conclusion

> (filled in by a human after the run)
