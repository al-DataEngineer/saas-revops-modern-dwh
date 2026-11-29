WITH spend AS (
    SELECT
        acquisition_channel,
        SUM(spend_amount) AS total_marketing_spend,
        SUM(clicks) AS total_clicks,
        SUM(leads) AS total_leads
    FROM {{ ref('stg_marketing_spend') }}
    GROUP BY acquisition_channel
),

acc AS (
    SELECT
        acquisition_channel,
        COUNT(DISTINCT account_id) AS total_customers,
        SUM(CASE WHEN is_active THEN 1 ELSE 0 END) AS active_customers,
        SUM(CASE WHEN NOT is_active THEN 1 ELSE 0 END) AS churned_customers,
        SUM(total_active_months) AS sum_active_months,
        AVG(total_active_months) AS avg_lifetime_months,
        SUM(lifetime_revenue) AS total_revenue,
        AVG(lifetime_revenue) AS avg_customer_revenue
    FROM {{ ref('dim_accounts') }}
    GROUP BY acquisition_channel
)

SELECT
    s.acquisition_channel,
    ROUND(s.total_marketing_spend, 2) AS total_marketing_spend,
    s.total_leads,
    a.total_customers,
    a.active_customers,
    a.churned_customers,
    ROUND(a.total_customers * 100.0 / NULLIF(s.total_leads, 0), 2) AS lead_to_customer_pct,
    ROUND(a.churned_customers * 100.0 / NULLIF(a.total_customers, 0), 2) AS channel_churn_rate_pct,
    ROUND(a.avg_lifetime_months, 2) AS avg_lifetime_months,
    ROUND(a.total_revenue / NULLIF(a.sum_active_months, 0), 2) AS avg_arpu,
    -- Asumsi standar Gross Margin B2B SaaS = 80%
    ROUND(a.avg_customer_revenue * 0.80, 2) AS gross_margin_ltv,
    ROUND(s.total_marketing_spend / NULLIF(a.total_customers, 0), 2) AS cac,
    ROUND(
        (a.avg_customer_revenue * 0.80)
        / NULLIF(s.total_marketing_spend / NULLIF(a.total_customers, 0), 0),
        2
    ) AS ltv_to_cac_ratio,
    ROUND(
        (s.total_marketing_spend / NULLIF(a.total_customers, 0))
        / NULLIF((a.total_revenue / NULLIF(a.sum_active_months, 0)) * 0.80, 0),
        2
    ) AS cac_payback_months
FROM spend s
INNER JOIN acc a ON s.acquisition_channel = a.acquisition_channel
ORDER BY ltv_to_cac_ratio DESC