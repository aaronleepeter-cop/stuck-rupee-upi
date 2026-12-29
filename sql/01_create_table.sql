-- Stuck Rupee: raw table. Run first, then import the CSV into it.
CREATE TABLE raw_remitter (
    month                      text,
    bank                       text,
    bank_raw                   text,
    total_volume_mn            numeric,
    approved_pct               numeric,
    bd_pct                     numeric,
    td_pct                     numeric,
    reversal_count_mn          numeric,
    reversal_success_pct       numeric,
    unsuccessful_reversals_mn  numeric
);
