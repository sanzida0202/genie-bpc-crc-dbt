# Validation

Three layers of checking: **structural tests** that fail the build, **external reconciliation** against published numbers, and **plausibility checks** that compare results with known biology.

## 1. Structural tests (every build)

| Check | How | Catches |
|---|---|---|
| One row per patient | `unique` + `not_null` on `record_id` | Fan-out from many-to-many joins |
| Allowed values only | `accepted_values` | Unmapped categories, typos, new codes in a release |
| Referential integrity | `relationships` (cohort → patients; mutations → samples, warn) | Orphan rows, broken keys |
| Date order | `assert_first_line_after_metastasis` | First line assigned before metastasis |
| Funnel logic | `assert_funnel_never_increases` | A filter that adds patients |
| Totals agree | `assert_cohort_matches_funnel` | Cohort and funnel drifting apart |

Real release: 69 of 70 checks pass. The expected warning: a few mutation rows reference samples not in the panel-test file.

## 2. External reconciliation: 701 vs. 704

**The gap.** The build counts **701** patients with stage IV at diagnosis. AACR's CRC 2.0-public release summary reports **704** with distant metastases at diagnosis.

**Approach.** Instead of accepting "close enough," list every plausible reason the definitions could differ, and test them all in one query: [`analyses/check_701_vs_704.sql`](../analyses/check_701_vs_704.sql).

| Hypothesis | Alternative count | Result |
|---|---|---|
| A. Current rule (first index cancer, exact `Stage IV`, patients) | 701 | baseline |
| B. Stage IV on *any* index cancer, not just the first | 701 | ruled out |
| **C. Count stage IV diagnoses (rows), not patients** | **704** | **matches AACR** |
| D. Looser text match (`ILIKE '%IV%'`) | 701 | ruled out: stage labels are clean |
| E. Add mets found on the day of diagnosis | 701 | ruled out |
| F. Add mets found within 30 days of diagnosis | 808 | different definition (see below) |

A stage-label profile also showed five clean values (Stage I, II, III, IV, I–III NOS) whose patient counts sum to 1,485, the full release.

**Conclusion.** AACR's 704 counts stage IV **diagnoses**. A small number (<11) of patients have more than one stage IV index cancer. The cohort is patient-level by design, so 701 is kept and the difference is documented.

**Side finding.** 107 additional patients were staged I–III but had distant metastases recorded within 30 days of diagnosis. Whether they count as "metastatic at diagnosis" is a definition question for the requester, so it is logged as open in [decisions.md](decisions.md) rather than changed silently.

**Run it:**

```bash
dbt show --select check_701_vs_704 --profiles-dir .
```

## 3. Plausibility checks (planned)

| Check | Expectation | If it fails |
|---|---|---|
| KRAS prevalence | Roughly 40% of sequenced patients | Suspect codon regex or sample linking |
| BRAF V600E prevalence | Under about 10% | Suspect a matching error |
| KRAS and BRAF V600E overlap | Close to mutually exclusive | List and review overlaps |
| BRAF V600E and MSI-H by side | Enriched in right-sided tumors | Suspect sidedness mapping before believing the biology |
| MSI vs. MMR agreement | High concordance where both exist | Review discordant patients |
| Sidedness vs. ICD-O-3 site | `crc_type` agrees with `ca_d_site` codes | Report disagreement rate |
| Panel coverage | Every assay covers KRAS and BRAF V600 | Don't call "no variant" wild type |
