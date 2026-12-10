--!strict
--[[
	BenchVisualRenderer (StarterPlayer/StarterPlayerScripts/BenchVisualRenderer.client.luau)
	Client-only per-player 3D component renderer driven strictly by sanitized bench_view
	state from BenchStateUpdate, ensuring full multi-player isolation without server part replication.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local UIFolder = script.Parent:WaitForChild("UI", 10)
if UIFolder == nil then
	warn("[BenchVisualRenderer] UI folder not found")
	return
end

local BenchClientTypes = require(UIFolder:WaitForChild("BenchClientTypes"))

type ClientBenchView = BenchClientTypes.ClientBenchView
type ClientSessionPayload = BenchClientTypes.ClientSessionPayload
type ClientActionPayload = BenchClientTypes.ClientActionPayload

local LOCAL_FOLDER_NAME = "LocalSpawnedComponents"
local SOCKET_TAG = "BenchSocket"
local ATTR_SOCKET_SLOT = "SocketSlot"
local ATTR_COMPONENT_ID = "ComponentId"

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

local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 10)
if remotesFolder == nil then
	warn("[BenchVisualRenderer] ReplicatedStorage/Remotes timed out")
	return
end

local BenchStateUpdate = remotesFolder:WaitForChild("BenchStateUpdate", 10)
if BenchStateUpdate == nil or not BenchStateUpdate:IsA("RemoteEvent") then
	warn("[BenchVisualRenderer] BenchStateUpdate RemoteEvent missing")
	return
end

local existingLocal = Workspace:FindFirstChild(LOCAL_FOLDER_NAME)
if existingLocal ~= nil then
	existingLocal:Destroy()
end

local localSpawnedFolder = Instance.new("Folder")
localSpawnedFolder.Name = LOCAL_FOLDER_NAME
localSpawnedFolder.Parent = Workspace

local connections: { RBXScriptConnection } = {}
local renderedSignatures: { [string]: string } = {}
local latestBenchView: ClientBenchView? = nil
local benchSocketsConn: RBXScriptConnection? = nil

local function trackConnection(conn: RBXScriptConnection)
	table.insert(connections, conn)
end

local function isCaseFanSlotOrId(slotName: string, componentId: string): boolean
	if string.sub(slotName, 1, 4) == "Fan_" then
		return true
	end
	return string.sub(string.lower(componentId), 1, 4) == "fan_"
end

local function resolveModelName(slotName: string, componentId: string): string?
	local direct = SLOT_TO_MODEL_NAME[slotName]
	if direct ~= nil then
		return direct
	end
	local lower = string.lower(componentId)
	if string.sub(lower, 1, 5) == "case_" then
		return "Mesh_PC_Case"
	elseif string.sub(lower, 1, 5) == "mobo_" then
		return "Mesh_PC_Motherboard"
	elseif string.sub(lower, 1, 4) == "cpu_" then
		return "Mesh_PC_CPU"
	elseif string.sub(lower, 1, 7) == "cooler_" then
		return "Mesh_PC_Cooler"
	elseif string.sub(lower, 1, 4) == "ram_" then
		return "Mesh_PC_RAM"
	elseif string.sub(lower, 1, 4) == "gpu_" then
		return "Mesh_PC_GPU"
	elseif string.sub(lower, 1, 4) == "ssd_" then
		return "Mesh_PC_Storage"
	elseif string.sub(lower, 1, 4) == "psu_" then
		return "Mesh_PC_PSU"
	elseif isCaseFanSlotOrId(slotName, componentId) then
		return "Mesh_PC_Fan"
	end
	return nil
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

local function createProceduralFanModel(slotName: string, componentId: string): Model
	local fanModel = Instance.new("Model")
	fanModel.Name = slotName
	fanModel:SetAttribute(ATTR_SOCKET_SLOT, slotName)
	fanModel:SetAttribute(ATTR_COMPONENT_ID, componentId)

	local isTopMount = slotName == "Fan_TOP_1"
	local frameSize = if isTopMount then Vector3.new(0.42, 0.09, 0.42) else Vector3.new(0.09, 0.42, 0.42)
	local hubSize = if isTopMount then Vector3.new(0.14, 0.11, 0.14) else Vector3.new(0.11, 0.14, 0.14)
	local bladeSizeA = if isTopMount then Vector3.new(0.32, 0.03, 0.09) else Vector3.new(0.03, 0.32, 0.09)
	local bladeSizeB = if isTopMount then Vector3.new(0.09, 0.03, 0.32) else Vector3.new(0.03, 0.09, 0.32)

	local function makePart(name: string, size: Vector3, color: Color3, offset: Vector3): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = true
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = color
		p.Size = size
		p.CFrame = CFrame.new(offset)
		p:SetAttribute(ATTR_SOCKET_SLOT, slotName)
		p.Parent = fanModel
		return p
	end

	local framePart = makePart("FanFrame", frameSize, Color3.fromRGB(30, 34, 40), Vector3.zero)
	makePart("FanHub", hubSize, Color3.fromRGB(249, 115, 22), Vector3.zero)
	makePart("FanBladeA", bladeSizeA, Color3.fromRGB(46, 52, 62), Vector3.zero)
	makePart("FanBladeB", bladeSizeB, Color3.fromRGB(46, 52, 62), Vector3.zero)

	local arrowOffset = if isTopMount then Vector3.new(0, 0.06, 0) else Vector3.new(0.06, 0, 0)
	local arrowSize = if isTopMount then Vector3.new(0.16, 0.02, 0.16) else Vector3.new(0.02, 0.16, 0.16)
	makePart("AirflowIndicator", arrowSize, Color3.fromRGB(34, 197, 94), arrowOffset)

	fanModel.PrimaryPart = framePart
	return fanModel
end

local function configureRenderedClone(inst: Instance, slotName: string, componentId: string)
	inst.Name = slotName
	inst:SetAttribute(ATTR_SOCKET_SLOT, slotName)
	inst:SetAttribute(ATTR_COMPONENT_ID, componentId)

	local isSmallPart = slotName == "CPU" or slotName == "Storage" or string.sub(slotName, 1, 4) == "RAM_"
	if inst:IsA("BasePart") then
		inst.Anchored = true
		inst.Transparency = 0
		inst.CanCollide = false
		inst.CanQuery = true
		if isSmallPart then
			inst.CastShadow = false
		end
	end
	for _, desc in inst:GetDescendants() do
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
end

local function removeSlotVisual(slotName: string)
	renderedSignatures[slotName] = nil
	local existing = localSpawnedFolder:FindFirstChild(slotName)
	if existing ~= nil then
		existing:Destroy()
	end
end

local function spawnSlotVisual(slotName: string, componentId: string, orientation: string?)
	local targetSocket = findSocketInstance(slotName)
	if targetSocket == nil then
		return
	end

	removeSlotVisual(slotName)

	local targetCFrame = getSocketCFrame(targetSocket)
	if isCaseFanSlotOrId(slotName, componentId) and orientation == "EXHAUST" then
		targetCFrame = targetCFrame * CFrame.Angles(0, math.pi, 0)
	end

	local expectedModelName = resolveModelName(slotName, componentId)
	local modelsFolder = ReplicatedStorage:FindFirstChild("ComponentModels")
		or ReplicatedStorage:WaitForChild("ComponentModels", 5)

	local template: Instance? = nil
	if modelsFolder ~= nil and expectedModelName ~= nil then
		template = modelsFolder:FindFirstChild(expectedModelName)
	end

	local spawned: Instance
	if template ~= nil and (template:IsA("Model") or template:IsA("BasePart")) then
		template.Archivable = true
		spawned = template:Clone()
		configureRenderedClone(spawned, slotName, componentId)
	elseif isCaseFanSlotOrId(slotName, componentId) then
		spawned = createProceduralFanModel(slotName, componentId)
	else
		local fallbackPart = Instance.new("Part")
		fallbackPart.Size = Vector3.new(0.45, 0.25, 0.45)
		fallbackPart.Color = Color3.fromRGB(249, 115, 22)
		fallbackPart.Material = Enum.Material.SmoothPlastic
		configureRenderedClone(fallbackPart, slotName, componentId)
		spawned = fallbackPart
	end

	if spawned:IsA("PVInstance") then
		spawned:PivotTo(targetCFrame)
	end
	spawned.Parent = localSpawnedFolder
	renderedSignatures[slotName] = `{componentId}|{orientation or ""}`
end

local function syncFromBenchView(benchView: ClientBenchView?)
	latestBenchView = benchView
	if benchView == nil or benchView.installed_parts == nil then
		for slotName, _ in renderedSignatures do
			removeSlotVisual(slotName)
		end
		return
	end

	local activeSlots: { [string]: boolean } = {}
	for slotName, partData in benchView.installed_parts do
		if partData.installed ~= false and typeof(partData.id) == "string" and partData.id ~= "" then
			activeSlots[slotName] = true
			local nextSig = `{partData.id}|{partData.orientation or ""}`
			if renderedSignatures[slotName] ~= nextSig or localSpawnedFolder:FindFirstChild(slotName) == nil then
				spawnSlotVisual(slotName, partData.id, partData.orientation)
			end
		end
	end

	for slotName, _ in table.clone(renderedSignatures) do
		if not activeSlots[slotName] then
			removeSlotVisual(slotName)
		end
	end
end

local function attachBenchSocketsListener(socketsFolder: Instance)
	if benchSocketsConn ~= nil then
		benchSocketsConn:Disconnect()
		benchSocketsConn = nil
	end
	benchSocketsConn = socketsFolder.DescendantAdded:Connect(function()
		if latestBenchView ~= nil then
			syncFromBenchView(latestBenchView)
		end
	end)
end

local existingSockets = Workspace:FindFirstChild("BenchSockets")
if existingSockets ~= nil then
	attachBenchSocketsListener(existingSockets)
end

trackConnection(Workspace.ChildAdded:Connect(function(child: Instance)
	if child.Name == "BenchSockets" then
		attachBenchSocketsListener(child)
		if latestBenchView ~= nil then
			task.defer(function()
				syncFromBenchView(latestBenchView)
			end)
		end
	end
end))

trackConnection(CollectionService:GetInstanceAddedSignal(SOCKET_TAG):Connect(function()
	if latestBenchView ~= nil then
		syncFromBenchView(latestBenchView)
	end
end))

trackConnection(BenchStateUpdate.OnClientEvent:Connect(function(eventType: unknown, rawPayload: unknown)
	if typeof(eventType) ~= "string" or typeof(rawPayload) ~= "table" then
		return
	end
	if eventType == "SESSION_STARTED" then
		local payload = rawPayload :: ClientSessionPayload
		if payload.ok == true then
			table.clear(renderedSignatures)
			for _, child in localSpawnedFolder:GetChildren() do
				child:Destroy()
			end
			syncFromBenchView(payload.bench_view)
		end
	elseif eventType == "ACTION_RESULT" then
		local payload = rawPayload :: ClientActionPayload
		if payload.bench_view ~= nil then
			syncFromBenchView(payload.bench_view)
		end
	end
end))

script.Destroying:Connect(function()
	for _, conn in connections do
		conn:Disconnect()
	end
	table.clear(connections)
	if benchSocketsConn ~= nil then
		benchSocketsConn:Disconnect()
		benchSocketsConn = nil
	end
	if localSpawnedFolder.Parent ~= nil then
		localSpawnedFolder:Destroy()
	end
end)
