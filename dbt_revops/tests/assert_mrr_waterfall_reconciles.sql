SELECT
    event_month,
    starting_mrr,
    ending_mrr,
    ROUND(starting_mrr + new_mrr + expansion_mrr - contraction_mrr - churned_mrr, 2) AS expected_ending_mrr
FROM {{ ref('mart_monthly_revops_kpi') }}
WHERE ABS(
    ending_mrr - (starting_mrr + new_mrr + expansion_mrr - contraction_mrr - churned_mrr)
) > 0.01