WITH accounts AS (
    SELECT * FROM {{ ref('stg_accounts') }}
),

mrr_summary AS (
    SELECT
        account_id,
        COUNT(DISTINCT CASE WHEN is_active THEN event_month END) AS total_active_months,
        SUM(current_mrr) AS lifetime_revenue,
        MAX(CASE WHEN event_type = 'churn' THEN event_month END) AS churn_month
    FROM {{ ref('int_mrr_movements') }}
    GROUP BY account_id
),

latest_sub AS (
    SELECT
        account_id,
        plan_name AS current_plan,
        current_mrr,
        is_active
    FROM (
        SELECT
            account_id,
            plan_name,
            current_mrr,
            is_active,
            ROW_NUMBER() OVER (PARTITION BY account_id ORDER BY event_month DESC) AS rn
        FROM {{ ref('int_mrr_movements') }}
    )
    WHERE rn = 1
),

latest_health AS (
    SELECT
        account_id,
        health_score AS latest_health_score,
        health_status AS latest_health_status,
        seat_utilization_rate AS latest_seat_utilization,
        feature_adoption_score AS latest_feature_adoption,
        sla_breach_count AS latest_sla_breaches
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (PARTITION BY account_id ORDER BY event_month DESC) AS rn
        FROM {{ ref('int_account_monthly_health') }}
    )
    WHERE rn = 1
)

SELECT
    a.account_id,
    a.company_name,
    a.industry,
    a.company_size,
    a.country,
    a.acquisition_channel,
    a.signup_date,
    a.cohort_month,
    ls.current_plan,
    ls.current_mrr,
    ls.current_mrr * 12 AS current_arr,
    ls.is_active,
    ms.churn_month,
    ms.total_active_months,
    ROUND(ms.lifetime_revenue, 2) AS lifetime_revenue,
    lh.latest_health_score,
    lh.latest_health_status,
    lh.latest_seat_utilization,
    lh.latest_feature_adoption,
    COALESCE(lh.latest_sla_breaches, 0) AS latest_sla_breaches
FROM accounts a
LEFT JOIN mrr_summary ms ON a.account_id = ms.account_id
LEFT JOIN latest_sub ls ON a.account_id = ls.account_id
LEFT JOIN latest_health lh ON a.account_id = lh.account_id