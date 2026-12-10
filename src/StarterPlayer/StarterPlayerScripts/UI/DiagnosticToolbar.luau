--!strict
--[[
	DiagnosticToolbar (StarterPlayer/StarterPlayerScripts/UI/DiagnosticToolbar.luau)
	HUD toolbar for selecting Visual Inspect, POST Card, and Multimeter (with PSU rail selector)
	plus an industrial monitor readout card displaying localized server diagnostic results.
]]

local Players = game:GetService("Players")

local BenchClientTypes = require(script.Parent.BenchClientTypes)
local UITheme = require(script.Parent.UITheme)

export type DiagnosticCallbacks = {
	onProbe: (tool: string, targetSlot: string, railKey: string?) -> (),
	onShowHint: (message: string, color: Color3) -> (),
	onClickSound: () -> (),
}

export type DiagnosticToolbarHandle = {
	SetVisible: (visible: boolean) -> (),
	ShowResult: (payload: BenchClientTypes.ClientDiagnosticPayload) -> (),
	ClearTool: () -> (),
	Destroy: () -> (),
}

local ATTR_DIAG_TOOL = "SelectedDiagnosticTool"
local ATTR_DIAG_RAIL = "SelectedMultimeterRail"
local ATTR_SELECTED_PART = "SelectedBenchPartId"
local ATTR_REMOVE_MODE = "RemoveModeActive"

local Colors = UITheme.Colors

local DiagnosticToolbar = {}

function DiagnosticToolbar.Create(parentFrame: Frame, callbacks: DiagnosticCallbacks): DiagnosticToolbarHandle
	local localPlayer = Players.LocalPlayer
	local connections: { RBXScriptConnection } = {}
	local rootVisible = true

	-- 1. Diagnostic Tool Selector Bar
	local toolbarFrame = Instance.new("Frame")
	toolbarFrame.Name = "DiagnosticToolbar"
	toolbarFrame.AnchorPoint = Vector2.new(0.5, 0)
	toolbarFrame.Position = UDim2.fromScale(0.5, 0.112)
	toolbarFrame.Size = UDim2.fromScale(0.46, 0.072)
	toolbarFrame.BackgroundColor3 = Colors.SURFACE
	toolbarFrame.BackgroundTransparency = 0.06
	toolbarFrame.ZIndex = 5
	UITheme.AddCorner(toolbarFrame, 8)
	UITheme.AddStroke(toolbarFrame, Colors.BORDER, 1.5)
	UITheme.AddMinTouchConstraint(toolbarFrame, 260, 44, 520, 56)
	UITheme.AddPadding(toolbarFrame, 6, 6, 4, 4)

	local barLayout = Instance.new("UIListLayout")
	barLayout.FillDirection = Enum.FillDirection.Horizontal
	barLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	barLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	barLayout.Padding = UDim.new(0.02, 0)
	barLayout.Parent = toolbarFrame

	local function makeToolBtn(name: string, textKey: string): (TextButton, UIStroke)
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Size = UDim2.fromScale(0.32, 0.94)
		btn.BackgroundColor3 = Colors.SURFACE_ALT
		btn.AutoButtonColor = true
		btn.Font = Enum.Font.GothamBold
		btn.Text = UITheme.Localize(textKey)
		btn.TextColor3 = Colors.INK
		btn.TextScaled = true
		btn.TextWrapped = true
		btn.ZIndex = 6
		UITheme.AddCorner(btn, 6)
		local stroke = UITheme.AddStroke(btn, Colors.BORDER, 1.5)
		UITheme.AddMinTouchConstraint(btn, 44, 44)
		UITheme.AddPadding(btn, 4, 4, 2, 2)
		UITheme.AddTextLimit(btn, 9, 13)
		btn.Parent = toolbarFrame
		return btn, stroke
	end

	local visualBtn, visualStroke = makeToolBtn("VisualInspectButton", "DIAG_TOOL_VISUAL")
	local postBtn, postStroke = makeToolBtn("PostCardButton", "DIAG_TOOL_POST")
	local multimeterBtn, multimeterStroke = makeToolBtn("MultimeterButton", "DIAG_TOOL_MULTIMETER")

	-- 2. Multimeter Rail Sub-Bar
	local railBar = Instance.new("Frame")
	railBar.Name = "MultimeterRailBar"
	railBar.AnchorPoint = Vector2.new(0.5, 0)
	railBar.Position = UDim2.fromScale(0.5, 0.192)
	railBar.Size = UDim2.fromScale(0.44, 0.064)
	railBar.BackgroundColor3 = Colors.SURFACE
	railBar.BackgroundTransparency = 0.06
	railBar.Visible = false
	railBar.ZIndex = 5
	UITheme.AddCorner(railBar, 8)
	UITheme.AddStroke(railBar, Colors.ACCENT, 1.5)
	UITheme.AddMinTouchConstraint(railBar, 240, 44, 480, 52)
	UITheme.AddPadding(railBar, 6, 6, 4, 4)

	local railLayout = Instance.new("UIListLayout")
	railLayout.FillDirection = Enum.FillDirection.Horizontal
	railLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	railLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	railLayout.Padding = UDim.new(0.02, 0)
	railLayout.Parent = railBar

	local railButtons: { [string]: { button: TextButton, stroke: UIStroke, slot: string } } = {}
	local railDefs = {
		{ id = "ATX_24pin", key = "DIAG_RAIL_24PIN", slot = "PSU" },
		{ id = "EPS_8pin", key = "DIAG_RAIL_CPU8", slot = "CPU" },
		{ id = "GPU_PCIe_8pin", key = "DIAG_RAIL_GPU8", slot = "GPU" },
	}

	for _, def in railDefs do
		local rBtn = Instance.new("TextButton")
		rBtn.Name = `RailButton_{def.id}`
		rBtn.Size = UDim2.fromScale(0.32, 0.94)
		rBtn.BackgroundColor3 = Colors.SURFACE_ALT
		rBtn.AutoButtonColor = true
		rBtn.Font = Enum.Font.GothamBold
		rBtn.Text = UITheme.Localize(def.key)
		rBtn.TextColor3 = Colors.INK
		rBtn.TextScaled = true
		rBtn.TextWrapped = true
		rBtn.ZIndex = 6
		UITheme.AddCorner(rBtn, 6)
		local rStroke = UITheme.AddStroke(rBtn, Colors.BORDER, 1.2)
		UITheme.AddMinTouchConstraint(rBtn, 44, 44)
		UITheme.AddPadding(rBtn, 4, 4, 2, 2)
		UITheme.AddTextLimit(rBtn, 9, 12)
		rBtn.Parent = railBar

		railButtons[def.id] = { button = rBtn, stroke = rStroke, slot = def.slot }

		table.insert(
			connections,
			rBtn.Activated:Connect(function()
				callbacks.onClickSound()
				localPlayer:SetAttribute(ATTR_DIAG_RAIL, def.id)
				localPlayer:SetAttribute(ATTR_DIAG_TOOL, "MULTIMETER")
				callbacks.onProbe("MULTIMETER", def.slot, def.id)
			end)
		)
	end

	-- 3. Diagnostic Monitor Readout Card (Plain Frame, zero nested CanvasGroup)
	local readoutCard = Instance.new("Frame")
	readoutCard.Name = "DiagnosticReadoutCard"
	readoutCard.AnchorPoint = Vector2.new(0.5, 0)
	readoutCard.Position = UDim2.fromScale(0.5, 0.264)
	readoutCard.Size = UDim2.fromScale(0.46, 0.25)
	readoutCard.BackgroundColor3 = Colors.SURFACE
	readoutCard.BackgroundTransparency = 0.04
	readoutCard.Active = true
	readoutCard.Visible = false
	readoutCard.ZIndex = 7
	UITheme.AddCorner(readoutCard, 8)
	local readoutStroke = UITheme.AddStroke(readoutCard, Colors.SUCCESS, 2)
	UITheme.AddMinTouchConstraint(readoutCard, 260, 130, 520, 220)
	UITheme.AddPadding(readoutCard, 12, 12, 8, 8)

	local readoutHeader = Instance.new("Frame")
	readoutHeader.Name = "ReadoutHeader"
	readoutHeader.Size = UDim2.fromScale(1, 0.24)
	readoutHeader.BackgroundTransparency = 1
	readoutHeader.ZIndex = 8

	local readoutTitle = Instance.new("TextLabel")
	readoutTitle.Name = "ReadoutTitle"
	readoutTitle.Size = UDim2.fromScale(0.82, 1)
	readoutTitle.BackgroundTransparency = 1
	readoutTitle.Font = Enum.Font.GothamBold
	readoutTitle.Text = UITheme.Localize("DIAG_TOOL_VISUAL")
	readoutTitle.TextColor3 = Colors.ACCENT
	readoutTitle.TextScaled = true
	readoutTitle.TextXAlignment = Enum.TextXAlignment.Left
	readoutTitle.ZIndex = 8
	UITheme.AddTextLimit(readoutTitle, 11, 16)
	readoutTitle.Parent = readoutHeader

	local closeReadoutBtn = Instance.new("TextButton")
	closeReadoutBtn.Name = "CloseReadoutButton"
	closeReadoutBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeReadoutBtn.Position = UDim2.fromScale(1, 0.5)
	closeReadoutBtn.Size = UDim2.fromScale(0.16, 1)
	closeReadoutBtn.BackgroundColor3 = Colors.SURFACE_ALT
	closeReadoutBtn.AutoButtonColor = true
	closeReadoutBtn.Font = Enum.Font.GothamBold
	closeReadoutBtn.Text = "X"
	closeReadoutBtn.TextColor3 = Colors.INK
	closeReadoutBtn.TextScaled = true
	closeReadoutBtn.ZIndex = 8
	UITheme.AddCorner(closeReadoutBtn, 6)
	UITheme.AddStroke(closeReadoutBtn, Colors.BORDER, 1)
	UITheme.AddMinTouchConstraint(closeReadoutBtn, 44, 44)
	UITheme.AddTextLimit(closeReadoutBtn, 11, 14)
	closeReadoutBtn.Parent = readoutHeader

	readoutHeader.Parent = readoutCard

	local primaryValueLabel = Instance.new("TextLabel")
	primaryValueLabel.Name = "PrimaryReadingLabel"
	primaryValueLabel.Position = UDim2.fromScale(0, 0.26)
	primaryValueLabel.Size = UDim2.fromScale(1, 0.24)
	primaryValueLabel.BackgroundColor3 = Colors.SURFACE_ALT
	primaryValueLabel.Font = Enum.Font.Code
	primaryValueLabel.Text = ""
	primaryValueLabel.TextColor3 = Colors.SUCCESS
	primaryValueLabel.TextScaled = true
	primaryValueLabel.ZIndex = 8
	UITheme.AddCorner(primaryValueLabel, 6)
	UITheme.AddPadding(primaryValueLabel, 8, 8, 2, 2)
	UITheme.AddTextLimit(primaryValueLabel, 13, 22)
	primaryValueLabel.Parent = readoutCard

	local detailBodyLabel = Instance.new("TextLabel")
	detailBodyLabel.Name = "DetailBodyLabel"
	detailBodyLabel.Position = UDim2.fromScale(0, 0.53)
	detailBodyLabel.Size = UDim2.fromScale(1, 0.47)
	detailBodyLabel.BackgroundTransparency = 1
	detailBodyLabel.Font = Enum.Font.GothamMedium
	detailBodyLabel.Text = ""
	detailBodyLabel.TextColor3 = Colors.INK
	detailBodyLabel.TextScaled = true
	detailBodyLabel.TextWrapped = true
	detailBodyLabel.TextXAlignment = Enum.TextXAlignment.Left
	detailBodyLabel.TextYAlignment = Enum.TextYAlignment.Top
	detailBodyLabel.ZIndex = 8
	UITheme.AddTextLimit(detailBodyLabel, 10, 14)
	detailBodyLabel.Parent = readoutCard

	toolbarFrame.Parent = parentFrame
	railBar.Parent = parentFrame
	readoutCard.Parent = parentFrame

	local function syncToolVisuals()
		local rawTool = localPlayer:GetAttribute(ATTR_DIAG_TOOL)
		local activeTool = if typeof(rawTool) == "string" then rawTool else ""
		local rawRail = localPlayer:GetAttribute(ATTR_DIAG_RAIL)
		local activeRail = if typeof(rawRail) == "string" and rawRail ~= "" then rawRail else "ATX_24pin"

		local isVisual = activeTool == "VISUAL_INSPECT"
		local isPost = activeTool == "POST_CARD"
		local isMM = activeTool == "MULTIMETER"

		visualBtn.BackgroundColor3 = if isVisual then Colors.ACCENT else Colors.SURFACE_ALT
		visualStroke.Color = if isVisual then Colors.ACCENT else Colors.BORDER
		postBtn.BackgroundColor3 = if isPost then Colors.ACCENT else Colors.SURFACE_ALT
		postStroke.Color = if isPost then Colors.ACCENT else Colors.BORDER
		multimeterBtn.BackgroundColor3 = if isMM then Colors.ACCENT else Colors.SURFACE_ALT
		multimeterStroke.Color = if isMM then Colors.ACCENT else Colors.BORDER

		railBar.Visible = rootVisible and isMM
		for railId, entry in railButtons do
			local selected = activeRail == railId
			entry.button.BackgroundColor3 = if selected then Colors.ACCENT else Colors.SURFACE_ALT
			entry.stroke.Color = if selected then Colors.ACCENT else Colors.BORDER
		end
	end

	table.insert(connections, localPlayer:GetAttributeChangedSignal(ATTR_DIAG_TOOL):Connect(syncToolVisuals))
	table.insert(connections, localPlayer:GetAttributeChangedSignal(ATTR_DIAG_RAIL):Connect(syncToolVisuals))

	table.insert(
		connections,
		visualBtn.Activated:Connect(function()
			callbacks.onClickSound()
			local current = localPlayer:GetAttribute(ATTR_DIAG_TOOL)
			if current == "VISUAL_INSPECT" then
				localPlayer:SetAttribute(ATTR_DIAG_TOOL, "")
				return
			end
			localPlayer:SetAttribute(ATTR_SELECTED_PART, "")
			localPlayer:SetAttribute(ATTR_REMOVE_MODE, false)
			localPlayer:SetAttribute(ATTR_DIAG_TOOL, "VISUAL_INSPECT")
			callbacks.onShowHint(UITheme.Localize("DIAG_HINT_TAP_VISUAL"), Colors.ACCENT)
		end)
	)

	table.insert(
		connections,
		postBtn.Activated:Connect(function()
			callbacks.onClickSound()
			localPlayer:SetAttribute(ATTR_SELECTED_PART, "")
			localPlayer:SetAttribute(ATTR_REMOVE_MODE, false)
			localPlayer:SetAttribute(ATTR_DIAG_TOOL, "POST_CARD")
			callbacks.onProbe("POST_CARD", "Motherboard", nil)
		end)
	)

	table.insert(
		connections,
		multimeterBtn.Activated:Connect(function()
			callbacks.onClickSound()
			local current = localPlayer:GetAttribute(ATTR_DIAG_TOOL)
			if current == "MULTIMETER" then
				localPlayer:SetAttribute(ATTR_DIAG_TOOL, "")
				return
			end
			localPlayer:SetAttribute(ATTR_SELECTED_PART, "")
			localPlayer:SetAttribute(ATTR_REMOVE_MODE, false)
			local rawRail = localPlayer:GetAttribute(ATTR_DIAG_RAIL)
			if typeof(rawRail) ~= "string" or rawRail == "" then
				localPlayer:SetAttribute(ATTR_DIAG_RAIL, "ATX_24pin")
			end
			localPlayer:SetAttribute(ATTR_DIAG_TOOL, "MULTIMETER")
			callbacks.onShowHint(UITheme.Localize("DIAG_HINT_TAP_MULTIMETER"), Colors.ACCENT)
		end)
	)

	table.insert(
		connections,
		closeReadoutBtn.Activated:Connect(function()
			callbacks.onClickSound()
			readoutCard.Visible = false
		end)
	)

	local function showResult(payload: BenchClientTypes.ClientDiagnosticPayload)
		local tool = payload.tool
		if tool == "VISUAL_INSPECT" and payload.visual_clue ~= nil then
			local clue = payload.visual_clue
			local fault = clue.fault_detected == true
			local accent = if fault then Colors.WARNING else Colors.SUCCESS
			readoutTitle.Text = `{UITheme.Localize("DIAG_TOOL_VISUAL")} — {clue.slot}`
			readoutStroke.Color = accent
			primaryValueLabel.Text = if fault
				then UITheme.Localize("DIAG_VISUAL_BADGE_FAULT")
				else UITheme.Localize("DIAG_VISUAL_BADGE_NORMAL")
			primaryValueLabel.TextColor3 = accent
			detailBodyLabel.Text = UITheme.Localize(clue.clue_key)
			readoutCard.Visible = true
		elseif tool == "POST_CARD" and payload.post_report ~= nil then
			local rep = payload.post_report
			local code = rep.display_code
			local isOk = rep.powered == true and code == "A0"
			local accent = if isOk then Colors.SUCCESS elseif rep.powered == true then Colors.WARNING else Colors.DANGER
			readoutTitle.Text = UITheme.Localize("DIAG_TOOL_POST")
			readoutStroke.Color = accent
			primaryValueLabel.Text = `POST LED: [ {code} ]`
			primaryValueLabel.TextColor3 = accent
			detailBodyLabel.Text = `{UITheme.Localize(rep.beep_key)}\n{UITheme.Localize(rep.meaning_key)}`
			readoutCard.Visible = true
		elseif tool == "MULTIMETER" and payload.multimeter_report ~= nil then
			local mm = payload.multimeter_report
			local powered = mm.powered == true
			local isFault = powered and mm.status_key == "DIAG_MM_ZERO_FAULT"
			local accent = if isFault then Colors.DANGER elseif powered then Colors.SUCCESS else Colors.INK_MUTED
			readoutTitle.Text = UITheme.Localize("DIAG_TOOL_MULTIMETER")
			readoutStroke.Color = accent

			local readingParts: { string } = {}
			for _, entry in mm.entries do
				table.insert(readingParts, `{entry.label}: {entry.formatted}`)
			end
			primaryValueLabel.Text = if #readingParts > 0 then table.concat(readingParts, "  |  ") else "0.00 V"
			primaryValueLabel.TextColor3 = accent
			detailBodyLabel.Text = UITheme.Localize(mm.status_key)
			readoutCard.Visible = true
		elseif tool == "STRESS_TEST" then
			readoutTitle.Text = UITheme.Localize("DIAG_TOOL_STRESS")
			local stress = payload.stress_test
			if stress == nil then
				readoutStroke.Color = Colors.INK_MUTED
				primaryValueLabel.Text = UITheme.Localize("DIAG_STRESS_NO_DISPLAY")
				primaryValueLabel.TextColor3 = Colors.INK_MUTED
				detailBodyLabel.Text = UITheme.Localize("DIAG_STRESS_UNPOWERED")
			else
				local dispOk = stress.display_out == true
				local cpuT = math.floor((stress.cpu_temp_load or 0) + 0.5)
				local gpuT = math.floor((stress.gpu_temp_load or 0) + 0.5)
				local watt = math.floor((stress.system_watt or 0) + 0.5)
				local healthy = dispOk and cpuT <= 80 and gpuT <= 80
				local accent = if healthy then Colors.SUCCESS else Colors.WARNING
				readoutStroke.Color = accent
				primaryValueLabel.Text = `CPU {cpuT}C  |  GPU {gpuT}C  |  {watt}W`
				primaryValueLabel.TextColor3 = accent
				local dispText = if dispOk
					then UITheme.Localize("DIAG_STRESS_DISPLAY_OK")
					else UITheme.Localize("DIAG_STRESS_NO_DISPLAY")
				local summaryText = if healthy
					then UITheme.Localize("DIAG_STRESS_SUMMARY_OK")
					else UITheme.Localize("DIAG_STRESS_SUMMARY_WARN")
				detailBodyLabel.Text = `{dispText}\n{summaryText}`
			end
			readoutCard.Visible = true
		end
	end

	local function clearTool()
		localPlayer:SetAttribute(ATTR_DIAG_TOOL, "")
		readoutCard.Visible = false
		syncToolVisuals()
	end

	local function setVisible(visible: boolean)
		rootVisible = visible
		toolbarFrame.Visible = visible
		if not visible then
			railBar.Visible = false
			readoutCard.Visible = false
		else
			syncToolVisuals()
		end
	end

	local function destroy()
		for _, conn in connections do
			conn:Disconnect()
		end
		table.clear(connections)
		if toolbarFrame.Parent ~= nil then
			toolbarFrame:Destroy()
		end
		if railBar.Parent ~= nil then
			railBar:Destroy()
		end
		if readoutCard.Parent ~= nil then
			readoutCard:Destroy()
		end
	end

	syncToolVisuals()

	return {
		SetVisible = setVisible,
		ShowResult = showResult,
		ClearTool = clearTool,
		Destroy = destroy,
	}
end

return table.freeze(DiagnosticToolbar)
