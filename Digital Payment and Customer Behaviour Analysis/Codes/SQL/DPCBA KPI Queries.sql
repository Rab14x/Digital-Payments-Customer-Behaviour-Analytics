-- =============================================================
-- Digital Payments & Customer Behaviour Analytics
-- Phase 2 Step 3 — KPI SQL Queries (MariaDB dialect)
-- Doc ID  : DPCBA-KPI-001
-- Version : 1.0  |  Date: Dec 2026
-- Database: dpcba  (run DPCBA_Schema_Load.sql first)
-- =============================================================
-- CONNECTION (Colab unix socket):
--   import pymysql
--   conn = pymysql.connect(user='root',
--            unix_socket='/var/run/mysqld/mysqld.sock', database='dpcba')
-- =============================================================

USE dpcba;

-- ─────────────────────────────────────────────────────────────
-- TIER 1 KPIs  — Core Transaction Volume Metrics
-- ─────────────────────────────────────────────────────────────

-- ──────────────────────────────────────────
-- KPI-01: MTV — Monthly Transaction Volume
-- Total number of transactions per month
-- ──────────────────────────────────────────
SELECT
    DATE_FORMAT(txn_date, '%Y-%m')   AS month,
    COUNT(*)                          AS mtv_all,
    SUM(CASE WHEN status='SUCCESS' THEN 1 ELSE 0 END) AS mtv_success,
    SUM(CASE WHEN status='FAILED'  THEN 1 ELSE 0 END) AS mtv_failed
FROM transactions
GROUP BY DATE_FORMAT(txn_date, '%Y-%m')
ORDER BY month;


-- ──────────────────────────────────────────
-- KPI-02: MTV₹ — Monthly Transaction Value (GMV)
-- Total rupee value of successful transactions per month
-- ──────────────────────────────────────────
SELECT
    DATE_FORMAT(txn_date, '%Y-%m')       AS month,
    ROUND(SUM(amount), 2)                AS gmv_total,
    ROUND(SUM(CASE WHEN txn_type='P2M' THEN amount ELSE 0 END), 2) AS gmv_p2m,
    ROUND(SUM(CASE WHEN txn_type='P2P' THEN amount ELSE 0 END), 2) AS gmv_p2p
FROM transactions
WHERE status = 'SUCCESS'
GROUP BY DATE_FORMAT(txn_date, '%Y-%m')
ORDER BY month;


-- ──────────────────────────────────────────
-- KPI-03: ATV — Average Transaction Value
-- Average rupee value per successful transaction, by segment
-- ──────────────────────────────────────────
SELECT
    DATE_FORMAT(t.txn_date, '%Y-%m')   AS month,
    u.segment,
    ROUND(AVG(t.amount), 2)            AS atv,
    COUNT(*)                           AS txn_count
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.status = 'SUCCESS'
GROUP BY DATE_FORMAT(t.txn_date, '%Y-%m'), u.segment
ORDER BY month, u.segment;


-- ──────────────────────────────────────────
-- KPI-04: GR — Growth Rate (Month-over-Month)
-- MoM % change in transaction volume
-- ──────────────────────────────────────────
WITH monthly AS (
    SELECT
        DATE_FORMAT(txn_date, '%Y-%m') AS month,
        COUNT(*)                        AS mtv
    FROM transactions
    WHERE status = 'SUCCESS'
    GROUP BY DATE_FORMAT(txn_date, '%Y-%m')
)
SELECT
    month,
    mtv,
    LAG(mtv) OVER (ORDER BY month)                        AS prev_mtv,
    ROUND(
        (mtv - LAG(mtv) OVER (ORDER BY month)) * 100.0
        / NULLIF(LAG(mtv) OVER (ORDER BY month), 0)
    , 2)                                                   AS mom_growth_pct
FROM monthly
ORDER BY month;


-- ─────────────────────────────────────────────────────────────
-- TIER 2 KPIs  — User Engagement & Behaviour
-- ─────────────────────────────────────────────────────────────

-- ──────────────────────────────────────────
-- KPI-05: MAU — Monthly Active Users
-- Users who made at least 1 successful transaction in the month
-- ──────────────────────────────────────────
SELECT
    DATE_FORMAT(txn_date, '%Y-%m')   AS month,
    COUNT(DISTINCT user_id)           AS mau
FROM transactions
WHERE status = 'SUCCESS'
GROUP BY DATE_FORMAT(txn_date, '%Y-%m')
ORDER BY month;


-- ──────────────────────────────────────────
-- KPI-06: TFU — Transaction Frequency per User
-- Average number of transactions per active user per month
-- ──────────────────────────────────────────
WITH user_month AS (
    SELECT
        DATE_FORMAT(txn_date, '%Y-%m') AS month,
        user_id,
        COUNT(*)                        AS user_txns
    FROM transactions
    WHERE status = 'SUCCESS'
    GROUP BY DATE_FORMAT(txn_date, '%Y-%m'), user_id
)
SELECT
    month,
    COUNT(DISTINCT user_id)       AS active_users,
    SUM(user_txns)                AS total_txns,
    ROUND(AVG(user_txns), 2)      AS avg_txns_per_user
FROM user_month
GROUP BY month
ORDER BY month;


-- ──────────────────────────────────────────
-- KPI-07: P2X Split — P2P vs P2M breakdown
-- Share of peer-to-peer vs peer-to-merchant volume
-- ──────────────────────────────────────────
SELECT
    DATE_FORMAT(txn_date, '%Y-%m')                              AS month,
    COUNT(*)                                                     AS total_txns,
    SUM(CASE WHEN txn_type='P2M' THEN 1 ELSE 0 END)            AS p2m_count,
    SUM(CASE WHEN txn_type='P2P' THEN 1 ELSE 0 END)            AS p2p_count,
    ROUND(AVG(CASE WHEN txn_type='P2M' THEN 1.0 ELSE 0 END)*100, 1) AS p2m_pct,
    ROUND(AVG(CASE WHEN txn_type='P2P' THEN 1.0 ELSE 0 END)*100, 1) AS p2p_pct
FROM transactions
WHERE status = 'SUCCESS'
GROUP BY DATE_FORMAT(txn_date, '%Y-%m')
ORDER BY month;


-- ──────────────────────────────────────────
-- KPI-08: NAR — New Account Registration rate
-- New users registered per month
-- ──────────────────────────────────────────
SELECT
    DATE_FORMAT(registration_date, '%Y-%m')  AS month,
    COUNT(*)                                  AS new_registrations,
    SUM(COUNT(*)) OVER (ORDER BY DATE_FORMAT(registration_date,'%Y-%m')) AS cumulative_users
FROM users
GROUP BY DATE_FORMAT(registration_date, '%Y-%m')
ORDER BY month;


-- ─────────────────────────────────────────────────────────────
-- TIER 3 KPIs  — Risk, Fraud & Value Segmentation
-- ─────────────────────────────────────────────────────────────

-- ──────────────────────────────────────────
-- KPI-09: FDR — Fraud Detection Rate
-- Fraud transactions as % of total successful, by month
-- ──────────────────────────────────────────
SELECT
    DATE_FORMAT(txn_date, '%Y-%m')             AS month,
    COUNT(*)                                    AS success_txns,
    SUM(fraud_flag)                             AS fraud_txns,
    ROUND(AVG(fraud_flag) * 100, 3)             AS fraud_rate_pct,
    ROUND(SUM(CASE WHEN fraud_flag=1 THEN amount ELSE 0 END), 2) AS fraud_amount
FROM transactions
WHERE status = 'SUCCESS'
GROUP BY DATE_FORMAT(txn_date, '%Y-%m')
ORDER BY month;


-- ──────────────────────────────────────────
-- KPI-10: PHC — Payment Hour Concentration
-- Peak hours: % of transactions in 8-10, 12-14, 18-21
-- ──────────────────────────────────────────
SELECT
    txn_hour,
    COUNT(*)                                             AS txn_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2)   AS pct_of_day,
    CASE
        WHEN txn_hour BETWEEN  8 AND 10 THEN 'Morning Peak'
        WHEN txn_hour BETWEEN 12 AND 14 THEN 'Lunch Peak'
        WHEN txn_hour BETWEEN 18 AND 21 THEN 'Evening Peak'
        ELSE 'Off-Peak'
    END                                                  AS period
FROM transactions
WHERE status = 'SUCCESS'
GROUP BY txn_hour
ORDER BY txn_hour;


-- ──────────────────────────────────────────
-- KPI-11: MCM — Merchant Category Mix
-- GMV and volume share per merchant category
-- ──────────────────────────────────────────
SELECT
    m.category,
    COUNT(t.txn_id)                                              AS txn_count,
    ROUND(SUM(t.amount), 0)                                      AS total_gmv,
    ROUND(AVG(t.amount), 2)                                      AS avg_ticket,
    ROUND(COUNT(t.txn_id) * 100.0 / SUM(COUNT(t.txn_id)) OVER(), 1) AS volume_share_pct,
    ROUND(SUM(t.amount)   * 100.0 / SUM(SUM(t.amount))   OVER(), 1) AS gmv_share_pct
FROM transactions t
JOIN merchants m ON t.merchant_id = m.merchant_id
WHERE t.status = 'SUCCESS'
GROUP BY m.category
ORDER BY total_gmv DESC;


-- ──────────────────────────────────────────
-- KPI-12: HVS — High Value Segment Share
-- Transactions >Rs10,000: count, GMV, % share
-- ──────────────────────────────────────────
SELECT
    DATE_FORMAT(txn_date, '%Y-%m')                                AS month,
    COUNT(*)                                                       AS total_success_txns,
    SUM(is_high_value)                                             AS hv_txns,
    ROUND(AVG(is_high_value) * 100, 1)                             AS hv_pct,
    ROUND(SUM(CASE WHEN is_high_value=1 THEN amount ELSE 0 END),0) AS hv_gmv,
    ROUND(SUM(amount), 0)                                          AS total_gmv
FROM transactions
WHERE status = 'SUCCESS'
GROUP BY DATE_FORMAT(txn_date, '%Y-%m')
ORDER BY month;


-- ─────────────────────────────────────────────────────────────
-- ANALYTICAL QUERIES — Q1, Q2, Q3
-- ─────────────────────────────────────────────────────────────

-- ──────────────────────────────────────────
-- AQ-01: Customer Segmentation Deep-Dive
-- Full profile of each segment: volume, ATV, churn, city tier
-- ──────────────────────────────────────────
SELECT
    u.segment,
    COUNT(DISTINCT u.user_id)                                     AS total_users,
    SUM(CASE WHEN u.churn_flag=1 THEN 1 ELSE 0 END)              AS churned_users,
    ROUND(AVG(CASE WHEN u.churn_flag=1 THEN 1.0 ELSE 0 END)*100,1) AS churn_rate_pct,
    COUNT(t.txn_id)                                               AS total_txns,
    ROUND(SUM(CASE WHEN t.status='SUCCESS' THEN t.amount END), 0) AS segment_gmv,
    ROUND(AVG(CASE WHEN t.status='SUCCESS' THEN t.amount END), 2) AS atv,
    SUM(CASE WHEN u.city_tier='Tier 1' THEN 1 ELSE 0 END)        AS tier1_users,
    SUM(CASE WHEN u.city_tier='Tier 2' THEN 1 ELSE 0 END)        AS tier2_users,
    SUM(CASE WHEN u.city_tier='Tier 3' THEN 1 ELSE 0 END)        AS tier3_users
FROM users u
LEFT JOIN transactions t ON u.user_id = t.user_id
GROUP BY u.segment
ORDER BY segment_gmv DESC;


-- ──────────────────────────────────────────
-- AQ-02: Failure Analysis
-- Top failure reasons by count and lost GMV
-- ──────────────────────────────────────────
SELECT
    COALESCE(failure_reason, 'N/A — Success') AS reason,
    COUNT(*)                                   AS txn_count,
    ROUND(SUM(amount), 0)                      AS lost_amount,
    ROUND(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER(), 2)               AS pct_of_all_txns
FROM transactions
WHERE status = 'FAILED'
GROUP BY failure_reason
ORDER BY txn_count DESC;


-- ──────────────────────────────────────────
-- AQ-03: Cohort Retention (first 3 months)
-- For each registration cohort, % still active in months 1, 2, 3
-- ──────────────────────────────────────────
WITH cohort_base AS (
    SELECT
        user_id,
        DATE_FORMAT(registration_date, '%Y-%m') AS cohort_month
    FROM users
),
user_activity AS (
    SELECT
        t.user_id,
        DATE_FORMAT(t.txn_date, '%Y-%m')        AS active_month
    FROM transactions t
    WHERE t.status = 'SUCCESS'
    GROUP BY t.user_id, DATE_FORMAT(t.txn_date, '%Y-%m')
),
cohort_activity AS (
    SELECT
        cb.cohort_month,
        cb.user_id,
        ua.active_month,
        PERIOD_DIFF(
            REPLACE(ua.active_month, '-', ''),
            REPLACE(cb.cohort_month, '-', '')
        )                                        AS months_since_join
    FROM cohort_base cb
    JOIN user_activity ua ON cb.user_id = ua.user_id
)
SELECT
    cohort_month,
    COUNT(DISTINCT user_id)                                         AS cohort_size,
    COUNT(DISTINCT CASE WHEN months_since_join=0 THEN user_id END)  AS month_0,
    COUNT(DISTINCT CASE WHEN months_since_join=1 THEN user_id END)  AS month_1,
    COUNT(DISTINCT CASE WHEN months_since_join=2 THEN user_id END)  AS month_2,
    COUNT(DISTINCT CASE WHEN months_since_join=3 THEN user_id END)  AS month_3,
    ROUND(COUNT(DISTINCT CASE WHEN months_since_join=1 THEN user_id END)
          * 100.0 / NULLIF(COUNT(DISTINCT CASE WHEN months_since_join=0 THEN user_id END),0), 1) AS m1_retention_pct,
    ROUND(COUNT(DISTINCT CASE WHEN months_since_join=2 THEN user_id END)
          * 100.0 / NULLIF(COUNT(DISTINCT CASE WHEN months_since_join=0 THEN user_id END),0), 1) AS m2_retention_pct,
    ROUND(COUNT(DISTINCT CASE WHEN months_since_join=3 THEN user_id END)
          * 100.0 / NULLIF(COUNT(DISTINCT CASE WHEN months_since_join=0 THEN user_id END),0), 1) AS m3_retention_pct
FROM cohort_activity
GROUP BY cohort_month
ORDER BY cohort_month;


-- ──────────────────────────────────────────
-- AQ-04: City Tier Performance
-- Compare KPIs across Tier 1 / Tier 2 / Tier 3
-- ──────────────────────────────────────────
SELECT
    u.city_tier,
    u.city,
    COUNT(DISTINCT u.user_id)                                      AS users,
    COUNT(t.txn_id)                                                AS txn_count,
    ROUND(SUM(CASE WHEN t.status='SUCCESS' THEN t.amount END), 0)  AS gmv,
    ROUND(AVG(CASE WHEN t.status='SUCCESS' THEN t.amount END), 2)  AS atv,
    COUNT(DISTINCT CASE WHEN t.status='SUCCESS' THEN t.user_id END) AS active_users
FROM users u
LEFT JOIN transactions t ON u.user_id = t.user_id
GROUP BY u.city_tier, u.city
ORDER BY u.city_tier, gmv DESC;


-- ──────────────────────────────────────────
-- AQ-05: Device Type Adoption
-- Which device drives the most volume and highest ATV
-- ──────────────────────────────────────────
SELECT
    t.device_type,
    COUNT(*)                                                        AS txn_count,
    ROUND(SUM(t.amount), 0)                                         AS total_gmv,
    ROUND(AVG(t.amount), 2)                                         AS atv,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1)              AS volume_share_pct,
    SUM(t.fraud_flag)                                               AS fraud_txns,
    ROUND(AVG(t.fraud_flag) * 100, 3)                               AS fraud_rate_pct
FROM transactions t
WHERE t.status = 'SUCCESS'
GROUP BY t.device_type
ORDER BY txn_count DESC;


-- ──────────────────────────────────────────
-- AQ-06: Top 10 Power Users (by Lifetime Value)
-- High Value segment users ranked by total spend
-- ──────────────────────────────────────────
SELECT
    u.user_id,
    u.name,
    u.segment,
    u.city,
    COUNT(t.txn_id)                                               AS total_txns,
    ROUND(SUM(t.amount), 2)                                       AS lifetime_value,
    ROUND(AVG(t.amount), 2)                                       AS atv,
    MAX(t.txn_date)                                               AS last_txn_date
FROM users u
JOIN transactions t ON u.user_id = t.user_id
WHERE t.status = 'SUCCESS'
  AND u.segment = 'High Value'
GROUP BY u.user_id, u.name, u.segment, u.city
ORDER BY lifetime_value DESC
LIMIT 10;

-- =============================================================
-- END OF FILE
-- Total queries: 12 KPI queries + 6 Analytical queries = 18
-- =============================================================
