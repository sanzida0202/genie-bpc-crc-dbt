WITH patient_samples AS (
    SELECT
        record_id,
        COUNT(DISTINCT sample_id) AS n_ngs_samples,
        MIN(report_day) AS first_seq_day
    FROM {{ ref('int_mcrc__ngs_samples') }}
    GROUP BY record_id
),

nonsilent_variants AS (
    SELECT
        s.record_id,
        m.gene,
        m.protein_change
    FROM {{ ref('int_mcrc__ngs_samples') }} AS s
    INNER JOIN {{ ref('stg_genie__mutations') }} AS m
        ON s.sample_id = m.sample_id
    WHERE m.variant_classification NOT IN (
        'Silent', 'Intron', '3''UTR', '5''UTR', '3''Flank', '5''Flank', 'IGR', 'RNA'
    )
),

flags AS (
    SELECT
        record_id,
        MAX(CASE WHEN gene = 'KRAS' THEN 1 ELSE 0 END) AS kras_any_nonsilent,
        MAX(
            CASE
                WHEN gene = 'KRAS'
                    AND regexp_matches(protein_change, '^p\.[A-Z](12|13|61|117|146)[A-Z]')
                    THEN 1
                ELSE 0
            END
        ) AS kras_hotspot,
        MAX(CASE WHEN gene = 'BRAF' AND protein_change = 'p.V600E' THEN 1 ELSE 0 END) AS braf_v600e
    FROM nonsilent_variants
    GROUP BY record_id
)

SELECT
    ps.record_id,
    ps.n_ngs_samples,
    ps.first_seq_day,
    COALESCE(f.kras_any_nonsilent, 0) AS kras_any_nonsilent,
    COALESCE(f.kras_hotspot, 0) AS kras_hotspot,
    COALESCE(f.braf_v600e, 0) AS braf_v600e
FROM patient_samples AS ps
LEFT JOIN flags AS f
    ON ps.record_id = f.record_id
