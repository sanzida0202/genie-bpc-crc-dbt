# Cohort definition: metastatic colorectal cancer, first line

A short version of the cohort specification this project implements. Rationale for each rule is in [decisions.md](decisions.md).

## Question

How many patients with metastatic colorectal cancer (mCRC) in GENIE BPC CRC v2.0-public have enough clinical, genomic and treatment data for a first-line study, and what does that group look like?

## Inclusion (each step is a funnel row)

1. Patient is in CRC v2.0-public.
2. Has an index CRC diagnosis.
3. Is metastatic: stage IV at diagnosis (**de novo**), or distant metastasis after a stage I–III diagnosis (**recurrent**).
4. Has at least one regimen for the index cancer starting **on or after** the metastatic date. The first such regimen is first line.
5. Has at least one NGS panel report linked to the index cancer.
6. First-line agents are known (not every drug masked as "Investigational Drug").

**Not exclusions:** missing MSI/MMR, sidedness, KRAS/BRAF or response keeps the patient in the cohort with an `unknown` / `not_tested` / `not_assessed` value. Completeness is reported separately, because a feasibility reader needs both the cohort size and how much of it is fully characterized.

## Index date

Start of first-line therapy for metastatic disease (`l1_start_day`, days from diagnosis).

## Output: `mcrc_cohort` (one row per patient)

| Group | Columns |
|---|---|
| Identity and demographics | `record_id`, `institution`, `sex`, `race`, `ethnicity`, `age_at_dx` |
| Disease | `stage_at_dx`, `is_metastatic`, `met_type`, `met_day`, `sidedness` |
| Biomarkers | `msi_status`, `mmr_status`, `kras_hotspot`, `braf_v600e`, `n_ngs_samples`, `first_seq_day` |
| First line | `l1_drugs`, `l1_start_day`, `l1_fully_masked`, `l1_best_response` |

## Source grains (why the joins are careful)

| Source | One row per | Join key |
|---|---|---|
| `pt_char` | patient | `record_id` |
| `ca_dx_index` | index cancer | `record_id` + `ca_seq` |
| `ca_drugs` | regimen × cancer | `record_id` + `ca_seq` |
| `prissmm_pathology` | pathology report | `record_id` (patient-level) |
| `prissmm_imaging` | scan report | `record_id` (patient-level) |
| `cpt` | panel test | `record_id` + `ca_seq` → `sample_id` |
| `mutations_extended` | variant × sample | `sample_id` |

Every intermediate model collapses to one row per patient before the mart join.

## Small-cell rule

Published counts under 11 are shown as `<11`.
