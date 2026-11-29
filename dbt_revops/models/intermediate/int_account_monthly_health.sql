WITH usage AS (
    SELECT
        account_id,
        event_month,
        licensed_seats,
        active_seats,
        seat_utilization_rate,
        login_count,
        api_calls,
        feature_adoption_score
    FROM {{ ref('stg_product_events') }}
),

tickets_monthly AS (
    SELECT
        account_id,
        ticket_month,
        COUNT(ticket_id) AS ticket_count,
        SUM(CASE WHEN sla_breached THEN 1 ELSE 0 END) AS sla_breach_count,
        ROUND(AVG(first_response_hours), 2) AS avg_response_hours,
        ROUND(AVG(csat_score), 2) AS avg_csat_score
    FROM {{ ref('stg_support_tickets') }}
    GROUP BY account_id, ticket_month
),

combined AS (
    SELECT
        u.account_id,
        u.event_month,
        u.licensed_seats,
        u.active_seats,
        u.seat_utilization_rate,
        u.login_count,
        u.api_calls,
        u.feature_adoption_score,
        COALESCE(t.ticket_count, 0) AS ticket_count,
        COALESCE(t.sla_breach_count, 0) AS sla_breach_count,
        COALESCE(t.avg_response_hours, 0.0) AS avg_response_hours,
        t.avg_csat_score,
        -- Bobot Health Score (0-100): 35% Seat Utilization + 35% Feature Adoption + 30% Support/SLA Health
        ROUND(
            (LEAST(u.seat_utilization_rate, 1.0) * 35.0)
            + ((u.feature_adoption_score / 100.0) * 35.0)
            + GREATEST(
                0.0,
                30.0
                - (COALESCE(t.sla_breach_count, 0) * 15.0)
                - (CASE WHEN t.avg_csat_score IS NOT NULL AND t.avg_csat_score < 3.0 THEN 10.0 ELSE 0.0 END)
            ),
            1
        ) AS health_score
    FROM usage u
    LEFT JOIN tickets_monthly t
        ON u.account_id = t.account_id
        AND u.event_month = t.ticket_month
)

SELECT
    *,
    CASE
        WHEN health_score >= 70 THEN 'Healthy'
        WHEN health_score >= 45 THEN 'Needs Attention'
        ELSE 'At Risk'
    END AS health_status
FROM combined