SELECT
    p.record_id,
    p.institution,
    p.sex,
    p.race,
    p.ethnicity,
    i.age_at_dx,
    i.stage_at_dx,
    CASE
        WHEN i.record_id IS NULL THEN NULL
        WHEN i.met_type IN ('de_novo', 'recurrent') THEN 'Y'
        ELSE 'N'
    END AS is_metastatic,
    i.met_type,
    i.met_day,
    COALESCE(i.sidedness, 'unknown') AS sidedness,
    COALESCE(b.msi_status, 'unknown') AS msi_status,
    COALESCE(b.mmr_status, 'unknown') AS mmr_status,
    COALESCE(mf.n_ngs_samples, 0) AS n_ngs_samples,
    mf.first_seq_day,
    CASE
        WHEN mf.record_id IS NULL THEN 'not_tested'
        WHEN mf.kras_hotspot = 1 THEN 'Y'
        ELSE 'N'
    END AS kras_hotspot,
    CASE
        WHEN mf.record_id IS NULL THEN 'not_tested'
        WHEN mf.braf_v600e = 1 THEN 'Y'
        ELSE 'N'
    END AS braf_v600e,
    fl.l1_drugs,
    fl.l1_start_day,
    fl.l1_fully_masked,
    CASE
        WHEN fl.record_id IS NULL THEN NULL
        ELSE COALESCE(r.l1_best_response, 'not_assessed')
    END AS l1_best_response
FROM {{ ref('stg_genie__patients') }} AS p
LEFT JOIN {{ ref('int_mcrc__index_cancer') }} AS i
    ON p.record_id = i.record_id
LEFT JOIN {{ ref('int_mcrc__pathology_biomarkers') }} AS b
    ON p.record_id = b.record_id
LEFT JOIN {{ ref('int_mcrc__mutation_flags') }} AS mf
    ON p.record_id = mf.record_id
LEFT JOIN {{ ref('int_mcrc__first_line') }} AS fl
    ON p.record_id = fl.record_id
LEFT JOIN {{ ref('int_mcrc__first_line_response') }} AS r
    ON p.record_id = r.record_id
