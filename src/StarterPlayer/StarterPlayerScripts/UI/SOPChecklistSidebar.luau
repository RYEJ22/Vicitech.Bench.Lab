--!strict
--[[
	SOPChecklistSidebar (StarterPlayer/StarterPlayerScripts/UI/SOPChecklistSidebar.luau)
	Collapsible left-side SOP progress checklist anchored below TopBar (clear of thumbstick).
	Auto-collapses on narrow/mobile viewports (< 900 px width).
]]

local UITheme = require(script.Parent.UITheme)

export type ChecklistHandle = {
	UpdateState: (benchView: { [string]: any }?, verified: boolean) -> (),
	SetExamMode: (isExam: boolean) -> (),
	SetVisible: (visible: boolean) -> (),
	Destroy: () -> (),
}

type ChecklistItemSpec = {
	id: string,
	labelText: string,
}

local MOBILE_BREAKPOINT_PX = 900
local Colors = UITheme.Colors

local CHECKLIST_ITEMS: { ChecklistItemSpec } = {
	{ id = "power_safe", labelText = UITheme.Localize("UI_CHECKLIST_POWER_SAFE") },
	{ id = "Case", labelText = "Casing terpasang" },
	{ id = "Motherboard", labelText = "Motherboard terpasang" },
	{ id = "CPU", labelText = "CPU terpasang" },
	{ id = "Cooler", labelText = "Cooler terpasang" },
	{ id = "RAM", labelText = "RAM terpasang" },
	{ id = "GPU", labelText = "GPU terpasang" },
	{ id = "Storage", labelText = "Storage terpasang" },
	{ id = "PSU", labelText = "PSU terpasang" },
	{ id = "verified", labelText = UITheme.Localize("UI_CHECKLIST_VERIFY") },
}

local SOPChecklistSidebar = {}

local function isSlotInstalled(installedParts: { [string]: { installed: boolean? } }?, slotName: string): boolean
	if installedParts == nil then
		return false
	end
	local entry = installedParts[slotName]
	return entry ~= nil and entry.installed ~= false
end

function SOPChecklistSidebar.Create(parentGui: ScreenGui, onClickSound: () -> ()): ChecklistHandle
	local connections: { RBXScriptConnection } = {}
	local userExplicitToggle = false
	local rootVisible = false
	local examMode = false
	local expanded = parentGui.AbsoluteSize.X >= MOBILE_BREAKPOINT_PX
	local rowLabels: { [string]: TextLabel } = {}
	local latestBenchView: { [string]: any }? = nil
	local latestVerified = false

	local toggleButton = Instance.new("TextButton")
	toggleButton.Name = "ChecklistToggleButton"
	toggleButton.AnchorPoint = Vector2.new(0, 0)
	toggleButton.Position = UDim2.fromScale(0.015, 0.115)
	toggleButton.Size = UDim2.fromScale(0.18, 0.068)
	toggleButton.BackgroundColor3 = Colors.SURFACE
	toggleButton.BackgroundTransparency = 0.06
	toggleButton.AutoButtonColor = true
	toggleButton.Font = Enum.Font.GothamBold
	toggleButton.Text = `{UITheme.Localize("UI_CHECKLIST_TITLE")} (0/{#CHECKLIST_ITEMS})`
	toggleButton.TextColor3 = Colors.INK
	toggleButton.TextScaled = true
	toggleButton.ZIndex = 4
	toggleButton.Visible = false
	UITheme.AddCorner(toggleButton, 8)
	UITheme.AddStroke(toggleButton, Colors.ACCENT, 1.5)
	UITheme.AddMinTouchConstraint(toggleButton, 130, 44, 210, 52)
	UITheme.AddPadding(toggleButton, 8, 8, 4, 4)
	UITheme.AddTextLimit(toggleButton, 10, 14)

	local panel = Instance.new("Frame")
	panel.Name = "SOPChecklistPanel"
	panel.AnchorPoint = Vector2.new(0, 0)
	panel.Position = UDim2.fromScale(0.015, 0.115)
	panel.Size = UDim2.fromScale(0.24, 0.50)
	panel.BackgroundColor3 = Colors.SURFACE
	panel.BackgroundTransparency = 0.06
	panel.ZIndex = 4
	panel.Visible = false
	UITheme.AddCorner(panel, 8)
	UITheme.AddStroke(panel, Colors.BORDER, 1.5)
	UITheme.AddMinTouchConstraint(panel, 185, 220, 280, 380)
	UITheme.AddPadding(panel, 8, 8, 8, 8)

	local header = Instance.new("Frame")
	header.Name = "ChecklistHeader"
	header.Size = UDim2.fromScale(1, 0.14)
	header.BackgroundTransparency = 1
	header.ZIndex = 5

	local headerTitle = Instance.new("TextLabel")
	headerTitle.Name = "ChecklistTitle"
	headerTitle.Size = UDim2.fromScale(0.72, 1)
	headerTitle.BackgroundTransparency = 1
	headerTitle.Font = Enum.Font.GothamBold
	headerTitle.Text = UITheme.Localize("UI_CHECKLIST_TITLE")
	headerTitle.TextColor3 = Colors.ACCENT
	headerTitle.TextScaled = true
	headerTitle.TextXAlignment = Enum.TextXAlignment.Left
	headerTitle.ZIndex = 5
	UITheme.AddTextLimit(headerTitle, 11, 15)
	headerTitle.Parent = header

	local minimizeButton = Instance.new("TextButton")
	minimizeButton.Name = "ChecklistMinimizeButton"
	minimizeButton.AnchorPoint = Vector2.new(1, 0.5)
	minimizeButton.Position = UDim2.fromScale(1, 0.5)
	minimizeButton.Size = UDim2.fromScale(0.25, 1)
	minimizeButton.BackgroundColor3 = Colors.SURFACE_ALT
	minimizeButton.AutoButtonColor = true
	minimizeButton.Font = Enum.Font.GothamBold
	minimizeButton.Text = "-"
	minimizeButton.TextColor3 = Colors.INK
	minimizeButton.TextScaled = true
	minimizeButton.ZIndex = 5
	UITheme.AddCorner(minimizeButton, 6)
	UITheme.AddStroke(minimizeButton, Colors.BORDER, 1)
	UITheme.AddMinTouchConstraint(minimizeButton, 44, 44)
	UITheme.AddTextLimit(minimizeButton, 12, 16)
	minimizeButton.Parent = header

	header.Parent = panel

	local listScroll = Instance.new("ScrollingFrame")
	listScroll.Name = "ChecklistScroll"
	listScroll.Position = UDim2.fromScale(0, 0.16)
	listScroll.Size = UDim2.fromScale(1, 0.84)
	listScroll.BackgroundTransparency = 1
	listScroll.BorderSizePixel = 0
	listScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listScroll.CanvasSize = UDim2.fromOffset(0, 0)
	listScroll.ScrollBarThickness = 4
	listScroll.ScrollBarImageColor3 = Colors.ACCENT
	listScroll.ZIndex = 5

	local listLayout = Instance.new("UIListLayout")
	listLayout.FillDirection = Enum.FillDirection.Vertical
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Padding = UDim.new(0, 4)
	listLayout.Parent = listScroll

	local examBanner = Instance.new("TextLabel")
	examBanner.Name = "ExamNoHintsBanner"
	examBanner.LayoutOrder = 0
	examBanner.Size = UDim2.new(1, -6, 0, 28)
	examBanner.AutomaticSize = Enum.AutomaticSize.Y
	examBanner.BackgroundTransparency = 1
	examBanner.Font = Enum.Font.GothamBold
	examBanner.Text = UITheme.Localize("UI_CHECKLIST_EXAM_NO_HINTS")
	examBanner.TextColor3 = Colors.WARNING
	examBanner.TextSize = 11
	examBanner.TextWrapped = true
	examBanner.TextXAlignment = Enum.TextXAlignment.Left
	examBanner.Visible = false
	examBanner.ZIndex = 5
	examBanner.Parent = listScroll

	for idx, item in CHECKLIST_ITEMS do
		local row = Instance.new("TextLabel")
		row.Name = `ChecklistRow_{idx}_{item.id}`
		row.LayoutOrder = idx
		row.Size = UDim2.new(1, -6, 0, 22)
		row.AutomaticSize = Enum.AutomaticSize.Y
		row.BackgroundTransparency = 1
		row.Font = Enum.Font.GothamMedium
		row.Text = `[ ] {item.labelText}`
		row.TextColor3 = Colors.INK_MUTED
		row.TextSize = 12
		row.TextWrapped = true
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.ZIndex = 5
		row.Parent = listScroll
		rowLabels[item.id] = row
	end

	listScroll.Parent = panel
	toggleButton.Parent = parentGui
	panel.Parent = parentGui

	local function syncPanelsVisibility()
		if not rootVisible then
			panel.Visible = false
			toggleButton.Visible = false
			return
		end
		panel.Visible = expanded
		toggleButton.Visible = not expanded
	end

	local function updateResponsiveMode()
		if userExplicitToggle then
			return
		end
		expanded = parentGui.AbsoluteSize.X >= MOBILE_BREAKPOINT_PX
		syncPanelsVisibility()
	end

	table.insert(connections, parentGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateResponsiveMode))

	table.insert(
		connections,
		toggleButton.Activated:Connect(function()
			onClickSound()
			userExplicitToggle = true
			expanded = true
			syncPanelsVisibility()
		end)
	)

	table.insert(
		connections,
		minimizeButton.Activated:Connect(function()
			onClickSound()
			userExplicitToggle = true
			expanded = false
			syncPanelsVisibility()
		end)
	)

	local function updateState(benchView: { [string]: any }?, verified: boolean)
		latestBenchView = benchView
		latestVerified = verified
		local installed = if benchView ~= nil
			then benchView.installed_parts :: { [string]: { installed: boolean? } }?
			else nil
		local psuOff = if benchView ~= nil then benchView.psu_switch_on ~= true else true
		local acUnplugged = if benchView ~= nil then benchView.ac_cord_plugged ~= true else true

		local statusMap: { [string]: boolean } = {
			power_safe = psuOff and acUnplugged,
			Case = isSlotInstalled(installed, "Case"),
			Motherboard = isSlotInstalled(installed, "Motherboard"),
			CPU = isSlotInstalled(installed, "CPU"),
			Cooler = isSlotInstalled(installed, "Cooler"),
			RAM = isSlotInstalled(installed, "RAM_A2") or isSlotInstalled(installed, "RAM_B2") or isSlotInstalled(
				installed,
				"RAM_A1"
			) or isSlotInstalled(installed, "RAM_B1"),
			GPU = isSlotInstalled(installed, "GPU"),
			Storage = isSlotInstalled(installed, "Storage"),
			PSU = isSlotInstalled(installed, "PSU"),
			verified = verified == true,
		}

		local completedCount = 0
		local totalVisible = 0
		for _, item in CHECKLIST_ITEMS do
			local row = rowLabels[item.id]
			if examMode and item.id == "power_safe" then
				if row ~= nil then
					row.Visible = false
				end
				continue
			end
			totalVisible += 1
			local done = statusMap[item.id] == true
			if done then
				completedCount += 1
			end
			if row ~= nil then
				row.Visible = true
				row.Text = if done then `[✓] {item.labelText}` else `[ ] {item.labelText}`
				row.TextColor3 = if done then Colors.SUCCESS else Colors.INK_MUTED
			end
		end

		toggleButton.Text = `{UITheme.Localize("UI_CHECKLIST_TITLE")} ({completedCount}/{totalVisible})`
	end

	local function setExamMode(isExam: boolean)
		examMode = isExam
		examBanner.Visible = isExam
		updateState(latestBenchView, latestVerified)
	end

	local function setVisible(visible: boolean)
		rootVisible = visible
		if visible and not userExplicitToggle then
			expanded = parentGui.AbsoluteSize.X >= MOBILE_BREAKPOINT_PX
		end
		syncPanelsVisibility()
	end

	local function destroy()
		for _, conn in connections do
			conn:Disconnect()
		end
		table.clear(connections)
		if toggleButton.Parent ~= nil then
			toggleButton:Destroy()
		end
		if panel.Parent ~= nil then
			panel:Destroy()
		end
	end

	return {
		UpdateState = updateState,
		SetExamMode = setExamMode,
		SetVisible = setVisible,
		Destroy = destroy,
	}
end

return table.freeze(SOPChecklistSidebar)
