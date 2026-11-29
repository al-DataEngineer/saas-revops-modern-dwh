WITH source AS (
    SELECT * FROM {{ source('cloudpulse_raw', 'raw_support_tickets') }}
),

deduped AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY ticket_id
            ORDER BY _ingested_at DESC
        ) AS row_num
    FROM source
)

SELECT
    TRIM(ticket_id) AS ticket_id,
    TRIM(account_id) AS account_id,
    CAST(created_at AS DATE) AS created_at,
    DATE_TRUNC('month', CAST(created_at AS DATE))::DATE AS ticket_month,
    TRIM(category) AS category,
    TRIM(priority) AS priority,
    CAST(first_response_hours AS DOUBLE) AS first_response_hours,
    CAST(sla_breached AS BOOLEAN) AS sla_breached,
    CAST(csat_score AS DOUBLE) AS csat_score,
    CASE WHEN csat_score IS NOT NULL THEN TRUE ELSE FALSE END AS has_csat_response
FROM deduped
WHERE row_num = 1