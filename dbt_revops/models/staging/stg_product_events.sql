WITH source AS (
    SELECT * FROM {{ source('cloudpulse_raw', 'raw_product_events') }}
),

deduped AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY log_id
            ORDER BY _ingested_at DESC
        ) AS row_num
    FROM source
)

SELECT
    TRIM(log_id) AS log_id,
    TRIM(account_id) AS account_id,
    CAST(event_month AS DATE) AS event_month,
    CAST(licensed_seats AS INTEGER) AS licensed_seats,
    CAST(active_seats AS INTEGER) AS active_seats,
    ROUND(CAST(active_seats AS DOUBLE) / NULLIF(CAST(licensed_seats AS DOUBLE), 0), 4) AS seat_utilization_rate,
    CAST(login_count AS INTEGER) AS login_count,
    CAST(api_calls AS INTEGER) AS api_calls,
    CAST(feature_adoption_score AS DOUBLE) AS feature_adoption_score
FROM deduped
WHERE row_num = 1