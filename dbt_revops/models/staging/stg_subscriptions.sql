WITH source AS (
    SELECT * FROM {{ source('cloudpulse_raw', 'raw_subscriptions') }}
),

deduped AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY event_id
            ORDER BY _ingested_at DESC
        ) AS row_num
    FROM source
)

SELECT
    TRIM(event_id) AS event_id,
    TRIM(account_id) AS account_id,
    TRIM(plan_name) AS plan_name,
    ABS(CAST(mrr_amount AS DOUBLE)) AS mrr_amount,
    CASE WHEN CAST(mrr_amount AS DOUBLE) < 0 THEN TRUE ELSE FALSE END AS is_mrr_corrected,
    LOWER(TRIM(event_type)) AS event_type,
    CAST(event_date AS DATE) AS event_date,
    DATE_TRUNC('month', CAST(event_date AS DATE))::DATE AS event_month,
    LOWER(TRIM(billing_cycle)) AS billing_cycle
FROM deduped
WHERE row_num = 1