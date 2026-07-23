-- ============================================================
-- Crypto Market Intelligence Lakehouse — Database Design
-- Stage 0 deliverable
--
-- Three Postgres schemas, one per medallion layer. Keeping them
-- as separate schemas (not just tables with a prefix) means you
-- can grant different access levels later and it's immediately
-- obvious which layer a table belongs to.
-- ============================================================

CREATE SCHEMA IF NOT EXISTS bronze;
CREATE SCHEMA IF NOT EXISTS silver;
CREATE SCHEMA IF NOT EXISTS gold;

-- ============================================================
-- BRONZE — raw, exactly as the API returned it
--
-- No constraints beyond types. If the API sends a null price
-- or a duplicate tick, it lands here anyway — Bronze is your
-- source of truth to rebuild from if a downstream transform
-- has a bug. Never write directly into Silver/Gold from the
-- ingestion script; always land here first.
-- ============================================================

CREATE TABLE bronze.market_ticks_raw (
    id            BIGSERIAL PRIMARY KEY,
    symbol        TEXT,               -- as the API sent it, e.g. "bitcoin" not "BTC"
    price         NUMERIC,            -- no CHECK constraint here on purpose
    volume        NUMERIC,
    ts_raw        TEXT,               -- raw timestamp string, unvalidated/unparsed
    ingested_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    source        TEXT NOT NULL DEFAULT 'coingecko'
);

CREATE INDEX idx_bronze_ingested_at ON bronze.market_ticks_raw (ingested_at);

-- ============================================================
-- SILVER — cleaned, deduplicated, typed correctly
--
-- This is where data-quality rules actually get enforced.
-- NUMERIC(18,8) instead of FLOAT: crypto prices need exact
-- decimal precision — floats introduce rounding error that
-- compounds across aggregations in Gold.
-- ============================================================

CREATE TABLE silver.market_ticks (
    id            BIGSERIAL PRIMARY KEY,
    symbol        TEXT NOT NULL,                              -- standardized, e.g. "BTC"
    price         NUMERIC(18,8) NOT NULL CHECK (price > 0),
    volume        NUMERIC(18,8) NOT NULL CHECK (volume >= 0),
    event_time    TIMESTAMPTZ NOT NULL,                        -- parsed from ts_raw
    ingested_at   TIMESTAMPTZ NOT NULL,
    UNIQUE (symbol, event_time)                                 -- de-dup guard: one tick per symbol per timestamp
);

CREATE INDEX idx_silver_symbol_time ON silver.market_ticks (symbol, event_time);

-- ============================================================
-- GOLD — star schema: one fact table, two dimension tables
--
-- Dimensions hold context you'd otherwise repeat on every row.
-- The fact table holds only numbers + foreign keys. This is
-- what the dashboard queries — it should never need to touch
-- Bronze or Silver directly.
-- ============================================================

CREATE TABLE gold.dim_symbol (
    symbol_id     TEXT PRIMARY KEY,        -- e.g. 'BTC'
    name          TEXT NOT NULL,           -- e.g. 'Bitcoin'
    category      TEXT                     -- e.g. 'layer1', 'stablecoin' — optional, fill in as useful
);

CREATE TABLE gold.dim_time (
    time_id       TEXT PRIMARY KEY,        -- e.g. '2026-07-23-14' (day + hour bucket)
    day           DATE NOT NULL,
    hour          SMALLINT NOT NULL CHECK (hour BETWEEN 0 AND 23)
);

CREATE TABLE gold.fact_market_hourly (
    id            BIGSERIAL PRIMARY KEY,
    symbol_id     TEXT NOT NULL REFERENCES gold.dim_symbol(symbol_id),
    time_id       TEXT NOT NULL REFERENCES gold.dim_time(time_id),
    avg_price     NUMERIC(18,8),
    high_price    NUMERIC(18,8),
    low_price     NUMERIC(18,8),
    vwap          NUMERIC(18,8),           -- volume-weighted average price
    volume        NUMERIC(18,8),
    spread        NUMERIC(18,8),           -- high_price - low_price
    UNIQUE (symbol_id, time_id)             -- one row per symbol per hour
);

CREATE INDEX idx_fact_symbol_time ON gold.fact_market_hourly (symbol_id, time_id);

-- ============================================================
-- Design notes (for your own reference / interview talking points)
--
-- 1. Bronze has almost no constraints on purpose — it must accept
--    whatever the API sends, including bad data. Enforcing quality
--    here would mean losing your raw source of truth.
--
-- 2. The UNIQUE(symbol, event_time) constraint in Silver is your
--    de-dup mechanism — if the pipeline runs twice or a retry
--    double-fetches, the insert fails instead of silently
--    duplicating the row.
--
-- 3. NUMERIC over FLOAT throughout Silver/Gold — floating point
--    rounding error is a real bug source in financial data.
--
-- 4. The star schema is intentionally small (one fact, two dims).
--    Don't over-engineer this — a snowflake schema (dimensions
--    referencing other dimensions) would be overkill at this scale.
--
-- 5. Partitioning fact_market_hourly by day is a reasonable next
--    step if this ran for months, but isn't needed for an 8-week
--    project — mentioning you *considered* it and decided against
--    it for now is a stronger interview answer than not knowing
--    the option exists.
-- ============================================================
