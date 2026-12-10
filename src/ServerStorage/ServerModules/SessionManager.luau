--!strict
--[[
	SessionManager (ServerStorage/ServerModules/SessionManager)
	Server-authoritative session lifecycle, state mutation, diagnostic dispatch,
	and exam timer management for ViciTech Bench Lab (PRD v2.6).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local SOPValidator = require(script.Parent.SOPValidator)

export type MutationValue = boolean | number | string | { string } | nil

export type MutationOp = {
	path: string,
	op: "SET" | "DEL",
	value: MutationValue,
}

export type ScenarioDef = {
	scenario_id: string,
	scenario_type: SOPValidator.ScenarioType,
	assembly_scope: SOPValidator.AssemblyScope,
	tier: "FREE" | "PRO",
	difficulty: number,
	base_build_id: string,
	mutations: { MutationOp },
	assembly_checks: { string }?,
	root_cause_id: string?,
	diagnostic_readings: SOPValidator.DiagnosticReadings,
	red_herrings: { SOPValidator.RedHerringEntry },
	scoring_config: {
		base_score: number,
		min_score_floor: number,
		repeat_penalty_allowed: boolean,
		pass_criteria: { min_sop_score: number },
		mode_overrides: {
			PRACTICE: { instant_fail_on_fatal: boolean, time_limit_sec: number? },
			EXAM: { instant_fail_on_fatal: boolean, time_limit_sec: number? },
		},
	},
	title_key: string,
	symptom_key: string,
	edu_summary_key: string,
}

export type BaseBuildDef = {
	psu_switch_on: boolean,
	ac_cord_plugged: boolean,
	display_cable_port: string,
	tray_parts: { string },
	installed_parts: { [string]: SOPValidator.InstalledPartState },
	bench_spare_parts: { string },
}

export type DataCatalog = {
	Components: { [string]: SOPValidator.ComponentSpec },
	BaseBuilds: { [string]: BaseBuildDef },
	ActionRegistry: { [string]: SOPValidator.ActionMeta },
	GlobalSOPRules: SOPValidator.GlobalSOPRules,
	RootCauses: { [string]: SOPValidator.RootCauseDef },
	Scenarios: { [string]: ScenarioDef },
}

export type PlayerSession = {
	user_id: number,
	scenario_id: string,
	mode: SOPValidator.SessionMode,
	status: SOPValidator.SessionStatus,
	sop_score: number,
	fatal_triggered: boolean,
	timed_out: boolean,
	started_at: number,
	time_limit_sec: number?,
	exam_ends_at: number?,
	exam_timer: thread?,
	violation_log: { SOPValidator.Violation },
	state: SOPValidator.BenchState,
}

export type ClientInstalledPartView = {
	id: string,
	installed: boolean?,
	orientation: string?,
}

export type ClientCableView = {
	atx24_plugged: boolean,
	eps8_plugged: boolean,
	pcie_power_plugged: boolean,
	fan_hub_plugged: boolean,
	front_panel_plugged: boolean,
}

export type ClientBenchView = {
	psu_switch_on: boolean,
	ac_cord_plugged: boolean,
	display_cable_port: string,
	standoffs_installed: boolean,
	paste_applied: boolean,
	cooler_plastic_removed: boolean,
	stress_test_passed: boolean,
	has_diagnostic_check: boolean,
	cables: ClientCableView?,
	tray_parts: { string },
	bench_spare_parts: { string },
	installed_parts: { [string]: ClientInstalledPartView },
}

export type ClientComponentMeta = {
	name: string,
	category: string,
	tooltip_key: string?,
}

export type PersistedScenarioRecord = {
	bestScore: number,
	passedFree: boolean,
	passedExam: boolean,
	attempts: number,
}

export type PlayerProgressProvider = (
	userId: number
) -> {
	completedScenarios: { [string]: PersistedScenarioRecord },
}?

export type ClientScenarioSummary = {
	scenario_id: string,
	scenario_type: SOPValidator.ScenarioType,
	tier: "FREE" | "PRO",
	difficulty: number,
	title_key: string,
	exam_time_sec: number,
	completed: boolean,
	best_score: number,
	passed_free: boolean,
	passed_exam: boolean,
	attempts: number,
}

export type ClientSessionInit = {
	ok: boolean,
	err_key: string?,
	scenario_id: string?,
	scenario_type: SOPValidator.ScenarioType?,
	assembly_scope: SOPValidator.AssemblyScope?,
	assembly_checks: { string }?,
	mode: SOPValidator.SessionMode?,
	time_limit_sec: number?,
	exam_ends_at: number?,
	sop_score: number?,
	title_key: string?,
	symptom_key: string?,
	red_herring_cue_keys: { string }?,
	bench_view: ClientBenchView?,
	components_meta: { [string]: ClientComponentMeta }?,
	scenario_catalog: { ClientScenarioSummary }?,
}

export type ActionResponse = {
	ok: boolean,
	err_key: string?,
	action_id: string?,
	target_slot: string?,
	installed_slot: string?,
	installed_component_id: string?,
	removed_slot: string?,
	sop_score: number?,
	status: SOPValidator.SessionStatus?,
	instant_fail: boolean?,
	fail_reason_key: string?,
	violations: { SOPValidator.Violation }?,
	violation_log: { SOPValidator.Violation }?,
	bench_view: ClientBenchView?,
	disclaimer_key: string?,
}

export type VisualInspectData = {
	slot: string,
	display_cable_port: string,
	id: string?,
	standoffs_ok: boolean?,
	paste_applied: boolean?,
	plastic_removed: boolean?,
	seated_ok: boolean?,
	pcie_power_plugged: boolean?,
	atx24_plugged: boolean?,
	eps8_plugged: boolean?,
	fan_hub_plugged: boolean?,
	front_panel_plugged: boolean?,
	orientation: string?,
}

export type DiagnosticResponse = {
	ok: boolean,
	err_key: string?,
	tool: SOPValidator.DiagnosticTool?,
	target_slot: string?,
	sop_score: number?,
	status: SOPValidator.SessionStatus?,
	instant_fail: boolean?,
	fail_reason_key: string?,
	violations: { SOPValidator.Violation }?,
	violation_log: { SOPValidator.Violation }?,
	disclaimer_key: string?,
	multimeter: SOPValidator.MultimeterResult?,
	post_code: string?,
	stress_test: SOPValidator.StressTestReading?,
	visual_inspect: VisualInspectData?,
}

export type SessionReport = {
	ok: boolean,
	err_key: string?,
	scenario_id: string?,
	mode: SOPValidator.SessionMode?,
	status: SOPValidator.SessionStatus?,
	status_key: string?,
	passed: boolean?,
	final_score: number?,
	failed_checks: { string }?,
	missing_step_count: number?,
	fail_reason_key: string?,
	next_scenario_id: string?,
	violation_log: { SOPValidator.Violation }?,
	edu_summary_key: string?,
	disclaimer_key: string,
}

export type ExamTimeoutCallback = (player: Player, report: SessionReport) -> ()

local MIN_EXAM_TIME_SEC = 300
local MAX_EXAM_TIME_SEC = 600
local DEFAULT_EXAM_TIME_SEC = 480
local DISCLAIMER_KEY = "UI_DISCLAIMER_NOT_CERT"

local SessionManager = {}
local activeSessions: { [number]: PlayerSession } = {}
local completedScenarios: { [number]: { [string]: boolean } } = {}
local injectedCatalog: DataCatalog? = nil
local progressProvider: PlayerProgressProvider? = nil

local function cloneStringArray(src: { string }?): { string }
	local out: { string } = {}
	if src ~= nil then
		for _, item in src do
			table.insert(out, item)
		end
	end
	return out
end

local function cloneViolationLog(log: { SOPValidator.Violation }?): { SOPValidator.Violation }
	local out: { SOPValidator.Violation } = {}
	if log ~= nil then
		for _, entry in log do
			table.insert(out, {
				severity = entry.severity,
				penalty = entry.penalty,
				msg_key = entry.msg_key,
				is_red_herring = entry.is_red_herring,
			})
		end
	end
	return out
end

local function cloneInstalledPart(part: SOPValidator.InstalledPartState): SOPValidator.InstalledPartState
	return {
		id = part.id,
		health = part.health,
		installed = part.installed,
		standoffs_ok = part.standoffs_ok,
		paste_applied = part.paste_applied,
		plastic_removed = part.plastic_removed,
		seated_ok = part.seated_ok,
		pcie_power_plugged = part.pcie_power_plugged,
		vram_pad_ok = part.vram_pad_ok,
		atx24_plugged = part.atx24_plugged,
		eps8_plugged = part.eps8_plugged,
		fan_hub_plugged = part.fan_hub_plugged,
		front_panel_plugged = part.front_panel_plugged,
		orientation = part.orientation,
	}
end

local DEFAULT_CATALOG: DataCatalog = {
	Components = {
		case_matx_airflow = {
			category = "Case",
			name = "Casing Micro-ATX Mesh",
			supported_mobo_form_factors = { "mATX", "ITX" },
			supported_psu_form_factors = { "ATX" },
			max_gpu_length_mm = 310,
			max_cooler_height_mm = 160,
			tdp_watt = 0,
			tooltip_key = "TOOLTIP_CASE_MATX",
		},
		mobo_b550m_pro = {
			category = "Motherboard",
			name = "Motherboard B550M Pro",
			socket = "AM4",
			ram_type = "DDR4",
			form_factor = "mATX",
			tdp_watt = 25,
			tooltip_key = "TOOLTIP_MOBO_B550M",
		},
		cpu_r5_5600 = {
			category = "CPU",
			name = "CPU Ryzen 5 5600",
			socket = "AM4",
			has_igpu = false,
			tdp_watt = 65,
			load_temp_c = 68,
			tooltip_key = "TOOLTIP_CPU_R5_5600",
		},
		cooler_tower_120 = {
			category = "Cooler",
			name = "Air Cooler 120mm",
			supported_sockets = { "AM4", "LGA1700" },
			height_mm = 152,
			tdp_watt = 3,
			tooltip_key = "TOOLTIP_COOLER_TOWER_120",
		},
		ram_ddr4_8gb_3200 = {
			category = "RAM",
			name = "RAM 8GB DDR4-3200",
			ram_type = "DDR4",
			tdp_watt = 4,
			tooltip_key = "TOOLTIP_RAM_DDR4_8GB",
		},
		gpu_rx6600_8gb = {
			category = "GPU",
			name = "GPU Radeon RX 6600 8GB",
			length_mm = 240,
			tdp_watt = 132,
			load_temp_c = 66,
			required_power_connectors = { PCIe_6plus2pin = 1 },
			tooltip_key = "TOOLTIP_GPU_RX6600",
		},
		ssd_nvme_512gb = {
			category = "Storage",
			name = "SSD NVMe 512GB",
			tdp_watt = 5,
			tooltip_key = "TOOLTIP_SSD_NVME_512",
		},
		psu_550w_bronze = {
			category = "PSU",
			name = "PSU 550W 80+ Bronze",
			wattage = 550,
			form_factor = "ATX",
			nominal_rails = { rail_12v = 12.05, rail_5v = 5.02, rail_3v3 = 3.31 },
			tdp_watt = 0,
			tooltip_key = "TOOLTIP_PSU_550W",
		},
	},
	BaseBuilds = {
		BUILD_EMPTY_BENCH = {
			psu_switch_on = false,
			ac_cord_plugged = false,
			display_cable_port = "UNPLUGGED",
			tray_parts = {},
			installed_parts = {},
			bench_spare_parts = {},
		},
	},
	ActionRegistry = {
		PSU_OFF = { internal = false, category = "POWER" },
		PSU_ON = { internal = false, category = "POWER" },
		UNPLUG_AC = { internal = false, category = "POWER" },
		PLUG_AC = { internal = false, category = "POWER" },
		CONNECT_DISPLAY = { internal = false, category = "DISPLAY" },
		RUN_STRESS_TEST = { internal = false, category = "TEST" },
		REMOVE_COOLER_PLASTIC = { internal = false, category = "PREP" },
		INSTALL_STANDOFFS = { internal = true, category = "CASE" },
		INSTALL_CASE = { internal = true, category = "CASE" },
		INSTALL_MOBO = { internal = true, category = "MOBO" },
		INSTALL_CPU = { internal = true, category = "CPU" },
		REMOVE_CPU = { internal = true, category = "CPU" },
		APPLY_THERMAL_PASTE = { internal = true, category = "THERMAL" },
		INSTALL_COOLER = { internal = true, category = "THERMAL" },
		REMOVE_COOLER = { internal = true, category = "THERMAL" },
		INSTALL_RAM = { internal = true, category = "RAM" },
		REMOVE_RAM = { internal = true, category = "RAM" },
		INSTALL_GPU = { internal = true, category = "GPU" },
		REMOVE_GPU = { internal = true, category = "GPU" },
		INSTALL_STORAGE = { internal = true, category = "STORAGE" },
		REMOVE_STORAGE = { internal = true, category = "STORAGE" },
		INSTALL_PSU = { internal = true, category = "PSU" },
		REMOVE_PSU = { internal = true, category = "PSU" },
		INSTALL_CASE_FAN = { internal = true, category = "COOLING" },
		PLUG_FAN_HUB = { internal = true, category = "CABLE" },
		PLUG_ATX_24PIN = { internal = true, category = "CABLE" },
		UNPLUG_ATX_24PIN = { internal = true, category = "CABLE" },
		PLUG_EPS_8PIN = { internal = true, category = "CABLE" },
		UNPLUG_EPS_8PIN = { internal = true, category = "CABLE" },
		PLUG_PCIE_6PLUS2PIN = { internal = true, category = "CABLE" },
		UNPLUG_PCIE_6PLUS2PIN = { internal = true, category = "CABLE" },
		PLUG_FRONT_PANEL = { internal = true, category = "CABLE" },
	},
	GlobalSOPRules = {
		state_preconditions = {
			{
				applies_when_internal = true,
				require_state = { psu_switch_on = false },
				violation = "FATAL",
				penalty = 50,
				msg_key = "SOP_ERR_LIVE_PSU_TOUCH",
			},
			{
				applies_when_internal = true,
				require_state = { ac_cord_plugged = false },
				violation = "FATAL",
				penalty = 50,
				msg_key = "SOP_ERR_STANDBY_5VSB",
			},
		},
		sequence_rules = {
			{
				required_prior_action = "INSTALL_STANDOFFS",
				before_action = "INSTALL_MOBO",
				violation = "MAJOR",
				penalty = 25,
				msg_key = "SOP_ERR_MISSING_STANDOFFS",
			},
			{
				required_prior_action = "APPLY_THERMAL_PASTE",
				before_action = "INSTALL_COOLER",
				violation = "MAJOR",
				penalty = 25,
				msg_key = "SOP_ERR_MISSING_PASTE",
			},
			{
				required_prior_action = "REMOVE_COOLER_PLASTIC",
				before_action = "INSTALL_COOLER",
				violation = "MAJOR",
				penalty = 25,
				msg_key = "SOP_ERR_COOLER_PLASTIC_ON",
			},
			{
				required_prior_action = "PSU_OFF",
				before_action = "UNPLUG_AC",
				violation = "MINOR",
				penalty = 10,
				msg_key = "SOP_ERR_PSU_OFF_BEFORE_AC",
				only_if_state = { psu_switch_on = true },
			},
			{
				required_prior_action = "PLUG_AC",
				before_action = "PSU_ON",
				violation = "MINOR",
				penalty = 10,
				msg_key = "SOP_ERR_PLUG_AC_BEFORE_ON",
			},
			{
				required_prior_action = "PSU_ON",
				before_action = "RUN_STRESS_TEST",
				violation = "MINOR",
				penalty = 10,
				msg_key = "SOP_ERR_POWER_BEFORE_TEST",
			},
		},
		generic_minor_rules = {
			unchecked_healthy_replace = {
				violation = "MINOR",
				penalty = 10,
				msg_key = "SOP_ERR_UNCHECKED_REPLACE",
			},
		},
	},
	RootCauses = {},
	Scenarios = {
		FREE_01 = {
			scenario_id = "FREE_01",
			scenario_type = "ASSEMBLY",
			assembly_scope = "PARTIAL",
			tier = "FREE",
			difficulty = 1,
			base_build_id = "BUILD_EMPTY_BENCH",
			mutations = {
				{
					path = "tray_parts",
					op = "SET",
					value = {
						"case_matx_airflow",
						"mobo_b550m_pro",
						"cpu_r5_5600",
						"cooler_tower_120",
						"ram_ddr4_8gb_3200",
						"gpu_rx6600_8gb",
						"ssd_nvme_512gb",
						"psu_550w_bronze",
					},
				},
			},
			assembly_checks = { "standoffs", "mobo_mounted" },
			root_cause_id = nil,
			diagnostic_readings = {
				post_code = "POST_NONE",
				multimeter = "NONE",
				stress_test = "NONE",
			},
			red_herrings = {},
			scoring_config = {
				base_score = 100,
				min_score_floor = 0,
				repeat_penalty_allowed = true,
				pass_criteria = { min_sop_score = 80 },
				mode_overrides = {
					PRACTICE = { instant_fail_on_fatal = false, time_limit_sec = nil },
					EXAM = { instant_fail_on_fatal = true, time_limit_sec = 300 },
				},
			},
			title_key = "SCEN_FREE_01_TITLE",
			symptom_key = "SCEN_FREE_01_BRIEF",
			edu_summary_key = "SCEN_FREE_01_EDU",
		},
		EXAM_01 = {
			scenario_id = "EXAM_01",
			scenario_type = "ASSEMBLY",
			assembly_scope = "PARTIAL",
			tier = "FREE",
			difficulty = 2,
			base_build_id = "BUILD_EMPTY_BENCH",
			mutations = {
				{
					path = "tray_parts",
					op = "SET",
					value = {
						"case_matx_airflow",
						"mobo_b550m_pro",
						"cpu_r5_5600",
						"cooler_tower_120",
						"ram_ddr4_8gb_3200",
						"gpu_rx6600_8gb",
						"ssd_nvme_512gb",
						"psu_550w_bronze",
					},
				},
			},
			assembly_checks = {
				"standoffs",
				"mobo_mounted",
				"cpu_seated",
				"cooler_mounted",
				"gpu_seated",
				"storage_installed",
				"psu_mounted",
			},
			root_cause_id = nil,
			diagnostic_readings = {
				post_code = "POST_NONE",
				multimeter = "NONE",
				stress_test = "NONE",
			},
			red_herrings = {},
			scoring_config = {
				base_score = 100,
				min_score_floor = 0,
				repeat_penalty_allowed = true,
				pass_criteria = { min_sop_score = 80 },
				mode_overrides = {
					PRACTICE = { instant_fail_on_fatal = false, time_limit_sec = nil },
					EXAM = { instant_fail_on_fatal = true, time_limit_sec = 300 },
				},
			},
			title_key = "SCEN_EXAM_01_TITLE",
			symptom_key = "SCEN_EXAM_01_BRIEF",
			edu_summary_key = "SCEN_EXAM_01_EDU",
		},
	},
}

local function safeRequireModule(parent: Instance?, childName: string): unknown
	if parent == nil then
		return nil
	end
	local child = parent:FindFirstChild(childName)
	if child == nil or not child:IsA("ModuleScript") then
		return nil
	end
	local ok, result = pcall(require, child)
	if not ok then
		return nil
	end
	return result
end

local function getDataCatalog(): DataCatalog
	if injectedCatalog ~= nil then
		return injectedCatalog
	end

	local repData = ReplicatedStorage:FindFirstChild("Data")
	local srvData = ServerStorage:FindFirstChild("Data")
	if repData == nil or srvData == nil then
		return DEFAULT_CATALOG
	end

	local components = safeRequireModule(repData, "Components")
	local baseBuilds = safeRequireModule(srvData, "BaseBuilds")
	local actionRegistry = safeRequireModule(srvData, "ActionRegistry")
	local globalSOPRules = safeRequireModule(srvData, "GlobalSOPRules")
	local rootCauses = safeRequireModule(srvData, "RootCauses")
	local scenarios = safeRequireModule(srvData, "Scenarios")

	if
		components == nil
		or baseBuilds == nil
		or actionRegistry == nil
		or globalSOPRules == nil
		or rootCauses == nil
		or scenarios == nil
	then
		return DEFAULT_CATALOG
	end

	return {
		Components = components :: { [string]: SOPValidator.ComponentSpec },
		BaseBuilds = baseBuilds :: { [string]: BaseBuildDef },
		ActionRegistry = actionRegistry :: { [string]: SOPValidator.ActionMeta },
		GlobalSOPRules = globalSOPRules :: SOPValidator.GlobalSOPRules,
		RootCauses = rootCauses :: { [string]: SOPValidator.RootCauseDef },
		Scenarios = scenarios :: { [string]: ScenarioDef },
	}
end

local function applyMutationOp(state: SOPValidator.BenchState, mut: MutationOp)
	if mut.op == "DEL" then
		local parts = string.split(mut.path, ".")
		if #parts == 2 and parts[1] == "installed_parts" then
			state.installed_parts[parts[2]] = nil
		end
		return
	end

	if mut.path == "psu_switch_on" then
		state.psu_switch_on = mut.value == true
	elseif mut.path == "ac_cord_plugged" then
		state.ac_cord_plugged = mut.value == true
	elseif mut.path == "display_cable_port" and typeof(mut.value) == "string" then
		state.display_cable_port = mut.value
	elseif mut.path == "tray_parts" and typeof(mut.value) == "table" then
		state.tray_parts = cloneStringArray(mut.value :: { string })
	elseif mut.path == "bench_spare_parts" and typeof(mut.value) == "table" then
		state.bench_spare_parts = cloneStringArray(mut.value :: { string })
	elseif string.sub(mut.path, 1, 16) == "installed_parts." then
		local parts = string.split(mut.path, ".")
		if #parts == 3 then
			local slot = parts[2]
			local prop = parts[3]
			local slotPart = state.installed_parts[slot]
			if slotPart ~= nil then
				if prop == "id" and typeof(mut.value) == "string" then
					slotPart.id = mut.value
				elseif
					prop == "health"
					and (mut.value == "HEALTHY" or mut.value == "FAULTY" or mut.value == "DEGRADED")
				then
					slotPart.health = mut.value :: SOPValidator.PartHealth
				elseif prop == "installed" and typeof(mut.value) == "boolean" then
					slotPart.installed = mut.value
				elseif prop == "standoffs_ok" and typeof(mut.value) == "boolean" then
					slotPart.standoffs_ok = mut.value
				elseif prop == "paste_applied" and typeof(mut.value) == "boolean" then
					slotPart.paste_applied = mut.value
				elseif prop == "plastic_removed" and typeof(mut.value) == "boolean" then
					slotPart.plastic_removed = mut.value
				elseif prop == "seated_ok" and typeof(mut.value) == "boolean" then
					slotPart.seated_ok = mut.value
				elseif prop == "pcie_power_plugged" and typeof(mut.value) == "boolean" then
					slotPart.pcie_power_plugged = mut.value
				elseif prop == "vram_pad_ok" and typeof(mut.value) == "boolean" then
					slotPart.vram_pad_ok = mut.value
				elseif prop == "atx24_plugged" and typeof(mut.value) == "boolean" then
					slotPart.atx24_plugged = mut.value
				elseif prop == "eps8_plugged" and typeof(mut.value) == "boolean" then
					slotPart.eps8_plugged = mut.value
				elseif prop == "fan_hub_plugged" and typeof(mut.value) == "boolean" then
					slotPart.fan_hub_plugged = mut.value
				elseif prop == "front_panel_plugged" and typeof(mut.value) == "boolean" then
					slotPart.front_panel_plugged = mut.value
				elseif prop == "orientation" and typeof(mut.value) == "string" then
					slotPart.orientation = mut.value
				end
			end
		end
	end
end

local function buildInitialState(baseBuild: BaseBuildDef, mutations: { MutationOp }?): SOPValidator.BenchState
	local clonedParts: { [string]: SOPValidator.InstalledPartState } = {}
	for slot, part in baseBuild.installed_parts do
		clonedParts[slot] = cloneInstalledPart(part)
	end

	local state = SOPValidator.CreateEmptyBenchState()
	state.psu_switch_on = baseBuild.psu_switch_on == true
	state.ac_cord_plugged = baseBuild.ac_cord_plugged == true
	state.display_cable_port = baseBuild.display_cable_port or "UNPLUGGED"
	state.tray_parts = cloneStringArray(baseBuild.tray_parts)
	state.bench_spare_parts = cloneStringArray(baseBuild.bench_spare_parts)
	state.installed_parts = clonedParts

	if mutations ~= nil then
		for _, mut in mutations do
			applyMutationOp(state, mut)
		end
	end

	local mobo = state.installed_parts.Motherboard
	if mobo ~= nil and mobo.standoffs_ok == true then
		state.standoffs_installed = true
	end
	local cooler = state.installed_parts.Cooler
	if cooler ~= nil then
		state.paste_applied = cooler.paste_applied == true
		state.cooler_plastic_removed = cooler.plastic_removed == true
	end

	return state
end

-- Sanitize BenchState for client rendering: never leak part health or hidden fault flags
local function buildClientBenchView(state: SOPValidator.BenchState, includeCables: boolean): ClientBenchView
	local safeParts: { [string]: ClientInstalledPartView } = {}
	for slot, part in state.installed_parts do
		safeParts[slot] = {
			id = part.id,
			installed = part.installed,
			orientation = part.orientation,
		}
	end

	-- Expose cable flags ONLY in ASSEMBLY scenarios so TROUBLESHOOT initial faults never leak
	local cables: ClientCableView? = nil
	if includeCables then
		local psu = state.installed_parts.PSU
		local gpu = state.installed_parts.GPU
		local casePart = state.installed_parts.Case
		cables = {
			atx24_plugged = psu ~= nil and psu.installed ~= false and psu.atx24_plugged == true,
			eps8_plugged = psu ~= nil and psu.installed ~= false and psu.eps8_plugged == true,
			pcie_power_plugged = gpu ~= nil and gpu.installed ~= false and gpu.pcie_power_plugged == true,
			fan_hub_plugged = casePart ~= nil and casePart.installed ~= false and casePart.fan_hub_plugged == true,
			front_panel_plugged = casePart ~= nil
				and casePart.installed ~= false
				and casePart.front_panel_plugged == true,
		}
	end

	return {
		psu_switch_on = state.psu_switch_on,
		ac_cord_plugged = state.ac_cord_plugged,
		display_cable_port = state.display_cable_port,
		standoffs_installed = state.standoffs_installed == true,
		paste_applied = state.paste_applied == true,
		cooler_plastic_removed = state.cooler_plastic_removed == true,
		stress_test_passed = state.stress_test_passed == true,
		has_diagnostic_check = next(state.checked_targets) ~= nil,
		cables = cables,
		tray_parts = cloneStringArray(state.tray_parts),
		bench_spare_parts = cloneStringArray(state.bench_spare_parts),
		installed_parts = safeParts,
	}
end

local function cancelExamTimer(session: PlayerSession)
	if session.exam_timer ~= nil then
		pcall(task.cancel, session.exam_timer)
		session.exam_timer = nil
	end
end

local function clearExamAttribute(player: Player?)
	if player ~= nil and player.Parent ~= nil then
		player:SetAttribute("ExamEndsAt", 0)
	end
end

local function isExamExpired(session: PlayerSession): boolean
	return session.mode == "EXAM"
		and session.exam_ends_at ~= nil
		and Workspace:GetServerTimeNow() >= session.exam_ends_at
end

local function resolveExamTimeLimit(scenario: ScenarioDef): number
	local examOverride = scenario.scoring_config.mode_overrides.EXAM
	local raw = if examOverride ~= nil and examOverride.time_limit_sec ~= nil
		then examOverride.time_limit_sec
		else DEFAULT_EXAM_TIME_SEC
	return math.clamp(raw, MIN_EXAM_TIME_SEC, MAX_EXAM_TIME_SEC)
end

local function isActionAllowlisted(actionId: string, catalog: DataCatalog): boolean
	if catalog.ActionRegistry[actionId] ~= nil then
		return true
	end
	return string.sub(actionId, 1, 16) == "REPLACE_HEALTHY_"
end

local function resolveDefaultSlotForAction(actionId: string, targetSlot: string?): string
	if targetSlot ~= nil and targetSlot ~= "" then
		return targetSlot
	end
	if
		actionId == "INSTALL_CASE"
		or actionId == "INSTALL_STANDOFFS"
		or actionId == "PLUG_FAN_HUB"
		or actionId == "PLUG_FRONT_PANEL"
	then
		return "Case"
	elseif actionId == "INSTALL_MOBO" then
		return "Motherboard"
	elseif actionId == "INSTALL_CPU" or actionId == "REMOVE_CPU" then
		return "CPU"
	elseif
		actionId == "INSTALL_COOLER"
		or actionId == "REMOVE_COOLER"
		or actionId == "APPLY_THERMAL_PASTE"
		or actionId == "REMOVE_COOLER_PLASTIC"
	then
		return "Cooler"
	elseif
		actionId == "INSTALL_GPU"
		or actionId == "REMOVE_GPU"
		or actionId == "PLUG_PCIE_6PLUS2PIN"
		or actionId == "UNPLUG_PCIE_6PLUS2PIN"
	then
		return "GPU"
	elseif actionId == "INSTALL_STORAGE" or actionId == "REMOVE_STORAGE" then
		return "Storage"
	elseif
		actionId == "INSTALL_PSU"
		or actionId == "REMOVE_PSU"
		or actionId == "PLUG_ATX_24PIN"
		or actionId == "UNPLUG_ATX_24PIN"
		or actionId == "PLUG_EPS_8PIN"
		or actionId == "UNPLUG_EPS_8PIN"
	then
		return "PSU"
	elseif actionId == "CONNECT_DISPLAY" then
		return "DISPLAY_PORT"
	end
	return ""
end

local function inferInstallCategory(actionId: string, slot: string): string?
	if actionId == "INSTALL_CASE" or slot == "Case" then
		return "Case"
	elseif actionId == "INSTALL_MOBO" or slot == "Motherboard" then
		return "Motherboard"
	elseif actionId == "INSTALL_CPU" or slot == "CPU" then
		return "CPU"
	elseif actionId == "INSTALL_COOLER" or slot == "Cooler" then
		return "Cooler"
	elseif actionId == "INSTALL_RAM" or string.sub(slot, 1, 4) == "RAM_" then
		return "RAM"
	elseif actionId == "INSTALL_GPU" or slot == "GPU" then
		return "GPU"
	elseif actionId == "INSTALL_STORAGE" or slot == "Storage" then
		return "Storage"
	elseif actionId == "INSTALL_PSU" or slot == "PSU" then
		return "PSU"
	elseif actionId == "INSTALL_CASE_FAN" or string.sub(slot, 1, 4) == "Fan_" then
		return "CaseFan"
	end
	return nil
end

local function findAvailableComponentForCategory(
	state: SOPValidator.BenchState,
	components: { [string]: SOPValidator.ComponentSpec },
	category: string
): string?
	for _, cid in state.tray_parts do
		local spec = components[cid]
		if spec ~= nil and spec.category == category then
			return cid
		end
	end
	for _, cid in state.bench_spare_parts do
		local spec = components[cid]
		if spec ~= nil and spec.category == category then
			return cid
		end
	end
	return nil
end

local function isComponentInPools(state: SOPValidator.BenchState, componentId: string): boolean
	for _, cid in state.tray_parts do
		if cid == componentId then
			return true
		end
	end
	for _, cid in state.bench_spare_parts do
		if cid == componentId then
			return true
		end
	end
	return false
end

local function consumePartFromPools(state: SOPValidator.BenchState, componentId: string)
	for idx, cid in state.tray_parts do
		if cid == componentId then
			table.remove(state.tray_parts, idx)
			return
		end
	end
	for idx, cid in state.bench_spare_parts do
		if cid == componentId then
			table.remove(state.bench_spare_parts, idx)
			return
		end
	end
end

local function applyActionMutation(
	state: SOPValidator.BenchState,
	actionId: string,
	slot: string,
	componentId: string?,
	extraParam: string?,
	components: { [string]: SOPValidator.ComponentSpec }
): (boolean, string?)
	if actionId == "PSU_OFF" then
		state.psu_switch_on = false
		state.stress_test_passed = false
	elseif actionId == "PSU_ON" then
		state.psu_switch_on = true
	elseif actionId == "UNPLUG_AC" then
		state.ac_cord_plugged = false
		state.stress_test_passed = false
	elseif actionId == "PLUG_AC" then
		state.ac_cord_plugged = true
	elseif actionId == "CONNECT_DISPLAY" then
		local port = if extraParam ~= nil and extraParam ~= "" then extraParam else "GPU_HDMI"
		state.display_cable_port = port
	elseif actionId == "INSTALL_STANDOFFS" then
		state.standoffs_installed = true
		if state.installed_parts.Motherboard ~= nil then
			state.installed_parts.Motherboard.standoffs_ok = true
		end
	elseif actionId == "APPLY_THERMAL_PASTE" then
		state.paste_applied = true
		if state.installed_parts.Cooler ~= nil then
			state.installed_parts.Cooler.paste_applied = true
		end
	elseif actionId == "REMOVE_COOLER_PLASTIC" then
		state.cooler_plastic_removed = true
		if state.installed_parts.Cooler ~= nil then
			state.installed_parts.Cooler.plastic_removed = true
		end
	elseif actionId == "PLUG_FAN_HUB" then
		if state.installed_parts.Case ~= nil then
			state.installed_parts.Case.fan_hub_plugged = true
		end
	elseif actionId == "PLUG_FRONT_PANEL" then
		if state.installed_parts.Case ~= nil then
			state.installed_parts.Case.front_panel_plugged = true
		end
	elseif actionId == "PLUG_ATX_24PIN" then
		if state.installed_parts.PSU ~= nil then
			state.installed_parts.PSU.atx24_plugged = true
		end
	elseif actionId == "UNPLUG_ATX_24PIN" then
		if state.installed_parts.PSU ~= nil then
			state.installed_parts.PSU.atx24_plugged = false
		end
	elseif actionId == "PLUG_EPS_8PIN" then
		if state.installed_parts.PSU ~= nil then
			state.installed_parts.PSU.eps8_plugged = true
		end
	elseif actionId == "UNPLUG_EPS_8PIN" then
		if state.installed_parts.PSU ~= nil then
			state.installed_parts.PSU.eps8_plugged = false
		end
	elseif actionId == "PLUG_PCIE_6PLUS2PIN" then
		if state.installed_parts.GPU ~= nil then
			state.installed_parts.GPU.pcie_power_plugged = true
		end
	elseif actionId == "UNPLUG_PCIE_6PLUS2PIN" then
		if state.installed_parts.GPU ~= nil then
			state.installed_parts.GPU.pcie_power_plugged = false
		end
	elseif string.sub(actionId, 1, 7) == "REMOVE_" then
		local existing = state.installed_parts[slot]
		if existing ~= nil then
			table.insert(state.tray_parts, existing.id)
			state.installed_parts[slot] = nil
		end
	elseif string.sub(actionId, 1, 8) == "INSTALL_" then
		local category = inferInstallCategory(actionId, slot)
		local resolvedId = if componentId ~= nil and componentId ~= ""
			then componentId
			elseif category ~= nil then findAvailableComponentForCategory(state, components, category)
			else nil

		if resolvedId == nil or components[resolvedId] == nil then
			return false, "ERR_COMPONENT_NOT_FOUND"
		end

		local compat = SOPValidator.CheckCompatibility(state, slot, resolvedId, components)
		if not compat.ok then
			return false, compat.reason_key
		end

		consumePartFromPools(state, resolvedId)
		local newPart: SOPValidator.InstalledPartState = {
			id = resolvedId,
			health = "HEALTHY",
			installed = true,
		}

		if slot == "Case" then
			newPart.fan_hub_plugged = false
			newPart.front_panel_plugged = false
		elseif slot == "Motherboard" then
			newPart.standoffs_ok = state.standoffs_installed
		elseif slot == "Cooler" then
			newPart.paste_applied = state.paste_applied
			newPart.plastic_removed = state.cooler_plastic_removed
		elseif string.sub(slot, 1, 4) == "RAM_" then
			newPart.seated_ok = true
		elseif slot == "GPU" then
			newPart.pcie_power_plugged = false
			newPart.vram_pad_ok = true
		elseif slot == "PSU" then
			newPart.atx24_plugged = false
			newPart.eps8_plugged = false
		elseif string.sub(slot, 1, 4) == "Fan_" then
			newPart.orientation = if extraParam ~= nil and extraParam ~= "" then extraParam else "INTAKE"
		end

		state.installed_parts[slot] = newPart
	end

	return true, nil
end

local function isScenarioFixed(session: PlayerSession, scenario: ScenarioDef, catalog: DataCatalog): boolean
	if scenario.scenario_type == "ASSEMBLY" then
		if scenario.assembly_scope == "PARTIAL" then
			return false
		end
		local checks = scenario.assembly_checks or {}
		for _, checkId in checks do
			if checkId == "post_boot_ok" then
				continue
			end
			local ok = SOPValidator.EvaluateAssemblyChecks(
				session.state,
				{ checkId },
				catalog.Components,
				scenario.assembly_scope
			)
			if not ok then
				return false
			end
		end
		return session.state.psu_switch_on and session.state.ac_cord_plugged
	end

	if scenario.root_cause_id == nil then
		return true
	end
	local rootCause = catalog.RootCauses[scenario.root_cause_id]
	if rootCause == nil then
		return true
	end

	-- Evaluate core fix excluding stress test check itself
	local tempState = table.clone(session.state)
	tempState.stress_test_passed = true
	local fixed = SOPValidator.CheckRootCauseResolved(tempState, rootCause, catalog.Components)
	return fixed
end

local function getOrderedScenarioIds(catalog: DataCatalog): { string }
	local ids: { string } = {}
	for sid in catalog.Scenarios do
		table.insert(ids, sid)
	end
	table.sort(ids, function(a: string, b: string): boolean
		local pa, na = string.match(a, "^(%a+)_(%d+)$")
		local pb, nb = string.match(b, "^(%a+)_(%d+)$")
		if pa ~= nil and pb ~= nil and pa == pb and na ~= nil and nb ~= nil then
			return (tonumber(na) or 0) < (tonumber(nb) or 0)
		end
		if pa ~= nil and pb ~= nil and pa ~= pb then
			if pa == "FREE" then
				return true
			elseif pb == "FREE" then
				return false
			end
			return pa < pb
		end
		return a < b
	end)
	return ids
end

local function buildCompletionReport(session: PlayerSession, scenario: ScenarioDef, catalog: DataCatalog): SessionReport
	local rootCause = if scenario.root_cause_id ~= nil then catalog.RootCauses[scenario.root_cause_id] else nil
	local evalResult = SOPValidator.EvaluateCompletion({
		scenario_type = scenario.scenario_type,
		assembly_scope = scenario.assembly_scope,
		mode = session.mode,
		sop_score = session.sop_score,
		min_sop_score = scenario.scoring_config.pass_criteria.min_sop_score,
		fatal_triggered = session.fatal_triggered,
		timed_out = session.timed_out,
		state = session.state,
		assembly_checks = scenario.assembly_checks,
		root_cause = rootCause,
		components = catalog.Components,
		diagnostic_readings = scenario.diagnostic_readings,
	})

	session.status = evalResult.status
	cancelExamTimer(session)
	clearExamAttribute(Players:GetPlayerByUserId(session.user_id))

	if evalResult.passed then
		local playerDone = completedScenarios[session.user_id]
		if playerDone == nil then
			playerDone = {}
			completedScenarios[session.user_id] = playerDone
		end
		playerDone[session.scenario_id] = true
	end

	local nextScenarioId: string? = nil
	if evalResult.passed then
		local ids = getOrderedScenarioIds(catalog)
		for idx, sid in ids do
			if sid == session.scenario_id then
				local candidate = ids[idx + 1]
				if candidate ~= nil then
					local nextSc = catalog.Scenarios[candidate]
					if nextSc ~= nil and nextSc.tier == "FREE" then
						nextScenarioId = candidate
					end
				end
				break
			end
		end
	end

	local failReasonKey = evalResult.fail_reason_key
	if failReasonKey == nil and session.timed_out then
		failReasonKey = "UI_EXAM_FAIL_TIMEOUT"
	end

	return {
		ok = true,
		scenario_id = session.scenario_id,
		mode = session.mode,
		status = evalResult.status,
		status_key = evalResult.status_key,
		passed = evalResult.passed,
		final_score = evalResult.final_score,
		failed_checks = evalResult.failed_checks,
		missing_step_count = #evalResult.missing_actions,
		fail_reason_key = failReasonKey,
		next_scenario_id = nextScenarioId,
		violation_log = cloneViolationLog(session.violation_log),
		edu_summary_key = scenario.edu_summary_key,
		disclaimer_key = evalResult.disclaimer_key,
	}
end

local function buildClientScenarioCatalog(userId: number, catalog: DataCatalog): { ClientScenarioSummary }
	local summaries: { ClientScenarioSummary } = {}
	local playerDone = completedScenarios[userId]
	local persistedProfile = if progressProvider ~= nil then progressProvider(userId) else nil
	local persistedMap = if persistedProfile ~= nil then persistedProfile.completedScenarios else nil

	for _, sid in getOrderedScenarioIds(catalog) do
		local sc = catalog.Scenarios[sid]
		if sc ~= nil then
			local persisted = if persistedMap ~= nil then persistedMap[sid] else nil
			local passedFree = if persisted ~= nil then persisted.passedFree == true else false
			local passedExam = if persisted ~= nil then persisted.passedExam == true else false
			local sessionDone = playerDone ~= nil and playerDone[sid] == true
			table.insert(summaries, {
				scenario_id = sid,
				scenario_type = sc.scenario_type,
				tier = sc.tier,
				difficulty = sc.difficulty,
				title_key = sc.title_key,
				exam_time_sec = resolveExamTimeLimit(sc),
				completed = passedFree or passedExam or sessionDone,
				best_score = if persisted ~= nil then persisted.bestScore else 0,
				passed_free = passedFree or (sessionDone and not passedExam),
				passed_exam = passedExam,
				attempts = if persisted ~= nil then persisted.attempts else 0,
			})
		end
	end
	return summaries
end

local function buildClientComponentsMeta(
	catalog: DataCatalog,
	state: SOPValidator.BenchState
): { [string]: ClientComponentMeta }
	local meta: { [string]: ClientComponentMeta } = {}
	local function addComp(cid: string)
		if meta[cid] ~= nil then
			return
		end
		local spec = catalog.Components[cid]
		if spec ~= nil then
			meta[cid] = {
				name = spec.name,
				category = spec.category,
				tooltip_key = spec.tooltip_key,
			}
		end
	end

	for _, cid in state.tray_parts do
		addComp(cid)
	end
	for _, cid in state.bench_spare_parts do
		addComp(cid)
	end
	for _, part in state.installed_parts do
		addComp(part.id)
	end
	return meta
end

local function buildClientSessionInit(
	session: PlayerSession,
	scenario: ScenarioDef,
	catalog: DataCatalog
): ClientSessionInit
	local cueKeys: { string } = {}
	for _, rh in scenario.red_herrings do
		table.insert(cueKeys, rh.cue_key)
	end

	local isAssembly = scenario.scenario_type == "ASSEMBLY"
	return {
		ok = true,
		scenario_id = scenario.scenario_id,
		scenario_type = scenario.scenario_type,
		assembly_scope = scenario.assembly_scope,
		assembly_checks = if isAssembly then cloneStringArray(scenario.assembly_checks) else nil,
		mode = session.mode,
		time_limit_sec = session.time_limit_sec,
		exam_ends_at = session.exam_ends_at,
		sop_score = session.sop_score,
		title_key = scenario.title_key,
		symptom_key = scenario.symptom_key,
		red_herring_cue_keys = cueKeys,
		bench_view = buildClientBenchView(session.state, isAssembly),
		components_meta = buildClientComponentsMeta(catalog, session.state),
		scenario_catalog = buildClientScenarioCatalog(session.user_id, catalog),
	}
end

function SessionManager.GetClientScenarioCatalog(player: Player): { ClientScenarioSummary }
	return buildClientScenarioCatalog(player.UserId, getDataCatalog())
end

function SessionManager.GetComponentsCatalog(): { [string]: SOPValidator.ComponentSpec }
	return getDataCatalog().Components
end

function SessionManager.SetDataCatalog(catalog: DataCatalog?)
	injectedCatalog = catalog
end

function SessionManager.SetPlayerProgressProvider(provider: PlayerProgressProvider?)
	progressProvider = provider
end

function SessionManager.StartSession(
	player: Player,
	scenarioId: string,
	mode: SOPValidator.SessionMode,
	onExamTimeout: ExamTimeoutCallback?
): ClientSessionInit
	local catalog = getDataCatalog()

	local scenario = catalog.Scenarios[scenarioId]
	if scenario == nil then
		return { ok = false, err_key = "ERR_SCENARIO_NOT_FOUND" }
	end

	local baseBuild = catalog.BaseBuilds[scenario.base_build_id]
	if baseBuild == nil then
		return { ok = false, err_key = "ERR_BASE_BUILD_NOT_FOUND" }
	end

	-- End any prior active session cleanly
	SessionManager.EndSession(player)

	local initialState = buildInitialState(baseBuild, scenario.mutations)
	local timeLimitSec: number? = if mode == "EXAM" then resolveExamTimeLimit(scenario) else nil
	local examEndsAt: number? = if timeLimitSec ~= nil then Workspace:GetServerTimeNow() + timeLimitSec else nil

	local session: PlayerSession = {
		user_id = player.UserId,
		scenario_id = scenarioId,
		mode = mode,
		status = "IN_PROGRESS",
		sop_score = scenario.scoring_config.base_score,
		fatal_triggered = false,
		timed_out = false,
		started_at = os.clock(),
		time_limit_sec = timeLimitSec,
		exam_ends_at = examEndsAt,
		exam_timer = nil,
		violation_log = {},
		state = initialState,
	}

	activeSessions[player.UserId] = session
	player:SetAttribute("ExamEndsAt", examEndsAt or 0)

	if mode == "EXAM" and timeLimitSec ~= nil then
		session.exam_timer = task.delay(timeLimitSec, function()
			local current = activeSessions[player.UserId]
			if current ~= session or current.status ~= "IN_PROGRESS" then
				return
			end
			current.timed_out = true
			local report = buildCompletionReport(current, scenario, catalog)
			if onExamTimeout ~= nil then
				onExamTimeout(player, report)
			end
		end)
	end

	return buildClientSessionInit(session, scenario, catalog)
end

function SessionManager.GetClientSessionInit(player: Player): ClientSessionInit?
	local session = activeSessions[player.UserId]
	if session == nil then
		return nil
	end
	local catalog = getDataCatalog()
	local scenario = catalog.Scenarios[session.scenario_id]
	if scenario == nil then
		return nil
	end
	return buildClientSessionInit(session, scenario, catalog)
end

function SessionManager.RestartSession(player: Player, onExamTimeout: ExamTimeoutCallback?): ClientSessionInit
	local previous = activeSessions[player.UserId]
	local scenarioId = if previous ~= nil then previous.scenario_id else "FREE_01"
	local mode: SOPValidator.SessionMode = if previous ~= nil then previous.mode else "PRACTICE"
	SessionManager.EndSession(player)
	return SessionManager.StartSession(player, scenarioId, mode, onExamTimeout)
end

function SessionManager.HandleInstallComponent(
	player: Player,
	componentId: string,
	targetSlot: string?,
	extraParam: string?
): ActionResponse
	local session = activeSessions[player.UserId]
	if session == nil then
		return { ok = false, err_key = "ERR_NO_ACTIVE_SESSION" }
	end
	if session.status ~= "IN_PROGRESS" then
		return { ok = false, err_key = "ERR_SESSION_ALREADY_ENDED", status = session.status }
	end
	local catalog = getDataCatalog()
	local scenario = catalog.Scenarios[session.scenario_id]
	local isAssembly = scenario ~= nil and scenario.scenario_type == "ASSEMBLY"
	if isExamExpired(session) then
		session.timed_out = true
		session.status = "FAILED_EXAM"
		cancelExamTimer(session)
		clearExamAttribute(player)
		return {
			ok = false,
			err_key = "UI_EXAM_FAIL_TIMEOUT",
			sop_score = session.sop_score,
			status = session.status,
			instant_fail = true,
			fail_reason_key = "UI_EXAM_FAIL_TIMEOUT",
			violation_log = cloneViolationLog(session.violation_log),
			bench_view = buildClientBenchView(session.state, isAssembly),
			disclaimer_key = DISCLAIMER_KEY,
		}
	end

	local spec = catalog.Components[componentId]
	if spec == nil then
		return { ok = false, err_key = "ERR_COMPONENT_NOT_FOUND" }
	end

	local inferredAction, inferredSlot =
		SOPValidator.InferActionAndSlotForComponent(componentId, spec.category, session.state)
	if inferredAction == nil then
		return { ok = false, err_key = "ERR_INVALID_ACTION" }
	end

	if targetSlot ~= nil and targetSlot ~= "" then
		if not SOPValidator.IsSlotValidForAction(inferredAction, targetSlot, spec.category) then
			return { ok = false, err_key = "ERR_INVALID_SLOT" }
		end
	end

	local resolvedExtra: string? = nil
	if spec.category == "CaseFan" then
		resolvedExtra = if extraParam == "EXHAUST" then "EXHAUST" else "INTAKE"
	end

	local chosenSlot = if targetSlot ~= nil and targetSlot ~= "" then targetSlot else inferredSlot
	return SessionManager.HandleAction(player, inferredAction, chosenSlot, componentId, resolvedExtra)
end

function SessionManager.HandleAction(
	player: Player,
	actionId: string,
	targetSlot: string?,
	componentId: string?,
	extraParam: string?
): ActionResponse
	local session = activeSessions[player.UserId]
	if session == nil then
		return { ok = false, err_key = "ERR_NO_ACTIVE_SESSION" }
	end
	if session.status ~= "IN_PROGRESS" then
		return { ok = false, err_key = "ERR_SESSION_ALREADY_ENDED", status = session.status }
	end
	local catalog = getDataCatalog()
	local scenario = catalog.Scenarios[session.scenario_id]
	local isAssembly = scenario ~= nil and scenario.scenario_type == "ASSEMBLY"
	if isExamExpired(session) then
		session.timed_out = true
		session.status = "FAILED_EXAM"
		cancelExamTimer(session)
		clearExamAttribute(player)
		return {
			ok = false,
			err_key = "UI_EXAM_FAIL_TIMEOUT",
			sop_score = session.sop_score,
			status = session.status,
			instant_fail = true,
			fail_reason_key = "UI_EXAM_FAIL_TIMEOUT",
			violation_log = cloneViolationLog(session.violation_log),
			bench_view = buildClientBenchView(session.state, isAssembly),
			disclaimer_key = DISCLAIMER_KEY,
		}
	end

	if scenario == nil then
		return { ok = false, err_key = "ERR_SCENARIO_NOT_FOUND" }
	end

	if not isActionAllowlisted(actionId, catalog) then
		return { ok = false, err_key = "ERR_INVALID_ACTION" }
	end

	local resolvedSlot = resolveDefaultSlotForAction(actionId, targetSlot)
	if not SOPValidator.IsSlotValidForAction(actionId, resolvedSlot, nil) then
		return { ok = false, err_key = "ERR_INVALID_SLOT" }
	end

	-- Validate compatibility and tray availability for install actions before mutating state
	local chosenInstallComponentId = componentId
	if string.sub(actionId, 1, 8) == "INSTALL_" and actionId ~= "INSTALL_STANDOFFS" then
		local category = inferInstallCategory(actionId, resolvedSlot)
		local resolvedComponent = if componentId ~= nil and componentId ~= ""
			then componentId
			elseif category ~= nil then findAvailableComponentForCategory(
				session.state,
				catalog.Components,
				category
			)
			else nil
		if
			resolvedComponent == nil
			or catalog.Components[resolvedComponent] == nil
			or not isComponentInPools(session.state, resolvedComponent)
		then
			return { ok = false, err_key = "ERR_COMPONENT_NOT_FOUND" }
		end
		if
			not SOPValidator.IsSlotValidForAction(
				actionId,
				resolvedSlot,
				catalog.Components[resolvedComponent].category
			)
		then
			return { ok = false, err_key = "ERR_INVALID_SLOT" }
		end
		local compat =
			SOPValidator.CheckCompatibility(session.state, resolvedSlot, resolvedComponent, catalog.Components)
		if not compat.ok then
			return { ok = false, err_key = compat.reason_key }
		end
		chosenInstallComponentId = resolvedComponent
	end

	local evalResult = SOPValidator.EvaluateAction(
		actionId,
		resolvedSlot,
		catalog.ActionRegistry,
		catalog.GlobalSOPRules,
		session.state,
		session.mode,
		scenario.red_herrings
	)

	session.sop_score = SOPValidator.ApplyScorePenalty(
		session.sop_score,
		evalResult.total_penalty,
		scenario.scoring_config.min_score_floor
	)

	for _, violation in evalResult.violations do
		table.insert(session.violation_log, {
			severity = violation.severity,
			penalty = violation.penalty,
			msg_key = violation.msg_key,
			is_red_herring = violation.is_red_herring,
		})
		if violation.severity == "FATAL" then
			session.fatal_triggered = true
		end
	end

	if evalResult.instant_fail then
		session.status = "FAILED_EXAM"
		cancelExamTimer(session)
		clearExamAttribute(player)
		local failReasonKey = if #evalResult.violations > 0
			then evalResult.violations[1].msg_key
			else "UI_EXAM_FAIL_FATAL"
		return {
			ok = false,
			action_id = actionId,
			target_slot = resolvedSlot,
			sop_score = session.sop_score,
			status = session.status,
			instant_fail = true,
			fail_reason_key = failReasonKey,
			violations = evalResult.violations,
			violation_log = cloneViolationLog(session.violation_log),
			bench_view = buildClientBenchView(session.state, isAssembly),
			disclaimer_key = DISCLAIMER_KEY,
		}
	end

	-- Wrong red-herring / generic replace actions penalize without corrupting the hardware state
	if string.sub(actionId, 1, 16) ~= "REPLACE_HEALTHY_" then
		local mutatedOk, mutErr = applyActionMutation(
			session.state,
			actionId,
			resolvedSlot,
			chosenInstallComponentId,
			extraParam,
			catalog.Components
		)
		if not mutatedOk then
			return {
				ok = false,
				err_key = mutErr,
				sop_score = session.sop_score,
				status = session.status,
			}
		end
		if actionId == "RUN_STRESS_TEST" then
			local fixed = isScenarioFixed(session, scenario, catalog)
			local rootCause = if scenario.root_cause_id ~= nil then catalog.RootCauses[scenario.root_cause_id] else nil
			local stressReading =
				SOPValidator.ReadStressTest(session.state, scenario.diagnostic_readings, catalog.Components, fixed)
			if fixed and SOPValidator.PassesStressTestCriteria(stressReading, rootCause) then
				session.state.stress_test_passed = true
			end
		end
		session.state.completed_actions[actionId] = true
		table.insert(session.state.action_history, actionId)
	end

	local installedPart = session.state.installed_parts[resolvedSlot]
	local installedSlot: string? = nil
	local installedComponentId: string? = nil
	local removedSlot: string? = nil

	if string.sub(actionId, 1, 8) == "INSTALL_" and actionId ~= "INSTALL_STANDOFFS" and installedPart ~= nil then
		installedSlot = resolvedSlot
		installedComponentId = installedPart.id
	elseif string.sub(actionId, 1, 7) == "REMOVE_" then
		removedSlot = resolvedSlot
	end

	return {
		ok = true,
		action_id = actionId,
		target_slot = resolvedSlot,
		installed_slot = installedSlot,
		installed_component_id = installedComponentId,
		removed_slot = removedSlot,
		sop_score = session.sop_score,
		status = session.status,
		instant_fail = false,
		violations = evalResult.violations,
		bench_view = buildClientBenchView(session.state, isAssembly),
	}
end

function SessionManager.HandleDiagnostic(
	player: Player,
	tool: SOPValidator.DiagnosticTool,
	targetSlot: string,
	railKey: string?
): DiagnosticResponse
	local session = activeSessions[player.UserId]
	if session == nil then
		return { ok = false, err_key = "ERR_NO_ACTIVE_SESSION" }
	end
	if session.status ~= "IN_PROGRESS" then
		return { ok = false, err_key = "ERR_SESSION_ALREADY_ENDED", status = session.status }
	end
	if isExamExpired(session) then
		session.timed_out = true
		session.status = "FAILED_EXAM"
		cancelExamTimer(session)
		clearExamAttribute(player)
		return {
			ok = false,
			err_key = "UI_EXAM_FAIL_TIMEOUT",
			sop_score = session.sop_score,
			status = session.status,
			instant_fail = true,
			fail_reason_key = "UI_EXAM_FAIL_TIMEOUT",
			violation_log = cloneViolationLog(session.violation_log),
			disclaimer_key = DISCLAIMER_KEY,
		}
	end

	local catalog = getDataCatalog()
	local scenario = catalog.Scenarios[session.scenario_id]
	if scenario == nil then
		return { ok = false, err_key = "ERR_SCENARIO_NOT_FOUND" }
	end

	local violations: { SOPValidator.Violation } = {}

	if tool == "STRESS_TEST" or tool == "ESP32_PROBE" then
		local evalResult = SOPValidator.EvaluateAction(
			"RUN_STRESS_TEST",
			targetSlot,
			catalog.ActionRegistry,
			catalog.GlobalSOPRules,
			session.state,
			session.mode,
			scenario.red_herrings
		)
		session.sop_score = SOPValidator.ApplyScorePenalty(
			session.sop_score,
			evalResult.total_penalty,
			scenario.scoring_config.min_score_floor
		)
		violations = evalResult.violations
		for _, violation in violations do
			table.insert(session.violation_log, {
				severity = violation.severity,
				penalty = violation.penalty,
				msg_key = violation.msg_key,
				is_red_herring = violation.is_red_herring,
			})
		end
		session.state.completed_actions.RUN_STRESS_TEST = true
		table.insert(session.state.action_history, "RUN_STRESS_TEST")
	end

	SOPValidator.RecordDiagnosticCheck(session.state, tool, targetSlot)

	local fixed = isScenarioFixed(session, scenario, catalog)

	if tool == "MULTIMETER" then
		local mmResult =
			SOPValidator.ReadMultimeter(session.state, scenario.diagnostic_readings, catalog.Components, railKey, fixed)
		return {
			ok = true,
			tool = tool,
			target_slot = targetSlot,
			sop_score = session.sop_score,
			violations = violations,
			multimeter = mmResult,
		}
	elseif tool == "POST_CARD" then
		local postCode = SOPValidator.ReadPostCode(session.state, scenario.diagnostic_readings, fixed)
		return {
			ok = true,
			tool = tool,
			target_slot = targetSlot,
			sop_score = session.sop_score,
			violations = violations,
			post_code = postCode,
		}
	elseif tool == "STRESS_TEST" or tool == "ESP32_PROBE" then
		local rootCause = if scenario.root_cause_id ~= nil then catalog.RootCauses[scenario.root_cause_id] else nil
		local stressReading =
			SOPValidator.ReadStressTest(session.state, scenario.diagnostic_readings, catalog.Components, fixed)
		if fixed and SOPValidator.PassesStressTestCriteria(stressReading, rootCause) then
			session.state.stress_test_passed = true
		end
		return {
			ok = true,
			tool = tool,
			target_slot = targetSlot,
			sop_score = session.sop_score,
			violations = violations,
			stress_test = stressReading,
		}
	elseif tool == "VISUAL_INSPECT" then
		local inspectData: VisualInspectData = {
			slot = targetSlot,
			display_cable_port = session.state.display_cable_port,
		}
		local part = session.state.installed_parts[targetSlot]
		if part ~= nil then
			inspectData.id = part.id
			inspectData.standoffs_ok = part.standoffs_ok
			inspectData.paste_applied = part.paste_applied
			inspectData.plastic_removed = part.plastic_removed
			inspectData.seated_ok = part.seated_ok
			inspectData.pcie_power_plugged = part.pcie_power_plugged
			inspectData.atx24_plugged = part.atx24_plugged
			inspectData.eps8_plugged = part.eps8_plugged
			inspectData.fan_hub_plugged = part.fan_hub_plugged
			inspectData.front_panel_plugged = part.front_panel_plugged
			inspectData.orientation = part.orientation
		end
		return {
			ok = true,
			tool = tool,
			target_slot = targetSlot,
			sop_score = session.sop_score,
			violations = violations,
			visual_inspect = inspectData,
		}
	end

	return { ok = false, err_key = "ERR_INVALID_DIAGNOSTIC_TOOL" }
end

function SessionManager.VerifyCompletion(player: Player): SessionReport
	local session = activeSessions[player.UserId]
	if session == nil then
		return {
			ok = false,
			err_key = "ERR_NO_ACTIVE_SESSION",
			disclaimer_key = DISCLAIMER_KEY,
		}
	end

	local catalog = getDataCatalog()
	local scenario = catalog.Scenarios[session.scenario_id]
	if scenario == nil then
		return {
			ok = false,
			err_key = "ERR_SCENARIO_NOT_FOUND",
			disclaimer_key = DISCLAIMER_KEY,
		}
	end

	if isExamExpired(session) then
		session.timed_out = true
	end

	return buildCompletionReport(session, scenario, catalog)
end

function SessionManager.GetActiveSession(player: Player): PlayerSession?
	return activeSessions[player.UserId]
end

function SessionManager.GetActiveScenario(player: Player): ScenarioDef?
	local session = activeSessions[player.UserId]
	if session == nil then
		return nil
	end
	local catalog = getDataCatalog()
	return catalog.Scenarios[session.scenario_id]
end

function SessionManager.EndSession(player: Player)
	local session = activeSessions[player.UserId]
	if session ~= nil then
		cancelExamTimer(session)
		activeSessions[player.UserId] = nil
	end
	clearExamAttribute(player)
end

function SessionManager.ClearPlayerProgress(player: Player)
	completedScenarios[player.UserId] = nil
end

function SessionManager.EndAllSessions()
	for userId, session in activeSessions do
		cancelExamTimer(session)
		activeSessions[userId] = nil
	end
	table.clear(completedScenarios)
end

return table.freeze(SessionManager)
