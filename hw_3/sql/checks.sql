SELECT
    count(*) AS rows,
    count(DISTINCT time) AS uniq,
    count(*) FILTER (
        WHERE time IS NULL OR temperature_2m IS NULL OR period IS NULL
    ) AS bad_nulls
FROM mart.forecast_hour;

SELECT
    m.precip AS mart_precip,
    o.precip AS ods_precip,
    m.precip_hours AS mart_precip_hours,
    o.precip_hours AS ods_precip_hours
FROM (
    SELECT
        coalesce(sum(precipitation), 0) AS precip,
        count(*) FILTER (WHERE has_precip) AS precip_hours
    FROM mart.forecast_hour
) m
CROSS JOIN (
    SELECT
        coalesce(sum(precipitation), 0) AS precip,
        count(*) FILTER (WHERE precipitation > 0) AS precip_hours
    FROM ods.weather_hourly
) o;

DO $$
DECLARE
    bad int;
    rows int;
    uniq int;
BEGIN
    SELECT
        count(*) FILTER (
            WHERE time IS NULL OR temperature_2m IS NULL OR period IS NULL
        ),
        count(*),
        count(DISTINCT time)
    INTO bad, rows, uniq
    FROM mart.forecast_hour;

    IF bad > 0 OR rows <> uniq THEN
        RAISE EXCEPTION 'key or required fields failed';
    END IF;
END $$;

DO $$
DECLARE
    mart_precip real;
    ods_precip real;
    mart_hours int;
    ods_hours int;
BEGIN
    SELECT coalesce(sum(precipitation), 0), count(*) FILTER (WHERE has_precip)
    INTO mart_precip, mart_hours
    FROM mart.forecast_hour;

    SELECT coalesce(sum(precipitation), 0), count(*) FILTER (WHERE precipitation > 0)
    INTO ods_precip, ods_hours
    FROM ods.weather_hourly;

    IF mart_precip IS DISTINCT FROM ods_precip OR mart_hours IS DISTINCT FROM ods_hours THEN
        RAISE EXCEPTION 'precip check failed';
    END IF;
END $$;
