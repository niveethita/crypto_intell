# Architecture — Stage 0

## Data flow

```
CoinGecko API
      │
      ▼
Producer (Python)  ──▶  Redpanda topic  ──▶  Consumer (Python)
                                                    │
                                                    ▼
                                            bronze.market_ticks_raw
                                                    │
                                          (dbt, orchestrated by Airflow)
                                                    ▼
                                            silver.market_ticks
                                                    │
                                                    ▼
                                     gold.dim_symbol / dim_time / fact_market_hourly
                                                    │
                                                    ▼
                                          Streamlit / Grafana dashboard
```

## Why each piece is there

| Component | Why it's in the design |
|---|---|
| Redpanda (queue) | Decouples ingestion from processing. If the consumer is slow or briefly down, messages wait in the topic instead of getting dropped or blocking the producer. |
| Bronze layer | Immutable raw copy. If a transform bug corrupts Silver/Gold, rebuild from Bronze instead of re-fetching from the API (which may not have historical data available). |
| Silver layer | Single place where data-quality rules live — dedup, type correctness, null handling. Downstream layers can trust this data without re-validating it. |
| Star schema (Gold) | Dashboard queries need to be fast and simple. A flat fact table with two small dimension tables means the dashboard does simple joins instead of scanning raw ticks. |
| Airflow | Scheduling, retries, and visibility (which run failed and why) — instead of a bare cron job with no failure handling. |
| Docker Compose | One command (`docker compose up`) reproduces the whole stack — Postgres, Airflow, Redpanda, dashboard — on any machine, including whoever's reviewing this for an internship. |

## Decisions deliberately deferred (not needed at this scale)

- **Partitioning** the fact table by day — revisit only if data volume grows past what a single Postgres instance handles comfortably.
- **KubernetesExecutor** for Airflow — LocalExecutor is enough for a single-machine, 4-symbol pipeline.
- **Snowflake schema** (dimensions referencing other dimensions) — the two dimensions here don't need further normalization.

Naming these explicitly (rather than silently not doing them) is the difference between "didn't know the option existed" and "considered it, scope didn't call for it" — worth having ready for an interview.

## Open questions to resolve before Stage 1

- Final symbol list (README currently says BTC, ETH, SOL, BNB — confirm before hardcoding into `dim_symbol`)
- Polling interval — every minute per the roadmap; confirm this stays under CoinGecko's free-tier rate limit
- Where `raw_data/*.json` files from Stage 1 get cleaned up once Postgres is populated in Stage 2 (avoid disk bloat)
