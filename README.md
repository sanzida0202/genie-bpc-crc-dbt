# Metastatic Colorectal Cancer Cohort: GENIE BPC × dbt

[![dbt build (fake data)](https://github.com/sanzida0202/genie-bpc-crc-dbt/actions/workflows/dbt-ci.yml/badge.svg)](https://github.com/sanzida0202/genie-bpc-crc-dbt/actions/workflows/dbt-ci.yml)

A layered **dbt + DuckDB** project that turns the public AACR Project GENIE Biopharma Collaborative (BPC) colorectal cancer release (**CRC v2.0-public: 1,485 patients from DFCI, MSK and VICC**) into an analysis-ready, one-row-per-patient cohort and an attrition funnel, with data-quality tests on every build.

> **Feasibility question:** How many patients with metastatic colorectal cancer started first-line therapy with tumor sequencing available, and what do their demographics, MSI/MMR status, tumor sidedness, KRAS and BRAF V600E status, first-line agents and real-world response look like?

**Status:** core pipeline built and validated on the real release; the next round of rule changes is listed in the [roadmap](#roadmap).

---

## At a glance

| | |
|---|---|
| **Data** | AACR GENIE BPC CRC v2.0-public (7 source files: patient, cancer, regimen, pathology, imaging, panel test, mutations) |
| **Stack** | dbt-core, DuckDB, SQL, Python (fake-data generator, column checks), GitHub Actions |
| **Models** | 7 staging → 7 intermediate → 3 marts, plus 1 seed |
| **Tests** | 52 data tests (generic + custom) on every build |
| **Output** | `mcrc_cohort` (final cohort), `crc_patient_profile` (all patients, every field), `mcrc_funnel` (attrition, small cells suppressed) |
| **Validation** | Metastatic-at-diagnosis count reconciled with AACR's published release summary ([details](docs/validation.md)) |

---

## Results (real data, aggregate only)

Attrition funnel from the first real build. Counts under 11 are shown as `<11`.

| Step | Rule | Patients | Dropped |
|---|---|---:|---:|
| 0 | All patients, CRC v2.0-public | 1,485 | — |
| 1 | Index CRC diagnosis | 1,485 | 0 |
| 2 | Metastatic (de novo stage IV or recurrent after stage I–III) | 1,282 | 203 |
| 2a | of which de novo stage IV | 701 | — |
| 2b | of which recurrent | 581 | — |
| 3 | ≥ 1 regimen on or after the metastatic date | 1,150 | 132 |
| 4 | ≥ 1 NGS report linked to the index cancer | 1,150 | 0 |
| 5 | First-line agents known (not fully masked) = **final cohort** | **1,144** | <11 |

**Reconciliation with AACR:** the build counts **701 patients** with stage IV at diagnosis. AACR's release summary reports **704**. A diagnostic query ([`analyses/check_701_vs_704.sql`](analyses/check_701_vs_704.sql)) tested five possible explanations. AACR's figure matches the number of stage IV **diagnoses** (cancer rows), not patients: a small number (<11) of patients have more than one stage IV index cancer. The cohort keeps the patient-level count. See [docs/validation.md](docs/validation.md).

---

## Architecture

```mermaid
flowchart LR
    subgraph RAW["Raw files (Synapse, local only)"]
        direction TB
        r1[pt_char]
        r2[ca_dx_index]
        r3[ca_drugs]
        r4[prissmm_pathology]
        r5[prissmm_imaging]
        r6[cpt]
        r7[mutations_extended]
    end

    subgraph STG["Staging: clean and rename"]
        direction TB
        s1[stg_genie__patients]
        s2[stg_genie__cancer_diagnoses]
        s3[stg_genie__regimens]
        s4[stg_genie__pathology_reports]
        s5[stg_genie__imaging_reports]
        s6[stg_genie__panel_tests]
        s7[stg_genie__mutations]
    end

    subgraph INT["Intermediate: one clinical rule per model"]
        direction TB
        i1[int_mcrc__index_cancer]
        i2[int_mcrc__pathology_biomarkers]
        i3[int_mcrc__ngs_samples]
        i4[int_mcrc__mutation_flags]
        i5[int_mcrc__regimens_after_metastasis]
        i6[int_mcrc__first_line]
        i7[int_mcrc__first_line_response]
    end

    subgraph MART["Marts: what people use"]
        direction TB
        m1[crc_patient_profile]
        m2[mcrc_cohort]
        m3[mcrc_funnel]
    end

    seed[(seed: crc_sidedness_map)]

    r1 --> s1; r2 --> s2; r3 --> s3; r4 --> s4; r5 --> s5; r6 --> s6; r7 --> s7
    s2 --> i1; seed --> i1
    s4 --> i2
    s6 --> i3; i1 --> i3
    s7 --> i4; i3 --> i4
    s3 --> i5; i1 --> i5
    i5 --> i6
    i6 --> i7; s5 --> i7
    s1 --> m1; i1 --> m1; i2 --> m1; i4 --> m1; i6 --> m1; i7 --> m1
    m1 --> m2; m1 --> m3
```

| Layer | Job | Materialized as |
|---|---|---|
| **Staging** | One model per source file: rename columns, fix types. No joins, no business logic. | views |
| **Intermediate** | One clinical decision per model (index cancer, metastatic type, biomarkers, mutation flags, first line, best response), each reduced to **one row per patient** before any final join. | views |
| **Marts** | Join the patient-level pieces into the profile, the final cohort and the funnel. | tables |

Reducing every intermediate model to one row per patient *before* the mart join is what prevents fan-out (for example, regimens × scans multiplying rows).

---

## Key clinical definitions

| Concept | Rule in code |
|---|---|
| **Index cancer** | First index CRC diagnosis per patient (lowest `ca_seq`) |
| **Metastatic** | `de_novo` = stage IV at diagnosis; `recurrent` = distant metastasis after stage I–III |
| **Metastatic date** | Day 0 for de novo; `dx_to_dmets_days` for recurrent |
| **First line** | First regimen for the index cancer starting on or after the metastatic date (regimen order, not adjudicated line of therapy) |
| **KRAS hotspot** | Non-silent KRAS variant at codons 12, 13, 61, 117 or 146 |
| **BRAF V600E** | `p.V600E` in any sequenced sample linked to the index cancer |
| **MSI / MMR** | MSI-H or dMMR if any pathology report says so |
| **Best response** | Best real-world imaging assessment after first-line start, up to second-line start (not RECIST) |
| **Not tested ≠ negative** | Patients without sequencing are `not_tested`, never `N` |

Every rule, with the alternatives considered and why each was chosen, is in [docs/decisions.md](docs/decisions.md). The full cohort definition is in [docs/cohort_definition.md](docs/cohort_definition.md).

---

## Data quality

52 tests run with every `dbt build`:

- **Grain:** `unique` + `not_null` on `record_id` in every patient-level model.
- **Valid values:** `accepted_values` on sidedness, MSI, MMR, KRAS, BRAF and response.
- **Integrity:** `relationships` from cohort to patient table, and mutations to samples (warn).
- **Custom tests:**
  - `assert_funnel_never_increases`: each funnel step ≤ the one before.
  - `assert_first_line_after_metastasis`: first line never starts before metastasis.
  - `assert_cohort_matches_funnel`: final funnel count = cohort row count.
  - `unique_combination`: generic test for composite keys.

On the real release: 69 of 70 checks pass. The one expected warning is the mutations → samples relationship.

---

## Run it yourself

No GENIE access needed: the project ships with a synthetic-data generator, and CI runs the full build on it.

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt

# fake data (300 synthetic patients, FAKE-#### IDs)
python3 scripts/make_fake_data.py data/fake
GENIE_DATA_DIR=data/fake dbt build --profiles-dir .

# lineage graph in the browser
dbt docs generate --profiles-dir . && dbt docs serve --profiles-dir .
```

<details>
<summary><b>With the real data</b> (requires Synapse access and acceptance of the GENIE terms)</summary>

1. Download CRC v2.0-public from Synapse and save the files locally with these names:

   | Save as | Release file |
   |---|---|
   | `pt_char.csv` | patient_level_dataset |
   | `ca_dx_index.csv` | cancer_level_dataset_index |
   | `ca_drugs.csv` | regimen_cancer_level_dataset |
   | `prissmm_pathology.csv` | pathology_report_level_dataset |
   | `prissmm_imaging.csv` | imaging_level_dataset |
   | `cpt.csv` | cancer_panel_test_level_dataset |
   | `mutations_extended.txt` | data_mutations_extended |

2. Point dbt at the folder, check the columns and build:

   ```bash
   export GENIE_DATA_DIR=/path/to/your/raw/files
   python3 scripts/check_columns.py
   dbt build --profiles-dir .
   ```

</details>

---

## Repository layout

```
├── models/
│   ├── staging/genie/     # 7 stg_ models + sources.yml (file locations via GENIE_DATA_DIR)
│   ├── intermediate/      # 7 int_mcrc__ models: one clinical rule each
│   └── marts/             # crc_patient_profile, mcrc_cohort, mcrc_funnel
├── seeds/                 # crc_sidedness_map.csv: harmonization lookup
├── tests/                 # custom singular tests + generic/unique_combination
├── analyses/              # investigation queries (not built), e.g. AACR reconciliation
├── scripts/               # make_fake_data.py, check_columns.py
├── docs/                  # cohort definition, decision log, validation
└── .github/workflows/     # CI: dbt build on fake data for every push
```

---

## Roadmap

Settled in the cohort spec, not yet in code:

- [ ] Add KRAS codon **59** to the hotspot rule
- [ ] Rectum as its **own sidedness group** (currently grouped with left)
- [ ] Best response only from scans **≥ 6 weeks** after first-line start
- [ ] Combined **MSI/MMR** status column alongside the separate ones
- [ ] Suppress **dropped** counts under 11 in the shareable funnel
- [ ] Completeness table (% known per field) and biology checks (KRAS ≈ 40%, BRAF V600E < 10%, BRAF/MSI-H enrichment in right-sided tumors)
- [ ] Overall survival from first line with **delayed-entry (left-truncation)** adjustment

---

## Data use and privacy

- Raw and row-level GENIE data never leave my machine. `data/` and `*.duckdb` are git-ignored, and CI runs on synthetic data only.
- Only aggregate results are published, and counts under 11 are suppressed (`min_cell_size` var).
- No employer data, internal documents, schemas or table names are used anywhere in this project.
- Data source: [AACR Project GENIE](https://www.aacr.org/professionals/research/aacr-project-genie/), BPC CRC v2.0-public, via Synapse. Use is subject to the GENIE terms of access.

## Known limitations

- **Delayed entry:** patients enter GENIE only once sequenced, so naive survival from diagnosis or first line is biased upward.
- **Selection:** three academic centers, patients sequenced 2015–2018. Results describe these centers, not all mCRC.
- **Masked investigational drugs:** regimens with only masked agents are excluded and counted in the funnel.
- **Response is real-world, not RECIST:** from radiology report impressions, with variable scan timing.
- **MSI/MMR from pathology reports:** missing when not tested or not documented.

---

## Acknowledgment

The author would like to acknowledge the American Association for Cancer Research and its financial and material support in the development of the AACR Project GENIE registry, as well as members of the consortium for their commitment to data sharing. Interpretations are the responsibility of study authors.

Data: AACR Project GENIE Biopharma Collaborative (BPC), CRC v2.0-public, accessed via [Synapse](https://www.synapse.org/genie) under the GENIE terms of access.

> AACR Project GENIE Consortium. AACR Project GENIE: Powering Precision Medicine through an International Consortium. *Cancer Discovery*. 2017;7(8):818–831.

---

*Built by [Sanzida Haque](https://github.com/sanzida0202): histotechnologist moving into clinical data and feasibility analytics.*
