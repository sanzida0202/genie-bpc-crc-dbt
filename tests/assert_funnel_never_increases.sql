WITH main_steps AS (
    SELECT
        step_order,
        patients,
        LAG(patients) OVER (ORDER BY step_order) AS previous_patients
    FROM {{ ref('mcrc_funnel') }}
    WHERE NOT is_substep
)

SELECT *
FROM main_steps
WHERE patients > previous_patients
