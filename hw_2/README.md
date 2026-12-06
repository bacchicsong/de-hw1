# ДЗ-2

Тот же Open-Meteo, что в ДЗ-1: почасовой прогноз по Москве, latitude=55.75, longitude=37.62.
Репозиторий ДЗ-1: https://github.com/bacchicsong/de-hw1

В дз1 ноутбук писал весь ответ в одну таблицу weather.weather_hourly. Тут сырьё и нормальный срез разделены, гоняет это Airflow.

Живой API не дергаю. Прогноз каждый раз другой, а мне надо два раза прогнать один и тот же вход. В sample_data два json, схема как у API.

Строка везде = один час. В json время без пояса (2026-12-01T00:00), в базу пишу как Europe/Moscow.

## stg

Что пришло в пакете, без правок.

stg.forecast_hourly

| Поле | Тип |
|------|-----|
| batch_id | TEXT, PK вместе с time |
| time | TIMESTAMPTZ |
| temperature_2m | REAL, может быть null |
| relative_humidity_2m | REAL |
| precipitation | REAL |
| wind_speed_10m | REAL |
| loaded_at | TIMESTAMPTZ, default now() |

Повтор того же batch_id: удаляю строки этого пакета и вставляю заново. Другие пакеты остаются.

## ods

Одна актуальная строка на час. Пустую температуру сюда не кладу, она остаётся только в stg.

ods.weather_hourly

| Поле | Тип |
|------|-----|
| time | TIMESTAMPTZ, PK |
| temperature_2m | REAL, NOT NULL |
| relative_humidity_2m | REAL |
| precipitation | REAL |
| wind_speed_10m | REAL |
| batch_id | TEXT |
| updated_at | TIMESTAMPTZ, default now() |

Таблицу целиком не перезаписываю. Смотрю часы текущего пакета:

- time нет в ods - insert
- time есть и цифры те же - не трогаю
- time есть, но температура или что-то ещё поменялось - update

Отдельную отметку загружено по такую-то дату не храню. Новый пакет может поправить уже загруженный час, а не только дописать хвост, так что граница - ключи самого пакета.

Если часа не было в новом json, из ods его не удаляю. Это окно прогноза съехало, а не час отменили.

## История

Та же сущность, час. Ключ time. dbt snapshot, таблица ods.weather_hourly_hist.

Пока dbt_valid_to пустой - версия текущая. Показатели изменились: старую закрываю, пишу новую. Тот же пакет второй раз версию не плодит. Удаления в историю не пишу, причина та же, что выше. Границы версии - это время запуска snapshot, не сам час прогноза.

## Пакеты

batch_1.json - первая загрузка, 4 часа (00:00-03:00). Температура в 01:00 = -3.5.

batch_2.json - те же часы, в 01:00 температура уже -3.0, плюс 04:00 и 05:00.

После batch_1 в ods 4 строки. После batch_2 - 6, и у 01:00 в истории две версии. Повтор batch_2 строки не добавляет.

## Запуск

Пароль и fernet лежат в .env, в гит не коммичу. Пример - .env.example. В DAG креды не зашиты, контейнер берёт их из окружения. Внутри сети хост базы - postgres.

```bash
cd hw_2
cp .env.example .env
docker compose up -d --build
```

UI: http://localhost:8080 , логин admin / admin.

DAG weather_hourly, расписания нет. Trigger w/ config:

```json
{"batch_id": "batch_1"}
```

Потом так же batch_2 и ещё раз batch_2. Если conf пустой, берётся batch_1.

Задачи по порядку: load_stg, dbt_test, dbt_run, dbt_snapshot. Тест до модели. batch_bad.json роняет dbt_test, run и snapshot не стартуют.

Посмотреть слои:

```bash
docker compose exec postgres psql -U weather -d weather -c "select batch_id, count(1) from stg.forecast_hourly group by 1 order by 1;"
docker compose exec postgres psql -U weather -d weather -c "select count(1) as rows, count(distinct time) as uniq from ods.weather_hourly;"
docker compose exec postgres psql -U weather -d weather -c "select time at time zone 'Europe/Moscow' as t, temperature_2m, dbt_valid_to is null as current from ods.weather_hourly_hist order by 1, 3;"
```

## Что вышло

Прогонял 6 декабря. Дополнение к обязательной части: dbt (модель, тесты, вызов из DAG) и SCD2 через snapshot.

| conf | run_id | итог |
|------|--------|------|
| пустой, это batch_1 | manual__2026-12-06T13:45:59+00:00 | success. dbt run вставил 4, snapshot прочитал 4 |
| {"batch_id":"batch_2"} | manual__2026-12-06T13:49:27+00:00 | success. run вставил 3, snapshot тоже 3 |
| ещё раз batch_2 | manual__2026-12-06T13:51:26+00:00 | success. run и snapshot вставили 0 |
| {"batch_id":"batch_bad"} | manual__2026-12-06T13:53:13+00:00 | dbt_test failed, FAIL 1 по пустой температуре. run и snapshot не стартовали |

Сейчас в базе состояние после этих прогонов. ods: 6 строк и 6 разных time. История: 7 строк, у 01:00 закрытая -3.5 и текущая -3. Строка batch_bad лежит только в stg.

Логи задач и вывод psql в evidence/. В логах Airflow замазал кусок weather звёздочками, это имя пользователя базы, он считает его секретом.
