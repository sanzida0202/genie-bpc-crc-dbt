SELECT
    CAST(Tumor_Sample_Barcode AS VARCHAR) AS sample_id,
    Hugo_Symbol AS gene,
    HGVSp_Short AS protein_change,
    Variant_Classification AS variant_classification
FROM {{ source('genie', 'mutations_extended') }}
