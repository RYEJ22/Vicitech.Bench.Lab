# ROADMAP: ViciTech Bench Lab

Read only the active phase/module section. Tick a checkbox in **Status** only after every **Definition of Done** item is verified. Working procedures live in `docs/ai/WORKFLOW_SKILLS.md`.

> **Single Source of Truth:** This file owns technical phase status, module order, Go/No-Go checkpoints, and Cut Order (synchronized with PRD v2.6).

## Team Capacity & Calendar Assumptions
- **Start date:** Senin, 14 Desember 2026 (24 minggu hingga 30 Mei 2027)
- **Team:** Raihan Abdillah (Lead Engineer/3D/IoT) & Partner (Content Curator)
- **Weekly capacity:** 10–12 jam/minggu per orang (rencana total 238 jam Engineer & 224 jam Curator dari kapasitas 240–288 jam/orang)
- **Real-calendar blackout dates (Kaldik Jabar 2026/2027 & SKB 3 Menteri 2027 — verifikasi ulang ke tiap sekolah mitra di Tahap 2):**
  - Rapor Ganjil 23 Des 2026 & Libur Semester 1: 28 Des 2026 – 8 Jan 2027 (masuk 11 Jan 2027)
  - Perkiraan Libur Awal Ramadan: 8–12 Feb 2027; Pesantren Ramadan: 15 Feb – 5 Mar 2027
  - Perkiraan Libur Idul Fitri: 8–19 Mar 2027; Wafat Yesus Kristus/Cuti: 25–26 Mar 2027
  - Perkiraan ASAJ Kelas XII: 22 Mar – 2 Apr 2027 (lab komputer berpotensi dipakai ujian); UKK SMK: 29 Mar – 30 Apr 2027
  - Libur beruntun Mei: 17–20 Mei 2027 (Idul Adha & Waisak); ASAT Genap: 7–18 Jun 2027

## Status

**Tahap 1: Data Foundation & Toolchain (14 – 27 Des 2026)**
- [ ] 1.1 Single Source of Truth schema (`data_schema_master.json`) + validator Python + Luau export
- [ ] 1.2 Pengisian lengkap 20 skenario gratis (`FREE_01`–`FREE_20`) + kamus lokalisasi (0 missing keys)

**Tahap 2: Vertical Slice, Blender #1 & Analytics (28 Des 2026 – 24 Jan 2027)**
- [ ] 2.1 Blender #1: 1 meja kerja + 8 aset dasar low-poly (<= 15.000 tris)
- [ ] 2.2 Tap-to-Socket + Click-to-Snap + `SOPValidator` server-authoritative berbasis keadaan
- [ ] 2.3 1 skenario *end-to-end* di PC & HP acuan (60 FPS) + `AnalyticsService` + izin sekolah & jadwal lab

**Tahap 3: Diagnostic Tools, Exam Mode & Free 1–10 (25 Jan – 21 Feb 2027)**
- [ ] 3.1 Blender #2 (3 alat ukur + `CaseFan`) + Visual Inspect, POST Card, Multimeter (`0.00V` rule), Mode `EXAM`
- [ ] 3.2 Integrasi & QA `FREE_01`–`FREE_10` + penulisan `PRO_01`–`PRO_08` + Checkpoint #1 (21 Feb 2027)

**Tahap 4: Free 11–20, DataStore, Uji SMK & Persiapan Web Bridge A (22 Feb – 28 Mar 2027)**
- [ ] 4.1 Integrasi `FREE_11`–`FREE_20` + `DataStoreService:UpdateAsync` (`schema_version = 1`) + endpoint staging `VT-XXXX` Next.js/Supabase
- [ ] 4.2 Uji Batch 1 (`FREE_01`–`10`) kohort 30 siswa X/XI (22 Feb – 6 Mar, fleksibel HP saat Ramadan) & mulai Batch 2 (`FREE_11`–`20`, 22 Mar)

**Tahap 5a: Pro Lab Pass, Pass Free Trial & Batch 1 Pro (29 Mar – 25 Apr 2027)**
- [ ] 5.1 Blender #3 (`ESP32 Probe` + 2 varian Pro) + Gamepass 100 Robux (`GetPassOwnershipAsync` + `PromptGamePassPurchaseFinished`) + *Pass Free Trial* + `PRO_01`–`PRO_08`
- [ ] 5.2 Penutupan Uji Batch 2 (11 Apr), penulisan `PRO_09`–`PRO_20`, distribusi komunitas SMK, evaluasi *fallback* minggu ke-2 + Checkpoint #2 (25 Apr 2027)

**Tahap 5b: Classroom Mode B2S, Dream Setup MVP & Batch 2 Pro (26 Apr – 16 Mei 2027)**
- [ ] 5.3 Blender #4 (dekorasi *Dream Setup*) + *Classroom Mode* (`ReservedServerId` + `MemoryStoreHashMap` 3 jam + `Config_Teachers_v1`) + *Dream Setup MVP* + `PRO_09`–`PRO_20` + verifikasi awal guru (UU PDP)

**Tahap 6: Bridge A (Web -> Roblox) & Launch Buffer (17 – 30 Mei 2027)**
- [ ] 6.1 Integrasi `HttpService` ke endpoint `VT-XXXX` (Roblox Secrets, *one-time burn*, 5 salah/`UserId`, *exponential backoff*)
- [ ] 6.2 1 minggu penuh *buffer* bug-fix, optimasi HP, & finalisasi dokumentasi validasi FIKSI/B2S (siap rilis sebelum ASAT Genap 7 Jun 2027)

---

## Checkpoints & Cut Order (Protect Launch Buffer)

### Checkpoint #1 (Akhir Tahap 3 — 21 Februari 2027)
- **GO Criteria:** 3 alat ukur dasar (*Visual Inspect*, *POST Card*, *Multimeter* dengan aturan `0.00V`) berfungsi sesuai *root cause*, Mode `EXAM` + *Instant Fail* berjalan tanpa error server, minimal 8/10 skenario `FREE_01`–`FREE_10` lulus QA dasar, serta izin sekolah dan konfirmasi ketersediaan lab komputer sudah masuk.
- **NO-GO Action (jika tertinggal > 1 minggu):** Bekukan *mesh* Blender baru (*reuse base mesh* dengan variasi tekstur/label), tunda paralel endpoint `VT-XXXX` di Tahap 4, dan aktifkan *Cut Order #1* lebih awal.

### Checkpoint #2 (Akhir Tahap 5a — 25 April 2027) — Cut Order
1. **Cut #1:** Geser *Dream Setup MVP* ke Pasca-Rilis v2.5; Tahap 5b fokus penuh ke *Classroom Mode* + `PRO_09`–`PRO_20`.
2. **Cut #2:** Jadikan *ESP32 Probe* panel pembacaan telemetri pada monitor meja tanpa aset 3D genggam.
3. **Cut #3:** Rilis awal Pro pada `PRO_01`–`PRO_12` dulu, sisanya (`PRO_13`–`PRO_20`) menyusul sebagai *update* pasca-ASAT.

---

## Tahap 1: Data Foundation & Toolchain
**Schedule:** 14 – 27 Desember 2026 (2 minggu) | **Budget:** 20 jam Engineer / 20 jam Curator | **SOPs:** SOP-01, SOP-03, SOP-15.

### 1.1 Schema, Validator & Rojo Sync
- **Spec:** Kunci `data/data_schema_master.json`, `data/scenarios_master_template.csv`, `data/localization_id_template.csv`, `tools/validator_otomatis_tahap_1.py --export-luau`, dan `default.project.json`.
- **Definition of Done:**
  - `python tools/validator_otomatis_tahap_1.py data/data_schema_master.json data/scenarios_master_template.csv data/localization_id_template.csv` lulus exit code `0` (mode ketat 20/20 skenario).
  - 7 file `ModuleScript` `.lua` ter-generate otomatis dan tersinkron ke `ServerStorage/Data` & `ReplicatedStorage/Data` via Rojo.
  - CI workflow (`validate-toolkit-skills.py`, validator Python, `stylua --check`, `selene`, `rojo build`) lolos hijau.

---

## Tahap 2: Vertical Slice, Blender #1 & Analytics
**Schedule:** 28 Desember 2026 – 24 Januari 2027 (4 minggu) | **Budget:** 38 jam Engineer (14 jam Blender #1 + 24 jam Code) / 34 jam Curator | **SOPs:** SOP-02, SOP-04, SOP-05, SOP-06, SOP-07, SOP-11.

### 2.1 Playable End-to-End Vertical Slice
- **Spec:** 1 meja kerja + 8 aset dasar low-poly, kontrol *Tap-to-Socket* & *Click-to-Snap*, `SOPValidator` server-authoritative berbasis keadaan, 1 skenario *end-to-end*, `AnalyticsService`, serta pengajuan izin sekolah/orang tua & konfirmasi ketersediaan lab komputer (mulai 11 Jan 2027).
- **Definition of Done:**
  - 60 FPS stabil pada Android acuan (RAM 3–4 GB, 720p), adegan `<= 15.000 tris`, `< 150 draw calls`, `< 150 MB` tekstur.
  - 1 skenario selesai penuh dari awal hingga layar laporan simulasi di PC & HP tanpa error Output server maupun client.
  - Event `AnalyticsService` tercatat di Creator Hub.

---

## Tahap 3: Diagnostic Tools, Exam Mode & Free 1–10
**Schedule:** 25 Januari – 21 Februari 2027 (4 minggu) | **Budget:** 40 jam Engineer / 38 jam Curator | **SOPs:** SOP-04, SOP-06, SOP-07, SOP-14.

### 3.1 Diagnostic Tools & Exam Mode
- **Spec:** Visual Inspect, POST Card, Multimeter (`0.00V` rule), Mode `EXAM` (300–600 detik + *Instant Fail*), integrasi `FREE_01`–`FREE_10`, serta penulisan `PRO_01`–`PRO_08`.
- **Definition of Done:** Lulus seluruh kriteria GO pada Checkpoint #1 (21 Feb 2027).

---

## Tahap 4: Free 11–20, DataStore, Uji SMK & Persiapan Web Bridge A
**Schedule:** 22 Februari – 28 Maret 2027 (5 minggu) | **Budget:** 40 jam Engineer / 38 jam Curator | **SOPs:** SOP-08, SOP-10, SOP-14.

### 4.1 Full Free Content, Persistence & Cohort Playtest
- **Spec:** Integrasi `FREE_11`–`FREE_20`, `DataStoreService:UpdateAsync` (`schema_version = 1`), persiapan endpoint `VT-XXXX` Next.js/Supabase, Uji Batch 1 (22 Feb – 6 Mar) & mulai Uji Batch 2 (22 Mar) pada kohort tunggal >= 30 siswa X/XI.
- **Definition of Done:** Kohort menuntaskan Batch 1 (>= 6/10 `PASSED`); profil pemain aman lintas *rejoin*; endpoint `VT-XXXX` siap di *staging*.

---

## Tahap 5a & 5b: Monetization, Classroom Mode & Full Pro Content
**Schedule:** Tahap 5a (29 Mar – 25 Apr 2027, 4 mgg) & Tahap 5b (26 Apr – 16 Mei 2027, 3 mgg) | **Budget:** 5a (44/42 jam), 5b (34/32 jam) | **SOPs:** SOP-07, SOP-09, SOP-11, SOP-14.

### 5.1 Pro Lab Pass, Free Trial, Classroom B2S & Pro 1–20
- **Spec:** Gamepass 100 Robux (`GetPassOwnershipAsync` + `PromptGamePassPurchaseFinished` tanpa cache), *Pass Free Trial*, *ESP32 Probe*, penutupan Uji Batch 2 (11 Apr, >= 6/10), *Classroom Mode* (20 skenario gratis, `ReservedServerId`, `MemoryStoreHashMap` 3 jam, `Config_Teachers_v1`), *Dream Setup MVP*, dan total 20 skenario Pro (`PRO_01`–`PRO_20`).
- **Definition of Done:** Transaksi & *Free Trial* berjalan mulus; guru mitra dapat membuka sesi kelas 20 skenario gratis; kepatuhan UU PDP dokumen guru aktif penuh.

---

## Tahap 6: Bridge A (Web -> Roblox) & Launch Buffer
**Schedule:** 17 – 30 Mei 2027 (2 minggu) | **Budget:** 22 jam Engineer / 20 jam Curator | **SOPs:** SOP-05, SOP-10, SOP-15, SOP-16.

### 6.1 Bridge A & Public Launch Readiness
- **Spec:** Hubungkan `HttpService` ke endpoint `VT-XXXX` Next.js (Roblox Secrets, *one-time burn*, 5 salah/`UserId`, *exponential backoff*, antisipasi libur 17–20 Mei) + 1 minggu *buffer* bug-fix & optimasi HP.
- **Definition of Done:** Kode `VT-XXXX` dari web muncul presisi di meja Roblox; siap rilis publik sebelum ASAT Genap (7–18 Jun 2027).

---

## Decisions & Open Questions
- **Decisions:**
  - Seluruh data rahasia/jawaban skenario wajib di `ServerStorage/Data`; dilarang direplikasi ke client.
  - Status kepemilikan Pass maupun *Free Trial* tidak pernah di-cache di `DataStoreService`.
  - File `.lua` hasil *generate* tidak pernah diedit manual; selalu regenerasi dari `data_schema_master.json` + CSV.
  - Modul Simulasi NIST SP 800-88 Rev. 2, ekspansi katalog *Dream Setup*, dan **Bridge B** digeser ke Pasca-Rilis v2.5 (mulai Juli 2027).
- **Open Questions:**
  - Konfirmasi jadwal ketersediaan lab komputer tiap sekolah mitra pada pekan ASAJ Kelas XII (22 Mar – 2 Apr 2027) sejak Tahap 2, dengan opsi *fallback* pengerjaan Batch 2 melalui HP siswa.
  - Verifikasi ulang tanggal final awal Ramadan dan Idul Fitri 2027 setelah ketetapan resmi pemerintah/sekolah mitra.
