import csv
import sys
from pathlib import Path

EXPECTED = {
    "pt_char.csv": ["record_id", "institution", "naaccr_sex_code", "naaccr_race_code_primary",
                    "naaccr_ethnicity_code", "birth_year"],
    "ca_dx_index.csv": ["record_id", "ca_seq", "age_dx", "stage_dx", "dmets_stage_i_iii",
                        "dx_to_dmets_days", "crc_type", "ca_d_site"],
    "ca_drugs.csv": ["record_id", "ca_seq", "regimen_number", "regimen_drugs", "dx_reg_start_int"],
    "prissmm_pathology.csv": ["record_id", "msi_result", "mmr_result"],
    "prissmm_imaging.csv": ["record_id", "image_ca", "image_overall", "dx_scan_days"],
    "cpt.csv": ["record_id", "ca_seq", "cpt_genie_sample_id", "dx_cpt_rep_days", "cpt_seq_assay_id"],
    "mutations_extended.txt": ["Tumor_Sample_Barcode", "Hugo_Symbol", "HGVSp_Short", "Variant_Classification"],
}


def read_header(path):
    delimiter = "\t" if path.suffix == ".txt" else ","
    with open(path, newline="", encoding="utf-8") as f:
        for line in f:
            if not line.startswith("#"):
                return next(csv.reader([line], delimiter=delimiter))
    return []


def main(data_dir):
    folder = Path(data_dir)
    all_good = True
    for file_name, expected in EXPECTED.items():
        path = folder / file_name
        if not path.exists():
            print(f"MISSING FILE  {file_name}")
            all_good = False
            continue
        header = [h.strip() for h in read_header(path)]
        missing = [c for c in expected if c not in header]
        if missing:
            all_good = False
            print(f"CHECK         {file_name}: expected columns not found: {', '.join(missing)}")
        else:
            print(f"OK            {file_name}")
    if not all_good:
        print("\nColumn names are safe to share. Send the lines above, and the column list of any file")
        print("marked CHECK, to find the right names before editing the staging models.")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "data/raw")
