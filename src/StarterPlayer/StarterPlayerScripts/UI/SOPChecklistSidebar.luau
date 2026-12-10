--!strict
--[[
	SOPChecklistSidebar (StarterPlayer/StarterPlayerScripts/UI/SOPChecklistSidebar.luau)
	Collapsible left-side SOP progress checklist anchored below TopBar (clear of thumbstick).
	Auto-collapses on narrow/mobile viewports (< 900 px width).
]]

local BenchClientTypes = require(script.Parent.BenchClientTypes)
local UITheme = require(script.Parent.UITheme)

export type ChecklistHandle = {
	ConfigureScenario: (scenarioType: string, assemblyChecks: { string }?) -> (),
	UpdateState: (benchView: BenchClientTypes.ClientBenchView?, verified: boolean) -> (),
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

local CHECK_KEY_MAP: { [string]: string } = {
	standoffs = "UI_CHK_STANDOFFS",
	mobo_mounted = "UI_CHK_MOBO",
	cpu_seated = "UI_CHK_CPU",
	cooler_plastic_removed = "UI_CHK_COOLER_PLASTIC",
	thermal_paste_applied = "UI_CHK_THERMAL_PASTE",
	cooler_mounted = "UI_CHK_COOLER",
	dual_channel_ram = "UI_CHK_DUAL_RAM",
	gpu_seated = "UI_CHK_GPU",
	storage_installed = "UI_CHK_STORAGE",
	psu_mounted = "UI_CHK_PSU",
	atx24_plugged = "UI_CHK_ATX24",
	eps8_plugged = "UI_CHK_EPS8",
	pcie_gpu_plugged = "UI_CHK_PCIE_GPU",
	fan_airflow = "UI_CHK_FAN_AIRFLOW",
	fan_hub_connected = "UI_CHK_FAN_HUB",
	front_panel_wired = "UI_CHK_FRONT_PANEL",
	display_cable_gpu = "UI_CHK_DISPLAY_GPU",
	post_boot_ok = "UI_CHK_POST_BOOT",
}

local DEFAULT_ITEMS: { ChecklistItemSpec } = {
	{ id = "power_safe", labelText = UITheme.Localize("UI_CHECKLIST_POWER_SAFE") },
	{ id = "Case", labelText = UITheme.Localize("UI_CHK_CASE") },
	{ id = "standoffs", labelText = UITheme.Localize("UI_CHK_STANDOFFS") },
	{ id = "mobo_mounted", labelText = UITheme.Localize("UI_CHK_MOBO") },
	{ id = "verified", labelText = UITheme.Localize("UI_CHECKLIST_VERIFY") },
}

local SOPChecklistSidebar = {}

local function isSlotInstalled(
	installedParts: { [string]: BenchClientTypes.ClientInstalledPartView }?,
	slotName: string
): boolean
	if installedParts == nil then
		return false
	end
	local entry = installedParts[slotName]
	return entry ~= nil and entry.installed ~= false
end

local function isPrefixInstalled(
	installedParts: { [string]: BenchClientTypes.ClientInstalledPartView }?,
	prefix: string
): boolean
	if installedParts == nil then
		return false
	end
	for slotName, entry in installedParts do
		if string.sub(slotName, 1, #prefix) == prefix and entry.installed ~= false then
			return true
		end
	end
	return false
end

local function evaluateChecklistItem(
	itemId: string,
	benchView: BenchClientTypes.ClientBenchView?,
	verified: boolean
): boolean
	if itemId == "verified" then
		return verified == true
	end
	if benchView == nil then
		return itemId == "power_safe"
	end

	local installed = benchView.installed_parts
	local cables = benchView.cables

	if itemId == "power_safe" then
		return benchView.psu_switch_on ~= true and benchView.ac_cord_plugged ~= true
	elseif itemId == "Case" then
		return isSlotInstalled(installed, "Case")
	elseif itemId == "standoffs" then
		return benchView.standoffs_installed == true
	elseif itemId == "mobo_mounted" then
		return isSlotInstalled(installed, "Motherboard")
	elseif itemId == "cpu_seated" then
		return isSlotInstalled(installed, "CPU")
	elseif itemId == "cooler_plastic_removed" then
		return benchView.cooler_plastic_removed == true
	elseif itemId == "thermal_paste_applied" then
		return benchView.paste_applied == true
	elseif itemId == "cooler_mounted" then
		return isSlotInstalled(installed, "Cooler")
	elseif itemId == "dual_channel_ram" then
		local a2b2 = isSlotInstalled(installed, "RAM_A2") and isSlotInstalled(installed, "RAM_B2")
		local a1b1 = isSlotInstalled(installed, "RAM_A1") and isSlotInstalled(installed, "RAM_B1")
		return a2b2 or a1b1
	elseif itemId == "gpu_seated" then
		return isSlotInstalled(installed, "GPU")
	elseif itemId == "storage_installed" then
		return isSlotInstalled(installed, "Storage")
	elseif itemId == "psu_mounted" then
		return isSlotInstalled(installed, "PSU")
	elseif itemId == "atx24_plugged" then
		return cables ~= nil and cables.atx24_plugged == true
	elseif itemId == "eps8_plugged" then
		return cables ~= nil and cables.eps8_plugged == true
	elseif itemId == "pcie_gpu_plugged" then
		return cables ~= nil and cables.pcie_power_plugged == true
	elseif itemId == "fan_airflow" then
		return isPrefixInstalled(installed, "Fan_")
	elseif itemId == "fan_hub_connected" then
		return cables ~= nil and cables.fan_hub_plugged == true
	elseif itemId == "front_panel_wired" then
		return cables ~= nil and cables.front_panel_plugged == true
	elseif itemId == "display_cable_gpu" then
		return benchView.display_cable_port == "GPU_HDMI" or benchView.display_cable_port == "GPU_DP"
	elseif itemId == "post_boot_ok" or itemId == "ts_stress" then
		return benchView.stress_test_passed == true
	elseif itemId == "ts_diag" then
		return benchView.has_diagnostic_check == true
	end

	return false
end

function SOPChecklistSidebar.Create(parentGui: ScreenGui, onClickSound: () -> ()): ChecklistHandle
	local connections: { RBXScriptConnection } = {}
	local userExplicitToggle = false
	local rootVisible = false
	local examMode = false
	local expanded = parentGui.AbsoluteSize.X >= MOBILE_BREAKPOINT_PX
	local activeItems: { ChecklistItemSpec } = DEFAULT_ITEMS
	local rowLabels: { [string]: TextLabel } = {}
	local latestBenchView: BenchClientTypes.ClientBenchView? = nil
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
	toggleButton.Text = `{UITheme.Localize("UI_CHECKLIST_TITLE")} (0/{#activeItems})`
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

	local function rebuildRows()
		for _, child in listScroll:GetChildren() do
			if child:IsA("TextLabel") and child ~= examBanner then
				child:Destroy()
			end
		end
		table.clear(rowLabels)

		for idx, item in activeItems do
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
	end

	rebuildRows()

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

	local function updateState(benchView: BenchClientTypes.ClientBenchView?, verified: boolean)
		latestBenchView = benchView
		latestVerified = verified

		local completedCount = 0
		local totalVisible = 0
		for _, item in activeItems do
			local row = rowLabels[item.id]
			if examMode and item.id == "power_safe" then
				if row ~= nil then
					row.Visible = false
				end
				continue
			end
			totalVisible += 1
			local done = evaluateChecklistItem(item.id, benchView, verified)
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

	local function configureScenario(scenarioType: string, assemblyChecks: { string }?)
		local nextItems: { ChecklistItemSpec } = {
			{ id = "power_safe", labelText = UITheme.Localize("UI_CHECKLIST_POWER_SAFE") },
		}

		if scenarioType == "TROUBLESHOOT" then
			table.insert(nextItems, { id = "ts_diag", labelText = UITheme.Localize("UI_CHK_TS_DIAG") })
			table.insert(nextItems, { id = "ts_stress", labelText = UITheme.Localize("UI_CHK_TS_STRESS") })
			table.insert(nextItems, { id = "verified", labelText = UITheme.Localize("UI_CHK_TS_VERIFY") })
		else
			local hasCaseCheck = false
			local checks = assemblyChecks or {}
			for _, checkId in checks do
				if checkId == "standoffs" and not hasCaseCheck then
					hasCaseCheck = true
					table.insert(nextItems, { id = "Case", labelText = UITheme.Localize("UI_CHK_CASE") })
				end
				local key = CHECK_KEY_MAP[checkId]
				if key ~= nil then
					table.insert(nextItems, { id = checkId, labelText = UITheme.Localize(key) })
				end
			end
			table.insert(nextItems, { id = "verified", labelText = UITheme.Localize("UI_CHECKLIST_VERIFY") })
		end

		activeItems = nextItems
		rebuildRows()
		updateState(latestBenchView, latestVerified)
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
		ConfigureScenario = configureScenario,
		UpdateState = updateState,
		SetExamMode = setExamMode,
		SetVisible = setVisible,
		Destroy = destroy,
	}
end

return table.freeze(SOPChecklistSidebar)
