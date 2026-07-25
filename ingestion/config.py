import os

API_BASE_URL = "https://api.coingecko.com/api/v3/simple/price"

# CoinGecko internal ids -> the symbol you'll actually store/query by
COINS = {
    "bitcoin": "BTC",
    "ethereum": "ETH",
    "solana": "SOL",
    "binancecoin": "BNB",
}

# Optional: register a free CoinGecko "Demo" API key to go from a shaky
# 5-15 calls/min (no key) to a stable 100 calls/min. Set it as an env var,
# never hardcode it in the file.
API_KEY = os.getenv("COINGECKO_API_KEY")

POLL_INTERVAL_SECONDS = 60
REQUEST_TIMEOUT_SECONDS = 10
MAX_RETRIES = 3
RETRY_BACKOFF_BASE_SECONDS = 2

RAW_DATA_DIR = "raw_data"
LOG_DIR = "logs"

DB_HOST = os.getenv("PGHOST", "localhost")
DB_PORT = os.getenv("PGPORT", "5432")
DB_NAME = os.getenv("PGDATABASE", "crypto")
DB_USER = os.getenv("PGUSER", "postgres")
DB_PASSWORD = os.getenv("PGPASSWORD", "postgres")
