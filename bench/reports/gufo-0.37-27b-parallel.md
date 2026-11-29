# bench gufo 0.37 — профиль 27b-parallel

- дата: 2026-11-28T00:46:01+0300 | движок: gufo (версия 0.37)
- профиль: 27b-parallel | модель: qwen3.8-27b
- фикстура: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- параметры: runs=1, parallel=2,4 | лимит прогона: 3600с

## 1. Соло-декод (канон-фикстура, reasoning off)

| прогон | wall,с | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.25 | 56 | 155 | 68.76 |

медиана: wall 2.25с | decode 68.76 tok/s (по 1 прогонам)

## 2. Короткий проза-запрос

| прогон | wall,с | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 19.57 | 25 | 400 | 20.44 |

медиана: wall 19.57с | decode 20.44 tok/s (по 1 прогонам)

## 3. Агентская сессия (15 ходов) + follow-up-cache

| ход | wall,с | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.30 | 6419 | 32 | 24.52 | 0 | disk |
| 2 | 0.93 | 6479 | 21 | 22.62 | 0 | disk |
| 3 | 1.14 | 6523 | 19 | 16.74 | 311.490717 | live |
| 4 | 1.07 | 6572 | 24 | 22.38 | 300.473685 | live |
| 5 | 1.49 | 6628 | 33 | 22.19 | 306.52628400000003 | live |
| 6 | 0.96 | 6687 | 20 | 20.83 | 300.454129 | live |
| 7 | 0.76 | 6741 | 21 | 27.59 | 303.149651 | live |
| 8 | 0.85 | 6787 | 12 | 14.07 | 303.306371 | live |
| 9 | 1.04 | 6825 | 17 | 16.38 | 385.772186 | live |
| 10 | 0.95 | 6871 | 20 | 21.06 | 302.512811 | live |
| 11 | 0.78 | 6919 | 15 | 19.15 | 125.89137 | disk |
| 12 | 0.94 | 6963 | 23 | 24.45 | 0 | disk |
| 13 | 0.87 | 7016 | 13 | 14.94 | 307.57369500000004 | live |
| 14 | 0.97 | 7058 | 22 | 22.57 | 413.325094 | live |
| 15 | 0.77 | 7111 | 18 | 23.45 | 304.524998 | live |

* из timings движка; «-» — движок timings не прислал
итого сессия: 15 ход(ов), wall суммарный 14.83с

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=50.88с turn2=1.94с reuse=live

## 4. Параллельная нагрузка

| N | wall,с | Σtok | aggregate tok/s | % от соло | per-request walls,с |
|---|---|---|---|---|---|
| 2 | 15.68 | 455 | 29.02 | 42% | 15.68, 3.27 |
| 4 | 21.13 | 910 | 43.07 | 63% | 21.12, 3.49, 21.12, 3.49 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σтокены/Σвремя прогона (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 2
- route_ctx: 210000
- gen_avg: 24.47
- gen_last: 17.02
- prefill_avg: 501.25
- prefill_last: 63.62
- cache_pct: 83.34
- spec_pct: 43.82
- tau: 1.59
- kv_pct: 0
- kv_peak: 25277
- tok_prompt: 25439
- tok_cached: 127299
- tok_pred: 2431
- q_proc: 0
- q_def: 0
- device_lost: 0

## Вывод

> (заполняется человеком после прогона)
