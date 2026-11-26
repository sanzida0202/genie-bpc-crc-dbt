SELECT
    CAST(record_id AS VARCHAR) AS record_id,
    CAST(ca_seq AS INTEGER) AS ca_seq,
    CAST(cpt_genie_sample_id AS VARCHAR) AS sample_id,
    CAST(dx_cpt_rep_days AS DOUBLE) AS report_day,
    cpt_seq_assay_id AS assay_id
FROM {{ source('genie', 'cpt') }}
