"""Check one day in Bronze before dbt is allowed to use it.

Usage: python ingestion/check_bronze.py --date-2009-12-01
"""

import argparse
import csv
from datetime import date

import psycopg

from split_orders import path_for

EXPECTED_QUOTES = {"USD", "EUR", "AED"}

def check(day: date) -> None:
    with path_for(day).open(newline="", encoding="utf-8") as f:
        in_file = sum(1 for _ in csv.reader(f)) - 1   # minus the header

    with psycopg.connect() as conn:
        in_table = conn.execute(
            "SELECT count(*) FROM bronze.orders_raw WHERE batch_date = %s", (day,)
        ).fetchone()[0]
        quotes = {
            row[0]
            for row in conn.execute(
                "SELECT r ->> 'quote' "
                "FROM bronze.exchange_rates_raw, jsonb_array_elements(payload) AS r "
                "WHERE batch_date = %s",
                (day,),
            )
        }
    
    if in_table != in_file:
        raise SystemExit(f"{day}: the file has {in_file:,} rows but Bronze has {in_table:,}")
    if not EXPECTED_QUOTES <= quotes:
        raise SystemExit(f"{day}: missing rates for {sorted(EXPECTED_QUOTES - quotes)}")
    print(f"{day}: OK, {in_table:,} order rows and rates for {sorted(quotes)}")

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--date", type=date.fromisoformat, required=True)
    check(parser.parse_args().date)
