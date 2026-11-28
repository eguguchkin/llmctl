# bench halogen 0.21.0 — профиль 27b-parallel

- дата: 2026-11-28T19:48:19+0300 | движок: halogen (версия 0.21.0)
- профиль: 27b-parallel | модель: halogen-qwen3.8-27b
- фикстура: merge_sort_thinking_off.txt (md5 253c7ac50857fe6d0e10fb0d2c5e35c0)
- параметры: runs=3, parallel=2,4 | лимит прогона: 3600с

## 1. Соло-декод (канон-фикстура, reasoning off)

| прогон | wall,с | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 2.06 | 56 | 156 | 75.60 |
| 2 | 2.07 | 56 | 156 | 75.53 |
| 3 | 2.08 | 56 | 156 | 75.17 |

медиана: wall 2.07с | decode 75.53 tok/s (по 3 прогонам)

## 2. Короткий проза-запрос

| прогон | wall,с | prompt | completion | decode tok/s |
|---|---|---|---|---|
| 1 | 13.50 | 25 | 400 | 29.62 |
| 2 | 13.50 | 25 | 400 | 29.62 |
| 3 | 13.51 | 25 | 400 | 29.61 |

медиана: wall 13.50с | decode 29.62 tok/s (по 3 прогонам)

## 3. Агентская сессия (15 ходов) + follow-up-кэш

| ход | wall,с | prompt | completion | tok/s | prompt_ms* | reuse* |
|---|---|---|---|---|---|---|
| 1 | 0.73 | 6419 | 33 | 45.47 | 120.3 | - |
| 2 | 0.73 | 6479 | 19 | 26.01 | 130.2 | - |
| 3 | 0.54 | 6520 | 20 | 37.39 | 124.8 | - |
| 4 | 1.01 | 6569 | 37 | 36.45 | 131.4 | - |
| 5 | 1.20 | 6637 | 39 | 32.63 | 132.9 | - |
| 6 | 0.53 | 6701 | 21 | 39.68 | 127.7 | - |
| 7 | 0.61 | 6755 | 22 | 35.80 | 150.9 | - |
| 8 | 0.38 | 6801 | 13 | 34.33 | 127.7 | - |
| 9 | 0.62 | 6839 | 29 | 46.50 | 128.1 | - |
| 10 | 0.63 | 6896 | 21 | 33.50 | 132.0 | - |
| 11 | 0.72 | 6944 | 29 | 40.04 | 130.6 | - |
| 12 | 0.79 | 7001 | 32 | 40.33 | 131.5 | - |
| 13 | 0.72 | 7062 | 31 | 43.09 | 134.0 | - |
| 14 | 0.75 | 7121 | 34 | 45.09 | 134.1 | - |
| 15 | 0.57 | 7185 | 20 | 34.91 | 135.7 | - |

* из timings движка; «-» — движок timings не прислал
итого сессия: 15 ход(ов), wall суммарный 10.54с

follow-up 25k (turn 1 = a guaranteed cache miss, the per-run nonce prefix): turn1=43.34с turn2=1.77с reuse=-

## 4. Параллельная нагрузка

| N | wall,с | Σtok | aggregate tok/s | % от соло | per-request walls,с |
|---|---|---|---|---|---|
| 2 | 10.85 | 456 | 42.03 | 56% | 10.85, 3.42 |
| 4 | 17.95 | 912 | 50.81 | 67% | 17.95, 3.43, 12.37, 7.09 |

## Движковые метрики (адаптер)

- metrics_note: halogen /metrics — кумулятивные счётчики с старта сервера
- route_spec: halogen 0.21.0
- slots: 2
- context: 210000
- engine_up: 1
- requests_total: 66
- busy_for_seconds: 0
- cache_hits_total: 55
- cache_misses_total: 12
- cache_hit_pct: 82.1
- cache_prompt_tokens_saved_total: 247897
- cache_entries: 14
- cache_bytes: 2170269976
- cache_evicted_total: 24
- cache_disk_bytes: 38003868896
- cache_disk_budget_bytes: 68719476736
- cache_disk_hits_total: 0
- draft_tokens_total: 7208
- draft_tokens_accepted_total: 4701
- draft_accept_pct: 65.2
- kv_pool_positions: 420096
- kv_pool_reserved_tokens: 0
- kv_reserved_pct: 0.0
- kv_pool_waiting: 0
- queue_waited_total: 4
- queue_wait_longest_seconds: 0
- queue_gave_up_total: 0

## Вывод

> (заполняется человеком после прогона)
