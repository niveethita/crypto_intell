SELECT 
    symbol AS symbol_id,
    to_char(date_trunc('hour', event_time), 'YYYY-MM-DD HH24') AS time_id,
    AVG(price) AS avg_price,
    MAX(price) AS high_price,
    MIN(price) AS low_price,
    CASE WHEN SUM(volume) > 0 
        THEN SUM(price*volume) / SUM(volume)
    END AS vwap_approx,
    AVG(volume) AS avg_24h_volume,
    MAX(price) - MIN(price) AS price_range
FROM {{ ref('silver_market_ticks') }}
GROUP BY 1, 2