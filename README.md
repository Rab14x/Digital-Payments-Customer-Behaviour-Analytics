[README.md](https://github.com/user-attachments/files/35940182/README.md)
# Digital Payments & Customer Behaviour Analytics
### JPMorgan Chase — FinTech Business Analysis Portfolio
**By Rajit Kanungo**

---

## Project Overview

An end-to-end Business Analyst portfolio project simulating a real-world engagement at JPMorgan Chase, focused on digital payments analytics and customer behaviour insights using NPCI/UPI-style transaction data.

The project covers the full BA lifecycle — from business requirements to data modelling, SQL analysis, Python analytics, Tableau dashboards, and executive reporting.

---

## Project Structure

```
├── Codes/
│   ├── Python/
│   │   ├── DPCBA Data Generator.ipynb       # Synthetic data generation (users, merchants, transactions)
│   │   ├── DPCBA Analytics Notebook.ipynb   # Core EDA and behavioural analysis
│   │   ├── DPCBA KPI Notebook.ipynb         # KPI computation and trend analysis
│   │   └── DPCBA SQL.ipynb                  # SQL queries run via Python
│   ├── SQL/
│   │   ├── DPCBA Schema Load.sql            # Database schema and data load scripts
│   │   └── DPCBA KPI Queries.sql            # KPI and analytical queries
│   └── Tableau/
│       └── Digital Payments & Customer Behaviour Analytics.twb  # Tableau workbook
│
├── CSV Files/
│   ├── transactions.csv                     # ~50,000 simulated UPI transactions
│   ├── users.csv                            # User demographic and behavioural data
│   ├── merchants.csv                        # Merchant master data
│   └── cohort matrix.csv                   # Monthly cohort retention matrix
│
├── DPCBA Analytics Tableau Exports/         # CSV exports from Tableau dashboards
│   ├── monthly_trends.csv
│   ├── segment_summary.csv
│   ├── fraud_monthly.csv
│   ├── cohort_retention_matrix.csv
│   └── ...
│
├── Images/                                  # Visualisation outputs
│   ├── monthly_volume_gmv.png
│   ├── cohort_retention_heatmap.png
│   ├── fraud_analysis.png
│   ├── segmentation_overview.png
│   └── Tableau Dashboard Image.png
│
└── DOCS/
    ├── DPCBA Analytics Report.pdf           # Full analytics report
    ├── Presentation/
    │   └── DPCBA Presentation.pptx          # Executive presentation (16 slides)
    ├── Project Document/
    │   ├── Doc 1 Business Context.pdf
    │   ├── Doc 2 KPI Framework.pdf
    │   ├── Doc 3 Practice Drills.pdf
    │   ├── Doc 4 BRD.pdf                    # Business Requirements Document
    │   ├── Doc 5 FRS.pdf                    # Functional Requirements Specification
    │   ├── Doc 6 Data Dictionary.pdf
    │   ├── Doc 7 UAT Plan.pdf
    │   ├── Doc 8 Dashboard Design Spec.pdf
    │   └── Doc 9 Excel Skills Workbook Guide.pdf
    └── Project Report/
        ├── DPCBA KPI Workbook.xlsx          # KPI metrics workbook
        ├── DPCBA Overall BRD.pdf
        └── DPCBA Phase FRD.pdf
```

---

## Key Analytics & Insights

### 📊 Transaction Analytics
- Monthly volume and GMV trends across UPI payment channels
- P2P vs P2M split analysis with device-level breakdown
- Payment failure root cause analysis and resolution rates

### 👥 Customer Segmentation
- RFM-based segmentation (Recency, Frequency, Monetary)
- City-tier performance comparison (Tier 1/2/3)
- Device and channel preference analysis

### 🔄 Cohort & Retention
- Monthly cohort retention heatmap (12-month window)
- Activation-to-retention funnel analysis
- Churn risk scoring by segment

### 🚨 Fraud Detection
- Monthly fraud rate trend monitoring
- Fraud pattern analysis by transaction type and merchant category
- Anomaly flagging with risk scoring

---

## Tools & Technologies

| Category | Tools |
|---|---|
| Data Generation | Python (Faker, Pandas, NumPy) |
| Data Analysis | Python (Pandas, Matplotlib, Seaborn) |
| SQL Analytics | PostgreSQL / SQLite |
| Visualisation | Tableau Desktop |
| Reporting | MS PowerPoint, Excel |
| Documentation | PDF (Business Docs) |

---

## Dataset

Synthetic dataset simulating JPMorgan Chase / NPCI UPI-style transactions:
- **~50,000 transactions** across 12 months
- **~5,000 users** with demographic and behavioural attributes
- **~500 merchants** across categories and city tiers
- Realistic fraud injection, seasonality, and cohort patterns

---

## Author

**Rajit Kanungo**  
Cybersecurity & FinTech BA Portfolio  
Mumbai / Bangalore, India

---

*This is a portfolio project for educational and demonstration purposes. All data is synthetically generated.*
