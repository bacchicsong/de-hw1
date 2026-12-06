import json
import logging
import os
import sys
from pathlib import Path

import pandas as pd
import psycopg2
from dotenv import load_dotenv

logging.basicConfig(level=logging.INFO, format="%(levelname)s: %(message)s")
log = logging.getLogger("load_batch")

ROOT = Path(__file__).resolve().parents[1]


def num(v):
    if pd.isna(v):
        return None
    return float(v)


def main():
    if len(sys.argv) != 2:
        print("python src/load_batch.py sample_data/batch_1.json")
        sys.exit(1)

    path = Path(sys.argv[1])
    if not path.is_absolute():
        path = ROOT / path

    payload = json.loads(path.read_text(encoding="utf-8"))
    df = pd.DataFrame(payload["hourly"])
    df["time"] = pd.to_datetime(df["time"]).dt.tz_localize("Europe/Moscow")
    df = df.drop_duplicates(subset=["time"])
    batch_id = payload["batch_id"]

    rows = [
        (
            batch_id,
            r.time.to_pydatetime(),
            num(r.temperature_2m),
            num(r.relative_humidity_2m),
            num(r.precipitation),
            num(r.wind_speed_10m),
        )
        for r in df.itertuples(index=False)
    ]
    log.info("extract: %s, batch_id=%s, строк %s", path.name, batch_id, len(rows))

    load_dotenv(ROOT.parent / ".env")
    db = {
        "host": os.getenv("POSTGRES_HOST", "localhost"),
        "port": os.getenv("POSTGRES_PORT", "5432"),
        "dbname": os.getenv("POSTGRES_DB"),
        "user": os.getenv("POSTGRES_USER"),
        "password": os.getenv("POSTGRES_PASSWORD"),
    }

    insert_sql = """
    INSERT INTO stg.forecast_hourly
        (batch_id, time, temperature_2m, relative_humidity_2m, precipitation, wind_speed_10m)
    VALUES (%s, %s, %s, %s, %s, %s)
    """
    schema_sql = (ROOT / "sql" / "001_schemas.sql").read_text(encoding="utf-8")

    conn = None
    try:
        conn = psycopg2.connect(**db)
        with conn:
            with conn.cursor() as cur:
                for statement in schema_sql.split(";"):
                    statement = statement.strip()
                    if statement:
                        cur.execute(statement)

                cur.execute(
                    "DELETE FROM stg.forecast_hourly WHERE batch_id = %s",
                    (batch_id,),
                )
                cur.executemany(insert_sql, rows)

                cur.execute(
                    "SELECT COUNT(*) FROM stg.forecast_hourly WHERE batch_id = %s",
                    (batch_id,),
                )
                log.info("stg %s: %s", batch_id, cur.fetchone()[0])
    except psycopg2.Error as e:
        log.error("postgres: %s", e)
        raise
    finally:
        if conn:
            conn.close()

# airflow не подхватит без этого
if __name__ == "__main__":
    main()
