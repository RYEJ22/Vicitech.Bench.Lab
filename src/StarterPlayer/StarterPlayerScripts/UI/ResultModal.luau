--!strict
--[[
	ResultModal (StarterPlayer/StarterPlayerScripts/UI/ResultModal.luau)
	Centered verification result modal displaying PASSED/FAILED badge, SOP Score,
	Grade (A-D), scrollable Log Pelanggaran SOP, and Ulangi Sesi / Menu Utama actions.
]]

local UITheme = require(script.Parent.UITheme)

export type ResultCallbacks = {
	onRestart: () -> (),
	onMainMenu: () -> (),
	onNextScenario: ((nextScenarioId: string) -> ())?,
	onClickSound: () -> (),
}

export type ResultModalHandle = {
	Show: (payload: { [string]: any }) -> (),
	Hide: () -> (),
	IsVisible: () -> boolean,
	Destroy: () -> (),
}

local Colors = UITheme.Colors

local ResultModal = {}

function ResultModal.Create(parentGui: ScreenGui, callbacks: ResultCallbacks): ResultModalHandle
	local connections: { RBXScriptConnection } = {}
	local currentNextScenarioId: string? = nil

	local backdrop = Instance.new("Frame")
	backdrop.Name = "ResultModalBackdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Colors.SURFACE
	backdrop.BackgroundTransparency = 0.35
	backdrop.BorderSizePixel = 0
	backdrop.Active = true
	backdrop.ZIndex = 15
	backdrop.Visible = false

	local card = Instance.new("Frame")
	card.Name = "ResultModalCard"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromScale(0.76, 0.80)
	card.BackgroundColor3 = Colors.SURFACE
	card.BorderSizePixel = 0
	card.SelectionGroup = true
	card.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	card.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	card.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	card.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	card.ZIndex = 16
	UITheme.AddAspectRatio(card, 1.35)
	UITheme.AddMinTouchConstraint(card, 300, 280, 660, 500)
	UITheme.AddCorner(card, 12)
	local cardStroke = UITheme.AddStroke(card, Colors.ACCENT, 2)
	UITheme.AddPadding(card, 16, 16, 14, 14)

	-- 1. Status Badge Row
	local statusBadge = Instance.new("TextLabel")
	statusBadge.Name = "StatusBadge"
	statusBadge.Size = UDim2.fromScale(1, 0.13)
	statusBadge.BackgroundColor3 = Colors.SUCCESS
	statusBadge.Font = Enum.Font.GothamBold
	statusBadge.Text = UITheme.Localize("UI_RESULT_PASSED_BADGE")
	statusBadge.TextColor3 = Colors.INK
	statusBadge.TextScaled = true
	statusBadge.ZIndex = 17
	UITheme.AddCorner(statusBadge, 8)
	UITheme.AddTextLimit(statusBadge, 14, 22)
	statusBadge.Parent = card

	-- 2. Score & Grade Summary Row
	local summaryRow = Instance.new("Frame")
	summaryRow.Name = "ScoreGradeRow"
	summaryRow.Position = UDim2.fromScale(0, 0.15)
	summaryRow.Size = UDim2.fromScale(1, 0.14)
	summaryRow.BackgroundColor3 = Colors.SURFACE_ALT
	summaryRow.ZIndex = 17
	UITheme.AddCorner(summaryRow, 8)
	UITheme.AddStroke(summaryRow, Colors.BORDER, 1)
	UITheme.AddPadding(summaryRow, 12, 12, 4, 4)

	local scoreLabel = Instance.new("TextLabel")
	scoreLabel.Name = "FinalScoreLabel"
	scoreLabel.Size = UDim2.fromScale(0.68, 1)
	scoreLabel.BackgroundTransparency = 1
	scoreLabel.Font = Enum.Font.GothamBold
	scoreLabel.Text = `{UITheme.Localize("UI_HUD_SOP_SCORE")}: 100 / 100`
	scoreLabel.TextColor3 = Colors.INK
	scoreLabel.TextScaled = true
	scoreLabel.TextXAlignment = Enum.TextXAlignment.Left
	scoreLabel.ZIndex = 18
	UITheme.AddTextLimit(scoreLabel, 13, 20)
	scoreLabel.Parent = summaryRow

	local gradeBadge = Instance.new("TextLabel")
	gradeBadge.Name = "GradeBadge"
	gradeBadge.AnchorPoint = Vector2.new(1, 0.5)
	gradeBadge.Position = UDim2.fromScale(1, 0.5)
	gradeBadge.Size = UDim2.fromScale(0.28, 0.84)
	gradeBadge.BackgroundColor3 = Colors.SURFACE
	gradeBadge.Font = Enum.Font.GothamBold
	gradeBadge.Text = `{UITheme.Localize("UI_RESULT_GRADE_LABEL")}: A`
	gradeBadge.TextColor3 = Colors.SUCCESS
	gradeBadge.TextScaled = true
	gradeBadge.ZIndex = 18
	UITheme.AddCorner(gradeBadge, 6)
	local gradeStroke = UITheme.AddStroke(gradeBadge, Colors.SUCCESS, 1.5)
	UITheme.AddTextLimit(gradeBadge, 12, 18)
	gradeBadge.Parent = summaryRow

	summaryRow.Parent = card

	-- 3. Log Pelanggaran SOP Header + Scrollable List
	local logHeader = Instance.new("TextLabel")
	logHeader.Name = "ViolationHeader"
	logHeader.Position = UDim2.fromScale(0, 0.31)
	logHeader.Size = UDim2.fromScale(1, 0.08)
	logHeader.BackgroundTransparency = 1
	logHeader.Font = Enum.Font.GothamBold
	logHeader.Text = UITheme.Localize("UI_RESULT_VIOLATION_HEADER")
	logHeader.TextColor3 = Colors.INK_MUTED
	logHeader.TextScaled = true
	logHeader.TextXAlignment = Enum.TextXAlignment.Left
	logHeader.ZIndex = 17
	UITheme.AddTextLimit(logHeader, 11, 15)
	logHeader.Parent = card

	local logScroll = Instance.new("ScrollingFrame")
	logScroll.Name = "ViolationLogScroll"
	logScroll.Position = UDim2.fromScale(0, 0.39)
	logScroll.Size = UDim2.fromScale(1, 0.34)
	logScroll.BackgroundColor3 = Colors.SURFACE_ALT
	logScroll.BorderSizePixel = 0
	logScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	logScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	logScroll.CanvasSize = UDim2.fromOffset(0, 0)
	logScroll.ScrollBarThickness = 5
	logScroll.ScrollBarImageColor3 = Colors.ACCENT
	logScroll.ZIndex = 17
	UITheme.AddCorner(logScroll, 8)
	UITheme.AddStroke(logScroll, Colors.BORDER, 1)
	UITheme.AddPadding(logScroll, 10, 10, 8, 8)

	local logLayout = Instance.new("UIListLayout")
	logLayout.FillDirection = Enum.FillDirection.Vertical
	logLayout.Padding = UDim.new(0, 5)
	logLayout.Parent = logScroll
	logScroll.Parent = card

	-- 4. Disclaimer Label
	local disclaimerLabel = Instance.new("TextLabel")
	disclaimerLabel.Name = "ReportDisclaimer"
	disclaimerLabel.Position = UDim2.fromScale(0, 0.745)
	disclaimerLabel.Size = UDim2.fromScale(1, 0.09)
	disclaimerLabel.BackgroundTransparency = 1
	disclaimerLabel.Font = Enum.Font.Gotham
	disclaimerLabel.Text = UITheme.Localize("UI_DISCLAIMER_NOT_CERT")
	disclaimerLabel.TextColor3 = Colors.INK_MUTED
	disclaimerLabel.TextScaled = true
	disclaimerLabel.TextWrapped = true
	disclaimerLabel.ZIndex = 17
	UITheme.AddTextLimit(disclaimerLabel, 9, 12)
	disclaimerLabel.Parent = card

	-- 5. Bottom Action Row
	local actionsRow = Instance.new("Frame")
	actionsRow.Name = "ModalActionsRow"
	actionsRow.AnchorPoint = Vector2.new(0, 1)
	actionsRow.Position = UDim2.fromScale(0, 1)
	actionsRow.Size = UDim2.fromScale(1, 0.145)
	actionsRow.BackgroundTransparency = 1
	actionsRow.ZIndex = 17

	local actionsLayout = Instance.new("UIListLayout")
	actionsLayout.FillDirection = Enum.FillDirection.Horizontal
	actionsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	actionsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	actionsLayout.Padding = UDim.new(0.02, 0)
	actionsLayout.Parent = actionsRow

	local retryButton = Instance.new("TextButton")
	retryButton.Name = "RetrySessionButton"
	retryButton.LayoutOrder = 1
	retryButton.Size = UDim2.fromScale(0.49, 1)
	retryButton.BackgroundColor3 = Colors.ACCENT
	retryButton.AutoButtonColor = true
	retryButton.Font = Enum.Font.GothamBold
	retryButton.Text = UITheme.Localize("UI_BTN_RETRY_SESSION")
	retryButton.TextColor3 = Colors.INK
	retryButton.TextScaled = true
	retryButton.TextWrapped = true
	retryButton.ZIndex = 18
	UITheme.AddCorner(retryButton, 8)
	UITheme.AddMinTouchConstraint(retryButton, 90, 44)
	UITheme.AddTextLimit(retryButton, 11, 16)
	retryButton.Parent = actionsRow

	local nextScenarioButton = Instance.new("TextButton")
	nextScenarioButton.Name = "NextScenarioButton"
	nextScenarioButton.LayoutOrder = 2
	nextScenarioButton.Size = UDim2.fromScale(0.32, 1)
	nextScenarioButton.BackgroundColor3 = Colors.SUCCESS
	nextScenarioButton.AutoButtonColor = true
	nextScenarioButton.Font = Enum.Font.GothamBold
	nextScenarioButton.Text = UITheme.Localize("UI_BTN_NEXT_SCENARIO")
	nextScenarioButton.TextColor3 = Colors.INK
	nextScenarioButton.TextScaled = true
	nextScenarioButton.TextWrapped = true
	nextScenarioButton.Visible = false
	nextScenarioButton.ZIndex = 18
	UITheme.AddCorner(nextScenarioButton, 8)
	UITheme.AddMinTouchConstraint(nextScenarioButton, 90, 44)
	UITheme.AddTextLimit(nextScenarioButton, 10, 15)
	nextScenarioButton.Parent = actionsRow

	local mainMenuButton = Instance.new("TextButton")
	mainMenuButton.Name = "MainMenuButton"
	mainMenuButton.LayoutOrder = 3
	mainMenuButton.Size = UDim2.fromScale(0.49, 1)
	mainMenuButton.BackgroundColor3 = Colors.SURFACE_ALT
	mainMenuButton.AutoButtonColor = true
	mainMenuButton.Font = Enum.Font.GothamBold
	mainMenuButton.Text = UITheme.Localize("UI_BTN_MAIN_MENU")
	mainMenuButton.TextColor3 = Colors.INK
	mainMenuButton.TextScaled = true
	mainMenuButton.TextWrapped = true
	mainMenuButton.ZIndex = 18
	UITheme.AddCorner(mainMenuButton, 8)
	UITheme.AddStroke(mainMenuButton, Colors.BORDER, 1.5)
	UITheme.AddMinTouchConstraint(mainMenuButton, 90, 44)
	UITheme.AddTextLimit(mainMenuButton, 11, 16)
	mainMenuButton.Parent = actionsRow

	actionsRow.Parent = card
	card.Parent = backdrop
	backdrop.Parent = parentGui

	local function appendLogLine(text: string, color: Color3, bold: boolean?)
		local line = Instance.new("TextLabel")
		line.Name = "LogEntry"
		line.Size = UDim2.new(1, -6, 0, 20)
		line.AutomaticSize = Enum.AutomaticSize.Y
		line.BackgroundTransparency = 1
		line.Font = if bold == true then Enum.Font.GothamBold else Enum.Font.Gotham
		line.Text = text
		line.TextColor3 = color
		line.TextSize = 13
		line.TextWrapped = true
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.ZIndex = 18
		line.Parent = logScroll
	end

	local function clearLogRows()
		for _, child in logScroll:GetChildren() do
			if child:IsA("TextLabel") then
				child:Destroy()
			end
		end
	end

	local function show(payload: { [string]: any })
		clearLogRows()

		local passed = payload.passed == true
		local badgeColor = if passed then Colors.SUCCESS else Colors.DANGER
		local badgeText = if payload.instant_fail == true
			then UITheme.Localize("UI_STATUS_FAILED_EXAM")
			elseif passed then UITheme.Localize("UI_RESULT_PASSED_BADGE")
			else UITheme.Localize("UI_RESULT_FAILED_BADGE")

		statusBadge.Text = badgeText
		statusBadge.BackgroundColor3 = badgeColor
		cardStroke.Color = badgeColor

		local rawScore = if typeof(payload.final_score) == "number"
			then payload.final_score
			elseif typeof(payload.sop_score) == "number" then payload.sop_score
			else 0
		local roundedScore = math.clamp(math.floor(rawScore + 0.5), 0, 100)
		local grade = UITheme.ComputeGrade(roundedScore, passed)
		local gradeColor = if grade == "A" or grade == "B"
			then Colors.SUCCESS
			elseif grade == "C" then Colors.WARNING
			else Colors.DANGER

		scoreLabel.Text = `{UITheme.Localize("UI_HUD_SOP_SCORE")}: {roundedScore} / 100`
		gradeBadge.Text = `{UITheme.Localize("UI_RESULT_GRADE_LABEL")}: {grade}`
		gradeBadge.TextColor3 = gradeColor
		gradeStroke.Color = gradeColor

		if typeof(payload.fail_reason_key) == "string" and payload.fail_reason_key ~= "" then
			appendLogLine(UITheme.Localize(payload.fail_reason_key), Colors.DANGER, true)
		end

		local rawViolations = if typeof(payload.violation_log) == "table"
			then payload.violation_log :: { { severity: string?, penalty: number?, msg_key: string? } }
			elseif typeof(payload.violations) == "table" then payload.violations :: {
				{
					severity: string?,
					penalty: number?,
					msg_key: string?,
				}
			}
			else {}

		if #rawViolations == 0 then
			appendLogLine(UITheme.Localize("UI_RESULT_NO_VIOLATIONS"), Colors.SUCCESS, true)
		else
			for _, item in rawViolations do
				local sev = if typeof(item.severity) == "string" then item.severity else "MINOR"
				local penalty = if typeof(item.penalty) == "number" then math.floor(item.penalty + 0.5) else 0
				local msg = UITheme.Localize(item.msg_key)
				local lineColor = if sev == "FATAL" then Colors.DANGER else Colors.WARNING
				appendLogLine(`[{sev} -{penalty}] {msg}`, lineColor, false)
			end
		end

		if typeof(payload.failed_checks) == "table" then
			local failedChecks = payload.failed_checks :: { unknown }
			if #failedChecks > 0 then
				appendLogLine(UITheme.Localize("UI_RESULT_MISSING_CHECKS"), Colors.INK_MUTED, true)
				for _, failKey in failedChecks do
					if typeof(failKey) == "string" then
						appendLogLine(`• {UITheme.Localize(failKey)}`, Colors.WARNING, false)
					end
				end
			end
		end

		if typeof(payload.edu_summary_key) == "string" and payload.edu_summary_key ~= "" then
			appendLogLine(UITheme.Localize(payload.edu_summary_key), Colors.INK_MUTED, false)
		end

		disclaimerLabel.Text = UITheme.Localize(
			if typeof(payload.disclaimer_key) == "string" then payload.disclaimer_key else "UI_DISCLAIMER_NOT_CERT"
		)

		local nextId = if passed
				and typeof(payload.next_scenario_id) == "string"
				and payload.next_scenario_id ~= ""
			then payload.next_scenario_id
			else nil
		currentNextScenarioId = nextId
		local showNext = nextId ~= nil and callbacks.onNextScenario ~= nil
		nextScenarioButton.Visible = showNext
		retryButton.Size = UDim2.fromScale(if showNext then 0.32 else 0.49, 1)
		mainMenuButton.Size = UDim2.fromScale(if showNext then 0.32 else 0.49, 1)

		backdrop.Visible = true
	end

	local function hide()
		backdrop.Visible = false
	end

	local function isVisible(): boolean
		return backdrop.Visible
	end

	table.insert(
		connections,
		retryButton.Activated:Connect(function()
			callbacks.onClickSound()
			hide()
			callbacks.onRestart()
		end)
	)

	table.insert(
		connections,
		nextScenarioButton.Activated:Connect(function()
			callbacks.onClickSound()
			local nextId = currentNextScenarioId
			hide()
			if nextId ~= nil and callbacks.onNextScenario ~= nil then
				callbacks.onNextScenario(nextId)
			end
		end)
	)

	table.insert(
		connections,
		mainMenuButton.Activated:Connect(function()
			callbacks.onClickSound()
			hide()
			callbacks.onMainMenu()
		end)
	)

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

return table.freeze(ResultModal)
