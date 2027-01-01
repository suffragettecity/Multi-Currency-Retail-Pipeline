"""Rebuild Silver, then Gold, with dbt. Starts when Bronze gets new data.

"dbt build" also runs the tests, so if a Silver test fails, Gold is not
touched and reports keep showing the last good numbers.
"""
from datetime import datetime, timedelta

from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG, Asset

DBT = "cd /opt/pipeline/transform && /home/airflow/pipeline-venv/bin/dbt build --no-use-colors"

with DAG(
    dag_id="retail_build_warehouse",
    schedule=[Asset("retail_bronze")],
    start_date=datetime(2009, 12, 1),  # dates from source
    catchup=False,
    max_active_runs=1, # two dbt runs at once will fight over the same tables
    default_args={
        "retries": 1,
        "retry_delay": timedelta(seconds=30),
        "execution_timeout": timedelta(minutes=30),
    },
    tags=["retail"],
): 
    # "buildable" = in this step, only run the tests whose tables are ready.
    # Without it, Silver would also run tests that need the new Gold tables.
    dbt_silver = BashOperator(
        task_id="dbt_silver",
        bash_command=f"{DBT} --select path:models/silver --indirect-selection buildable",
    )
    dbt_gold = BashOperator(
        task_id="dbt_gold",
        bash_command=f"{DBT} --select path:models/gold --indirect-selection buildable",
    )

    dbt_silver >> dbt_gold
