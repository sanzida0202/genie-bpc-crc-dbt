WITH profile AS (
    SELECT *
    FROM {{ ref('crc_patient_profile') }}
),

steps AS (
    SELECT 0 AS step_order, 'All patients in CRC v2.0-public' AS step_label, FALSE AS is_substep,
        COUNT(*) AS patients
    FROM profile

    UNION ALL
    SELECT 1, 'Has an index CRC diagnosis', FALSE,
        COUNT(*)
    FROM profile
    WHERE met_type IS NOT NULL

    UNION ALL
    SELECT 2, 'Metastatic (de novo stage IV or recurrent)', FALSE,
        COUNT(*)
    FROM profile
    WHERE is_metastatic = 'Y'

    UNION ALL
    SELECT 2.1, 'of which de novo stage IV', TRUE,
        COUNT(*)
    FROM profile
    WHERE met_type = 'de_novo'

    UNION ALL
    SELECT 2.2, 'of which recurrent after stage I-III', TRUE,
        COUNT(*)
    FROM profile
    WHERE met_type = 'recurrent'

    UNION ALL
    SELECT 3, 'At least one regimen on or after the metastatic date', FALSE,
        COUNT(*)
    FROM profile
    WHERE is_metastatic = 'Y'
        AND l1_start_day IS NOT NULL

    UNION ALL
    SELECT 4, 'At least one NGS report linked to the index cancer', FALSE,
        COUNT(*)
    FROM profile
    WHERE is_metastatic = 'Y'
        AND l1_start_day IS NOT NULL
        AND n_ngs_samples > 0

    UNION ALL
    SELECT 5, 'First-line agents known (final cohort)', FALSE,
        COUNT(*)
    FROM profile
    WHERE is_metastatic = 'Y'
        AND l1_start_day IS NOT NULL
        AND n_ngs_samples > 0
        AND l1_fully_masked = 0
),

with_drops AS (
    SELECT
        *,
        CASE
            WHEN is_substep THEN NULL
            ELSE LAG(patients) OVER (PARTITION BY is_substep ORDER BY step_order) - patients
        END AS dropped_at_step
    FROM steps
)

SELECT
    step_order,
    step_label,
    is_substep,
    patients,
    dropped_at_step,
    CASE
        WHEN patients > 0 AND patients < {{ var('min_cell_size') }}
            THEN '<{{ var("min_cell_size") }}'
        ELSE CAST(patients AS VARCHAR)
    END AS patients_shareable
FROM with_drops
ORDER BY step_order
