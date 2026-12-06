CREATE SCHEMA IF NOT EXISTS stg;
CREATE SCHEMA IF NOT EXISTS ods;

CREATE TABLE IF NOT EXISTS stg.forecast_hourly (
    batch_id TEXT NOT NULL,
    time TIMESTAMPTZ NOT NULL,
    temperature_2m REAL,
    relative_humidity_2m REAL,
    precipitation REAL,
    wind_speed_10m REAL,
    loaded_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (batch_id, time)
);

-- одна строка на час, сюда пишем уже после проверки температуры
CREATE TABLE IF NOT EXISTS ods.weather_hourly (
    time TIMESTAMPTZ PRIMARY KEY,
    temperature_2m REAL NOT NULL,
    relative_humidity_2m REAL,
    precipitation REAL,
    wind_speed_10m REAL,
    batch_id TEXT NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
