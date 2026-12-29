# ЛР № 4. Аналитическая витрина — Airbnb Tokyo

## 1. Модель

**Аналитический вопрос:** как различаются цены и характеристики объявлений по районам Токио?

**Источник:** `s3://staging/listings/source_ingested_on=2026-10-01/staging.parquet`

**Результат:** `s3://mart/listings/source_ingested_on=2026-10-01/listings.parquet`

**Гранулярность:** одна строка — одно объявление. Ключ — `id`.

**Меры:** `price` (стоимость за ночь), `minimum_nights`, `number_of_reviews`, `availability_365`, `calculated_host_listings_count`, `reviews_per_month`, `number_of_reviews_ltm`.

**Срезы:** `neighbourhood`, `room_type`, `latitude`, `longitude`.

**Правила агрегации:** количество объявлений — `COUNT(*)`; средняя цена — `AVG(price)` по строкам с заполненной ценой; доля дорогих объявлений — `AVG(quality_flag_price_outlier)`.

**Структура:** одна широкая таблица `listings`. Отдельные измерения не выделялись: все описательные атрибуты уже есть в staging и имеют согласованную гранулярность.

**Флаг качества:** `quality_flag_price_outlier` сохранён из ЛР3 (цена выше 95-го перцентиля). Записи с флагом остаются в витрине и учитываются в анализе.

## 2. Сопоставление полей

| Поле в витрине | Поле в staging | Преобразование | Смысл |
|---|---|---|---|
| `id` | `id` | без изменения | Идентификатор объявления (ключ) |
| `name` | `name` | без изменения | Название объявления |
| `host_id` | `host_id` | без изменения | Идентификатор хоста |
| `host_name` | `host_name` | без изменения | Имя хоста |
| `neighbourhood_group` | `neighbourhood_group` | без изменения | Группа района |
| `neighbourhood` | `neighbourhood` | без изменения | Район Токио |
| `latitude` | `latitude` | без изменения | Широта |
| `longitude` | `longitude` | без изменения | Долгота |
| `room_type` | `room_type` | без изменения | Тип жилья |
| `price` | `price` | без изменения | Цена за ночь |
| `minimum_nights` | `minimum_nights` | без изменения | Минимальное число ночей |
| `number_of_reviews` | `number_of_reviews` | без изменения | Число отзывов |
| `last_review` | `last_review` | без изменения | Дата последнего отзыва |
| `reviews_per_month` | `reviews_per_month` | без изменения | Отзывов в месяц |
| `calculated_host_listings_count` | `calculated_host_listings_count` | без изменения | Число объявлений хоста |
| `availability_365` | `availability_365` | без изменения | Доступность в год |
| `number_of_reviews_ltm` | `number_of_reviews_ltm` | без изменения | Отзывов за 12 мес. |
| `license` | `license` | без изменения | Лицензия |
| `ingested_on` | `ingested_on` | без изменения | Дата загрузки |
| `quality_flag_price_outlier` | `quality_flag_price_outlier` | без изменения | Флаг: цена выше 95-го перцентиля |

## 3. Проверки и ограничения

Проверки выполнены в `notebooks/build_mart.ipynb` (раздел «Проверка результата»).

- `staging = mart = 33 375` строк — гранулярность сохранена.
- Ключ `id`: NULL — 0, дублей — 0.
- Меры в допустимых диапазонах; `price` не содержит NULL.
- Флаг `quality_flag_price_outlier`: в mart — 1670, совпадает со staging.
- Аналитический запрос по районам подтверждает пригодность витрины.

Ограничения:
- Данные — срез на дату выгрузки, а не история изменений.
- Средняя цена считается по строкам с заполненной ценой.
- Витрина не содержит агрегатов — агрегация выполняется в аналитических запросах.
- Экстремальные цены (флаг `quality_flag_price_outlier`) остаются в витрине и влияют на среднее; их можно исключать в аналитических запросах при необходимости.
