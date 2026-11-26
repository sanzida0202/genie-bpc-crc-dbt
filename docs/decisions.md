# Decision log

Every clinical or data rule in this project is recorded as **decision → choice → why**, with the alternative that was considered. When a rule changes, the old row stays and gets a new date, so the history is visible.

Status: ✅ in code · 🟡 settled in the spec, code change pending · ❓ open

## Cohort entry

| Decision | Choice | Why | Alternative considered | Status |
|---|---|---|---|---|
| Unit of analysis | One row per **patient** | Feasibility questions ask "how many patients," and a patient with two cancers must not count twice | One row per cancer diagnosis (what AACR's release summary counts) | ✅ |
| Which cancer is the index cancer | First index CRC diagnosis (lowest `ca_seq`) | Deterministic, and matches the BPC index-cancer design | Most advanced cancer per patient | ✅ |
| Who is metastatic | De novo stage IV **or** recurrent after stage I–III | Stage IV only would drop everyone who progressed later, about 45% of the metastatic group | Stage IV at diagnosis only | ✅ |
| Metastatic date | Day 0 for de novo; `dx_to_dmets_days` for recurrent | Puts both groups on the same clock for "first line after metastasis" | Use the first imaging date showing mets | ✅ |
| Mets found within days of a stage I–III diagnosis | Counted as **recurrent**, not de novo | Follows the recorded stage; reclassifying is a definition change for the requester | Treat mets within 30 days as metastatic at diagnosis (raises de novo from 701 to 808) | ❓ |

## Treatment

| Decision | Choice | Why | Alternative considered | Status |
|---|---|---|---|---|
| First line | First regimen on or after the metastatic date, ordered by start day then regimen number | Excludes adjuvant therapy given before metastasis | Clinically adjudicated line of therapy (not available in the public release) | ✅ |
| Fully masked regimens | Excluded from the final cohort, **counted** in the funnel | Unknown agents can't describe first-line therapy, but silent drops hide attrition | Keep them as "unknown regimen" | ✅ |

## Biomarkers

| Decision | Choice | Why | Alternative considered | Status |
|---|---|---|---|---|
| KRAS definition | Hotspots at codons 12, 13, 61, 117, 146 | Clinically actionable codons for anti-EGFR eligibility | Any non-silent KRAS variant | ✅ |
| Add codon 59 | Include 59 | Part of the RAS exon 3 codons tested in anti-EGFR eligibility | Leave it out | 🟡 |
| NRAS | Set aside for this version | Keep scope to KRAS first | Full RAS (KRAS + NRAS) | ❓ |
| Untested patients | `not_tested`, never `N` | No result is not a negative result | Treat missing as wild type | ✅ |
| Multiple NGS samples | A variant counts if found in any sample linked to the index cancer | Maximizes sensitivity for a feasibility count | One sample per patient | ❓ |
| MSI / MMR | MSI-H or dMMR if any report says so | A single positive report is clinically meaningful | Most recent report only | ✅ |
| Combined MSI/MMR column | Add `msi_mmr_combined` alongside separate columns | Requesters often ask for "MSI-H/dMMR" as one group | Separate columns only | 🟡 |

## Tumor location

| Decision | Choice | Why | Alternative considered | Status |
|---|---|---|---|---|
| Sidedness mapping | Seed file `crc_sidedness_map` | Harmonization rules live in data, reviewable without reading SQL | Hard-coded CASE statement | ✅ |
| Rectum | Currently grouped with left; moving to its **own group** | Rectal cancer is treated differently (radiation, surgery), so pooling hides that | Keep rectum in left | 🟡 |

## Response

| Decision | Choice | Why | Alternative considered | Status |
|---|---|---|---|---|
| Response source | Radiology report impressions ("real-world response") | The only response data in the release | RECIST (not available) | ✅ |
| Window | After first-line start, up to second-line start | Response should belong to first line | Any time after first line | ✅ |
| Minimum time on therapy | Only scans ≥ 6 weeks after first-line start | Earlier scans are usually baseline or too early to show an effect | No minimum | 🟡 |

## Privacy

| Decision | Choice | Why | Alternative considered | Status |
|---|---|---|---|---|
| Small cells | Counts under 11 shown as `<11` (`min_cell_size` var) | Common de-identification threshold for published aggregates | Publish all counts | ✅ for remaining, 🟡 for dropped counts |
| Where data lives | Local only; git-ignored; CI uses synthetic data | Row-level GENIE data must not be redistributed | Commit sample rows | ✅ |
