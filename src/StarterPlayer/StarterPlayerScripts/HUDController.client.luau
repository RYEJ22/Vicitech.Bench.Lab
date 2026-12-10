--!strict
--[[
	HUDController (StarterPlayer/StarterPlayerScripts/HUDController.client.luau)
	Mobile-first workshop HUD using DESIGN.md color tokens and modular UI controllers.
	Coordinates MainMenuOverlay, SOPChecklistSidebar, ResultModal, BenchCameraController,
	SoundFeedback, component tray, power/prep dock, and educational toast feedback.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local UIFolder = script.Parent:WaitForChild("UI", 10)
if UIFolder == nil then
	warn("[HUDController] UI folder not found")
	return
end

local BenchCameraController = require(UIFolder:WaitForChild("BenchCameraController"))
local BenchClientTypes = require(UIFolder:WaitForChild("BenchClientTypes"))
local CableDrawer = require(UIFolder:WaitForChild("CableDrawer"))
local DiagnosticToolbar = require(UIFolder:WaitForChild("DiagnosticToolbar"))
local MainMenuOverlay = require(UIFolder:WaitForChild("MainMenuOverlay"))
local ResultModal = require(UIFolder:WaitForChild("ResultModal"))
local SOPChecklistSidebar = require(UIFolder:WaitForChild("SOPChecklistSidebar"))
local SoundFeedback = require(UIFolder:WaitForChild("SoundFeedback"))
local UITheme = require(UIFolder:WaitForChild("UITheme"))

local Colors = UITheme.Colors
local SURFACE = Colors.SURFACE
local SURFACE_ALT = Colors.SURFACE_ALT
local INK = Colors.INK
local INK_MUTED = Colors.INK_MUTED
local BORDER = Colors.BORDER
local ACCENT = Colors.ACCENT
local SUCCESS = Colors.SUCCESS
local WARNING = Colors.WARNING
local DANGER = Colors.DANGER

local ATTR_SELECTED_PART = "SelectedBenchPartId"
local ATTR_DIAG_TOOL = "SelectedDiagnosticTool"
local ATTR_REMOVE_MODE = "RemoveModeActive"
local ATTR_FAN_ORIENTATION = "SelectedFanOrientation"
local DEBUG_MODE = false
local TOAST_DURATION_SEC = 4.0
local TWEEN_DURATION_SEC = 0.16

local function debugLog(message: string)
	if DEBUG_MODE then
		print(message)
	end
end

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui", 10)
local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 10)
if playerGui == nil or remotesFolder == nil then
	warn("[HUDController] PlayerGui or Remotes timed out")
	return
end

local selectRemote = remotesFolder:WaitForChild("SelectScenario", 10)
local syncRemote = remotesFolder:WaitForChild("BenchRequestSync", 10)
local restartRemote = remotesFolder:WaitForChild("RestartSession", 10)
local installRemote = remotesFolder:WaitForChild("InstallComponent", 10)
local actionRemote = remotesFolder:WaitForChild("BenchAction", 10)
local diagRemote = remotesFolder:WaitForChild("BenchDiagnostic", 10)
local verifyRemote = remotesFolder:WaitForChild("BenchVerify", 10)
local stateRemote = remotesFolder:WaitForChild("BenchStateUpdate", 10)
if
	selectRemote == nil
	or syncRemote == nil
	or restartRemote == nil
	or installRemote == nil
	or actionRemote == nil
	or diagRemote == nil
	or verifyRemote == nil
	or stateRemote == nil
	or not selectRemote:IsA("RemoteEvent")
	or not syncRemote:IsA("RemoteEvent")
	or not restartRemote:IsA("RemoteEvent")
	or not installRemote:IsA("RemoteEvent")
	or not actionRemote:IsA("RemoteEvent")
	or not diagRemote:IsA("RemoteEvent")
	or not verifyRemote:IsA("RemoteEvent")
	or not stateRemote:IsA("RemoteEvent")
then
	warn("[HUDController] Required RemoteEvent missing")
	return
end

local SelectScenario = selectRemote
local BenchRequestSync = syncRemote
local RestartSession = restartRemote
local InstallComponent = installRemote
local BenchAction = actionRemote
local BenchDiagnostic = diagRemote
local BenchVerify = verifyRemote
local BenchStateUpdate = stateRemote

localPlayer:SetAttribute(ATTR_REMOVE_MODE, false)
localPlayer:SetAttribute(ATTR_FAN_ORIENTATION, "INTAKE")

local connections: { RBXScriptConnection } = {}
local trayConnections: { RBXScriptConnection } = {}
local trayButtonsById: { [string]: { button: TextButton, stroke: UIStroke } } = {}

local function trackConnection(conn: RBXScriptConnection)
	table.insert(connections, conn)
end

local function safeRequireComponents(): { [string]: { name: string?, category: string?, tooltip_key: string? } }?
	local dataFolder = ReplicatedStorage:FindFirstChild("Data")
	if dataFolder == nil then
		return nil
	end
	local mod = dataFolder:FindFirstChild("Components")
	if mod == nil or not mod:IsA("ModuleScript") then
		return nil
	end
	local ok, result = pcall(require, mod)
	if not ok or typeof(result) ~= "table" then
		return nil
	end
	return result :: { [string]: { name: string?, category: string?, tooltip_key: string? } }
end

local componentsTable = safeRequireComponents()

-- Build ScreenGui shell before assigning Parent
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ViciTechBenchHUD"
screenGui.ResetOnSpawn = false
screenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local hudRoot = Instance.new("Frame")
hudRoot.Name = "HUDRoot"
hudRoot.Size = UDim2.fromScale(1, 1)
hudRoot.BackgroundTransparency = 1
hudRoot.Visible = false

-- 1. Top Status Bar
local topBar = Instance.new("Frame")
topBar.Name = "TopStatusBar"
topBar.AnchorPoint = Vector2.new(0.5, 0)
topBar.Position = UDim2.fromScale(0.5, 0.015)
topBar.Size = UDim2.fromScale(0.97, 0.088)
topBar.BackgroundColor3 = SURFACE
topBar.BackgroundTransparency = 0.06
UITheme.AddCorner(topBar, 8)
UITheme.AddStroke(topBar, BORDER, 1.5)
UITheme.AddMinTouchConstraint(topBar, 280, 46)
UITheme.AddPadding(topBar, 10, 10, 4, 4)

local topLayout = Instance.new("UIListLayout")
topLayout.FillDirection = Enum.FillDirection.Horizontal
topLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
topLayout.VerticalAlignment = Enum.VerticalAlignment.Center
topLayout.Padding = UDim.new(0.008, 0)
topLayout.Parent = topBar

local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "ScenarioTitle"
titleLabel.Size = UDim2.fromScale(0.27, 0.86)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Text = UITheme.Localize("UI_HUD_DEFAULT_TITLE")
titleLabel.TextColor3 = INK
titleLabel.TextScaled = true
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
UITheme.AddTextLimit(titleLabel, 10, 18)
titleLabel.Parent = topBar

local modeBadge = Instance.new("TextLabel")
modeBadge.Name = "ModeBadge"
modeBadge.Size = UDim2.fromScale(0.11, 0.78)
modeBadge.BackgroundColor3 = SURFACE_ALT
modeBadge.Font = Enum.Font.GothamMedium
modeBadge.Text = UITheme.Localize("UI_HUD_MODE_PRACTICE")
modeBadge.TextColor3 = INK_MUTED
modeBadge.TextScaled = true
UITheme.AddCorner(modeBadge, 6)
local modeStroke = UITheme.AddStroke(modeBadge, BORDER, 1)
UITheme.AddTextLimit(modeBadge, 10, 13)
modeBadge.Parent = topBar

local scoreBadge = Instance.new("TextLabel")
scoreBadge.Name = "SOPScoreBadge"
scoreBadge.Size = UDim2.fromScale(0.13, 0.78)
scoreBadge.BackgroundColor3 = SURFACE_ALT
scoreBadge.Font = Enum.Font.GothamBold
scoreBadge.Text = `{UITheme.Localize("UI_HUD_SOP_SCORE")}: 100`
scoreBadge.TextColor3 = SUCCESS
scoreBadge.TextScaled = true
UITheme.AddCorner(scoreBadge, 6)
local scoreStroke = UITheme.AddStroke(scoreBadge, SUCCESS, 1.5)
UITheme.AddTextLimit(scoreBadge, 10, 16)
scoreBadge.Parent = topBar

local function makeTopBarButton(
	name: string,
	widthScale: number,
	text: string,
	strokeColor: Color3
): (TextButton, UIStroke)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = UDim2.fromScale(widthScale, 0.82)
	btn.BackgroundColor3 = SURFACE_ALT
	btn.AutoButtonColor = true
	btn.Font = Enum.Font.GothamBold
	btn.Text = text
	btn.TextColor3 = INK
	btn.TextScaled = true
	btn.TextWrapped = true
	UITheme.AddCorner(btn, 6)
	local stroke = UITheme.AddStroke(btn, strokeColor, 1.5)
	UITheme.AddMinTouchConstraint(btn, 44, 44)
	UITheme.AddPadding(btn, 4, 4, 2, 2)
	UITheme.AddTextLimit(btn, 9, 13)
	btn.Parent = topBar
	return btn, stroke
end

local cameraButton, cameraStroke =
	makeTopBarButton("CameraFocusButton", 0.16, UITheme.Localize("UI_BTN_CAMERA_FOCUS"), BORDER)
local restartButton, _ = makeTopBarButton("RestartSessionButton", 0.16, UITheme.Localize("UI_BTN_RESTART"), ACCENT)
local menuButton, _ = makeTopBarButton("TopMenuButton", 0.12, UITheme.Localize("UI_BTN_MAIN_MENU"), BORDER)

topBar.Parent = hudRoot

-- 2. Educational Toast Banner positioned below MultimeterRailBar (Fix #11)
local TOAST_REST_POS = UDim2.fromScale(0.5, 0.258)
local TOAST_HIDDEN_POS = UDim2.fromScale(0.5, 0.235)

local toastFrame = Instance.new("Frame")
toastFrame.Name = "EducationalToast"
toastFrame.AnchorPoint = Vector2.new(0.5, 0)
toastFrame.Position = TOAST_HIDDEN_POS
toastFrame.Size = UDim2.fromScale(0.46, 0.068)
toastFrame.BackgroundColor3 = SURFACE_ALT
toastFrame.BackgroundTransparency = 0.04
toastFrame.Visible = false
toastFrame.ZIndex = 9
UITheme.AddCorner(toastFrame, 8)
local toastStroke = UITheme.AddStroke(toastFrame, WARNING, 2)
UITheme.AddMinTouchConstraint(toastFrame, 240, 44)

local toastLabel = Instance.new("TextLabel")
toastLabel.Name = "ToastMessage"
toastLabel.Size = UDim2.fromScale(1, 1)
toastLabel.BackgroundTransparency = 1
toastLabel.Font = Enum.Font.GothamMedium
toastLabel.Text = ""
toastLabel.TextColor3 = INK
toastLabel.TextScaled = true
toastLabel.TextWrapped = true
toastLabel.ZIndex = 10
UITheme.AddPadding(toastLabel, 10, 10, 4, 4)
UITheme.AddTextLimit(toastLabel, 11, 15)
toastLabel.Parent = toastFrame

toastFrame.Parent = hudRoot

-- 3. Right-Side Scrollable Action Dock (Power, SOP Prep, Auto-Socket & Verify buttons >= 44x44 px)
local actionDock = Instance.new("Frame")
actionDock.Name = "ActionDock"
actionDock.AnchorPoint = Vector2.new(1, 0.5)
actionDock.Position = UDim2.fromScale(0.985, 0.43)
actionDock.Size = UDim2.fromScale(0.25, 0.48)
actionDock.BackgroundColor3 = SURFACE
actionDock.BackgroundTransparency = 0.06
actionDock.ZIndex = 4
UITheme.AddCorner(actionDock, 8)
UITheme.AddStroke(actionDock, BORDER, 1.5)
UITheme.AddMinTouchConstraint(actionDock, 190, 180, 260, 380)
UITheme.AddPadding(actionDock, 6, 6, 6, 6)

local dockScroll = Instance.new("ScrollingFrame")
dockScroll.Name = "DockScroll"
dockScroll.Size = UDim2.fromScale(1, 1)
dockScroll.BackgroundTransparency = 1
dockScroll.BorderSizePixel = 0
dockScroll.ScrollingDirection = Enum.ScrollingDirection.Y
dockScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
dockScroll.CanvasSize = UDim2.fromOffset(0, 0)
dockScroll.ScrollBarThickness = 4
dockScroll.ScrollBarImageColor3 = ACCENT
dockScroll.ZIndex = 5

local dockLayout = Instance.new("UIListLayout")
dockLayout.FillDirection = Enum.FillDirection.Vertical
dockLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
dockLayout.Padding = UDim.new(0, 6)
dockLayout.Parent = dockScroll

local function makeDockButton(name: string, text: string, bgColor: Color3, borderColor: Color3): (TextButton, UIStroke)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = UDim2.new(1, -6, 0, 44)
	btn.BackgroundColor3 = bgColor
	btn.AutoButtonColor = true
	btn.Font = Enum.Font.GothamBold
	btn.Text = text
	btn.TextColor3 = INK
	btn.TextScaled = true
	btn.TextWrapped = true
	btn.ZIndex = 5
	UITheme.AddCorner(btn, 6)
	local stroke = UITheme.AddStroke(btn, borderColor, 1.5)
	UITheme.AddMinTouchConstraint(btn, 44, 44)
	UITheme.AddPadding(btn, 6, 6, 4, 4)
	UITheme.AddTextLimit(btn, 10, 13)
	btn.Parent = dockScroll
	return btn, stroke
end

local standoffButton, standoffStroke =
	makeDockButton("StandoffButton", UITheme.Localize("UI_BTN_INSTALL_STANDOFFS"), SURFACE_ALT, BORDER)
local pasteButton, pasteStroke =
	makeDockButton("ThermalPasteButton", UITheme.Localize("UI_BTN_APPLY_PASTE"), SURFACE_ALT, BORDER)
local plasticButton, plasticStroke =
	makeDockButton("CoolerPlasticButton", UITheme.Localize("UI_BTN_REMOVE_PLASTIC"), SURFACE_ALT, BORDER)
local psuButton, psuStroke = makeDockButton("PsuSwitchButton", UITheme.Localize("UI_HUD_PSU_OFF"), SURFACE_ALT, BORDER)
local acButton, acStroke = makeDockButton("AcCordButton", UITheme.Localize("UI_HUD_AC_UNPLUGGED"), SURFACE_ALT, BORDER)
local cablesDrawerBtn, cablesDrawerStroke =
	makeDockButton("CablesDrawerButton", UITheme.Localize("UI_BTN_CABLES_DRAWER"), SURFACE_ALT, BORDER)
local stressTestButton, _ =
	makeDockButton("StressTestButton", UITheme.Localize("UI_BTN_STRESS_TEST"), SURFACE_ALT, BORDER)
local removeModeButton, removeModeStroke =
	makeDockButton("RemoveModeButton", UITheme.Localize("UI_BTN_REMOVE_MODE_OFF"), SURFACE_ALT, BORDER)
local fanOrientButton, fanOrientStroke =
	makeDockButton("FanOrientationButton", UITheme.Localize("UI_FAN_ORIENT_INTAKE"), SURFACE_ALT, ACCENT)
fanOrientButton.Visible = false
local autoSocketButton, autoSocketStroke =
	makeDockButton("AutoSocketButton", UITheme.Localize("UI_HUD_AUTO_SOCKET_OFF"), SURFACE_ALT, BORDER)
local verifyButton, _ = makeDockButton("VerifyButton", UITheme.Localize("UI_BTN_VERIFY_ASSEMBLY"), ACCENT, ACCENT)

dockScroll.Parent = actionDock
actionDock.Parent = hudRoot

-- 4. Tooltip Strip (above Component Tray)
local tooltipFrame = Instance.new("Frame")
tooltipFrame.Name = "TooltipStrip"
tooltipFrame.AnchorPoint = Vector2.new(1, 1)
tooltipFrame.Position = UDim2.fromScale(0.985, 0.77)
tooltipFrame.Size = UDim2.fromScale(0.70, 0.065)
tooltipFrame.BackgroundColor3 = SURFACE_ALT
tooltipFrame.Visible = false
tooltipFrame.ZIndex = 4
UITheme.AddCorner(tooltipFrame, 6)
UITheme.AddStroke(tooltipFrame, ACCENT, 1)

local tooltipLabel = Instance.new("TextLabel")
tooltipLabel.Name = "TooltipText"
tooltipLabel.Size = UDim2.fromScale(1, 1)
tooltipLabel.BackgroundTransparency = 1
tooltipLabel.Font = Enum.Font.Gotham
tooltipLabel.Text = ""
tooltipLabel.TextColor3 = INK
tooltipLabel.TextScaled = true
tooltipLabel.TextWrapped = true
tooltipLabel.TextXAlignment = Enum.TextXAlignment.Left
tooltipLabel.ZIndex = 5
UITheme.AddPadding(tooltipLabel, 10, 10, 2, 2)
UITheme.AddTextLimit(tooltipLabel, 10, 14)
tooltipLabel.Parent = tooltipFrame
tooltipFrame.Parent = hudRoot

-- 5. Bottom-Right Component Tray (clear of mobile bottom-left thumbstick)
local trayContainer = Instance.new("Frame")
trayContainer.Name = "ComponentTrayContainer"
trayContainer.AnchorPoint = Vector2.new(1, 1)
trayContainer.Position = UDim2.fromScale(0.985, 0.93)
trayContainer.Size = UDim2.fromScale(0.70, 0.14)
trayContainer.BackgroundColor3 = SURFACE
trayContainer.BackgroundTransparency = 0.06
trayContainer.ZIndex = 4
UITheme.AddCorner(trayContainer, 8)
UITheme.AddStroke(trayContainer, BORDER, 1.5)
UITheme.AddMinTouchConstraint(trayContainer, 220, 62)

local trayScroll = Instance.new("ScrollingFrame")
trayScroll.Name = "TrayScroll"
trayScroll.Size = UDim2.fromScale(1, 1)
trayScroll.BackgroundTransparency = 1
trayScroll.BorderSizePixel = 0
trayScroll.ScrollingDirection = Enum.ScrollingDirection.X
trayScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
trayScroll.CanvasSize = UDim2.fromOffset(0, 0)
trayScroll.ScrollBarThickness = 4
trayScroll.ScrollBarImageColor3 = ACCENT
trayScroll.ZIndex = 5
UITheme.AddPadding(trayScroll, 8, 8, 6, 6)

local trayListLayout = Instance.new("UIListLayout")
trayListLayout.FillDirection = Enum.FillDirection.Horizontal
trayListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
trayListLayout.Padding = UDim.new(0, 8)
trayListLayout.Parent = trayScroll

local emptyTrayLabel = Instance.new("TextLabel")
emptyTrayLabel.Name = "EmptyTrayLabel"
emptyTrayLabel.Size = UDim2.fromScale(1, 1)
emptyTrayLabel.BackgroundTransparency = 1
emptyTrayLabel.Font = Enum.Font.Gotham
emptyTrayLabel.Text = UITheme.Localize("UI_HUD_TRAY_EMPTY")
emptyTrayLabel.TextColor3 = INK_MUTED
emptyTrayLabel.TextScaled = true
emptyTrayLabel.Visible = false
emptyTrayLabel.ZIndex = 5
UITheme.AddTextLimit(emptyTrayLabel, 10, 14)
emptyTrayLabel.Parent = trayContainer

trayScroll.Parent = trayContainer
trayContainer.Parent = hudRoot

-- 6. Persistent Footer Disclaimer (UI_DISCLAIMER_NOT_CERT)
local footerLabel = Instance.new("TextLabel")
footerLabel.Name = "SimulationDisclaimer"
footerLabel.AnchorPoint = Vector2.new(0.5, 1)
footerLabel.Position = UDim2.fromScale(0.5, 0.992)
footerLabel.Size = UDim2.fromScale(0.96, 0.042)
footerLabel.BackgroundColor3 = SURFACE
footerLabel.BackgroundTransparency = 0.25
footerLabel.Font = Enum.Font.Gotham
footerLabel.Text = UITheme.Localize("UI_DISCLAIMER_NOT_CERT")
footerLabel.TextColor3 = INK_MUTED
footerLabel.TextScaled = true
footerLabel.ZIndex = 4
UITheme.AddCorner(footerLabel, 4)
UITheme.AddTextLimit(footerLabel, 9, 12)
footerLabel.Parent = hudRoot

hudRoot.Parent = screenGui

-- Controller runtime state
local currentPsuOn = false
local currentAcPlugged = false
local autoSocketEnabled = false
local hasReceivedSession = false
local menuActive = true
local isVerified = false
local currentMode = "PRACTICE"
local lastBenchView: BenchClientTypes.ClientBenchView? = nil
local activeToastTween: Tween? = nil
local activeToastTimer: thread? = nil
local examTimerThread: thread? = nil
local examEndsAt = 0

local showToast: (message: string, accentColor: Color3) -> ()

local cameraController = BenchCameraController.Create()

local function updateCablesDrawerButtonVisual(isOpen: boolean)
	cablesDrawerBtn.BackgroundColor3 = if isOpen then ACCENT else SURFACE_ALT
	cablesDrawerStroke.Color = if isOpen then ACCENT else BORDER
end

local cableDrawer = CableDrawer.Create(hudRoot, {
	onAction = function(actionId: string, targetSlot: string?, extraParam: string?)
		debugLog(`[HUDController] CableDrawer action: {actionId}, slot={tostring(targetSlot)}`)
		BenchAction:FireServer(actionId, targetSlot, nil, extraParam)
	end,
	onClickSound = function()
		SoundFeedback.PlayClick()
	end,
})

local diagnosticToolbar = DiagnosticToolbar.Create(hudRoot, {
	onProbe = function(tool: string, targetSlot: string, railKey: string?)
		debugLog(`[HUDController] BenchDiagnostic probe: tool={tool}, slot={targetSlot}, rail={tostring(railKey)}`)
		BenchDiagnostic:FireServer(tool, targetSlot, railKey)
	end,
	onShowHint = function(message: string, color: Color3)
		if currentMode ~= "EXAM" then
			showToast(message, color)
		end
	end,
	onClickSound = function()
		SoundFeedback.PlayClick()
	end,
})

local function updateCameraButtonVisual()
	local focused = cameraController.IsFocused()
	cameraButton.Text = if focused
		then UITheme.Localize("UI_BTN_CAMERA_FREE")
		else UITheme.Localize("UI_BTN_CAMERA_FOCUS")
	cameraButton.BackgroundColor3 = if focused then ACCENT else SURFACE_ALT
	cameraStroke.Color = if focused then ACCENT else BORDER
end

local checklistSidebar = SOPChecklistSidebar.Create(screenGui, function()
	SoundFeedback.PlayClick()
end)

local function triggerSessionRestart()
	debugLog("[HUDController] Restart / Ulangi Sesi triggered")
	SoundFeedback.PlayClick()
	isVerified = false
	cableDrawer.SetOpen(false)
	updateCablesDrawerButtonVisual(false)
	localPlayer:SetAttribute(ATTR_REMOVE_MODE, false)
	localPlayer:SetAttribute(ATTR_SELECTED_PART, "")
	localPlayer:SetAttribute(ATTR_DIAG_TOOL, "")
	diagnosticToolbar.ClearTool()
	RestartSession:FireServer()
end

local mainMenuOverlay: MainMenuOverlay.MainMenuHandle

local resultModal = ResultModal.Create(screenGui, {
	onRestart = triggerSessionRestart,
	onNextScenario = function(nextScenarioId: string)
		debugLog(`[HUDController] Advancing to next scenario: {nextScenarioId} ({currentMode})`)
		isVerified = false
		cableDrawer.SetOpen(false)
		updateCablesDrawerButtonVisual(false)
		localPlayer:SetAttribute(ATTR_REMOVE_MODE, false)
		localPlayer:SetAttribute(ATTR_SELECTED_PART, "")
		localPlayer:SetAttribute(ATTR_DIAG_TOOL, "")
		diagnosticToolbar.ClearTool()
		SelectScenario:FireServer(nextScenarioId, if currentMode == "EXAM" then "EXAM" else "FREE")
	end,
	onMainMenu = function()
		menuActive = true
		hudRoot.Visible = false
		cableDrawer.SetOpen(false)
		updateCablesDrawerButtonVisual(false)
		checklistSidebar.SetVisible(false)
		diagnosticToolbar.ClearTool()
		diagnosticToolbar.SetVisible(false)
		cameraController.SetFocus(false)
		updateCameraButtonVisual()
		localPlayer:SetAttribute(ATTR_REMOVE_MODE, false)
		localPlayer:SetAttribute(ATTR_SELECTED_PART, "")
		mainMenuOverlay.Show()
	end,
	onClickSound = function()
		SoundFeedback.PlayClick()
	end,
})

mainMenuOverlay = MainMenuOverlay.Create(screenGui, {
	onStart = function(scenarioId: string, mode: MainMenuOverlay.SessionMode)
		debugLog(`[HUDController] Starting {scenarioId} in {mode} mode from Main Menu`)
		menuActive = false
		isVerified = false
		cableDrawer.SetOpen(false)
		updateCablesDrawerButtonVisual(false)
		localPlayer:SetAttribute(ATTR_REMOVE_MODE, false)
		resultModal.Hide()
		diagnosticToolbar.ClearTool()
		diagnosticToolbar.SetVisible(true)
		hudRoot.Visible = true
		checklistSidebar.SetVisible(true)
		SelectScenario:FireServer(scenarioId, if mode == "EXAM" then "EXAM" else "FREE")
	end,
	onClickSound = function()
		SoundFeedback.PlayClick()
	end,
})

screenGui.Parent = playerGui

local function cancelExamCountdown()
	examEndsAt = 0
	if examTimerThread ~= nil then
		pcall(task.cancel, examTimerThread)
		examTimerThread = nil
	end
end

local function resetModeBadgeAppearance()
	modeBadge.TextColor3 = INK_MUTED
	modeStroke.Color = BORDER
end

local function updateScoreDisplay(score: number)
	local rounded = math.floor(score + 0.5)
	local color = if rounded >= 80 then SUCCESS elseif rounded >= 50 then WARNING else DANGER
	scoreBadge.Text = `{UITheme.Localize("UI_HUD_SOP_SCORE")}: {rounded}`
	scoreBadge.TextColor3 = color
	scoreStroke.Color = color
end

local function updatePowerAndPrepButtons(benchView: BenchClientTypes.ClientBenchView)
	currentPsuOn = benchView.psu_switch_on == true
	currentAcPlugged = benchView.ac_cord_plugged == true

	psuButton.Text = if currentPsuOn then UITheme.Localize("UI_HUD_PSU_ON") else UITheme.Localize("UI_HUD_PSU_OFF")
	psuButton.BackgroundColor3 = if currentPsuOn then SUCCESS else SURFACE_ALT
	psuStroke.Color = if currentPsuOn then SUCCESS else BORDER

	acButton.Text = if currentAcPlugged
		then UITheme.Localize("UI_HUD_AC_PLUGGED")
		else UITheme.Localize("UI_HUD_AC_UNPLUGGED")
	acButton.BackgroundColor3 = if currentAcPlugged then ACCENT else SURFACE_ALT
	acStroke.Color = if currentAcPlugged then ACCENT else BORDER

	local standoffsDone = benchView.standoffs_installed == true
	standoffButton.BackgroundColor3 = if standoffsDone then SUCCESS else SURFACE_ALT
	standoffStroke.Color = if standoffsDone then SUCCESS else BORDER

	local pasteDone = benchView.paste_applied == true
	pasteButton.BackgroundColor3 = if pasteDone then SUCCESS else SURFACE_ALT
	pasteStroke.Color = if pasteDone then SUCCESS else BORDER

	local plasticDone = benchView.cooler_plastic_removed == true
	plasticButton.BackgroundColor3 = if plasticDone then SUCCESS else SURFACE_ALT
	plasticStroke.Color = if plasticDone then SUCCESS else BORDER
end

showToast = function(message: string, accentColor: Color3)
	if message == "" or menuActive then
		return
	end
	if activeToastTween ~= nil then
		activeToastTween:Cancel()
		activeToastTween = nil
	end
	if activeToastTimer ~= nil then
		pcall(task.cancel, activeToastTimer)
		activeToastTimer = nil
	end

	toastLabel.Text = message
	toastStroke.Color = accentColor
	toastFrame.Visible = true

	if GuiService.ReducedMotionEnabled then
		toastFrame.Position = TOAST_REST_POS
	else
		toastFrame.Position = TOAST_HIDDEN_POS
		local info = TweenInfo.new(TWEEN_DURATION_SEC, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local tweenIn = TweenService:Create(toastFrame, info, { Position = TOAST_REST_POS })
		activeToastTween = tweenIn
		tweenIn:Play()
	end

	activeToastTimer = task.delay(TOAST_DURATION_SEC, function()
		if GuiService.ReducedMotionEnabled then
			toastFrame.Visible = false
			return
		end
		local info = TweenInfo.new(TWEEN_DURATION_SEC, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local tweenOut = TweenService:Create(toastFrame, info, { Position = TOAST_HIDDEN_POS })
		activeToastTween = tweenOut
		tweenOut.Completed:Once(function(state: Enum.PlaybackState)
			if state == Enum.PlaybackState.Completed then
				toastFrame.Visible = false
			end
		end)
		tweenOut:Play()
	end)
end

local function isCaseFanComponent(componentId: string?): boolean
	if componentId == nil or componentId == "" then
		return false
	end
	if componentsTable ~= nil and componentsTable[componentId] ~= nil then
		return componentsTable[componentId].category == "CaseFan"
	end
	return string.sub(string.lower(componentId), 1, 4) == "fan_"
end

local function updateFanOrientationVisual()
	local rawOrient = localPlayer:GetAttribute(ATTR_FAN_ORIENTATION)
	local isExhaust = rawOrient == "EXHAUST"
	fanOrientButton.Text = if isExhaust
		then UITheme.Localize("UI_FAN_ORIENT_EXHAUST")
		else UITheme.Localize("UI_FAN_ORIENT_INTAKE")
	fanOrientButton.BackgroundColor3 = if isExhaust then WARNING else SURFACE_ALT
	fanOrientStroke.Color = if isExhaust then WARNING else ACCENT
end

local function updateRemoveModeVisual()
	local active = localPlayer:GetAttribute(ATTR_REMOVE_MODE) == true
	removeModeButton.Text = if active
		then UITheme.Localize("UI_BTN_REMOVE_MODE_ON")
		else UITheme.Localize("UI_BTN_REMOVE_MODE_OFF")
	removeModeButton.BackgroundColor3 = if active then DANGER else SURFACE_ALT
	removeModeStroke.Color = if active then DANGER else BORDER
end

local function syncTraySelectionVisuals()
	local rawSelected = localPlayer:GetAttribute(ATTR_SELECTED_PART)
	local selectedId = if typeof(rawSelected) == "string" and rawSelected ~= "" then rawSelected else nil

	for compId, entry in trayButtonsById do
		local isSelected = selectedId == compId
		entry.stroke.Color = if isSelected then ACCENT else BORDER
		entry.stroke.Thickness = if isSelected then 2.5 else 1.5
		entry.button.BackgroundColor3 = if isSelected then SURFACE else SURFACE_ALT
	end

	fanOrientButton.Visible = isCaseFanComponent(selectedId)
	updateFanOrientationVisual()

	-- Exam mode hides live hints and component tooltips
	if currentMode == "EXAM" then
		tooltipFrame.Visible = false
		return
	end

	if selectedId ~= nil and componentsTable ~= nil and componentsTable[selectedId] ~= nil then
		local spec = componentsTable[selectedId]
		local tipText = UITheme.Localize(spec.tooltip_key)
		if tipText ~= "" then
			tooltipLabel.Text = `{spec.name or selectedId}: {tipText}`
			tooltipFrame.Visible = true
			return
		end
	end
	tooltipFrame.Visible = false
end

local function rebuildComponentTray(trayParts: { string }?, spareParts: { string }?)
	for _, conn in trayConnections do
		conn:Disconnect()
	end
	table.clear(trayConnections)
	table.clear(trayButtonsById)

	for _, child in trayScroll:GetChildren() do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	local combined: { string } = {}
	if trayParts ~= nil then
		for _, id in trayParts do
			table.insert(combined, id)
		end
	end
	if spareParts ~= nil then
		for _, id in spareParts do
			table.insert(combined, id)
		end
	end

	emptyTrayLabel.Visible = #combined == 0

	for idx, compId in combined do
		local displayName = compId
		if componentsTable ~= nil and componentsTable[compId] ~= nil then
			local spec = componentsTable[compId]
			local catLabel = if spec.category ~= nil then UITheme.CATEGORY_LABELS_ID[spec.category] else nil
			local compName = spec.name or compId
			displayName = if catLabel ~= nil then `[{catLabel}]\n{compName}` else compName
		end

		local btn = Instance.new("TextButton")
		btn.Name = `TrayItem_{idx}_{compId}`
		btn.Size = UDim2.fromOffset(132, 54)
		btn.BackgroundColor3 = SURFACE_ALT
		btn.Active = true
		btn.AutoButtonColor = true
		btn.Selectable = true
		btn.Font = Enum.Font.GothamMedium
		btn.Text = displayName
		btn.TextColor3 = INK
		btn.TextScaled = true
		btn.TextWrapped = true
		btn.ZIndex = 5
		UITheme.AddCorner(btn, 6)
		local stroke = UITheme.AddStroke(btn, BORDER, 1.5)
		UITheme.AddMinTouchConstraint(btn, 44, 44)
		UITheme.AddPadding(btn, 6, 6, 2, 2)
		UITheme.AddTextLimit(btn, 10, 13)

		table.insert(
			trayConnections,
			btn.Activated:Connect(function()
				SoundFeedback.PlayClick()
				localPlayer:SetAttribute(ATTR_DIAG_TOOL, "")
				localPlayer:SetAttribute(ATTR_REMOVE_MODE, false)
				debugLog(`[HUDController] Tray button clicked: {compId} (autoSocket={autoSocketEnabled})`)
				if autoSocketEnabled then
					localPlayer:SetAttribute(ATTR_SELECTED_PART, "")
					local extraParam: string? = nil
					if isCaseFanComponent(compId) then
						local rawOrient = localPlayer:GetAttribute(ATTR_FAN_ORIENTATION)
						extraParam = if rawOrient == "EXHAUST" then "EXHAUST" else "INTAKE"
					end
					InstallComponent:FireServer(compId, nil, extraParam)
					return
				end

				local cur = localPlayer:GetAttribute(ATTR_SELECTED_PART)
				if cur == compId then
					localPlayer:SetAttribute(ATTR_SELECTED_PART, "")
				else
					localPlayer:SetAttribute(ATTR_SELECTED_PART, compId)
					if currentMode ~= "EXAM" then
						showToast(UITheme.Localize("UI_HUD_TAP_SOCKET_HINT"), ACCENT)
					end
				end
			end)
		)

		if trayButtonsById[compId] == nil then
			trayButtonsById[compId] = { button = btn, stroke = stroke }
		end
		btn.Parent = trayScroll
	end

	syncTraySelectionVisuals()
end

local function startExamCountdown(endsAtServerTime: number)
	cancelExamCountdown()
	examEndsAt = endsAtServerTime
	local examPrefix = UITheme.Localize("UI_HUD_MODE_EXAM")

	examTimerThread = task.spawn(function()
		while currentMode == "EXAM" and examEndsAt > 0 do
			local remaining = math.max(0, math.ceil(examEndsAt - Workspace:GetServerTimeNow()))
			local mins = remaining // 60
			local secs = remaining % 60
			local secStr = if secs < 10 then `0{secs}` else `{secs}`
			modeBadge.Text = `{examPrefix} {mins}:{secStr}`
			if remaining <= 30 then
				modeBadge.TextColor3 = DANGER
				modeStroke.Color = DANGER
			else
				modeBadge.TextColor3 = INK_MUTED
				modeStroke.Color = BORDER
			end
			if remaining <= 0 then
				break
			end
			task.wait(0.25)
		end
	end)
end

trackConnection(cameraButton.Activated:Connect(function()
	SoundFeedback.PlayClick()
	cameraController.Toggle()
	updateCameraButtonVisual()
end))

trackConnection(restartButton.Activated:Connect(triggerSessionRestart))

trackConnection(menuButton.Activated:Connect(function()
	SoundFeedback.PlayClick()
	menuActive = true
	cancelExamCountdown()
	resetModeBadgeAppearance()
	cableDrawer.SetOpen(false)
	updateCablesDrawerButtonVisual(false)
	resultModal.Hide()
	diagnosticToolbar.ClearTool()
	diagnosticToolbar.SetVisible(false)
	hudRoot.Visible = false
	checklistSidebar.SetVisible(false)
	cameraController.SetFocus(false)
	updateCameraButtonVisual()
	localPlayer:SetAttribute(ATTR_REMOVE_MODE, false)
	localPlayer:SetAttribute(ATTR_SELECTED_PART, "")
	mainMenuOverlay.Show()
end))

trackConnection(standoffButton.Activated:Connect(function()
	SoundFeedback.PlayClick()
	debugLog("[HUDController] Standoff button clicked")
	BenchAction:FireServer("INSTALL_STANDOFFS", "Case")
end))

trackConnection(pasteButton.Activated:Connect(function()
	SoundFeedback.PlayClick()
	debugLog("[HUDController] Thermal paste button clicked")
	BenchAction:FireServer("APPLY_THERMAL_PASTE", "Cooler")
end))

trackConnection(plasticButton.Activated:Connect(function()
	SoundFeedback.PlayClick()
	debugLog("[HUDController] Cooler plastic button clicked")
	BenchAction:FireServer("REMOVE_COOLER_PLASTIC", "Cooler")
end))

trackConnection(psuButton.Activated:Connect(function()
	SoundFeedback.PlayClick()
	local nextAction = if currentPsuOn then "PSU_OFF" else "PSU_ON"
	debugLog(`[HUDController] PSU switch clicked -> {nextAction}`)
	BenchAction:FireServer(nextAction)
end))

trackConnection(acButton.Activated:Connect(function()
	SoundFeedback.PlayClick()
	local nextAction = if currentAcPlugged then "UNPLUG_AC" else "PLUG_AC"
	debugLog(`[HUDController] AC cord clicked -> {nextAction}`)
	BenchAction:FireServer(nextAction)
end))

trackConnection(cablesDrawerBtn.Activated:Connect(function()
	SoundFeedback.PlayClick()
	local open = cableDrawer.Toggle()
	updateCablesDrawerButtonVisual(open)
end))

trackConnection(stressTestButton.Activated:Connect(function()
	SoundFeedback.PlayClick()
	debugLog("[HUDController] Stress Test button clicked")
	BenchDiagnostic:FireServer("STRESS_TEST", "CPU")
end))

trackConnection(removeModeButton.Activated:Connect(function()
	SoundFeedback.PlayClick()
	local nextState = localPlayer:GetAttribute(ATTR_REMOVE_MODE) ~= true
	if nextState then
		localPlayer:SetAttribute(ATTR_SELECTED_PART, "")
		localPlayer:SetAttribute(ATTR_DIAG_TOOL, "")
		diagnosticToolbar.ClearTool()
		if currentMode ~= "EXAM" then
			showToast(UITheme.Localize("UI_HINT_REMOVE_MODE"), DANGER)
		end
	end
	localPlayer:SetAttribute(ATTR_REMOVE_MODE, nextState)
end))

trackConnection(fanOrientButton.Activated:Connect(function()
	SoundFeedback.PlayClick()
	local current = localPlayer:GetAttribute(ATTR_FAN_ORIENTATION)
	local nextOrient = if current == "EXHAUST" then "INTAKE" else "EXHAUST"
	localPlayer:SetAttribute(ATTR_FAN_ORIENTATION, nextOrient)
end))

trackConnection(autoSocketButton.Activated:Connect(function()
	SoundFeedback.PlayClick()
	autoSocketEnabled = not autoSocketEnabled
	autoSocketButton.Text = if autoSocketEnabled
		then UITheme.Localize("UI_HUD_AUTO_SOCKET_ON")
		else UITheme.Localize("UI_HUD_AUTO_SOCKET_OFF")
	autoSocketButton.BackgroundColor3 = if autoSocketEnabled then SUCCESS else SURFACE_ALT
	autoSocketStroke.Color = if autoSocketEnabled then SUCCESS else BORDER
	debugLog(`[HUDController] AutoSocket toggled -> {autoSocketEnabled}`)
end))

trackConnection(verifyButton.Activated:Connect(function()
	SoundFeedback.PlayClick()
	debugLog("[HUDController] Verify button clicked")
	BenchVerify:FireServer()
end))

trackConnection(localPlayer:GetAttributeChangedSignal(ATTR_SELECTED_PART):Connect(syncTraySelectionVisuals))
trackConnection(localPlayer:GetAttributeChangedSignal(ATTR_REMOVE_MODE):Connect(updateRemoveModeVisual))
trackConnection(localPlayer:GetAttributeChangedSignal(ATTR_FAN_ORIENTATION):Connect(updateFanOrientationVisual))

trackConnection(BenchStateUpdate.OnClientEvent:Connect(function(eventType: unknown, rawPayload: unknown)
	if typeof(eventType) ~= "string" or typeof(rawPayload) ~= "table" then
		return
	end

	if eventType == "SESSION_STARTED" then
		local payload = rawPayload :: BenchClientTypes.ClientSessionPayload
		if payload.ok ~= true then
			SoundFeedback.PlayWarningBuzzer()
			showToast(UITheme.Localize(payload.err_key), WARNING)
			return
		end
		hasReceivedSession = true
		isVerified = false
		debugLog(`[HUDController] SESSION_STARTED received: scenario={tostring(payload.scenario_id)}`)
		if payload.scenario_catalog ~= nil then
			mainMenuOverlay.SetScenarios(payload.scenario_catalog)
		end
		if payload.components_meta ~= nil then
			componentsTable = table.clone(payload.components_meta) :: {
				[string]: {
					name: string?,
					category: string?,
					tooltip_key: string?,
				},
			}
		end
		resultModal.Hide()
		diagnosticToolbar.ClearTool()
		cableDrawer.SetOpen(false)
		updateCablesDrawerButtonVisual(false)
		localPlayer:SetAttribute(ATTR_REMOVE_MODE, false)
		localPlayer:SetAttribute(ATTR_SELECTED_PART, "")
		titleLabel.Text = UITheme.Localize(payload.title_key)
		currentMode = if payload.mode == "EXAM" then "EXAM" else "PRACTICE"
		checklistSidebar.ConfigureScenario(payload.scenario_type or "ASSEMBLY", payload.assembly_checks)
		checklistSidebar.SetExamMode(currentMode == "EXAM")
		resetModeBadgeAppearance()
		if currentMode == "EXAM" then
			local attrEndsAt = localPlayer:GetAttribute("ExamEndsAt")
			local targetEndsAt = if typeof(payload.exam_ends_at) == "number"
				then payload.exam_ends_at
				elseif typeof(attrEndsAt) == "number" and attrEndsAt > 0 then attrEndsAt
				elseif typeof(payload.time_limit_sec) == "number" then Workspace:GetServerTimeNow()
					+ payload.time_limit_sec
				else Workspace:GetServerTimeNow() + 300
			startExamCountdown(targetEndsAt)
		else
			cancelExamCountdown()
			modeBadge.Text = UITheme.Localize("UI_HUD_MODE_PRACTICE")
		end
		updateScoreDisplay(if typeof(payload.sop_score) == "number" then payload.sop_score else 100)
		local benchView = payload.bench_view
		lastBenchView = benchView
		if benchView ~= nil then
			updatePowerAndPrepButtons(benchView)
			cableDrawer.UpdateState(benchView)
			rebuildComponentTray(benchView.tray_parts, benchView.bench_spare_parts)
		end
		checklistSidebar.UpdateState(benchView, false)
		if currentMode ~= "EXAM" and typeof(payload.symptom_key) == "string" then
			showToast(UITheme.Localize(payload.symptom_key), ACCENT)
		end
	elseif eventType == "ACTION_RESULT" then
		local payload = rawPayload :: BenchClientTypes.ClientActionPayload
		debugLog(
			`[HUDController] ACTION_RESULT received: ok={tostring(payload.ok)}, score={tostring(payload.sop_score)}`
		)
		if typeof(payload.sop_score) == "number" then
			updateScoreDisplay(payload.sop_score)
		end
		local benchView = payload.bench_view
		if benchView ~= nil then
			lastBenchView = benchView
			updatePowerAndPrepButtons(benchView)
			cableDrawer.UpdateState(benchView)
			rebuildComponentTray(benchView.tray_parts, benchView.bench_spare_parts)
			checklistSidebar.UpdateState(benchView, isVerified)
		end

		local violations = payload.violations
		if violations ~= nil and #violations > 0 then
			SoundFeedback.PlayWarningBuzzer()
			local first = violations[1]
			local toastColor = if first.severity == "FATAL" then DANGER else WARNING
			showToast(UITheme.Localize(first.msg_key), toastColor)
		elseif payload.ok ~= true and typeof(payload.err_key) == "string" then
			SoundFeedback.PlayWarningBuzzer()
			showToast(UITheme.Localize(payload.err_key), WARNING)
		elseif payload.ok == true then
			SoundFeedback.PlaySnapSuccess()
			showToast(UITheme.Localize("UI_HUD_ACTION_OK"), SUCCESS)
		end

		if payload.instant_fail == true then
			cancelExamCountdown()
			local failReport: BenchClientTypes.ClientReportPayload = {
				ok = payload.ok,
				sop_score = payload.sop_score,
				status = payload.status,
				instant_fail = payload.instant_fail,
				fail_reason_key = payload.fail_reason_key,
				violations = payload.violations,
				violation_log = payload.violation_log,
				disclaimer_key = payload.disclaimer_key,
			}
			resultModal.Show(failReport)
		end
	elseif eventType == "DIAGNOSTIC_RESULT" then
		local payload = rawPayload :: BenchClientTypes.ClientDiagnosticPayload
		if typeof(payload.sop_score) == "number" then
			updateScoreDisplay(payload.sop_score)
		end
		if payload.ok == true then
			diagnosticToolbar.ShowResult(payload)
			if lastBenchView ~= nil then
				lastBenchView.has_diagnostic_check = true
				if payload.tool == "STRESS_TEST" and payload.stress_test ~= nil then
					local st = payload.stress_test
					local cpuOk = (st.cpu_temp_load or 0) <= 85
					local gpuOk = (st.gpu_temp_load or 0) <= 85
					if st.display_out == true and cpuOk and gpuOk then
						lastBenchView.stress_test_passed = true
					end
				end
				checklistSidebar.UpdateState(lastBenchView, isVerified)
			end
		end
		local violations = payload.violations
		if violations ~= nil and #violations > 0 then
			SoundFeedback.PlayWarningBuzzer()
			showToast(UITheme.Localize(violations[1].msg_key), WARNING)
		elseif payload.ok ~= true and typeof(payload.err_key) == "string" then
			SoundFeedback.PlayWarningBuzzer()
			showToast(UITheme.Localize(payload.err_key), WARNING)
		else
			SoundFeedback.PlaySnapSuccess()
		end
		if payload.instant_fail == true then
			cancelExamCountdown()
			diagnosticToolbar.ClearTool()
			local failReport: BenchClientTypes.ClientReportPayload = {
				ok = payload.ok,
				sop_score = payload.sop_score,
				status = payload.status,
				instant_fail = payload.instant_fail,
				fail_reason_key = payload.fail_reason_key,
				violations = payload.violations,
				violation_log = payload.violation_log,
				disclaimer_key = payload.disclaimer_key,
			}
			resultModal.Show(failReport)
		end
	elseif eventType == "SESSION_REPORT" or eventType == "EXAM_TIMEOUT" then
		local payload = rawPayload :: BenchClientTypes.ClientReportPayload
		if payload.ok == true then
			cancelExamCountdown()
			isVerified = payload.passed == true
			checklistSidebar.UpdateState(lastBenchView, isVerified)
			if payload.passed == true and typeof(payload.scenario_id) == "string" then
				mainMenuOverlay.MarkCompleted(payload.scenario_id)
			end
			if payload.passed == true then
				SoundFeedback.PlaySnapSuccess()
			else
				SoundFeedback.PlayWarningBuzzer()
			end
			resultModal.Show(payload)
		elseif typeof(payload.err_key) == "string" then
			SoundFeedback.PlayWarningBuzzer()
			showToast(UITheme.Localize(payload.err_key), WARNING)
		end
	elseif eventType == "PROFILE_SUMMARY" then
		local payload = rawPayload :: BenchClientTypes.ClientProfileSummaryPayload
		if payload.scenario_catalog ~= nil then
			mainMenuOverlay.SetScenarios(payload.scenario_catalog)
		end
	end
end))

-- Request active/default session snapshot silently while Main Menu stays visible
BenchRequestSync:FireServer()
task.delay(1.5, function()
	if not hasReceivedSession and screenGui.Parent ~= nil then
		debugLog("[HUDController] Retrying initial BenchRequestSync")
		BenchRequestSync:FireServer()
	end
end)

script.Destroying:Connect(function()
	cancelExamCountdown()
	if activeToastTween ~= nil then
		activeToastTween:Cancel()
		activeToastTween = nil
	end
	if activeToastTimer ~= nil then
		pcall(task.cancel, activeToastTimer)
		activeToastTimer = nil
	end
	for _, conn in connections do
		conn:Disconnect()
	end
	table.clear(connections)
	for _, conn in trayConnections do
		conn:Disconnect()
	end
	table.clear(trayConnections)
	cameraController.Destroy()
	cableDrawer.Destroy()
	diagnosticToolbar.Destroy()
	checklistSidebar.Destroy()
	mainMenuOverlay.Destroy()
	resultModal.Destroy()
	SoundFeedback.Destroy()
	if screenGui.Parent ~= nil then
		screenGui:Destroy()
	end
end)
