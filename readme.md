# Crypto Market Intelligence Lakehouse

A production-style data platform that ingests live cryptocurrency market data, detects abnormal trading activity, and surfaces real-time market insights through a live dashboard.

Built as an 8-week solo project to demonstrate end-to-end data engineering — not just analysis of a static dataset, but a system that runs, scales, and can be handed to someone else to operate.

---

## Table of Contents

- [Architecture](#architecture)
- [Tech Stack](#tech-stack)
- [Build Roadmap](#build-roadmap)
- [Data Model](#data-model)
- [Data Quality](#data-quality)
- [Running the Project](#running-the-project)
- [Repository Structure](#repository-structure)
- [What This Project Demonstrates](#what-this-project-demonstrates)
- [Future Improvements](#future-improvements)

---

## Architecture

```
CoinGecko API / WebSocket
        │
        ▼
Python Ingestion Service
        │
        ▼
Redpanda (Message Queue)
        │
        ▼
Python Consumer
        │
        ▼
Bronze Layer  (raw)
        │
        ▼
Silver Layer  (cleaned)
        │
        ▼
Gold Layer    (business-ready)
        │
        ▼
PostgreSQL
        │
        ▼
Grafana / Streamlit Dashboard
```

The pipeline decouples **ingestion** from **processing** using a message broker (Redpanda), then models data through a **medallion architecture** (Bronze → Silver → Gold) before serving it to a live dashboard.

---

## Tech Stack

| Layer            | Technology                                      |
|-------------------|--------------------------------------------------|
| Language          | Python                                            |
| Data Source       | CoinGecko API                                     |
| Message Queue     | Redpanda                                          |
| Storage           | PostgreSQL                                        |
| Transformation    | dbt Core                                          |
| Orchestration     | Apache Airflow                                    |
| Dashboard         | Streamlit (or Grafana)                            |
| Containerization  | Docker Compose                                    |
| Version Control   | Git & GitHub                                      |
| Deployment        | Render / Railway (dashboard) + Docker (pipeline)  |

---

## Build Roadmap

### Stage 0 — Planning *(2 days)* done
Understand the full architecture before writing any code.

- Learn: ETL vs ELT, batch vs streaming, Kafka/Redpanda basics, Airflow basics, medallion architecture, star schema
- Deliverables: architecture diagram, folder structure, database design, README draft

### Stage 1 — Live Data Ingestion *(Week 1)* done
Pull live market data for BTC, ETH, SOL, and BNB every minute; write to local JSON — no database yet.

- Learn: REST APIs, `requests`, `asyncio`, JSON, authentication, pagination, rate limits, retry logic
- Deliverables: `ingestion.py`, `config.py`, `logs/`, `raw_data/`
- Skills: API integration, logging, error handling

### Stage 2 — Database *(Week 2)* done
Persist data properly instead of flat files.

- Learn: PostgreSQL, `psycopg`, SQLAlchemy (optional)
- Table: `market_ticks` (`id`, `symbol`, `price`, `volume`, `timestamp`)
- Deliverables: SQL schema, insert script, populated database
- Skills: SQL, database design

### Stage 3 — Medallion Architecture *(Week 3)*
Split raw storage into three layers.

- **Bronze** — exactly as the API returns it
- **Silver** — deduplicated, type-corrected, standardized
- **Gold** — business metrics (average price, high, VWAP, volume, spread)
- Learn: SQL transformations, dbt Core
- Deliverables: `bronze_market`, `silver_market`, `gold_market`
- Skills: ELT, warehouse modeling

### Stage 4 — Data Quality *(Week 4)*
Never trust incoming data by default.

- Checks: null prices, duplicate trades, negative volume, missing/future timestamps
- Learn: dbt tests, Great Expectations (optional)
- Deliverable: automated data quality reports

### Stage 5 — Airflow *(Week 5)*
Replace manual script runs with a scheduled pipeline.

- DAG: Fetch API → Validate → Bronze → Silver → Gold → Refresh Dashboard
- Learn: DAGs, operators, scheduling, dependencies
- Deliverable: one DAG running hourly

### Stage 6 — Redpanda *(Week 6)*
Decouple ingestion from processing with a message broker.

- Flow: API → Producer → Redpanda → Consumer → Database
- Learn: producers, consumers, topics, offsets
- Deliverable: two Python apps (producer + consumer)

### Stage 7 — Dashboard *(Week 7)*
Make the data usable for someone who isn't querying SQL.

- Shows: live price, top movers, trading volume, market dominance, VWAP, spread, 24h trend, hourly volume
- Tooling: Streamlit (simpler) or Grafana (more production-like)

### Stage 8 — Docker *(Week 8)*
Package everything so it runs with one command.

- Containers: Python, Postgres, Airflow, Grafana, Redpanda
- Learn: Dockerfile, docker-compose, volumes, networks
- Deliverable: `docker compose up` runs the full stack

### Stage 9 — Deployment
Make the project reachable, not just runnable locally.

- Dashboard → Render or Railway
- Repository → GitHub
- Pipeline → Docker (local or cloud VM)

### Stage 10 — Polish
The difference between average and exceptional.

- **Logging** — structured INFO/ERROR logs for every pipeline step
- **Error handling** — automatic retry on API failure
- **README** — motivation, architecture diagram, tech stack, data model, screenshots, run instructions, future improvements
- **Testing** — database connection, API response handling, transformation logic, duplicate handling

---

## Data Model

**Bronze** — raw API response, untouched.

**Silver** — cleaned and standardized:
- Deduplicated records
- Corrected data types
- Normalized timestamps and symbol names

**Gold** — business-ready metrics:
- Average price
- Highest price
- VWAP (volume-weighted average price)
- Volume
- Spread

---

## Data Quality

Automated checks run at the Silver/Gold layer boundary:

- `price > 0`
- `volume > 0`
- `symbol IS NOT NULL`
- No duplicate trades
- No missing or future-dated timestamps

---

## Running the Project

```bash
# Clone the repository
git clone <repo-url>
cd crypto-lakehouse

# Start the full stack (Postgres, Airflow, Redpanda, Grafana)
docker compose up

# Trigger the Airflow DAG manually, or wait for the hourly schedule
```

*(Full setup instructions, environment variables, and screenshots to be added as the project is built.)*

---

## Repository Structure

```
crypto-lakehouse/
├── ingestion/         # API polling + producer logic
├── consumer/          # Redpanda consumer
├── transformations/   # dbt models (bronze/silver/gold)
├── airflow/            # DAGs
├── docker/             # Dockerfiles, docker-compose.yml
├── dashboard/          # Streamlit/Grafana app
├── sql/                 # Schema definitions
├── tests/               # Data quality + pipeline tests
├── docs/                # Architecture diagrams, notes
└── README.md
```

---

## What This Project Demonstrates

Instead of:

> "I analyzed a Kaggle dataset."

This project supports:

> "I designed and implemented a production-style data pipeline that ingests live cryptocurrency market data, decouples ingestion from processing using a message broker, models the data with a medallion architecture, transforms it with dbt, orchestrates workflows with Airflow, stores curated data in PostgreSQL, and exposes business metrics through a live dashboard — containerized with Docker and backed by logging, data quality checks, and automated scheduling."

It's the difference between showing analysis skills and showing that you understand how data systems are built and operated.

---

## Future Improvements

- Add WebSocket ingestion for true real-time updates (vs. polling)
- Expand beyond top 4 coins to a configurable watchlist
- Add anomaly detection (abnormal volume/price spikes) as a Gold-layer model
- Add CI/CD (GitHub Actions) for automated testing on push
- Migrate local Postgres to a managed cloud warehouse (BigQuery/Snowflake) for scale
