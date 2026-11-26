SELECT
    CAST(record_id AS VARCHAR) AS record_id,
    image_ca,
    image_overall,
    CAST(dx_scan_days AS DOUBLE) AS scan_day
FROM {{ source('genie', 'prissmm_imaging') }}
