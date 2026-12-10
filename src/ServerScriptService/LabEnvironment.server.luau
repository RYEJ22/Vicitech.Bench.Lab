--!strict
--[[
	LabEnvironment (ServerScriptService/LabEnvironment.server.luau)
	Builds a lightweight, low-draw-call indoor workshop lab room (~32x16x32 studs)
	around Mesh_Env_Workbench, configures indoor Lighting, and places SpawnLocation.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local POSTER_FALLBACK: { [string]: string } = {
	POSTER_SOP_TITLE = "VICITECH BENCH LAB — STANDAR SOP KESELAMATAN",
	POSTER_SOP_RULE_1 = "1. Pastikan sakelar PSU MATI (O) dan kabel AC TERCABUT sebelum menyentuh komponen.",
	POSTER_SOP_RULE_2 = "2. Pasang Standoff casing sebelum mendudukkan Motherboard agar terhindar dari korsleting.",
	POSTER_SOP_RULE_3 = "3. Oleskan Thermal Paste dan lepas plastik pelindung heatsink sebelum memasang Cooler.",
	POSTER_SOP_RULE_4 = "4. Gunakan titik socket yang sesuai lalu jalankan Verifikasi Rakitan saat selesai.",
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

local locTable = loadLocalizationTable()

local function getPosterText(key: string): string
	if locTable ~= nil then
		local value = locTable[key]
		if typeof(value) == "string" and value ~= "" then
			return value
		end
	end
	return POSTER_FALLBACK[key] or ""
end

local ROOM_WIDTH = 32
local ROOM_HEIGHT = 16
local ROOM_DEPTH = 32
local WALL_THICKNESS = 1

local COLOR_WALL = Color3.fromRGB(28, 32, 38)
local COLOR_FLOOR = Color3.fromRGB(30, 34, 40) -- #1E2228
local COLOR_CEILING = Color3.fromRGB(22, 25, 30)
local COLOR_ACCENT = Color3.fromRGB(249, 115, 22) -- #F97316
local COLOR_INK = Color3.fromRGB(244, 241, 234) -- #F4F1EA
local COLOR_SURFACE = Color3.fromRGB(20, 22, 25) -- #141619
local COLOR_LED = Color3.fromRGB(244, 241, 234)

local function makeRoomPart(
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	collidable: boolean,
	castShadow: boolean
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = collidable
	part.CanQuery = collidable
	part.CanTouch = false
	part.CastShadow = castShadow
	part.Material = material
	part.Color = color
	part.Size = size
	part.CFrame = cf
	return part
end

local function measureWorkbench(): (number, number, number, number)
	local workbench = Workspace:FindFirstChild("Mesh_Env_Workbench") or Workspace:WaitForChild("Mesh_Env_Workbench", 15)
	if workbench ~= nil then
		if workbench:IsA("Model") then
			local bboxCFrame, bboxSize = workbench:GetBoundingBox()
			local floorY = bboxCFrame.Position.Y - bboxSize.Y * 0.5
			return bboxCFrame.Position.X, floorY, bboxCFrame.Position.Z, bboxSize.Z
		elseif workbench:IsA("BasePart") then
			local floorY = workbench.Position.Y - workbench.Size.Y * 0.5
			return workbench.Position.X, floorY, workbench.Position.Z, workbench.Size.Z
		end
	end

	local floorY = 0
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate ~= nil and baseplate:IsA("BasePart") then
		floorY = baseplate.Position.Y + baseplate.Size.Y * 0.5
	end
	return 0, floorY, -12, 4
end

local function createSOPPoster(centerX: number, floorY: number, backWallZ: number): Part
	local board = makeRoomPart(
		"SOPPosterBoard",
		Vector3.new(10, 5.5, 0.2),
		CFrame.new(centerX, floorY + 7.2, backWallZ + 0.12),
		COLOR_SURFACE,
		Enum.Material.SmoothPlastic,
		false,
		false
	)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "SOPPosterGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0.25

	local container = Instance.new("Frame")
	container.Name = "PosterFrame"
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundColor3 = COLOR_SURFACE
	container.BorderSizePixel = 0

	local border = Instance.new("UIStroke")
	border.Color = COLOR_ACCENT
	border.Thickness = 6
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.Parent = container

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 18)
	pad.PaddingRight = UDim.new(0, 18)
	pad.PaddingTop = UDim.new(0, 14)
	pad.PaddingBottom = UDim.new(0, 14)
	pad.Parent = container

	local header = Instance.new("TextLabel")
	header.Name = "PosterTitle"
	header.Size = UDim2.fromScale(1, 0.24)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.GothamBold
	header.Text = getPosterText("POSTER_SOP_TITLE")
	header.TextColor3 = COLOR_ACCENT
	header.TextScaled = true
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Parent = container

	local body = Instance.new("TextLabel")
	body.Name = "PosterRules"
	body.Position = UDim2.fromScale(0, 0.28)
	body.Size = UDim2.fromScale(1, 0.72)
	body.BackgroundTransparency = 1
	body.Font = Enum.Font.GothamMedium
	body.Text = table.concat({
		getPosterText("POSTER_SOP_RULE_1"),
		getPosterText("POSTER_SOP_RULE_2"),
		getPosterText("POSTER_SOP_RULE_3"),
		getPosterText("POSTER_SOP_RULE_4"),
	}, "\n")
	body.TextColor3 = COLOR_INK
	body.TextScaled = true
	body.TextWrapped = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.Parent = container

	container.Parent = gui
	gui.Parent = board
	return board
end

local function createCeilingLED(name: string, position: Vector3): Part
	local panel =
		makeRoomPart(name, Vector3.new(6, 0.25, 2.5), CFrame.new(position), COLOR_LED, Enum.Material.Neon, false, false)

	local surfaceLight = Instance.new("SurfaceLight")
	surfaceLight.Name = "PanelLight"
	surfaceLight.Face = Enum.NormalId.Bottom
	surfaceLight.Brightness = 0.7
	surfaceLight.Range = 28
	surfaceLight.Angle = 120
	surfaceLight.Shadows = false
	surfaceLight.Color = COLOR_LED
	surfaceLight.Parent = panel

	return panel
end

local function configureLighting()
	Lighting.GlobalShadows = true
	Lighting.Ambient = Color3.fromRGB(68, 72, 80)
	Lighting.OutdoorAmbient = Color3.fromRGB(52, 56, 64)
	Lighting.Brightness = 1.6
	Lighting.ClockTime = 14
	Lighting.EnvironmentDiffuseScale = 0.35
	Lighting.EnvironmentSpecularScale = 0.45

	local existingCC = Lighting:FindFirstChild("ViciTechLabColorCorrection")
	local colorCorrection: ColorCorrectionEffect
	if existingCC ~= nil and existingCC:IsA("ColorCorrectionEffect") then
		colorCorrection = existingCC
	else
		colorCorrection = Instance.new("ColorCorrectionEffect")
		colorCorrection.Name = "ViciTechLabColorCorrection"
		colorCorrection.Parent = Lighting
	end

	colorCorrection.Enabled = true
	colorCorrection.Brightness = 0.02
	colorCorrection.Contrast = 0.06
	colorCorrection.Saturation = 0.05
	colorCorrection.TintColor = Color3.fromRGB(255, 252, 248)
end

local function positionSpawnLocation(centerX: number, floorY: number, centerZ: number)
	local existingSpawn = Workspace:FindFirstChildOfClass("SpawnLocation")
	local spawnPart: SpawnLocation
	if existingSpawn ~= nil then
		spawnPart = existingSpawn
	else
		spawnPart = Instance.new("SpawnLocation")
		spawnPart.Name = "LabSpawnLocation"
	end

	spawnPart.Size = Vector3.new(6, 1, 6)
	spawnPart.Anchored = true
	spawnPart.CanCollide = true
	spawnPart.Neutral = true
	spawnPart.Duration = 0
	spawnPart.Material = Enum.Material.SmoothPlastic
	spawnPart.Color = COLOR_FLOOR
	spawnPart.CFrame =
		CFrame.lookAt(Vector3.new(centerX, floorY + 0.5, centerZ + 8.5), Vector3.new(centerX, floorY + 0.5, centerZ))

	if spawnPart.Parent == nil then
		spawnPart.Parent = Workspace
	end
end

local function buildLabRoom()
	local existingRoom = Workspace:FindFirstChild("LabRoom")
	if existingRoom ~= nil then
		existingRoom:Destroy()
	end

	local centerX, floorY, centerZ, benchDepth = measureWorkbench()
	local backWallZ = centerZ - benchDepth * 0.5 - 2.0
	local roomCenterZ = backWallZ + ROOM_DEPTH * 0.5
	local halfW = ROOM_WIDTH * 0.5
	local halfT = WALL_THICKNESS * 0.5
	local wallMidY = floorY + ROOM_HEIGHT * 0.5
	local trimY = floorY + 3.2

	local roomFolder = Instance.new("Folder")
	roomFolder.Name = "LabRoom"

	-- Floor, ceiling, and 4 walls
	makeRoomPart(
		"Floor",
		Vector3.new(ROOM_WIDTH, 1, ROOM_DEPTH),
		CFrame.new(centerX, floorY - 0.5, roomCenterZ),
		COLOR_FLOOR,
		Enum.Material.SmoothPlastic,
		true,
		true
	).Parent =
		roomFolder

	makeRoomPart(
		"Ceiling",
		Vector3.new(ROOM_WIDTH, 1, ROOM_DEPTH),
		CFrame.new(centerX, floorY + ROOM_HEIGHT + 0.5, roomCenterZ),
		COLOR_CEILING,
		Enum.Material.SmoothPlastic,
		true,
		true
	).Parent =
		roomFolder

	makeRoomPart(
		"BackWall",
		Vector3.new(ROOM_WIDTH, ROOM_HEIGHT, WALL_THICKNESS),
		CFrame.new(centerX, wallMidY, backWallZ - halfT),
		COLOR_WALL,
		Enum.Material.SmoothPlastic,
		true,
		true
	).Parent =
		roomFolder

	makeRoomPart(
		"FrontWall",
		Vector3.new(ROOM_WIDTH, ROOM_HEIGHT, WALL_THICKNESS),
		CFrame.new(centerX, wallMidY, backWallZ + ROOM_DEPTH + halfT),
		COLOR_WALL,
		Enum.Material.SmoothPlastic,
		true,
		true
	).Parent =
		roomFolder

	makeRoomPart(
		"LeftWall",
		Vector3.new(WALL_THICKNESS, ROOM_HEIGHT, ROOM_DEPTH),
		CFrame.new(centerX - halfW - halfT, wallMidY, roomCenterZ),
		COLOR_WALL,
		Enum.Material.SmoothPlastic,
		true,
		true
	).Parent =
		roomFolder

	makeRoomPart(
		"RightWall",
		Vector3.new(WALL_THICKNESS, ROOM_HEIGHT, ROOM_DEPTH),
		CFrame.new(centerX + halfW + halfT, wallMidY, roomCenterZ),
		COLOR_WALL,
		Enum.Material.SmoothPlastic,
		true,
		true
	).Parent =
		roomFolder

	-- 4 industrial orange accent trim strips (#F97316)
	makeRoomPart(
		"AccentTrim_Back",
		Vector3.new(ROOM_WIDTH, 0.45, 0.15),
		CFrame.new(centerX, trimY, backWallZ + 0.075),
		COLOR_ACCENT,
		Enum.Material.SmoothPlastic,
		false,
		false
	).Parent =
		roomFolder

	makeRoomPart(
		"AccentTrim_Front",
		Vector3.new(ROOM_WIDTH, 0.45, 0.15),
		CFrame.new(centerX, trimY, backWallZ + ROOM_DEPTH - 0.075),
		COLOR_ACCENT,
		Enum.Material.SmoothPlastic,
		false,
		false
	).Parent =
		roomFolder

	makeRoomPart(
		"AccentTrim_Left",
		Vector3.new(0.15, 0.45, ROOM_DEPTH),
		CFrame.new(centerX - halfW + 0.075, trimY, roomCenterZ),
		COLOR_ACCENT,
		Enum.Material.SmoothPlastic,
		false,
		false
	).Parent =
		roomFolder

	makeRoomPart(
		"AccentTrim_Right",
		Vector3.new(0.15, 0.45, ROOM_DEPTH),
		CFrame.new(centerX + halfW - 0.075, trimY, roomCenterZ),
		COLOR_ACCENT,
		Enum.Material.SmoothPlastic,
		false,
		false
	).Parent =
		roomFolder

	-- 2 ceiling LED panels + 1 downward SpotLight over the workbench
	createCeilingLED("CeilingLED_Left", Vector3.new(centerX - 6, floorY + ROOM_HEIGHT - 0.15, centerZ + 4)).Parent =
		roomFolder
	createCeilingLED("CeilingLED_Right", Vector3.new(centerX + 6, floorY + ROOM_HEIGHT - 0.15, centerZ + 4)).Parent =
		roomFolder

	local spotFixture = makeRoomPart(
		"WorkbenchSpotLightFixture",
		Vector3.new(2.2, 0.25, 1.2),
		CFrame.new(centerX, floorY + ROOM_HEIGHT - 0.15, centerZ + 0.5),
		COLOR_LED,
		Enum.Material.Neon,
		false,
		false
	)
	local spotLight = Instance.new("SpotLight")
	spotLight.Name = "WorkbenchSpotLight"
	spotLight.Face = Enum.NormalId.Bottom
	spotLight.Brightness = 2.4
	spotLight.Range = 24
	spotLight.Angle = 72
	spotLight.Color = Color3.fromRGB(255, 248, 236)
	spotLight.Shadows = true
	spotLight.Parent = spotFixture
	spotFixture.Parent = roomFolder

	-- SOP Poster behind the workbench
	createSOPPoster(centerX, floorY, backWallZ).Parent = roomFolder

	roomFolder.Parent = Workspace
	configureLighting()
	positionSpawnLocation(centerX, floorY, centerZ)
end

task.spawn(buildLabRoom)
