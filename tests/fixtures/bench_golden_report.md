# bench engine-x 1.0 — profile prof-x

- date: 2026-11-22T00:00:00+00 | engine: engine-x (version 1.0)
- profile: prof-x | model: model-x
- fixture: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- parameters: runs=2, parallel=2,4 | run limit: 3600s

## 1. Solo decode (canon fixture, reasoning off)

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 1.20 | 140 | 48 | 40.00 |
| 2 | 1.00 | 140 | 40 | 40.00 |

median: wall 1.10s | decode 40.00 tok/s (over 2 runs)

## 2. Short prose request

| run | wall,s | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.00 | 20 | 50 | 25.00 |

median: wall 2.00s | decode 25.00 tok/s (over 1 runs)

## 3. Agent session (15 turns) + follow-up cache

| turn | wall,s | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 2.10 | 6750 | 128 | 60.95 | 4500 | none |
| 2 | 2.20 | 6900 | 128 | 58.18 | 300 | live |
| 3 | 2.30 | 7050 | 128 | 55.65 | 300 | disk |
| 4 | 2.40 | 7200 | 128 | 53.33 | - | - |
| 5 | 2.50 | 7350 | 128 | 51.20 | - | - |
| 6 | 2.60 | 7500 | 128 | 49.23 | - | - |
| 7 | 2.70 | 7650 | 128 | 47.41 | - | - |
| 8 | 2.80 | 7800 | 128 | 45.71 | - | - |
| 9 | 2.90 | 7950 | 128 | 44.14 | - | - |
| 10 | 3.00 | 8100 | 128 | 42.67 | - | - |
| 11 | 3.10 | 8250 | 128 | 41.29 | - | - |
| 12 | 3.20 | 8400 | 128 | 40.00 | - | - |
| 13 | 3.30 | 8550 | 128 | 38.79 | - | - |
| 14 | 3.40 | 8700 | 128 | 37.65 | - | - |
| 15 | 3.50 | 8850 | 128 | 36.57 | - | - |

* from the engine timings; "-" — the engine sent no timings
session total: 15 turn(s), wall summed 42.00s

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=25.00s turn2=2.00s reuse=disk

## 4. Parallel load

| N | wall,s | Σtok | aggregate tok/s | % of solo | per-request walls,s |
|---|---|---|---|---|---|
| 2 | 4.00 | 240 | 60.00 | 150% | 3.90, 4.00 |
| 4 | 5.00 | 400 | 80.00 | 200% | 4.80, 4.90, 5.00, 5.00 |

## Engine metrics (adapter)

- metrics_note: cumulative since server start
- gen_avg: 20.0
- cache_pct: 99.0
- spec_pct: 60.0
- kv_pct: 12.0
- kv_peak: 262144

## Conclusion

> (filled in by a human after the run)
