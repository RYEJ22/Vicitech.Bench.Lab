# Monetization & Validation Plan: ViciTech Bench Lab

- **Model:** Freemium: 20 Skenario Gratis + Pro Lab Pass (100 Robux, Pass Free Trial) + Classroom Mode B2S (20 Skenario Gratis)

## Funnel Hypotheses (Labelled Hypothesis Until Measured — Tahap 5a, 3 Minggu Pertama)
| Stage | Hypothesis | Measurement Event (`AnalyticsService`) |
|---|---|---|
| Unique Visits | Hipotesis: 300–500 kunjungan unik dalam 3 minggu pertama (distribusi via komunitas SMK TKJ Tasikmalaya & Jawa Barat, konten pendek TikTok/Reels simulasi servis PC, dan tautan dari halaman utama web ViciTech) | Creator Hub Acquisition |
| Free Trial Start | Hipotesis: 30% pemain *eligible* mencoba *Pass Free Trial* (~90–150 *trial* dengan teaser `PRO_01` + pratinjau *Dream Setup*) | `LogFunnelStepEvent` |
| Trial -> Purchase | Hipotesis: 10% konversi *trial* -> pembelian permanen **Pro Lab Pass 100 Robux** (target 10–15 pembelian awal untuk validasi FIKSI) | `PromptGamePassPurchaseFinished` + `GetPassOwnershipAsync(...).Owned == true` |

## Fallback Triggers (Evaluate at Week 2 of Monetization Launch — Tahap 5a)
- **Low Trial Start (< 15%):** Tambahkan ajakan langsung *Try Pro Lab* pada layar kelulusan `FREE_10` dan `FREE_20` (tidak hanya mengandalkan tombol di Shop).
- **Low Conversion (< 5%):** Perkuat isi sesi *trial* (buka `PRO_01` + `PRO_02` beserta pratinjau *ESP32 Probe*) atau uji harga sementara **75 Robux** untuk mengukur sensitivitas harga pelajar.
- **Low Traffic (< 150 visits):** Gelar mini-kompetisi skor SOP antar-kelas SMK dan pasang *banner* promosi langsung di halaman utama web ViciTech OS.

## Compliance & Persistence Locks
- Status kepemilikan Pass maupun *Free Trial* **tidak pernah disimpan di `DataStoreService`**; dicek langsung lewat `GetPassOwnershipAsync(player, passId)` (`.Active` untuk akses bermain, `.Owned` untuk fitur permanen).
- Progres skor skenario Pro selama *Free Trial* disimpan di `pro_progress` dan tetap tampil sebagai skor tersimpan saat *trial* berakhir, sementara akses ulang terkunci sampai pemain membeli Pass.
