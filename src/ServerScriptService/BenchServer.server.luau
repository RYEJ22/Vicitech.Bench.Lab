--!strict
--[[
	BenchServer (ServerScriptService/BenchServer.server.luau)
	Server-authoritative RemoteEvent router, per-player rate limiter (<= 5 actions/sec),
	strict runtime payload validation, and session lifecycle cleanup (PRD v2.6).
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local AnalyticsTracker = require(script.Parent:WaitForChild("AnalyticsTracker"))
local DiagnosticService = require(script.Parent:WaitForChild("DiagnosticService"))
local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))
local ServerModules = ServerStorage:WaitForChild("ServerModules")
local SOPValidator = require(ServerModules:WaitForChild("SOPValidator"))
local SessionManager = require(ServerModules:WaitForChild("SessionManager"))

SessionManager.SetPlayerProgressProvider(function(userId: number)
	local targetPlayer = Players:GetPlayerByUserId(userId)
	if targetPlayer == nil then
		return nil
	end
	return PlayerDataService.GetProfile(targetPlayer)
end)

type SessionMode = "PRACTICE" | "EXAM"
type DiagnosticTool = "MULTIMETER" | "POST_CARD" | "VISUAL_INSPECT" | "STRESS_TEST" | "ESP32_PROBE"

type RateBucket = {
	count: number,
	window_start: number,
	dropped_total: number,
}

local DEBUG_MODE = true
local MAX_ACTIONS_PER_SEC = 5
local WINDOW_SEC = 1.0
local MAX_STRING_LEN = 64
local ANOMALY_WARN_INTERVAL = 10
local DEFAULT_SCENARIO_ID = "FREE_01"
local DEFAULT_MODE: SessionMode = "PRACTICE"
local SOCKET_TAG = "BenchSocket"
local ATTR_SOCKET_SLOT = "SocketSlot"
local SPAWNED_FOLDER_NAME = "SpawnedComponents"
local WORKBENCH_TOP_OFFSET_STUDS = 0.850 / 0.28

type SocketPadSpec = {
	slot: string,
	offset: Vector3,
	size: Vector3,
}

-- Aligned snap CFrame offsets on top of Mesh_Env_Workbench ESD mat (1 stud = 0.28 m)
local DEFAULT_SOCKET_LAYOUT: { SocketPadSpec } = {
	{ slot = "Case", offset = Vector3.new(-1.00, 0.02, 0.12), size = Vector3.new(1.60, 0.06, 0.80) },
	{ slot = "Motherboard", offset = Vector3.new(-1.05, 1.00, -0.11), size = Vector3.new(0.88, 1.08, 0.10) },
	{ slot = "CPU", offset = Vector3.new(-1.06, 1.23, -0.06), size = Vector3.new(0.36, 0.36, 0.12) },
	{ slot = "Cooler", offset = Vector3.new(-1.06, 1.23, -0.02), size = Vector3.new(0.46, 0.46, 0.14) },
	{ slot = "RAM_A2", offset = Vector3.new(-0.86, 1.255, -0.06), size = Vector3.new(0.16, 0.50, 0.14) },
	{ slot = "RAM_B2", offset = Vector3.new(-0.79, 1.255, -0.06), size = Vector3.new(0.16, 0.50, 0.14) },
	{ slot = "GPU", offset = Vector3.new(-1.16, 0.85, -0.06), size = Vector3.new(0.90, 0.22, 0.16) },
	{ slot = "Storage", offset = Vector3.new(-1.19, 0.96, -0.07), size = Vector3.new(0.38, 0.16, 0.10) },
	{ slot = "PSU", offset = Vector3.new(-1.45, 0.15, 0.12), size = Vector3.new(0.60, 0.32, 0.54) },
	{ slot = "Fan_FRONT_1", offset = Vector3.new(-0.22, 0.95, 0.12), size = Vector3.new(0.18, 0.44, 0.44) },
	{ slot = "Fan_REAR_1", offset = Vector3.new(-1.78, 1.22, 0.12), size = Vector3.new(0.18, 0.44, 0.44) },
	{ slot = "DISPLAY_PORT", offset = Vector3.new(-1.82, 0.86, 0.12), size = Vector3.new(0.20, 0.24, 0.38) },
}

local VALID_MODES: { [string]: SessionMode } = {
	FREE = "PRACTICE",
	PRACTICE = "PRACTICE",
	EXAM = "EXAM",
}

local VALID_TOOLS: { [string]: DiagnosticTool } = {
	MULTIMETER = "MULTIMETER",
	POST_CARD = "POST_CARD",
	VISUAL_INSPECT = "VISUAL_INSPECT",
	STRESS_TEST = "STRESS_TEST",
	ESP32_PROBE = "ESP32_PROBE",
}

local rateBuckets: { [number]: RateBucket } = {}
local connections: { RBXScriptConnection } = {}

local function debugLog(message: string)
	if DEBUG_MODE then
		print(message)
	end
end

local function trackConnection(conn: RBXScriptConnection)
	table.insert(connections, conn)
end

local function allowPlayerAction(player: Player): boolean
	local userId = player.UserId
	local now = os.clock()
	local bucket = rateBuckets[userId]

	if bucket == nil or (now - bucket.window_start) >= WINDOW_SEC then
		local prevDropped = if bucket ~= nil then bucket.dropped_total else 0
		rateBuckets[userId] = {
			count = 1,
			window_start = now,
			dropped_total = prevDropped,
		}
		return true
	end

	if bucket.count >= MAX_ACTIONS_PER_SEC then
		bucket.dropped_total += 1
		if bucket.dropped_total % ANOMALY_WARN_INTERVAL == 0 then
			warn(`[BenchServer] Rate limit exceeded by UserId {userId} (dropped {bucket.dropped_total} requests)`)
		end
		return false
	end

	bucket.count += 1
	return true
end

local function isValidRequiredString(value: unknown): boolean
	return typeof(value) == "string" and #value > 0 and #value <= MAX_STRING_LEN
end

local function isValidOptionalString(value: unknown): boolean
	if value == nil then
		return true
	end
	return typeof(value) == "string" and #value <= MAX_STRING_LEN
end

local function getOrCreateRemotesFolder(): Folder
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing ~= nil and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	folder.Parent = ReplicatedStorage
	return folder
end

local function getOrCreateRemoteEvent(parent: Instance, name: string): RemoteEvent
	local existing = parent:FindFirstChild(name)
	if existing ~= nil and existing:IsA("RemoteEvent") then
		return existing
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = parent
	return remote
end

local function ensureBenchSocketsFolder()
	local existing = Workspace:FindFirstChild("BenchSockets")
	if existing ~= nil then
		return
	end

	local anchorX = 0
	local surfaceY = 3.036
	local anchorZ = -12

	local workbench = Workspace:FindFirstChild("Mesh_Env_Workbench")
	if workbench ~= nil then
		if workbench:IsA("Model") then
			local bboxCFrame, bboxSize = workbench:GetBoundingBox()
			local minY = bboxCFrame.Position.Y - bboxSize.Y * 0.5
			anchorX = bboxCFrame.Position.X
			surfaceY = minY + WORKBENCH_TOP_OFFSET_STUDS
			anchorZ = bboxCFrame.Position.Z
		elseif workbench:IsA("BasePart") then
			local minY = workbench.Position.Y - workbench.Size.Y * 0.5
			anchorX = workbench.Position.X
			surfaceY = minY + WORKBENCH_TOP_OFFSET_STUDS
			anchorZ = workbench.Position.Z
		end
	else
		local baseplate = Workspace:FindFirstChild("Baseplate")
		if baseplate ~= nil and baseplate:IsA("BasePart") then
			surfaceY = (baseplate.Position.Y + baseplate.Size.Y * 0.5) + WORKBENCH_TOP_OFFSET_STUDS
		end
	end

	local folder = Instance.new("Folder")
	folder.Name = "BenchSockets"

	local origin = Vector3.new(anchorX, surfaceY, anchorZ)
	for _, spec in DEFAULT_SOCKET_LAYOUT do
		local pad = Instance.new("Part")
		pad.Name = spec.slot
		pad.Anchored = true
		pad.CanCollide = false
		pad.CanQuery = true
		pad.CanTouch = false
		pad.CastShadow = false
		pad.Material = Enum.Material.SmoothPlastic
		pad.Color = Color3.fromRGB(46, 52, 62)
		pad.Transparency = 0.85
		pad.Size = spec.size
		pad.CFrame = CFrame.new(origin + spec.offset)
		pad:SetAttribute(ATTR_SOCKET_SLOT, spec.slot)
		CollectionService:AddTag(pad, SOCKET_TAG)
		pad.Parent = folder
	end

	folder.Parent = Workspace
end

ensureBenchSocketsFolder()

local function getOrCreateSpawnedComponentsFolder(): Folder
	local existing = Workspace:FindFirstChild(SPAWNED_FOLDER_NAME)
	if existing ~= nil and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = SPAWNED_FOLDER_NAME
	folder.Parent = Workspace
	return folder
end

local function clearSpawnedComponents()
	local spawnedFolder = Workspace:FindFirstChild(SPAWNED_FOLDER_NAME)
	if spawnedFolder == nil then
		return
	end
	for _, child in spawnedFolder:GetChildren() do
		child:Destroy()
	end
	debugLog("[BenchServer] Cleared Workspace/SpawnedComponents")
end

local function findSocketInstance(slotName: string): Instance?
	local socketsFolder = Workspace:FindFirstChild("BenchSockets")
	if socketsFolder ~= nil then
		local direct = socketsFolder:FindFirstChild(slotName)
		if direct ~= nil then
			return direct
		end
		for _, desc in socketsFolder:GetDescendants() do
			if desc:GetAttribute(ATTR_SOCKET_SLOT) == slotName then
				return desc
			end
		end
	end

	for _, tagged in CollectionService:GetTagged(SOCKET_TAG) do
		if tagged:GetAttribute(ATTR_SOCKET_SLOT) == slotName or tagged.Name == slotName then
			return tagged
		end
	end
	return nil
end

local function getSocketCFrame(socketInst: Instance): CFrame
	if socketInst:IsA("BasePart") then
		return socketInst.CFrame
	elseif socketInst:IsA("Model") then
		return socketInst:GetPivot()
	end
	return CFrame.new()
end

local function removeSpawnedComponentModel(slotName: string)
	local spawnedFolder = Workspace:FindFirstChild(SPAWNED_FOLDER_NAME)
	if spawnedFolder == nil then
		return
	end
	local existing = spawnedFolder:FindFirstChild(slotName)
	if existing ~= nil then
		existing:Destroy()
		debugLog(`[BenchServer] Removed component model at slot '{slotName}'`)
	end
end

local function spawnInstalledComponentModel(slotName: string, componentId: string)
	local targetSocket = findSocketInstance(slotName)
	if targetSocket == nil then
		warn(`[BenchServer] Target socket '{slotName}' not found in Workspace/BenchSockets`)
		return
	end

	local spawnedFolder = getOrCreateSpawnedComponentsFolder()
	removeSpawnedComponentModel(slotName)

	local targetCFrame = getSocketCFrame(targetSocket)
	local expectedModelName = SOPValidator.GetModelNameForSlotOrComponent(slotName, componentId)
	local modelsFolder = ReplicatedStorage:FindFirstChild("ComponentModels")
		or ReplicatedStorage:WaitForChild("ComponentModels", 5)

	local template: Instance? = nil
	if modelsFolder ~= nil and expectedModelName ~= nil then
		template = modelsFolder:FindFirstChild(expectedModelName)
	end

	if template == nil or not (template:IsA("Model") or template:IsA("BasePart")) then
		local availableNames: { string } = {}
		if modelsFolder ~= nil then
			for _, child in modelsFolder:GetChildren() do
				table.insert(availableNames, child.Name)
			end
		end
		warn(
			`[BenchServer] Model '{expectedModelName or componentId}' not found in ReplicatedStorage/ComponentModels! Available: [{table.concat(
				availableNames,
				", "
			)}]`
		)

		local fallbackPart = Instance.new("Part")
		fallbackPart.Name = slotName
		fallbackPart.Anchored = true
		fallbackPart.CanCollide = false
		fallbackPart.CanQuery = true
		fallbackPart.CastShadow = false
		fallbackPart.Transparency = 0
		fallbackPart.Color = Color3.fromRGB(249, 115, 22)
		fallbackPart.Size = Vector3.new(0.45, 0.25, 0.45)
		fallbackPart.CFrame = targetCFrame
		fallbackPart:SetAttribute("ComponentId", componentId)
		fallbackPart.Parent = spawnedFolder
		return
	end

	template.Archivable = true
	local clone = template:Clone()
	clone.Name = slotName
	clone:SetAttribute("ComponentId", componentId)

	local isSmallPart = slotName == "CPU" or slotName == "Storage" or string.sub(slotName, 1, 4) == "RAM_"
	if clone:IsA("BasePart") then
		clone.Anchored = true
		clone.Transparency = 0
		clone.CanCollide = false
		clone.CanQuery = true
		if isSmallPart then
			clone.CastShadow = false
		end
	end
	for _, desc in clone:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.Anchored = true
			desc.Transparency = 0
			desc.CanCollide = false
			desc.CanQuery = true
			if isSmallPart then
				desc.CastShadow = false
			end
		end
	end

	(clone :: PVInstance):PivotTo(targetCFrame)
	clone.Parent = spawnedFolder
	debugLog(`[BenchServer] Spawned '{expectedModelName}' for component '{componentId}' at socket '{slotName}'`)
end

local function syncSpawnedComponentsFromBenchView(benchView: SessionManager.ClientBenchView?)
	clearSpawnedComponents()
	if benchView == nil or benchView.installed_parts == nil then
		return
	end
	for slotName, partData in benchView.installed_parts do
		if partData.installed ~= false and typeof(partData.id) == "string" and partData.id ~= "" then
			spawnInstalledComponentModel(slotName, partData.id)
		end
	end
end

getOrCreateSpawnedComponentsFolder()

local remotesFolder = getOrCreateRemotesFolder()
local BenchStartSession = getOrCreateRemoteEvent(remotesFolder, "BenchStartSession")
local SelectScenario = getOrCreateRemoteEvent(remotesFolder, "SelectScenario")
local BenchRequestSync = getOrCreateRemoteEvent(remotesFolder, "BenchRequestSync")
local RestartSession = getOrCreateRemoteEvent(remotesFolder, "RestartSession")
local InstallComponent = getOrCreateRemoteEvent(remotesFolder, "InstallComponent")
local BenchAction = getOrCreateRemoteEvent(remotesFolder, "BenchAction")
local BenchDiagnostic = getOrCreateRemoteEvent(remotesFolder, "BenchDiagnostic")
local BenchVerify = getOrCreateRemoteEvent(remotesFolder, "BenchVerify")
local BenchStateUpdate = getOrCreateRemoteEvent(remotesFolder, "BenchStateUpdate")

local function recordAndSyncProfile(
	player: Player,
	scenarioId: string,
	mode: SessionMode,
	score: number,
	passed: boolean,
	violationCount: number
)
	PlayerDataService.RecordScenarioResult(player, scenarioId, mode, score, passed, violationCount)
	if player.Parent ~= nil then
		BenchStateUpdate:FireClient(player, "PROFILE_SUMMARY", {
			profile_summary = PlayerDataService.GetReadOnlySummary(player),
			scenario_catalog = SessionManager.GetClientScenarioCatalog(player),
		})
	end
end

local function createExamTimeoutHandler(scenarioId: string, mode: SessionMode)
	return function(targetPlayer: Player, report)
		local finalScore = report.final_score or 0
		local passed = report.passed == true
		local violationCount = if report.violation_log ~= nil then #report.violation_log else 0
		AnalyticsTracker.LogSessionCompleted(targetPlayer, finalScore, passed, report.status or "FAILED_EXAM")
		recordAndSyncProfile(
			targetPlayer,
			report.scenario_id or scenarioId,
			report.mode or mode,
			finalScore,
			passed,
			violationCount
		)
		if targetPlayer.Parent ~= nil then
			BenchStateUpdate:FireClient(targetPlayer, "EXAM_TIMEOUT", report)
		end
	end
end

local function startSessionAndNotify(player: Player, scenarioId: string, mode: SessionMode)
	local initResult = SessionManager.StartSession(player, scenarioId, mode, createExamTimeoutHandler(scenarioId, mode))

	if initResult.ok then
		syncSpawnedComponentsFromBenchView(initResult.bench_view)
		AnalyticsTracker.LogSessionStart(player, scenarioId, mode, initResult.scenario_type or "UNKNOWN")
		debugLog(
			`[BenchServer] Started session '{scenarioId}' ({mode}) for {player.Name} (tray={if initResult.bench_view
					~= nil
				then #initResult.bench_view.tray_parts
				else 0})`
		)
	else
		warn(`[BenchServer] Failed to start session '{scenarioId}' for {player.Name}: {initResult.err_key}`)
	end

	BenchStateUpdate:FireClient(player, "SESSION_STARTED", initResult)
end

local function handlePostActionResult(player: Player, result: SessionManager.ActionResponse)
	if result.violations ~= nil then
		for _, violation in result.violations do
			AnalyticsTracker.LogSOPViolation(player, violation.msg_key or violation.rule)
		end
	end

	if result.instant_fail == true then
		local active = SessionManager.GetActiveSession(player)
		local scId = if active ~= nil then active.scenario_id else DEFAULT_SCENARIO_ID
		local mode = if active ~= nil then active.mode else DEFAULT_MODE
		local violationCount = if result.violation_log ~= nil
			then #result.violation_log
			elseif result.violations ~= nil then #result.violations
			else 1
		AnalyticsTracker.LogSessionCompleted(player, result.sop_score or 0, false, result.status or "FAILED_EXAM")
		recordAndSyncProfile(player, scId, mode, result.sop_score or 0, false, violationCount)
	end

	if result.ok then
		if result.installed_slot ~= nil and result.installed_component_id ~= nil then
			spawnInstalledComponentModel(result.installed_slot, result.installed_component_id)
			local allInstalled = result.bench_view ~= nil and #result.bench_view.tray_parts == 0
			AnalyticsTracker.LogComponentInstalled(player, allInstalled)
		elseif result.removed_slot ~= nil then
			removeSpawnedComponentModel(result.removed_slot)
		end
	end
end

trackConnection(
	BenchStartSession.OnServerEvent:Connect(function(player: Player, rawScenarioId: unknown, rawMode: unknown)
		if not allowPlayerAction(player) then
			return
		end
		if not isValidRequiredString(rawScenarioId) or typeof(rawMode) ~= "string" then
			return
		end

		local mode = VALID_MODES[rawMode]
		if mode == nil then
			return
		end

		debugLog(
			`[BenchServer] BenchStartSession received: player={player.Name}, scenario={rawScenarioId}, mode={mode}`
		)
		startSessionAndNotify(player, rawScenarioId :: string, mode)
	end)
)

trackConnection(SelectScenario.OnServerEvent:Connect(function(player: Player, rawScenarioId: unknown, rawMode: unknown)
	if not allowPlayerAction(player) then
		return
	end
	if not isValidRequiredString(rawScenarioId) or typeof(rawMode) ~= "string" then
		return
	end

	local mode = VALID_MODES[rawMode]
	if mode == nil then
		return
	end

	debugLog(`[BenchServer] SelectScenario received: player={player.Name}, scenario={rawScenarioId}, mode={mode}`)
	startSessionAndNotify(player, rawScenarioId :: string, mode)
end))

trackConnection(BenchRequestSync.OnServerEvent:Connect(function(player: Player)
	if not allowPlayerAction(player) then
		return
	end

	debugLog(`[BenchServer] BenchRequestSync received from {player.Name}`)
	local existingInit = SessionManager.GetClientSessionInit(player)
	if existingInit ~= nil then
		BenchStateUpdate:FireClient(player, "SESSION_STARTED", existingInit)
		return
	end

	startSessionAndNotify(player, DEFAULT_SCENARIO_ID, DEFAULT_MODE)
end))

trackConnection(RestartSession.OnServerEvent:Connect(function(player: Player)
	if not allowPlayerAction(player) then
		return
	end

	debugLog(`[BenchServer] RestartSession received from {player.Name} ({player.UserId})`)
	clearSpawnedComponents()

	local activeBefore = SessionManager.GetActiveSession(player)
	local scenarioId = if activeBefore ~= nil then activeBefore.scenario_id else DEFAULT_SCENARIO_ID
	local mode: SessionMode = if activeBefore ~= nil then activeBefore.mode else DEFAULT_MODE

	local initResult = SessionManager.RestartSession(player, createExamTimeoutHandler(scenarioId, mode))
	if initResult.ok then
		syncSpawnedComponentsFromBenchView(initResult.bench_view)
		AnalyticsTracker.LogSessionStart(player, scenarioId, mode, initResult.scenario_type or "UNKNOWN")
		debugLog(`[BenchServer] Session restarted cleanly for {player.Name}: score={initResult.sop_score}`)
	else
		warn(`[BenchServer] RestartSession failed for {player.Name}: {initResult.err_key}`)
	end

	BenchStateUpdate:FireClient(player, "SESSION_STARTED", initResult)
end))

trackConnection(
	InstallComponent.OnServerEvent:Connect(function(player: Player, rawComponentId: unknown, rawTargetSlot: unknown)
		if not allowPlayerAction(player) then
			return
		end
		if not isValidRequiredString(rawComponentId) or not isValidOptionalString(rawTargetSlot) then
			return
		end

		local componentId = rawComponentId :: string
		local targetSlot = rawTargetSlot :: string?
		debugLog(
			`[BenchServer] InstallComponent received: player={player.Name}, component={componentId}, slot={targetSlot or "AUTO"}`
		)

		local result = SessionManager.HandleInstallComponent(player, componentId, targetSlot)
		handlePostActionResult(player, result)
		BenchStateUpdate:FireClient(player, "ACTION_RESULT", result)
	end)
)

trackConnection(
	BenchAction.OnServerEvent:Connect(
		function(
			player: Player,
			rawActionId: unknown,
			rawTargetSlot: unknown,
			rawComponentId: unknown,
			rawExtraParam: unknown
		)
			if not allowPlayerAction(player) then
				return
			end
			if not isValidRequiredString(rawActionId) then
				return
			end
			if
				not isValidOptionalString(rawTargetSlot)
				or not isValidOptionalString(rawComponentId)
				or not isValidOptionalString(rawExtraParam)
			then
				return
			end

			debugLog(
				`[BenchServer] BenchAction received: player={player.Name}, action={rawActionId}, slot={tostring(
					rawTargetSlot
				)}`
			)
			local result = SessionManager.HandleAction(
				player,
				rawActionId :: string,
				rawTargetSlot :: string?,
				rawComponentId :: string?,
				rawExtraParam :: string?
			)

			handlePostActionResult(player, result)
			BenchStateUpdate:FireClient(player, "ACTION_RESULT", result)
		end
	)
)

trackConnection(
	BenchDiagnostic.OnServerEvent:Connect(
		function(player: Player, rawTool: unknown, rawTargetSlot: unknown, rawRailKey: unknown)
			if not allowPlayerAction(player) then
				return
			end
			if typeof(rawTool) ~= "string" then
				return
			end

			local tool = VALID_TOOLS[rawTool]
			if tool == nil then
				return
			end
			if not isValidRequiredString(rawTargetSlot) or not isValidOptionalString(rawRailKey) then
				return
			end

			local result = DiagnosticService.EvaluateTool(player, tool, rawTargetSlot :: string, rawRailKey :: string?)

			local violations = result.violations :: { { rule: string, msg_key: string } }?
			if violations ~= nil then
				for _, violation in violations do
					AnalyticsTracker.LogSOPViolation(player, violation.msg_key or violation.rule)
				end
			end

			if result.instant_fail == true then
				local active = SessionManager.GetActiveSession(player)
				local scId = if active ~= nil then active.scenario_id else DEFAULT_SCENARIO_ID
				local mode = if active ~= nil then active.mode else DEFAULT_MODE
				local sopScore = if typeof(result.sop_score) == "number" then result.sop_score else 0
				local rawLog = result.violation_log :: { unknown }?
				local vCount = if rawLog ~= nil then #rawLog elseif violations ~= nil then #violations else 1
				AnalyticsTracker.LogSessionCompleted(
					player,
					sopScore,
					false,
					if typeof(result.status) == "string" then result.status else "FAILED_EXAM"
				)
				recordAndSyncProfile(player, scId, mode, sopScore, false, vCount)
			end

			BenchStateUpdate:FireClient(player, "DIAGNOSTIC_RESULT", result)
		end
	)
)

trackConnection(BenchVerify.OnServerEvent:Connect(function(player: Player)
	if not allowPlayerAction(player) then
		return
	end

	local report = SessionManager.VerifyCompletion(player)
	if report.ok then
		local finalScore = report.final_score or 0
		local passed = report.passed == true
		local violationCount = if report.violation_log ~= nil then #report.violation_log else 0
		AnalyticsTracker.LogVerificationSubmitted(player, finalScore, passed, report.status or "FAILED")
		recordAndSyncProfile(
			player,
			report.scenario_id or DEFAULT_SCENARIO_ID,
			report.mode or DEFAULT_MODE,
			finalScore,
			passed,
			violationCount
		)
	end
	BenchStateUpdate:FireClient(player, "SESSION_REPORT", report)
end))

trackConnection(Players.PlayerAdded:Connect(function(player: Player)
	PlayerDataService.LoadProfile(player)
	AnalyticsTracker.LogJoinedLab(player)
	if #Players:GetPlayers() <= 1 then
		clearSpawnedComponents()
	end
	if SessionManager.GetActiveSession(player) == nil then
		startSessionAndNotify(player, DEFAULT_SCENARIO_ID, DEFAULT_MODE)
	end
end))

for _, existingPlayer in Players:GetPlayers() do
	if PlayerDataService.GetProfile(existingPlayer) == nil then
		PlayerDataService.LoadProfile(existingPlayer)
	end
	AnalyticsTracker.LogJoinedLab(existingPlayer)
	if SessionManager.GetActiveSession(existingPlayer) == nil then
		startSessionAndNotify(existingPlayer, DEFAULT_SCENARIO_ID, DEFAULT_MODE)
	end
end

trackConnection(Players.PlayerRemoving:Connect(function(player: Player)
	rateBuckets[player.UserId] = nil
	AnalyticsTracker.ClearPlayer(player)
	SessionManager.ClearPlayerProgress(player)
	SessionManager.EndSession(player)
	PlayerDataService.SavePlayerOnLeave(player)
end))

game:BindToClose(function()
	PlayerDataService.SaveAllOnShutdown()
	SessionManager.EndAllSessions()
	for _, conn in connections do
		conn:Disconnect()
	end
	table.clear(connections)
	table.clear(rateBuckets)
	AnalyticsTracker.ClearAll()
end)
