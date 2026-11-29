SELECT
    account_id,
    company_name,
    industry,
    country,
    acquisition_channel,
    current_plan,
    current_mrr,
    current_arr,
    total_active_months,
    latest_health_score,
    latest_health_status,
    ROUND(latest_seat_utilization * 100, 1) AS seat_utilization_pct,
    latest_feature_adoption,
    latest_sla_breaches,
    CASE
        WHEN latest_health_status = 'At Risk' AND current_arr >= 3500 THEN 'P1 - Immediate Executive Save'
        WHEN latest_health_status = 'At Risk' THEN 'P2 - CSM Intervention'
        WHEN latest_health_status = 'Needs Attention' THEN 'P3 - Proactive Check-in'
        WHEN latest_health_score >= 85 AND current_plan != 'Enterprise' THEN 'Upsell Candidate'
        ELSE 'Standard Monitoring'
    END AS recommended_action
FROM {{ ref('dim_accounts') }}
WHERE is_active = TRUE
ORDER BY latest_health_score ASC, current_arr DESC