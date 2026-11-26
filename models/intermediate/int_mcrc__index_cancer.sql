WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY record_id ORDER BY ca_seq) AS cancer_order
    FROM {{ ref('stg_genie__cancer_diagnoses') }}
)

SELECT
    r.record_id,
    r.ca_seq,
    r.age_at_dx,
    r.stage_at_dx,
    r.crc_type,
    r.primary_site_code,
    CASE
        WHEN r.stage_at_dx = 'Stage IV' THEN 'de_novo'
        WHEN r.dmets_stage_i_iii = 1 THEN 'recurrent'
        ELSE 'not_metastatic'
    END AS met_type,
    CASE
        WHEN r.stage_at_dx = 'Stage IV' THEN 0
        WHEN r.dmets_stage_i_iii = 1 THEN r.dx_to_dmets_days
    END AS met_day,
    COALESCE(m.sidedness, 'unknown') AS sidedness
FROM ranked AS r
LEFT JOIN {{ ref('crc_sidedness_map') }} AS m
    ON r.crc_type = m.crc_type
WHERE r.cancer_order = 1
