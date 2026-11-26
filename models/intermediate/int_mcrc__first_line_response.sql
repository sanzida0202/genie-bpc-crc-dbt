WITH scans_during_first_line AS (
    SELECT
        f.record_id,
        im.image_ca,
        im.image_overall
    FROM {{ ref('int_mcrc__first_line') }} AS f
    INNER JOIN {{ ref('stg_genie__imaging_reports') }} AS im
        ON f.record_id = im.record_id
    WHERE im.scan_day > f.l1_start_day
        AND (f.l2_start_day IS NULL OR im.scan_day <= f.l2_start_day)
),

ranked AS (
    SELECT
        record_id,
        CASE
            WHEN image_ca ILIKE 'No%' THEN 0
            WHEN image_overall ILIKE '%improv%' OR image_overall ILIKE '%respon%' THEN 1
            WHEN image_overall ILIKE '%stable%' THEN 2
            WHEN image_overall ILIKE '%mixed%' THEN 3
            WHEN image_overall ILIKE '%progress%' OR image_overall ILIKE '%worsen%' THEN 4
        END AS response_rank
    FROM scans_during_first_line
)

SELECT
    record_id,
    CASE MIN(response_rank)
        WHEN 0 THEN 'no_evidence_of_cancer'
        WHEN 1 THEN 'improving'
        WHEN 2 THEN 'stable'
        WHEN 3 THEN 'mixed'
        WHEN 4 THEN 'progressing'
        ELSE 'indeterminate'
    END AS l1_best_response,
    COUNT(*) AS n_scans_during_l1
FROM ranked
GROUP BY record_id
