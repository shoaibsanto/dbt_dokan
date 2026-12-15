# dbt_dokan

A dbt analytics project for **Dokan**, a Bangladeshi e-commerce store. It turns raw website exports (customers and orders) into clean, tested, documented models that are ready for reporting.

![dbt](https://img.shields.io/badge/dbt-core-FF694B?logo=dbt&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-target-4169E1?logo=postgresql&logoColor=white)
![Python](https://img.shields.io/badge/Python-3.x-3776AB?logo=python&logoColor=white)

---

## Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Project Structure](#project-structure)
- [Data Models](#data-models)
- [Data Quality](#data-quality)
- [Getting Started](#getting-started)
- [Usage](#usage)
- [Conventions](#conventions)

---

## Overview

Dokan's website produces daily CSV exports of customers and orders. This project:

1. **Loads** the raw CSV files into PostgreSQL (`raw` schema) with a lightweight Python loader.
2. **Stages** the data: casts types, trims whitespace, normalizes text, and de-duplicates re-delivered orders.
3. **Models** the data into a small star schema: an order fact table and a customer dimension.
4. **Tests** every layer and monitors source freshness.

## Architecture

```
 CSV exports        Python loader        dbt staging (views)        dbt marts (tables)
┌────────────┐     ┌─────────────┐     ┌────────────────────┐     ┌──────────────────┐
│ customers  │     │             │     │ stg_customers      │     │ dim_customers    │
│ orders     │ ──▶ │ load_raw.py │ ──▶ │ stg_orders         │ ──▶ │ fct_orders       │
│ orders_day2│     │ (raw.*)     │     │ (clean, typed,     │     │ (business-ready) │
└────────────┘     └─────────────┘     │  de-duplicated)    │     └──────────────────┘
                                       └────────────────────┘
                                                ▲
                                   seeds/district_divisions.csv
```

## Project Structure

```
dokan/
├── models/
│   ├── staging/            # 1:1 cleaned views over raw sources
│   │   ├── _sources.yml    # raw source definitions + freshness checks
│   │   ├── _models.yml     # staging tests
│   │   ├── stg_customers.sql
│   │   └── stg_orders.sql
│   ├── marts/              # business-facing tables
│   │   ├── _marts.yml      # documentation + tests
│   │   ├── daily_sales.sql
│   │   ├── dim_customers.sql
│   │   └── fct_orders.sql
│   └── docs.md             # reusable doc blocks (e.g. order status)
├── analyses/
│   └── payment_method_share.sql   # ad-hoc analysis
├── seeds/
│   └── district_divisions.csv   # district → division / delivery-days lookup
├── tests/
│   └── assert_delivered_orders_have_amount.sql   # singular test
├── raw_data/               # sample CSV exports
├── load_raw.py             # loads CSVs into PostgreSQL (raw schema)
└── dbt_project.yml
```

## Data Models

| Layer   | Model                | Materialization | Description |
| ------- | -------------------- | --------------- | ----------- |
| Staging | `stg_customers`      | view            | Typed customers with trimmed names. |
| Staging | `stg_orders`         | view            | Typed orders, lower-cased status, **latest record per `order_id`** kept (handles re-delivered rows). |
| Marts   | `fct_orders`         | table           | One row per order, enriched with customer name and district. |
| Marts   | `dim_customers`      | table           | One row per customer with division, delivery days, first order date, total orders and total spend (**delivered orders only**). |
| Marts   | `daily_sales`        | table           | Daily delivered-order count and revenue, with revenue split by payment method (bKash, Nagad, COD, card). |
| Seed    | `district_divisions` | table           | Static mapping from district to division and expected delivery days. |

### Order status values

| Status      | Meaning |
| ----------- | ------- |
| `delivered` | Customer received the product; revenue is counted. |
| `pending`   | Still in transit. |
| `cancelled` | Cancelled before shipping; no revenue. |
| `returned`  | Returned by the customer; revenue is not counted. |

## Data Quality

- **Generic tests:** `unique`, `not_null`, `relationships` and `accepted_values` across staging and marts.
- **Singular test:** every `delivered` order must have a positive `amount_taka`.
- **Source freshness:** `raw_orders` warns after 24 hours and errors after 48 hours without a new load.
- **Idempotent staging:** duplicate order deliveries are resolved with `row_number()` over `_loaded_at`.

## Getting Started

### Prerequisites

- Python 3.9+
- A running PostgreSQL instance
- `dbt-core` and `dbt-postgres`
- `psycopg` (v3) for the loader

### Installation

```bash
# Create and activate a virtual environment
python -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate

# Install dependencies
pip install dbt-postgres "psycopg[binary]"
```

### Configuration

Add a `dokan` profile to `~/.dbt/profiles.yml`:

```yaml
dokan:
  target: dev
  outputs:
    dev:
      type: postgres
      host: localhost
      port: 5432
      user: <your_user>
      password: <your_password>
      dbname: <your_database>
      schema: analytics
      threads: 4
```

Then set the connection string used by the loader:

```bash
export DATABASE_URL="postgresql://<user>:<password>@localhost:5432/<database>"
# Windows (PowerShell): $env:DATABASE_URL = "postgresql://..."
```

> Credentials are never stored in this repository. `profiles.yml` lives outside the project and `.env` is git-ignored.

## Usage

```bash
# 1. Load the raw data (first run rebuilds raw.raw_customers and raw.raw_orders)
python load_raw.py

# 2. Load seeds, build models and run tests
dbt seed
dbt run
dbt test

# 3. Check that the source data is fresh
dbt source freshness

# 4. Generate and browse the documentation site
dbt docs generate
dbt docs serve
```

### Incremental daily load

To append a new day's orders (`raw_data/orders_day2.csv`) without rebuilding the tables:

```bash
python load_raw.py --day2
dbt run
dbt test
```

Re-delivered orders are de-duplicated in `stg_orders`, so the load is safe to repeat.

## Conventions

- **Naming:** `stg_` for staging models, `fct_` for facts, `dim_` for dimensions.
- **Materialization:** staging as views, marts as tables (set in `dbt_project.yml`).
- **Currency:** all monetary values are in Bangladeshi Taka (`*_taka`).
- **YAML files** are prefixed with `_` so they sort to the top of each folder.

---

Built with [dbt](https://www.getdbt.com/).
