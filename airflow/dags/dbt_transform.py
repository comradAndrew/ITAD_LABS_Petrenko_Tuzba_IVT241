from datetime import datetime, timedelta

from airflow import DAG
from airflow.operators.bash import BashOperator
from airflow.sensors.external_task import ExternalTaskSensor

default_args = {
    "owner": "student",
    "depends_on_past": False,
    "retries": 1,
    "retry_delay": timedelta(minutes=2),
}

with DAG(
    dag_id="dbt_transform",
    description="Ожидание загрузки raw и запуск dbt build",
    default_args=default_args,
    start_date=datetime(2026, 10, 1),
    end_date=datetime(2026, 10, 2),
    schedule="@daily",
    catchup=True,
    tags=["lab8", "dbt"],
) as dag:
    wait_for_raw = ExternalTaskSensor(
        task_id="wait_for_raw",
        external_dag_id="ingest_raw",
        external_task_id="upload_to_s3",
        poke_interval=30,
        timeout=600,
        mode="poke",
    )

    dbt_build = BashOperator(
        task_id="dbt_build",
        bash_command=(
            "cd /opt/airflow/project/dbt && "
            "dbt build --profiles-dir . "
            "--log-path /tmp/dbt-logs --target-path /tmp/dbt-target "
            "--vars '{\"source_ingested_on\": \"{{ ds }}\"}'"
        ),
    )

    wait_for_raw >> dbt_build