WITH final_step AS (
    SELECT patients
    FROM {{ ref('mcrc_funnel') }}
    WHERE step_order = 5
),

cohort AS (
    SELECT COUNT(*) AS patients
    FROM {{ ref('mcrc_cohort') }}
)

SELECT
    f.patients AS funnel_final_count,
    c.patients AS cohort_count
FROM final_step AS f
CROSS JOIN cohort AS c
WHERE f.patients <> c.patients
