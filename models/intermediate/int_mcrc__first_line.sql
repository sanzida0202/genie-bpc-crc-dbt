SELECT
    record_id,
    regimen_number AS l1_regimen_number,
    regimen_drugs AS l1_drugs,
    regimen_start_day AS l1_start_day,
    next_regimen_start_day AS l2_start_day,
    CASE
        WHEN TRIM(regexp_replace(regimen_drugs, 'Investigational Drug|,|\s', '', 'g')) = '' THEN 1
        ELSE 0
    END AS l1_fully_masked
FROM {{ ref('int_mcrc__regimens_after_metastasis') }}
WHERE regimen_order_after_met = 1
