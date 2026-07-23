import json
import logging
import time
from datetime import datetime, timezone
from pathlib import Path

import requests

import config

Path(config.RAW_DATA_DIR).mkdir(exist_ok=True)
Path(config.LOG_DIR).mkdir(exist_ok=True)

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(message)s",
    handlers=[
        logging.FileHandler(Path(config.LOG_DIR) / "ingestion.log"),
        logging.StreamHandler(),
    ],
)
logger = logging.getLogger("ingestion")


def fetch_prices() -> dict:
    """Call CoinGecko's simple/price endpoint for all configured coins, with retry."""
    params = {
        "ids": ",".join(config.COINS.keys()),
        "vs_currencies": "usd",
        "include_market_cap": "true",
        "include_24hr_vol": "true",
        "include_last_updated_at": "true",
    }
    headers = {}
    if config.API_KEY:
        headers["x-cg-demo-api-key"] = config.API_KEY

    last_error = None
    for attempt in range(1, config.MAX_RETRIES + 1):
        try:
            response = requests.get(
                config.API_BASE_URL,
                params=params,
                headers=headers,
                timeout=config.REQUEST_TIMEOUT_SECONDS,
            )

            if response.status_code == 429:
                # Rate limited — back off longer than a normal retry, then try again
                wait = config.RETRY_BACKOFF_BASE_SECONDS * (2 ** attempt)
                logger.warning(
                    "Rate limited (429). Backing off %ss (attempt %s/%s)",
                    wait, attempt, config.MAX_RETRIES,
                )
                time.sleep(wait)
                continue

            response.raise_for_status()
            return response.json()

        except requests.exceptions.RequestException as e:
            last_error = e
            wait = config.RETRY_BACKOFF_BASE_SECONDS * attempt
            logger.warning(
                "Request failed (%s). Retrying in %ss (attempt %s/%s)",
                e, wait, attempt, config.MAX_RETRIES,
            )
            time.sleep(wait)

    logger.error("All %s attempts failed. Last error: %s", config.MAX_RETRIES, last_error)
    raise RuntimeError(f"Failed to fetch prices after {config.MAX_RETRIES} attempts") from last_error


def save_raw(payload: dict) -> None:
    """Append one fetch as a JSON line to today's raw data file (JSON Lines format —
    each line is a standalone JSON object, so writing never requires reading/
    rewriting the whole file)."""
    today = datetime.now(timezone.utc).strftime("%Y%m%d")
    file_path = Path(config.RAW_DATA_DIR) / f"raw_{today}.jsonl"

    record = {
        "fetched_at": datetime.now(timezone.utc).isoformat(),
        "data": payload,
    }

    with open(file_path, "a") as f:
        f.write(json.dumps(record) + "\n")

    logger.info("Saved tick to %s", file_path)


def run_once() -> None:
    payload = fetch_prices()
    save_raw(payload)


def run_forever() -> None:
    logger.info("Starting ingestion loop (interval=%ss)", config.POLL_INTERVAL_SECONDS)
    while True:
        try:
            run_once()
        except RuntimeError:
            # Already logged inside fetch_prices — skip this cycle, don't crash the loop
            pass
        time.sleep(config.POLL_INTERVAL_SECONDS)


if __name__ == "__main__":
    run_forever()
