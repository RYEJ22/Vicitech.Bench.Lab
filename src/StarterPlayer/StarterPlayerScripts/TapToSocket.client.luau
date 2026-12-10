--!strict
--[[
	TapToSocket (StarterPlayer/StarterPlayerScripts/TapToSocket.client.luau)
	Dual-mode Tap-to-Select -> Tap-to-Socket controller (PC click + Mobile touch without 3D drag).
	Highlights valid workbench sockets (#F97316 / #22C55E) and dispatches actions to BenchServer.
]]

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local UIFolder = script.Parent:WaitForChild("UI", 10)
if UIFolder == nil then
	warn("[TapToSocket] UI folder not found")
	return
end
local BenchClientTypes = require(UIFolder:WaitForChild("BenchClientTypes"))

type ClientSessionPayload = BenchClientTypes.ClientSessionPayload
type ClientActionPayload = BenchClientTypes.ClientActionPayload

local ACCENT_ORANGE = Color3.fromRGB(249, 115, 22) -- #F97316
local SUCCESS_GREEN = Color3.fromRGB(34, 197, 94) -- #22C55E
local WARNING_AMBER = Color3.fromRGB(245, 158, 11) -- #F59E0B
local DANGER_RED = Color3.fromRGB(239, 68, 68) -- #EF4444

local DEBUG_MODE = false
local ATTR_SELECTED_PART = "SelectedBenchPartId"
local ATTR_DIAG_TOOL = "SelectedDiagnosticTool"
local ATTR_REMOVE_MODE = "RemoveModeActive"
local ATTR_FAN_ORIENTATION = "SelectedFanOrientation"
local ATTR_SOCKET_SLOT = "SocketSlot"
local ATTR_BENCH_PART_ID = "BenchPartId"
local SOCKET_TAG = "BenchSocket"
local LOCAL_SPAWNED_FOLDER_NAME = "LocalSpawnedComponents"
local RAY_DISTANCE = 64
local MAX_SCREEN_TAP_DISTANCE_PX = 44
local HOVER_THROTTLE_SEC = 0.06
local SNAP_TWEEN_DURATION = 0.16

local function debugLog(msg: string)
	if DEBUG_MODE then
		print(`[TapToSocket] {msg}`)
	end
end

local CATEGORY_TO_SLOTS: { [string]: { string } } = {
	Case = { "Case" },
	Motherboard = { "Motherboard" },
	CPU = { "CPU" },
	Cooler = { "Cooler" },
	RAM = { "RAM_A2", "RAM_B2", "RAM_A1", "RAM_B1" },
	GPU = { "GPU" },
	Storage = { "Storage" },
	PSU = { "PSU" },
	CaseFan = { "Fan_FRONT_1", "Fan_FRONT_2", "Fan_REAR_1", "Fan_TOP_1" },
}

local SLOT_TO_REMOVE_ACTION: { [string]: string } = {
	CPU = "REMOVE_CPU",
	Cooler = "REMOVE_COOLER",
	RAM_A1 = "REMOVE_RAM",
	RAM_A2 = "REMOVE_RAM",
	RAM_B1 = "REMOVE_RAM",
	RAM_B2 = "REMOVE_RAM",
	GPU = "REMOVE_GPU",
	Storage = "REMOVE_STORAGE",
	PSU = "REMOVE_PSU",
}

local localPlayer = Players.LocalPlayer
local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 10)
if remotesFolder == nil then
	warn("[TapToSocket] ReplicatedStorage/Remotes timed out")
	return
end

local installRemote = remotesFolder:WaitForChild("InstallComponent", 10)
local actionRemote = remotesFolder:WaitForChild("BenchAction", 10)
local syncRemote = remotesFolder:WaitForChild("BenchRequestSync", 10)
local stateRemote = remotesFolder:WaitForChild("BenchStateUpdate", 10)
if
	installRemote == nil
	or actionRemote == nil
	or syncRemote == nil
	or stateRemote == nil
	or not installRemote:IsA("RemoteEvent")
	or not actionRemote:IsA("RemoteEvent")
	or not syncRemote:IsA("RemoteEvent")
	or not stateRemote:IsA("RemoteEvent")
then
	warn("[TapToSocket] Required RemoteEvent missing")
	return
end

local InstallComponent = installRemote
local BenchAction = actionRemote
local BenchRequestSync = syncRemote
local BenchStateUpdate = stateRemote

local connections: { RBXScriptConnection } = {}
local socketInstances: { [string]: Instance } = {}
local socketBaseCFrames: { [string]: CFrame } = {}
local socketHighlights: { [string]: Highlight } = {}
local benchSocketsConn: RBXScriptConnection? = nil
local validTargetSlots: { [string]: boolean } = {}
local hoveredSlot: string? = nil
local lastHoverTime = 0
local lastSubmittedSlot: string? = nil
local activeTweens: { Tween } = {}

local function trackConnection(conn: RBXScriptConnection)
	table.insert(connections, conn)
end

local function loadComponentsCatalog(): { [string]: { category: string? } }?
	local dataFolder = ReplicatedStorage:FindFirstChild("Data")
	if dataFolder == nil then
		return nil
	end
	local compMod = dataFolder:FindFirstChild("Components")
	if compMod == nil or not compMod:IsA("ModuleScript") then
		return nil
	end
	local ok, result = pcall(require, compMod)
	if not ok or typeof(result) ~= "table" then
		return nil
	end
	return result :: { [string]: { category: string? } }
end

local componentsCatalog = loadComponentsCatalog()

local function inferCategory(componentId: string): string?
	if componentsCatalog ~= nil then
		local spec = componentsCatalog[componentId]
		if spec ~= nil and typeof(spec.category) == "string" then
			return spec.category
		end
	end
	local lower = string.lower(componentId)
	if string.sub(lower, 1, 4) == "cpu_" then
		return "CPU"
	elseif string.sub(lower, 1, 5) == "mobo_" then
		return "Motherboard"
	elseif string.sub(lower, 1, 4) == "ram_" then
		return "RAM"
	elseif string.sub(lower, 1, 4) == "gpu_" then
		return "GPU"
	elseif string.sub(lower, 1, 4) == "ssd_" then
		return "Storage"
	elseif string.sub(lower, 1, 7) == "cooler_" then
		return "Cooler"
	elseif string.sub(lower, 1, 4) == "psu_" then
		return "PSU"
	elseif string.sub(lower, 1, 5) == "case_" then
		return "Case"
	elseif string.sub(lower, 1, 4) == "fan_" then
		return "CaseFan"
	end
	return nil
end

local function removeActiveTween(tween: Tween)
	local idx = table.find(activeTweens, tween)
	if idx ~= nil then
		table.remove(activeTweens, idx)
	end
end

local function ensureHighlight(slotName: string, adornee: Instance): Highlight
	local existing = socketHighlights[slotName]
	if existing ~= nil and existing.Parent ~= nil then
		existing.Adornee = adornee
		return existing
	end
	local hl = Instance.new("Highlight")
	hl.Name = `SocketHighlight_{slotName}`
	hl.Adornee = adornee
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.FillTransparency = 0.65
	hl.OutlineTransparency = 0.05
	hl.FillColor = ACCENT_ORANGE
	hl.OutlineColor = ACCENT_ORANGE
	hl.Enabled = false
	hl.Parent = adornee
	socketHighlights[slotName] = hl
	return hl
end

local function registerSocketInstance(slotName: string, inst: Instance)
	local prev = socketInstances[slotName]
	socketInstances[slotName] = inst
	if prev ~= inst or socketBaseCFrames[slotName] == nil then
		if inst:IsA("BasePart") then
			socketBaseCFrames[slotName] = inst.CFrame
		elseif inst:IsA("Model") then
			socketBaseCFrames[slotName] = inst:GetPivot()
		end
	end
	ensureHighlight(slotName, inst)
end

local function discoverSockets()
	for _, tagged in CollectionService:GetTagged(SOCKET_TAG) do
		local slotAttr = tagged:GetAttribute(ATTR_SOCKET_SLOT)
		local slotName = if typeof(slotAttr) == "string" and slotAttr ~= "" then slotAttr else tagged.Name
		registerSocketInstance(slotName, tagged)
	end

	local socketsFolder = Workspace:FindFirstChild("BenchSockets")
	if socketsFolder ~= nil then
		for _, desc in socketsFolder:GetDescendants() do
			local slotAttr = desc:GetAttribute(ATTR_SOCKET_SLOT)
			if typeof(slotAttr) == "string" and slotAttr ~= "" and socketInstances[slotAttr] == nil then
				registerSocketInstance(slotAttr, desc)
			end
		end
	end
end

local function playSnapFeedback(slotName: string, inst: Instance, color: Color3)
	if GuiService.ReducedMotionEnabled then
		return
	end
	if not inst:IsA("BasePart") then
		return
	end

	local baseCFrame = socketBaseCFrames[slotName]
	if baseCFrame == nil then
		baseCFrame = inst.CFrame
		socketBaseCFrames[slotName] = baseCFrame
	end

	local liftedCFrame = baseCFrame * CFrame.new(0, 0.08, 0)
	local tweenInfo = TweenInfo.new(SNAP_TWEEN_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	inst.Color = color
	local tweenOut = TweenService:Create(inst, tweenInfo, { CFrame = liftedCFrame })
	table.insert(activeTweens, tweenOut)
	tweenOut.Completed:Once(function()
		removeActiveTween(tweenOut)
		if inst.Parent ~= nil then
			local tweenBack = TweenService:Create(inst, tweenInfo, { CFrame = baseCFrame })
			table.insert(activeTweens, tweenBack)
			tweenBack.Completed:Once(function()
				removeActiveTween(tweenBack)
			end)
			tweenBack:Play()
		end
	end)
	tweenOut:Play()
end

local function flashSocketColor(slotName: string, color: Color3)
	local inst = socketInstances[slotName]
	local hl = socketHighlights[slotName]
	if inst == nil or hl == nil then
		return
	end

	hl.FillColor = color
	hl.OutlineColor = color
	hl.FillTransparency = 0.45
	hl.Enabled = true

	task.delay(0.35, function()
		if hl.Parent ~= nil and not validTargetSlots[slotName] then
			hl.Enabled = false
		end
	end)
end

local function refreshSocketHighlights()
	local rawSelected = localPlayer:GetAttribute(ATTR_SELECTED_PART)
	local selectedPartId = if typeof(rawSelected) == "string" and rawSelected ~= "" then rawSelected else nil
	local isRemoveMode = localPlayer:GetAttribute(ATTR_REMOVE_MODE) == true

	table.clear(validTargetSlots)
	if isRemoveMode then
		local localSpawned = Workspace:FindFirstChild(LOCAL_SPAWNED_FOLDER_NAME)
		if localSpawned ~= nil then
			for _, child in localSpawned:GetChildren() do
				if SLOT_TO_REMOVE_ACTION[child.Name] ~= nil then
					validTargetSlots[child.Name] = true
				end
			end
		end
	elseif selectedPartId ~= nil then
		local category = inferCategory(selectedPartId)
		if category ~= nil then
			local slots = CATEGORY_TO_SLOTS[category]
			if slots ~= nil then
				for _, slotName in slots do
					validTargetSlots[slotName] = true
				end
			end
		end
	end

	for slotName, hl in socketHighlights do
		local isTarget = validTargetSlots[slotName] == true
		local isHovered = hoveredSlot == slotName and isTarget
		local activeColor = if isHovered then SUCCESS_GREEN elseif isRemoveMode then DANGER_RED else ACCENT_ORANGE
		hl.FillColor = activeColor
		hl.OutlineColor = activeColor
		hl.FillTransparency = if isHovered then 0.45 else 0.68
		hl.Enabled = isTarget
	end
end

local function resolveSocketFromHit(hitInstance: Instance): string?
	local current: Instance? = hitInstance
	while current ~= nil and current ~= Workspace do
		local slotAttr = current:GetAttribute(ATTR_SOCKET_SLOT)
		if typeof(slotAttr) == "string" and slotAttr ~= "" then
			return slotAttr
		end
		if CollectionService:HasTag(current, SOCKET_TAG) then
			return current.Name
		end
		current = current.Parent
	end
	return nil
end

local function resolveBenchPartFromHit(hitInstance: Instance): string?
	local current: Instance? = hitInstance
	while current ~= nil and current ~= Workspace do
		local partAttr = current:GetAttribute(ATTR_BENCH_PART_ID)
		if typeof(partAttr) == "string" and partAttr ~= "" then
			return partAttr
		end
		current = current.Parent
	end
	return nil
end

local function raycastAtViewportPoint(x: number, y: number): RaycastResult?
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	local unitRay = camera:ViewportPointToRay(x, y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignoreList: { Instance } = {}
	if localPlayer.Character ~= nil then
		table.insert(ignoreList, localPlayer.Character)
	end
	params.FilterDescendantsInstances = ignoreList
	return Workspace:Raycast(unitRay.Origin, unitRay.Direction * RAY_DISTANCE, params)
end

local function findValidSocketAtScreenPos(x: number, y: number): string?
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return nil
	end

	local validInstances: { Instance } = {}
	for slotName, isTarget in validTargetSlots do
		if isTarget then
			local inst = socketInstances[slotName]
			if inst ~= nil and inst.Parent ~= nil then
				table.insert(validInstances, inst)
			end
		end
	end
	if #validInstances == 0 then
		return nil
	end

	-- 1. Raycast filtered exclusively to valid socket instances (ignores workbench/overlapping non-targets)
	local unitRay = camera:ViewportPointToRay(x, y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = validInstances
	local hit = Workspace:Raycast(unitRay.Origin, unitRay.Direction * RAY_DISTANCE, params)
	if hit ~= nil and hit.Instance ~= nil then
		local slotName = resolveSocketFromHit(hit.Instance)
		if slotName ~= nil and validTargetSlots[slotName] == true then
			return slotName
		end
	end

	-- 2. Screen-space proximity fallback for mobile touch or recessed sockets
	local tapPos = Vector2.new(x, y)
	local bestSlot: string? = nil
	local bestDist = MAX_SCREEN_TAP_DISTANCE_PX

	for slotName, isTarget in validTargetSlots do
		if not isTarget then
			continue
		end
		local inst = socketInstances[slotName]
		if inst == nil or inst.Parent == nil then
			continue
		end
		local worldPos: Vector3? = nil
		if inst:IsA("BasePart") then
			worldPos = inst.Position
		elseif inst:IsA("Model") then
			worldPos = inst:GetPivot().Position
		end
		if worldPos == nil then
			continue
		end
		local screenPoint = camera:WorldToViewportPoint(worldPos)
		if screenPoint.Z > 0 then
			local dist = (Vector2.new(screenPoint.X, screenPoint.Y) - tapPos).Magnitude
			if dist <= bestDist then
				bestDist = dist
				bestSlot = slotName
			end
		end
	end

	return bestSlot
end

local function handleTapPosition(x: number, y: number)
	local rawDiagTool = localPlayer:GetAttribute(ATTR_DIAG_TOOL)
	if typeof(rawDiagTool) == "string" and rawDiagTool ~= "" then
		return
	end

	-- 0. Remove / Reseat mode -> raycast LocalSpawnedComponents / valid target sockets to fire REMOVE_*
	if localPlayer:GetAttribute(ATTR_REMOVE_MODE) == true then
		local tappedSlot: string? = nil
		local localSpawned = Workspace:FindFirstChild(LOCAL_SPAWNED_FOLDER_NAME)
		local camera = Workspace.CurrentCamera
		if localSpawned ~= nil and camera ~= nil then
			local unitRay = camera:ViewportPointToRay(x, y)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { localSpawned }
			local hit = Workspace:Raycast(unitRay.Origin, unitRay.Direction * RAY_DISTANCE, params)
			if hit ~= nil and hit.Instance ~= nil then
				local resolved = resolveSocketFromHit(hit.Instance)
				if resolved ~= nil and SLOT_TO_REMOVE_ACTION[resolved] ~= nil then
					tappedSlot = resolved
				end
			end
		end
		if tappedSlot == nil and next(validTargetSlots) ~= nil then
			tappedSlot = findValidSocketAtScreenPos(x, y)
		end
		if tappedSlot ~= nil then
			local removeAction = SLOT_TO_REMOVE_ACTION[tappedSlot]
			if removeAction ~= nil then
				debugLog(`Remove tap: action={removeAction}, slot={tappedSlot}`)
				lastSubmittedSlot = tappedSlot
				flashSocketColor(tappedSlot, WARNING_AMBER)
				BenchAction:FireServer(removeAction, tappedSlot)
				return
			end
		end
		return
	end

	local rawSelected = localPlayer:GetAttribute(ATTR_SELECTED_PART)
	local selectedPartId = if typeof(rawSelected) == "string" and rawSelected ~= "" then rawSelected else nil

	-- 1. If a component is selected from HUD/bench, prefer Tap-to-Socket against valid target pads
	if selectedPartId ~= nil and next(validTargetSlots) ~= nil then
		local tappedSlot = findValidSocketAtScreenPos(x, y)
		if tappedSlot ~= nil then
			debugLog(`Socket tapped: slot={tappedSlot}, component={selectedPartId}`)
			lastSubmittedSlot = tappedSlot
			localPlayer:SetAttribute(ATTR_SELECTED_PART, "")
			hoveredSlot = nil
			refreshSocketHighlights()

			local socketInst = socketInstances[tappedSlot]
			if socketInst ~= nil then
				playSnapFeedback(tappedSlot, socketInst, SUCCESS_GREEN)
			end
			flashSocketColor(tappedSlot, SUCCESS_GREEN)

			local extraParam: string? = nil
			if inferCategory(selectedPartId) == "CaseFan" then
				local rawOrient = localPlayer:GetAttribute(ATTR_FAN_ORIENTATION)
				extraParam = if rawOrient == "EXHAUST" then "EXHAUST" else "INTAKE"
			end
			InstallComponent:FireServer(selectedPartId, tappedSlot, extraParam)
			return
		end
	end

	-- 2. Otherwise check physical bench parts with BenchPartId attribute -> Tap-to-Select
	local result = raycastAtViewportPoint(x, y)
	if result ~= nil and result.Instance ~= nil then
		local tappedPartId = resolveBenchPartFromHit(result.Instance)
		if tappedPartId ~= nil then
			debugLog(`Bench part selected: {tappedPartId}`)
			localPlayer:SetAttribute(ATTR_DIAG_TOOL, "")
			localPlayer:SetAttribute(ATTR_SELECTED_PART, tappedPartId)
		end
	end
end

local function bindBenchSocketsFolder(folder: Instance)
	for _, desc in folder:GetDescendants() do
		local slotAttr = desc:GetAttribute(ATTR_SOCKET_SLOT)
		if typeof(slotAttr) == "string" and slotAttr ~= "" then
			registerSocketInstance(slotAttr, desc)
		end
	end
	if benchSocketsConn ~= nil then
		benchSocketsConn:Disconnect()
		benchSocketsConn = nil
	end
	benchSocketsConn = folder.DescendantAdded:Connect(function(desc: Instance)
		local slotAttr = desc:GetAttribute(ATTR_SOCKET_SLOT)
		if typeof(slotAttr) == "string" and slotAttr ~= "" then
			registerSocketInstance(slotAttr, desc)
			refreshSocketHighlights()
		end
	end)
end

discoverSockets()
local existingBenchSockets = Workspace:FindFirstChild("BenchSockets")
if existingBenchSockets ~= nil then
	bindBenchSocketsFolder(existingBenchSockets)
end
refreshSocketHighlights()

trackConnection(localPlayer:GetAttributeChangedSignal(ATTR_SELECTED_PART):Connect(function()
	hoveredSlot = nil
	refreshSocketHighlights()
end))

trackConnection(localPlayer:GetAttributeChangedSignal(ATTR_REMOVE_MODE):Connect(function()
	hoveredSlot = nil
	refreshSocketHighlights()
end))

trackConnection(CollectionService:GetInstanceAddedSignal(SOCKET_TAG):Connect(function(inst: Instance)
	local slotAttr = inst:GetAttribute(ATTR_SOCKET_SLOT)
	local slotName = if typeof(slotAttr) == "string" and slotAttr ~= "" then slotAttr else inst.Name
	registerSocketInstance(slotName, inst)
	refreshSocketHighlights()
end))

trackConnection(Workspace.ChildAdded:Connect(function(child: Instance)
	if child.Name == "BenchSockets" then
		bindBenchSocketsFolder(child)
		refreshSocketHighlights()
	elseif child.Name == LOCAL_SPAWNED_FOLDER_NAME then
		refreshSocketHighlights()
	end
end))

-- Mobile touch tap (zero 3D drag required)
trackConnection(UserInputService.TouchTapInWorld:Connect(function(touchPos: Vector2, processedByUI: boolean)
	if processedByUI then
		return
	end
	handleTapPosition(touchPos.X, touchPos.Y)
end))

-- Desktop mouse click & hover highlight
trackConnection(UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		handleTapPosition(input.Position.X, input.Position.Y)
	end
end))

trackConnection(UserInputService.InputChanged:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed or input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end
	if next(validTargetSlots) == nil then
		return
	end
	local now = os.clock()
	if (now - lastHoverTime) < HOVER_THROTTLE_SEC then
		return
	end
	lastHoverTime = now

	local nextHover = findValidSocketAtScreenPos(input.Position.X, input.Position.Y)
	if nextHover ~= hoveredSlot then
		hoveredSlot = nextHover
		refreshSocketHighlights()
	end
end))

trackConnection(BenchStateUpdate.OnClientEvent:Connect(function(eventType: unknown, payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end

	if eventType == "SESSION_STARTED" then
		local data = payload :: ClientSessionPayload
		if typeof(data.components_meta) == "table" then
			componentsCatalog = data.components_meta :: { [string]: { category: string? } }
		end
		hoveredSlot = nil
		lastSubmittedSlot = nil
		localPlayer:SetAttribute(ATTR_SELECTED_PART, "")
		discoverSockets()
		refreshSocketHighlights()
		debugLog("Session state synchronized / reset.")
		return
	end

	if eventType ~= "ACTION_RESULT" then
		return
	end

	local actionData = payload :: ClientActionPayload
	local slotName = if typeof(actionData.target_slot) == "string" and actionData.target_slot ~= ""
		then actionData.target_slot
		elseif
			typeof(actionData.installed_slot) == "string" and actionData.installed_slot ~= ""
		then actionData.installed_slot
		else lastSubmittedSlot
	if slotName == nil then
		return
	end

	local violations = actionData.violations
	if violations ~= nil and #violations > 0 then
		local sev = violations[1].severity
		flashSocketColor(slotName, if sev == "FATAL" then DANGER_RED else WARNING_AMBER)
	elseif actionData.ok == true then
		flashSocketColor(slotName, SUCCESS_GREEN)
	end

	if localPlayer:GetAttribute(ATTR_REMOVE_MODE) == true then
		task.defer(refreshSocketHighlights)
	end
end))

task.delay(0.3, function()
	if componentsCatalog == nil then
		debugLog("Requesting session sync from server...")
		BenchRequestSync:FireServer()
	end
end)

script.Destroying:Connect(function()
	for _, conn in connections do
		conn:Disconnect()
	end
	table.clear(connections)

	if benchSocketsConn ~= nil then
		benchSocketsConn:Disconnect()
		benchSocketsConn = nil
	end

	for _, tween in activeTweens do
		tween:Cancel()
	end
	table.clear(activeTweens)

	for _, hl in socketHighlights do
		hl:Destroy()
	end
	table.clear(socketHighlights)
end)
