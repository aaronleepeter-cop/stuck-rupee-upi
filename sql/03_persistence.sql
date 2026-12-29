CREATE OR REPLACE VIEW v_bank_persistence AS
WITH ranked AS (
    SELECT *,
           rank() OVER (PARTITION BY month ORDER BY non_instant_reversals_mn DESC) AS count_rank
    FROM v_remitter
    WHERE reversal_count_mn IS NOT NULL
),
bank_summary AS (
    SELECT bank,
           count(*)                                              AS months,
           count(*) FILTER (WHERE count_rank <= 8)               AS months_worst_8,
           count(*) FILTER (WHERE reversal_success_pct < 80)     AS months_below_80,
           round(100 * sum(non_instant_reversals_mn) / sum(reversal_count_mn), 1) AS non_instant_pct,
           round(sum(non_instant_reversals_mn) * 10, 1)          AS non_instant_lakh
    FROM ranked
    GROUP BY bank
)
SELECT *,
       CASE
           WHEN months < 6 THEN 'Not enough data'
           WHEN months_below_80 * 2 > months THEN 'Investigate first'
           WHEN months_worst_8 * 2 > months THEN 'High volume, watch'
           WHEN months_below_80 >= 3 THEN 'Monitor'
           ELSE 'No persistent issue'
       END AS action_group
FROM bank_summary;

SELECT * FROM v_bank_persistence
ORDER BY action_group = 'Investigate first' DESC, non_instant_lakh DESC;
