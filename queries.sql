-- ============================================================================
-- PesaPap Growth Analytics — SQL Query Pack (SQLite)
-- ============================================================================

-- [VALIDATION] How many transactions occur before the user's recorded signup_date, and what share of rows/GTV do they represent?
SELECT
    COUNT(*) AS total_raw_txns,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) AS pre_signup_txns,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) / COUNT(*), 2) AS pre_signup_pct,
    ROUND(SUM(CASE WHEN t.txn_date < u.signup_date THEN t.amount ELSE 0 END), 0) AS pre_signup_gtv_kes,
    COUNT(DISTINCT CASE WHEN t.txn_date < u.signup_date THEN t.user_id END) AS affected_users
FROM transactions AS t
INNER JOIN users AS u
    ON t.user_id = u.user_id;

-- [Question a] What is PesaPap's overall valid transaction volume, active user base, total GTV (KES), and average transaction value?
SELECT
    COUNT(*) AS valid_txns,
    COUNT(DISTINCT t.user_id) AS active_users,
    ROUND(SUM(t.amount), 0) AS total_gtv_kes,
    ROUND(AVG(t.amount), 2) AS avg_txn_value_kes,
    MIN(t.txn_date) AS first_valid_txn,
    MAX(t.txn_date) AS last_valid_txn
FROM transactions AS t
INNER JOIN users AS u
    ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date;

-- [Question b] Which acquisition channel brings in the most users, highest activation rate, and highest total GTV?
SELECT
    u.acquisition_channel,
    COUNT(DISTINCT u.user_id) AS registered_users,
    COUNT(DISTINCT CASE WHEN t.txn_date >= u.signup_date THEN t.user_id END) AS active_users,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN t.txn_date >= u.signup_date THEN t.user_id END)
        / COUNT(DISTINCT u.user_id),
        2
    ) AS activation_rate_pct,
    COUNT(CASE WHEN t.txn_date >= u.signup_date THEN t.txn_id END) AS valid_txns,
    ROUND(COALESCE(SUM(CASE WHEN t.txn_date >= u.signup_date THEN t.amount ELSE 0 END), 0), 0) AS total_gtv_kes,
    ROUND(
        COALESCE(SUM(CASE WHEN t.txn_date >= u.signup_date THEN t.amount ELSE 0 END), 0)
        / COUNT(DISTINCT u.user_id),
        2
    ) AS gtv_per_registered_user_kes
FROM users AS u
LEFT JOIN transactions AS t
    ON u.user_id = t.user_id
GROUP BY u.acquisition_channel
ORDER BY total_gtv_kes DESC;

-- [Question c] How do registered users, active users, valid transaction counts, and total GTV compare across counties?
SELECT
    u.county,
    COUNT(DISTINCT u.user_id) AS registered_users,
    COUNT(DISTINCT CASE WHEN t.txn_date >= u.signup_date THEN t.user_id END) AS active_users,
    COUNT(CASE WHEN t.txn_date >= u.signup_date THEN t.txn_id END) AS valid_txns,
    ROUND(COALESCE(SUM(CASE WHEN t.txn_date >= u.signup_date THEN t.amount ELSE 0 END), 0), 0) AS total_gtv_kes,
    ROUND(AVG(CASE WHEN t.txn_date >= u.signup_date THEN t.amount END), 2) AS avg_txn_value_kes
FROM users AS u
LEFT JOIN transactions AS t
    ON u.user_id = t.user_id
GROUP BY u.county
ORDER BY total_gtv_kes DESC;

-- [Question d] What is the transaction count, GTV share (%), and average ticket size for each payment product?
SELECT
    t.product,
    COUNT(*) AS valid_txns,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS txn_share_pct,
    ROUND(SUM(t.amount), 0) AS total_gtv_kes,
    ROUND(100.0 * SUM(t.amount) / SUM(SUM(t.amount)) OVER (), 2) AS gtv_share_pct,
    ROUND(AVG(t.amount), 2) AS avg_txn_value_kes
FROM transactions AS t
INNER JOIN users AS u
    ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY t.product
ORDER BY total_gtv_kes DESC;

-- [Question e] Who are the top 10 highest-spending PesaPap users based on valid post-signup spend?
SELECT
    u.user_id,
    u.county,
    u.acquisition_channel,
    u.signup_date,
    COUNT(t.txn_id) AS valid_txns,
    ROUND(SUM(t.amount), 0) AS total_spend_kes,
    ROUND(AVG(t.amount), 2) AS avg_spend_kes
FROM users AS u
INNER JOIN transactions AS t
    ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY u.user_id, u.county, u.acquisition_channel, u.signup_date
ORDER BY total_spend_kes DESC
LIMIT 10;

-- [Question f] How are registered users distributed across repeat-transaction frequency tiers (0, 1, 2-3, 4+)?
WITH user_counts AS (
    SELECT
        u.user_id,
        COUNT(CASE WHEN t.txn_date >= u.signup_date THEN t.txn_id END) AS valid_txn_count,
        COALESCE(SUM(CASE WHEN t.txn_date >= u.signup_date THEN t.amount ELSE 0 END), 0) AS total_spend_kes
    FROM users AS u
    LEFT JOIN transactions AS t
        ON u.user_id = t.user_id
    GROUP BY u.user_id
)
SELECT
    CASE
        WHEN valid_txn_count = 0 THEN '0 Txns (Inactive)'
        WHEN valid_txn_count = 1 THEN '1 Txn (One-Time)'
        WHEN valid_txn_count BETWEEN 2 AND 3 THEN '2-3 Txns (Occasional)'
        ELSE '4+ Txns (Frequent)'
    END AS frequency_tier,
    COUNT(*) AS user_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS user_share_pct,
    ROUND(SUM(total_spend_kes), 0) AS tier_gtv_kes
FROM user_counts
GROUP BY frequency_tier
ORDER BY MIN(valid_txn_count);

-- [Question g] What is monthly GTV and month-over-month (MoM) growth %, and which months grew or slowed down? (Uses CTE, CASE WHEN, and LAG)
WITH monthly_gtv AS (
    SELECT
        STRFTIME('%Y-%m', t.txn_date) AS txn_month,
        COUNT(*) AS valid_txns,
        COUNT(DISTINCT t.user_id) AS monthly_active_users,
        ROUND(SUM(t.amount), 0) AS gtv_kes
    FROM transactions AS t
    INNER JOIN users AS u
        ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY STRFTIME('%Y-%m', t.txn_date)
),
monthly_with_lag AS (
    SELECT
        txn_month,
        valid_txns,
        monthly_active_users,
        gtv_kes,
        LAG(gtv_kes) OVER (ORDER BY txn_month) AS prev_month_gtv_kes
    FROM monthly_gtv
)
SELECT
    txn_month,
    valid_txns,
    monthly_active_users,
    gtv_kes,
    prev_month_gtv_kes,
    ROUND(100.0 * (gtv_kes - prev_month_gtv_kes) / NULLIF(prev_month_gtv_kes, 0), 2) AS mom_gtv_growth_pct,
    CASE
        WHEN prev_month_gtv_kes IS NULL THEN 'Baseline Month'
        WHEN gtv_kes > prev_month_gtv_kes THEN 'Expansion'
        WHEN gtv_kes < prev_month_gtv_kes THEN 'Contraction (Partial/Dip)'
        ELSE 'Flat'
    END AS month_status
FROM monthly_with_lag
ORDER BY txn_month;

-- [Question h] How does user transaction size change on repeat transactions compared to each user's previous transaction? (Uses CTE, CASE WHEN, and LAG)
WITH user_txn_sequence AS (
    SELECT
        t.user_id,
        t.txn_id,
        t.txn_date,
        t.amount,
        LAG(t.amount) OVER (PARTITION BY t.user_id ORDER BY t.txn_date, t.txn_id) AS prev_amount,
        LAG(t.txn_date) OVER (PARTITION BY t.user_id ORDER BY t.txn_date, t.txn_id) AS prev_txn_date
    FROM transactions AS t
    INNER JOIN users AS u
        ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
),
classified_repeats AS (
    SELECT
        user_id,
        txn_id,
        amount,
        prev_amount,
        JULIANDAY(txn_date) - JULIANDAY(prev_txn_date) AS days_since_prev_txn,
        CASE
            WHEN prev_amount IS NULL THEN 'First Valid Transaction'
            WHEN amount > prev_amount * 1.10 THEN 'Ticket Step-Up (>10%)'
            WHEN amount < prev_amount * 0.90 THEN 'Ticket Step-Down (>10%)'
            ELSE 'Steady Ticket (+/-10%)'
        END AS spend_trajectory
    FROM user_txn_sequence
)
SELECT
    spend_trajectory,
    COUNT(*) AS txn_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_pct,
    ROUND(AVG(amount), 2) AS avg_amount_kes,
    ROUND(AVG(days_since_prev_txn), 1) AS avg_days_between_txns
FROM classified_repeats
GROUP BY spend_trajectory
ORDER BY txn_count DESC;
