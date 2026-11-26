SELECT
    CAST(record_id AS VARCHAR) AS record_id,
    msi_result,
    mmr_result
FROM {{ source('genie', 'prissmm_pathology') }}
