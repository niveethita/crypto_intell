WITH cleaned AS (
    SELECT 
        UPPER(TRIM(symbol)) AS symbol,
        price::NUMERIC(30, 8) AS price,
        volume::NUMERIC(30, 8) AS volume,
        CASE
            WHEN ts_raw ~ '^[0-9]+$' THEN to_timestamp(ts_raw::BIGINT)
            ELSE ts_raw::TIMESTAMPTZ
        END AS event_time,
        ingested_at
    FROM {{ source('bronze', 'market_ticks_raw') }}
    WHERE symbol IS NOT NULL
        AND price IS NOT NULL AND price > 0
        AND volume IS NOT NULL AND volume >= 0
        
),

ranked AS (
    SELECT 
        *,
        row_number() OVER (PARTITION BY symbol, event_time ORDER BY ingested_at) AS rn
    FROM cleaned 
)

SELECT 
    symbol,
    price,
    volume,
    event_time,
    ingested_at
FROM ranked
WHERE rn = 1
AND event_time <= now() 