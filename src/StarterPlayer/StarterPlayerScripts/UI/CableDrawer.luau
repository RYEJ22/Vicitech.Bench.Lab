--!strict
--[[
	CableDrawer (StarterPlayer/StarterPlayerScripts/UI/CableDrawer.luau)
	Collapsible drawer exposing all internal power/case cable and display port actions
	for FREE_04..FREE_20 while keeping mobile (720p) HUD uncluttered.
]]

local BenchClientTypes = require(script.Parent.BenchClientTypes)
local UITheme = require(script.Parent.UITheme)

export type CableDrawerCallbacks = {
	onAction: (actionId: string, targetSlot: string?, extraParam: string?) -> (),
	onClickSound: () -> (),
}

export type CableDrawerHandle = {
	Toggle: () -> boolean,
	SetOpen: (open: boolean) -> (),
	IsOpen: () -> boolean,
	UpdateState: (benchView: BenchClientTypes.ClientBenchView?) -> (),
	Destroy: () -> (),
}

type CableActionRow = {
	cableId: string,
	labelKey: string,
	plugAction: string,
	unplugAction: string?,
	slot: string,
	extraParam: string?,
	plugKey: string,
	plugBtn: TextButton,
	unplugBtn: TextButton?,
	statusStroke: UIStroke,
}

local Colors = UITheme.Colors

local CableDrawer = {}

function CableDrawer.Create(parentFrame: Frame, callbacks: CableDrawerCallbacks): CableDrawerHandle
	local connections: { RBXScriptConnection } = {}
	local rows: { CableActionRow } = {}
	local isOpen = false

	local drawerFrame = Instance.new("Frame")
	drawerFrame.Name = "CableDrawer"
	drawerFrame.AnchorPoint = Vector2.new(1, 0.5)
	drawerFrame.Position = UDim2.fromScale(0.725, 0.45)
	drawerFrame.Size = UDim2.fromScale(0.32, 0.48)
	drawerFrame.BackgroundColor3 = Colors.SURFACE
	drawerFrame.BackgroundTransparency = 0.04
	drawerFrame.Visible = false
	drawerFrame.ZIndex = 12
	UITheme.AddCorner(drawerFrame, 8)
	UITheme.AddStroke(drawerFrame, Colors.ACCENT, 1.5)
	UITheme.AddMinTouchConstraint(drawerFrame, 230, 210, 350, 360)
	UITheme.AddPadding(drawerFrame, 8, 8, 8, 8)

	local header = Instance.new("Frame")
	header.Name = "DrawerHeader"
	header.Size = UDim2.fromScale(1, 0.14)
	header.BackgroundTransparency = 1
	header.ZIndex = 13

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "DrawerTitle"
	titleLbl.Size = UDim2.fromScale(0.78, 1)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.Text = UITheme.Localize("UI_CABLES_DRAWER_TITLE")
	titleLbl.TextColor3 = Colors.ACCENT
	titleLbl.TextScaled = true
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.ZIndex = 13
	UITheme.AddTextLimit(titleLbl, 10, 14)
	titleLbl.Parent = header

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "CloseDrawerButton"
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.fromScale(1, 0.5)
	closeBtn.Size = UDim2.fromScale(0.20, 1)
	closeBtn.BackgroundColor3 = Colors.SURFACE_ALT
	closeBtn.AutoButtonColor = true
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.Text = "X"
	closeBtn.TextColor3 = Colors.INK
	closeBtn.TextScaled = true
	closeBtn.ZIndex = 13
	UITheme.AddCorner(closeBtn, 6)
	UITheme.AddStroke(closeBtn, Colors.BORDER, 1)
	UITheme.AddMinTouchConstraint(closeBtn, 44, 44)
	UITheme.AddTextLimit(closeBtn, 10, 14)
	closeBtn.Parent = header
	header.Parent = drawerFrame

	local listScroll = Instance.new("ScrollingFrame")
	listScroll.Name = "CablesScroll"
	listScroll.Position = UDim2.fromScale(0, 0.16)
	listScroll.Size = UDim2.fromScale(1, 0.84)
	listScroll.BackgroundTransparency = 1
	listScroll.BorderSizePixel = 0
	listScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listScroll.CanvasSize = UDim2.fromOffset(0, 0)
	listScroll.ScrollBarThickness = 4
	listScroll.ScrollBarImageColor3 = Colors.ACCENT
	listScroll.ZIndex = 13

	local listLayout = Instance.new("UIListLayout")
	listLayout.FillDirection = Enum.FillDirection.Vertical
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Padding = UDim.new(0, 6)
	listLayout.Parent = listScroll

	local defs = {
		{
			cableId = "atx24",
			labelKey = "UI_CABLE_ATX24",
			plugAction = "PLUG_ATX_24PIN",
			unplugAction = "UNPLUG_ATX_24PIN",
			slot = "PSU",
			plugKey = "UI_BTN_PLUG_SHORT",
		},
		{
			cableId = "eps8",
			labelKey = "UI_CABLE_EPS8",
			plugAction = "PLUG_EPS_8PIN",
			unplugAction = "UNPLUG_EPS_8PIN",
			slot = "PSU",
			plugKey = "UI_BTN_PLUG_SHORT",
		},
		{
			cableId = "pcie",
			labelKey = "UI_CABLE_PCIE",
			plugAction = "PLUG_PCIE_6PLUS2PIN",
			unplugAction = "UNPLUG_PCIE_6PLUS2PIN",
			slot = "GPU",
			plugKey = "UI_BTN_PLUG_SHORT",
		},
		{
			cableId = "fan_hub",
			labelKey = "UI_CABLE_FAN_HUB",
			plugAction = "PLUG_FAN_HUB",
			unplugAction = nil,
			slot = "Case",
			plugKey = "UI_BTN_CONNECT_SHORT",
		},
		{
			cableId = "front_panel",
			labelKey = "UI_CABLE_FRONT_PANEL",
			plugAction = "PLUG_FRONT_PANEL",
			unplugAction = nil,
			slot = "Case",
			plugKey = "UI_BTN_CONNECT_SHORT",
		},
		{
			cableId = "display_gpu",
			labelKey = "UI_CABLE_DISPLAY_GPU",
			plugAction = "CONNECT_DISPLAY",
			unplugAction = nil,
			slot = "DISPLAY_PORT",
			extraParam = "GPU_HDMI",
			plugKey = "UI_BTN_CONNECT_SHORT",
		},
	}

	local function makeRowButton(
		parentRow: Frame,
		name: string,
		text: string,
		xScale: number,
		wScale: number
	): TextButton
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Position = UDim2.fromScale(xScale, 0.10)
		btn.Size = UDim2.fromScale(wScale, 0.80)
		btn.BackgroundColor3 = Colors.SURFACE
		btn.AutoButtonColor = true
		btn.Font = Enum.Font.GothamBold
		btn.Text = text
		btn.TextColor3 = Colors.INK
		btn.TextScaled = true
		btn.TextWrapped = true
		btn.ZIndex = 14
		UITheme.AddCorner(btn, 6)
		UITheme.AddStroke(btn, Colors.BORDER, 1)
		UITheme.AddMinTouchConstraint(btn, 44, 44)
		UITheme.AddPadding(btn, 4, 4, 2, 2)
		UITheme.AddTextLimit(btn, 9, 12)
		btn.Parent = parentRow
		return btn
	end

	for idx, def in defs do
		local rowFrame = Instance.new("Frame")
		rowFrame.Name = `CableRow_{def.cableId}`
		rowFrame.LayoutOrder = idx
		rowFrame.Size = UDim2.new(1, -6, 0, 52)
		rowFrame.BackgroundColor3 = Colors.SURFACE_ALT
		rowFrame.ZIndex = 13
		UITheme.AddCorner(rowFrame, 6)
		local rowStroke = UITheme.AddStroke(rowFrame, Colors.BORDER, 1)
		UITheme.AddPadding(rowFrame, 8, 6, 2, 2)

		local hasUnplug = def.unplugAction ~= nil
		local labelWidth = if hasUnplug then 0.44 else 0.58

		local lbl = Instance.new("TextLabel")
		lbl.Name = "CableName"
		lbl.Size = UDim2.fromScale(labelWidth, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamMedium
		lbl.Text = UITheme.Localize(def.labelKey)
		lbl.TextColor3 = Colors.INK
		lbl.TextScaled = true
		lbl.TextWrapped = true
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.ZIndex = 14
		UITheme.AddTextLimit(lbl, 9, 13)
		lbl.Parent = rowFrame

		local plugBtn: TextButton
		local unplugBtn: TextButton? = nil
		if hasUnplug then
			plugBtn = makeRowButton(rowFrame, "PlugButton", UITheme.Localize(def.plugKey), 0.46, 0.26)
			local uBtn = makeRowButton(rowFrame, "UnplugButton", UITheme.Localize("UI_BTN_UNPLUG_SHORT"), 0.74, 0.26)
			unplugBtn = uBtn
			table.insert(
				connections,
				uBtn.Activated:Connect(function()
					callbacks.onClickSound()
					if def.unplugAction ~= nil then
						callbacks.onAction(def.unplugAction, def.slot, nil)
					end
				end)
			)
		else
			plugBtn = makeRowButton(rowFrame, "PlugButton", UITheme.Localize(def.plugKey), 0.60, 0.40)
		end

		table.insert(
			connections,
			plugBtn.Activated:Connect(function()
				callbacks.onClickSound()
				callbacks.onAction(def.plugAction, def.slot, def.extraParam)
			end)
		)

		table.insert(rows, {
			cableId = def.cableId,
			labelKey = def.labelKey,
			plugAction = def.plugAction,
			unplugAction = def.unplugAction,
			slot = def.slot,
			extraParam = def.extraParam,
			plugKey = def.plugKey,
			plugBtn = plugBtn,
			unplugBtn = unplugBtn,
			statusStroke = rowStroke,
		})

		rowFrame.Parent = listScroll
	end

	listScroll.Parent = drawerFrame
	drawerFrame.Parent = parentFrame

	local function setOpen(open: boolean)
		isOpen = open
		drawerFrame.Visible = open
	end

	local function toggle(): boolean
		setOpen(not isOpen)
		return isOpen
	end

	local function getOpen(): boolean
		return isOpen
	end

	table.insert(
		connections,
		closeBtn.Activated:Connect(function()
			callbacks.onClickSound()
			setOpen(false)
		end)
	)

	-- Highlight cable rows ONLY when benchView.cables is supplied (ASSEMBLY mode); remain neutral in TROUBLESHOOT
	local function updateState(benchView: BenchClientTypes.ClientBenchView?)
		local cables = if benchView ~= nil then benchView.cables else nil
		for _, row in rows do
			local connected: boolean? = nil
			if row.cableId == "display_gpu" then
				if benchView ~= nil and cables ~= nil then
					connected = benchView.display_cable_port == "GPU_HDMI" or benchView.display_cable_port == "GPU_DP"
				end
			elseif cables ~= nil then
				if row.cableId == "atx24" then
					connected = cables.atx24_plugged == true
				elseif row.cableId == "eps8" then
					connected = cables.eps8_plugged == true
				elseif row.cableId == "pcie" then
					connected = cables.pcie_power_plugged == true
				elseif row.cableId == "fan_hub" then
					connected = cables.fan_hub_plugged == true
				elseif row.cableId == "front_panel" then
					connected = cables.front_panel_plugged == true
				end
			end

			if connected == true then
				row.statusStroke.Color = Colors.SUCCESS
				row.plugBtn.BackgroundColor3 = Colors.SUCCESS
			else
				row.statusStroke.Color = Colors.BORDER
				row.plugBtn.BackgroundColor3 = Colors.SURFACE
			end
		end
	end

	local function destroy()
		for _, conn in connections do
			conn:Disconnect()
		end
		table.clear(connections)
		if drawerFrame.Parent ~= nil then
			drawerFrame:Destroy()
		end
	end

	return {
		Toggle = toggle,
		SetOpen = setOpen,
		IsOpen = getOpen,
		UpdateState = updateState,
		Destroy = destroy,
	}
end

return table.freeze(CableDrawer)
