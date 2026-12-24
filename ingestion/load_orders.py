"""Load one day of orders into bronze.orders_raw.

Usage: python ingestion/load_orders.py --date 2009-12-01
"""
import argparse
import csv
from datetime import date

import psycopg

from split_orders import HEADER, path_for


def load(day: date) -> int:
    path = path_for(day)
    if not path.exists():
        raise SystemExit(f"Missing file: {path}. Run split_orders.py, or check the date.")

    count = 0
    # psycopg reads PGHOST, PGUSER and so on from the environment.
    # The "with" block is ONE transaction: if anything fails, nothing changes.
    with psycopg.connect() as conn, path.open(newline="", encoding="utf-8") as f:
        rows = csv.reader(f)
        if next(rows, None) != HEADER:
            raise SystemExit(f"Unexpected columns in {path.name}")

        # Delete the day, then load it again. Safe to re-run: no duplicates.
        conn.execute("DELETE FROM bronze.orders_raw WHERE batch_date = %s", (day,))
        copy_sql = (f"COPY bronze.orders_raw ({', '.join(HEADER)}, source, batch_date) "
                    "FROM STDIN")
        with conn.cursor().copy(copy_sql) as copy:
            for row in rows:
                copy.write_row([v if v != "" else None for v in row] + [path.name, day])
                count += 1
    return count


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--date", type=date.fromisoformat, required=True)
    day = parser.parse_args().date
    print(f"{day}: loaded {load(day):,} order rows")
