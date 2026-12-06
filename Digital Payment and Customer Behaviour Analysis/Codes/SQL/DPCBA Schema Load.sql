-- =============================================================
-- Digital Payments & Customer Behaviour Analytics
-- Phase 2 Step 2 — MariaDB Schema Creation + Data Load
-- Doc ID  : DPCBA-SQL-001
-- Version : 1.0  |  Date: Dec 2026
-- Engine  : MariaDB (MySQL dialect) — Google Colab session
-- =============================================================
-- HOW TO USE IN GOOGLE COLAB
-- --------------------------
-- 1. Run the Data Generator notebook first (DPCBA_Data_Generator.ipynb)
--    so /content/dpcba_data/ has users.csv, merchants.csv, transactions.csv
-- 2. Install MariaDB in Colab:
--      !apt-get install -y mariadb-server > /dev/null 2>&1
--      !service mysql start
-- 3. Connect and run this file:
--      !mysql -u root < /content/DPCBA_Schema_Load.sql
-- Or paste section by section into a %%sql cell after:
--      %load_ext sql
--      %sql mysql+pymysql://root@localhost/
-- =============================================================

-- ─────────────────────────────────────────────────────────────
-- SECTION 1: DATABASE SETUP
-- ─────────────────────────────────────────────────────────────

DROP DATABASE IF EXISTS dpcba;
CREATE DATABASE dpcba
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE dpcba;

-- Allow LOAD DATA INFILE from /content/
SET GLOBAL local_infile = 1;


-- ─────────────────────────────────────────────────────────────
-- SECTION 2: TABLE DEFINITIONS
-- ─────────────────────────────────────────────────────────────

-- ----------------------------
-- 2.1  USERS
-- ----------------------------
CREATE TABLE users (
    user_id           VARCHAR(10)     NOT NULL,
    name              VARCHAR(100)    NOT NULL,
    phone             VARCHAR(15)     NOT NULL,
    email             VARCHAR(120)    NOT NULL,
    city              VARCHAR(50)     NOT NULL,
    state             VARCHAR(50)     NOT NULL,
    city_tier         VARCHAR(10)     NOT NULL
                          CHECK (city_tier IN ('Tier 1','Tier 2','Tier 3')),
    segment           VARCHAR(15)     NOT NULL
                          CHECK (segment IN ('High Value','Mid Value','Low Value')),
    registration_date DATE            NOT NULL,
    is_active         TINYINT(1)      NOT NULL DEFAULT 1,
    churn_flag        TINYINT(1)      NOT NULL DEFAULT 0,

    PRIMARY KEY (user_id),
    INDEX idx_users_segment   (segment),
    INDEX idx_users_city      (city),
    INDEX idx_users_city_tier (city_tier),
    INDEX idx_users_reg_date  (registration_date)
) ENGINE=InnoDB;


-- ----------------------------
-- 2.2  MERCHANTS
-- ----------------------------
CREATE TABLE merchants (
    merchant_id     VARCHAR(10)     NOT NULL,
    name            VARCHAR(100)    NOT NULL,
    category        VARCHAR(50)     NOT NULL,
    city            VARCHAR(50)     NOT NULL,
    state           VARCHAR(50)     NOT NULL,
    upi_vpa         VARCHAR(80)     NOT NULL,
    avg_ticket      DECIMAL(12,2)   NOT NULL DEFAULT 0.00,
    monthly_volume  INT             NOT NULL DEFAULT 0,
    is_active       TINYINT(1)      NOT NULL DEFAULT 1,

    PRIMARY KEY (merchant_id),
    INDEX idx_merchants_category (category),
    INDEX idx_merchants_city     (city)
) ENGINE=InnoDB;


-- ----------------------------
-- 2.3  TRANSACTIONS
-- ----------------------------
CREATE TABLE transactions (
    txn_id          VARCHAR(12)     NOT NULL,
    user_id         VARCHAR(10)     NOT NULL,
    merchant_id     VARCHAR(10)     NULL,          -- NULL for P2P
    amount          DECIMAL(12,2)   NOT NULL,
    txn_type        VARCHAR(5)      NOT NULL
                        CHECK (txn_type IN ('P2M','P2P')),
    txn_date        DATE            NOT NULL,
    txn_hour        TINYINT         NOT NULL
                        CHECK (txn_hour BETWEEN 0 AND 23),
    status          VARCHAR(10)     NOT NULL
                        CHECK (status IN ('SUCCESS','FAILED')),
    failure_reason  VARCHAR(100)    NULL,
    upi_handle      VARCHAR(80)     NOT NULL,
    device_type     VARCHAR(10)     NOT NULL
                        CHECK (device_type IN ('Android','iOS','Web')),
    is_high_value   TINYINT(1)      NOT NULL DEFAULT 0,
    fraud_flag      TINYINT(1)      NOT NULL DEFAULT 0,

    PRIMARY KEY (txn_id),
    INDEX idx_txn_user_id    (user_id),
    INDEX idx_txn_merchant   (merchant_id),
    INDEX idx_txn_date       (txn_date),
    INDEX idx_txn_status     (status),
    INDEX idx_txn_type       (txn_type),
    INDEX idx_txn_high_value (is_high_value),
    INDEX idx_txn_fraud      (fraud_flag),

    CONSTRAINT fk_txn_user
        FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_txn_merchant
        FOREIGN KEY (merchant_id)
        REFERENCES merchants(merchant_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;


-- ─────────────────────────────────────────────────────────────
-- SECTION 3: LOAD DATA FROM CSV
-- ─────────────────────────────────────────────────────────────
-- Files must exist at /content/dpcba_data/ before running this section.
-- Run the Data Generator notebook first if they are missing.
-- ─────────────────────────────────────────────────────────────

-- ----------------------------
-- 3.1  Load users
-- ----------------------------
LOAD DATA LOCAL INFILE '/content/dpcba_data/users.csv'
INTO TABLE users
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(user_id, name, phone, email, city, state, city_tier,
 segment, registration_date, is_active, churn_flag);

SELECT CONCAT('users loaded: ', COUNT(*), ' rows') AS status FROM users;


-- ----------------------------
-- 3.2  Load merchants
-- ----------------------------
LOAD DATA LOCAL INFILE '/content/dpcba_data/merchants.csv'
INTO TABLE merchants
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(merchant_id, name, category, city, state,
 upi_vpa, avg_ticket, monthly_volume, is_active);

SELECT CONCAT('merchants loaded: ', COUNT(*), ' rows') AS status FROM merchants;


-- ----------------------------
-- 3.3  Load transactions
-- ----------------------------
LOAD DATA LOCAL INFILE '/content/dpcba_data/transactions.csv'
INTO TABLE transactions
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(txn_id, user_id, @merchant_id_raw, amount, txn_type,
 txn_date, txn_hour, status, @failure_reason_raw,
 upi_handle, device_type, is_high_value, fraud_flag)
SET
    merchant_id    = NULLIF(@merchant_id_raw, ''),
    failure_reason = NULLIF(@failure_reason_raw, '');

SELECT CONCAT('transactions loaded: ', COUNT(*), ' rows') AS status FROM transactions;


-- ─────────────────────────────────────────────────────────────
-- SECTION 4: VERIFICATION QUERIES
-- Run these after loading to confirm data integrity
-- ─────────────────────────────────────────────────────────────

-- 4.1 Row counts
SELECT 'users'        AS tbl, COUNT(*) AS rows FROM users
UNION ALL
SELECT 'merchants'    AS tbl, COUNT(*) AS rows FROM merchants
UNION ALL
SELECT 'transactions' AS tbl, COUNT(*) AS rows FROM transactions;

-- 4.2 Segment distribution
SELECT
    segment,
    COUNT(*)                              AS user_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS pct
FROM users
GROUP BY segment
ORDER BY user_count DESC;

-- 4.3 Transaction type split
SELECT
    txn_type,
    COUNT(*)                                        AS txn_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct
FROM transactions
GROUP BY txn_type;

-- 4.4 Status split (should be ~98.5% SUCCESS)
SELECT
    status,
    COUNT(*)                                        AS txn_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS pct
FROM transactions
GROUP BY status;

-- 4.5 High Value + Fraud rates
SELECT
    SUM(is_high_value)                                   AS high_value_txns,
    ROUND(AVG(is_high_value) * 100, 1)                   AS hv_pct,
    SUM(fraud_flag)                                      AS fraud_txns,
    ROUND(AVG(fraud_flag) * 100, 2)                      AS fraud_pct
FROM transactions;

-- 4.6 Monthly volume (SUCCESS only)
SELECT
    DATE_FORMAT(txn_date, '%Y-%m')    AS month,
    COUNT(*)                           AS txn_count,
    ROUND(SUM(amount), 0)              AS total_amount,
    ROUND(AVG(amount), 2)              AS avg_amount
FROM transactions
WHERE status = 'SUCCESS'
GROUP BY DATE_FORMAT(txn_date, '%Y-%m')
ORDER BY month;

-- 4.7 Top 5 merchant categories by volume
SELECT
    m.category,
    COUNT(t.txn_id)              AS txn_count,
    ROUND(SUM(t.amount), 0)      AS total_gmv
FROM transactions t
JOIN merchants m ON t.merchant_id = m.merchant_id
WHERE t.status = 'SUCCESS'
GROUP BY m.category
ORDER BY txn_count DESC
LIMIT 5;

-- 4.8 Foreign key sanity (should return 0)
SELECT COUNT(*) AS orphan_txns_no_user
FROM transactions t
LEFT JOIN users u ON t.user_id = u.user_id
WHERE u.user_id IS NULL;

SELECT COUNT(*) AS orphan_p2m_no_merchant
FROM transactions t
LEFT JOIN merchants m ON t.merchant_id = m.merchant_id
WHERE t.txn_type = 'P2M' AND m.merchant_id IS NULL;


-- ─────────────────────────────────────────────────────────────
-- SECTION 5: USEFUL VIEWS
-- Pre-built views for KPI queries in Step 3
-- ─────────────────────────────────────────────────────────────

-- 5.1 Enriched transactions (joins user segment + merchant category)
CREATE OR REPLACE VIEW vw_txn_enriched AS
SELECT
    t.txn_id,
    t.user_id,
    u.segment,
    u.city              AS user_city,
    u.city_tier,
    t.merchant_id,
    m.category          AS merchant_category,
    m.city              AS merchant_city,
    t.amount,
    t.txn_type,
    t.txn_date,
    t.txn_hour,
    t.status,
    t.failure_reason,
    t.device_type,
    t.is_high_value,
    t.fraud_flag,
    DATE_FORMAT(t.txn_date, '%Y-%m') AS txn_month,
    YEAR(t.txn_date)                 AS txn_year,
    MONTH(t.txn_date)                AS txn_month_num,
    QUARTER(t.txn_date)              AS txn_quarter
FROM transactions t
JOIN users u        ON t.user_id     = u.user_id
LEFT JOIN merchants m ON t.merchant_id = m.merchant_id;

-- 5.2 Monthly KPI summary per segment
CREATE OR REPLACE VIEW vw_monthly_kpi AS
SELECT
    txn_month,
    segment,
    COUNT(*)                                   AS total_txns,
    SUM(CASE WHEN status='SUCCESS' THEN 1 END) AS success_txns,
    SUM(CASE WHEN status='FAILED'  THEN 1 END) AS failed_txns,
    ROUND(SUM(CASE WHEN status='SUCCESS' THEN amount END), 2) AS total_gmv,
    ROUND(AVG(CASE WHEN status='SUCCESS' THEN amount END), 2) AS avg_txn_value,
    SUM(is_high_value)                         AS hv_txns,
    SUM(fraud_flag)                            AS fraud_txns,
    COUNT(DISTINCT user_id)                    AS active_users
FROM vw_txn_enriched
GROUP BY txn_month, segment
ORDER BY txn_month, segment;

-- 5.3 User-level summary (for segmentation queries)
CREATE OR REPLACE VIEW vw_user_summary AS
SELECT
    u.user_id,
    u.segment,
    u.city,
    u.city_tier,
    u.registration_date,
    u.churn_flag,
    COUNT(t.txn_id)                                             AS total_txns,
    SUM(CASE WHEN t.status='SUCCESS' THEN 1 ELSE 0 END)        AS success_txns,
    ROUND(SUM(CASE WHEN t.status='SUCCESS' THEN t.amount END),2) AS lifetime_value,
    ROUND(AVG(CASE WHEN t.status='SUCCESS' THEN t.amount END),2) AS avg_txn_value,
    MAX(t.txn_date)                                             AS last_txn_date,
    MIN(t.txn_date)                                             AS first_txn_date
FROM users u
LEFT JOIN transactions t ON u.user_id = t.user_id
GROUP BY u.user_id, u.segment, u.city, u.city_tier,
         u.registration_date, u.churn_flag;


-- ─────────────────────────────────────────────────────────────
-- SECTION 6: QUICK PEEK
-- ─────────────────────────────────────────────────────────────

SELECT '=== SCHEMA SETUP COMPLETE ===' AS msg;

SELECT TABLE_NAME, TABLE_ROWS
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'dpcba'
  AND TABLE_TYPE = 'BASE TABLE';

SELECT TABLE_NAME AS view_name
FROM information_schema.VIEWS
WHERE TABLE_SCHEMA = 'dpcba';

-- END OF FILE
