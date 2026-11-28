# Loan Approval & Credit Risk Analytics

End-to-end analysis of 30,000 loan applications. The project looks at what drives approval decisions, how credit risk is distributed, and where decisions go against the risk tier. It is built in four stages: **Excel → Python → MySQL → Power BI**.

![Dashboard overview](images/overview.png)

## Contents

* [Business questions](#business-questions)
* [Key findings](#key-findings)
* [Tools and workflow](#tools-and-workflow)
* [Dataset](#dataset)
* [Python charts](#python-charts)
* [Data model](#data-model)
* [SQL](#sql)
* [Dashboard pages](#dashboard-pages)
* [Repository structure](#repository-structure)
* [How to reproduce](#how-to-reproduce)
* [Limitations](#limitations)
* [Possible next steps](#possible-next-steps)

## Business questions

1. What share of applications is approved, and which applicant groups are approved more or less often?
2. How are applicants spread across Low, Medium and High default-risk tiers?
3. Which signals (credit band, late payments, previous defaults, DTI, income) go with high risk?
4. Does pricing follow risk, that is, do riskier tiers pay higher interest rates?
5. Where does an approval or rejection contradict the risk tier (policy exceptions)?

## Key findings

|Area|Finding|
|-|-|
|Approval|17,291 of 30,000 applications are approved (**57.6%**).|
|Credit band|Approval rises from **16.9%** (Poor, below 600) to **85.0%** (Excellent, 750+).|
|Employment|Unemployed applicants are approved **13.6%** of the time; the other groups sit between 57.9% and 63.7%.|
|Risk tiers|Low 31.2%, Medium 45.3%, **High 23.4%** of applicants.|
|Risk vs decision|**96.3%** of Low-risk applicants are approved, against **4.9%** of High-risk applicants.|
|Late payments|The High-risk share climbs from 12.9% (no late payments) to **81.5%** (3 or more).|
|Previous loans|**72.3%** of applicants with a previous default are High risk (1,811 applicants).|
|Pricing|Average interest rate rises with risk: 12.91% (Low), 13.84% (Medium), 15.59% (High).|
|Policy exceptions|**686** decisions (2.3%) go against the risk tier: 342 High-risk approved and 344 Low-risk rejected.|
|Region|Region has little effect on approval (56.1% to 58.4%).|

## Tools and workflow

|Stage|Tool|What was done|
|-|-|-|
|1. Excel|Excel (Tables, COUNTIFS, PivotTables)|Data-quality checks, KPI summary, 3 PivotTables (including one by region) and a chart.|
|2. Python|pandas, numpy, matplotlib, seaborn|Data checks, 8 engineered columns validated against the clean file, approval rates by group, outliers (IQR rule), correlation, policy flags and a gender check.|
|3. SQL|MySQL 8.0|Star schema (1 fact table and 9 dimensions) with primary and foreign keys, joins, CTEs, window functions, a view, and 10 CSV exports for Power BI.|
|4. Power BI|Power BI Desktop, DAX|Star-schema model, 18 DAX measures, a 4-page report and a drill-through page.|

No machine-learning model was built; this is a descriptive analysis.

## Dataset

|File|Description|
|-|-|
|`data/raw_loan_approval.csv`|30,000 rows × 36 columns.|
|`data/clean_loan_approval.csv`|30,000 rows × 44 columns. 8 engineered columns: `is_approved`, `credit_band`, `dti_band`, `income_band`, `age_group`, `loan_to_income`, `approved_ratio`, `policy_flag`.|
|`data/data_dictionary.csv`|Column definitions.|
|`data/loan_analysis_ready.csv`|Created by the Python notebook. Input for the MySQL notebook.|

Notes on the data:

* `Debt_To_Income_Ratio` and `Interest_Rate` are already in percent points (for example 10.6 means 10.6%).
* Rejected applications have `Approved_Amount = 0`, so an average approved amount must be taken over approved rows only.
* `approved_ratio` is blank for rejected applications.

## Python charts

The Python notebook saves 7 charts to `python/charts/`. Two examples:

![Approval rate by default risk](python/charts/01_risk.png)
![Approval rate by credit band](python/charts/03_credit_band.png)

## Data model

Star schema: `fact_loan` (one row per application) is joined many-to-one to 9 dimension tables: region, loan purpose, employment, education, credit band, age group, income band, default risk and policy flag. Low-cardinality attributes such as gender, collateral and channel stay in the fact table as plain columns. All relationships are single direction.

![MySQL ER diagram](images/er_diagram.png)

## SQL

`sql/01_star_schema.sql` builds the star schema and the view `vw_loan_full`. `sql/02_analysis_queries.sql` holds 16 numbered queries that cover:

* `WHERE`, `GROUP BY`, `HAVING` and `CASE`
* joins from the fact table to the dimensions
* CTEs (`WITH`)
* window functions: `RANK`, `RANK` with `PARTITION BY`, `NTILE` and a window over the whole result

## Dashboard pages

|Page|Content|
|-|-|
|**Overview**|KPI cards; approved vs rejected; approval rate by credit band, employment, loan purpose and region.|
|**Credit Risk**|Risk tier mix; risk mix by credit band; interest rate by tier; High-risk share by late payments and by previous loan; risk profile table.|
|**Approval Drivers**|Approval rate by default risk, DTI band, income band and age group; credit score vs risk score scatter.|
|**Policy & Insights**|Policy exceptions by flag, region and employment; table of the largest High-risk approvals; key findings.|
|**Application Details** (hidden)|Drill-through page with applicant-level records. Right-click a bar (for example the High risk bar) and choose *Drill through → Application Details*.|

![Credit Risk page](images/credit_risk.png)
![Approval Drivers page](images/approval_drivers.png)
![Policy and Insights page](images/policy_insights.png)

## Repository structure

```
loan-approval-credit-risk-analytics/
├── README.md
├── data/
│   ├── raw_loan_approval.csv
│   ├── clean_loan_approval.csv
│   ├── data_dictionary.csv
│   └── loan_analysis_ready.csv      # created by the Python notebook
├── excel/
│   └── LoanApproval.xlsx
├── python/
│   ├── LoanApproval_Python.ipynb
│   └── charts/                      # PNG charts saved by the notebook
├── sql/
│   ├── LoanApproval_MySQL.ipynb     # loads data, builds schema, exports CSVs
│   ├── 01_star_schema.sql
│   └── 02_analysis_queries.sql
├── powerbi/
│   ├── Loan Approval & Credit Risk Analytics.pbix
│   ├── LoanApproval_Theme.json
│   └── powerbi_data/                # 10 CSVs exported from MySQL
└── images/
    ├── overview.png
    ├── credit_risk.png
    ├── approval_drivers.png
    ├── policy_insights.png
    └── er_diagram.png
```

## How to reproduce

1. **Python.** Install the packages with `pip install pandas numpy matplotlib seaborn jupyter`. Open `python/LoanApproval_Python.ipynb` from inside the `python/` folder and run all cells. It reads `../data/raw_loan_approval.csv` and `../data/clean_loan_approval.csv`, saves charts to `python/charts/` and writes `data/loan_analysis_ready.csv`.
2. **MySQL.** Install MySQL 8.0 or later and the connector packages with `pip install sqlalchemy pymysql cryptography`, then open `sql/LoanApproval_MySQL.ipynb` from inside the `sql/` folder. It asks for your MySQL password (the password is not stored), creates the `loan_approval` database, loads `data/loan_analysis_ready.csv`, builds the star schema and exports 10 CSVs to `powerbi/powerbi_data/`. The two `.sql` files contain the same schema and the analysis queries; run `01_star_schema.sql` only after the `loans_raw` staging table exists.
3. **Power BI.** Open `powerbi/Loan Approval & Credit Risk Analytics.pbix`. If the data sources are not found, change the file paths in *Transform data → Source* to the `powerbi/powerbi_data/` folder on your machine, then click *Refresh*. Optional theme: *View → Themes → Browse for themes → `LoanApproval_Theme.json`*.

## Limitations

* This is descriptive analysis; the patterns show association, not cause.
* `Default_Risk` is a label that comes with the dataset, not an output of this project.
* Gender was checked for differences in approval rate, but this is not a full fairness audit.
* The MySQL notebook and SQL scripts target MySQL 8.0+ (window functions and CTEs need 8.0).

## Possible next steps

* Add a classification model (for example logistic regression) to predict approval.
* Publish the report to Power BI Service and add a short written summary of the findings.

## Author

[@survasepranita0204](https://github.com/survasepranita0204)
