SELECT
    CAST(record_id AS VARCHAR) AS record_id,
    institution,
    naaccr_sex_code AS sex,
    naaccr_race_code_primary AS race,
    naaccr_ethnicity_code AS ethnicity,
    CAST(birth_year AS INTEGER) AS birth_year
FROM {{ source('genie', 'pt_char') }}
