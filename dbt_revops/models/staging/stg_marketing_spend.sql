WITH source AS (
    SELECT * FROM {{ source('cloudpulse_raw', 'raw_marketing_spend') }}
)

SELECT
    CAST(spend_month AS DATE) AS spend_month,
    TRIM(acquisition_channel) AS acquisition_channel,
    CAST(spend_amount AS DOUBLE) AS spend_amount,
    CAST(clicks AS INTEGER) AS clicks,
    CAST(leads AS INTEGER) AS leads,
    ROUND(CAST(spend_amount AS DOUBLE) / NULLIF(CAST(leads AS DOUBLE), 0), 2) AS cost_per_lead
FROM source