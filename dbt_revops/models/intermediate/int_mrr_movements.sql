WITH subs AS (
    SELECT
        account_id,
        event_month,
        plan_name,
        event_type,
        mrr_amount
    FROM {{ ref('stg_subscriptions') }}
),

accounts AS (
    SELECT
        account_id,
        cohort_month,
        acquisition_channel,
        industry,
        country
    FROM {{ ref('stg_accounts') }}
),

with_prev AS (
    SELECT
        s.account_id,
        s.event_month,
        a.cohort_month,
        a.acquisition_channel,
        a.industry,
        a.country,
        s.plan_name,
        s.event_type,
        DATEDIFF('month', a.cohort_month, s.event_month) AS months_since_signup,
        COALESCE(
            LAG(s.mrr_amount) OVER (
                PARTITION BY s.account_id
                ORDER BY s.event_month
            ),
            0.0
        ) AS previous_mrr,
        s.mrr_amount AS current_mrr
    FROM subs s
    INNER JOIN accounts a
        ON s.account_id = a.account_id
)

SELECT
    account_id,
    event_month,
    cohort_month,
    acquisition_channel,
    industry,
    country,
    plan_name,
    event_type,
    months_since_signup,
    previous_mrr,
    current_mrr,
    CASE WHEN event_type = 'new' THEN current_mrr ELSE 0.0 END AS new_mrr,
    CASE WHEN event_type != 'new' AND current_mrr > previous_mrr THEN current_mrr - previous_mrr ELSE 0.0 END AS expansion_mrr,
    CASE WHEN event_type != 'churn' AND current_mrr < previous_mrr THEN previous_mrr - current_mrr ELSE 0.0 END AS contraction_mrr,
    CASE WHEN event_type = 'churn' THEN previous_mrr ELSE 0.0 END AS churned_mrr,
    CASE WHEN current_mrr > 0 THEN TRUE ELSE FALSE END AS is_active
FROM with_prev