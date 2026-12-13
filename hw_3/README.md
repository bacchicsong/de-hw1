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
