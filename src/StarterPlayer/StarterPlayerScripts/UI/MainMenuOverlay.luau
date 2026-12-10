--!strict
--[[
	MainMenuOverlay (StarterPlayer/StarterPlayerScripts/UI/MainMenuOverlay.luau)
	Dark-themed start overlay for selecting Mode Latihan (FREE_01) or Mode Ujian (EXAM_01).
]]

local UITheme = require(script.Parent.UITheme)

export type SessionMode = "PRACTICE" | "EXAM"

export type MainMenuCallbacks = {
	onStart: (scenarioId: string, mode: SessionMode) -> (),
	onClickSound: () -> (),
}

export type MainMenuHandle = {
	Show: () -> (),
	Hide: () -> (),
	IsVisible: () -> boolean,
	Destroy: () -> (),
}

local Colors = UITheme.Colors

local MainMenuOverlay = {}

function MainMenuOverlay.Create(parentGui: ScreenGui, callbacks: MainMenuCallbacks): MainMenuHandle
	local selectedScenarioId = "FREE_01"
	local selectedMode: SessionMode = "PRACTICE"
	local connections: { RBXScriptConnection } = {}

	local backdrop = Instance.new("Frame")
	backdrop.Name = "MainMenuOverlay"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Colors.SURFACE
	backdrop.BackgroundTransparency = 0.12
	backdrop.BorderSizePixel = 0
	backdrop.Active = true
	backdrop.ZIndex = 20
	backdrop.Visible = true

	local card = Instance.new("Frame")
	card.Name = "MainMenuCard"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromScale(0.80, 0.80)
	card.BackgroundColor3 = Colors.SURFACE
	card.BorderSizePixel = 0
	card.SelectionGroup = true
	card.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	card.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	card.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	card.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	card.ZIndex = 21
	UITheme.AddAspectRatio(card, 1.45)
	UITheme.AddMinTouchConstraint(card, 300, 280, 640, 460)
	UITheme.AddCorner(card, 12)
	UITheme.AddStroke(card, Colors.ACCENT, 2)
	UITheme.AddPadding(card, 18, 18, 16, 16)

	local headerTitle = Instance.new("TextLabel")
	headerTitle.Name = "MenuTitle"
	headerTitle.Size = UDim2.fromScale(1, 0.14)
	headerTitle.BackgroundTransparency = 1
	headerTitle.Font = Enum.Font.GothamBold
	headerTitle.Text = UITheme.Localize("UI_MENU_TITLE")
	headerTitle.TextColor3 = Colors.INK
	headerTitle.TextScaled = true
	headerTitle.ZIndex = 22
	UITheme.AddTextLimit(headerTitle, 18, 30)
	headerTitle.Parent = card

	local subtitle = Instance.new("TextLabel")
	subtitle.Name = "MenuSubtitle"
	subtitle.Position = UDim2.fromScale(0, 0.14)
	subtitle.Size = UDim2.fromScale(1, 0.09)
	subtitle.BackgroundTransparency = 1
	subtitle.Font = Enum.Font.GothamMedium
	subtitle.Text = UITheme.Localize("UI_MENU_SUBTITLE")
	subtitle.TextColor3 = Colors.INK_MUTED
	subtitle.TextScaled = true
	subtitle.ZIndex = 22
	UITheme.AddTextLimit(subtitle, 11, 16)
	subtitle.Parent = card

	local modesContainer = Instance.new("Frame")
	modesContainer.Name = "ModesContainer"
	modesContainer.Position = UDim2.fromScale(0, 0.27)
	modesContainer.Size = UDim2.fromScale(1, 0.36)
	modesContainer.BackgroundTransparency = 1
	modesContainer.ZIndex = 22

	local modesLayout = Instance.new("UIListLayout")
	modesLayout.FillDirection = Enum.FillDirection.Horizontal
	modesLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	modesLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	modesLayout.Padding = UDim.new(0.03, 0)
	modesLayout.Parent = modesContainer

	local function createModeCardButton(name: string, titleKey: string, descKey: string): (TextButton, UIStroke)
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Size = UDim2.fromScale(0.485, 0.96)
		btn.BackgroundColor3 = Colors.SURFACE_ALT
		btn.AutoButtonColor = true
		btn.Text = ""
		btn.ZIndex = 23
		UITheme.AddCorner(btn, 8)
		local stroke = UITheme.AddStroke(btn, Colors.BORDER, 1.5)
		UITheme.AddMinTouchConstraint(btn, 120, 72)
		UITheme.AddPadding(btn, 10, 10, 10, 10)

		local modeTitle = Instance.new("TextLabel")
		modeTitle.Name = "ModeTitle"
		modeTitle.Size = UDim2.fromScale(1, 0.38)
		modeTitle.BackgroundTransparency = 1
		modeTitle.Font = Enum.Font.GothamBold
		modeTitle.Text = UITheme.Localize(titleKey)
		modeTitle.TextColor3 = Colors.INK
		modeTitle.TextScaled = true
		modeTitle.TextWrapped = true
		modeTitle.TextXAlignment = Enum.TextXAlignment.Left
		modeTitle.ZIndex = 24
		UITheme.AddTextLimit(modeTitle, 11, 16)
		modeTitle.Parent = btn

		local modeDesc = Instance.new("TextLabel")
		modeDesc.Name = "ModeDesc"
		modeDesc.Position = UDim2.fromScale(0, 0.42)
		modeDesc.Size = UDim2.fromScale(1, 0.58)
		modeDesc.BackgroundTransparency = 1
		modeDesc.Font = Enum.Font.Gotham
		modeDesc.Text = UITheme.Localize(descKey)
		modeDesc.TextColor3 = Colors.INK_MUTED
		modeDesc.TextScaled = true
		modeDesc.TextWrapped = true
		modeDesc.TextXAlignment = Enum.TextXAlignment.Left
		modeDesc.TextYAlignment = Enum.TextYAlignment.Top
		modeDesc.ZIndex = 24
		UITheme.AddTextLimit(modeDesc, 10, 13)
		modeDesc.Parent = btn

		return btn, stroke
	end

	local practiceBtn, practiceStroke =
		createModeCardButton("PracticeModeButton", "UI_MENU_MODE_PRACTICE", "UI_MENU_MODE_PRACTICE_DESC")
	practiceBtn.Parent = modesContainer

	local examBtn, examStroke = createModeCardButton("ExamModeButton", "UI_MENU_MODE_EXAM", "UI_MENU_MODE_EXAM_DESC")
	examBtn.Parent = modesContainer

	modesContainer.Parent = card

	local practiceTitleLabel = practiceBtn:FindFirstChild("ModeTitle") :: TextLabel
	local examTitleLabel = examBtn:FindFirstChild("ModeTitle") :: TextLabel

	local function refreshModeSelection()
		local isPractice = selectedMode == "PRACTICE"
		practiceStroke.Color = if isPractice then Colors.ACCENT else Colors.BORDER
		practiceStroke.Thickness = if isPractice then 2.5 else 1.5
		practiceBtn.BackgroundColor3 = if isPractice then Colors.SURFACE else Colors.SURFACE_ALT
		practiceTitleLabel.Text = if isPractice
			then `[✓] {UITheme.Localize("UI_MENU_MODE_PRACTICE")}`
			else UITheme.Localize("UI_MENU_MODE_PRACTICE")

		examStroke.Color = if not isPractice then Colors.ACCENT else Colors.BORDER
		examStroke.Thickness = if not isPractice then 2.5 else 1.5
		examBtn.BackgroundColor3 = if not isPractice then Colors.SURFACE else Colors.SURFACE_ALT
		examTitleLabel.Text = if not isPractice
			then `[✓] {UITheme.Localize("UI_MENU_MODE_EXAM")}`
			else UITheme.Localize("UI_MENU_MODE_EXAM")
	end

	refreshModeSelection()

	local startButton = Instance.new("TextButton")
	startButton.Name = "StartLabButton"
	startButton.AnchorPoint = Vector2.new(0.5, 0)
	startButton.Position = UDim2.fromScale(0.5, 0.68)
	startButton.Size = UDim2.fromScale(0.68, 0.17)
	startButton.BackgroundColor3 = Colors.ACCENT
	startButton.AutoButtonColor = true
	startButton.Font = Enum.Font.GothamBold
	startButton.Text = UITheme.Localize("UI_BTN_START_LAB")
	startButton.TextColor3 = Colors.INK
	startButton.TextScaled = true
	startButton.ZIndex = 23
	UITheme.AddCorner(startButton, 8)
	UITheme.AddStroke(startButton, Colors.ACCENT, 1.5)
	UITheme.AddMinTouchConstraint(startButton, 180, 44)
	UITheme.AddTextLimit(startButton, 13, 20)
	startButton.Parent = card

	local disclaimerLabel = Instance.new("TextLabel")
	disclaimerLabel.Name = "MenuDisclaimer"
	disclaimerLabel.AnchorPoint = Vector2.new(0.5, 1)
	disclaimerLabel.Position = UDim2.fromScale(0.5, 1)
	disclaimerLabel.Size = UDim2.fromScale(1, 0.10)
	disclaimerLabel.BackgroundTransparency = 1
	disclaimerLabel.Font = Enum.Font.Gotham
	disclaimerLabel.Text = UITheme.Localize("UI_DISCLAIMER_NOT_CERT")
	disclaimerLabel.TextColor3 = Colors.INK_MUTED
	disclaimerLabel.TextScaled = true
	disclaimerLabel.TextWrapped = true
	disclaimerLabel.ZIndex = 22
	UITheme.AddTextLimit(disclaimerLabel, 9, 12)
	disclaimerLabel.Parent = card

	card.Parent = backdrop
	backdrop.Parent = parentGui

	table.insert(
		connections,
		practiceBtn.Activated:Connect(function()
			callbacks.onClickSound()
			selectedScenarioId = "FREE_01"
			selectedMode = "PRACTICE"
			refreshModeSelection()
		end)
	)

	table.insert(
		connections,
		examBtn.Activated:Connect(function()
			callbacks.onClickSound()
			selectedScenarioId = "EXAM_01"
			selectedMode = "EXAM"
			refreshModeSelection()
		end)
	)

	table.insert(
		connections,
		startButton.Activated:Connect(function()
			callbacks.onClickSound()
			backdrop.Visible = false
			callbacks.onStart(selectedScenarioId, selectedMode)
		end)
	)

	local function show()
		refreshModeSelection()
		backdrop.Visible = true
	end

	local function hide()
		backdrop.Visible = false
	end

	local function isVisible(): boolean
		return backdrop.Visible
	end

	local function destroy()
		for _, conn in connections do
			conn:Disconnect()
		end
		table.clear(connections)
		if backdrop.Parent ~= nil then
			backdrop:Destroy()
		end
	end

	return {
		Show = show,
		Hide = hide,
		IsVisible = isVisible,
		Destroy = destroy,
	}
end

return table.freeze(MainMenuOverlay)
