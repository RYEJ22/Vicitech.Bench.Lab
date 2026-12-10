# PATTERNS (Roblox Luau Reference Code)

Load only the section referenced by your active SOP. All patterns assume `--!strict`.

---

## 1. Strict Module Skeleton & Connection Cleanup
```luau
--!strict
local Players = game:GetService("Players")

export type CleanupBag = { RBXScriptConnection }

local Module = {}
local connections: CleanupBag = {}

function Module.Track(conn: RBXScriptConnection): RBXScriptConnection
	table.insert(connections, conn)
	return conn
end

function Module.Destroy()
	for _, conn in connections do
		conn:Disconnect()
	end
	table.clear(connections)
end

return Module
```

---

## 2. Server-Authoritative Remote Guard + Rate Limiter (<= 5 actions/sec)
```luau
--!strict
local MAX_ACTIONS_PER_SEC = 5
local WINDOW_SEC = 1.0

local RateLimiter = {}
local buckets: { [number]: { count: number, windowStart: number } } = {}

function RateLimiter.Allow(player: Player): boolean
	local now = os.clock()
	local b = buckets[player.UserId]
	if not b or (now - b.windowStart) >= WINDOW_SEC then
		buckets[player.UserId] = { count = 1, windowStart = now }
		return true
	end
	if b.count >= MAX_ACTIONS_PER_SEC then
		return false
	end
	b.count += 1
	return true
end

function RateLimiter.Clear(player: Player)
	buckets[player.UserId] = nil
end

-- Example RemoteEvent handler usage:
-- BenchActionRemote.OnServerEvent:Connect(function(player: Player, rawAction: unknown, rawTarget: unknown)
-- 	if not RateLimiter.Allow(player) then
-- 		return
-- 	end
-- 	if typeof(rawAction) ~= "string" or typeof(rawTarget) ~= "string" then
-- 		return
-- 	end
-- 	if #rawAction > 48 or #rawTarget > 48 then
-- 		return
-- 	end
-- 	-- Dispatch to SOPValidator with allowlisted action IDs
-- end)

return RateLimiter
```

---

## 3. State-Based SOP Validator Skeleton (PRD v2.6 Compliant)
```luau
--!strict
export type BenchState = {
	psu_switch_on: boolean,
	ac_cord_plugged: boolean,
	checked_targets: { [string]: boolean },
	completed_actions: { [string]: boolean },
}

export type Violation = {
	severity: "FATAL" | "MAJOR" | "MINOR",
	penalty: number,
	msg_key: string,
}

local SOPValidator = {}

function SOPValidator.EvaluateAction(
	actionId: string,
	actionMeta: { internal: boolean },
	state: BenchState,
	mode: "PRACTICE" | "EXAM"
): (boolean, { Violation }, boolean)
	local violations: { Violation } = {}
	local instantFail = false

	-- 1. State preconditions (checked at exact moment of action)
	if actionMeta.internal then
		if state.psu_switch_on then
			table.insert(violations, {
				severity = "FATAL",
				penalty = 50,
				msg_key = "SOP_ERR_LIVE_PSU_TOUCH",
			})
		end
		if state.ac_cord_plugged then
			table.insert(violations, {
				severity = "FATAL",
				penalty = 50,
				msg_key = "SOP_ERR_STANDBY_5VSB",
			})
		end
	end

	-- 2. Exam Mode Instant Fail on any FATAL violation
	if mode == "EXAM" then
		for _, v in violations do
			if v.severity == "FATAL" then
				instantFail = true
				break
			end
		end
	end

	local ok = #violations == 0
	return ok, violations, instantFail
end

-- Multimeter Server-Authoritative Power Gate
function SOPValidator.ReadMultimeter(state: BenchState, nominalReading: number): number
	if not state.psu_switch_on or not state.ac_cord_plugged then
		return 0.00
	end
	return nominalReading
end

return SOPValidator
```

---

## 4. Mobile-Friendly Tap-to-Select -> Tap-to-Socket Pattern (Client)
```luau
--!strict
local TweenService = game:GetService("TweenService")

local TapToSocket = {}
local selectedPartId: string? = nil

function TapToSocket.SelectPart(partId: string, highlightSockets: (string) -> ())
	selectedPartId = partId
	highlightSockets(partId) -- Shows green/orange Highlight on valid target sockets
end

function TapToSocket.OnSocketTapped(socketId: string, sendActionToServer: (string, string) -> ())
	if not selectedPartId then
		return
	end
	local partId = selectedPartId
	selectedPartId = nil
	sendActionToServer(partId, socketId) -- Server validates compatibility & SOP state
end

function TapToSocket.AnimateSnap(part: BasePart, targetCFrame: CFrame)
	local info = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(part, info, { CFrame = targetCFrame }):Play()
end

return TapToSocket
```

---

## 5. Safe DataStore Wrapper (`UpdateAsync` + `schema_version` + `BindToClose`)
```luau
--!strict
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local PROFILE_STORE = DataStoreService:GetDataStore("BenchLab_Profiles_v1")
local CURRENT_SCHEMA_VERSION = 1

export type PlayerProfile = {
	schema_version: number,
	free_progress: { [string]: { best_score: number, passed: boolean } },
	pro_progress: { [string]: { best_score: number, passed: boolean } },
	-- NEVER store Gamepass or Free Trial ownership here!
}

local function defaultProfile(): PlayerProfile
	return {
		schema_version = CURRENT_SCHEMA_VERSION,
		free_progress = {},
		pro_progress = {},
	}
end

local function saveProfile(userId: number, profile: PlayerProfile): boolean
	local key = `User_{userId}`
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			PROFILE_STORE:UpdateAsync(key, function(oldData: unknown): PlayerProfile
				local merged = if typeof(oldData) == "table" then oldData :: any else defaultProfile()
				merged.schema_version = CURRENT_SCHEMA_VERSION
				merged.free_progress = profile.free_progress
				merged.pro_progress = profile.pro_progress
				return merged
			end)
		end)
		if ok then
			return true
		end
		warn(`[DataStore] UpdateAsync failed ({attempt}/3) for {key}: {err}`)
		task.wait(0.5 * attempt)
	end
	return false
end

return {
	DefaultProfile = defaultProfile,
	SaveProfile = saveProfile,
}
```

---

## 6. Pro Pass & Pass Free Trial Verification (No Caching)
```luau
--!strict
local MarketplaceService = game:GetService("MarketplaceService")

local PRO_PASS_ID = 0 -- Replace with real GamePassId

export type PassAccess = {
	canPlayPro: boolean, -- true for permanent owner OR active Free Trial
	isPermanentOwner: boolean, -- true ONLY for permanent purchase
}

local PassGuard = {}

function PassGuard.CheckAccess(player: Player): PassAccess
	local ok, result = pcall(function()
		return MarketplaceService:GetPassOwnershipAsync(player, PRO_PASS_ID)
	end)
	if not ok or typeof(result) ~= "table" then
		return { canPlayPro = false, isPermanentOwner = false }
	end
	local res = result :: { Owned: boolean?, Active: boolean? }
	return {
		canPlayPro = res.Active == true or res.Owned == true,
		isPermanentOwner = res.Owned == true,
	}
end

-- Always re-verify .Owned inside PromptGamePassPurchaseFinished!
-- Event also fires with wasPurchased = true when a Free Trial starts.
function PassGuard.BindPurchaseListener(onAccessUpdated: (Player, PassAccess) -> ())
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(player: Player, passId: number, wasPurchased: boolean)
			if passId ~= PRO_PASS_ID or not wasPurchased then
				return
			end
			local access = PassGuard.CheckAccess(player)
			onAccessUpdated(player, access)
		end
	)
end

return PassGuard
```

---

## 7. `HttpService` Bridge A Queue with Exponential Backoff (Server Only)
```luau
--!strict
local HttpService = game:GetService("HttpService")

local BridgeClient = {}

function BridgeClient.RedeemBuildCode(endpointUrl: string, secretName: string, code: string): (boolean, any)
	local secret = HttpService:GetSecret(secretName)
	local delaySec = 0.5

	for attempt = 1, 3 do
		local ok, response = pcall(function()
			return HttpService:RequestAsync({
				Url = endpointUrl,
				Method = "POST",
				Headers = {
					["Content-Type"] = "application/json",
					["X-ViciTech-Secret"] = secret,
				},
				Body = HttpService:JSONEncode({ code = code }),
			})
		end)

		if ok and response.Success then
			local decodedOk, payload = pcall(HttpService.JSONDecode, HttpService, response.Body)
			if decodedOk then
				return true, payload
			end
			return false, "INVALID_JSON"
		end

		if ok and response.StatusCode and response.StatusCode >= 400 and response.StatusCode < 500 and response.StatusCode ~= 429 then
			return false, `HTTP_{response.StatusCode}`
		end

		task.wait(delaySec)
		delaySec *= 2
	end

	return false, "BRIDGE_UNAVAILABLE"
end

return BridgeClient
```

---

## 8. `AnalyticsService` Progression & Custom Event Wrapper
```luau
--!strict
local AnalyticsService = game:GetService("AnalyticsService")

local Telemetry = {}

function Telemetry.LogScenarioComplete(player: Player, scenarioId: string, score: number, mode: string)
	pcall(function()
		AnalyticsService:LogProgressionCompleteEvent(player, scenarioId, 1, scenarioId, {
			[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = mode,
			[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = tostring(score),
		})
	end)
end

function Telemetry.LogSOPViolation(player: Player, scenarioId: string, severity: string, msgKey: string)
	pcall(function()
		AnalyticsService:LogCustomEvent(player, "SOP_Violation", 1, {
			[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = scenarioId,
			[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = severity,
			[Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = msgKey,
		})
	end)
end

return Telemetry
```
