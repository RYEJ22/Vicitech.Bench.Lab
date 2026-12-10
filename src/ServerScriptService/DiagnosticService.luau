--!strict
--[[
	DiagnosticService (ServerScriptService/DiagnosticService)
	Server-authoritative hardware diagnostic evaluation for Phase 3.1:
	Visual Inspect (Kaca Pembesar), POST Card (2-digit LED + beep), and Multimeter (strict 0.00V rule).
	Keeps all scenario fault states and expected readings strictly on the server.
]]

local ServerStorage = game:GetService("ServerStorage")

local ServerModules = ServerStorage:WaitForChild("ServerModules")
local SOPValidator = require(ServerModules:WaitForChild("SOPValidator"))
local SessionManager = require(ServerModules:WaitForChild("SessionManager"))

export type MultimeterEntry = {
	rail_key: string,
	label: string,
	voltage: number,
	formatted: string,
}

export type VisualClueReport = {
	slot: string,
	fault_detected: boolean,
	clue_key: string,
}

export type PostCardReport = {
	powered: boolean,
	display_code: string,
	beep_key: string,
	meaning_key: string,
}

export type MultimeterReport = {
	powered: boolean,
	rail_group: string,
	status_key: string,
	entries: { MultimeterEntry },
}

export type DiagnosticToolResponse = {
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
	stress_test: SOPValidator.StressTestReading?,
	visual_clue: VisualClueReport?,
	post_report: PostCardReport?,
	multimeter_report: MultimeterReport?,
}

type RailSpec = {
	key: string,
	label: string,
}

local RAIL_GROUPS: { [string]: { RailSpec } } = {
	ATX_24pin = {
		{ key = "ATX_24pin_12V", label = "ATX 24-Pin (+12V)" },
		{ key = "ATX_24pin_5V", label = "ATX 24-Pin (+5V)" },
		{ key = "ATX_24pin_3V3", label = "ATX 24-Pin (+3.3V)" },
	},
	EPS_8pin = {
		{ key = "EPS_8pin_12V", label = "CPU EPS 8-Pin (+12V)" },
	},
	GPU_PCIe_8pin = {
		{ key = "GPU_PCIe_6plus2pin_cable", label = "GPU PCIe 6+2 Pin (+12V)" },
	},
}

local DiagnosticService = {}

local function findInstalled(state: SOPValidator.BenchState, slotName: string): SOPValidator.InstalledPartState?
	local part = state.installed_parts[slotName]
	if part ~= nil and part.installed ~= false then
		return part
	end
	return nil
end

local function findFirstRAM(state: SOPValidator.BenchState): SOPValidator.InstalledPartState?
	for _, slotName in { "RAM_A2", "RAM_B2", "RAM_A1", "RAM_B1" } do
		local part = findInstalled(state, slotName)
		if part ~= nil then
			return part
		end
	end
	return nil
end

local function isHealthyPart(part: SOPValidator.InstalledPartState?): boolean
	return part ~= nil and (part.health == nil or part.health == "HEALTHY")
end

local function evaluateVisualInspect(state: SOPValidator.BenchState, targetSlot: string): (boolean, string)
	local part = findInstalled(state, targetSlot)
	if part == nil then
		return false, "DIAG_VISUAL_SLOT_EMPTY"
	end

	local isDamaged = part.health ~= nil and part.health ~= "HEALTHY"
	if targetSlot == "CPU" and isDamaged then
		return true, "DIAG_VISUAL_CPU_BENT_PINS"
	elseif targetSlot == "Motherboard" and isDamaged then
		return true, "DIAG_VISUAL_BULGING_CAPS"
	elseif isDamaged then
		return true, "DIAG_VISUAL_COMPONENT_DAMAGED"
	elseif targetSlot == "Motherboard" and part.standoffs_ok == false then
		return true, "DIAG_VISUAL_NO_STANDOFFS"
	elseif targetSlot == "Cooler" and part.plastic_removed == false then
		return true, "DIAG_VISUAL_COOLER_PLASTIC"
	elseif targetSlot == "Cooler" and part.paste_applied == false then
		return true, "DIAG_VISUAL_NO_PASTE"
	elseif string.sub(targetSlot, 1, 4) == "RAM_" and part.seated_ok == false then
		return true, "DIAG_VISUAL_RAM_LOOSE"
	elseif targetSlot == "GPU" and part.pcie_power_plugged == false then
		return true, "DIAG_VISUAL_GPU_NO_PCIE_PWR"
	end

	return false, "DIAG_VISUAL_NORMAL"
end

local function evaluatePostCard(
	state: SOPValidator.BenchState,
	basePostCode: string?,
	components: { [string]: SOPValidator.ComponentSpec }
): (boolean, string, string, string)
	local isPowered = state.ac_cord_plugged and state.psu_switch_on
	if not isPowered then
		return false, "--", "DIAG_POST_BEEP_NONE", "DIAG_POST_NO_POWER"
	end

	local psuPart = findInstalled(state, "PSU")
	local moboPart = findInstalled(state, "Motherboard")
	local cpuPart = findInstalled(state, "CPU")
	local ramPart = findFirstRAM(state)
	local gpuPart = findInstalled(state, "GPU")

	if not isHealthyPart(psuPart) or not isHealthyPart(moboPart) or not isHealthyPart(cpuPart) then
		return true, "00", "DIAG_POST_BEEP_NONE", "DIAG_POST_CODE_00"
	end

	if ramPart == nil or not isHealthyPart(ramPart) or ramPart.seated_ok == false or basePostCode == "POST_55" then
		return true, "55", "DIAG_POST_BEEP_3_LONG", "DIAG_POST_CODE_55"
	end

	local cpuSpec = if cpuPart ~= nil then components[cpuPart.id] else nil
	local hasIgpu = cpuSpec ~= nil and cpuSpec.has_igpu == true
	if
		basePostCode == "POST_d6"
		or (not hasIgpu and gpuPart == nil)
		or (gpuPart ~= nil and not isHealthyPart(gpuPart))
	then
		return true, "d6", "DIAG_POST_BEEP_1L_3S", "DIAG_POST_CODE_D6"
	end

	return true, "A0", "DIAG_POST_BEEP_1_SHORT", "DIAG_POST_CODE_A0"
end

local function resolveRailGroup(targetSlot: string, railKey: string?): string
	if railKey ~= nil and RAIL_GROUPS[railKey] ~= nil then
		return railKey
	end
	if targetSlot == "CPU" then
		return "EPS_8pin"
	elseif targetSlot == "GPU" then
		return "GPU_PCIe_8pin"
	end
	return "ATX_24pin"
end

local function evaluateMultimeter(
	state: SOPValidator.BenchState,
	targetSlot: string,
	railKey: string?,
	readings: { [string]: number }?
): (boolean, string, string, { MultimeterEntry })
	local railGroup = resolveRailGroup(targetSlot, railKey)
	local specs = RAIL_GROUPS[railGroup]
	local isPowered = state.ac_cord_plugged and state.psu_switch_on
	local psuPart = findInstalled(state, "PSU")

	local entries: { MultimeterEntry } = {}
	if not isPowered then
		for _, spec in specs do
			table.insert(entries, {
				rail_key = spec.key,
				label = spec.label,
				voltage = 0.00,
				formatted = "0.00 V",
			})
		end
		return false, railGroup, "DIAG_MM_UNPOWERED_SAFE", entries
	end

	if not isHealthyPart(psuPart) then
		for _, spec in specs do
			table.insert(entries, {
				rail_key = spec.key,
				label = spec.label,
				voltage = 0.00,
				formatted = "0.00 V",
			})
		end
		return true, railGroup, "DIAG_MM_ZERO_FAULT", entries
	end

	local anyZero = false
	for _, spec in specs do
		local rawVoltage = if readings ~= nil and typeof(readings[spec.key]) == "number"
			then readings[spec.key]
			else 0.00
		if rawVoltage <= 0.01 then
			anyZero = true
		end
		table.insert(entries, {
			rail_key = spec.key,
			label = spec.label,
			voltage = rawVoltage,
			formatted = string.format("%.2f V", rawVoltage),
		})
	end

	local statusKey = if anyZero then "DIAG_MM_ZERO_FAULT" else "DIAG_MM_NOMINAL"
	return true, railGroup, statusKey, entries
end

function DiagnosticService.EvaluateTool(
	player: Player,
	tool: SOPValidator.DiagnosticTool,
	targetSlot: string,
	railKey: string?
): DiagnosticToolResponse
	local dispatchRailKey = if tool == "MULTIMETER" then nil else railKey
	local baseResult = SessionManager.HandleDiagnostic(player, tool, targetSlot, dispatchRailKey)
	if baseResult.ok ~= true then
		return {
			ok = false,
			err_key = baseResult.err_key,
			tool = baseResult.tool,
			target_slot = baseResult.target_slot,
			sop_score = baseResult.sop_score,
			status = baseResult.status,
			instant_fail = baseResult.instant_fail,
			fail_reason_key = baseResult.fail_reason_key,
			violations = baseResult.violations,
			violation_log = baseResult.violation_log,
			disclaimer_key = baseResult.disclaimer_key,
		}
	end

	local session = SessionManager.GetActiveSession(player)
	local scenario = SessionManager.GetActiveScenario(player)
	if session == nil or scenario == nil then
		return {
			ok = baseResult.ok,
			err_key = baseResult.err_key,
			tool = baseResult.tool,
			target_slot = baseResult.target_slot,
			sop_score = baseResult.sop_score,
			violations = baseResult.violations,
		}
	end

	if tool == "VISUAL_INSPECT" then
		local faultDetected, clueKey = evaluateVisualInspect(session.state, targetSlot)
		return {
			ok = true,
			tool = tool,
			target_slot = targetSlot,
			sop_score = baseResult.sop_score,
			violations = baseResult.violations,
			visual_clue = {
				slot = targetSlot,
				fault_detected = faultDetected,
				clue_key = clueKey,
			},
		}
	elseif tool == "POST_CARD" then
		local powered, displayCode, beepKey, meaningKey =
			evaluatePostCard(session.state, baseResult.post_code, SessionManager.GetComponentsCatalog())
		return {
			ok = true,
			tool = tool,
			target_slot = targetSlot,
			sop_score = baseResult.sop_score,
			violations = baseResult.violations,
			post_report = {
				powered = powered,
				display_code = displayCode,
				beep_key = beepKey,
				meaning_key = meaningKey,
			},
		}
	elseif tool == "MULTIMETER" then
		local rawReadings = if baseResult.multimeter ~= nil then baseResult.multimeter.readings else nil
		local powered, railGroup, statusKey, entries =
			evaluateMultimeter(session.state, targetSlot, railKey, rawReadings)
		return {
			ok = true,
			tool = tool,
			target_slot = targetSlot,
			sop_score = baseResult.sop_score,
			violations = baseResult.violations,
			multimeter_report = {
				powered = powered,
				rail_group = railGroup,
				status_key = statusKey,
				entries = entries,
			},
		}
	end

	return {
		ok = baseResult.ok,
		err_key = baseResult.err_key,
		tool = baseResult.tool,
		target_slot = baseResult.target_slot,
		sop_score = baseResult.sop_score,
		violations = baseResult.violations,
		stress_test = baseResult.stress_test,
	}
end

return table.freeze(DiagnosticService)
