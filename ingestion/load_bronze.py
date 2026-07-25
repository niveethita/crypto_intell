import json
import logging
from pathlib import Path

import psycopg2

import config

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
logger = logging.getLogger("load_bronze")

def get_connection():
    return psycopg2.connect(
        host=config.DB_HOST,
        port=config.DB_PORT,
        dbname=config.DB_NAME,
        user=config.DB_USER,
        password=config.DB_PASSWORD
    )

def load_file(file_path: Path, conn) ->None:
    inserted = 0
    skipped = 0
    with open(file_path) as f, conn.cursor() as cur:
        for line in f:
            line = line.strip()
            if not line:
                continue
            record = json.loads(line)
            fetched_at = record["fetched_at"]
            data = record["data"]

            for coingecko_id, values in data.items():
                symbol = config.COINS.get(coingecko_id, coingecko_id)
                price = values.get("usd")
                volume = values.get("usd_24h_vol")
                ts_raw = str(values.get("last_updated_at", fetched_at))

                if price is None:
                    skipped += 1
                    continue

                cur.execute(
                    """
                    INSERT INTO bronze.market_ticks_raw (symbol, price, volume, ts_raw)
                    VALUES (%s, %s, %s, %s)
                    """, 
                    (symbol, price, volume, ts_raw),
                )
                inserted += 1

    conn.commit()
    logger.info("%s: inserted %s, skipped %s", file_path.name, inserted, skipped)

def main():
    conn = get_connection()
    try:
        for file_path in sorted(Path(config.RAW_DATA_DIR).glob("raw_*.jsonl")):
            load_file(file_path, conn)
    finally:
        conn.close()

if __name__ == "__main__":
    main()


