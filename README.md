# PesaPap Growth Analytics, SQL KPI Scorecard & Onboarding A/B Test

**Analyst:** Owen Juniour  
**Cohort:** PLP Data Analytics — Week 5  
**Repository:** `plp-da-a7-pesapap-growth-analytics`

---

## Project Summary

This repository evaluates growth performance and an onboarding flow A/B experiment for **PesaPap**, a Kenyan digital-payments startup. Using a local SQLite database (`pesapap.db`), SQL analytical queries (`sql/queries.sql`), and Python statistical analysis (`pesapap_analysis.ipynb`), we audit data integrity, build an executive KPI scorecard, segment active payers via RFM and monthly cohort retention, and test whether the simplified Group B sign-up screen warrants a full rollout (`reports/growth_memo.md`).

---

## Headline Recommendation

**Roll out the simplified Group B onboarding screen to 100% of new PesaPap users.** Group B increased conversion from **10.46%** to **13.81%** (**+3.34 pp**, **+32.0% relative lift**, chi-square $p = 0.0061$, 95% CI [1.01 pp, 5.67 pp]). Valid post-signup GTV totals **KES 10,956,778** across **8,263** transactions (**2,716** active users, **90.5%** activation).

---

## Database Schema (Primary & Foreign Keys)

| Table | Rows | Primary Key | Foreign Keys | Description |
| :--- | ---: | :--- | :--- | :--- |
| `users` | 3,000 | `user_id` | — | Registered customer profiles (`signup_date`, `county`, `acquisition_channel`). |
| `transactions` | 12,000 | `txn_id` | `user_id` → `users(user_id)` | Payment ledger across `Airtime`, `Bill Pay`, `Send Money`, and `Merchant Pay` (`txn_date`, `amount` in KES). |
| `experiment` | 3,000 | `user_id` | `user_id` → `users(user_id)` | Onboarding A/B test assignment (`group`: A control / B simplified) and binary `converted` outcome. |

---

## How to Run

1. Install Python dependencies:
   ```bash
   pip install -r requirements.txt
   ```
2. Generate the deterministic datasets (seed 77):
   ```bash
   python generate_data.py
   ```
3. Open and run `pesapap_analysis.ipynb` from top to bottom. It creates `pesapap.db`, runs all queries in `sql/queries.sql` via `pd.read_sql`, computes the KPI scorecard, RFM segments, cohort retention matrix, and chi-square experiment test, and prints all outputs cleanly.
