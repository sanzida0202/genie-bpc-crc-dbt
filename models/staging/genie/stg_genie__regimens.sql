SELECT
    CAST(record_id AS VARCHAR) AS record_id,
    CAST(ca_seq AS INTEGER) AS ca_seq,
    CAST(regimen_number AS INTEGER) AS regimen_number,
    regimen_drugs,
    CAST(dx_reg_start_int AS DOUBLE) AS regimen_start_day
FROM {{ source('genie', 'ca_drugs') }}
