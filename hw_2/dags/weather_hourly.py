from datetime import datetime

from airflow import DAG
from airflow.operators.bash import BashOperator

HW = "/opt/airflow/hw"
BATCH = "{{ dag_run.conf.get('batch_id', params.batch_id) }}"

with DAG(
    dag_id="weather_hourly",
    start_date=datetime(2026, 12, 1),
    schedule=None,
    catchup=False,
    params={"batch_id": "batch_1"},
) as dag:
    load_stg = BashOperator(
        task_id="load_stg",
        bash_command=f"python {HW}/src/load_batch.py {HW}/sample_data/{BATCH}.json",
    )

    dbt_test = BashOperator(
        task_id="dbt_test",
        bash_command=(
            f"dbt test --project-dir {HW}/dbt --profiles-dir {HW}/dbt "
            f"--vars 'batch_id: {BATCH}'"
        ),
    )

    dbt_run = BashOperator(
        task_id="dbt_run",
        bash_command=(
            f"dbt run --project-dir {HW}/dbt --profiles-dir {HW}/dbt "
            f"--vars 'batch_id: {BATCH}'"
        ),
    )

    dbt_snapshot = BashOperator(
        task_id="dbt_snapshot",
        bash_command=f"dbt snapshot --project-dir {HW}/dbt --profiles-dir {HW}/dbt",
    )

    load_stg >> dbt_test >> dbt_run >> dbt_snapshot
