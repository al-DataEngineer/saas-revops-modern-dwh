WITH cohort_base AS (
    SELECT
        cohort_month,
        COUNT(DISTINCT account_id) AS cohort_size,
        SUM(current_mrr) AS cohort_starting_mrr
    FROM {{ ref('int_mrr_movements') }}
    WHERE months_since_signup = 0
    GROUP BY cohort_month
),

cohort_activity AS (
    SELECT
        cohort_month,
        months_since_signup,
        COUNT(DISTINCT CASE WHEN is_active THEN account_id END) AS retained_accounts,
        SUM(current_mrr) AS retained_mrr
    FROM {{ ref('int_mrr_movements') }}
    WHERE months_since_signup >= 0
    GROUP BY cohort_month, months_since_signup
)

SELECT
    a.cohort_month,
    a.months_since_signup,
    b.cohort_size,
    a.retained_accounts,
    ROUND(b.cohort_starting_mrr, 2) AS cohort_starting_mrr,
    ROUND(a.retained_mrr, 2) AS retained_mrr,
    ROUND(a.retained_accounts * 100.0 / NULLIF(b.cohort_size, 0), 2) AS logo_retention_pct,
    ROUND(a.retained_mrr * 100.0 / NULLIF(b.cohort_starting_mrr, 0), 2) AS net_dollar_retention_pct
FROM cohort_activity a
INNER JOIN cohort_base b ON a.cohort_month = b.cohort_month
ORDER BY a.cohort_month, a.months_since_signup