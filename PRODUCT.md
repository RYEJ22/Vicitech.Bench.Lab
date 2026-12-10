# PRODUCT: ViciTech Bench Lab

Read by SOP-01, SOP-06, and SOP-14. Keep it short, concrete, and testable.

## Game Identity
- **Genre:** First-Person / Orbital Hardware Assembly, Diagnostics & Workshop Simulation
- **Platforms:** Roblox (Android, iOS, Windows, macOS)
- **Core Loop (<= 3 minutes per session/ticket):**
  1. **Intake & Briefing:** Pemain memilih skenario perakitan (`ASSEMBLY`) atau diagnosa kerusakan (`TROUBLESHOOT`) serta mode Latihan (`PRACTICE`) atau Ujian (`EXAM`), lalu membaca keluhan klien pada monitor meja kerja.
  2. **Safety-First Inspection & Execution:** Pemain mematikan sakelar PSU dan mencabut kabel AC sebelum menyentuh komponen internal, memakai alat ukur (*Visual Inspect*, *POST Card*, *Multimeter Digital*, *Monitor Stress Test*, *ESP32 Probe*), lalu memasang atau memperbaiki komponen via *Click-to-Snap* (PC) atau *Tap-to-Select -> Tap-to-Socket* (HP).
  3. **Verification & Educational Feedback:** Pemain menjalankan *POST* & *Stress Test* (atau menekan *"Selesai & Verifikasi Rakitan"* untuk rakit parsial), menerima rincian skor integritas SOP (`min_sop_score >= 80`) beserta penjelasan edukatif tiap pelanggaran, lalu menyimpan progres.

## Players
- **Primary player:** Siswa SMK jurusan TKJ/RPL kelas X–XII dan peserta magang/PKL di *service center* yang membutuhkan latihan pra-praktikum (*pre-practicum sandboxing*) tanpa risiko merusak perangkat keras fisik.
- **Secondary player:** Guru produktif SMK / kepala bengkel (mitra B2S untuk sesi praktikum kelas terisolasi) serta *PC enthusiast* dan pengguna web ViciTech OS yang ingin memvisualisasikan rakitan 3D sebelum membeli komponen.

## Problem & Value Proposition
- **Problem:** Siswa SMK dan teknisi pemula sering ragu menyentuh komponen lab yang mahal, belum terbiasa dengan SOP keselamatan kelistrikan/ESD sebelum praktikum, dan cenderung asal mengganti suku cadang tanpa pengukuran diagnostik sistematis.
- **Value Proposition:** Simulator bengkel PC 3D lintas perangkat (termasuk HP Android 3–4 GB RAM) yang melatih perakitan, pengukuran alat diagnostik, dan kepatuhan SOP keselamatan bengkel sebelum menyentuh perangkat keras asli.

## In-Game Voice & Localization
- **Language:** Bahasa Indonesia (istilah teknis hardware tetap Bahasa Inggris + tooltip)
- **Tone:** Edukatif, teknisi bengkel yang ramah, jelas, tidak menghukum tanpa penjelasan
- **Terminology rule:** Istilah teknis perangkat keras tetap dalam Bahasa Inggris dengan *tooltip* singkat Bahasa Indonesia; dilarang membocorkan token internal (seperti `POST_00` atau `ALL_NOMINAL`) ke teks pemain.
- **Compliance disclaimer:** Seluruh laporan kelulusan wajib mencantumkan label `UI_DISCLAIMER_NOT_CERT`: *"Laporan Latihan Simulasi ViciTech Bench Lab — Bukan Sertifikat Kompetensi Resmi"*.

## Success Criteria
- **Technical:** 60 FPS stabil di PC lab sekolah & Android acuan (RAM 3–4 GB, 720p); <= 15.000 tris per bench scene; < 150 draw calls; < 150 MB memori tekstur (aset 256x256–512x512 px).
- **Gameplay / Retention:** Kohort tunggal minimal 30 siswa SMK kelas X/XI mencapai `PASSED` (`min_sop_score >= 80`) pada >= 6/10 skenario di Batch 1 (`FREE_01`–`FREE_10`) dan >= 6/10 skenario di Batch 2 (`FREE_11`–`FREE_20`), ekuivalen >= 12/20 bagi siswa yang menuntaskan kedua batch; `AnalyticsService` aktif sejak Tahap 2.
- **Monetization:** Freemium: 20 Skenario Gratis + Pro Lab Pass (100 Robux, Pass Free Trial) + Classroom Mode B2S (20 Skenario Gratis) — Hipotesis 3 minggu pertama Tahap 5a: 300–500 kunjungan unik, 30% mencoba *Pass Free Trial*, dan 10% konversi *trial* -> beli (10–15 pembelian), disertai evaluasi *fallback* minggu ke-2.

## Non-Goals (Out of Scope for Current Version)
- *Micro-soldering* SMD/IC dan *custom water-cooling*.
- Pembayaran atau kode promo pembuka konten Pro di luar `MarketplaceService` Roblox.
- Modul Simulasi Sanitasi Data **NIST SP 800-88 Rev. 2**, ekspansi katalog komponen *high-end Dream Setup*, dan **Bridge B** (penautan akun dua arah Roblox -> Web + alur *consent* UU PDP) — seluruhnya digeser ke Pasca-Rilis v2.5.
