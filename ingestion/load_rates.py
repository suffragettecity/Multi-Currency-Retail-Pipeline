"""Load one day of exchange rates into bronze.exchange_rates_raw.

Usage: python ingestion/load_rates.py --date 2009-12-01
"""
import argparse
from datetime import date

import psycopg
import requests
from psycopg.types.json import Jsonb
from requests.adapters import HTTPAdapter
from urllib3.util import Retry

API_URL = "https://api.frankfurter.dev/v2/rates"
BASE = "GBP"  # the shop's prices are in pounds
QUOTES = ["USD", "EUR", "AED"]


def fetch(day: date) -> tuple[list, str]:
    # Try again, waiting longer each time, when the API is busy or down.
    retry = Retry(total=4, backoff_factor=1, status_forcelist=[429, 500, 502, 503, 504])
    with requests.Session() as session:
        session.mount("https://", HTTPAdapter(max_retries=retry))
        response = session.get(
            API_URL,
            params={"date": day.isoformat(), "base": BASE, "quotes": ",".join(QUOTES)},
            timeout=30,
        )
    response.raise_for_status()
    return response.json(), response.url


def check(payload: list, day: date) -> None:
    """Stop before saving an answer that is not what we asked for."""
    found = {r["quote"] for r in payload if r["date"] == day.isoformat() and r["base"] == BASE}
    missing = set(QUOTES) - found
    if missing:
        raise SystemExit(f"{day}: the API returned no rate for {sorted(missing)}")


def save(day: date, payload: list, url: str) -> None:
    with psycopg.connect() as conn:
        conn.execute("DELETE FROM bronze.exchange_rates_raw WHERE batch_date = %s", (day,))
        conn.execute(
            "INSERT INTO bronze.exchange_rates_raw (payload, source, batch_date) "
            "VALUES (%s, %s, %s)",
            (Jsonb(payload), url, day),
        )


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--date", type=date.fromisoformat, required=True)
    day = parser.parse_args().date
    payload, url = fetch(day)
    check(payload, day)
    save(day, payload, url)
    print(f"{day}: loaded {len(payload)} exchange rates")
