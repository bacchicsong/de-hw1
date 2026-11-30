# ДЗ-1

## Пункт 1. Источник данных

**Название источника и его тип.**  
Open-Meteo Forecast API, REST API.

**Что за данные (схема: поля, типы, пример строки).**  
Почасовой прогноз погоды для Москвы (latitude=55.75, longitude=37.62).

| Поле | Тип | Описание |
|------|-----|----------|
| time | timestamp | час наблюдения |
| temperature_2m | float | температура на 2 м, °C |
| relative_humidity_2m | float | относительная влажность на 2 м, % |
| precipitation | float | осадки, мм |
| wind_speed_10m | float | скорость ветра на 10 м, км/ч |

Пример строки: time=2026-11-29T00:00, temperature_2m=-2.1, relative_humidity_2m=88, precipitation=0.0, wind_speed_10m=12.3

**Объём (сколько строк/событий).**  
7 дней × 24 часа = 168 строк за один прогон.

**Почему выбран именно этот источник.**  
Публичный API без ключа, понятная документация и стабильная JSON-схема. Удобно для первого ETL.

**Ссылка на источник.**  
https://api.open-meteo.com/v1/forecast?latitude=55.75&longitude=37.62&hourly=temperature_2m,relative_humidity_2m,precipitation,wind_speed_10m&forecast_days=7&timezone=Europe/Moscow

## Пункт 2. Docker

Целевая БД: PostgreSQL 15. Таблица `weather.weather_hourly` создаётся через `init/init.sql`.

Запуск:

```bash
cp .env.example .env
docker compose up -d
```

Проверка:

```bash
docker compose ps
docker exec -it de-hw1-postgres psql -U weather -d weather -c "\dt weather.*"
```

Остановка:

```bash
docker compose down
```
