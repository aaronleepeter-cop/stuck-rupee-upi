-- Stuck Rupee data-quality audit (PostgreSQL). Read-only: raw_remitter is never changed.
CREATE OR REPLACE TEMP VIEW findings AS
WITH long AS (
  SELECT r.month, r.bank, v.col, v.val
  FROM raw_remitter r
  CROSS JOIN LATERAL (VALUES
    ('total_volume_mn', total_volume_mn), ('approved_pct', approved_pct), ('bd_pct', bd_pct),
    ('td_pct', td_pct), ('reversal_count_mn', reversal_count_mn),
    ('reversal_success_pct', CASE WHEN reversal_count_mn > 0 THEN reversal_success_pct END)
  ) v(col, val)
),
med AS (
  SELECT bank, col, percentile_cont(0.5) WITHIN GROUP (ORDER BY val) AS m
  FROM long WHERE val IS NOT NULL GROUP BY bank, col
),
mad AS (
  SELECT l.bank, l.col, med.m, percentile_cont(0.5) WITHIN GROUP (ORDER BY abs(l.val - med.m)) AS d
  FROM long l JOIN med USING (bank, col) WHERE l.val IS NOT NULL GROUP BY l.bank, l.col, med.m
)
-- 1. March and June share reversal figures
SELECT 'confirmed error' AS class, j.month, j.bank, x.col, x.val AS actual_value,
       'identical to March' AS reason
FROM raw_remitter j
JOIN raw_remitter m ON m.bank = j.bank AND m.month = '2026-03'
CROSS JOIN LATERAL (VALUES
  ('reversal_count_mn', j.reversal_count_mn, m.reversal_count_mn),
  ('reversal_success_pct', j.reversal_success_pct, m.reversal_success_pct)) x(col, val, mar)
WHERE j.month = '2026-06' AND j.reversal_count_mn > 0 AND x.val = x.mar
UNION ALL
-- 2. No reversal count, or a zero count
SELECT 'edge case', month, bank, 'reversal_count_mn', reversal_count_mn,
       CASE WHEN reversal_count_mn IS NULL THEN 'NULL count (source shows "-"); success % is meaningless'
            ELSE 'zero count; success % is undefined' END
FROM raw_remitter WHERE reversal_count_mn IS NULL OR reversal_count_mn = 0
UNION ALL
-- 3. Exactly 0% or 100% success on a positive count
SELECT 'potential anomaly', month, bank, 'reversal_success_pct', reversal_success_pct,
       'exactly 0% or 100% on a positive count'
FROM raw_remitter WHERE reversal_count_mn > 0 AND reversal_success_pct IN (0, 100)
UNION ALL
-- 4. 100% approval
SELECT 'potential anomaly', month, bank, 'approved_pct', approved_pct,
       '100% approval, no declines reported'
FROM raw_remitter WHERE approved_pct = 100
UNION ALL
-- 5. Outliers against the bank's own history: modified z > 3.5 AND a material gap
SELECT 'potential anomaly', l.month, l.bank, l.col, l.val,
       'outlier; bank median ' || round(mad.m::numeric, 2)
FROM long l JOIN mad USING (bank, col)
WHERE mad.d > 0 AND 0.6745 * abs(l.val - mad.m) / mad.d > 3.5
  AND abs(l.val - mad.m) > CASE l.col
        WHEN 'total_volume_mn' THEN 0.3 * mad.m WHEN 'reversal_count_mn' THEN mad.m
        WHEN 'td_pct' THEN 2 WHEN 'reversal_success_pct' THEN 30 ELSE 8 END
UNION ALL
-- 6. Integrity rules (all expected to return nothing)
SELECT 'confirmed error', month, bank, 'approved+bd+td', approved_pct + bd_pct + td_pct, 'does not sum to 100'
FROM raw_remitter WHERE abs(approved_pct + bd_pct + td_pct - 100) > 0.011
UNION ALL
SELECT 'confirmed error', month, bank, 'unsuccessful_reversals_mn', unsuccessful_reversals_mn, 'does not match formula'
FROM raw_remitter
WHERE abs(unsuccessful_reversals_mn - reversal_count_mn * (1 - reversal_success_pct / 100)) > 0.000001
   OR (unsuccessful_reversals_mn IS NULL) <> (reversal_count_mn IS NULL)
UNION ALL
SELECT 'confirmed error', month, bank, 'range', NULL, 'negative value or percentage above 100'
FROM raw_remitter
WHERE least(total_volume_mn, approved_pct, bd_pct, td_pct, reversal_count_mn, reversal_success_pct) < 0
   OR greatest(approved_pct, bd_pct, td_pct, reversal_success_pct) > 100;

SELECT * FROM findings ORDER BY class, month, bank, col;

-- Coverage: every missing bank-month
SELECT b.bank, m.month AS missing_month
FROM (SELECT DISTINCT bank FROM raw_remitter) b
CROSS JOIN (SELECT DISTINCT month FROM raw_remitter) m
LEFT JOIN raw_remitter r ON r.bank = b.bank AND r.month = m.month
WHERE r.bank IS NULL ORDER BY 1, 2;

-- Name variants
SELECT bank, bank_raw, string_agg(month, ', ' ORDER BY month) AS months
FROM raw_remitter WHERE bank <> bank_raw GROUP BY bank, bank_raw ORDER BY 1, 2;
