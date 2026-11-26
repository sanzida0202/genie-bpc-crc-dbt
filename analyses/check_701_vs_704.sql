-- analyses/check_701_vs_704.sql
-- Purpose: try six ways of counting "metastatic at diagnosis"
-- and see which one lands on AACR's 704. Returns counts only (one row).

WITH dx AS (
    SELECT
        record_id,
        ca_seq,
        TRIM(stage_at_dx)                     AS stage,
        TRY_CAST(dx_to_dmets_days AS DOUBLE)  AS dmets_day,
        ROW_NUMBER() OVER (
            PARTITION BY record_id
            ORDER BY ca_seq
        )                                     AS cancer_order
    FROM {{ ref('stg_genie__cancer_diagnoses') }}
)

SELECT
    -- A. Our current rule: first index cancer, exactly 'Stage IV'
    COUNT(DISTINCT CASE WHEN cancer_order = 1 AND stage = 'Stage IV'
                        THEN record_id END)                       AS a_current_rule,

    -- B. Stage IV on ANY index cancer, not just the first
    COUNT(DISTINCT CASE WHEN stage = 'Stage IV'
                        THEN record_id END)                       AS b_any_cancer,

    -- C. Count cancers (rows) instead of patients
    COUNT(CASE WHEN stage = 'Stage IV' THEN 1 END)                AS c_cancer_rows,

    -- D. Looser text match: any stage label containing "IV"
    COUNT(DISTINCT CASE WHEN cancer_order = 1 AND stage ILIKE '%IV%'
                        THEN record_id END)                       AS d_loose_text,

    -- E. Current rule + distant mets found on diagnosis day (day 0)
    COUNT(DISTINCT CASE WHEN cancer_order = 1
                         AND (stage = 'Stage IV' OR dmets_day = 0)
                        THEN record_id END)                       AS e_plus_day0_mets,

    -- F. Current rule + distant mets found within 30 days of diagnosis
    COUNT(DISTINCT CASE WHEN cancer_order = 1
                         AND (stage = 'Stage IV' OR dmets_day BETWEEN 0 AND 30)
                        THEN record_id END)                       AS f_plus_30day_mets,

    -- Context: how many patients have 2+ index cancers
    COUNT(DISTINCT CASE WHEN cancer_order = 2
                        THEN record_id END)                       AS patients_2plus_cancers

FROM dx
