SELECT
    p.record_id,
    p.sample_id,
    p.report_day,
    p.assay_id
FROM {{ ref('stg_genie__panel_tests') }} AS p
INNER JOIN {{ ref('int_mcrc__index_cancer') }} AS i
    ON p.record_id = i.record_id
    AND p.ca_seq = i.ca_seq
