SELECT *
FROM {{ ref('crc_patient_profile') }}
WHERE is_metastatic = 'Y'
    AND l1_start_day IS NOT NULL
    AND n_ngs_samples > 0
    AND l1_fully_masked = 0
