SELECT
    CAST(record_id AS VARCHAR) AS record_id,
    CAST(ca_seq AS INTEGER) AS ca_seq,
    CAST(age_dx AS DOUBLE) AS age_at_dx,
    stage_dx AS stage_at_dx,
    CAST(dmets_stage_i_iii AS INTEGER) AS dmets_stage_i_iii,
    CAST(dx_to_dmets_days AS DOUBLE) AS dx_to_dmets_days,
    crc_type,
    ca_d_site AS primary_site_code
FROM {{ source('genie', 'ca_dx_index') }}
