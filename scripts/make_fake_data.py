import csv
import random
import sys
from pathlib import Path

N_PATIENTS = 300
SEED = 2026


def main(out_dir):
    random.seed(SEED)
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)

    patients, diagnoses, regimens = [], [], []
    pathology, imaging, panel_tests, mutations = [], [], [], []

    institutions = ["DFCI", "MSK", "VICC"]
    sexes = ["Male", "Female"]
    races = ["White", "Black", "Asian", "Other", "Unknown"]
    ethnicities = ["Non-Spanish; non-Hispanic", "Spanish/Hispanic", "Unknown"]
    stages = ["Stage I", "Stage II", "Stage III", "Stage IV"]
    locations = ["Right colon", "Left colon", "Rectal", "Other", None]
    regimen_options = [
        "Fluorouracil, Leucovorin Calcium, Oxaliplatin",
        "Bevacizumab, Fluorouracil, Leucovorin Calcium, Oxaliplatin",
        "Capecitabine, Oxaliplatin",
        "Fluorouracil, Irinotecan Hydrochloride, Leucovorin Calcium",
        "Cetuximab, Fluorouracil, Irinotecan Hydrochloride, Leucovorin Calcium",
        "Pembrolizumab",
        "Investigational Drug",
        "Investigational Drug, Fluorouracil",
    ]
    overall_options = [
        "Improving/Responding",
        "Stable/No change",
        "Mixed",
        "Worsening/Progressing",
        "Not stated/Indeterminate",
    ]
    kras_changes = ["p.G12D", "p.G12V", "p.G13D", "p.G12C", "p.Q61H", "p.A146T", "p.K117N", "p.L19F"]

    sample_counter = 0
    for n in range(1, N_PATIENTS + 1):
        rid = f"FAKE-{n:04d}"
        patients.append({
            "cohort": "CRC",
            "record_id": rid,
            "institution": random.choice(institutions),
            "naaccr_sex_code": random.choice(sexes),
            "naaccr_race_code_primary": random.choice(races),
            "naaccr_ethnicity_code": random.choice(ethnicities),
            "birth_year": random.randint(1930, 1990),
        })

        if n % 50 == 0:
            continue

        stage = random.choices(stages, weights=[10, 20, 23, 47])[0]
        recurrent = stage != "Stage IV" and random.random() < 0.45
        dmets_days = round(random.uniform(150, 1500), 1) if recurrent else None
        diagnoses.append({
            "cohort": "CRC",
            "record_id": rid,
            "ca_seq": 0,
            "age_dx": round(random.uniform(30, 85), 1),
            "stage_dx": stage,
            "dmets_stage_i_iii": 1 if recurrent else 0,
            "dx_to_dmets_days": dmets_days,
            "crc_type": random.choice(locations),
            "ca_d_site": random.choice(["C18.0", "C18.2", "C18.7", "C20.9"]),
        })

        met_day = 0 if stage == "Stage IV" else dmets_days
        reg_day = 0.0
        for reg_num in range(1, random.randint(1, 4) + 1):
            reg_day += round(random.uniform(20, 300), 1)
            start = reg_day if met_day is None else met_day - 60 + reg_day
            regimens.append({
                "cohort": "CRC",
                "record_id": rid,
                "ca_seq": 0,
                "regimen_number": reg_num,
                "regimen_drugs": random.choice(regimen_options),
                "dx_reg_start_int": round(start, 1),
            })

        if random.random() < 0.75:
            msi = random.choices(["MSI-H", "MSS", "MSI-L"], weights=[12, 80, 8])[0]
            mmr = "Deficient (MMR loss)" if msi == "MSI-H" else "Proficient (intact MMR)"
            pathology.append({"cohort": "CRC", "record_id": rid, "msi_result": msi, "mmr_result": mmr})
            if random.random() < 0.3:
                pathology.append({"cohort": "CRC", "record_id": rid, "msi_result": None, "mmr_result": mmr})

        scan_day = 0.0
        for _ in range(random.randint(0, 8)):
            scan_day += round(random.uniform(40, 200), 1)
            no_cancer = random.random() < 0.1
            imaging.append({
                "cohort": "CRC",
                "record_id": rid,
                "image_ca": "No, the Impression states or implies there is no evidence of cancer" if no_cancer
                else "Yes, the Impression states or implies there is evidence of cancer",
                "image_overall": None if no_cancer else random.choice(overall_options),
                "dx_scan_days": scan_day,
            })

        if random.random() < 0.95:
            for _ in range(random.choice([1, 1, 1, 2])):
                sample_counter += 1
                sid = f"FAKE-S{sample_counter:05d}"
                panel_tests.append({
                    "cohort": "CRC",
                    "record_id": rid,
                    "ca_seq": 0,
                    "cpt_genie_sample_id": sid,
                    "dx_cpt_rep_days": round(random.uniform(0, 900), 1),
                    "cpt_seq_assay_id": random.choice(["FAKE-PANEL-A", "FAKE-PANEL-B"]),
                })
                if random.random() < 0.45:
                    mutations.append({"Hugo_Symbol": "KRAS", "Tumor_Sample_Barcode": sid,
                                      "Variant_Classification": "Missense_Mutation",
                                      "HGVSp_Short": random.choice(kras_changes)})
                elif random.random() < 0.12:
                    mutations.append({"Hugo_Symbol": "BRAF", "Tumor_Sample_Barcode": sid,
                                      "Variant_Classification": "Missense_Mutation",
                                      "HGVSp_Short": "p.V600E"})
                mutations.append({"Hugo_Symbol": "APC", "Tumor_Sample_Barcode": sid,
                                  "Variant_Classification": random.choice(["Nonsense_Mutation", "Silent"]),
                                  "HGVSp_Short": "p.R1450*"})
                if random.random() < 0.2:
                    mutations.append({"Hugo_Symbol": "KRAS", "Tumor_Sample_Barcode": sid,
                                      "Variant_Classification": "Silent",
                                      "HGVSp_Short": "p.G12="})

    write_csv(out / "pt_char.csv", patients)
    write_csv(out / "ca_dx_index.csv", diagnoses)
    write_csv(out / "ca_drugs.csv", regimens)
    write_csv(out / "prissmm_pathology.csv", pathology)
    write_csv(out / "prissmm_imaging.csv", imaging)
    write_csv(out / "cpt.csv", panel_tests)

    with open(out / "mutations_extended.txt", "w", newline="") as f:
        f.write("#version 2.4\n")
        writer = csv.DictWriter(f, fieldnames=list(mutations[0].keys()), delimiter="\t", lineterminator="\n")
        writer.writeheader()
        writer.writerows(mutations)

    print(f"Wrote fake data for {N_PATIENTS} patients to {out}/")


def write_csv(path, rows):
    with open(path, "w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0].keys()), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "data/fake")
