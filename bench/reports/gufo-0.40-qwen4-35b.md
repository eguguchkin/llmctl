# bench gufo 0.40 — profile qwen4-35b

- date: 2026-12-08T16:32:33+0300 | engine: gufo (version 0.40)
- profile: qwen4-35b | model: qwen4-35b-a3b
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=3, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.46 | 68 | 153 | 105.03 |
| 2 | 1.35 | 68 | 153 | 113.54 |
| 3 | 1.35 | 68 | 153 | 113.04 |

median: wall 1.35s | decode 113.04 tok/s (over 3 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 4.89 | 32 | 400 | 81.79 |
| 2 | 4.80 | 32 | 400 | 83.41 |
| 3 | 4.79 | 32 | 400 | 83.44 |

median: wall 4.80s | decode 83.41 tok/s (over 3 runs)

## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache

**pass 1 — the nonce'd memo (turn-1 miss)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.32 | 4991 | 56 | 24.12 | 1660.469356 | none |
| 2 | 0.44 | 5071 | 37 | 84.36 | 76.860633 | live |
| 3 | 0.54 | 5126 | 48 | 88.63 | 71.322164 | live |
| 4 | 0.50 | 5198 | 42 | 83.86 | 77.234927 | live |
| 5 | 0.42 | 5268 | 35 | 83.72 | 79.480687 | live |
| 6 | 0.61 | 5326 | 49 | 80.38 | 77.723993 | live |
| 7 | 0.59 | 5401 | 47 | 80.15 | 79.398214 | live |
| 8 | 0.41 | 5469 | 34 | 82.66 | 75.680467 | live |
| 9 | 0.46 | 5526 | 35 | 76.80 | 76.794071 | live |
| 10 | 0.61 | 5583 | 43 | 70.29 | 76.886723 | live |
| 11 | 0.54 | 5649 | 40 | 73.58 | 77.634397 | live |
| 12 | 0.57 | 5712 | 42 | 73.05 | 79.035974 | live |
| 13 | 0.48 | 5781 | 38 | 79.23 | 81.480472 | live |
| 14 | 0.41 | 5842 | 35 | 84.70 | 77.407527 | live |
| 15 | 0.63 | 5903 | 48 | 76.51 | 81.491943 | live |

total: 15 turn(s), wall summed 9.54s

**pass 2 — the same memo (turn-1 hit)**

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.65 | 4991 | 56 | 85.58 | 0 | ram |
| 2 | 0.37 | 5071 | 37 | 100.16 | 0 | ram |
| 3 | 0.47 | 5126 | 48 | 101.81 | 0 | ram |
| 4 | 0.43 | 5198 | 42 | 98.57 | 0 | ram |
| 5 | 0.34 | 5268 | 35 | 102.78 | 0 | ram |
| 6 | 0.53 | 5326 | 49 | 92.64 | 0 | ram |
| 7 | 0.51 | 5401 | 47 | 92.65 | 0 | ram |
| 8 | 0.33 | 5469 | 34 | 102.36 | 0 | ram |
| 9 | 0.38 | 5526 | 35 | 92.91 | 0 | ram |
| 10 | 0.53 | 5583 | 43 | 80.49 | 0 | ram |
| 11 | 0.46 | 5649 | 40 | 86.27 | 0 | ram |
| 12 | 0.49 | 5712 | 42 | 85.10 | 0 | ram |
| 13 | 0.39 | 5781 | 38 | 96.38 | 0 | ram |
| 14 | 0.34 | 5842 | 35 | 104.34 | 0 | ram |
| 15 | 0.54 | 5903 | 48 | 88.16 | 0 | ram |

total: 15 turn(s), wall summed 6.77s

* from the engine timings; "-" — the engine sent no timings

follow-up 25k: prefill miss (turn 1, the per-run nonce prefix)=12.22s | the same prefix again (turn 2, cache hit)=0.59s | reuse=live

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 4.45 | 453 | 101.90 | 90% | 4.44, 1.84 |
| 4 | 5.70 | 906 | 158.84 | 141% | 5.70, 2.58, 5.70, 2.59 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σtokens/Σrun-time (ratio-of-sums)
- route_spec: mtp
- route_sessions: 4
- route_ctx: 300000
- gen_avg: 79.69
- gen_last: 52.81
- prefill_avg: 2579.66
- prefill_last: 279.82
- cache_pct: 84.98
- spec_pct: 65.14
- tau: 1.24
- kv_pct: 0
- kv_peak: 27450
- tok_prompt: 32937
- tok_cached: 186287
- tok_pred: 4658
- q_proc: 0
- q_def: 0
- lookup_pct: 15.15
- device_lost: 0

## Conclusion

> (filled in by a human after the run)
