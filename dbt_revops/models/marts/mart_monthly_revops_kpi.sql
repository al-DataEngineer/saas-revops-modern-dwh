WITH monthly AS (
    SELECT
        event_month,
        SUM(previous_mrr) AS starting_mrr,
        SUM(new_mrr) AS new_mrr,
        SUM(expansion_mrr) AS expansion_mrr,
        SUM(contraction_mrr) AS contraction_mrr,
        SUM(churned_mrr) AS churned_mrr,
        SUM(current_mrr) AS ending_mrr,
        SUM(CASE WHEN previous_mrr > 0 THEN 1 ELSE 0 END) AS starting_active_accounts,
        SUM(CASE WHEN is_active THEN 1 ELSE 0 END) AS ending_active_accounts,
        SUM(CASE WHEN event_type = 'new' THEN 1 ELSE 0 END) AS new_accounts,
        SUM(CASE WHEN event_type = 'churn' THEN 1 ELSE 0 END) AS churned_accounts
    FROM {{ ref('int_mrr_movements') }}
    GROUP BY event_month
)

SELECT
    event_month,
    ROUND(starting_mrr, 2) AS starting_mrr,
    ROUND(new_mrr, 2) AS new_mrr,
    ROUND(expansion_mrr, 2) AS expansion_mrr,
    ROUND(contraction_mrr, 2) AS contraction_mrr,
    ROUND(churned_mrr, 2) AS churned_mrr,
    ROUND(ending_mrr, 2) AS ending_mrr,
    ROUND(new_mrr + expansion_mrr - contraction_mrr - churned_mrr, 2) AS net_new_mrr,
    ROUND(ending_mrr * 12, 2) AS arr,
    starting_active_accounts,
    ending_active_accounts,
    new_accounts,
    churned_accounts,
    ROUND(ending_mrr / NULLIF(ending_active_accounts, 0), 2) AS arpu,
    ROUND((starting_mrr + expansion_mrr - contraction_mrr - churned_mrr) * 100.0 / NULLIF(starting_mrr, 0), 2) AS nrr_pct,
    ROUND((starting_mrr - contraction_mrr - churned_mrr) * 100.0 / NULLIF(starting_mrr, 0), 2) AS grr_pct,
    ROUND(churned_accounts * 100.0 / NULLIF(starting_active_accounts, 0), 2) AS logo_churn_rate_pct
FROM monthly
ORDER BY event_month