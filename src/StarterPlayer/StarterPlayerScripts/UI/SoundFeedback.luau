--!strict
--[[
	SoundFeedback (StarterPlayer/StarterPlayerScripts/UI/SoundFeedback.luau)
	Lightweight client-only UI sound playback via SoundService:PlayLocalSound().
]]

local SoundService = game:GetService("SoundService")

local SoundFeedback = {}

local existingFolder = SoundService:FindFirstChild("ViciTechLocalUISounds")
if existingFolder ~= nil then
	existingFolder:Destroy()
end

local soundsFolder = Instance.new("Folder")
soundsFolder.Name = "ViciTechLocalUISounds"

local function createLocalSound(name: string, soundId: string, volume: number, pitchSpeed: number): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = soundId
	sound.Volume = volume
	sound.PlaybackSpeed = pitchSpeed
	sound.Parent = soundsFolder
	return sound
end

local clickSound = createLocalSound("UIClick", "rbxasset://sounds/clickfast.wav", 0.45, 1.05)
local snapSound = createLocalSound("SnapSuccess", "rbxasset://sounds/electronicpingshort.wav", 0.5, 1.15)
local warningSound = createLocalSound("WarningBuzzer", "rbxasset://sounds/bass.wav", 0.6, 0.72)

soundsFolder.Parent = SoundService

local function playSafe(sound: Sound)
	if sound.Parent == nil then
		return
	end
	pcall(function()
		SoundService:PlayLocalSound(sound)
	end)
end

function SoundFeedback.PlayClick()
	playSafe(clickSound)
end

function SoundFeedback.PlaySnapSuccess()
	playSafe(snapSound)
end

function SoundFeedback.PlayWarningBuzzer()
	playSafe(warningSound)
end

function SoundFeedback.Destroy()
	if soundsFolder.Parent ~= nil then
		soundsFolder:Destroy()
	end
end

return table.freeze(SoundFeedback)
