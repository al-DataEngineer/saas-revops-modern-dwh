WITH source AS (
    SELECT * FROM {{ source('cloudpulse_raw', 'raw_accounts') }}
),

deduped AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY account_id
            ORDER BY _ingested_at DESC
        ) AS row_num
    FROM source
)

SELECT
    TRIM(account_id) AS account_id,
    TRIM(company_name) AS company_name,
    CASE LOWER(TRIM(industry))
        WHEN 'fintech' THEN 'FinTech'
        WHEN 'e-commerce' THEN 'E-Commerce'
        WHEN 'edtech' THEN 'EdTech'
        WHEN 'logistics' THEN 'Logistics'
        WHEN 'healthcare' THEN 'Healthcare'
        WHEN 'manufacturing' THEN 'Manufacturing'
        ELSE TRIM(industry)
    END AS industry,
    TRIM(company_size) AS company_size,
    TRIM(country) AS country,
    TRIM(acquisition_channel) AS acquisition_channel,
    CAST(signup_date AS DATE) AS signup_date,
    DATE_TRUNC('month', CAST(signup_date AS DATE))::DATE AS cohort_month
FROM deduped
WHERE row_num = 1