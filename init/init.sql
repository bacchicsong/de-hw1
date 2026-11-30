CREATE SCHEMA IF NOT EXISTS weather;

CREATE TABLE IF NOT EXISTS weather.weather_hourly (
    time TIMESTAMPTZ PRIMARY KEY,
    temperature_2m REAL,
    relative_humidity_2m REAL,
    precipitation REAL,
    wind_speed_10m REAL,
    loaded_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
