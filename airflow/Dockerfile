FROM apache/airflow:3.4.1

# The loading scripts and dbt get their own Python environment, so their
# packages can never clash with Airflow's.
COPY requirements.txt requirements-dbt.txt /tmp/
RUN python -m venv /home/airflow/pipeline-venv \
    && PIP_USER=false /home/airflow/pipeline-venv/bin/pip install --no-cache-dir \
    -r /tmp/requirements.txt -r /tmp/requirements-dbt.txt
