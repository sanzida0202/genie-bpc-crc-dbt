SELECT
    record_id,
    CASE
        WHEN MAX(CASE WHEN msi_result ILIKE '%high%' OR msi_result ILIKE 'MSI-H%' THEN 1 ELSE 0 END) = 1
            THEN 'MSI-H'
        WHEN MAX(CASE WHEN msi_result ILIKE '%stable%' OR msi_result ILIKE '%low%' OR msi_result ILIKE 'MSS%' THEN 1 ELSE 0 END) = 1
            THEN 'MSS/MSI-L'
        ELSE 'unknown'
    END AS msi_status,
    CASE
        WHEN MAX(CASE WHEN mmr_result ILIKE '%deficient%' OR mmr_result ILIKE '%loss%' THEN 1 ELSE 0 END) = 1
            THEN 'dMMR'
        WHEN MAX(CASE WHEN mmr_result ILIKE '%proficient%' OR mmr_result ILIKE '%intact%' OR mmr_result ILIKE '%retained%' THEN 1 ELSE 0 END) = 1
            THEN 'pMMR'
        ELSE 'unknown'
    END AS mmr_status
FROM {{ ref('stg_genie__pathology_reports') }}
GROUP BY record_id
