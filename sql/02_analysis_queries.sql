-- Loan Approval Analysis: queries (MySQL 8.0+)
-- Run 01_star_schema.sql first.

USE loan_approval;

-- 1. Row count check
SELECT (SELECT COUNT(*) FROM loans_raw) AS source_rows,
       (SELECT COUNT(*) FROM fact_loan) AS fact_rows,
       (SELECT COUNT(*) FROM vw_loan_full) AS view_rows;

-- 2. Total applications, approvals and approval rate
SELECT COUNT(*)                                  AS applications,
       SUM(is_approved)                          AS approved,
       COUNT(*) - SUM(is_approved)               AS rejected,
       ROUND(100.0 * AVG(is_approved), 1)        AS approval_rate_pct
FROM fact_loan;

-- 3. Filtering with WHERE: unemployed applicants with a credit score above 700
SELECT COUNT(*) AS applicants,
       SUM(is_approved) AS approved
FROM vw_loan_full
WHERE employment_status = 'Unemployed' AND Credit_Score > 700;

-- 4. Approval rate by default risk
SELECT default_risk,
       COUNT(*) AS applications,
       ROUND(100.0 * AVG(is_approved), 1) AS approval_rate_pct
FROM vw_loan_full
GROUP BY default_risk
ORDER BY MIN(risk_id);

-- 5. HAVING: loan purposes with an approval rate below 56%
SELECT loan_purpose,
       COUNT(*) AS applications,
       ROUND(100.0 * AVG(is_approved), 1) AS approval_rate_pct
FROM vw_loan_full
GROUP BY loan_purpose
HAVING AVG(is_approved) < 0.56
ORDER BY approval_rate_pct;

-- 6. CASE: approval rate and average interest rate by loan size
SELECT CASE WHEN Loan_Amount < 50000  THEN '1. Small (<50K)'
            WHEN Loan_Amount < 150000 THEN '2. Medium (50K-150K)'
            ELSE                           '3. Large (150K+)' END AS loan_size,
       COUNT(*) AS applications,
       ROUND(100.0 * AVG(is_approved), 1) AS approval_rate_pct,
       ROUND(AVG(Interest_Rate), 2) AS avg_interest_rate
FROM fact_loan
GROUP BY loan_size
ORDER BY loan_size;

-- 7. Applications and approval rate by region and employment status (joins to two dimensions)
SELECT r.region,
       e.employment_status,
       COUNT(*) AS applications,
       ROUND(100.0 * AVG(f.is_approved), 1) AS approval_rate_pct
FROM fact_loan f
JOIN dim_region     r ON f.region_id     = r.region_id
JOIN dim_employment e ON f.employment_id = e.employment_id
GROUP BY r.region, e.employment_status
ORDER BY r.region, approval_rate_pct DESC
LIMIT 12;

-- 8. Approval rate by credit band, in the correct order (using the sort column of the dimension)
SELECT cb.credit_band,
       COUNT(*) AS applications,
       ROUND(100.0 * AVG(f.is_approved), 1) AS approval_rate_pct
FROM fact_loan f
JOIN dim_credit_band cb ON f.credit_band_id = cb.credit_band_id
GROUP BY cb.credit_band, cb.sort_order
ORDER BY cb.sort_order;

-- 9. Rejected applicants whose credit score is above the overall average (subquery)
SELECT COUNT(*) AS rejected_above_avg_score
FROM fact_loan
WHERE is_approved = 0
  AND Credit_Score > (SELECT AVG(Credit_Score) FROM fact_loan);

-- 10. Gender comparison inside each risk level (CTE)
WITH rates AS (
    SELECT default_risk, Gender,
           COUNT(*) AS applications,
           ROUND(100.0 * AVG(is_approved), 1) AS approval_rate_pct
    FROM vw_loan_full
    GROUP BY default_risk, Gender
)
SELECT * FROM rates
ORDER BY CASE default_risk WHEN 'Low' THEN 1 WHEN 'Medium' THEN 2 ELSE 3 END, Gender;

-- 11. Rank loan purposes by approval rate (RANK)
SELECT loan_purpose,
       COUNT(*) AS applications,
       ROUND(100.0 * AVG(is_approved), 1) AS approval_rate_pct,
       RANK() OVER (ORDER BY AVG(is_approved) DESC) AS rank_by_approval
FROM vw_loan_full
GROUP BY loan_purpose
ORDER BY rank_by_approval;

-- 12. Rank employment groups within each risk level (RANK with PARTITION BY)
WITH rates AS (
    SELECT default_risk, employment_status,
           COUNT(*) AS applications,
           ROUND(100.0 * AVG(is_approved), 1) AS approval_rate_pct
    FROM vw_loan_full
    GROUP BY default_risk, employment_status
)
SELECT default_risk, employment_status, applications, approval_rate_pct,
       RANK() OVER (PARTITION BY default_risk ORDER BY approval_rate_pct DESC) AS rank_in_risk
FROM rates
ORDER BY CASE default_risk WHEN 'Low' THEN 1 WHEN 'Medium' THEN 2 ELSE 3 END, rank_in_risk;

-- 13. Approval rate by income quartile (NTILE)
WITH quartiles AS (
    SELECT is_approved,
           NTILE(4) OVER (ORDER BY Annual_Income) AS income_quartile
    FROM fact_loan
)
SELECT income_quartile,
       COUNT(*) AS applications,
       ROUND(100.0 * AVG(is_approved), 1) AS approval_rate_pct
FROM quartiles
GROUP BY income_quartile
ORDER BY income_quartile;

-- 14. Each region's approval rate compared with the overall rate (window over the whole result)
SELECT region,
       ROUND(100.0 * AVG(is_approved), 1) AS approval_rate_pct,
       ROUND(100.0 * AVG(is_approved) - 100.0 * SUM(SUM(is_approved)) OVER () / SUM(COUNT(*)) OVER (), 1) AS diff_vs_overall_pts
FROM vw_loan_full
GROUP BY region
ORDER BY approval_rate_pct DESC;

-- 15. Share of applications by policy flag
SELECT policy_flag,
       COUNT(*) AS applications,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM fact_loan), 2) AS pct_of_total
FROM vw_loan_full
GROUP BY policy_flag
ORDER BY applications DESC;

-- 16. Ten largest High-risk approvals
SELECT Application_ID, Age, employment_status, Credit_Score, Risk_Score,
       default_risk, Loan_Amount, Approved_Amount, policy_flag
FROM vw_loan_full
WHERE policy_flag = 'High risk approved'
ORDER BY Approved_Amount DESC
LIMIT 10;
