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
	UI_HUD_ERR_GENERIC = "Aksi tidak dapat dijalankan pada kondisi saat ini.",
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
