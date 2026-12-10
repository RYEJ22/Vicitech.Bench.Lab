--!strict
--[[
	AnalyticsTracker (ServerScriptService/AnalyticsTracker)
	Server-only AnalyticsService instrumentation covering:
	- Onboarding funnel (JoinedLab -> StartedSession -> CompletedVerification)
	- BenchAssembly session funnel (SessionStart -> FirstComponentInstalled -> AllComponentsInstalled -> VerificationSubmitted)
	- Custom events (SOPViolation, SessionCompleted) and Progression lifecycle events.
]]

local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")

type OnboardingState = {
	joined: boolean,
	started_free_01: boolean,
	completed_verification: boolean,
}

type SessionFunnelState = {
	funnel_session_id: string,
	scenario_id: string,
	mode: string,
	logged_first_install: boolean,
	logged_all_installed: boolean,
	logged_verification: boolean,
	logged_completed: boolean,
}

local FUNNEL_NAME = "BenchAssembly"

local AnalyticsTracker = {}

local onboardingStates: { [number]: OnboardingState } = {}
local sessionFunnels: { [number]: SessionFunnelState } = {}

local function safeCall(fn: () -> ())
	pcall(fn)
end

local function getOrCreateOnboarding(userId: number): OnboardingState
	local existing = onboardingStates[userId]
	if existing ~= nil then
		return existing
	end
	local created: OnboardingState = {
		joined = false,
		started_free_01 = false,
		completed_verification = false,
	}
	onboardingStates[userId] = created
	return created
end

function AnalyticsTracker.LogJoinedLab(player: Player)
	local state = getOrCreateOnboarding(player.UserId)
	if state.joined then
		return
	end
	state.joined = true

	safeCall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, 1, "JoinedLab")
	end)
end

function AnalyticsTracker.LogSessionStart(player: Player, scenarioId: string, mode: string, scenarioType: string)
	local funnelSessionId = HttpService:GenerateGUID(false)
	sessionFunnels[player.UserId] = {
		funnel_session_id = funnelSessionId,
		scenario_id = scenarioId,
		mode = mode,
		logged_first_install = false,
		logged_all_installed = false,
		logged_verification = false,
		logged_completed = false,
	}

	safeCall(function()
		AnalyticsService:LogFunnelStepEvent(player, FUNNEL_NAME, funnelSessionId, 1, "SessionStart", {
			[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = scenarioId,
			[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = mode,
		})
	end)

	local onboarding = getOrCreateOnboarding(player.UserId)
	if scenarioId == "FREE_01" and not onboarding.started_free_01 then
		onboarding.started_free_01 = true
		safeCall(function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, 2, "StartedSession")
		end)
	end

	safeCall(function()
		AnalyticsService:LogProgressionStartEvent(player, scenarioId, 1, scenarioId, {
			[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = mode,
			[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = scenarioType,
		})
	end)
end

function AnalyticsTracker.LogComponentInstalled(player: Player, allComponentsInstalled: boolean)
	local funnel = sessionFunnels[player.UserId]
	if funnel == nil then
		return
	end

	if not funnel.logged_first_install then
		funnel.logged_first_install = true
		safeCall(function()
			AnalyticsService:LogFunnelStepEvent(
				player,
				FUNNEL_NAME,
				funnel.funnel_session_id,
				2,
				"FirstComponentInstalled"
			)
		end)
	end

	if allComponentsInstalled and not funnel.logged_all_installed then
		funnel.logged_all_installed = true
		safeCall(function()
			AnalyticsService:LogFunnelStepEvent(
				player,
				FUNNEL_NAME,
				funnel.funnel_session_id,
				3,
				"AllComponentsInstalled"
			)
		end)
	end
end

function AnalyticsTracker.LogSOPViolation(player: Player, violationCode: string)
	safeCall(function()
		AnalyticsService:LogCustomEvent(player, "SOPViolation", 1, {
			[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = violationCode,
		})
	end)
end

function AnalyticsTracker.LogSessionCompleted(
	player: Player,
	finalScore: number,
	passed: boolean,
	statusDetail: string?
)
	local funnel = sessionFunnels[player.UserId]
	if funnel ~= nil and funnel.logged_completed then
		return
	end
	if funnel ~= nil then
		funnel.logged_completed = true
	end

	local customStatus = if passed then "PASSED" else "FAILED"
	local detailStatus = statusDetail or customStatus
	local scenarioId = if funnel ~= nil then funnel.scenario_id else "FREE_01"
	local mode = if funnel ~= nil then funnel.mode else "PRACTICE"

	safeCall(function()
		AnalyticsService:LogCustomEvent(player, "SessionCompleted", finalScore, {
			[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = customStatus,
		})
	end)

	if passed then
		safeCall(function()
			AnalyticsService:LogProgressionCompleteEvent(player, scenarioId, 1, scenarioId, {
				[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = mode,
				[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = tostring(finalScore),
			})
		end)
	else
		safeCall(function()
			AnalyticsService:LogProgressionFailEvent(player, scenarioId, 1, scenarioId, {
				[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = mode,
				[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = tostring(finalScore),
				[Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = detailStatus,
			})
		end)
	end
end

function AnalyticsTracker.LogVerificationSubmitted(
	player: Player,
	finalScore: number,
	passed: boolean,
	statusDetail: string?
)
	local funnel = sessionFunnels[player.UserId]
	if funnel ~= nil and not funnel.logged_verification then
		funnel.logged_verification = true
		safeCall(function()
			AnalyticsService:LogFunnelStepEvent(
				player,
				FUNNEL_NAME,
				funnel.funnel_session_id,
				4,
				"VerificationSubmitted"
			)
		end)
	end

	local onboarding = getOrCreateOnboarding(player.UserId)
	if not onboarding.completed_verification then
		onboarding.completed_verification = true
		safeCall(function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, 3, "CompletedVerification")
		end)
	end

	AnalyticsTracker.LogSessionCompleted(player, finalScore, passed, statusDetail)
end

function AnalyticsTracker.ClearPlayer(player: Player)
	onboardingStates[player.UserId] = nil
	sessionFunnels[player.UserId] = nil
end

function AnalyticsTracker.ClearAll()
	table.clear(onboardingStates)
	table.clear(sessionFunnels)
end

return table.freeze(AnalyticsTracker)
