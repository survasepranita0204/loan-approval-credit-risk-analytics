-- Loan Approval Analysis: star schema (MySQL 8.0+)
-- Prerequisite: a staging table `loans_raw` loaded from loan_analysis_ready.csv
-- (Table Data Import Wizard in Workbench, or the Python/MySQL notebook).

CREATE DATABASE IF NOT EXISTS loan_approval CHARACTER SET utf8mb4;
USE loan_approval;

DROP VIEW  IF EXISTS vw_loan_full;
DROP TABLE IF EXISTS fact_loan;
DROP TABLE IF EXISTS dim_region;
DROP TABLE IF EXISTS dim_loan_purpose;
DROP TABLE IF EXISTS dim_employment;
DROP TABLE IF EXISTS dim_education;
DROP TABLE IF EXISTS dim_credit_band;
DROP TABLE IF EXISTS dim_age_group;
DROP TABLE IF EXISTS dim_income_band;
DROP TABLE IF EXISTS dim_default_risk;
DROP TABLE IF EXISTS dim_policy_flag;

CREATE TABLE dim_region (
    region_id INT AUTO_INCREMENT PRIMARY KEY,
    region    VARCHAR(60) NOT NULL
);
INSERT INTO dim_region (region)
SELECT DISTINCT Region FROM loans_raw ORDER BY Region;

CREATE TABLE dim_loan_purpose (
    purpose_id   INT AUTO_INCREMENT PRIMARY KEY,
    loan_purpose VARCHAR(60) NOT NULL
);
INSERT INTO dim_loan_purpose (loan_purpose)
SELECT DISTINCT Loan_Purpose FROM loans_raw ORDER BY Loan_Purpose;

CREATE TABLE dim_employment (
    employment_id     INT AUTO_INCREMENT PRIMARY KEY,
    employment_status VARCHAR(60) NOT NULL
);
INSERT INTO dim_employment (employment_status)
SELECT DISTINCT Employment_Status FROM loans_raw ORDER BY Employment_Status;

CREATE TABLE dim_education (
    education_id    INT AUTO_INCREMENT PRIMARY KEY,
    education_level VARCHAR(60) NOT NULL,
    sort_order      INT NOT NULL
);
INSERT INTO dim_education (education_level, sort_order)
SELECT DISTINCT Education_Level,
       CASE Education_Level WHEN 'High School' THEN 1 WHEN 'Bachelor' THEN 2
                            WHEN 'Master' THEN 3 WHEN 'PhD' THEN 4 END
FROM loans_raw ORDER BY 2;

CREATE TABLE dim_credit_band (
    credit_band_id INT AUTO_INCREMENT PRIMARY KEY,
    credit_band    VARCHAR(60) NOT NULL,
    sort_order     INT NOT NULL
);
INSERT INTO dim_credit_band (credit_band, sort_order)
SELECT DISTINCT credit_band,
       CASE credit_band WHEN 'Poor (<600)' THEN 1 WHEN 'Fair (600-699)' THEN 2
                        WHEN 'Good (700-749)' THEN 3 WHEN 'Excellent (750+)' THEN 4 END
FROM loans_raw ORDER BY 2;

CREATE TABLE dim_age_group (
    age_group_id INT AUTO_INCREMENT PRIMARY KEY,
    age_group    VARCHAR(60) NOT NULL,
    sort_order   INT NOT NULL
);
INSERT INTO dim_age_group (age_group, sort_order)
SELECT DISTINCT age_group,
       CASE age_group WHEN '18-25' THEN 1 WHEN '26-35' THEN 2 WHEN '36-45' THEN 3
                      WHEN '46-55' THEN 4 WHEN '56+' THEN 5 END
FROM loans_raw ORDER BY 2;

CREATE TABLE dim_income_band (
    income_band_id INT AUTO_INCREMENT PRIMARY KEY,
    income_band    VARCHAR(60) NOT NULL,
    sort_order     INT NOT NULL
);
INSERT INTO dim_income_band (income_band, sort_order)
SELECT DISTINCT income_band,
       CASE income_band WHEN 'Low (<40K)' THEN 1 WHEN 'Lower-Mid (40-80K)' THEN 2
                        WHEN 'Upper-Mid (80-120K)' THEN 3 WHEN 'High (120K+)' THEN 4 END
FROM loans_raw ORDER BY 2;

CREATE TABLE dim_default_risk (
    risk_id      INT AUTO_INCREMENT PRIMARY KEY,
    default_risk VARCHAR(60) NOT NULL,
    sort_order   INT NOT NULL
);
INSERT INTO dim_default_risk (default_risk, sort_order)
SELECT DISTINCT Default_Risk,
       CASE Default_Risk WHEN 'Low' THEN 1 WHEN 'Medium' THEN 2 WHEN 'High' THEN 3 END
FROM loans_raw ORDER BY 2;

CREATE TABLE dim_policy_flag (
    policy_flag_id INT AUTO_INCREMENT PRIMARY KEY,
    policy_flag    VARCHAR(60) NOT NULL
);
INSERT INTO dim_policy_flag (policy_flag)
SELECT DISTINCT policy_flag FROM loans_raw ORDER BY policy_flag;

CREATE TABLE fact_loan (
    Application_ID             INT PRIMARY KEY,
    region_id                  INT NOT NULL,
    purpose_id                 INT NOT NULL,
    employment_id              INT NOT NULL,
    education_id               INT NOT NULL,
    credit_band_id             INT NOT NULL,
    age_group_id               INT NOT NULL,
    income_band_id             INT NOT NULL,
    risk_id                    INT NOT NULL,
    policy_flag_id             INT NOT NULL,
    Age                        INT,
    Gender                     VARCHAR(40),
    Marital_Status             VARCHAR(40),
    Residential_Status         VARCHAR(40),
    Co_Applicant               VARCHAR(40),
    Collateral                 VARCHAR(40),
    Application_Channel        VARCHAR(40),
    Previous_Loan_Status       VARCHAR(40),
    Job_Experience_Years       INT,
    Annual_Income              DOUBLE,
    Credit_Score               INT,
    Credit_History_Years       DOUBLE,
    Existing_Loans             INT,
    Late_Payments_Last_2_Years INT,
    Loan_Amount                DOUBLE,
    Loan_Term_Months           INT,
    Interest_Rate              DOUBLE,
    Debt_To_Income_Ratio       DOUBLE,
    Risk_Score                 DOUBLE,
    Approved_Amount            DOUBLE,
    loan_to_income             DOUBLE,
    approved_ratio             DOUBLE,
    Loan_Approved              VARCHAR(40),
    is_approved                INT NOT NULL,
    FOREIGN KEY (region_id)      REFERENCES dim_region(region_id),
    FOREIGN KEY (purpose_id)     REFERENCES dim_loan_purpose(purpose_id),
    FOREIGN KEY (employment_id)  REFERENCES dim_employment(employment_id),
    FOREIGN KEY (education_id)   REFERENCES dim_education(education_id),
    FOREIGN KEY (credit_band_id) REFERENCES dim_credit_band(credit_band_id),
    FOREIGN KEY (age_group_id)   REFERENCES dim_age_group(age_group_id),
    FOREIGN KEY (income_band_id) REFERENCES dim_income_band(income_band_id),
    FOREIGN KEY (risk_id)        REFERENCES dim_default_risk(risk_id),
    FOREIGN KEY (policy_flag_id) REFERENCES dim_policy_flag(policy_flag_id)
);

INSERT INTO fact_loan
SELECT l.Application_ID,
       r.region_id, p.purpose_id, e.employment_id, ed.education_id,
       cb.credit_band_id, ag.age_group_id, ib.income_band_id, dr.risk_id, pf.policy_flag_id,
       l.Age, l.Gender, l.Marital_Status, l.Residential_Status, l.Co_Applicant, l.Collateral,
       l.Application_Channel, l.Previous_Loan_Status, l.Job_Experience_Years, l.Annual_Income,
       l.Credit_Score, l.Credit_History_Years, l.Existing_Loans, l.Late_Payments_Last_2_Years,
       l.Loan_Amount, l.Loan_Term_Months, l.Interest_Rate, l.Debt_To_Income_Ratio, l.Risk_Score,
       l.Approved_Amount, l.loan_to_income, l.approved_ratio, l.Loan_Approved, l.is_approved
FROM loans_raw l
JOIN dim_region       r  ON l.Region            = r.region
JOIN dim_loan_purpose p  ON l.Loan_Purpose      = p.loan_purpose
JOIN dim_employment   e  ON l.Employment_Status = e.employment_status
JOIN dim_education    ed ON l.Education_Level   = ed.education_level
JOIN dim_credit_band  cb ON l.credit_band       = cb.credit_band
JOIN dim_age_group    ag ON l.age_group         = ag.age_group
JOIN dim_income_band  ib ON l.income_band       = ib.income_band
JOIN dim_default_risk dr ON l.Default_Risk      = dr.default_risk
JOIN dim_policy_flag  pf ON l.policy_flag       = pf.policy_flag;

CREATE VIEW vw_loan_full AS
SELECT f.*,
       r.region, p.loan_purpose, e.employment_status, ed.education_level,
       cb.credit_band, ag.age_group, ib.income_band, dr.default_risk, pf.policy_flag
FROM fact_loan f
JOIN dim_region       r  ON f.region_id      = r.region_id
JOIN dim_loan_purpose p  ON f.purpose_id     = p.purpose_id
JOIN dim_employment   e  ON f.employment_id  = e.employment_id
JOIN dim_education    ed ON f.education_id   = ed.education_id
JOIN dim_credit_band  cb ON f.credit_band_id = cb.credit_band_id
JOIN dim_age_group    ag ON f.age_group_id   = ag.age_group_id
JOIN dim_income_band  ib ON f.income_band_id = ib.income_band_id
JOIN dim_default_risk dr ON f.risk_id        = dr.risk_id
JOIN dim_policy_flag  pf ON f.policy_flag_id = pf.policy_flag_id;
