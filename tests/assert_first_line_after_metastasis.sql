SELECT
    record_id,
    met_day,
    l1_start_day
FROM {{ ref('mcrc_cohort') }}
WHERE l1_start_day < met_day
