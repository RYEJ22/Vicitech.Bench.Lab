--!strict
--[[
	QA_Checkpoint1 (ServerScriptService/QA_Checkpoint1.server.luau)
	Automated Studio Playtest/Run QA suite using Roblox TestService for Phase 3.2 / Checkpoint #1.
	Guarded by TestService.Enabled so it runs strictly in Studio test environments and never in live servers.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TestService = game:GetService("TestService")
local Workspace = game:GetService("Workspace")

if not TestService.Enabled then
	return
end

local DiagnosticService = require(script.Parent:WaitForChild("DiagnosticService"))
local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))
local ServerModules = ServerStorage:WaitForChild("ServerModules")
local SessionManager = require(ServerModules:WaitForChild("SessionManager"))

local testService = TestService :: any

local function createMockPlayer(userId: number): Player
	local attributes: { [string]: any } = {}
	local mock = {
		UserId = userId,
		Name = `QA_MockPlayer_{math.abs(userId)}`,
		Parent = nil,
		SetAttribute = function(_self: any, key: string, value: any)
			attributes[key] = value
		end,
		GetAttribute = function(_self: any, key: string): any
			return attributes[key]
		end,
	}
	return (mock :: any) :: Player
end

local function cleanupMockPlayer(player: Player)
	SessionManager.EndSession(player)
	SessionManager.ClearPlayerProgress(player)
	PlayerDataService.SavePlayerOnLeave(player)
end

-- Suite 1: Data Integrity (FREE_01 - FREE_20 + ServerStorage RootCauses + Persistence Schema)
local dataSuite = testService:RegisterSuite("Checkpoint1_DataIntegrity", {
	Tags = { "checkpoint1", "data" },
	TimeoutSec = 15,
})

dataSuite:RegisterTest("Verify FREE_01..FREE_20 and Localization Integrity", function(test: any)
	local srvData = ServerStorage:FindFirstChild("Data")
	local repData = ReplicatedStorage:FindFirstChild("Data")
	test:Require(srvData ~= nil, "ServerStorage/Data folder must exist")
	test:Require(repData ~= nil, "ReplicatedStorage/Data folder must exist")

	local scenariosMod = srvData:FindFirstChild("Scenarios")
	local rootCausesMod = srvData:FindFirstChild("RootCauses")
	local baseBuildsMod = srvData:FindFirstChild("BaseBuilds")
	local locMod = repData:FindFirstChild("LocalizationStrings")
	test:Require(scenariosMod ~= nil and scenariosMod:IsA("ModuleScript"), "Scenarios ModuleScript missing")
	test:Require(rootCausesMod ~= nil and rootCausesMod:IsA("ModuleScript"), "RootCauses ModuleScript missing")
	test:Require(baseBuildsMod ~= nil and baseBuildsMod:IsA("ModuleScript"), "BaseBuilds ModuleScript missing")
	test:Require(locMod ~= nil and locMod:IsA("ModuleScript"), "LocalizationStrings ModuleScript missing")

	local scenarios = require(scenariosMod) :: { [string]: any }
	local rootCauses = require(rootCausesMod) :: { [string]: any }
	local baseBuilds = require(baseBuildsMod) :: { [string]: any }
	local loc = require(locMod) :: { [string]: string }

	for i = 1, 20 do
		local sid = string.format("FREE_%02d", i)
		local sc = scenarios[sid]
		test:Require(sc ~= nil, `Scenario {sid} must exist in ServerStorage/Data/Scenarios`)
		test:Check(
			typeof(sc.base_build_id) == "string" and baseBuilds[sc.base_build_id] ~= nil,
			`{sid} references invalid base_build_id`
		)
		if i <= 10 then
			test:Check(sc.scenario_type == "ASSEMBLY", `{sid} must have scenario_type ASSEMBLY`)
			test:Check(
				typeof(sc.assembly_checks) == "table" and #sc.assembly_checks > 0,
				`{sid} ASSEMBLY must define assembly_checks`
			)
		else
			test:Check(sc.scenario_type == "TROUBLESHOOT", `{sid} must have scenario_type TROUBLESHOOT`)
			test:Check(
				typeof(sc.root_cause_id) == "string" and rootCauses[sc.root_cause_id] ~= nil,
				`{sid} missing valid root_cause_id`
			)
			if typeof(sc.red_herrings) == "table" then
				for _, rh in sc.red_herrings do
					test:Check(
						typeof(loc[rh.cue_key]) == "string" and loc[rh.cue_key] ~= "",
						`{sid} missing red herring cue_key`
					)
					test:Check(
						typeof(loc[rh.feedback_key]) == "string" and loc[rh.feedback_key] ~= "",
						`{sid} missing red herring feedback_key`
					)
				end
			end
		end
		test:Check(typeof(loc[sc.title_key]) == "string" and loc[sc.title_key] ~= "", `{sid} missing title_key`)
		test:Check(typeof(loc[sc.symptom_key]) == "string" and loc[sc.symptom_key] ~= "", `{sid} missing symptom_key`)
		test:Check(
			typeof(loc[sc.edu_summary_key]) == "string" and loc[sc.edu_summary_key] ~= "",
			`{sid} missing edu_summary_key`
		)
	end
end)

dataSuite:RegisterTest("Verify PlayerDataService Schema, RecordResult, and No Pass Caching", function(test: any)
	local mockPlayer = createMockPlayer(-99004)
	local profile = PlayerDataService.LoadProfile(mockPlayer)

	test:Require(profile ~= nil, "LoadProfile must return a profile table")
	test:Check(profile.schema_version == 1, "Profile schema_version must be 1")
	test:Check(PlayerDataService.IsLoaded(mockPlayer) == false, "Offline/negative UserId must keep IsLoaded == false")

	local recFree = PlayerDataService.RecordScenarioResult(mockPlayer, "FREE_01", "PRACTICE", 92, true, 1)
	test:Check(recFree.bestScore == 92, "RecordScenarioResult must capture bestScore")
	test:Check(recFree.passedFree == true, "RecordScenarioResult must set passedFree on PRACTICE pass")
	test:Check(recFree.passedExam == false, "passedExam must stay false until EXAM pass")
	test:Check(recFree.attempts == 1, "attempts must increment to 1")

	local recExam = PlayerDataService.RecordScenarioResult(mockPlayer, "FREE_01", "EXAM", 100, true, 0)
	test:Check(recExam.bestScore == 100, "bestScore must update to higher score")
	test:Check(
		recExam.passedFree == true and recExam.passedExam == true,
		"Both passedFree and passedExam should be true"
	)
	test:Check(recExam.attempts == 2, "attempts must increment to 2")

	local rawMap = profile :: { [string]: any }
	test:Check(
		rawMap.pro_pass_owned == nil and rawMap.trial_active == nil,
		"Profile must never cache Pass/Trial status"
	)

	cleanupMockPlayer(mockPlayer)
end)

-- Suite 2: Diagnostic Tools & Strict 0.00V Rule
local diagSuite = testService:RegisterSuite("Checkpoint1_DiagnosticTools", {
	Tags = { "checkpoint1", "diagnostics" },
	TimeoutSec = 20,
})

diagSuite:RegisterTest("Multimeter Enforces Strict 0.00V Rule When Unpowered", function(test: any)
	local mockPlayer = createMockPlayer(-99001)
	local initRes = SessionManager.StartSession(mockPlayer, "FREE_05", "PRACTICE")
	test:Require(initRes.ok == true, "Failed to start FREE_05 for Multimeter test")

	for _, railGroup in { "ATX_24pin", "EPS_8pin", "GPU_PCIe_8pin" } do
		local mmRes = DiagnosticService.EvaluateTool(mockPlayer, "MULTIMETER", "PSU", railGroup)
		test:Require(mmRes.ok == true and mmRes.multimeter_report ~= nil, `Multimeter call failed for {railGroup}`)
		test:Check(mmRes.multimeter_report.powered == false, `{railGroup} must report unpowered while AC/PSU OFF`)
		for _, entry in mmRes.multimeter_report.entries do
			test:Check(entry.voltage == 0, `{railGroup}:{entry.rail_key} must strictly return 0.00V when unpowered`)
		end
	end

	SessionManager.HandleAction(mockPlayer, "INSTALL_CASE", "Case", "case_matx_airflow")
	SessionManager.HandleAction(mockPlayer, "INSTALL_PSU", "PSU", "psu_550w_bronze")
	SessionManager.HandleAction(mockPlayer, "PLUG_AC")
	SessionManager.HandleAction(mockPlayer, "PSU_ON")

	local poweredMM = DiagnosticService.EvaluateTool(mockPlayer, "MULTIMETER", "PSU", "ATX_24pin")
	test:Require(poweredMM.ok == true and poweredMM.multimeter_report ~= nil, "Powered Multimeter read failed")
	test:Check(poweredMM.multimeter_report.powered == true, "Multimeter must report powered when AC + PSU ON")
	local found12V = false
	for _, entry in poweredMM.multimeter_report.entries do
		if entry.rail_key == "ATX_24pin_12V" and entry.voltage > 11.0 then
			found12V = true
		end
	end
	test:Check(found12V, "Powered ATX_24pin_12V rail must return > 11.0V nominal voltage")

	cleanupMockPlayer(mockPlayer)
end)

diagSuite:RegisterTest("Visual Inspect & POST Card Match Scenario State Across FREE_01..FREE_10", function(test: any)
	local mockPlayer = createMockPlayer(-99002)

	for i = 1, 10 do
		local sid = string.format("FREE_%02d", i)
		local initRes = SessionManager.StartSession(mockPlayer, sid, "PRACTICE")
		test:Require(initRes.ok == true, `StartSession failed for {sid}`)

		local unpoweredPost = DiagnosticService.EvaluateTool(mockPlayer, "POST_CARD", "Motherboard")
		test:Require(unpoweredPost.ok == true and unpoweredPost.post_report ~= nil, `{sid} unpowered POST failed`)
		test:Check(unpoweredPost.post_report.display_code == "--", `{sid} unpowered POST code should be --`)

		local emptyVis = DiagnosticService.EvaluateTool(mockPlayer, "VISUAL_INSPECT", "Motherboard")
		test:Require(emptyVis.ok == true and emptyVis.visual_clue ~= nil, `{sid} empty Visual Inspect failed`)
		test:Check(
			emptyVis.visual_clue.clue_key == "DIAG_VISUAL_SLOT_EMPTY",
			`{sid} empty Motherboard should report DIAG_VISUAL_SLOT_EMPTY`
		)

		SessionManager.HandleAction(mockPlayer, "PLUG_AC")
		SessionManager.HandleAction(mockPlayer, "PSU_ON")
		local noCpuPost = DiagnosticService.EvaluateTool(mockPlayer, "POST_CARD", "Motherboard")
		test:Require(noCpuPost.ok == true and noCpuPost.post_report ~= nil, `{sid} powered empty POST failed`)
		test:Check(noCpuPost.post_report.display_code == "00", `{sid} powered empty bench POST code should be 00`)

		SessionManager.HandleAction(mockPlayer, "PSU_OFF")
		SessionManager.HandleAction(mockPlayer, "UNPLUG_AC")
		SessionManager.HandleAction(mockPlayer, "INSTALL_CASE", "Case", "case_matx_airflow")
		SessionManager.HandleAction(mockPlayer, "INSTALL_MOBO", "Motherboard", "mobo_b550m_pro")

		local noStandoffVis = DiagnosticService.EvaluateTool(mockPlayer, "VISUAL_INSPECT", "Motherboard")
		test:Require(noStandoffVis.ok == true and noStandoffVis.visual_clue ~= nil, `{sid} mobo Visual Inspect failed`)
		test:Check(
			noStandoffVis.visual_clue.fault_detected == true
				and noStandoffVis.visual_clue.clue_key == "DIAG_VISUAL_NO_STANDOFFS",
			`{sid} Motherboard without standoffs must trigger DIAG_VISUAL_NO_STANDOFFS`
		)

		SessionManager.HandleAction(mockPlayer, "INSTALL_STANDOFFS", "Case")
		local okVis = DiagnosticService.EvaluateTool(mockPlayer, "VISUAL_INSPECT", "Motherboard")
		test:Check(
			okVis.visual_clue ~= nil
				and okVis.visual_clue.fault_detected == false
				and okVis.visual_clue.clue_key == "DIAG_VISUAL_NORMAL",
			`{sid} Motherboard with standoffs must report DIAG_VISUAL_NORMAL`
		)
	end

	cleanupMockPlayer(mockPlayer)
end)

-- Suite 3: EXAM Mode & Instant Fail
local examSuite = testService:RegisterSuite("Checkpoint1_ExamModeInstantFail", {
	Tags = { "checkpoint1", "exam" },
	TimeoutSec = 15,
})

examSuite:RegisterTest("Fatal SOP Violation Immediately Transitions EXAM Session To FAILED", function(test: any)
	local mockPlayer = createMockPlayer(-99003)
	local initRes = SessionManager.StartSession(mockPlayer, "FREE_01", "EXAM")
	test:Require(initRes.ok == true, "Failed to start FREE_01 in EXAM mode")
	test:Check(
		initRes.exam_ends_at ~= nil and initRes.exam_ends_at > Workspace:GetServerTimeNow(),
		"EXAM mode must set future server ExamEndsAt timestamp"
	)

	SessionManager.HandleAction(mockPlayer, "PLUG_AC")
	SessionManager.HandleAction(mockPlayer, "PSU_ON")
	local fatalRes = SessionManager.HandleAction(mockPlayer, "INSTALL_CASE", "Case", "case_matx_airflow")

	test:Check(fatalRes.ok == false, "Fatal SOP action in EXAM mode must fail immediately")
	test:Check(fatalRes.instant_fail == true, "Fatal SOP action in EXAM mode must set instant_fail = true")
	test:Check(fatalRes.status == "FAILED_EXAM", "EXAM instant_fail status must equal FAILED_EXAM")
	test:Check(
		typeof(fatalRes.fail_reason_key) == "string" and fatalRes.fail_reason_key ~= "",
		"EXAM instant_fail must populate fail_reason_key"
	)

	local sessionAfter = SessionManager.GetActiveSession(mockPlayer)
	test:Check(
		sessionAfter ~= nil and sessionAfter.status == "FAILED_EXAM",
		"Active session status must transition to FAILED_EXAM"
	)

	cleanupMockPlayer(mockPlayer)
end)

task.defer(function()
	local ok, result = pcall(function()
		return testService:RunTestsAsync()
	end)
	if not ok then
		warn(`[QA_Checkpoint1] TestService:RunTestsAsync() failed: {tostring(result)}`)
		return
	end

	print("============================================================")
	print("[QA_Checkpoint1] Checkpoint #1 Automated Playtest Summary")
	print(
		string.format(
			"[QA_Checkpoint1] Total: %d | Passed: %d | Failed: %d | Skipped: %d",
			result.Total or 0,
			result.Passed or 0,
			result.Failed or 0,
			result.Skipped or 0
		)
	)
	print(`[QA_Checkpoint1] Overall Run Status: {tostring(result.Status)}`)
	print("============================================================")
end)
