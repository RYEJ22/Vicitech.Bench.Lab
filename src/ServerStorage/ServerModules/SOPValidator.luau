--!strict
--[[
	SOPValidator (ServerStorage/ServerModules/SOPValidator)
	Pure, stateless server-authoritative SOP, diagnostic, compatibility, and scoring validator
	conforming to ViciTech Bench Lab PRD v2.6.
]]

export type SessionMode = "PRACTICE" | "EXAM"
export type ScenarioType = "ASSEMBLY" | "TROUBLESHOOT"
export type AssemblyScope = "PARTIAL" | "FULL" | "NONE"
export type Severity = "FATAL" | "MAJOR" | "MINOR"
export type SessionStatus = "IN_PROGRESS" | "PASSED" | "FAILED" | "FAILED_EXAM"
export type DiagnosticTool = "MULTIMETER" | "POST_CARD" | "VISUAL_INSPECT" | "STRESS_TEST" | "ESP32_PROBE"
export type PartHealth = "HEALTHY" | "FAULTY" | "DEGRADED"

export type InstalledPartState = {
	id: string,
	health: PartHealth?,
	installed: boolean?,
	standoffs_ok: boolean?,
	paste_applied: boolean?,
	plastic_removed: boolean?,
	seated_ok: boolean?,
	pcie_power_plugged: boolean?,
	vram_pad_ok: boolean?,
	atx24_plugged: boolean?,
	eps8_plugged: boolean?,
	fan_hub_plugged: boolean?,
	front_panel_plugged: boolean?,
	orientation: string?,
}

export type BenchState = {
	psu_switch_on: boolean,
	ac_cord_plugged: boolean,
	display_cable_port: string,
	tray_parts: { string },
	bench_spare_parts: { string },
	installed_parts: { [string]: InstalledPartState },
	standoffs_installed: boolean,
	paste_applied: boolean,
	cooler_plastic_removed: boolean,
	checked_targets: { [string]: boolean },
	completed_actions: { [string]: boolean },
	action_history: { string },
	stress_test_passed: boolean,
}

export type ActionMeta = {
	internal: boolean,
	category: string,
}

export type StatePreconditionRule = {
	applies_when: string?,
	applies_when_internal: boolean?,
	require_state: { [string]: boolean },
	violation: Severity,
	penalty: number,
	msg_key: string,
}

export type SequenceRule = {
	required_prior_action: string,
	before_action: string,
	violation: Severity,
	penalty: number,
	msg_key: string,
	only_if_state: { [string]: boolean }?,
}

export type GenericMinorRule = {
	violation: Severity,
	penalty: number,
	msg_key: string,
}

export type GenericMinorRules = {
	unchecked_healthy_replace: GenericMinorRule?,
}

export type GlobalSOPRules = {
	state_preconditions: { StatePreconditionRule },
	sequence_rules: { SequenceRule },
	generic_minor_rules: GenericMinorRules?,
}

export type RedHerringEntry = {
	cue_key: string,
	wrong_action: string,
	penalty: number?,
	feedback_key: string,
}

export type StressTestReading = {
	display_out: boolean?,
	cpu_temp_load: number?,
	gpu_temp_load: number?,
	system_watt: number?,
}

export type DiagnosticReadings = {
	post_code: string,
	multimeter: string | { [string]: number },
	stress_test: string | StressTestReading,
}

export type RootCauseDef = {
	target_slot: string,
	requires_internal_power_off: boolean?,
	expected_mutation_paths: { string }?,
	required_actions: { string },
	required_order_pairs: { { string } },
	goal_state: { [string]: unknown },
	post_fix_criteria: {
		display_out: boolean?,
		max_cpu_temp_c: number?,
		max_gpu_temp_c: number?,
		require_stress_test: boolean?,
	}?,
}

export type FanMountSpec = {
	mount_id: string,
	size_mm: number,
	expected_orientation: string,
}

export type ComponentSpec = {
	category: string,
	name: string,
	socket: string?,
	supported_sockets: { string }?,
	ram_type: string?,
	form_factor: string?,
	supported_mobo_form_factors: { string }?,
	supported_psu_form_factors: { string }?,
	length_mm: number?,
	max_gpu_length_mm: number?,
	height_mm: number?,
	max_cooler_height_mm: number?,
	wattage: number?,
	tdp_watt: number?,
	has_igpu: boolean?,
	base_temp_c: number?,
	load_temp_c: number?,
	nominal_rails: {
		rail_12v: number?,
		rail_5v: number?,
		rail_3v3: number?,
	}?,
	connectors: { [string]: number }?,
	required_power_connectors: { [string]: number }?,
	fan_mounts: { FanMountSpec }?,
	tooltip_key: string?,
}

export type Violation = {
	severity: Severity,
	penalty: number,
	msg_key: string,
	is_red_herring: boolean?,
}

export type ActionEvalResult = {
	ok: boolean,
	violations: { Violation },
	total_penalty: number,
	instant_fail: boolean,
}

export type MultimeterResult = {
	powered: boolean,
	readings: { [string]: number },
}

export type CompatibilityResult = {
	ok: boolean,
	reason_key: string?,
}

export type CompletionEvalParams = {
	scenario_type: ScenarioType,
	assembly_scope: AssemblyScope,
	mode: SessionMode,
	sop_score: number,
	min_sop_score: number?,
	fatal_triggered: boolean,
	timed_out: boolean,
	state: BenchState,
	assembly_checks: { string }?,
	root_cause: RootCauseDef?,
	components: { [string]: ComponentSpec },
	diagnostic_readings: DiagnosticReadings?,
}

export type CompletionEvalResult = {
	status: SessionStatus,
	status_key: string,
	passed: boolean,
	final_score: number,
	failed_checks: { string },
	missing_actions: { string },
	fail_reason_key: string?,
	disclaimer_key: string,
}

local DEFAULT_BASE_SCORE = 100
local DEFAULT_MIN_SCORE_FLOOR = 0
local DEFAULT_MIN_PASS_SCORE = 80
local DEFAULT_RED_HERRING_PENALTY = 10
local DISCLAIMER_KEY = "UI_DISCLAIMER_NOT_CERT"

local DEFAULT_NOMINAL_RAILS: { [string]: number } = {
	ATX_24pin_12V = 12.05,
	ATX_24pin_5V = 5.02,
	ATX_24pin_3V3 = 3.31,
	EPS_8pin_12V = 12.05,
	GPU_PCIe_6plus2pin_cable = 12.05,
	GPU_board_vcore = 0.95,
}

local RAIL_GROUP_KEYS: { [string]: { string } } = {
	ATX_24pin = { "ATX_24pin_12V", "ATX_24pin_5V", "ATX_24pin_3V3" },
	EPS_8pin = { "EPS_8pin_12V" },
	GPU_PCIe_8pin = { "GPU_PCIe_6plus2pin_cable" },
}

local SOPValidator = {}

local function getStateBool(state: BenchState, key: string): boolean?
	if key == "psu_switch_on" then
		return state.psu_switch_on
	elseif key == "ac_cord_plugged" then
		return state.ac_cord_plugged
	elseif key == "standoffs_installed" then
		return state.standoffs_installed
	elseif key == "paste_applied" then
		return state.paste_applied
	elseif key == "cooler_plastic_removed" then
		return state.cooler_plastic_removed
	elseif key == "stress_test_passed" then
		return state.stress_test_passed
	end
	return nil
end

local function matchesStateCondition(state: BenchState, condition: { [string]: boolean }?): boolean
	if condition == nil then
		return true
	end
	for key, expected in condition do
		local actual = getStateBool(state, key)
		if actual ~= expected then
			return false
		end
	end
	return true
end

local function isPriorActionSatisfied(state: BenchState, priorAction: string): boolean
	if priorAction == "INSTALL_STANDOFFS" then
		local mobo = state.installed_parts.Motherboard
		return state.standoffs_installed
			or (mobo ~= nil and mobo.standoffs_ok == true)
			or state.completed_actions.INSTALL_STANDOFFS == true
	elseif priorAction == "APPLY_THERMAL_PASTE" then
		local cooler = state.installed_parts.Cooler
		return state.paste_applied
			or (cooler ~= nil and cooler.paste_applied == true)
			or state.completed_actions.APPLY_THERMAL_PASTE == true
	elseif priorAction == "REMOVE_COOLER_PLASTIC" then
		local cooler = state.installed_parts.Cooler
		return state.cooler_plastic_removed
			or (cooler ~= nil and cooler.plastic_removed == true)
			or state.completed_actions.REMOVE_COOLER_PLASTIC == true
	elseif priorAction == "PSU_OFF" then
		return not state.psu_switch_on
	elseif priorAction == "PLUG_AC" then
		return state.ac_cord_plugged
	elseif priorAction == "PSU_ON" then
		return state.psu_switch_on and state.ac_cord_plugged
	end
	return state.completed_actions[priorAction] == true
end

local function findRedHerring(actionId: string, redHerrings: { RedHerringEntry }?): RedHerringEntry?
	if redHerrings == nil then
		return nil
	end
	for _, entry in redHerrings do
		if entry.wrong_action == actionId then
			return entry
		end
	end
	return nil
end

local function isRemovalOrReplacementAction(actionId: string): boolean
	return string.sub(actionId, 1, 7) == "REMOVE_" or string.sub(actionId, 1, 8) == "REPLACE_"
end

local function isHealthyTargetedReplacement(actionId: string, targetSlot: string?, state: BenchState): boolean
	if string.sub(actionId, 1, 16) == "REPLACE_HEALTHY_" then
		return true
	end
	if targetSlot == nil or targetSlot == "" then
		return false
	end
	if not isRemovalOrReplacementAction(actionId) then
		return false
	end
	local part = state.installed_parts[targetSlot]
	if part == nil then
		return false
	end
	return (part.health or "HEALTHY") == "HEALTHY"
end

local function resolveTargetChecked(state: BenchState, targetSlot: string?): boolean
	if targetSlot == nil or targetSlot == "" then
		return true
	end
	if state.checked_targets[targetSlot] == true then
		return true
	end
	if string.sub(targetSlot, 1, 4) == "RAM_" and state.checked_targets.RAM == true then
		return true
	end
	return false
end

local function getInstalledPartField(part: InstalledPartState, prop: string): (boolean, unknown)
	if prop == "id" then
		return true, part.id
	elseif prop == "health" then
		return part.health ~= nil, part.health
	elseif prop == "installed" then
		return part.installed ~= nil, part.installed
	elseif prop == "standoffs_ok" then
		return part.standoffs_ok ~= nil, part.standoffs_ok
	elseif prop == "paste_applied" then
		return part.paste_applied ~= nil, part.paste_applied
	elseif prop == "plastic_removed" then
		return part.plastic_removed ~= nil, part.plastic_removed
	elseif prop == "seated_ok" then
		return part.seated_ok ~= nil, part.seated_ok
	elseif prop == "pcie_power_plugged" then
		return part.pcie_power_plugged ~= nil, part.pcie_power_plugged
	elseif prop == "vram_pad_ok" then
		return part.vram_pad_ok ~= nil, part.vram_pad_ok
	elseif prop == "atx24_plugged" then
		return part.atx24_plugged ~= nil, part.atx24_plugged
	elseif prop == "eps8_plugged" then
		return part.eps8_plugged ~= nil, part.eps8_plugged
	elseif prop == "fan_hub_plugged" then
		return part.fan_hub_plugged ~= nil, part.fan_hub_plugged
	elseif prop == "front_panel_plugged" then
		return part.front_panel_plugged ~= nil, part.front_panel_plugged
	elseif prop == "orientation" then
		return part.orientation ~= nil, part.orientation
	end
	return false, nil
end

local function getNestedValue(state: BenchState, dotPath: string): (boolean, unknown)
	if dotPath == "psu_switch_on" then
		return true, state.psu_switch_on
	elseif dotPath == "ac_cord_plugged" then
		return true, state.ac_cord_plugged
	elseif dotPath == "display_cable_port" then
		return true, state.display_cable_port
	end

	local parts = string.split(dotPath, ".")
	if #parts == 3 and parts[1] == "installed_parts" then
		local slot = parts[2]
		local prop = parts[3]
		local partData = state.installed_parts[slot]
		if partData == nil then
			return false, nil
		end
		return getInstalledPartField(partData, prop)
	end

	return false, nil
end

local function getInstalledByCategory(
	state: BenchState,
	components: { [string]: ComponentSpec },
	category: string
): { { slot: string, part: InstalledPartState, spec: ComponentSpec } }
	local results: { { slot: string, part: InstalledPartState, spec: ComponentSpec } } = {}
	for slot, part in state.installed_parts do
		if part.installed ~= false then
			local spec = components[part.id]
			if spec ~= nil and spec.category == category then
				table.insert(results, {
					slot = slot,
					part = part,
					spec = spec,
				})
			end
		end
	end
	return results
end

local function findFirstInstalled(
	state: BenchState,
	components: { [string]: ComponentSpec },
	category: string
): { slot: string, part: InstalledPartState, spec: ComponentSpec }?
	local list = getInstalledByCategory(state, components, category)
	if #list > 0 then
		return list[1]
	end
	return nil
end

local function listContains(list: { string }?, target: string): boolean
	if list == nil then
		return false
	end
	for _, value in list do
		if value == target then
			return true
		end
	end
	return false
end

function SOPValidator.EvaluateAction(
	actionId: string,
	targetSlot: string?,
	actionRegistry: { [string]: ActionMeta },
	sopRules: GlobalSOPRules,
	state: BenchState,
	mode: SessionMode,
	redHerrings: { RedHerringEntry }?
): ActionEvalResult
	local violations: { Violation } = {}
	local actionMeta = actionRegistry[actionId]
	local isInternal = if actionMeta ~= nil then actionMeta.internal else false

	-- 1. State-based safety preconditions evaluated against live session state
	if isInternal then
		for _, rule in sopRules.state_preconditions do
			local applies = true
			if rule.applies_when_internal == false then
				applies = false
			end
			if applies and not matchesStateCondition(state, rule.require_state) then
				table.insert(violations, {
					severity = rule.violation,
					penalty = rule.penalty,
					msg_key = rule.msg_key,
				})
			end
		end
	end

	-- 2. True physical sequence rules
	for _, seqRule in sopRules.sequence_rules do
		if seqRule.before_action == actionId then
			local conditionActive = matchesStateCondition(state, seqRule.only_if_state)
			if conditionActive and not isPriorActionSatisfied(state, seqRule.required_prior_action) then
				table.insert(violations, {
					severity = seqRule.violation,
					penalty = seqRule.penalty,
					msg_key = seqRule.msg_key,
				})
			end
		end
	end

	-- 3. Non-stacking Red Herring vs. generic unchecked healthy part replacement
	local matchedRedHerring = findRedHerring(actionId, redHerrings)
	if matchedRedHerring ~= nil then
		table.insert(violations, {
			severity = "MINOR",
			penalty = matchedRedHerring.penalty or DEFAULT_RED_HERRING_PENALTY,
			msg_key = matchedRedHerring.feedback_key,
			is_red_herring = true,
		})
	elseif
		isHealthyTargetedReplacement(actionId, targetSlot, state) and not resolveTargetChecked(state, targetSlot)
	then
		local genericRule = if sopRules.generic_minor_rules ~= nil
			then sopRules.generic_minor_rules.unchecked_healthy_replace
			else nil
		if genericRule ~= nil then
			table.insert(violations, {
				severity = genericRule.violation,
				penalty = genericRule.penalty,
				msg_key = genericRule.msg_key,
			})
		end
	end

	local totalPenalty = 0
	local instantFail = false
	for _, violation in violations do
		totalPenalty += violation.penalty
		if mode == "EXAM" and violation.severity == "FATAL" then
			instantFail = true
		end
	end

	return {
		ok = #violations == 0,
		violations = violations,
		total_penalty = totalPenalty,
		instant_fail = instantFail,
	}
end

function SOPValidator.ApplyScorePenalty(currentScore: number?, penalty: number, minFloor: number?): number
	local base = currentScore or DEFAULT_BASE_SCORE
	local floor = minFloor or DEFAULT_MIN_SCORE_FLOOR
	local nextScore = base - math.max(0, penalty)
	if nextScore < floor then
		return floor
	end
	return nextScore
end

function SOPValidator.RecordDiagnosticCheck(state: BenchState, tool: DiagnosticTool, targetSlot: string): boolean
	local upperTarget = string.upper(targetSlot)
	local isPowered = state.psu_switch_on and state.ac_cord_plugged

	local isValid = false
	if
		targetSlot == "PSU"
		or upperTarget == "ATX_24PIN"
		or upperTarget == "EPS_8PIN"
		or upperTarget == "PCIE_6PLUS2PIN"
		or string.find(upperTarget, "ATX_24PIN", 1, true) ~= nil
		or string.find(upperTarget, "EPS_8PIN", 1, true) ~= nil
		or string.find(upperTarget, "PCIE_6PLUS2PIN", 1, true) ~= nil
	then
		isValid = tool == "MULTIMETER" and isPowered
	elseif targetSlot == "GPU" or upperTarget == "DISPLAY_PORT" or targetSlot == "GPU_board_vcore" then
		if tool == "POST_CARD" or tool == "VISUAL_INSPECT" then
			isValid = true
		elseif tool == "MULTIMETER" then
			isValid = isPowered
		end
	elseif string.sub(targetSlot, 1, 3) == "RAM" or targetSlot == "Storage" then
		isValid = tool == "POST_CARD" or tool == "VISUAL_INSPECT"
	elseif targetSlot == "CPU" or targetSlot == "Cooler" or upperTarget == "VRM" then
		isValid = tool == "VISUAL_INSPECT" or tool == "STRESS_TEST" or tool == "ESP32_PROBE"
	elseif targetSlot == "Case" or targetSlot == "Motherboard" or string.sub(targetSlot, 1, 4) == "Fan_" then
		isValid = tool == "VISUAL_INSPECT" or tool == "POST_CARD"
	end

	if not isValid then
		return false
	end

	state.checked_targets[targetSlot] = true
	if string.sub(targetSlot, 1, 4) == "RAM_" then
		state.checked_targets.RAM = true
	elseif upperTarget == "ATX_24PIN" or upperTarget == "EPS_8PIN" then
		state.checked_targets.PSU = true
	elseif upperTarget == "PCIE_6PLUS2PIN" or targetSlot == "GPU_board_vcore" or upperTarget == "DISPLAY_PORT" then
		state.checked_targets.GPU = true
	end

	return true
end

function SOPValidator.ReadMultimeter(
	state: BenchState,
	diagnosticReadings: DiagnosticReadings?,
	components: { [string]: ComponentSpec },
	targetRail: string?,
	isFixed: boolean?
): MultimeterResult
	local isPowered = state.psu_switch_on and state.ac_cord_plugged
	local rawMultimeter = if diagnosticReadings ~= nil then diagnosticReadings.multimeter else "ALL_NOMINAL"

	if not isPowered then
		if targetRail ~= nil and RAIL_GROUP_KEYS[targetRail] ~= nil then
			local groupZeroed: { [string]: number } = {}
			for _, keyName in RAIL_GROUP_KEYS[targetRail] do
				groupZeroed[keyName] = 0.00
			end
			return {
				powered = false,
				readings = groupZeroed,
			}
		elseif targetRail ~= nil and targetRail ~= "" then
			return {
				powered = false,
				readings = {
					[targetRail] = 0.00,
				},
			}
		end

		local zeroed: { [string]: number } = {}
		if typeof(rawMultimeter) == "table" then
			for railName, _ in rawMultimeter do
				zeroed[railName] = 0.00
			end
		else
			for railName, _ in DEFAULT_NOMINAL_RAILS do
				zeroed[railName] = 0.00
			end
		end

		return {
			powered = false,
			readings = zeroed,
		}
	end

	local psuEntry = findFirstInstalled(state, components, "PSU")
	if isFixed ~= true and rawMultimeter == "NONE" and psuEntry == nil then
		return {
			powered = true,
			readings = {},
		}
	end

	local rails = if psuEntry ~= nil then psuEntry.spec.nominal_rails else nil
	local v12 = if rails ~= nil and rails.rail_12v ~= nil then rails.rail_12v else 12.05
	local v5 = if rails ~= nil and rails.rail_5v ~= nil then rails.rail_5v else 5.02
	local v3v3 = if rails ~= nil and rails.rail_3v3 ~= nil then rails.rail_3v3 else 3.31

	local resolved: { [string]: number } = {
		ATX_24pin_12V = v12,
		ATX_24pin_5V = v5,
		ATX_24pin_3V3 = v3v3,
		EPS_8pin_12V = v12,
		GPU_PCIe_6plus2pin_cable = v12,
		GPU_board_vcore = 0.95,
	}

	if isFixed ~= true and typeof(rawMultimeter) == "table" then
		for railName, voltage in rawMultimeter do
			resolved[railName] = voltage
		end
	end

	if targetRail ~= nil and RAIL_GROUP_KEYS[targetRail] ~= nil then
		local groupReadings: { [string]: number } = {}
		for _, keyName in RAIL_GROUP_KEYS[targetRail] do
			local value = resolved[keyName]
			groupReadings[keyName] = if value ~= nil then value else 0.00
		end
		return {
			powered = true,
			readings = groupReadings,
		}
	elseif targetRail ~= nil and targetRail ~= "" then
		local singleValue = resolved[targetRail]
		if singleValue == nil then
			singleValue = 0.00
		end
		return {
			powered = true,
			readings = {
				[targetRail] = singleValue,
			},
		}
	end

	return {
		powered = true,
		readings = resolved,
	}
end

function SOPValidator.ReadPostCode(state: BenchState, diagnosticReadings: DiagnosticReadings?, isFixed: boolean): string
	if not state.psu_switch_on or not state.ac_cord_plugged then
		return "POST_NONE"
	end
	if isFixed then
		return "POST_00"
	end
	if diagnosticReadings ~= nil and diagnosticReadings.post_code ~= "" then
		return diagnosticReadings.post_code
	end
	return "POST_00"
end

function SOPValidator.ComputeTotalTDP(state: BenchState, components: { [string]: ComponentSpec }): number
	local total = 0
	for _, part in state.installed_parts do
		if part.installed ~= false then
			local spec = components[part.id]
			if spec ~= nil and spec.tdp_watt ~= nil then
				total += spec.tdp_watt
			end
		end
	end
	return total
end

function SOPValidator.ReadStressTest(
	state: BenchState,
	diagnosticReadings: DiagnosticReadings?,
	components: { [string]: ComponentSpec },
	isFixed: boolean
): StressTestReading?
	if not state.psu_switch_on or not state.ac_cord_plugged then
		return nil
	end

	if isFixed then
		local cpuEntry = findFirstInstalled(state, components, "CPU")
		local gpuEntry = findFirstInstalled(state, components, "GPU")
		local cpuTemp = if cpuEntry ~= nil and cpuEntry.spec.load_temp_c ~= nil then cpuEntry.spec.load_temp_c else 68
		local gpuTemp = if gpuEntry ~= nil and gpuEntry.spec.load_temp_c ~= nil then gpuEntry.spec.load_temp_c else 66
		local sysWatt = SOPValidator.ComputeTotalTDP(state, components)
		return {
			display_out = true,
			cpu_temp_load = cpuTemp,
			gpu_temp_load = gpuTemp,
			system_watt = sysWatt,
		}
	end

	if diagnosticReadings == nil or typeof(diagnosticReadings.stress_test) ~= "table" then
		return nil
	end

	local raw = diagnosticReadings.stress_test :: StressTestReading
	return {
		display_out = raw.display_out,
		cpu_temp_load = raw.cpu_temp_load,
		gpu_temp_load = raw.gpu_temp_load,
		system_watt = raw.system_watt,
	}
end

function SOPValidator.PassesStressTestCriteria(reading: StressTestReading?, rootCause: RootCauseDef?): boolean
	if reading == nil or reading.display_out ~= true then
		return false
	end

	if rootCause ~= nil and rootCause.post_fix_criteria ~= nil then
		local criteria = rootCause.post_fix_criteria
		if
			criteria.max_cpu_temp_c ~= nil
			and (reading.cpu_temp_load == nil or reading.cpu_temp_load > criteria.max_cpu_temp_c)
		then
			return false
		end
		if
			criteria.max_gpu_temp_c ~= nil
			and (reading.gpu_temp_load == nil or reading.gpu_temp_load > criteria.max_gpu_temp_c)
		then
			return false
		end
	end

	return true
end

function SOPValidator.CheckCompatibility(
	state: BenchState,
	slot: string,
	componentId: string,
	components: { [string]: ComponentSpec }
): CompatibilityResult
	local spec = components[componentId]
	if spec == nil then
		return {
			ok = false,
			reason_key = "ERR_COMPAT_UNKNOWN_COMPONENT",
		}
	end

	local caseEntry = findFirstInstalled(state, components, "Case")
	local moboEntry = findFirstInstalled(state, components, "Motherboard")

	if slot == "Motherboard" or spec.category == "Motherboard" then
		if caseEntry ~= nil and spec.form_factor ~= nil then
			if not listContains(caseEntry.spec.supported_mobo_form_factors, spec.form_factor) then
				return { ok = false, reason_key = "ERR_COMPAT_MOBO_FORM_FACTOR" }
			end
		end
	elseif slot == "CPU" or spec.category == "CPU" then
		if moboEntry ~= nil and moboEntry.spec.socket ~= nil and spec.socket ~= moboEntry.spec.socket then
			return { ok = false, reason_key = "ERR_COMPAT_CPU_SOCKET" }
		end
	elseif string.sub(slot, 1, 4) == "RAM_" or spec.category == "RAM" then
		if moboEntry ~= nil and moboEntry.spec.ram_type ~= nil and spec.ram_type ~= moboEntry.spec.ram_type then
			return { ok = false, reason_key = "ERR_COMPAT_RAM_TYPE" }
		end
	elseif slot == "Cooler" or spec.category == "Cooler" then
		if moboEntry ~= nil and moboEntry.spec.socket ~= nil then
			if not listContains(spec.supported_sockets, moboEntry.spec.socket) then
				return { ok = false, reason_key = "ERR_COMPAT_COOLER_SOCKET" }
			end
		end
		if
			caseEntry ~= nil
			and caseEntry.spec.max_cooler_height_mm ~= nil
			and spec.height_mm ~= nil
			and spec.height_mm > caseEntry.spec.max_cooler_height_mm
		then
			return { ok = false, reason_key = "ERR_COMPAT_COOLER_HEIGHT" }
		end
	elseif slot == "GPU" or spec.category == "GPU" then
		if
			caseEntry ~= nil
			and caseEntry.spec.max_gpu_length_mm ~= nil
			and spec.length_mm ~= nil
			and spec.length_mm > caseEntry.spec.max_gpu_length_mm
		then
			return { ok = false, reason_key = "ERR_COMPAT_GPU_LENGTH" }
		end
	elseif slot == "PSU" or spec.category == "PSU" then
		if caseEntry ~= nil and spec.form_factor ~= nil then
			if not listContains(caseEntry.spec.supported_psu_form_factors, spec.form_factor) then
				return { ok = false, reason_key = "ERR_COMPAT_PSU_FORM_FACTOR" }
			end
		end
	end

	return { ok = true, reason_key = nil }
end

local function findActionOrderIndex(history: { string }, actionId: string, afterIndex: number): number?
	for idx = afterIndex + 1, #history do
		if history[idx] == actionId then
			return idx
		end
	end
	return nil
end

function SOPValidator.CheckRootCauseResolved(
	state: BenchState,
	rootCause: RootCauseDef,
	components: { [string]: ComponentSpec }
): (boolean, { string })
	local missing: { string } = {}

	-- 1. Check required_actions set
	for _, reqAction in rootCause.required_actions do
		if state.completed_actions[reqAction] ~= true then
			table.insert(missing, reqAction)
		end
	end

	-- 2. Check non-rigid physical order pairs
	for _, pair in rootCause.required_order_pairs do
		local firstAction = pair[1]
		local secondAction = pair[2]
		local firstIdx = findActionOrderIndex(state.action_history, firstAction, 0)
		local secondIdx = if firstIdx ~= nil
			then findActionOrderIndex(state.action_history, secondAction, firstIdx)
			else nil
		if firstIdx == nil or secondIdx == nil then
			local tag = `{firstAction}->{secondAction}`
			table.insert(missing, tag)
		end
	end

	-- 3. Check goal_state invariants
	for gKey, gVal in rootCause.goal_state do
		if gKey == "psu_wattage_tdp_rule" and typeof(gVal) == "table" then
			local rule = gVal :: { multiplier: number, base_overhead_watt: number }
			local psuEntry = findFirstInstalled(state, components, "PSU")
			local psuWatt = if psuEntry ~= nil and psuEntry.spec.wattage ~= nil then psuEntry.spec.wattage else 0
			local totalTdp = SOPValidator.ComputeTotalTDP(state, components)
			local requiredWatt = math.ceil(totalTdp * rule.multiplier + rule.base_overhead_watt)
			if psuWatt < requiredWatt then
				table.insert(missing, "PSU_WATTAGE_SUFFICIENT")
			end
		else
			local exists, currentVal = getNestedValue(state, gKey)
			if not exists or currentVal ~= gVal then
				table.insert(missing, gKey)
			end
		end
	end

	-- 4. Check post_fix_criteria
	if rootCause.post_fix_criteria ~= nil and rootCause.post_fix_criteria.require_stress_test == true then
		if not state.stress_test_passed then
			table.insert(missing, "RUN_STRESS_TEST")
		end
	end

	return #missing == 0, missing
end

local function evaluateSingleAssemblyCheck(
	checkId: string,
	state: BenchState,
	components: { [string]: ComponentSpec }
): boolean
	local caseEntry = findFirstInstalled(state, components, "Case")
	local moboEntry = findFirstInstalled(state, components, "Motherboard")
	local cpuEntry = findFirstInstalled(state, components, "CPU")
	local coolerEntry = findFirstInstalled(state, components, "Cooler")
	local gpuEntry = findFirstInstalled(state, components, "GPU")
	local storageEntry = findFirstInstalled(state, components, "Storage")
	local psuEntry = findFirstInstalled(state, components, "PSU")

	if checkId == "standoffs" then
		return caseEntry ~= nil
			and (state.standoffs_installed or (moboEntry ~= nil and moboEntry.part.standoffs_ok == true))
	elseif checkId == "mobo_mounted" then
		return moboEntry ~= nil
	elseif checkId == "cpu_seated" then
		return cpuEntry ~= nil and moboEntry ~= nil and cpuEntry.spec.socket == moboEntry.spec.socket
	elseif checkId == "cooler_plastic_removed" then
		return coolerEntry ~= nil and (coolerEntry.part.plastic_removed == true or state.cooler_plastic_removed)
	elseif checkId == "thermal_paste_applied" then
		return coolerEntry ~= nil and (coolerEntry.part.paste_applied == true or state.paste_applied)
	elseif checkId == "cooler_mounted" then
		return coolerEntry ~= nil
	elseif checkId == "dual_channel_ram" then
		local ramA2 = state.installed_parts.RAM_A2
		local ramB2 = state.installed_parts.RAM_B2
		local ramA1 = state.installed_parts.RAM_A1
		local ramB1 = state.installed_parts.RAM_B1
		local pairA2B2 = ramA2 ~= nil
			and ramA2.installed ~= false
			and ramA2.seated_ok ~= false
			and ramB2 ~= nil
			and ramB2.installed ~= false
			and ramB2.seated_ok ~= false
		local pairA1B1 = ramA1 ~= nil
			and ramA1.installed ~= false
			and ramA1.seated_ok ~= false
			and ramB1 ~= nil
			and ramB1.installed ~= false
			and ramB1.seated_ok ~= false
		return pairA2B2 or pairA1B1
	elseif checkId == "gpu_seated" then
		return gpuEntry ~= nil
	elseif checkId == "storage_installed" then
		return storageEntry ~= nil
	elseif checkId == "psu_mounted" then
		return psuEntry ~= nil
	elseif checkId == "atx24_plugged" then
		return psuEntry ~= nil and psuEntry.part.atx24_plugged == true
	elseif checkId == "eps8_plugged" then
		return psuEntry ~= nil and psuEntry.part.eps8_plugged == true
	elseif checkId == "pcie_gpu_plugged" then
		if gpuEntry == nil then
			return false
		end
		local reqConnectors = gpuEntry.spec.required_power_connectors
		if reqConnectors ~= nil and (reqConnectors.PCIe_6plus2pin or 0) > 0 then
			return gpuEntry.part.pcie_power_plugged == true
		end
		return true
	elseif checkId == "fan_airflow" then
		local fans = getInstalledByCategory(state, components, "CaseFan")
		if #fans == 0 or caseEntry == nil or caseEntry.spec.fan_mounts == nil then
			return false
		end
		local expectedByMount: { [string]: string } = {}
		for _, mount in caseEntry.spec.fan_mounts do
			expectedByMount[mount.mount_id] = mount.expected_orientation
		end
		for _, fan in fans do
			local mountId = string.gsub(fan.slot, "^Fan_", "")
			local expectedOrient = expectedByMount[mountId]
			if expectedOrient ~= nil and fan.part.orientation ~= expectedOrient then
				return false
			end
		end
		return true
	elseif checkId == "fan_hub_connected" then
		return caseEntry ~= nil and caseEntry.part.fan_hub_plugged == true
	elseif checkId == "front_panel_wired" then
		return caseEntry ~= nil and caseEntry.part.front_panel_plugged == true
	elseif checkId == "display_cable_gpu" then
		return gpuEntry ~= nil and (state.display_cable_port == "GPU_HDMI" or state.display_cable_port == "GPU_DP")
	elseif checkId == "post_boot_ok" then
		return psuEntry ~= nil and state.psu_switch_on and state.ac_cord_plugged and state.stress_test_passed
	end

	return false
end

local CHECK_FAIL_KEY_MAP: { [string]: string } = {
	standoffs = "CHK_FAIL_STANDOFFS",
	mobo_mounted = "CHK_FAIL_MOBO_MOUNTED",
	cpu_seated = "CHK_FAIL_CPU_SEATED",
	cooler_plastic_removed = "CHK_FAIL_COOLER_PLASTIC_REMOVED",
	thermal_paste_applied = "CHK_FAIL_THERMAL_PASTE_APPLIED",
	cooler_mounted = "CHK_FAIL_COOLER_MOUNTED",
	dual_channel_ram = "CHK_FAIL_DUAL_CHANNEL_RAM",
	gpu_seated = "CHK_FAIL_GPU_SEATED",
	storage_installed = "CHK_FAIL_STORAGE_INSTALLED",
	psu_mounted = "CHK_FAIL_PSU_MOUNTED",
	atx24_plugged = "CHK_FAIL_ATX24_PLUGGED",
	eps8_plugged = "CHK_FAIL_EPS8_PLUGGED",
	pcie_gpu_plugged = "CHK_FAIL_PCIE_GPU_PLUGGED",
	fan_airflow = "CHK_FAIL_FAN_AIRFLOW",
	fan_hub_connected = "CHK_FAIL_FAN_HUB_CONNECTED",
	front_panel_wired = "CHK_FAIL_FRONT_PANEL_WIRED",
	display_cable_gpu = "CHK_FAIL_DISPLAY_CABLE_GPU",
	post_boot_ok = "CHK_FAIL_POST_BOOT_OK",
}

function SOPValidator.EvaluateAssemblyChecks(
	state: BenchState,
	checkIds: { string },
	components: { [string]: ComponentSpec },
	assemblyScope: AssemblyScope
): (boolean, { string })
	local failedKeys: { string } = {}
	for _, checkId in checkIds do
		-- PARTIAL assemblies do not execute power-on/POST checks
		if assemblyScope == "PARTIAL" and checkId == "post_boot_ok" then
			continue
		end
		if not evaluateSingleAssemblyCheck(checkId, state, components) then
			table.insert(failedKeys, CHECK_FAIL_KEY_MAP[checkId] or `CHK_FAIL_{string.upper(checkId)}`)
		end
	end
	return #failedKeys == 0, failedKeys
end

function SOPValidator.EvaluateCompletion(params: CompletionEvalParams): CompletionEvalResult
	local minPassScore = params.min_sop_score or DEFAULT_MIN_PASS_SCORE
	local finalScore = math.max(DEFAULT_MIN_SCORE_FLOOR, params.sop_score)

	if params.mode == "EXAM" and (params.fatal_triggered or params.timed_out) then
		return {
			status = "FAILED_EXAM",
			status_key = "UI_STATUS_FAILED_EXAM",
			passed = false,
			final_score = finalScore,
			failed_checks = {},
			missing_actions = {},
			fail_reason_key = if params.timed_out then "UI_EXAM_FAIL_TIMEOUT" else "UI_EXAM_FAIL_FATAL",
			disclaimer_key = DISCLAIMER_KEY,
		}
	end

	local criteriaOk = false
	local failedChecks: { string } = {}
	local missingActions: { string } = {}

	if params.scenario_type == "ASSEMBLY" then
		local checks = params.assembly_checks or {}
		local checksOk, failed =
			SOPValidator.EvaluateAssemblyChecks(params.state, checks, params.components, params.assembly_scope)
		criteriaOk = checksOk
		failedChecks = failed
	elseif params.scenario_type == "TROUBLESHOOT" then
		if params.root_cause ~= nil then
			local resolved, missing =
				SOPValidator.CheckRootCauseResolved(params.state, params.root_cause, params.components)
			criteriaOk = resolved
			missingActions = missing
		end
	end

	local passed = criteriaOk and finalScore >= minPassScore and not params.fatal_triggered
	local status: SessionStatus = if passed then "PASSED" else "FAILED"
	local statusKey = if passed then "UI_STATUS_PASSED" else "UI_STATUS_FAILED"

	return {
		status = status,
		status_key = statusKey,
		passed = passed,
		final_score = finalScore,
		failed_checks = failedChecks,
		missing_actions = missingActions,
		disclaimer_key = DISCLAIMER_KEY,
	}
end

local SLOT_TO_MODEL_NAME: { [string]: string } = {
	Case = "Mesh_PC_Case",
	Motherboard = "Mesh_PC_Motherboard",
	PSU = "Mesh_PC_PSU",
	GPU = "Mesh_PC_GPU",
	CPU = "Mesh_PC_CPU",
	Cooler = "Mesh_PC_Cooler",
	RAM_A1 = "Mesh_PC_RAM",
	RAM_A2 = "Mesh_PC_RAM",
	RAM_B1 = "Mesh_PC_RAM",
	RAM_B2 = "Mesh_PC_RAM",
	Storage = "Mesh_PC_Storage",
}

local CATEGORY_TO_ACTION_AND_SLOTS: { [string]: { action: string, slots: { string }, model: string? } } = {
	Case = { action = "INSTALL_CASE", slots = { "Case" }, model = "Mesh_PC_Case" },
	Motherboard = { action = "INSTALL_MOBO", slots = { "Motherboard" }, model = "Mesh_PC_Motherboard" },
	CPU = { action = "INSTALL_CPU", slots = { "CPU" }, model = "Mesh_PC_CPU" },
	Cooler = { action = "INSTALL_COOLER", slots = { "Cooler" }, model = "Mesh_PC_Cooler" },
	RAM = { action = "INSTALL_RAM", slots = { "RAM_A2", "RAM_B2", "RAM_A1", "RAM_B1" }, model = "Mesh_PC_RAM" },
	GPU = { action = "INSTALL_GPU", slots = { "GPU" }, model = "Mesh_PC_GPU" },
	Storage = { action = "INSTALL_STORAGE", slots = { "Storage" }, model = "Mesh_PC_Storage" },
	PSU = { action = "INSTALL_PSU", slots = { "PSU" }, model = "Mesh_PC_PSU" },
	CaseFan = {
		action = "INSTALL_CASE_FAN",
		slots = { "Fan_FRONT_1", "Fan_FRONT_2", "Fan_REAR_1", "Fan_TOP_1" },
		model = nil,
	},
}

local ACTION_ALLOWED_SLOTS: { [string]: { string } } = {
	INSTALL_CASE = { "Case" },
	INSTALL_STANDOFFS = { "Case" },
	PLUG_FAN_HUB = { "Case" },
	PLUG_FRONT_PANEL = { "Case" },
	INSTALL_MOBO = { "Motherboard" },
	INSTALL_CPU = { "CPU" },
	REMOVE_CPU = { "CPU" },
	INSTALL_COOLER = { "Cooler" },
	REMOVE_COOLER = { "Cooler" },
	APPLY_THERMAL_PASTE = { "Cooler" },
	REMOVE_COOLER_PLASTIC = { "Cooler" },
	INSTALL_RAM = { "RAM_A2", "RAM_B2", "RAM_A1", "RAM_B1" },
	REMOVE_RAM = { "RAM_A2", "RAM_B2", "RAM_A1", "RAM_B1" },
	INSTALL_GPU = { "GPU" },
	REMOVE_GPU = { "GPU" },
	PLUG_PCIE_6PLUS2PIN = { "GPU" },
	UNPLUG_PCIE_6PLUS2PIN = { "GPU" },
	INSTALL_STORAGE = { "Storage" },
	REMOVE_STORAGE = { "Storage" },
	INSTALL_PSU = { "PSU" },
	REMOVE_PSU = { "PSU" },
	PLUG_ATX_24PIN = { "PSU" },
	UNPLUG_ATX_24PIN = { "PSU" },
	PLUG_EPS_8PIN = { "PSU" },
	UNPLUG_EPS_8PIN = { "PSU" },
	INSTALL_CASE_FAN = { "Fan_FRONT_1", "Fan_FRONT_2", "Fan_REAR_1", "Fan_TOP_1" },
	CONNECT_DISPLAY = { "DISPLAY_PORT" },
}

function SOPValidator.IsSlotValidForAction(actionId: string, slot: string, componentCategory: string?): boolean
	local allowed = ACTION_ALLOWED_SLOTS[actionId]
	if allowed ~= nil then
		if slot == "" or not listContains(allowed, slot) then
			return false
		end
		if componentCategory ~= nil then
			local catEntry = CATEGORY_TO_ACTION_AND_SLOTS[componentCategory]
			if catEntry == nil or not listContains(catEntry.slots, slot) then
				return false
			end
		end
		return true
	end
	return true
end

local function inferCategoryFromId(componentId: string): string?
	local lower = string.lower(componentId)
	if string.sub(lower, 1, 5) == "case_" then
		return "Case"
	elseif string.sub(lower, 1, 5) == "mobo_" then
		return "Motherboard"
	elseif string.sub(lower, 1, 4) == "cpu_" then
		return "CPU"
	elseif string.sub(lower, 1, 7) == "cooler_" then
		return "Cooler"
	elseif string.sub(lower, 1, 4) == "ram_" then
		return "RAM"
	elseif string.sub(lower, 1, 4) == "gpu_" then
		return "GPU"
	elseif string.sub(lower, 1, 4) == "ssd_" then
		return "Storage"
	elseif string.sub(lower, 1, 4) == "psu_" then
		return "PSU"
	elseif string.sub(lower, 1, 4) == "fan_" then
		return "CaseFan"
	end
	return nil
end

function SOPValidator.CreateEmptyBenchState(): BenchState
	return {
		psu_switch_on = false,
		ac_cord_plugged = false,
		display_cable_port = "UNPLUGGED",
		tray_parts = {},
		bench_spare_parts = {},
		installed_parts = {},
		standoffs_installed = false,
		paste_applied = false,
		cooler_plastic_removed = false,
		checked_targets = {},
		completed_actions = {},
		action_history = {},
		stress_test_passed = false,
	}
end

function SOPValidator.GetModelNameForSlotOrComponent(slotName: string, componentId: string?): string?
	local bySlot = SLOT_TO_MODEL_NAME[slotName]
	if bySlot ~= nil then
		return bySlot
	end
	if componentId ~= nil and componentId ~= "" then
		local cat = inferCategoryFromId(componentId)
		if cat ~= nil and CATEGORY_TO_ACTION_AND_SLOTS[cat] ~= nil then
			return CATEGORY_TO_ACTION_AND_SLOTS[cat].model
		end
	end
	return nil
end

function SOPValidator.InferActionAndSlotForComponent(
	componentId: string,
	category: string?,
	state: BenchState?
): (string?, string?)
	local resolvedCategory = category or inferCategoryFromId(componentId)
	if resolvedCategory == nil then
		return nil, nil
	end
	local entry = CATEGORY_TO_ACTION_AND_SLOTS[resolvedCategory]
	if entry == nil then
		return nil, nil
	end
	if state ~= nil then
		for _, candidateSlot in entry.slots do
			local existing = state.installed_parts[candidateSlot]
			if existing == nil or existing.installed == false then
				return entry.action, candidateSlot
			end
		end
	end
	return entry.action, entry.slots[1]
end

return table.freeze(SOPValidator)
