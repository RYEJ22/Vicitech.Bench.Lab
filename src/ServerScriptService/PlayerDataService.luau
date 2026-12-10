--!strict
--[[
	PlayerDataService (ServerScriptService/PlayerDataService)
	Server-only DataStore manager ("ViciTech_PlayerProfiles_v1", key "User_<UserId>").
	Uses UpdateAsync exclusively with schema_version = 1 migration, loadedSuccessfully guard,
	no Pass/Trial caching, zero PII, periodic autosave, PlayerRemoving, and BindToClose.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

export type SessionMode = "PRACTICE" | "EXAM"

export type ScenarioProgress = {
	bestScore: number,
	passedFree: boolean,
	passedExam: boolean,
	attempts: number,
}

export type PlayerProfile = {
	schema_version: number,
	completedScenarios: { [string]: ScenarioProgress },
	totalViolations: number,
	lastPlayedAt: number,
	saveRevision: number,
}

export type ClientProfileSummary = {
	completedScenarios: { [string]: ScenarioProgress },
	totalViolations: number,
	loaded: boolean,
}

local DATASTORE_NAME = "ViciTech_PlayerProfiles_v1"
local CURRENT_SCHEMA_VERSION = 1
local MAX_LOAD_ATTEMPTS = 3
local MAX_SAVE_ATTEMPTS = 3
local AUTOSAVE_INTERVAL_SEC = 180
local SHUTDOWN_WAIT_BUDGET_SEC = 25

local PlayerDataService = {}

local okStore, resolvedStore = pcall(function(): GlobalDataStore
	return DataStoreService:GetDataStore(DATASTORE_NAME)
end)
local profileStore: GlobalDataStore? = if okStore then resolvedStore else nil

local profiles: { [number]: PlayerProfile } = {}
local loadedSuccessfully: { [number]: boolean } = {}
local loadingComplete: { [number]: boolean } = {}
local dirtyRevisions: { [number]: number } = {}
local savedRevisions: { [number]: number } = {}
local inFlightSaves: { [number]: boolean } = {}
local alreadySavedOnExit: { [number]: boolean } = {}
local activeSaveCount = 0
local isShuttingDown = false

local function isProfileDirty(userId: number): boolean
	return (dirtyRevisions[userId] or 0) > (savedRevisions[userId] or 0)
end

local function makeKey(userId: number): string
	return "User_" .. tostring(userId)
end

local function createDefaultProfile(): PlayerProfile
	return {
		schema_version = CURRENT_SCHEMA_VERSION,
		completedScenarios = {},
		totalViolations = 0,
		lastPlayedAt = os.time(),
		saveRevision = 0,
	}
end

local function sanitizeNonNegativeInt(raw: unknown, fallback: number): number
	if typeof(raw) ~= "number" or raw ~= raw or math.abs(raw) == math.huge then
		return fallback
	end
	return math.max(0, math.floor(raw + 0.5))
end

local function normalizeScenarioEntry(rawEntry: unknown): ScenarioProgress?
	if typeof(rawEntry) ~= "table" then
		return nil
	end
	local tbl = rawEntry :: { [string]: unknown }
	return {
		bestScore = math.clamp(sanitizeNonNegativeInt(tbl.bestScore, 0), 0, 100),
		passedFree = tbl.passedFree == true,
		passedExam = tbl.passedExam == true,
		attempts = sanitizeNonNegativeInt(tbl.attempts, 0),
	}
end

local function migrateProfile(raw: unknown): PlayerProfile
	if typeof(raw) ~= "table" then
		return createDefaultProfile()
	end

	local rawTbl = raw :: { [string]: unknown }
	local _rawVersion = sanitizeNonNegativeInt(rawTbl.schema_version, 0)
	local completed: { [string]: ScenarioProgress } = {}

	if typeof(rawTbl.completedScenarios) == "table" then
		for sid, entry in rawTbl.completedScenarios :: { [unknown]: unknown } do
			if typeof(sid) == "string" and sid ~= "" then
				local normalized = normalizeScenarioEntry(entry)
				if normalized ~= nil then
					completed[sid] = normalized
				end
			end
		end
	end

	return {
		schema_version = CURRENT_SCHEMA_VERSION,
		completedScenarios = completed,
		totalViolations = sanitizeNonNegativeInt(rawTbl.totalViolations, 0),
		lastPlayedAt = sanitizeNonNegativeInt(rawTbl.lastPlayedAt, os.time()),
		saveRevision = sanitizeNonNegativeInt(rawTbl.saveRevision, 0),
	}
end

local function cloneCompletedMap(src: { [string]: ScenarioProgress }): { [string]: ScenarioProgress }
	local out: { [string]: ScenarioProgress } = {}
	for sid, entry in src do
		out[sid] = {
			bestScore = entry.bestScore,
			passedFree = entry.passedFree,
			passedExam = entry.passedExam,
			attempts = entry.attempts,
		}
	end
	return out
end

local function cloneProfile(profile: PlayerProfile): PlayerProfile
	return {
		schema_version = CURRENT_SCHEMA_VERSION,
		completedScenarios = cloneCompletedMap(profile.completedScenarios),
		totalViolations = profile.totalViolations,
		lastPlayedAt = profile.lastPlayedAt,
		saveRevision = profile.saveRevision,
	}
end

local function mergeScenarioProgress(existing: ScenarioProgress?, incoming: ScenarioProgress?): ScenarioProgress
	local a = existing or { bestScore = 0, passedFree = false, passedExam = false, attempts = 0 }
	local b = incoming or { bestScore = 0, passedFree = false, passedExam = false, attempts = 0 }
	return {
		bestScore = math.max(a.bestScore, b.bestScore),
		passedFree = a.passedFree or b.passedFree,
		passedExam = a.passedExam or b.passedExam,
		attempts = math.max(a.attempts, b.attempts),
	}
end

local function mergeProfilesNonYielding(existing: PlayerProfile, snapshot: PlayerProfile): PlayerProfile
	local mergedCompleted: { [string]: ScenarioProgress } = {}
	for sid, entry in existing.completedScenarios do
		mergedCompleted[sid] = mergeScenarioProgress(entry, snapshot.completedScenarios[sid])
	end
	for sid, entry in snapshot.completedScenarios do
		if mergedCompleted[sid] == nil then
			mergedCompleted[sid] = mergeScenarioProgress(nil, entry)
		end
	end

	return {
		schema_version = CURRENT_SCHEMA_VERSION,
		completedScenarios = mergedCompleted,
		totalViolations = math.max(existing.totalViolations, snapshot.totalViolations),
		lastPlayedAt = math.max(existing.lastPlayedAt, snapshot.lastPlayedAt),
		saveRevision = math.max(existing.saveRevision, snapshot.saveRevision) + 1,
	}
end

local function saveProfileInternal(player: Player, forceSave: boolean, isExitOrShutdown: boolean): boolean
	local userId = player.UserId
	if loadedSuccessfully[userId] ~= true or profileStore == nil or profiles[userId] == nil then
		return false
	end

	if isExitOrShutdown then
		local waited = 0
		while inFlightSaves[userId] == true and waited < 10 do
			task.wait(0.1)
			waited += 0.1
		end
		if alreadySavedOnExit[userId] == true then
			return true
		end
	elseif inFlightSaves[userId] == true then
		return false
	end

	-- Re-read state after any yield so stale references never trigger double-saves
	if loadedSuccessfully[userId] ~= true or profileStore == nil then
		return false
	end
	local profile = profiles[userId]
	if profile == nil then
		return false
	end

	if not forceSave and not isProfileDirty(userId) then
		return true
	end

	inFlightSaves[userId] = true
	activeSaveCount += 1
	local snapshotDirtyRev = dirtyRevisions[userId] or 0
	profile.lastPlayedAt = os.time()
	local snapshot = cloneProfile(profile)
	local key = makeKey(userId)
	local userIds = { userId }
	local store = profileStore :: GlobalDataStore

	local savedSuccess = false
	local updatedResult: unknown = nil

	for attempt = 1, MAX_SAVE_ATTEMPTS do
		local ok, result = pcall(function(): unknown
			return store:UpdateAsync(key, function(oldData: unknown): (any, { number }?)
				if oldData ~= nil and typeof(oldData) ~= "table" then
					return nil, nil
				end

				local transformed: PlayerProfile
				if oldData == nil then
					transformed = cloneProfile(snapshot)
					transformed.saveRevision = snapshot.saveRevision + 1
				else
					local existing = migrateProfile(oldData)
					if existing.saveRevision > snapshot.saveRevision then
						transformed = mergeProfilesNonYielding(existing, snapshot)
					else
						transformed = cloneProfile(snapshot)
						transformed.saveRevision = math.max(existing.saveRevision, snapshot.saveRevision) + 1
					end
				end

				return transformed, userIds
			end)
		end)

		if ok then
			savedSuccess = true
			updatedResult = result
			break
		end

		warn(`[PlayerDataService] UpdateAsync failed for {key} (attempt {attempt}): {tostring(result)}`)
		if attempt < MAX_SAVE_ATTEMPTS then
			task.wait(if isExitOrShutdown then 0.5 else 2 ^ (attempt - 1))
		end
	end

	if savedSuccess then
		if typeof(updatedResult) == "table" then
			local migrated = migrateProfile(updatedResult)
			local currentProfile = profiles[userId]
			if currentProfile ~= nil then
				currentProfile.saveRevision = migrated.saveRevision
			end
		else
			profile.saveRevision += 1
		end
		savedRevisions[userId] = math.max(savedRevisions[userId] or 0, snapshotDirtyRev)
		if isExitOrShutdown then
			alreadySavedOnExit[userId] = true
		end
	end

	inFlightSaves[userId] = nil
	activeSaveCount = math.max(0, activeSaveCount - 1)
	return savedSuccess
end

function PlayerDataService.LoadProfile(player: Player): PlayerProfile
	local userId = player.UserId
	loadingComplete[userId] = false
	alreadySavedOnExit[userId] = false
	dirtyRevisions[userId] = 0
	savedRevisions[userId] = 0

	if userId <= 0 or profileStore == nil then
		local fallback = createDefaultProfile()
		profiles[userId] = fallback
		loadedSuccessfully[userId] = false
		loadingComplete[userId] = true
		return fallback
	end

	local key = makeKey(userId)
	local store = profileStore :: GlobalDataStore
	local rawLoaded: unknown = nil
	local loadOk = false

	for attempt = 1, MAX_LOAD_ATTEMPTS do
		local ok, result = pcall(function(): unknown
			return store:GetAsync(key)
		end)
		if ok then
			loadOk = true
			rawLoaded = result
			break
		end
		warn(`[PlayerDataService] GetAsync failed for {key} (attempt {attempt}): {tostring(result)}`)
		if attempt < MAX_LOAD_ATTEMPTS then
			task.wait(2 ^ (attempt - 1))
		end
	end

	if loadOk then
		local migrated = migrateProfile(rawLoaded)
		migrated.lastPlayedAt = os.time()
		profiles[userId] = migrated
		loadedSuccessfully[userId] = true
		dirtyRevisions[userId] = 0
		savedRevisions[userId] = 0
		loadingComplete[userId] = true
		return migrated
	end

	-- Critical: never overwrite DataStore on exit when loading failed
	local fallback = createDefaultProfile()
	profiles[userId] = fallback
	loadedSuccessfully[userId] = false
	dirtyRevisions[userId] = 0
	savedRevisions[userId] = 0
	loadingComplete[userId] = true
	warn(`[PlayerDataService] Using non-persistent fallback profile for {key}; exit saves disabled.`)
	return fallback
end

function PlayerDataService.WaitForProfile(player: Player, timeoutSec: number?): boolean
	local userId = player.UserId
	if loadingComplete[userId] == true then
		return true
	end
	local deadline = os.clock() + (timeoutSec or 10)
	while loadingComplete[userId] ~= true and player.Parent ~= nil and os.clock() < deadline do
		task.wait(0.05)
	end
	return loadingComplete[userId] == true
end

function PlayerDataService.GetProfile(player: Player): PlayerProfile?
	return profiles[player.UserId]
end

function PlayerDataService.IsLoaded(player: Player): boolean
	return loadedSuccessfully[player.UserId] == true
end

function PlayerDataService.GetReadOnlySummary(player: Player): ClientProfileSummary
	local userId = player.UserId
	local profile = profiles[userId]
	if profile == nil then
		return {
			completedScenarios = {},
			totalViolations = 0,
			loaded = loadedSuccessfully[userId] == true,
		}
	end

	return {
		completedScenarios = cloneCompletedMap(profile.completedScenarios),
		totalViolations = profile.totalViolations,
		loaded = loadedSuccessfully[userId] == true,
	}
end

function PlayerDataService.RecordScenarioResult(
	player: Player,
	scenarioId: string,
	mode: SessionMode,
	score: number,
	passed: boolean,
	violationCount: number
): ScenarioProgress
	local userId = player.UserId
	local profile = profiles[userId]
	if profile == nil then
		profile = createDefaultProfile()
		profiles[userId] = profile
	end

	local existing = profile.completedScenarios[scenarioId]
	local entry: ScenarioProgress = if existing ~= nil
		then existing
		else {
			bestScore = 0,
			passedFree = false,
			passedExam = false,
			attempts = 0,
		}

	local roundedScore = math.clamp(math.floor(score + 0.5), 0, 100)
	entry.attempts += 1
	if roundedScore > entry.bestScore then
		entry.bestScore = roundedScore
	end
	if passed then
		if mode == "EXAM" then
			entry.passedExam = true
		else
			entry.passedFree = true
		end
	end
	profile.completedScenarios[scenarioId] = entry
	profile.totalViolations += math.max(0, math.floor(violationCount + 0.5))
	profile.lastPlayedAt = os.time()
	dirtyRevisions[userId] = (dirtyRevisions[userId] or 0) + 1

	if passed and loadedSuccessfully[userId] == true and not isShuttingDown then
		task.spawn(saveProfileInternal, player, true, false)
	end

	return {
		bestScore = entry.bestScore,
		passedFree = entry.passedFree,
		passedExam = entry.passedExam,
		attempts = entry.attempts,
	}
end

function PlayerDataService.SavePlayerOnLeave(player: Player)
	local userId = player.UserId
	saveProfileInternal(player, true, true)
	profiles[userId] = nil
	loadedSuccessfully[userId] = nil
	loadingComplete[userId] = nil
	dirtyRevisions[userId] = nil
	savedRevisions[userId] = nil
	inFlightSaves[userId] = nil
	if not isShuttingDown then
		alreadySavedOnExit[userId] = nil
	end
end

function PlayerDataService.SaveAllOnShutdown()
	isShuttingDown = true
	local activePlayers = Players:GetPlayers()
	local pending = 0

	for _, player in activePlayers do
		local userId = player.UserId
		if loadedSuccessfully[userId] == true and alreadySavedOnExit[userId] ~= true then
			pending += 1
			task.spawn(function()
				saveProfileInternal(player, true, true)
				pending -= 1
			end)
		end
	end

	local startedWait = os.clock()
	while (pending > 0 or activeSaveCount > 0) and (os.clock() - startedWait) < SHUTDOWN_WAIT_BUDGET_SEC do
		task.wait(0.1)
	end
end

-- Periodic autosave every 180 seconds for dirty loaded profiles
task.spawn(function()
	while not isShuttingDown do
		task.wait(AUTOSAVE_INTERVAL_SEC)
		if isShuttingDown then
			break
		end
		for _, player in Players:GetPlayers() do
			local userId = player.UserId
			if loadedSuccessfully[userId] == true and isProfileDirty(userId) then
				saveProfileInternal(player, false, false)
			end
		end
	end
end)

return table.freeze(PlayerDataService)
