-- Run after importing the CSV.
CREATE OR REPLACE VIEW v_remitter AS
SELECT
    to_date(month, 'YYYY-MM')              AS month,
    bank,
    bank_raw,
    total_volume_mn,
    approved_pct,
    bd_pct,
    td_pct,
    -- June's reversal figures repeat March's in NPCI's files, so they are left out
    CASE WHEN month <> '2026-06' THEN NULLIF(reversal_count_mn, 0) END AS reversal_count_mn,
    CASE WHEN month <> '2026-06' AND reversal_count_mn > 0 THEN reversal_success_pct END AS reversal_success_pct,
    -- estimate: reversals not completed instantly (not money lost)
    CASE WHEN month <> '2026-06' THEN NULLIF(reversal_count_mn, 0) * (100 - reversal_success_pct) / 100 END AS non_instant_reversals_mn
FROM raw_remitter;

-- Validation: every row should say PASS.
SELECT check_name, CASE WHEN ok THEN 'PASS' ELSE 'FAIL' END AS result
FROM (
    SELECT '550 rows' AS check_name, count(*) = 550 AS ok FROM raw_remitter
    UNION ALL
    SELECT '11 months of 50 banks', count(*) = 11 AND min(n) = 50 AND max(n) = 50
    FROM (SELECT month, count(*) AS n FROM raw_remitter GROUP BY month) m
    UNION ALL
    SELECT 'no duplicate bank in a month', count(*) = count(DISTINCT (month, bank))
    FROM raw_remitter
    UNION ALL
    SELECT 'approved + BD + TD = 100',
           bool_and(COALESCE(abs(approved_pct + bd_pct + td_pct - 100) <= 0.1, false))
    FROM raw_remitter
    UNION ALL
    SELECT 'success % between 0 and 100', bool_and(reversal_success_pct BETWEEN 0 AND 100)
    FROM v_remitter
    UNION ALL
    SELECT 'total is 9.97 crore',
           round(sum(non_instant_reversals_mn) / 10, 2) = 9.97
    FROM v_remitter
) checks;
