SELECT DISTINCT
    TO_CHAR(
        DATE_TRUNC('hour', event_time),
        'YYYY-MM-DD-HH24'
    ) AS time_id,

    DATE_TRUNC('hour', event_time)::DATE AS day,

    DATE_PART('hour', event_time)::SMALLINT AS hour

FROM {{ ref('silver_market_ticks') }}