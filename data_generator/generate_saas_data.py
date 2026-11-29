import os
import random
import numpy as np
import pandas as pd
from faker import Faker

SEED = 42
random.seed(SEED)
np.random.seed(SEED)
fake = Faker()
Faker.seed(SEED)

OUTPUT_DIR = "data/raw"
os.makedirs(OUTPUT_DIR, exist_ok=True)

MONTHS = pd.date_range("2024-11-01", "2026-10-01", freq="MS")
N_ACCOUNTS = 500

PLANS = {
    "Starter": {"mrr": 99, "seats": 5, "base_churn": 0.055},
    "Growth": {"mrr": 299, "seats": 20, "base_churn": 0.025},
    "Enterprise": {"mrr": 999, "seats": 75, "base_churn": 0.012},
}
PLAN_ORDER = ["Starter", "Growth", "Enterprise"]

CHANNELS = ["Paid Ads", "Organic", "Outbound", "Partner"]
CHANNEL_PROBS = [0.38, 0.25, 0.22, 0.15]

INDUSTRIES = ["FinTech", "E-Commerce", "Logistics", "Healthcare", "EdTech", "Manufacturing"]
COUNTRIES = ["Indonesia", "Singapore", "Malaysia", "Vietnam", "Philippines", "Thailand"]


def generate_data():
    accounts = []
    subscriptions = []
    product_events = []
    support_tickets = []

    sub_event_counter = 1
    log_counter = 1
    ticket_counter = 1

    for i in range(1, N_ACCOUNTS + 1):
        acc_id = f"ACC-{i:04d}"
        channel = np.random.choice(CHANNELS, p=CHANNEL_PROBS)
        industry = random.choice(INDUSTRIES)
        country = np.random.choice(COUNTRIES, p=[0.45, 0.20, 0.12, 0.08, 0.08, 0.07])
        signup_month = pd.Timestamp(np.random.choice(MONTHS[:-2]))
        signup_date = signup_month + pd.Timedelta(days=random.randint(0, 25))

        if channel == "Paid Ads":
            plan = np.random.choice(PLAN_ORDER, p=[0.72, 0.23, 0.05])
        elif channel == "Organic":
            plan = np.random.choice(PLAN_ORDER, p=[0.45, 0.40, 0.15])
        elif channel == "Outbound":
            plan = np.random.choice(PLAN_ORDER, p=[0.25, 0.50, 0.25])
        else:
            plan = np.random.choice(PLAN_ORDER, p=[0.20, 0.45, 0.35])

        size_map = {"Starter": "1-20", "Growth": "21-100", "Enterprise": "100+"}

        accounts.append({
            "account_id": acc_id,
            "company_name": fake.company(),
            "industry": industry,
            "company_size": size_map[plan],
            "country": country,
            "acquisition_channel": channel,
            "signup_date": signup_date.strftime("%Y-%m-%d"),
        })

        active_months = []
        churn_month = None
        current_plan = plan
        eligible_months = [m for m in MONTHS if m >= signup_month]

        for tenure, m in enumerate(eligible_months):
            if tenure == 0:
                subscriptions.append({
                    "event_id": f"SUB-{sub_event_counter:06d}",
                    "account_id": acc_id,
                    "plan_name": current_plan,
                    "mrr_amount": float(PLANS[current_plan]["mrr"]),
                    "event_type": "new",
                    "event_date": signup_date.strftime("%Y-%m-%d"),
                    "billing_cycle": "monthly",
                })
                sub_event_counter += 1
                active_months.append((m, current_plan))
                continue

            churn_prob = PLANS[current_plan]["base_churn"]
            if channel == "Paid Ads":
                churn_prob *= 1.85
            if current_plan == "Starter" and tenure == 3:
                churn_prob += 0.18

            event_day = m + pd.Timedelta(days=min(signup_date.day - 1, 27))

            if random.random() < churn_prob:
                subscriptions.append({
                    "event_id": f"SUB-{sub_event_counter:06d}",
                    "account_id": acc_id,
                    "plan_name": current_plan,
                    "mrr_amount": 0.0,
                    "event_type": "churn",
                    "event_date": event_day.strftime("%Y-%m-%d"),
                    "billing_cycle": "monthly",
                })
                sub_event_counter += 1
                churn_month = m
                break

            exp_prob = 0.07 if channel in ("Organic", "Partner") else 0.03
            plan_idx = PLAN_ORDER.index(current_plan)

            if plan_idx < 2 and tenure >= 2 and random.random() < exp_prob:
                current_plan = PLAN_ORDER[plan_idx + 1]
                event_type = "expansion"
            elif plan_idx > 0 and random.random() < 0.015:
                current_plan = PLAN_ORDER[plan_idx - 1]
                event_type = "contraction"
            else:
                event_type = "renewal"

            subscriptions.append({
                "event_id": f"SUB-{sub_event_counter:06d}",
                "account_id": acc_id,
                "plan_name": current_plan,
                "mrr_amount": float(PLANS[current_plan]["mrr"]),
                "event_type": event_type,
                "event_date": event_day.strftime("%Y-%m-%d"),
                "billing_cycle": "monthly",
            })
            sub_event_counter += 1
            active_months.append((m, current_plan))

        for m, active_plan in active_months:
            licensed_seats = PLANS[active_plan]["seats"]
            months_to_churn = (
                (churn_month.year - m.year) * 12 + (churn_month.month - m.month)
                if churn_month is not None else 999
            )
            is_pre_churn = months_to_churn in (1, 2)

            if is_pre_churn:
                util_rate = random.uniform(0.15, 0.35)
                login_mult = random.uniform(2, 6)
                adoption = round(random.uniform(20, 45), 1)
            else:
                util_rate = random.uniform(0.60, 0.98)
                login_mult = random.uniform(12, 26)
                adoption = round(random.uniform(62, 96), 1)

            active_seats = max(1, int(licensed_seats * util_rate))
            product_events.append({
                "log_id": f"LOG-{log_counter:06d}",
                "account_id": acc_id,
                "event_month": m.strftime("%Y-%m-%d"),
                "licensed_seats": licensed_seats,
                "active_seats": active_seats,
                "login_count": int(active_seats * login_mult),
                "api_calls": int(active_seats * random.randint(150, 900) * (0.3 if is_pre_churn else 1.0)),
                "feature_adoption_score": adoption,
            })
            log_counter += 1

            n_tickets = random.randint(1, 3) if is_pre_churn else np.random.choice([0, 1, 2], p=[0.68, 0.25, 0.07])
            for _ in range(n_tickets):
                sla_breached = random.random() < (0.65 if is_pre_churn else 0.08)
                resp_hours = round(random.uniform(14.0, 48.0), 1) if sla_breached else round(random.uniform(0.5, 6.0), 1)
                csat = random.choice([1, 2]) if sla_breached else random.choice([4, 5])
                created_at = m + pd.Timedelta(days=random.randint(0, 26))

                support_tickets.append({
                    "ticket_id": f"TKT-{ticket_counter:06d}",
                    "account_id": acc_id,
                    "created_at": created_at.strftime("%Y-%m-%d"),
                    "category": random.choice(["Billing", "Bug/Outage", "Integration", "Onboarding", "Feature Request"]),
                    "priority": random.choice(["High", "Urgent"]) if sla_breached else random.choice(["Low", "Medium"]),
                    "first_response_hours": resp_hours,
                    "sla_breached": sla_breached,
                    "csat_score": float(csat),
                })
                ticket_counter += 1

    marketing_spend = []
    base_spend = {"Paid Ads": 14000, "Outbound": 8500, "Partner": 3200, "Organic": 2200}
    for m in MONTHS:
        growth_factor = 1 + (MONTHS.get_loc(m) * 0.02)
        for ch in CHANNELS:
            spend = round(base_spend[ch] * growth_factor * random.uniform(0.88, 1.15), 2)
            clicks = int(spend / random.uniform(1.8, 4.5))
            leads = int(clicks * random.uniform(0.05, 0.14))
            marketing_spend.append({
                "spend_month": m.strftime("%Y-%m-%d"),
                "acquisition_channel": ch,
                "spend_amount": spend,
                "clicks": clicks,
                "leads": leads,
            })

    df_accounts = pd.DataFrame(accounts)
    df_subs = pd.DataFrame(subscriptions)
    df_events = pd.DataFrame(product_events)
    df_tickets = pd.DataFrame(support_tickets)
    df_spend = pd.DataFrame(marketing_spend)

    messy_idx = df_accounts.sample(frac=0.25, random_state=SEED).index
    df_accounts.loc[messy_idx, "industry"] = df_accounts.loc[messy_idx, "industry"].apply(
        lambda x: random.choice([x.lower(), x.upper(), f" {x} "])
    )
    space_idx = df_accounts.sample(frac=0.10, random_state=SEED).index
    df_accounts.loc[space_idx, "acquisition_channel"] = df_accounts.loc[space_idx, "acquisition_channel"].apply(
        lambda x: f" {x} "
    )

    dup_accounts = df_accounts.sample(n=15, random_state=SEED)
    df_accounts = pd.concat([df_accounts, dup_accounts], ignore_index=True)

    dup_subs = df_subs.sample(n=25, random_state=SEED)
    df_subs = pd.concat([df_subs, dup_subs], ignore_index=True)
    neg_idx = df_subs[df_subs["mrr_amount"] > 0].sample(n=5, random_state=SEED).index
    df_subs.loc[neg_idx, "mrr_amount"] = -df_subs.loc[neg_idx, "mrr_amount"]

    null_csat_idx = df_tickets.sample(frac=0.20, random_state=SEED).index
    df_tickets.loc[null_csat_idx, "csat_score"] = np.nan

    files = {
        "raw_accounts.csv": df_accounts,
        "raw_subscriptions.csv": df_subs,
        "raw_product_events.csv": df_events,
        "raw_support_tickets.csv": df_tickets,
        "raw_marketing_spend.csv": df_spend,
    }
    for filename, df in files.items():
        path = os.path.join(OUTPUT_DIR, filename)
        df.to_csv(path, index=False)
        print(f"[OK] {filename:<28} -> {len(df):>6,} baris")


if __name__ == "__main__":
    generate_data()