# Game Design Document (GDD): ViciTech Bench Lab

- **Genre:** First-Person / Orbital Hardware Assembly, Diagnostics & Workshop Simulation
- **Platforms:** Roblox (Android, iOS, Windows, macOS)
- **Visual Style:** Minimalis Kartunis Pixel / Stylized Industrial Workshop (oranye-gelap, garis tegas, monitor diagnostik hijau-oranye)

## 1. Core Loop
1. **Ticket Intake & Safety Prep:** Pemain memilih tiket skenario (`ASSEMBLY` atau `TROUBLESHOOT`) dan mode (`PRACTICE` atau `EXAM`), membaca keluhan klien, lalu memastikan daya bengkel aman (`PSU_OFF` -> `UNPLUG_AC`) sebelum menyentuh komponen internal.
2. **Diagnose, Assemble & Fix:** Pemain memeriksa rakitan dengan alat ukur bertahap (*Visual Inspect*, *POST Card*, *Multimeter Digital* dengan aturan `0.00V` saat daya mati, *Monitor Stress Test*, *ESP32 Probe*) untuk mengisi `checked_targets`, lalu memasang/memperbaiki komponen lewat *Click-to-Snap* (PC) atau *Tap-to-Select -> Tap-to-Socket* (HP).
3. **Verify, Score & Learn:** Pemain menjalankan *POST* & *Stress Test* (untuk rakit `FULL` dan `TROUBLESHOOT`) atau menekan tombol *"Selesai & Verifikasi Rakitan"* (untuk rakit `PARTIAL`), menerima skor integritas SOP (`min_sop_score >= 80`), membaca catatan edukatif tiap pelanggaran, dan menyimpan progres ke profil.

## 2. Core Mechanics & Rules
- **Dual-Mode Controls:** Desktop memakai *click-to-snap* dengan kamera orbital bebas; Mobile wajib memakai **Tap-to-Select -> Tap-to-Socket** dengan sorotan soket valid tanpa *drag 3D*.
- **State-Based SOP Scoring & Anti-Double-Penalty:** Sesi mulai dari 100 poin (lantai 0, penalti berulang dihitung). Aksi internal saat `psu_switch_on == true` atau `ac_cord_plugged == true` memicu **FATAL (-50)** (dan *Instant Fail* `FAILED_EXAM` di Mode Ujian). Kesalahan prosedur rakit (tanpa *standoff*, tanpa *thermal paste*, plastik *cooler* belum dilepas) memicu **MAJOR (-25)**. Penggantian komponen sehat tanpa cek memicu **MINOR (-10)** dan tidak ditumpuk jika cocok dengan *red herring*.
- **Diagnostic Tools & Dynamic Compatibility:** Pemeriksaan soket CPU (AM4/LGA1700), generasi & pasangan *dual-channel* RAM (`A2/B2`), arah kipas `INTAKE`/`EXHAUST` lewat *4-Port PWM Fan Hub*, aksi kabel monitor tunggal `CONNECT_DISPLAY`, serta kecukupan daya PSU dinamis `ceil(total_tdp * 1.5 + 50)`.

## 3. Content Tiers
- **Free Tier (`FREE_01`–`FREE_20`):** 10 skenario perakitan bertahap (`FREE_01`–`FREE_10`: `PARTIAL` ke `FULL`) dan 10 skenario diagnosa kerusakan umum (`FREE_11`–`FREE_20`: HDMI salah colok ke mobo, kabel `PCIe_6plus2pin` lupa dipasang, plastik *cooler* tertinggal, RAM kendor, PSU *under-wattage*, dll.).
- **Paid Pass / Pro Tier — Pro Lab Pass (100 Robux + Pass Free Trial):** 20 skenario diagnosa tingkat lanjut (`PRO_01`–`PRO_20`: VRM *thermal throttling*, *drop* `12V rail`, *thermal pad* VRAM kering, kasus multi-*red herring*), alat *ESP32 Hybrid IoT Probe*, serta ruang *sandbox Make Your Dream Setup* MVP.
- **Partner / Classroom Mode (B2S):** Menggunakan **20 Skenario Gratis saja** di *Reserved Server* terisolasi (`MemoryStoreHashMap` TTL 3 jam) dengan Mode Ujian serentak, papan skor guru anonim berbasis nomor meja, dan *whitelist* guru dinamis `Config_Teachers_v1` — 100% patuh kebijakan monetisasi Roblox.
