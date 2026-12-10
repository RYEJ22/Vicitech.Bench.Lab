--!strict
--[[
	DiagnosticTools (StarterPlayer/StarterPlayerScripts/DiagnosticTools.client.luau)
	Handles world raycasting (Workspace:Raycast with RaycastParams + 44px mobile proximity fallback)
	against installed components in Workspace/SpawnedComponents when Visual Inspect or Multimeter is active.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ATTR_DIAG_TOOL = "SelectedDiagnosticTool"
local ATTR_SOCKET_SLOT = "SocketSlot"
local LOCAL_SPAWNED_FOLDER_NAME = "LocalSpawnedComponents"
local RAY_DISTANCE = 64
local HOVER_THROTTLE_SEC = 0.06
local MAX_SCREEN_TAP_DISTANCE_PX = 44
local PROBE_GREEN = Color3.fromRGB(34, 197, 94)

local localPlayer = Players.LocalPlayer
local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 10)
if remotesFolder == nil then
	warn("[DiagnosticTools] ReplicatedStorage/Remotes timed out")
	return
end
local diagRemote = remotesFolder:WaitForChild("BenchDiagnostic", 10)
if diagRemote == nil or not diagRemote:IsA("RemoteEvent") then
	warn("[DiagnosticTools] BenchDiagnostic RemoteEvent missing")
	return
end
local BenchDiagnostic = diagRemote

local connections: { RBXScriptConnection } = {}
local lastHoverTime = 0

local hoverHighlight = Instance.new("Highlight")
hoverHighlight.Name = "DiagnosticProbeHighlight"
hoverHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
hoverHighlight.FillColor = PROBE_GREEN
hoverHighlight.OutlineColor = PROBE_GREEN
hoverHighlight.FillTransparency = 0.60
hoverHighlight.OutlineTransparency = 0.05
hoverHighlight.Enabled = false
hoverHighlight.Parent = script

local function getActiveTool(): string
	local raw = localPlayer:GetAttribute(ATTR_DIAG_TOOL)
	if typeof(raw) == "string" then
		return raw
	end
	return ""
end

local function isWorldProbeTool(toolName: string): boolean
	return toolName == "VISUAL_INSPECT" or toolName == "MULTIMETER"
end

local function resolveSlotFromInstance(hitInst: Instance): string?
	local spawnedFolder = Workspace:FindFirstChild(LOCAL_SPAWNED_FOLDER_NAME)
	if spawnedFolder ~= nil and hitInst:IsDescendantOf(spawnedFolder) then
		local current: Instance? = hitInst
		while current ~= nil and current.Parent ~= spawnedFolder do
			current = current.Parent
		end
		if current ~= nil and current.Parent == spawnedFolder then
			return current.Name
		end
	end

	local current: Instance? = hitInst
	while current ~= nil and current ~= Workspace do
		local attr = current:GetAttribute(ATTR_SOCKET_SLOT)
		if typeof(attr) == "string" and attr ~= "" then
			return attr
		end
		current = current.Parent
	end

	return nil
end

local function findTargetAtScreenPos(x: number, y: number): (string?, Instance?)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return nil, nil
	end

	local includeTargets: { Instance } = {}
	local spawnedFolder = Workspace:FindFirstChild(LOCAL_SPAWNED_FOLDER_NAME)
	if spawnedFolder ~= nil then
		table.insert(includeTargets, spawnedFolder)
	end
	local socketsFolder = Workspace:FindFirstChild("BenchSockets")
	if socketsFolder ~= nil then
		table.insert(includeTargets, socketsFolder)
	end

	if #includeTargets == 0 then
		return nil, nil
	end

	local unitRay = camera:ViewportPointToRay(x, y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = includeTargets

	local hit = Workspace:Raycast(unitRay.Origin, unitRay.Direction * RAY_DISTANCE, params)
	if hit ~= nil and hit.Instance ~= nil then
		local slotName = resolveSlotFromInstance(hit.Instance)
		if slotName ~= nil then
			local targetObj: Instance = hit.Instance
			if spawnedFolder ~= nil and hit.Instance:IsDescendantOf(spawnedFolder) then
				local direct = spawnedFolder:FindFirstChild(slotName)
				if direct ~= nil then
					targetObj = direct
				end
			end
			return slotName, targetObj
		end
	end

	-- Mobile touch proximity fallback over installed components
	if spawnedFolder == nil then
		return nil, nil
	end

	local tapPos = Vector2.new(x, y)
	local bestSlot: string? = nil
	local bestInst: Instance? = nil
	local bestDist = MAX_SCREEN_TAP_DISTANCE_PX

	for _, child in spawnedFolder:GetChildren() do
		local worldPos: Vector3? = nil
		if child:IsA("BasePart") then
			worldPos = child.Position
		elseif child:IsA("Model") then
			worldPos = child:GetPivot().Position
		end
		if worldPos ~= nil then
			local screenPoint = camera:WorldToViewportPoint(worldPos)
			if screenPoint.Z > 0 then
				local dist = (Vector2.new(screenPoint.X, screenPoint.Y) - tapPos).Magnitude
				if dist <= bestDist then
					bestDist = dist
					bestSlot = child.Name
					bestInst = child
				end
			end
		end
	end

	return bestSlot, bestInst
end

local function clearHoverHighlight()
	hoverHighlight.Enabled = false
	hoverHighlight.Adornee = nil
end

local function handleWorldProbe(x: number, y: number)
	local activeTool = getActiveTool()
	if not isWorldProbeTool(activeTool) then
		return
	end

	local targetSlot, targetObj = findTargetAtScreenPos(x, y)
	if targetSlot == nil then
		return
	end

	if targetObj ~= nil then
		hoverHighlight.Adornee = targetObj
		hoverHighlight.Enabled = true
	end

	-- Pass nil railKey on world component taps so server infers rail group from targetSlot (Fix #13)
	BenchDiagnostic:FireServer(activeTool, targetSlot, nil)
end

table.insert(
	connections,
	localPlayer:GetAttributeChangedSignal(ATTR_DIAG_TOOL):Connect(function()
		if not isWorldProbeTool(getActiveTool()) then
			clearHoverHighlight()
		end
	end)
)

table.insert(
	connections,
	UserInputService.TouchTapInWorld:Connect(function(touchPos: Vector2, processedByUI: boolean)
		if processedByUI then
			return
		end
		handleWorldProbe(touchPos.X, touchPos.Y)
	end)
)

table.insert(
	connections,
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			handleWorldProbe(input.Position.X, input.Position.Y)
		end
	end)
)

table.insert(
	connections,
	UserInputService.InputChanged:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		if not isWorldProbeTool(getActiveTool()) then
			clearHoverHighlight()
			return
		end
		local now = os.clock()
		if (now - lastHoverTime) < HOVER_THROTTLE_SEC then
			return
		end
		lastHoverTime = now

		local _, targetObj = findTargetAtScreenPos(input.Position.X, input.Position.Y)
		if targetObj ~= nil then
			hoverHighlight.Adornee = targetObj
			hoverHighlight.Enabled = true
		else
			clearHoverHighlight()
		end
	end)
)

script.Destroying:Connect(function()
	for _, conn in connections do
		conn:Disconnect()
	end
	table.clear(connections)
	hoverHighlight:Destroy()
end)
