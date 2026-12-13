CREATE SCHEMA IF NOT EXISTS mart;

CREATE OR REPLACE VIEW mart.forecast_hour AS
SELECT
    time,
    temperature_2m,
    precipitation,
    wind_speed_10m,
    precipitation > 0 AS has_precip,
    CASE
        WHEN EXTRACT(HOUR FROM time AT TIME ZONE 'Europe/Moscow') < 3 THEN 'до 03:00'
        ELSE 'с 03:00'
    END AS period
FROM ods.weather_hourly;
