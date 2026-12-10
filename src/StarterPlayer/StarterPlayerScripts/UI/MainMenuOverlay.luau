--!strict
--[[
	MainMenuOverlay (StarterPlayer/StarterPlayerScripts/UI/MainMenuOverlay.luau)
	Dark-themed start overlay with dynamic Scenario Selector (FREE_01 - FREE_20),
	persistent completion badges (PASSED, best score, EXAM), and Mode selection.
]]

local UITheme = require(script.Parent.UITheme)

export type SessionMode = "PRACTICE" | "EXAM"

export type ScenarioSummary = {
	scenario_id: string,
	scenario_type: string,
	tier: string,
	difficulty: number,
	title_key: string,
	exam_time_sec: number,
	completed: boolean,
	best_score: number?,
	passed_free: boolean?,
	passed_exam: boolean?,
	attempts: number?,
}

export type MainMenuCallbacks = {
	onStart: (scenarioId: string, mode: SessionMode) -> (),
	onClickSound: () -> (),
}

export type MainMenuHandle = {
	Show: () -> (),
	Hide: () -> (),
	IsVisible: () -> boolean,
	SetScenarios: (catalog: { ScenarioSummary }) -> (),
	MarkCompleted: (scenarioId: string) -> (),
	Destroy: () -> (),
}

local Colors = UITheme.Colors

local DEFAULT_FALLBACK_CATALOG: { ScenarioSummary } = {
	{
		scenario_id = "FREE_01",
		scenario_type = "ASSEMBLY",
		tier = "FREE",
		difficulty = 1,
		title_key = "SCEN_FREE_01_TITLE",
		exam_time_sec = 300,
		completed = false,
	},
}

local MainMenuOverlay = {}

local function isScenarioFree1To20(scenarioId: string): boolean
	local numStr = string.match(scenarioId, "^FREE_(%d+)$")
	if numStr == nil then
		return false
	end
	local num = tonumber(numStr) or 0
	return num >= 1 and num <= 20
end

function MainMenuOverlay.Create(parentGui: ScreenGui, callbacks: MainMenuCallbacks): MainMenuHandle
	local selectedScenarioId = "FREE_01"
	local selectedMode: SessionMode = "PRACTICE"
	local scenarioCatalog: { ScenarioSummary } = table.clone(DEFAULT_FALLBACK_CATALOG)
	local connections: { RBXScriptConnection } = {}
	local rowConnections: { RBXScriptConnection } = {}
	local rowControls: { [string]: { button: TextButton, stroke: UIStroke, badge: TextLabel } } = {}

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
	card.Size = UDim2.fromScale(0.84, 0.86)
	card.BackgroundColor3 = Colors.SURFACE
	card.BorderSizePixel = 0
	card.SelectionGroup = true
	card.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	card.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	card.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	card.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	card.ZIndex = 21
	UITheme.AddAspectRatio(card, 1.38)
	UITheme.AddMinTouchConstraint(card, 300, 300, 720, 520)
	UITheme.AddCorner(card, 12)
	UITheme.AddStroke(card, Colors.ACCENT, 2)
	UITheme.AddPadding(card, 16, 16, 14, 14)

	-- 1. Title & Subtitle
	local headerTitle = Instance.new("TextLabel")
	headerTitle.Name = "MenuTitle"
	headerTitle.Size = UDim2.fromScale(1, 0.10)
	headerTitle.BackgroundTransparency = 1
	headerTitle.Font = Enum.Font.GothamBold
	headerTitle.Text = UITheme.Localize("UI_MENU_TITLE")
	headerTitle.TextColor3 = Colors.INK
	headerTitle.TextScaled = true
	headerTitle.ZIndex = 22
	UITheme.AddTextLimit(headerTitle, 16, 28)
	headerTitle.Parent = card

	local subtitle = Instance.new("TextLabel")
	subtitle.Name = "MenuSubtitle"
	subtitle.Position = UDim2.fromScale(0, 0.10)
	subtitle.Size = UDim2.fromScale(1, 0.06)
	subtitle.BackgroundTransparency = 1
	subtitle.Font = Enum.Font.GothamMedium
	subtitle.Text = UITheme.Localize("UI_MENU_SUBTITLE")
	subtitle.TextColor3 = Colors.INK_MUTED
	subtitle.TextScaled = true
	subtitle.ZIndex = 22
	UITheme.AddTextLimit(subtitle, 10, 14)
	subtitle.Parent = card

	-- 2. Mode Toggle Row (FREE Practice vs EXAM)
	local modeRow = Instance.new("Frame")
	modeRow.Name = "ModeSelectorRow"
	modeRow.Position = UDim2.fromScale(0, 0.175)
	modeRow.Size = UDim2.fromScale(1, 0.125)
	modeRow.BackgroundTransparency = 1
	modeRow.ZIndex = 22

	local modeLayout = Instance.new("UIListLayout")
	modeLayout.FillDirection = Enum.FillDirection.Horizontal
	modeLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	modeLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	modeLayout.Padding = UDim.new(0.02, 0)
	modeLayout.Parent = modeRow

	local function makeModeButton(name: string, labelKey: string): (TextButton, UIStroke)
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Size = UDim2.fromScale(0.49, 0.96)
		btn.BackgroundColor3 = Colors.SURFACE_ALT
		btn.AutoButtonColor = true
		btn.Font = Enum.Font.GothamBold
		btn.Text = UITheme.Localize(labelKey)
		btn.TextColor3 = Colors.INK
		btn.TextScaled = true
		btn.TextWrapped = true
		btn.ZIndex = 23
		UITheme.AddCorner(btn, 8)
		local stroke = UITheme.AddStroke(btn, Colors.BORDER, 1.5)
		UITheme.AddMinTouchConstraint(btn, 120, 44)
		UITheme.AddPadding(btn, 8, 8, 4, 4)
		UITheme.AddTextLimit(btn, 10, 15)
		btn.Parent = modeRow
		return btn, stroke
	end

	local freeModeBtn, freeModeStroke = makeModeButton("FreeModeButton", "UI_MENU_MODE_FREE")
	local examModeBtn, examModeStroke = makeModeButton("ExamModeButton", "UI_MENU_MODE_EXAM_SHORT")
	modeRow.Parent = card

	-- 3. Dynamic Scenario Selector Header & Scrolling List (FREE_01 - FREE_10)
	local scenHeader = Instance.new("TextLabel")
	scenHeader.Name = "ScenarioListHeader"
	scenHeader.Position = UDim2.fromScale(0, 0.315)
	scenHeader.Size = UDim2.fromScale(1, 0.06)
	scenHeader.BackgroundTransparency = 1
	scenHeader.Font = Enum.Font.GothamBold
	scenHeader.Text = UITheme.Localize("UI_MENU_SCENARIO_HEADER")
	scenHeader.TextColor3 = Colors.INK_MUTED
	scenHeader.TextScaled = true
	scenHeader.TextXAlignment = Enum.TextXAlignment.Left
	scenHeader.ZIndex = 22
	UITheme.AddTextLimit(scenHeader, 10, 14)
	scenHeader.Parent = card

	local scenScroll = Instance.new("ScrollingFrame")
	scenScroll.Name = "ScenarioListScroll"
	scenScroll.Position = UDim2.fromScale(0, 0.38)
	scenScroll.Size = UDim2.fromScale(1, 0.38)
	scenScroll.BackgroundColor3 = Colors.SURFACE_ALT
	scenScroll.BorderSizePixel = 0
	scenScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scenScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scenScroll.CanvasSize = UDim2.fromOffset(0, 0)
	scenScroll.ScrollBarThickness = 5
	scenScroll.ScrollBarImageColor3 = Colors.ACCENT
	scenScroll.ZIndex = 22
	UITheme.AddCorner(scenScroll, 8)
	UITheme.AddStroke(scenScroll, Colors.BORDER, 1)
	UITheme.AddPadding(scenScroll, 8, 8, 6, 6)

	local scenLayout = Instance.new("UIListLayout")
	scenLayout.FillDirection = Enum.FillDirection.Vertical
	scenLayout.SortOrder = Enum.SortOrder.LayoutOrder
	scenLayout.Padding = UDim.new(0, 6)
	scenLayout.Parent = scenScroll
	scenScroll.Parent = card

	-- 4. Start Lab CTA & Disclaimer
	local startButton = Instance.new("TextButton")
	startButton.Name = "StartLabButton"
	startButton.AnchorPoint = Vector2.new(0.5, 0)
	startButton.Position = UDim2.fromScale(0.5, 0.785)
	startButton.Size = UDim2.fromScale(0.72, 0.13)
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
	UITheme.AddTextLimit(startButton, 13, 19)
	startButton.Parent = card

	local disclaimerLabel = Instance.new("TextLabel")
	disclaimerLabel.Name = "MenuDisclaimer"
	disclaimerLabel.AnchorPoint = Vector2.new(0.5, 1)
	disclaimerLabel.Position = UDim2.fromScale(0.5, 1)
	disclaimerLabel.Size = UDim2.fromScale(1, 0.07)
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

	local function refreshModeSelection()
		local isPractice = selectedMode == "PRACTICE"
		freeModeStroke.Color = if isPractice then Colors.ACCENT else Colors.BORDER
		freeModeStroke.Thickness = if isPractice then 2.5 else 1.5
		freeModeBtn.BackgroundColor3 = if isPractice then Colors.SURFACE else Colors.SURFACE_ALT
		freeModeBtn.Text = if isPractice
			then `[✓] {UITheme.Localize("UI_MENU_MODE_FREE")}`
			else UITheme.Localize("UI_MENU_MODE_FREE")

		examModeStroke.Color = if not isPractice then Colors.ACCENT else Colors.BORDER
		examModeStroke.Thickness = if not isPractice then 2.5 else 1.5
		examModeBtn.BackgroundColor3 = if not isPractice then Colors.SURFACE else Colors.SURFACE_ALT
		examModeBtn.Text = if not isPractice
			then `[✓] {UITheme.Localize("UI_MENU_MODE_EXAM_SHORT")}`
			else UITheme.Localize("UI_MENU_MODE_EXAM_SHORT")
	end

	local function refreshScenarioSelectionVisuals()
		for scenId, entry in rowControls do
			local isSelected = selectedScenarioId == scenId
			entry.stroke.Color = if isSelected then Colors.ACCENT else Colors.BORDER
			entry.stroke.Thickness = if isSelected then 2.5 else 1
			entry.button.BackgroundColor3 = if isSelected then Colors.SURFACE else Colors.SURFACE_ALT
		end
	end

	local function rebuildScenarioRows()
		for _, conn in rowConnections do
			conn:Disconnect()
		end
		table.clear(rowConnections)
		table.clear(rowControls)

		for _, child in scenScroll:GetChildren() do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end

		local displayList: { ScenarioSummary } = {}
		for _, item in scenarioCatalog do
			if isScenarioFree1To20(item.scenario_id) then
				table.insert(displayList, item)
			end
		end
		if #displayList == 0 then
			displayList = scenarioCatalog
		end

		local foundSelected = false
		for _, item in displayList do
			if item.scenario_id == selectedScenarioId then
				foundSelected = true
				break
			end
		end
		if not foundSelected and #displayList > 0 then
			selectedScenarioId = displayList[1].scenario_id
		end

		for idx, item in displayList do
			local rowBtn = Instance.new("TextButton")
			rowBtn.Name = `ScenarioRow_{item.scenario_id}`
			rowBtn.LayoutOrder = idx
			rowBtn.Size = UDim2.new(1, -6, 0, 48)
			rowBtn.BackgroundColor3 = Colors.SURFACE_ALT
			rowBtn.AutoButtonColor = true
			rowBtn.Text = ""
			rowBtn.ZIndex = 23
			UITheme.AddCorner(rowBtn, 6)
			local rowStroke = UITheme.AddStroke(rowBtn, Colors.BORDER, 1)
			UITheme.AddMinTouchConstraint(rowBtn, 200, 44)
			UITheme.AddPadding(rowBtn, 10, 10, 4, 4)

			local isPassed = item.completed == true or item.passed_free == true or item.passed_exam == true
			local isExamPassed = item.passed_exam == true
			local bestScore = item.best_score or 0

			local titleLbl = Instance.new("TextLabel")
			titleLbl.Name = "RowTitle"
			titleLbl.Size = UDim2.fromScale(0.56, 1)
			titleLbl.BackgroundTransparency = 1
			titleLbl.Font = Enum.Font.GothamMedium
			local prefix = if isPassed then "[✓]" else "[ ]"
			titleLbl.Text = `{prefix} {item.scenario_id} — {UITheme.Localize(item.title_key)}`
			titleLbl.TextColor3 = if isPassed then Colors.SUCCESS else Colors.INK
			titleLbl.TextScaled = true
			titleLbl.TextWrapped = true
			titleLbl.TextXAlignment = Enum.TextXAlignment.Left
			titleLbl.ZIndex = 24
			UITheme.AddTextLimit(titleLbl, 10, 14)
			titleLbl.Parent = rowBtn

			local badgesStrip = Instance.new("Frame")
			badgesStrip.Name = "RowBadges"
			badgesStrip.AnchorPoint = Vector2.new(1, 0.5)
			badgesStrip.Position = UDim2.fromScale(1, 0.5)
			badgesStrip.Size = UDim2.fromScale(0.43, 0.76)
			badgesStrip.BackgroundTransparency = 1
			badgesStrip.ZIndex = 24

			local badgesLayout = Instance.new("UIListLayout")
			badgesLayout.FillDirection = Enum.FillDirection.Horizontal
			badgesLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
			badgesLayout.VerticalAlignment = Enum.VerticalAlignment.Center
			badgesLayout.SortOrder = Enum.SortOrder.LayoutOrder
			badgesLayout.Padding = UDim.new(0, 4)
			badgesLayout.Parent = badgesStrip

			local diffBadge = Instance.new("TextLabel")
			diffBadge.Name = "DifficultyBadge"
			diffBadge.LayoutOrder = 1
			diffBadge.Size = UDim2.fromScale(0.22, 1)
			diffBadge.BackgroundColor3 = Colors.SURFACE
			diffBadge.Font = Enum.Font.GothamBold
			diffBadge.Text = `{UITheme.Localize("UI_DIFFICULTY_PREFIX")} {item.difficulty}`
			diffBadge.TextColor3 = Colors.INK_MUTED
			diffBadge.TextScaled = true
			diffBadge.ZIndex = 24
			UITheme.AddCorner(diffBadge, 5)
			UITheme.AddTextLimit(diffBadge, 8, 11)
			diffBadge.Parent = badgesStrip

			local scoreBadge = Instance.new("TextLabel")
			scoreBadge.Name = "BestScoreBadge"
			scoreBadge.LayoutOrder = 2
			scoreBadge.Size = UDim2.fromScale(0.24, 1)
			scoreBadge.BackgroundColor3 = Colors.SURFACE
			scoreBadge.Font = Enum.Font.GothamBold
			scoreBadge.Text = `{UITheme.Localize("UI_BEST_SCORE_SHORT")} {bestScore}`
			scoreBadge.TextColor3 = if bestScore >= 80 then Colors.SUCCESS else Colors.WARNING
			scoreBadge.TextScaled = true
			scoreBadge.Visible = bestScore > 0
			scoreBadge.ZIndex = 24
			UITheme.AddCorner(scoreBadge, 5)
			UITheme.AddTextLimit(scoreBadge, 8, 11)
			scoreBadge.Parent = badgesStrip

			local statusBadge = Instance.new("TextLabel")
			statusBadge.Name = "StatusBadge"
			statusBadge.LayoutOrder = 3
			statusBadge.Size = UDim2.fromScale(0.26, 1)
			statusBadge.BackgroundColor3 = if isPassed then Colors.SUCCESS else Colors.SURFACE
			statusBadge.Font = Enum.Font.GothamBold
			statusBadge.Text = if isPassed
				then UITheme.Localize("UI_BADGE_PASSED")
				else UITheme.Localize("UI_SCENARIO_PENDING")
			statusBadge.TextColor3 = if isPassed then Colors.INK else Colors.INK_MUTED
			statusBadge.TextScaled = true
			statusBadge.ZIndex = 24
			UITheme.AddCorner(statusBadge, 5)
			UITheme.AddTextLimit(statusBadge, 8, 11)
			statusBadge.Parent = badgesStrip

			local examBadge = Instance.new("TextLabel")
			examBadge.Name = "ExamBadge"
			examBadge.LayoutOrder = 4
			examBadge.Size = UDim2.fromScale(0.22, 1)
			examBadge.BackgroundColor3 = Colors.ACCENT
			examBadge.Font = Enum.Font.GothamBold
			examBadge.Text = UITheme.Localize("UI_BADGE_EXAM")
			examBadge.TextColor3 = Colors.INK
			examBadge.TextScaled = true
			examBadge.Visible = isExamPassed
			examBadge.ZIndex = 24
			UITheme.AddCorner(examBadge, 5)
			UITheme.AddTextLimit(examBadge, 8, 11)
			examBadge.Parent = badgesStrip

			badgesStrip.Parent = rowBtn

			table.insert(
				rowConnections,
				rowBtn.Activated:Connect(function()
					callbacks.onClickSound()
					selectedScenarioId = item.scenario_id
					refreshScenarioSelectionVisuals()
				end)
			)

			rowControls[item.scenario_id] = { button = rowBtn, stroke = rowStroke, badge = statusBadge }
			rowBtn.Parent = scenScroll
		end

		refreshScenarioSelectionVisuals()
	end

	refreshModeSelection()
	rebuildScenarioRows()

	table.insert(
		connections,
		freeModeBtn.Activated:Connect(function()
			callbacks.onClickSound()
			selectedMode = "PRACTICE"
			refreshModeSelection()
		end)
	)

	table.insert(
		connections,
		examModeBtn.Activated:Connect(function()
			callbacks.onClickSound()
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

	local function setScenarios(catalog: { ScenarioSummary })
		if #catalog == 0 then
			return
		end
		scenarioCatalog = catalog
		rebuildScenarioRows()
	end

	local function markCompleted(scenarioId: string)
		for _, item in scenarioCatalog do
			if item.scenario_id == scenarioId then
				item.completed = true
			end
		end
		rebuildScenarioRows()
	end

	local function show()
		refreshModeSelection()
		refreshScenarioSelectionVisuals()
		backdrop.Visible = true
	end

	local function hide()
		backdrop.Visible = false
	end

	local function isVisible(): boolean
		return backdrop.Visible
	end

	local function destroy()
		for _, conn in rowConnections do
			conn:Disconnect()
		end
		table.clear(rowConnections)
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
		SetScenarios = setScenarios,
		MarkCompleted = markCompleted,
		Destroy = destroy,
	}
end

return table.freeze(MainMenuOverlay)
