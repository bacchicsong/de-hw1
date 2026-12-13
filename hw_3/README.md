# ДЗ-3

Тот же прогноз по Москве, что в [ДЗ-2](../hw_2/README.md). Загрузку не повторяю, витрина читает уже собранный ods.weather_hourly.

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
