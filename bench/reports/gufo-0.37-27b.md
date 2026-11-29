# bench gufo 0.37 — профиль 27b

- дата: 2026-11-28T00:43:17+0300 | движок: gufo (версия 0.37)
- профиль: 27b | модель: qwen3.8-27b
- фикстура: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- параметры: runs=1, parallel=2,4 | лимит прогона: 3600с

## 1. Соло-декод (канон-фикстура, reasoning off)

| прогон | wall,с | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.18 | 56 | 155 | 71.04 |

медиана: wall 2.18с | decode 71.04 tok/s (по 1 прогонам)

## 2. Короткий проза-запрос

| прогон | wall,с | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 19.52 | 25 | 400 | 20.49 |

медиана: wall 19.52с | decode 20.49 tok/s (по 1 прогонам)

## 3. Агентская сессия (15 ходов) + follow-up-cache

| ход | wall,с | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 1.30 | 6419 | 32 | 24.55 | 0 | disk |
| 2 | 0.93 | 6479 | 21 | 22.57 | 0 | disk |
| 3 | 1.07 | 6523 | 19 | 17.69 | 302.551121 | live |
| 4 | 1.06 | 6572 | 24 | 22.68 | 296.01482599999997 | live |
| 5 | 1.47 | 6628 | 33 | 22.39 | 300.141058 | live |
| 6 | 0.95 | 6687 | 20 | 21.06 | 294.867092 | live |
| 7 | 0.76 | 6741 | 21 | 27.65 | 299.643858 | live |
| 8 | 0.84 | 6787 | 12 | 14.20 | 299.94705899999997 | live |
| 9 | 0.94 | 6825 | 17 | 18.02 | 295.051392 | live |
| 10 | 0.95 | 6871 | 20 | 21.11 | 298.287156 | live |
| 11 | 0.76 | 6919 | 15 | 19.69 | 300.877032 | live |
| 12 | 1.09 | 6963 | 23 | 21.16 | 303.886284 | live |
| 13 | 0.87 | 7016 | 13 | 14.98 | 301.105595 | live |
| 14 | 0.78 | 7058 | 22 | 28.05 | 305.658387 | live |
| 15 | 0.77 | 7111 | 18 | 23.33 | 303.141195 | live |

* из timings движка; «-» — движок timings не прислал
итого сессия: 15 ход(ов), wall суммарный 14.56с

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=50.77с turn2=1.92с reuse=live

## 4. Параллельная нагрузка

| N | wall,с | Σtok | aggregate tok/s | % от соло | per-request walls,с |
|---|---|---|---|---|---|
| 2 | 16.40 | 455 | 27.74 | 39% | 16.40, 2.19 |
| 4 | 32.53 | 910 | 27.98 | 39% | 16.27, 2.12, 32.52, 18.37 |

## Engine metrics (adapter)

- metrics_note: cumulative counters since server start; derived 'avg' — Σтокены/Σвремя прогона (ratio-of-sums)
- route_spec: dflash2
- route_sessions: 1
- route_ctx: 262144
- gen_avg: 27.82
- gen_last: 21.22
- prefill_avg: 499.46
- prefill_last: 63.51
- cache_pct: 83.31
- spec_pct: 41.5
- tau: 1.64
- kv_pct: 0
- kv_peak: 25277
- tok_prompt: 25496
- tok_cached: 127242
- tok_pred: 2431
- q_proc: 0
- q_def: 0
- device_lost: 0

## Вывод

> (заполняется человеком после прогона)
