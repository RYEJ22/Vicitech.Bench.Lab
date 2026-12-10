--!strict
--[[
	BenchCameraController (StarterPlayer/StarterPlayerScripts/UI/BenchCameraController.luau)
	Smoothly tweens Workspace.CurrentCamera between free character camera and
	an angled workbench overview for Tap-to-Socket assembly.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

export type CameraControllerHandle = {
	Toggle: () -> boolean,
	SetFocus: (enabled: boolean) -> boolean,
	IsFocused: () -> boolean,
	Destroy: () -> (),
}

local WORKBENCH_TOP_OFFSET_STUDS = 0.850 / 0.28
local TWEEN_IN_SEC = 0.45
local TWEEN_OUT_SEC = 0.30

local BenchCameraController = {}

local function getWorkbenchOrigin(): Vector3?
	local workbench = Workspace:FindFirstChild("Mesh_Env_Workbench")
	if workbench ~= nil then
		if workbench:IsA("Model") then
			local bboxCFrame, bboxSize = workbench:GetBoundingBox()
			local minY = bboxCFrame.Position.Y - bboxSize.Y * 0.5
			return Vector3.new(bboxCFrame.Position.X, minY + WORKBENCH_TOP_OFFSET_STUDS, bboxCFrame.Position.Z)
		elseif workbench:IsA("BasePart") then
			local minY = workbench.Position.Y - workbench.Size.Y * 0.5
			return Vector3.new(workbench.Position.X, minY + WORKBENCH_TOP_OFFSET_STUDS, workbench.Position.Z)
		end
	end

	local socketsFolder = Workspace:FindFirstChild("BenchSockets")
	if socketsFolder ~= nil then
		local casePad = socketsFolder:FindFirstChild("Case")
		if casePad ~= nil and casePad:IsA("BasePart") then
			return casePad.Position - Vector3.new(-1.00, 0.02, 0.12)
		end
		local sum = Vector3.zero
		local count = 0
		for _, child in socketsFolder:GetChildren() do
			if child:IsA("BasePart") then
				sum += child.Position
				count += 1
			end
		end
		if count > 0 then
			return sum / count
		end
	end

	return nil
end

local function computeFocusCFrame(): CFrame?
	local origin = getWorkbenchOrigin()
	if origin == nil then
		return nil
	end
	local lookTarget = origin + Vector3.new(-0.95, 0.78, 0.05)
	local camPos = lookTarget + Vector3.new(0.45, 1.85, 4.15)
	return CFrame.lookAt(camPos, lookTarget)
end

local function restoreCharacterCamera(camera: Camera, prevType: Enum.CameraType)
	local localPlayer = Players.LocalPlayer
	local char = if localPlayer ~= nil then localPlayer.Character else nil
	local humanoid = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
	if humanoid ~= nil then
		camera.CameraSubject = humanoid
	end
	camera.CameraType = if prevType ~= Enum.CameraType.Scriptable then prevType else Enum.CameraType.Custom
end

function BenchCameraController.Create(): CameraControllerHandle
	local isFocused = false
	local previousCameraType: Enum.CameraType = Enum.CameraType.Custom
	local activeTween: Tween? = nil

	local function cancelActiveTween()
		if activeTween ~= nil then
			activeTween:Cancel()
			activeTween = nil
		end
	end

	local function setFocus(enabled: boolean): boolean
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return false
		end

		cancelActiveTween()

		if enabled then
			local focusCF = computeFocusCFrame()
			if focusCF == nil then
				return false
			end
			if camera.CameraType ~= Enum.CameraType.Scriptable then
				previousCameraType = camera.CameraType
			end
			camera.CameraType = Enum.CameraType.Scriptable
			isFocused = true

			if GuiService.ReducedMotionEnabled then
				camera.CFrame = focusCF
			else
				local info = TweenInfo.new(TWEEN_IN_SEC, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				local tween = TweenService:Create(camera, info, { CFrame = focusCF })
				activeTween = tween
				tween.Completed:Once(function()
					if activeTween == tween then
						activeTween = nil
					end
				end)
				tween:Play()
			end
			return true
		end

		isFocused = false
		local localPlayer = Players.LocalPlayer
		local char = if localPlayer ~= nil then localPlayer.Character else nil
		local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil

		if not GuiService.ReducedMotionEnabled and hrp ~= nil and hrp:IsA("BasePart") then
			local targetCF =
				CFrame.lookAt((hrp.CFrame * CFrame.new(0, 4.5, 9)).Position, hrp.Position + Vector3.new(0, 1.5, 0))
			local info = TweenInfo.new(TWEEN_OUT_SEC, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			local tween = TweenService:Create(camera, info, { CFrame = targetCF })
			activeTween = tween
			tween.Completed:Once(function(state: Enum.PlaybackState)
				if activeTween == tween then
					activeTween = nil
				end
				if state == Enum.PlaybackState.Completed and not isFocused then
					restoreCharacterCamera(camera, previousCameraType)
				end
			end)
			tween:Play()
		else
			restoreCharacterCamera(camera, previousCameraType)
		end

		return false
	end

	local function toggle(): boolean
		return setFocus(not isFocused)
	end

	local function getFocused(): boolean
		return isFocused
	end

	local function destroy()
		cancelActiveTween()
		if isFocused then
			local camera = Workspace.CurrentCamera
			if camera ~= nil then
				restoreCharacterCamera(camera, previousCameraType)
			end
			isFocused = false
		end
	end

	return {
		Toggle = toggle,
		SetFocus = setFocus,
		IsFocused = getFocused,
		Destroy = destroy,
	}
end

return table.freeze(BenchCameraController)
