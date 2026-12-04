# Growth Decision Memo: Simplified Onboarding Rollout & H1 Performance

**To:** Head of Growth, PesaPap  
**From:** Growth Analytics  
**Subject:** Experiment Evaluation & Rollout Recommendation for Simplified Sign-Up Screen

---

## Result

The simplified onboarding flow (**Group B**) achieved a conversion rate of **13.81% (215/1557)** versus **10.46% (151/1443)** for the control onboarding flow (**Group A**). That represents an absolute improvement of **+3.34 percentage points (+32.0% relative lift)**, with a 95% confidence interval of **[+1.01 pp, +5.67 pp]** and a two-sided chi-square p-value of **0.0061**, making the lift **statistically significant** at the 5% threshold ($alpha = 0.05$). Randomisation balance checks across both `acquisition_channel` ($p = 0.576$) and `county` ($p = 0.699$) confirm that Groups A and B are evenly balanced with no sampling skew.

---

## Impact

At PesaPap's current four-month acquisition pace (3,000 sign-ups total, or ~750 new sign-ups per month), rolling out Group B's simplified onboarding screen to 100% of incoming users is projected to convert roughly **25 additional active payers per month** (about 301 incremental converted users annually). Given a valid Average Transaction Value of **KES 1,326** and strong repeat usage once activated, even conservative single-transaction month-one behaviour translates into approximately **KES 33,259 in incremental monthly GTV** from onboarding alone—before downstream Send Money and Airtime repeat volume compounds.

---

## Recommendation

**Roll out the simplified Group B onboarding screen to 100% of new PesaPap users immediately**, while pairing the launch with two operational follow-ups:
1. **Monitor 7-day post-signup retention and fraud/KYC failure rates** for the first two weeks post-rollout to ensure simplified sign-up converts durable transacting users rather than low-intent drop-offs.
2. **Fix the upstream timestamp pipeline bug** before next month's board review: 3,737 of 12,000 raw transactions (31.1%) currently carry a `txn_date` earlier than the user's `signup_date`, which distorts raw cohort retention and LTV reporting unless filtered.

---

## Caveats

1. **Short-term conversion proxy:** The experiment measures binary `converted` status rather than 90-day net revenue, repeat frequency, or KYC completion rates.
2. **Data integrity warning:** Because 3,737 of 12,000 raw transactions (31.1%) preceded `signup_date`, all KPI, RFM, and cohort retention tables exclude pre-signup records to preserve analytical validity; if engineering confirms those records reflect backdated account creation dates rather than test noise, historical GTV totals would increase.
3. **Partial June observation window:** Transaction records end on `2026-06-13`, so June GTV and late-cohort retention cells are right-censored and should not be compared directly against full 30-day months.
