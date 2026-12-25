"""Run once: split the Excel file into one CSV per day.

This imitates a client who sends you a sales export every day.
Days with no sales still get a file (header only), so later a MISSING file
always means something went wrong.
"""

import csv 
from datetime import date, datetime, timedelta
from pathlib import Path 

from openpyxl import load_workbook 

DATA = Path(__file__).resolve().parent.parent / "data"
SOURCE = DATA / "source" / "online_retail_II.xlsx"
LANDING = DATA / "landing" / "orders"

COLUMNS = {
    "invoice": {"Invoice", "InvoiceNo"},
    "stock_code": {"StockCode"},
    "description": {"Description"},
    "quantity": {"Quantity"},
    "invoice_date": {"InvoiceDate"},
    "price": {"Price", "UnitPrice"},
    "customer_id": {"Customer ID", "CustomerID"},
    "country": {"Country"},
}
HEADER = [*COLUMNS, "source_sheet"]

def path_for(day: date) -> Path:
    return LANDING / f"orders_{day}.csv"

def find_positions(header_row, sheet_name: str) -> list[int]:
    names = [str(n).strip() if n is not None else "" for n in header_row]
    positions = []
    for ours, theirs in COLUMNS.items():
        match = [i for i, n in enumerate(names) if n in theirs]
        if len(match) != 1: 
            raise SystemExit(f"Sheet '{sheet_name}': no clear '{ours}' column in {names}")
        positions.append(match[0])
    return positions

def main() -> None:
    if not SOURCE.exists():
        raise SystemExit(f"Put the excel file here first: {SOURCE}")

    LANDING.mkdir(parents=True, exist_ok=True)
    for old in LANDING.glob("orders_*.csv"):
        old.unlink()
    
    print("Reading the excel file. This takes a few minutes...")
    workbook = load_workbook(SOURCE, read_only=True)
    date_index = HEADER.index("invoice_date")
    days: set[date] = set()
    open_day, handle, writer, total = None, None, None, 0

    for sheet in workbook.worksheets:
        rows = sheet.iter_rows(values_only=True)
        positions = find_positions(next(rows), sheet.title)
        for number, raw in enumerate(rows, start=2):
            row = [raw[p] if p < len(raw) else None for p in positions]
            if all(v is None for v in row):
                continue
            when = row[date_index]
            if not isinstance(when, datetime):
                raise SystemExit(f"Sheet '{sheet.title}' row {number}: bad date {when!r}")
            day = when.date()
            if day != open_day:
                if handle:
                    handle.close()
                is_new = day not in days
                handle = path_for(day).open("a", newline="", encoding="utf-8")
                writer = csv.writer(handle)
                if is_new:
                    writer.writerow(HEADER)
                    days.add(day)
                open_day = day
            writer.writerow([*row, sheet.title])
            total += 1
    if handle:
        handle.close()
    if not days:
        raise SystemExit("The Excel file has no order rows")

    empty, day = 0, min(days)
    while day <= max(days):
        if day not in days:
            with path_for(day).open("w", newline="", encoding="utf-8") as f:
                csv.writer(f).writerow(HEADER)
            empty += 1
        day += timedelta(days=1)

    print(f"Wrote {total:,} rows, {min(days)} to {max(days)}: "
          f"{len(days)} days with sales, {empty} without.")


if __name__ == "__main__":
    main()