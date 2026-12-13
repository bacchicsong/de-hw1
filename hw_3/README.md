# ДЗ-3

Тот же прогноз по Москве, что в [ДЗ-2](../hw_2/README.md). Загрузку не повторяю, витрина читает уже собранный ods.weather_hourly.

Путь: json из hw_2/sample_data, дальше stg и ods как в ДЗ-2, поверх ods view mart.forecast_hour, её читает Metabase.

Смотрю сам, перед выходом утром: холодно ли, будет ли мокрый снег и не разошёлся ли ветер.

Вопросы:

- какая температура по часам и куда она идёт
- в какие часы есть осадки
- сильнее ли ветер после 03:00, чем до

## Витрина

Строка = один час. Ключ time, как в ods.

День не сворачиваю. В выборке одна ночь, 1 декабря 00:00-05:00, дневная строка была бы одна и график строить не из чего.

Беру все строки ods. Пустая температура туда и так не попадает. stg и историю не трогаю. Влажность не кладу, на вопросы выше она не отвечает.

| Поле | Что это |
|------|---------|
| time | TIMESTAMPTZ, ключ |
| temperature_2m | °C, как в ods |
| precipitation | мм за час |
| wind_speed_10m | км/ч |
| has_precip | precipitation > 0 |
| period | до 03:00 или с 03:00, чтобы сравнить ветер |

Это view mart.forecast_hour. Скрипт делает create or replace, отдельной загрузки нет. Цифры всегда текущий ods. Повтор на том же ods даёт те же строки, ничего не копится.

## Порядок

Нужен Docker. Postgres и Airflow поднимаются из hw_2, Metabase отдельно.

С нуля:

1. В hw_2 скопировать .env.example в .env и поднять compose, как в README ДЗ-2. .env в гит не кладу.
2. Прогнать DAG weather_hourly с batch_1, потом batch_2. В ods должно быть 6 часов.
3. Собрать view, команда ниже.
4. Проверки, sql/checks.sql.
5. Metabase, раздел внизу.

## Сборка

Postgres тот же, что в ДЗ-2. Сначала там должны быть слои, иначе ods пустой.

```powershell
cd hw_2
Get-Content ..\hw_3\sql\forecast_hour.sql | docker compose exec -T postgres psql -U weather -d weather -v ON_ERROR_STOP=1
```

Посмотреть:

```powershell
docker compose exec postgres psql -U weather -d weather -c "select time at time zone 'Europe/Moscow' as t, temperature_2m, precipitation, wind_speed_10m, has_precip, period from mart.forecast_hour order by 1;"
```

## Что вышло

Прогнал на текущем ods. После batch_2 там 6 часов, во view те же 6. Осадки в 03:00 и 04:00, у них has_precip = t. В 01:00 температура -3, это уже batch_2, не -3.5.

Повторил create or replace на том же ods: снова 6 строк и 6 разных time, ничего не скопилось.

Вывод psql в evidence/forecast_hour.txt.

## Проверки

Две, скрипт sql/checks.sql. Если что-то не сходится, psql падает.

Первая: time уникален, time, температура и period без null.

Вторая: сумма осадков и число часов с осадками во view те же, что в ods. Час с осадками считается как precipitation > 0, во view это has_precip.

Тоже из hw_2:

```powershell
Get-Content ..\hw_3\sql\checks.sql | docker compose exec -T postgres psql -U weather -d weather -v ON_ERROR_STOP=1
```

Прошло. 6 строк, 6 разных time, пустых нет. Осадки 0.3 и там и там, часов с осадками 2.

Вывод в evidence/checks.txt.

## Дашборд

Metabase, читает mart.forecast_hour. Postgres из hw_2 уже должен быть поднят, view собрана.

```powershell
docker run -d --name metabase --network hw_2_default -p 3000:3000 metabase/metabase:v0.65.9.4
```

Первый старт долгий, у меня минут десять. Потом http://localhost:3000

Логин admin@example.com, пароль Moskva-2026.

База Postgres: хост postgres, порт 5432, база weather, пользователь и пароль как в hw_2/.env.

Три карточки. В каждой SQL, плюс фильтр Metabase по полю period. На дашборде фильтр один, называется Период, висит на всех трёх.

Средняя температура, число. Среднее по часам, °C, не сумма.

```sql
select round(avg(temperature_2m)::numeric, 2) as avg_c
from mart.forecast_hour
```

Температура по часам, линия. Ось Y в °C. На час одна строка, точка = температура этого часа.

```sql
select time, temperature_2m
from mart.forecast_hour
order by time
```

Ветер по периодам, столбцы. Средний ветер внутри period, км/ч.

```sql
select period, round(avg(wind_speed_10m)::numeric, 2) as avg_wind
from mart.forecast_hour
group by period
order by period
```

Без фильтра средняя -3.95, ветра два столбца: до 03:00 ниже, с 03:00 выше. Фильтр "с 03:00" меняет все три: средняя стала -4.53, на линии остаются часы с трёх, на ветре один столбец.

Тот же фильтр в psql:

```sql
select round(avg(temperature_2m)::numeric, 2) as avg_c
from mart.forecast_hour
where period = 'с 03:00';
```

тоже -4.53. Вывод в evidence/bi.txt.

Скрины: evidence/dashboard.png, dashboard_line.png, dashboard_wind.png, dashboard_filter.png, dashboard_filter_wind.png.

## Инкремент

Часовая view как была. Рядом таблица mart.period_stats: строка = период, в ней число часов, средняя температура, средний ветер, сумма осадков. Функция mart.refresh_periods пересчитывает только периоды тех часов, которые передал. Остальные строки не трогает.

Скрипты sql/period_stats.sql и sql/period_incr.sql. Тоже из hw_2:

```powershell
Get-Content ..\hw_3\sql\period_stats.sql | docker compose exec -T postgres psql -U weather -d weather -v ON_ERROR_STOP=1
Get-Content ..\hw_3\sql\period_incr.sql | docker compose exec -T postgres psql -U weather -d weather -v ON_ERROR_STOP=1
```

Убрал из ods 04:00 и 05:00 и обновил только их. У "с 03:00" стало 1 час, средняя -4.20, сумма осадков 0.10, updated_at новый. "до 03:00" остался -3.37 и со старым updated_at. Вернул часы, "с 03:00" снова 3 часа и -4.53. Повтор того же вызова: всё ещё 2 строки, сумма осадков 0.30.

Потом поменял температуру в 01:00 на -4. "до 03:00" стало -3.70. "с 03:00" осталось -4.53, updated_at не сдвинулся. Вернул -3. В ods снова 6 строк, в 01:00 температура -3.

Вывод в evidence/period_incr.txt.

## Индекс

На 6 строках ods индекс ничего не меняет, план и так короткий. Тот же отбор по времени прогнал на копии почасовой таблицы, 200 тысяч строк, таблицу потом удалил. Вход до и после один.

sql/opt.sql, из hw_2:

```powershell
Get-Content ..\hw_3\sql\opt.sql | docker compose exec -T postgres psql -U weather -d weather -v ON_ERROR_STOP=1
```

Без индекса seq scan, 1082 страницы, 114 мс, отфильтровал 198001 строку. Индекс по time: index only scan, 19 страниц (11 hit + 8 read), 17 мс. Строк в обоих случаях 1999.

Вывод в evidence/opt.txt.
