# ViciTech Bench Lab — Paket Pengisi Toolkit & Data Tahap 1 (v2.6)

Arsip ini berisi seluruh formulir toolkit yang sudah terisi penuh dari **PRD v2.6** (0 placeholder tersisa) sekaligus file inti **Tahap 1 Data Pipeline** (`data/` dan `tools/`).

## Daftar Isi File
- `PRODUCT.md`, `DESIGN.md`, `docs/ROADMAP.md`
- `docs/business/PRD.md` (PRD v2.6 lengkap), `docs/business/GDD.md`, `docs/business/MONETIZATION_AND_METRICS.md`
- `data/data_schema_master.json` (*Single Source of Truth* v2.6: 14 komponen, 4 `BaseBuilds`, 31 aksi, `GlobalSOPRules`, 5 `RootCauses`, 18 `AssemblyChecks`, `MutationSchema`)
- `data/scenarios_master_template.csv` (UTF-8 `.csv`, 18 kolom, 10 contoh siap pakai: `FREE_01`–`05` & `FREE_11`–`15`)
- `data/localization_id_template.csv` (UTF-8 `.csv`, kamus lengkap Bahasa Indonesia + tooltip + string UI + 18 pesan `CHK_FAIL_*`)
- `tools/validator_otomatis_tahap_1.py` (validator + generator 7 `ModuleScript` Luau)

## Cara Pakai (Urutan Lengkap dari Awal)
1. Pasang dulu **AI GameDev Toolkit Unified v2.0.0** ke folder repo proyekmu:
   ```bash
   bash setup.sh \
     --config presets/vicitech-bench-lab.config \
     --with-toolchain \
     --with-vicitech-skills \
     /path/ke/repo-vicitech-bench-lab
   ```
2. Ekstrak seluruh isi folder `vicitech-bench-lab-fill/` ini ke **root folder repo proyekmu** (timpa file form bawaan yang masih kosong).
3. Jalankan 4 perintah verifikasi & sinkronisasi di root repo proyekmu:
   ```bash
   cd /path/ke/repo-vicitech-bench-lab
   bash scripts/check-placeholders.sh --list
   python scripts/validate-toolkit-skills.py
   python tools/validator_otomatis_tahap_1.py \
     data/data_schema_master.json \
     data/scenarios_master_template.csv \
     data/localization_id_template.csv \
     --allow-partial --export-luau ./src
   bash scripts/sync-ai-rules.sh
   ```
4. Setelah temanmu (Content Curator) melengkapi sisa 10 baris skenario (`FREE_06`–`10` dan `FREE_16`–`20`) beserta teks lokalisasinya, jalankan lagi validator **tanpa** `--allow-partial` untuk verifikasi kelulusan Tahap 1.
