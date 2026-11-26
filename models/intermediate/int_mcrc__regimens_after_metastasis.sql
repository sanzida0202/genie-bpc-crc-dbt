SELECT
    r.record_id,
    r.regimen_number,
    r.regimen_drugs,
    r.regimen_start_day,
    ROW_NUMBER() OVER (
        PARTITION BY r.record_id
        ORDER BY r.regimen_start_day, r.regimen_number
    ) AS regimen_order_after_met,
    LEAD(r.regimen_start_day) OVER (
        PARTITION BY r.record_id
        ORDER BY r.regimen_start_day, r.regimen_number
    ) AS next_regimen_start_day
FROM {{ ref('stg_genie__regimens') }} AS r
INNER JOIN {{ ref('int_mcrc__index_cancer') }} AS i
    ON r.record_id = i.record_id
    AND r.ca_seq = i.ca_seq
WHERE i.met_day IS NOT NULL
    AND r.regimen_start_day >= i.met_day
