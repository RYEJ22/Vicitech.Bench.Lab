--!strict
--[[
	UITheme (StarterPlayer/StarterPlayerScripts/UI/UITheme.luau)
	Shared DESIGN.md color tokens, localized strings with forbidden-token guard,
	grade helper, and mobile-first UI constraint builders.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UITheme = {}

UITheme.Colors = {
	SURFACE = Color3.fromRGB(20, 22, 25), -- #141619
	SURFACE_ALT = Color3.fromRGB(30, 34, 40), -- #1E2228
	INK = Color3.fromRGB(244, 241, 234), -- #F4F1EA
	INK_MUTED = Color3.fromRGB(163, 171, 184), -- #A3ABB8
	BORDER = Color3.fromRGB(46, 52, 62), -- #2E343E
	ACCENT = Color3.fromRGB(249, 115, 22), -- #F97316
	SUCCESS = Color3.fromRGB(34, 197, 94), -- #22C55E
	WARNING = Color3.fromRGB(245, 158, 11), -- #F59E0B
	DANGER = Color3.fromRGB(239, 68, 68), -- #EF4444
}

UITheme.CATEGORY_LABELS_ID = {
	Case = "Casing",
	Motherboard = "Motherboard",
	CPU = "CPU",
	Cooler = "Cooler",
	RAM = "RAM",
	GPU = "GPU",
	Storage = "Storage",
	PSU = "PSU",
	CaseFan = "Kipas",
}

local FALLBACK_LOC: { [string]: string } = {
	UI_DISCLAIMER_NOT_CERT = "Laporan Latihan Simulasi ViciTech Bench Lab — Bukan Sertifikat Kompetensi Resmi",
	UI_BTN_VERIFY_ASSEMBLY = "Selesai & Verifikasi Rakitan",
	UI_BTN_INSTALL_STANDOFFS = "Pasang Standoff Casing",
	UI_BTN_APPLY_PASTE = "Oles Thermal Paste",
	UI_BTN_REMOVE_PLASTIC = "Lepas Plastik Cooler",
	UI_BTN_RESTART = "Restart / Ulangi",
	UI_BTN_START_LAB = "Mulai Praktikum",
	UI_BTN_MAIN_MENU = "Menu Utama",
	UI_BTN_RETRY_SESSION = "Ulangi Sesi",
	UI_BTN_CAMERA_FOCUS = "Fokus Meja",
	UI_BTN_CAMERA_FREE = "Kamera Bebas",
	UI_MENU_TITLE = "ViciTech Bench Lab",
	UI_MENU_SUBTITLE = "Simulator Perakitan PC & Kepatuhan SOP",
	UI_MENU_MODE_PRACTICE = "Mode Latihan (FREE_01)",
	UI_MENU_MODE_PRACTICE_DESC = "Petunjuk SOP aktif secara langsung, tanpa batas waktu.",
	UI_MENU_MODE_EXAM = "Mode Ujian (EXAM_01)",
	UI_MENU_MODE_EXAM_DESC = "Tanpa petunjuk SOP, timer 5 menit, pelanggaran fatal langsung gagal.",
	UI_CHECKLIST_TITLE = "Checklist SOP",
	UI_CHECKLIST_POWER_SAFE = "Kabel AC Tercabut & Sakelar PSU Mati (O)",
	UI_CHECKLIST_VERIFY = "Verifikasi Rakitan",
	UI_RESULT_PASSED_BADGE = "LULUS / PASSED",
	UI_RESULT_FAILED_BADGE = "GAGAL / FAILED",
	UI_RESULT_GRADE_LABEL = "Grade",
	UI_RESULT_VIOLATION_HEADER = "Log Pelanggaran SOP",
	UI_RESULT_NO_VIOLATIONS = "Tidak ada pelanggaran — Kepatuhan SOP 100%",
	UI_RESULT_MISSING_CHECKS = "Pemeriksaan Rakitan Belum Terpenuhi:",
	UI_HUD_AUTO_SOCKET_ON = "Mode: Auto-Pasang (NYALA)",
	UI_HUD_AUTO_SOCKET_OFF = "Mode: Ketuk Socket (Tap)",
	UI_HUD_TAP_SOCKET_HINT = "Ketuk titik socket oranye di meja kerja untuk memasang komponen.",
	UI_HUD_RESTARTING = "Mengulang sesi dari awal...",
	UI_STATUS_PASSED = "LULUS",
	UI_STATUS_FAILED = "GAGAL",
	UI_STATUS_FAILED_EXAM = "GAGAL UJIAN (PELANGGARAN FATAL)",
	UI_HUD_DEFAULT_TITLE = "Meja Kerja ViciTech Bench Lab",
	UI_HUD_SOP_SCORE = "Skor SOP",
	UI_HUD_MODE_PRACTICE = "LATIHAN",
	UI_HUD_MODE_EXAM = "UJIAN",
	UI_HUD_PSU_ON = "Sakelar PSU: NYALA (I)",
	UI_HUD_PSU_OFF = "Sakelar PSU: MATI (O)",
	UI_HUD_AC_PLUGGED = "Kabel AC: TERCOLOK",
	UI_HUD_AC_UNPLUGGED = "Kabel AC: TERCABUT",
	UI_HUD_TRAY_EMPTY = "Baki komponen kosong",
	UI_HUD_CLOSE = "Tutup",
	UI_HUD_ACTION_OK = "Aksi berhasil dijalankan",
	UI_HUD_ERR_GENERIC = "Aksi tidak dapat dijalankan pada kondisi saat ini.",
	SCEN_FREE_01_TITLE = "Pemasangan Standoff & Motherboard Dasar",
	SCEN_FREE_01_BRIEF = "Pilih komponen dari baki lalu ketuk titik socket di meja kerja untuk memasang.",
	SCEN_FREE_01_EDU = "Standoff menjaga bagian belakang PCB motherboard tidak bersentuhan langsung dengan pelat logam casing.",
	SCEN_EXAM_01_TITLE = "Ujian Perakitan PC Lengkap & Kepatuhan SOP",
	SCEN_EXAM_01_BRIEF = "Rakit PC sesuai standar SOP bengkel tanpa petunjuk. Pelanggaran fatal langsung menggagalkan ujian.",
	SCEN_EXAM_01_EDU = "Kepatuhan SOP keselamatan daya, standoff, thermal paste, dan pemasangan komponen wajib dipenuhi pada uji kompetensi.",
	SOP_ERR_LIVE_PSU_TOUCH = "Bahaya Arus & ESD! Matikan sakelar PSU (O) sebelum menyentuh komponen internal.",
	SOP_ERR_STANDBY_5VSB = "Cabut kabel daya AC terlebih dahulu untuk mencegah arus siaga (5VSB).",
	SOP_ERR_MISSING_STANDOFFS = "Pasang standoff casing terlebih dahulu sebelum mendudukkan motherboard.",
	SOP_ERR_MISSING_PASTE = "Oleskan thermal paste pada CPU sebelum memasang cooler.",
	SOP_ERR_COOLER_PLASTIC_ON = "Lepas stiker plastik pelindung heatsink sebelum memasang cooler.",
	SOP_ERR_PSU_OFF_BEFORE_AC = "Matikan sakelar PSU (O) terlebih dahulu sebelum mencabut kabel daya AC.",
	SOP_ERR_PLUG_AC_BEFORE_ON = "Colokkan kabel daya AC terlebih dahulu sebelum menyalakan sakelar PSU (I).",
	SOP_ERR_POWER_BEFORE_TEST = "Nyalakan sakelar PSU terlebih dahulu sebelum menjalankan Stress Test.",
	SOP_ERR_UNCHECKED_REPLACE = "Gunakan alat ukur atau inspeksi diagnostik terlebih dahulu sebelum mengganti komponen.",
	CHK_FAIL_STANDOFFS = "Standoff casing belum terpasang dengan benar di bawah motherboard.",
	CHK_FAIL_MOBO_MOUNTED = "Motherboard belum terpasang presisi pada dudukannya di dalam casing.",
	CHK_FAIL_CPU_SEATED = "CPU belum terpasang dengan benar pada soket motherboard.",
	CHK_FAIL_COOLER_MOUNTED = "Cooler CPU belum terpasang.",
	CHK_FAIL_GPU_SEATED = "GPU belum terpasang pada slot PCIe.",
	CHK_FAIL_STORAGE_INSTALLED = "Storage SSD/NVMe belum terpasang.",
	CHK_FAIL_PSU_MOUNTED = "PSU belum terpasang pada ruang casing.",
	CHK_FAIL_COOLER_PLASTIC_REMOVED = "Stiker plastik pelindung cooler belum dilepas.",
	CHK_FAIL_THERMAL_PASTE_APPLIED = "Thermal paste belum dioleskan pada CPU.",
	TOOLTIP_CASE_MATX = "Casing Micro-ATX airflow dengan 4 mount kipas dan Fan Hub.",
	TOOLTIP_MOBO_B550M = "Motherboard Micro-ATX soket AM4 dengan 4 slot RAM DDR4.",
	TOOLTIP_CPU_R5_5600 = "Prosesor 6-core soket AM4, TDP 65W, tanpa grafis terintegrasi.",
	TOOLTIP_COOLER_TOWER_120 = "Pendingin udara CPU single-tower 120mm hingga TDP 150W.",
	TOOLTIP_RAM_DDR4_8GB = "Modul memori DDR4 8GB 3200MHz; pasang pada slot A2/B2.",
	TOOLTIP_GPU_RX6600 = "Kartu grafis diskrit 8GB VRAM, memerlukan 1 konektor PCIe 6+2 pin.",
	TOOLTIP_SSD_NVME_512 = "Penyimpanan SSD M.2 NVMe Gen3 berkapasitas 512GB.",
	TOOLTIP_PSU_550W = "Power Supply 550W 80+ Bronze dengan konektor ATX 24-pin, EPS 8-pin, dan PCIe 6+2 pin.",
	ERR_NO_ACTIVE_SESSION = "Sesi belum aktif. Menghubungkan ulang ke meja kerja...",
	ERR_SESSION_ALREADY_ENDED = "Sesi sudah selesai. Tekan Ulangi Sesi untuk bermain lagi.",
	ERR_COMPONENT_NOT_FOUND = "Komponen tidak ditemukan di baki.",
	ERR_COMPAT_CPU_SOCKET = "Soket CPU tidak cocok dengan motherboard.",
	ERR_COMPAT_RAM_TYPE = "Tipe RAM tidak cocok dengan motherboard.",
	UI_EXAM_FAIL_TIMEOUT = "Waktu ujian habis (00:00) — Sesi otomatis dihentikan.",
	UI_EXAM_FAIL_FATAL = "Pelanggaran SOP FATAL pada Mode Ujian — Langsung Gagal.",
	UI_CHECKLIST_EXAM_NO_HINTS = "Mode Ujian: Petunjuk keselamatan SOP disembunyikan.",
	DIAG_TOOL_VISUAL = "Inspeksi Visual",
	DIAG_TOOL_POST = "POST Card",
	DIAG_TOOL_MULTIMETER = "Multimeter",
	DIAG_RAIL_24PIN = "24-Pin ATX",
	DIAG_RAIL_CPU8 = "CPU 8-Pin",
	DIAG_RAIL_GPU8 = "GPU 8-Pin",
	DIAG_HINT_TAP_VISUAL = "Mode Inspeksi Visual aktif — ketuk komponen terpasang di meja kerja.",
	DIAG_HINT_TAP_MULTIMETER = "Mode Multimeter aktif — pilih rail atau ketuk komponen di meja kerja.",
	DIAG_VISUAL_SLOT_EMPTY = "Slot ini masih kosong — belum ada komponen terpasang.",
	DIAG_VISUAL_CPU_BENT_PINS = "Ditemukan indikasi pin CPU bengkok / kontak soket tidak rata.",
	DIAG_VISUAL_BULGING_CAPS = "Kapasitor pada area VRM motherboard tampak menggembung.",
	DIAG_VISUAL_COMPONENT_DAMAGED = "Terdeteksi kerusakan fisik / bekas panas berlebih pada komponen ini.",
	DIAG_VISUAL_NO_STANDOFFS = "Motherboard terpasang tanpa standoff casing — berisiko korsleting.",
	DIAG_VISUAL_COOLER_PLASTIC = "Stiker plastik pelindung heatsink masih menempel pada dasar cooler.",
	DIAG_VISUAL_NO_PASTE = "Tidak terlihat lapisan thermal paste pada permukaan CPU.",
	DIAG_VISUAL_RAM_LOOSE = "Modul RAM belum terpasang rapat pada pengunci slot.",
	DIAG_VISUAL_GPU_NO_PCIE_PWR = "Konektor daya PCIe 6+2 pin pada GPU belum tercolok.",
	DIAG_VISUAL_NORMAL = "Kondisi fisik komponen normal dan terpasang baik.",
	DIAG_POST_NO_POWER = "Tidak ada daya (AC tercabut atau Sakelar PSU MATI) — POST LED padam.",
	DIAG_POST_CODE_00 = "Kode 00: Daya tidak masuk atau CPU/Motherboard belum terinisialisasi.",
	DIAG_POST_CODE_55 = "Kode 55: Memori RAM tidak terdeteksi atau terpasang longgar.",
	DIAG_POST_CODE_D6 = "Kode d6: Kartu grafis (GPU) tidak terdeteksi atau bermasalah.",
	DIAG_POST_CODE_A0 = "Kode A0: Inisialisasi POST berhasil — sistem siap boot.",
	DIAG_POST_BEEP_NONE = "Pola Bip: Hening (tidak ada bunyi)",
	DIAG_POST_BEEP_1_SHORT = "Pola Bip: 1x Bip Pendek (Normal)",
	DIAG_POST_BEEP_3_LONG = "Pola Bip: 3x Bip Panjang (Error RAM)",
	DIAG_POST_BEEP_1L_3S = "Pola Bip: 1x Panjang, 3x Pendek (Error GPU)",
	DIAG_MM_UNPOWERED_SAFE = "Daya MATI (Aman) — Semua jalur terbaca 0.00 V.",
	DIAG_MM_NOMINAL = "Tegangan jalur daya berada dalam batas normal.",
	DIAG_MM_ZERO_FAULT = "Terbaca 0.00 V saat daya aktif — indikasi kerusakan PSU atau jalur daya.",
	UI_BTN_NEXT_SCENARIO = "Lanjut Skenario Berikutnya",
	UI_MENU_SCENARIO_HEADER = "Pilih Skenario Praktikum (FREE_01 - FREE_20)",
	UI_MENU_MODE_FREE = "Mode Latihan (FREE)",
	UI_MENU_MODE_EXAM_SHORT = "Mode Ujian (EXAM)",
	UI_DIFFICULTY_PREFIX = "Level",
	UI_SCENARIO_DONE = "Selesai",
	UI_SCENARIO_PENDING = "Belum",
	UI_BADGE_PASSED = "PASSED",
	UI_BADGE_EXAM = "EXAM",
	UI_BEST_SCORE_SHORT = "Skor",
}

local FORBIDDEN_TOKENS = {
	"POST_00",
	"POST_55",
	"POST_d6",
	"POST_NONE",
	"ALL_NOMINAL",
	"MISSING_PCIE_6PLUS2PIN_POWER",
	"DISPLAY_CABLE_IN_MOBO",
	"COOLER_PLASTIC_UNREMOVED",
	"LOOSE_RAM_MODULE",
	"PSU_UNDER_WATTAGE",
	"BUILD_EMPTY_BENCH",
	"BUILD_MID_AM4",
	"BUILD_ENTRY_IGPU",
	"BUILD_PRO_WORKSTATION",
}

local function loadLocalizationTable(): { [string]: string }?
	local dataFolder = ReplicatedStorage:FindFirstChild("Data")
	if dataFolder == nil then
		return nil
	end
	local mod = dataFolder:FindFirstChild("LocalizationStrings")
	if mod == nil or not mod:IsA("ModuleScript") then
		return nil
	end
	local ok, result = pcall(require, mod)
	if not ok or typeof(result) ~= "table" then
		return nil
	end
	return result :: { [string]: string }
end

local localizationTable = loadLocalizationTable()

local function containsForbiddenToken(text: string): boolean
	for _, token in FORBIDDEN_TOKENS do
		if string.find(text, token, 1, true) ~= nil then
			return true
		end
	end
	return false
end

function UITheme.Localize(key: string?): string
	if key == nil or key == "" then
		return ""
	end
	if localizationTable ~= nil then
		local value = localizationTable[key]
		if typeof(value) == "string" and value ~= "" and not containsForbiddenToken(value) then
			return value
		end
	end
	local fallback = FALLBACK_LOC[key]
	if fallback ~= nil then
		return fallback
	end
	return FALLBACK_LOC.UI_HUD_ERR_GENERIC
end

function UITheme.ComputeGrade(score: number, passed: boolean): string
	if passed and score >= 90 then
		return "A"
	elseif passed and score >= 80 then
		return "B"
	elseif score >= 65 then
		return "C"
	end
	return "D"
end

function UITheme.AddCorner(parent: Instance, radiusPx: number): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radiusPx)
	corner.Parent = parent
	return corner
end

function UITheme.AddStroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

function UITheme.AddPadding(parent: Instance, left: number, right: number, top: number, bottom: number): UIPadding
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, left)
	pad.PaddingRight = UDim.new(0, right)
	pad.PaddingTop = UDim.new(0, top)
	pad.PaddingBottom = UDim.new(0, bottom)
	pad.Parent = parent
	return pad
end

function UITheme.AddMinTouchConstraint(
	parent: Instance,
	minW: number,
	minH: number,
	maxW: number?,
	maxH: number?
): UISizeConstraint
	local constraint = Instance.new("UISizeConstraint")
	constraint.MinSize = Vector2.new(minW, minH)
	if maxW ~= nil and maxH ~= nil then
		constraint.MaxSize = Vector2.new(maxW, maxH)
	end
	constraint.Parent = parent
	return constraint
end

function UITheme.AddAspectRatio(parent: Instance, ratio: number): UIAspectRatioConstraint
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = ratio
	aspect.AspectType = Enum.AspectType.FitWithinMaxSize
	aspect.Parent = parent
	return aspect
end

function UITheme.AddTextLimit(parent: Instance, minSize: number, maxSize: number): UITextSizeConstraint
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = minSize
	limit.MaxTextSize = maxSize
	limit.Parent = parent
	return limit
end

return table.freeze(UITheme)
