CREATE TABLE mart.opt_probe (
    time TIMESTAMPTZ,
    temperature_2m REAL
);

INSERT INTO mart.opt_probe (time, temperature_2m)
SELECT timestamp '2026-12-01 00:00:00+00' + (g || ' hours')::interval,
       -5 + (g % 10)
FROM generate_series(1, 200000) AS g;

ANALYZE mart.opt_probe;

SET max_parallel_workers_per_gather = 0;

\echo == no index
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*)
FROM mart.opt_probe
WHERE time < timestamp '2026-12-01 00:00:00+00' + interval '2000 hours';

CREATE INDEX opt_probe_time_idx ON mart.opt_probe (time);

ANALYZE mart.opt_probe;

\echo == index on time
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*)
FROM mart.opt_probe
WHERE time < timestamp '2026-12-01 00:00:00+00' + interval '2000 hours';

DROP TABLE mart.opt_probe;
