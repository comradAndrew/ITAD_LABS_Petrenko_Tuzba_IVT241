from datetime import datetime, timedelta
import os
import duckdb
from airflow import DAG
from airflow.sensors.filesystem import FileSensor
from airflow.operators.python import PythonOperator
from airflow.providers.amazon.aws.hooks.s3 import S3Hook

LOCAL_FILE_PATH = "/opt/airflow/data/source/listings.csv"
S3_BUCKET = "raw"
DATASET_SLUG = "listings"

default_args = {
    "owner": "student",
    "retries": 1,
    "retry_delay": timedelta(minutes=5),
}


def upload_to_s3(ds, **kwargs):
    key = f"{DATASET_SLUG}/ingested_on={ds}/listings.csv"
    if not os.path.exists(LOCAL_FILE_PATH):
        raise FileNotFoundError(f"Файл не найден: {LOCAL_FILE_PATH}")

    hook = S3Hook(aws_conn_id="s3_conn")
    if hook.check_for_key(key=key, bucket_name=S3_BUCKET):
        print(f"Объект уже существует: s3://{S3_BUCKET}/{key}")
        return
    hook.load_file(filename=LOCAL_FILE_PATH, key=key, bucket_name=S3_BUCKET, replace=False)
    print(f"Загружено: s3://{S3_BUCKET}/{key}")


def verify_duckdb(ds, **kwargs):
    key = f"{DATASET_SLUG}/ingested_on={ds}/listings.csv"
    s3_path = f"s3://{S3_BUCKET}/{key}"
    con = duckdb.connect()
    con.execute("INSTALL httpfs; LOAD httpfs;")
    con.execute("SET s3_endpoint='seaweedfs:8333';")
    con.execute("SET s3_access_key_id='s3admin';")
    con.execute("SET s3_secret_access_key='s3admin123';")
    con.execute("SET s3_use_ssl=false;")
    con.execute("SET s3_url_style='path';")
    df = con.execute(f"SELECT * FROM read_csv_auto('{s3_path}') LIMIT 5").df()
    print(df)


with DAG(
    dag_id="ingest_raw",
    default_args=default_args,
    start_date=datetime(2026, 10, 1),
    end_date=datetime(2026, 10, 2),
    schedule_interval="@daily",
    catchup=True,
    tags=["lab2", "airbnb"],
) as dag:
    wait_for_file = FileSensor(
        task_id="wait_for_file",
        filepath=LOCAL_FILE_PATH,
        poke_interval=10,
        timeout=60,
    )

    upload_task = PythonOperator(
        task_id="upload_to_s3",
        python_callable=upload_to_s3,
    )

    verify_task = PythonOperator(
        task_id="verify_duckdb",
        python_callable=verify_duckdb,
    )

    wait_for_file >> upload_task >> verify_task
