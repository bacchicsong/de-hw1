# ДЗ-1

ДЗ-2 лежит в [hw_2](hw_2/README.md): тот же прогноз, но Airflow, слои stg/ods и инкремент.

ДЗ-3 лежит в [hw_3](hw_3/README.md): витрина поверх ods и дашборд.

Репозиторий: https://github.com/bacchicsong/de-hw1

## Источник данных

Open-Meteo Forecast API, REST API.

Почасовой прогноз по Москве (latitude=55.75, longitude=37.62), ~168 строк за прогон (7×24).

| Поле | Тип |
|------|-----|
| time | timestamp |
| temperature_2m | float |
| relative_humidity_2m | float |
| precipitation | float |
| wind_speed_10m | float |

Пример строки: time=2026-11-30T00:00, temperature_2m=-3.1, relative_humidity_2m=73, precipitation=0.0, wind_speed_10m=6.6

Выбран без ключа и с понятной JSON-схемой.

Ссылка:  
https://api.open-meteo.com/v1/forecast?latitude=55.75&longitude=37.62&hourly=temperature_2m,relative_humidity_2m,precipitation,wind_speed_10m&forecast_days=7&timezone=Europe/Moscow

Пример ответа:

```json
{
  "latitude": 55.75,
  "longitude": 37.625,
  "timezone": "Europe/Moscow",
  "hourly": {
    "time": ["2026-11-30T00:00", "2026-11-30T01:00"],
    "temperature_2m": [-3.1, -3.5],
    "relative_humidity_2m": [73, 75],
    "precipitation": [0.0, 0.0],
    "wind_speed_10m": [6.6, 6.5]
  }
}
```

## Целевая таблица

`weather.weather_hourly` в PostgreSQL:

| Поле | Тип |
|------|-----|
| time | TIMESTAMPTZ, PK |
| temperature_2m | REAL |
| relative_humidity_2m | REAL |
| precipitation | REAL |
| wind_speed_10m | REAL |
| loaded_at | TIMESTAMPTZ, default now() |

## Архитектура

Open-Meteo API -> etl.ipynb -> PostgreSQL

```mermaid
flowchart LR
  A[Open-Meteo API] --> B[etl.ipynb]
  B --> C[(PostgreSQL)]
```

## Как запустить

```bash
git clone https://github.com/bacchicsong/de-hw1.git
cd de-hw1
cp .env.example .env
docker compose up -d
python -m venv .venv
source .venv/Scripts/activate   # Windows Git Bash
pip install -r requirements.txt
jupyter notebook notebooks/etl.ipynb
```

В ноутбуке Run All. В последней ячейке будет `COUNT(*)` и 5 строк.

## Результат

![Проверка](screenshots/image.png)

## Что можно улучшить

- запуски пайплайна по расписанию, а не вручную
- подтягивать только новые часы, а не весь прогноз заново
