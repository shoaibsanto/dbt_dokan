import argparse
import csv
import os
import sys

import psycopg
from psycopg import sql

parser = argparse.ArgumentParser()
parser.add_argument("--day2", action="store_true", help="append only the new day's orders")
args = parser.parse_args()

dsn = os.environ.get("DATABASE_URL")
if not dsn:
    sys.exit("DATABASE_URL is not set")


def read_header(path):
    """Return normalized column names from the CSV header row."""
    with open(path, newline="", encoding="utf-8-sig") as f:
        return [c.strip().lower().replace(" ", "_") for c in next(csv.reader(f))]


def copy_csv(cur, table, path, columns):
    """Stream a CSV file into raw.<table> using COPY (fast bulk load)."""
    stmt = sql.SQL("copy raw.{} ({}) from stdin with (format csv, header true)").format(
        sql.Identifier(table),
        sql.SQL(", ").join(map(sql.Identifier, columns)),
    )
    with cur.copy(stmt) as copy, open(path, "rb") as f:
        while chunk := f.read(1 << 16):
            copy.write(chunk)


with psycopg.connect(dsn) as conn:  # commits on success, rolls back on error
    with conn.cursor() as cur:
        cur.execute("create schema if not exists raw")

        if args.day2:
            # Append the new day's orders to the existing table
            path = "raw_data/orders_day2.csv"
            copy_csv(cur, "raw_orders", path, read_header(path))
        else:
            # First run: rebuild each table from scratch
            for name in ["customers", "orders"]:
                table = f"raw_{name}"
                path = f"raw_data/{name}.csv"
                columns = read_header(path)

                cur.execute(sql.SQL("drop table if exists raw.{}").format(sql.Identifier(table)))
                cur.execute(
                    sql.SQL("create table raw.{} ({}, _loaded_at timestamptz not null default now())").format(
                        sql.Identifier(table),
                        sql.SQL(", ").join(
                            sql.SQL("{} text").format(sql.Identifier(c)) for c in columns
                        ),
                    )
                )
                copy_csv(cur, table, path, columns)

        for name in ["customers", "orders"]:
            cur.execute(sql.SQL("select count(*) from raw.{}").format(sql.Identifier(f"raw_{name}")))
            print(f"raw.raw_{name}: {cur.fetchone()[0]} rows")