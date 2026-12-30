"""Load ONE day into Bronze: exchange rates, then orders, then a check.

Each run handles one date. {{ ds }} is Airflow's name for that date, so
Airflow now fills in the --date you used to type by hand.
"""
from datetime import datetime, timedelta

from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG, Asset

PYTHON = "/home/airflow/pipeline-venv/bin/python"
SCRIPTS = "/opt/pipeline/ingestion"

bronze = Asset("retail_bronze")

with DAG(
    dag_id="retail_load_day",
    schedule="@daily",
    start_date=datetime(2009, 12, 1),  # dates from source
    end_date=datetime(2011, 12, 9), # last day in the dataset
    catchup=False, # dont start two years of runs by surprise.
    max_active_runs=4,
    default_args={
        "retries": 1,
        "retry_delay": timedelta(seconds=30),
        "execution_timeout": timedelta(minutes=30),
    },
    tags=["retail"],
): 
    load_rates = BashOperator(
        task_id="load_rates",
        bash_command=f"{PYTHON} {SCRIPTS}/load_rates.py --date {{{{ ds }}}}",
    )
    load_orders = BashOperator(
        task_id="load_orders",
        bash_command=f"{PYTHON} {SCRIPTS}/load_orders.py --date {{{{ ds }}}}",
    )
    check_bronze = BashOperator(
        task_id="check_bronze",
        bash_command=f"{PYTHON} {SCRIPTS}/check_bronze.py --date {{{{ ds }}}}",
        outlets=[bronze],  # sends the signal, only if the check passes
    )

    # Rates go first, so Bronze never has a day with orders but no rates.
    load_rates >> load_orders >> check_bronze