CREATE TABLE IF NOT EXISTS mart.period_stats (
    period TEXT PRIMARY KEY,
    hours INT NOT NULL,
    avg_temp REAL NOT NULL,
    avg_wind REAL NOT NULL,
    precip_sum REAL NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE OR REPLACE FUNCTION mart.refresh_periods(touched timestamptz[])
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM mart.period_stats
    WHERE period IN (
        SELECT DISTINCT CASE
            WHEN EXTRACT(HOUR FROM t AT TIME ZONE 'Europe/Moscow') < 3 THEN 'до 03:00'
            ELSE 'с 03:00'
        END
        FROM unnest(touched) AS t
    );

    INSERT INTO mart.period_stats (period, hours, avg_temp, avg_wind, precip_sum)
    SELECT
        h.period,
        count(*),
        avg(h.temperature_2m),
        avg(h.wind_speed_10m),
        coalesce(sum(h.precipitation), 0)
    FROM mart.forecast_hour AS h
    WHERE h.period IN (
        SELECT DISTINCT CASE
            WHEN EXTRACT(HOUR FROM t AT TIME ZONE 'Europe/Moscow') < 3 THEN 'до 03:00'
            ELSE 'с 03:00'
        END
        FROM unnest(touched) AS t
    )
    GROUP BY h.period;
END;
$$;

TRUNCATE mart.period_stats;

SELECT mart.refresh_periods(ARRAY(SELECT time FROM ods.weather_hourly));
