\pset pager off

\echo == full, both periods
SELECT period, hours,
       round(avg_temp::numeric, 2) AS avg_temp,
       round(avg_wind::numeric, 2) AS avg_wind,
       round(precip_sum::numeric, 2) AS precip_sum,
       updated_at
FROM mart.period_stats
ORDER BY 1;

SELECT pg_sleep(1.1);

\echo == drop 04:00 and 05:00, refresh only those hours
CREATE TEMP TABLE gone AS
SELECT *
FROM ods.weather_hourly
WHERE time IN ('2026-12-01 01:00:00+00', '2026-12-01 02:00:00+00');

DELETE FROM ods.weather_hourly
WHERE time IN (SELECT time FROM gone);

SELECT mart.refresh_periods(ARRAY(SELECT time FROM gone));

SELECT period, hours,
       round(avg_temp::numeric, 2) AS avg_temp,
       round(avg_wind::numeric, 2) AS avg_wind,
       round(precip_sum::numeric, 2) AS precip_sum,
       updated_at
FROM mart.period_stats
ORDER BY 1;

SELECT pg_sleep(1.1);

\echo == put the hours back, refresh the same periods again
INSERT INTO ods.weather_hourly
SELECT * FROM gone;

SELECT mart.refresh_periods(ARRAY(SELECT time FROM gone));

SELECT period, hours,
       round(avg_temp::numeric, 2) AS avg_temp,
       round(avg_wind::numeric, 2) AS avg_wind,
       round(precip_sum::numeric, 2) AS precip_sum,
       updated_at
FROM mart.period_stats
ORDER BY 1;

\echo == same refresh one more time
SELECT count(*) AS rows_before FROM mart.period_stats;

SELECT mart.refresh_periods(ARRAY(SELECT time FROM gone));

SELECT count(*) AS rows_after,
       round(sum(precip_sum)::numeric, 2) AS precip_sum
FROM mart.period_stats;

\echo == change 01:00, only до 03:00 should move
UPDATE ods.weather_hourly
SET temperature_2m = -4
WHERE time = '2026-11-30 22:00:00+00';

SELECT mart.refresh_periods(ARRAY['2026-11-30 22:00:00+00'::timestamptz]);

SELECT period, hours,
       round(avg_temp::numeric, 2) AS avg_temp,
       updated_at
FROM mart.period_stats
ORDER BY 1;

\echo == put -3 back
UPDATE ods.weather_hourly
SET temperature_2m = -3
WHERE time = '2026-11-30 22:00:00+00';

SELECT mart.refresh_periods(ARRAY['2026-11-30 22:00:00+00'::timestamptz]);

SELECT period, hours,
       round(avg_temp::numeric, 2) AS avg_temp,
       round(precip_sum::numeric, 2) AS precip_sum
FROM mart.period_stats
ORDER BY 1;

SELECT count(*) AS ods_rows,
       (SELECT temperature_2m FROM ods.weather_hourly WHERE time = '2026-11-30 22:00:00+00') AS temp_0100
FROM ods.weather_hourly;
