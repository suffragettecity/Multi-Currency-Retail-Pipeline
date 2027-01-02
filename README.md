# Multi-Currency Retail Pipeline

An online shop sells to many countries. This pipeline turns two years of its raw orders and daily exchange rates into tested tables and a sales dashboard in pounds, dollars, euros and dirhams.

**Stack**: Python, PostgreSQL, dbt, Airflow, Docker, Metabase

![Sales dashboard](docs/dashboard.png)

## Results

- **1,067,371** raw order lines loaded, one run per day for 739 days
- **22,523** duplicate lines found and removed
- **£18.98 million** in net product sales, with a 3.7% return rate
- **44** automated tests run on every build

## How it works
```
Orders (daily CSV) ───┐
                      ├─> Bronze ──> Silver ──> Gold ──> Dashboard
Exchange rates (API) ─┘   Python      dbt       dbt      Metabase
                          └────── run by Airflow ──────┘
```
![Medallion Architecture](docs/.png)

| Layer | What it holds |
|---|---|
| **Bronze** | Raw data exactly as it arrived |
| **Silver** | Typed, deduplicated and labelled order lines and rates |
| **Gold** | A star schema (2 facts, 5 dimensions) and a daily sales report |

![Airflow runs](docs/airflow.png)

Airflow runs two DAGs:

- 'retail_load_day' loads one day's rates and orders, then checks them 
- 'retail_build_warehouse' rebuilds Silver and Gold with dbt. It starts when a day has
    has passed its check, not on a timer

## Design Choices
- **Safe to rerun**: each load replaces its whole day in one transaction, so running it twice never creates     duplicates, adhering to idempotency.
- **Bad data stops early**: If a Silver test fails, Gold isn't touched and the dashboard keeps the last valid 
    numbers.
- **One revenue rule**: What counts as revenue is defined in one place, 'fact_sales.sql'. Postage, fees and 
    vouchers are kept out.
- **Read-only dashboard**: Metabase's login can read the Gold layer for Business Intelligence purposes without
    seeing what's under the hood, increasing abstraction.

## Problems found and solved
- **A bug that passed every test**: Product codes were being read from the
  wrong column, which overstated the first week's net sales by almost 5%. I
  found it by reading the output, then added a test that catches it.
- **Overlapping source data**: The two Excel sheets both contain 1-9 December
  2010. Only the copies between sheets are removed.
- **Products with unusual codes**: Some real products looked like fees. I
  checked every non-product code by hand and corrected the rule.
- **Misleading returns**: Two cancelled orders make up 34% of all returns, so
  top products are ranked by sales minus returns.

## Run it yourself

You need PostgreSQL, Python 3.10+ and Docker Desktop. Commands are for Linux or
WSL, from the project folder.

**1. Create the database** in `sudo -u postgres psql`:

```sql
CREATE ROLE retail LOGIN PASSWORD 'your_password';
CREATE DATABASE retail_warehouse OWNER retail;
```

**2. Create `.env`:**

```
PGHOST=localhost
PGPORT=5432
PGUSER=retail
PGPASSWORD='your_password'
PGDATABASE=retail_warehouse
DASHBOARD_PASSWORD='other_password'
```

**3. Prepare the data.** Put `online_retail_II.xlsx` from
[UCI](https://archive.ics.uci.edu/dataset/502/online+retail+ii) in
`data/source/`, then:

```
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
set -a; source .env; set +a
psql -f sql/init/01_bronze.sql
python ingestion/split_orders.py

```
**4. Load all 739 days with Airflow:**

```
docker compose up -d --build --wait airflow
docker compose exec airflow airflow dags unpause -y retail_load_day
docker compose exec airflow airflow backfill create --dag-id retail_load_day --from-date 2009-12-01 --to-date 2011-12-09 --max-active-runs 4
```

When the runs at http://localhost:8080 are finished, switch on
`retail_build_warehouse` and press **Trigger**.


**5. Start the dashboard:**

```
sudo -u postgres psql -d "$PGDATABASE" -v dashboard_password="$DASHBOARD_PASSWORD" < sql/init/02_dashboard_user.sql
docker compose stop airflow
docker compose exec airflow-db createdb -U airflow metabase
docker compose up -d --wait metabase
```

Open http://localhost:3000 and connect to PostgreSQL at `host.docker.internal`
with the user `dashboard`. The chart queries are in `sql/dashboard/`.

IMPORTANT: It is imperative you switch off the Airflow container to prevent high RAM bloating. Airflow is stopped first because together with Metabase this would require more than 4 GB of memory.

## Limitations
- The orders are from 2009 to 2011, and the last month is incomplete.
- There are no product costs, so it reports revenue, not profit.
- Airflow runs in one container, which suits one computer, not production.

## References
- Chen, D. (2012). Online Retail II. UCI Machine Learning Repository.
  https://doi.org/10.24432/C5CG6D (CC BY 4.0). Split into daily files.
- Exchange rates: [Frankfurter](https://frankfurter.dev)



## Folder Structure
```
Multi-Currency-Retail-Pipeline/

├── airflow/
|   └── Dockerfile
├── dags/
|   ├── retail_build_warehouse.py
|   └── retail_load_day.py
├── docs/                    # images for documentation
├── ingestion/               # loads Bronze
|   ├── check_bronze.py
|   ├── load_orders.py
|   ├── load_rates.py
|   └── split_orders.py        
├── sql/
|   ├── dashboard/
|   |   ├── 1_total_net_sales.sql
|   |   ├── 2_monthly_net_sales.sql
|   |   ├── 3_top_countries_abroad.sql
|   |   ├── 4_top_products.sql
|   |   └── 5_monthly_return_rate.sql
│   ├── init/
|   |   ├── 01_bronze.sql
|   |   └── 02_dashboard_user.sql
│   └── checks/
│       ├── bronze_check.sql
│       └── silver_check.sql    
|       └── gold_check.sql
├── transform/              # builds Silver and Gold, lots of dbt transformation 
├── data/
├── .env
├── .gitignore
├── compose.yml
├── compose.override.yml
├── Dockerfile
├── requirements.txt
├── requirements-dbt.txt   
├── LICENCE 
└── README.md
```