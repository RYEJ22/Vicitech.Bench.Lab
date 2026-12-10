# Product Requirements Document (PRD): ViciTech Bench Lab (Roblox)

| Metadata | Detail |
| :--- | :--- |
| **Nama Produk** | ViciTech Bench Lab |
| **Platform Target** | Roblox (Android, iOS, Windows, macOS) |
| **Versi Dokumen** | v2.6 (Final Pre-Production Lock — Single Source of Truth) |
| **Status & Tim** | Pre-Production — 2 Orang (Lead Engineer/3D/IoT & Content/Data Curator) |
| **Kapasitas & Durasi** | 24 Minggu (14 Des 2026 – 30 Mei 2027) • Asumsi 10–12 jam/minggu per orang |
| **Ekosistem Terhubung** | ViciTech OS Web (`Next.js + Supabase`) & Rig Fisik ESP32 Hybrid IoT QC |

---

## 1. Ringkasan Eksekutif & Tujuan Produk

**ViciTech Bench Lab** adalah simulator perakitan komputer, diagnosa kerusakan perangkat keras (*troubleshooting*), dan kepatuhan prosedur keselamatan bengkel (SOP) berbasis Roblox. Produk ini berfungsi sebagai **modul pra-praktikum (*pre-practicum sandboxing*)** bagi siswa SMK (jurusan TKJ/RPL) dan peserta magang/PKL di *service center* sebelum menyentuh perangkat keras fisik asli, sekaligus menjadi corong akuisisi dan validasi monetisasi awal untuk ekosistem web **ViciTech OS**.

### Target Keberhasilan (Success Metrics) & Perangkat Acuan

* **Validasi Teknis (Perangkat Acuan):** 60 FPS stabil pada PC lab sekolah standar dan ponsel Android kelas menengah ke bawah (acuan: RAM 3–4 GB, layar 720p) dengan anggaran performa maksimal **15.000 segitiga (tris)** per adegan *bench*, **< 150 draw calls**, dan memori tekstur **< 150 MB**.
* **Validasi Edukasi (Kohort Tunggal):** Uji coba tertutup terhadap **1 kohort yang sama** berisi minimal **30 siswa SMK kelas X/XI** (menghindari kelas XII yang bentrok ASAJ & UKK), dengan target:
  * **Batch 1 (`FREE_01`–`FREE_10`):** Minimal $\ge 6/10$ skenario berstatus `PASSED` per siswa.
  * **Batch 2 (`FREE_11`–`FREE_20`):** Minimal $\ge 6/10$ skenario berstatus `PASSED` per siswa (ekuivalen $\ge 12/20$ untuk siswa yang menuntaskan kedua batch).
  * **Definisi Selesai (`PASSED`):** Skenario hanya dihitung selesai jika seluruh `pass_criteria` terpenuhi (`min_sop_score >= 80`). Sesi yang terkena *Instant Fail* di Mode Ujian dicatat sebagai `FAILED_EXAM` (tidak dihitung selesai, namun direkam di analitik).
* **Hipotesis Monetisasi & Trafik (Tahap 5a — 3 Minggu Pertama):**
  * Target **300–500 kunjungan unik** (sumber trafik: komunitas SMK TKJ Tasikmalaya & Jawa Barat, konten pendek TikTok/Reels simulasi servis PC, dan tautan dari halaman utama web ViciTech).
  * Hipotesis awal: **30% mencoba *Pass Free Trial*** (~90–150 *trial*) dan **10% konversi *trial* $\rightarrow$ beli** (**10–15 pembelian Pro Lab Pass 100 Robux**).
  * **Rencana Fallback (Evaluasi Minggu ke-2 Tahap 5a):**
    * Jika *trial rate* < 15%: Tambahkan ajakan *Try Pro Lab* langsung di layar kelulusan `FREE_10` dan `FREE_20`.
    * Jika konversi *trial* $\rightarrow$ beli < 5%: Perkuat sesi *trial* (buka `PRO_01` + `PRO_02` beserta pratinjau *ESP32 Probe*) atau uji harga **75 Robux**.
    * Jika kunjungan unik < 150: Gelar mini-kompetisi skor SOP antar-kelas SMK dan pasang *banner* promosi di halaman utama web ViciTech.
* **Telemetri & Analitik:** Integrasi `AnalyticsService` (`LogCustomEvent`, `LogFunnelStepEvent`, dan `LogProgressionCompleteEvent`) wajib aktif sejak **Tahap 2 (Vertical Slice)**.

---

## 2. Persona Pengguna & Kebutuhan Inti

* **Siswa SMK (TKJ / RPL):** Membutuhkan latihan perakitan dan pelacakan kerusakan PC berulang kali tanpa rasa takut merusak komponen laboratorium sekolah.
* **Anak Magang / PKL Service Center:** Membutuhkan pembiasaan urutan SOP standar bengkel (mematikan sakelar PSU, melepas kabel daya, menggunakan alat ukur sebelum mengganti suku cadang).
* **Guru Produktif SMK / Kepala Bengkel (B2S & Mitra):** Membutuhkan sarana praktikum terisolasi (*Reserved Server*), Mode Ujian serentak, serta papan ringkasan skor anonim per meja secara *real-time*.
* **PC Enthusiast & Pengguna Web ViciTech:** Ingin menguji konfigurasi rakitan PC mereka secara visual di ruang 3D sebelum membeli komponen.

---

## 3. Ruang Lingkup Fitur (Functional Requirements)

### A. Sistem Perakitan & Interaksi Dual-Mode

1. **Desktop Mode:** Interaksi klik-dan-pasang (*click-to-snap*) dari sudut pandang meja kerja teknisi dengan rotasi kamera bebas.
2. **Mobile Touch Mode (Wajib):** Mekanisme **Tap-to-Select $\rightarrow$ Tap-to-Socket**. Pemain mengetuk komponen di baki meja, sistem menyorot titik pasang (*socket*) yang valid pada *casing/motherboard*, lalu pemain mengetuk sorotan tersebut untuk memasang tanpa perlu *drag 3D*.
3. **Validasi Kompatibilitas Keras:** Server memeriksa kesesuaian soket CPU (AM4 vs. LGA1700), generasi RAM (DDR4 vs. DDR5), *slot dual-channel* (`A2/B2`), *form factor motherboard/casing*, tinggi *cooler*, panjang GPU, arah kipas *airflow* (`INTAKE`/`EXHAUST`), serta kecukupan daya PSU yang dihitung dinamis dari total TDP komponen (`ceil(total_tdp * 1.5 + 50)`) dan konektor `PCIe_6plus2pin`.
4. **Abstraksi Daya Kipas Casing:** `case_matx_airflow` dilengkapi **Built-in 4-Port PWM Fan Hub** (`has_fan_hub = true`, `fan_hub_ports = 4`). Pemain tetap memasang kipas pada `fan_mounts` dan divalidasi arah anginnya, lalu menghubungkan 1 kabel `PLUG_FAN_HUB` ke header `SYS_FAN` di *motherboard*.
5. **Aksi Kabel Monitor Terpadu:** Pemasangan atau pemindahan kabel monitor (baik pada perakitan `FULL` maupun skenario `DISPLAY_CABLE_IN_MOBO`) menggunakan satu aksi eksternal standar: `CONNECT_DISPLAY` (`internal = false`).
6. **Definisi `assembly_scope` & Kriteria Lulus Skenario Rakit (`ASSEMBLY`):**
   * `PARTIAL`: Skenario rakit parsial **tanpa uji nyala/POST** (`post_code = POST_NONE`, `multimeter_readings = NONE`, `stress_test_readings = NONE`). Lulus jika pemain menekan tombol `UI_BTN_VERIFY_ASSEMBLY` (*"Selesai & Verifikasi Rakitan"*), seluruh cek di `assembly_checks` terpenuhi, dan `sop_score >= 80`.
   * `FULL`: Skenario rakit penuh hingga **uji nyala, lolos POST (`POST_00`), dan Stress Test** (`display_out == true`, suhu CPU/GPU di bawah batas aman, seluruh `assembly_checks` terpenuhi, dan `sop_score >= 80`).
   * `NONE`: Khusus untuk `scenario_type = "TROUBLESHOOT"`.

### B. Sistem SOP Bengkel Berbasis Keadaan, Mode Latihan vs. Ujian, & Anti-Penalti Dobel

Setiap sesi dimulai dengan **100 Poin Integritas SOP** (batas bawah skor = `0`, penalti untuk kesalahan berulang tetap dihitung, batas lulus `min_sop_score = 80`).

* **Evaluasi Berbasis Keadaan (`state_preconditions`):** Seluruh aksi bertanda `internal = true` di `ActionRegistry` diperiksa terhadap keadaan *real-time* saat aksi dieksekusi (`psu_switch_on == false` dan `ac_cord_plugged == false`).
* **Aturan Perbaikan Tidak Kaku (`RootCauses`):** Perbaikan *troubleshooting* dievaluasi memakai himpunan aksi wajib (`required_actions`) ditambah pasangan urutan yang secara fisik mutlak (`required_order_pairs`), sehingga jalur perbaikan alternatif yang aman (misalnya mencabut `PCIe` sebelum `ATX 24-pin`) tidak dihukum.
* **Mode Latihan (`PRACTICE`):** Tanpa batas waktu. Pelanggaran fatal (-50 poin) menampilkan peringatan edukatif dan pemain tetap diizinkan menyelesaikan perbaikan untuk belajar, namun skor akhir otomatis $\le 50$ sehingga wajib mengulang untuk meraih status `PASSED`.
* **Mode Ujian (`EXAM`):** Memiliki batas waktu seragam **`300`–`600` detik** (300–420 detik untuk `PARTIAL`/diagnosa ringan; 480–600 detik untuk `FULL`/diagnosa bertahap). Pelanggaran fatal langsung menghentikan sesi (`FAILED_EXAM` / *Instant Fail*).

| Kategori Pelanggaran | Contoh Aksi Pemain | Penalti Skor | Kunci Pesan (`localization_id_template.csv`) |
| :--- | :--- | :--- | :--- |
| **Fatal (Keselamatan & ESD)** | Aksi `internal = true` saat `psu_switch_on == true` atau `ac_cord_plugged == true` | **-50 Poin** (*Instant Fail* di Mode Ujian) | `SOP_ERR_LIVE_PSU_TOUCH` / `SOP_ERR_STANDBY_5VSB` |
| **Mayor (Prosedur Perakitan)** | Memasang *motherboard* tanpa *standoff*, memasang *cooler* tanpa *thermal paste*, atau lupa melepas plastik pelindung *cooler* | **-25 Poin** | `SOP_ERR_MISSING_STANDOFFS` / `SOP_ERR_MISSING_PASTE` / `SOP_ERR_COOLER_PLASTIC_ON` |
| **Minor (Efisiensi & Urutan)** | Mengganti komponen berstatus `HEALTHY` tanpa pengecekan diagnostik terlebih dahulu, atau salah urutan daya (`PSU_OFF` $\rightarrow$ `UNPLUG_AC`) | **-10 Poin** | `SOP_ERR_UNCHECKED_REPLACE` / `SOP_ERR_PSU_OFF_BEFORE_AC` |

* **Aturan Anti-Penalti Dobel (Non-Stacking):** Jika aksi mengganti komponen sehat cocok dengan entri `red_herring_wrong_action`, server **hanya** menerapkan penalti dan pesan spesifik dari `red_herring` tersebut (`-10` poin) dan melewati aturan Minor generik `SOP_ERR_UNCHECKED_REPLACE`.
* **Definisi "Sudah Mengecek" (`checked_targets` / `DiagnosticVerificationMap`):** Server mencatat `session.checked_targets[slot] = true` sebelum pemain melepas atau mengganti komponen agar tidak terkena penalti `SOP_ERR_UNCHECKED_REPLACE`:

| Kategori Komponen | Aksi Diagnostik yang Dianggap "Sudah Mengecek" |
| :--- | :--- |
| **PSU & Jalur Kabel Daya** | Pengukuran tegangan memakai **Multimeter** pada konektor terkait (`ATX_24pin`, `EPS_8pin`, atau `PCIe_6plus2pin`) saat daya aktif. |
| **GPU & Jalur Display** | Pembacaan **POST Card**, pengukuran `GPU_board_vcore` dengan **Multimeter**, atau **Visual Inspect** pada port display & kabel daya GPU. |
| **RAM & Storage** | Pembacaan **POST Card** atau **Visual Inspect** pada kondisi pengunci/posisi slot memori atau penyimpanan. |
| **CPU, Cooler & VRM** | **Visual Inspect** pada kontak *heatsink/paste* atau pembacaan suhu via **Monitor Stress Test / ESP32 Probe**. |

### C. Perangkat Diagnostik Bertahap & Aturan Daya Multimeter

1. **Visual Inspection & POST Code Card:** Mengecek kabel longgar, plastik *heatsink*, posisi RAM, dan membaca kode error *booting* (token internal berawalan `POST_`, mis. `POST_d6`; teks antarmuka pemain tetap menggunakan bahasa natural tanpa membocorkan token mentah).
2. **Multimeter Digital (Prioritas Utama):** Mengukur tegangan pada konektor `ATX_24pin`, `EPS_8pin`, `PCIe_6plus2pin`, dan jalur `12V rail` PSU.
   * **Aturan Daya Multimeter (Server-Authoritative):** Pembacaan dari `diagnostic_readings.multimeter` **hanya dikembalikan server jika `current_state.psu_switch_on == true` DAN `current_state.ac_cord_plugged == true`**. Jika PSU mati atau AC tercabut, Multimeter **selalu mengembalikan `0.00V`** pada semua rail.
3. **Monitor Stress Test (Tier Gratis) & ESP32 Hybrid IoT Probe (Tahap 5a):** Monitor meja menampilkan `stress_test_readings` (suhu CPU/GPU, status display, total watt). *ESP32 Probe* di Tahap 5a menambahkan pengukuran titik panas VRM & VRAM.

### D. Pembagian Paket Konten, Monetisasi, & Mode Ruang Kelas (B2S)

1. **Free Tier — 20 Skenario Dasar (`FREE_01`–`FREE_20`):** `FREE_01`–`FREE_10` (`ASSEMBLY`) dan `FREE_11`–`FREE_20` (`TROUBLESHOOT`).
2. **Pro Lab Pass — 100 Robux (`MarketplaceService`):**
   * Verifikasi via `MarketplaceService:GetPassOwnershipAsync(player, passId)` (`.Owned` untuk kepemilikan permanen vs `.Active` untuk *owned* atau *trial* aktif) + *listener* `PromptGamePassPurchaseFinished` untuk *instant unlock* (wajib cek ulang `.Owned` di dalam *listener* karena *event* juga aktif saat memulai *trial*).
   * **Larangan Cache:** Status kepemilikan *Pass* maupun *Trial* **dilarang disimpan di `DataStore` atau di-cache sepanjang sesi** (karena *refund* atau berakhirnya *trial* tidak memicu *event*).
   * **Pass Free Trials:** 1 sesi penuh / minimal ~1 jam (termasuk *grace period* 1 jam jika sesi terputus karena *crash/system error* dan pemain *rejoin*). Progres selama *trial* disimpan di `pro_progress` dan dapat dilanjutkan setelah pembelian.
   * **Konten Pro:** 20 skenario lanjutan (`PRO_01`–`PRO_20`) + ruang *Make Your Dream Setup* MVP (Tahap 5b).
3. **Mode Ruang Kelas / Sesi Praktikum Sekolah (B2S — Tahap 5b):**
   * Hanya menggunakan **20 Skenario Gratis** di *Reserved Server* (`TeleportOptions.ReservedServerId` + `MemoryStoreHashMap` TTL 3 jam), Mode Ujian Serentak, dan Papan Skor Guru anonim berbasis nomor meja (tanpa menyimpan nama asli/NIK/email siswa di Roblox).
   * **Whitelist Guru (`Config_Teachers_v1`) & Kepatuhan UU No. 27 Tahun 2022 (UU PDP):**
     * Berkas bukti verifikasi guru (NUPTK, surat tugas/rekomendasi sekolah, email `.sch.id`) adalah Data Pribadi dan **disimpan terpisah di luar Roblox** pada *private storage* terenkripsi sistem admin **ViciTech OS** (Supabase dengan *Row Level Security* ketat dan pencatatan *audit log*).
     * Verifikasi manual dan pembaruan daftar mitra dilakukan oleh **Content Curator** (bukan Lead Engineer). `Config_Teachers_v1` di Roblox hanya memuat `{ user_id, school_code, expires_at }` dan diperbarui via Open Cloud DataStores API tanpa perlu *republish*.
     * **Retensi & Pemusnahan:** Berkas bukti verifikasi dimusnahkan maksimal **7 hari kerja setelah verifikasi selesai**. Permintaan penghapusan data atau berakhirnya kemitraan wajib diproses maksimal **3×24 jam** disertai pemberitahuan tertulis kepada subjek data.

### E. Label Transparansi & Integrasi Web ViciTech (`Bridge A` & `Bridge B`)

* **Label Bukti Latihan (`UI_DISCLAIMER_NOT_CERT`):** *"Laporan Latihan Simulasi ViciTech Bench Lab — Bukan Sertifikat Kompetensi Resmi"*.
* **`Bridge A` (Satu Arah: Web $\rightarrow$ Roblox — Tahap 6, Wajib):**
  * Pemain memasukkan kode rakitan sementara (`VT-XXXX`, berlaku 24 jam, **sekali pakai / *one-time burn***, batas maksimal **5 percobaan salah per `UserId`**).
  * Server Roblox memanggil endpoint HTTPS Next.js via `HttpService:RequestAsync` menggunakan **antrean permintaan dengan *exponential backoff*** agar aman di bawah batas resmi **500 request/menit per game server**.
  * Karena IP server Roblox bersifat dinamis (tidak dapat di-*allowlist*), autentikasi endpoint wajib memakai ***pre-shared secret header*** yang disimpan aman di **Roblox Secrets** (bukan di kode sumber).
* **`Bridge B` (Dua Arah: Roblox $\rightarrow$ Web — Pasca-Rilis v2.5):** Penautan akun (`UserId` $\leftrightarrow$ Supabase) beserta alur persetujuan (*consent*) UU PDP untuk pengiriman skor latihan ke dashboard web.

---

## 4. Persyaratan Non-Fungsional & Arsitektur Data (Single Source of Truth)

### A. Keamanan Server, Optimasi Mobile, & Persistensi Data

* **Batas Keamanan `ServerStorage` vs `ReplicatedStorage`:**
  * `ServerStorage/Data/`: Menyimpan `BaseBuilds.lua`, `ActionRegistry.lua`, `GlobalSOPRules.lua`, `RootCauses.lua`, dan `Scenarios.lua` (seluruh jawaban, pembacaan alat ukur, dan kondisi kerusakan tidak pernah dikirim mentah ke *client*).
  * `ReplicatedStorage/Data/`: Hanya menyimpan katalog publik `Components.lua` dan `LocalizationStrings.lua`.
* **Rate Limiting `RemoteEvent`:** Seluruh interaksi aksi pemain melewati validasi *server-authoritative* dengan batas maksimal **5 aksi/detik per pemain** (mengabaikan *spam* dan mencatat indikasi *exploit*).
* **Optimasi Performa Mobile:** Mengaktifkan `StreamingEnabled = true` dengan `StreamOutBehavior` terukur, ukuran tekstur maksimal `256x256`–`512x512` piksel, *low-poly mesh* Blender MCP ($\le 15.000$ tris per *bench*, $< 150$ *draw calls*, $< 150$ MB memori tekstur), serta menonaktifkan `CastShadow` pada baut, kabel, dan komponen kecil.
* **Penyimpanan Progres (`DataStoreService`):** Memakai pola kunci `User_{UserId}` dengan metode **`UpdateAsync`** (bukan `SetAsync`) disertai field **`schema_version = 1`** untuk migrasi masa depan, penyimpanan berkala otomatis, pada event `PlayerRemoving`, dan `game:BindToClose`.

### B. Referensi Berkas Skema Repo (Single Source of Truth)

Seluruh definisi komponen, *preset build*, registri aksi, aturan SOP, dan akar masalah disimpan pada **satu berkas sumber kebenaran tunggal** di repositori (tidak ditempel ulang di PRD agar bebas *drift*):

| Berkas Repositori | Peran & Lokasi Target |
| :--- | :--- |
| `data/data_schema_master.json` | **Single Source of Truth** untuk `Components`, `BaseBuilds`, `ActionRegistry`, `GlobalSOPRules`, `RootCauses`, `AssemblyChecks`, `MutationSchema`, dan daftar kunci UI wajib. |
| `data/scenarios_master_template.csv` | Lembar kerja UTF-8 (18 kolom) untuk penulisan skenario oleh Content Curator. |
| `data/localization_id_template.csv` | Kamus teks Bahasa Indonesia (skenario, SOP, *red herring*, *tooltip* seluruh komponen, string UI wajib, dan pesan gagal `assembly_checks`). |
| `tools/validate_tahap1.py` | Validator otomatis & generator Luau (`--export-luau`) yang membaca `data_schema_master.json` + kedua CSV untuk menghasilkan seluruh `ModuleScript` di `ServerStorage/Data/` dan `ReplicatedStorage/Data/`. |

### C. Pemetaan Kolom `scenarios_master_template.csv` $\rightarrow$ `ServerStorage/Data/Scenarios.lua`

| Kolom CSV | Field Luau di `Scenarios.lua` | Tipe & Aturan Konversi |
| :--- | :--- | :--- |
| `scenario_id` | Key utama & `scenario_id` | String unik (`FREE_01`–`FREE_20`, `PRO_01`–`PRO_20`) |
| `scenario_type` | `scenario_type` | `"ASSEMBLY"` atau `"TROUBLESHOOT"` |
| `assembly_scope` | `assembly_scope` | `"PARTIAL"` \| `"FULL"` \| `"NONE"` |
| `tier`, `difficulty` | `tier`, `difficulty` | `"FREE"` \| `"PRO"`, Integer `1`–`5` |
| `base_build_id` | `base_build_id` | Referensi ke key di `BaseBuilds` (`data_schema_master.json`) |
| `mutations_expr` | `mutations` | Array `{ path, op, value }` hasil *parsing* `path=val` (`SET`) / `!path` (`DEL`) |
| `checks_or_root_cause` | `assembly_checks` / `root_cause_id` | Array dari `AssemblyChecks` atau 1 ID dari `RootCauses` |
| `post_code` | `diagnostic_readings.post_code` | String berawalan `POST_` (`POST_00`, `POST_d6`, `POST_NONE`) |
| `multimeter_readings` | `diagnostic_readings.multimeter` | `"ALL_NOMINAL"`, `"NONE"`, atau map `{ rail = volt }` |
| `stress_test_readings` | `diagnostic_readings.stress_test` | `"NONE"` atau map terstruktur `{ display_out, cpu_temp_load, gpu_temp_load, system_watt }` |
| `red_herring_*` (3 kolom) | `red_herrings[1]` | `{ cue_key, wrong_action, feedback_key }` atau kosong jika `NONE` |
| `exam_time_sec` | `scoring_config.mode_overrides.EXAM.time_limit_sec` | Integer rentang **`300`–`600`** detik |
| `title_key`, `symptom_key`, `edu_summary_key` | `title_key`, `symptom_key`, `edu_summary_key` | Localization key (`SCEN_*`) wajib ada di `localization_id_template.csv` |

---

## 5. Out of Scope, Matriks Risiko & Asumsi, serta Titik Cek Go/No-Go

### Out of Scope (Digeser ke Pasca-Rilis v2.5)
* *Micro-soldering* SMD/IC, *custom water-cooling*, pembayaran di luar `MarketplaceService`, Modul Simulasi **NIST SP 800-88 Rev. 2**, ekspansi katalog komponen *high-end Dream Setup*, dan **Bridge B** (sinkronisasi dua arah).

### Matriks Risiko & Mitigasi

| Risiko | Dampak | Mitigasi Operasional |
| :--- | :--- | :--- |
| **Kapasitas Tim Ketat & Ketergantungan 1 Engineer** *(238 jam vs kapasitas 240–288 jam)* | Keterlambatan rilis jika terjadi kendala akademik atau bug berat | Pemindahan QA, penulisan skenario, izin sekolah, dan admin guru ke Content Curator; penetapan **Checkpoint #1 & #2** serta **Cut Order** eksplisit. |
| **Bentrok Kalender Ramadan, ASAJ, & UKK SMK** | Jam lab sekolah berkurang saat Pesantren Ramadan (15 Feb–5 Mar) dan lab dipakai ujian kelas XII (22 Mar–2 Apr) | Uji memakai kohort kelas X/XI, konfirmasi jadwal lab sejak Tahap 2, dan sesi fleksibel berbasis HP siswa. |
| **Privasi Data Pelajar & Guru (UU PDP)** | Pelanggaran hukum pemrosesan data anak di bawah umur atau dokumen identitas guru | Sesi kelas memakai nomor meja anonim; dokumen guru disimpan di luar Roblox, diverifikasi Content Curator, dimusnahkan maks. 7 hari kerja, dan hapus data maks. 3×24 jam. |
| **Penyalahgunaan / Brute-Force Kode `VT-XXXX`** | Beban server Next.js atau penebakan kode rakitan pengguna lain | Kode berlaku 24 jam, *one-time burn*, batas 5 percobaan salah/`UserId`, *secret header* di Roblox Secrets, dan antrean *exponential backoff*. |
| **Kesulitan Kontrol 3D di Layar Sentuh HP** | Tingkat *drop-off* tinggi pada pengguna ponsel SMK | Mode wajib **Tap-to-Select $\rightarrow$ Tap-to-Socket** dan pengujian perangkat acuan (RAM 3–4 GB) sejak Tahap 2. |
| **Pelanggaran Kebijakan Monetisasi Roblox** | Moderasi atau penangguhan *experience* | *Classroom Mode* hanya membuka 20 skenario gratis; akses Pro hanya via `MarketplaceService` & fitur resmi *Pass Free Trials* tanpa *cache* kepemilikan. |

### Titik Cek Go/No-Go (*Checkpoints*)
* **Checkpoint #1 (Akhir Tahap 3 — 21 Feb 2027):**
  * **GO:** 3 alat ukur (termasuk aturan `0.00V` Multimeter) berfungsi, Mode `EXAM` + *Instant Fail* berjalan, minimal **8/10** skenario `FREE_01`–`FREE_10` lulus QA, dan izin sekolah + konfirmasi ketersediaan lab komputer sudah masuk.
  * **NO-GO (tertinggal > 1 minggu):** Bekukan *mesh* Blender baru (*reuse base mesh*), tunda paralel endpoint `VT-XXXX` di Tahap 4, dan aktifkan *Cut Order #1* lebih awal.
* **Checkpoint #2 (Akhir Tahap 5a — 25 Apr 2027) — Urutan Pemotongan (*Cut Order*):**
  1. Geser *Dream Setup MVP* ke v2.5.
  2. Jadikan *ESP32 Probe* panel monitor tanpa aset 3D genggam.
  3. Rilis awal Pro pada `PRO_01`–`PRO_12` dulu, sisanya (`PRO_13`–`PRO_20`) menyusul pasca-ASAT.

---

## 6. Roadmap Eksekusi 24 Minggu (Kaldik Jabar 2026/2027 & SKB 3 Menteri 2027)

*Catatan Kalender: Tanggal Ramadan & Idul Fitri masih perkiraan kalender resmi; ASAJ kelas XII (22 Mar–2 Apr 2027) berpotensi memakai lab komputer sekolah, sehingga konfirmasi jadwal lab tiap sekolah mitra wajib dilakukan di Tahap 2 (dengan opsi fallback HP siswa).*

| Tahap & Tanggal Nyata | Estimasi Jam (Eng / Cur) | Lead Engineer (Tech + Blender) | Content Curator (Data + QA + SMK + Admin Guru) | Kriteria Selesai (*Definition of Done*) |
| :--- | :--- | :--- | :--- | :--- |
| **Tahap 1** *(2 mgg)*<br>**14 – 27 Des 2026** | **20 / 20 jam** | Kunci `data_schema_master.json`, `validate_tahap1.py` (+ `--export-luau`), dan ekspor seluruh `ModuleScript`. | Lengkapi seluruh 20 skenario gratis (`FREE_01`–`FREE_20`) di `scenarios_master_template.csv` + `localization_id_template.csv`. | `validate_tahap1.py` (mode ketat 20 skenario) lulus exit code `0` & seluruh file `.lua` ter-generate. |
| **Tahap 2** *(4 mgg)*<br>**28 Des 2026 – 24 Jan 2027** | **38 / 34 jam** | **Blender #1 (14 jam):** Meja + 8 aset dasar.<br>**Code (24 jam):** *Tap-to-Socket*, `SOPValidator` berbasis keadaan, 1 skenario *end-to-end*, `AnalyticsService`. | Ajukan izin sekolah, *consent* orang tua, & **konfirmasi ketersediaan lab komputer** (mulai 11 Jan); uji HP kelas bawah; draf `PRO_01`–`PRO_04`. | 1 skenario selesai penuh di PC & HP acuan (60 FPS); event analitik tercatat. |
| **Tahap 3** *(4 mgg)*<br>**25 Jan – 21 Feb 2027** | **40 / 38 jam** | **Blender #2 (8 jam):** 3 alat ukur + `CaseFan`.<br>**Code (32 jam):** Visual Inspect, POST Card, Multimeter (`0.00V` rule), Mode `EXAM`, & `FREE_01`–`FREE_10`. | Selesaikan `PRO_01`–`PRO_08`; QA `FREE_01`–`FREE_10` & seluruh *tooltip*. *(Checkpoint #1: 21 Feb).* | Lulus seluruh kriteria GO Checkpoint #1. |
| **Tahap 4** *(5 mgg)*<br>**22 Feb – 28 Mar 2027** | **40 / 38 jam** | Integrasi `FREE_11`–`FREE_20` & DataStore `UpdateAsync` (`schema_version = 1`, Mgg 11–12); endpoint `VT-XXXX` Next.js/Supabase (Mgg 13–14); *fix bug* Batch 1 (Mgg 15). | **Uji Batch 1 (`FREE_01`–`10`)** ke kohort 30 siswa X/XI (22 Feb – 6 Mar, fleksibel HP saat Pesantren Ramadan); rehat Idul Fitri (8–19 Mar); mulai **Batch 2 (`FREE_11`–`20`)** pada 22 Mar (via lab/HP). | Kohort yang sama menuntaskan Batch 1 ($\ge 6/10$); endpoint `VT-XXXX` siap di *staging*. |
| **Tahap 5a** *(4 mgg)*<br>**29 Mar – 25 Apr 2027** | **44 / 42 jam** | **Blender #3 (8 jam):** ESP32 Probe + 2 varian Pro.<br>**Code (36 jam):** Gamepass 100 Robux, *Pass Free Trial*, ESP32 Probe, & `PRO_01`–`PRO_08`. | Tutup **Batch 2** (11 Apr, $\ge 6/10$); QA `PRO_01`–`PRO_08`; tulis `PRO_09`–`PRO_20`; distribusi SMK & konten pendek. *(Checkpoint #2: 25 Apr).* | Transaksi & *Free Trial* berjalan mulus; evaluasi fallback monetisasi minggu ke-2. |
| **Tahap 5b** *(3 mgg)*<br>**26 Apr – 16 Mei 2027** | **34 / 32 jam** | **Blender #4 (6 jam):** Dekorasi *Dream Setup*.<br>**Code (28 jam):** *Classroom Mode*, *Dream Setup* MVP, & `PRO_09`–`PRO_20`. | QA *Dream Setup* MVP, uji `PRO_09`–`PRO_20`, verifikasi awal guru mitra (UU PDP), & panduan 1 halaman guru. | Guru mitra dapat membuka sesi kelas 20 skenario gratis; total 20 skenario Pro aktif. |
| **Tahap 6** *(2 mgg)*<br>**17 – 30 Mei 2027** | **22 / 20 jam** | Hubungkan `HttpService` ke endpoint `VT-XXXX` Next.js (Roblox Secrets + *backoff*, antisipasi libur 17–20 Mei) + *buffer* bug-fix & optimasi HP. | Uji *end-to-end* Bridge A & finalisasi dokumentasi validasi FIKSI/B2S. | Kode `VT-XXXX` muncul presisi di meja Roblox; siap rilis sebelum **ASAT Genap (7–18 Jun 2027)**. |
