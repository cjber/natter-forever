---@type string, CFNamespace
local addonName, ns = ...

if ns.broken then
	return
end

if ns.L then
	ns.ReportTitle = ns.L["Natter Forever report"]
end

-- The shared services, registered once: the report window's title, this addon's own report lines, and later the
-- journal and log that live in NatterForeverDB. Core/Report.lua defines the lines after this file loads, so they are
-- read when the window opens.
ns.core = ForeverCore.Register(addonName, {
	title = ns.ReportTitle,
	lines = function()
		return ns.ReportLines()
	end,
})

-- Hands the generated player credits to the shared Thanks page (WFA-31). An older core has no Credits module, and the
-- addon loads as before.
if type(ForeverCore.Credits) == "table" then
	ns.core.SafeCall("credits", ForeverCore.Credits.Register, "Natter Forever", ns.Credits)
end

-- Features, in declaration order, and by key. Each is { key, category, name, tooltip, default, conflicts }, plus
-- `buttonOnly` for a row that is only a button.
ns.features = {}
---@type table<string, CFFeature>
local byKey = {}
-- [key] = title of the addon already doing that feature's job, once addons have loaded.
---@type table<string, string>
local conflicted = {}
local pending, ready = {}, false

-- Declare a feature. A conflict is { addon = folder name }, the addon already doing the feature's job.
---@param feature CFFeature
function ns.Feature(feature)
	assert(not byKey[feature.key], "duplicate feature " .. feature.key)
	feature.conflicts = feature.conflicts or {}
	ns.features[#ns.features + 1] = feature
	byKey[feature.key] = feature
end

---@param feature CFFeature
---@return string?
local function FindConflict(feature)
	for _, conflict in ipairs(feature.conflicts) do
		local addon = conflict.addon
		if C_AddOns.IsAddOnLoaded(addon) then
			return C_AddOns.GetAddOnMetadata(addon, "Title") or addon
		end
	end
end

-- Re-read other addons' settings; they may have changed theirs since login.
function ns.RefreshConflicts()
	for _, feature in ipairs(ns.features) do
		local ok, title = pcall(FindConflict, feature)
		conflicted[feature.key] = ok and title or nil
	end
end

---@param key string
---@return string?
function ns.ConflictOf(key)
	return conflicted[key]
end

-- Switched on and not already handled by another addon. Checked when the feature acts, so toggles apply at once. Off
-- until PLAYER_LOGIN has read the saved settings: some events reach a feature while the world loads, before then.
---@param key string
---@return boolean
function ns.Active(key)
	assert(byKey[key], "unknown feature " .. key)
	return ns.db ~= nil and not not ns.db[key] and not conflicted[key]
end

-- The Settings variable a feature's setting is registered under.
---@param key string
---@return string
function ns.SettingVariable(key)
	assert(byKey[key], "unknown feature " .. key)
	return "NatterForever_" .. key
end

-- Run fn whenever the player changes a feature's setting.
---@param key string
---@param fn function
function ns.OnSettingChanged(key, fn)
	Settings.SetOnValueChangedCallback(ns.SettingVariable(key), function(...)
		ns.core.SafeCall("setting " .. key, fn, ...)
	end)
end

local handlers = {}
local events = CreateFrame("Frame")
-- Each handler runs through ns.core.SafeCall: one that fails is kept for /natterforever report, reaches the
-- game's error handler, and doesn't stop the rest.
events:SetScript("OnEvent", function(_, event, ...)
	for _, fn in ipairs(handlers[event]) do
		ns.core.SafeCall(event, fn, ...)
	end
end)

---@param event WowEvent
---@param fn function
function ns.On(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		events:RegisterEvent(event)
	end
	table.insert(handlers[event], fn)
end

-- Run once every addon has loaded (their saved variables are readable, so conflicts are known).
---@param fn fun()
function ns.Init(fn)
	if ready then
		ns.core.SafeCall("startup", fn)
	else
		pending[#pending + 1] = fn
	end
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
-- A load-on-demand addon can become a conflict after login.
ns.On("ADDON_LOADED", function()
	if ready then
		ns.RefreshConflicts()
	end
end)
login:SetScript("OnEvent", function()
	local db = NatterForeverDB or {}
	ns.MoveFromChatForever(db, ChatForeverDB)
	ns.ImportTweaks(db, TweaksForeverDB)
	for _, feature in ipairs(ns.features) do
		if db[feature.key] == nil then
			db[feature.key] = feature.default
		end
	end
	NatterForeverDB, ns.db = db, db
	-- Attached once the saved variables and their defaults are in: what SafeCall recorded before this line arrives
	-- with it, and a /reload keeps it. The journal and the log ring are ForeverCore's, under `errors` and `log` in
	-- this same table, which Attach makes when they are missing and merges into when an older save has them.
	ns.core.Attach(db)
	NatterForeverCharDB = NatterForeverCharDB or {}
	ns.MoveFromChatForever(NatterForeverCharDB, ChatForeverCharDB)
	ns.ImportTweaksPlayers(NatterForeverCharDB, TweaksForeverCharDB)
	if db.chatHistory then
		ns.ImportTweaksHistory(NatterForeverCharDB, TweaksForeverCharDB)
	end
	-- Protected: the conflict check reads other addons' state, and an error there must not keep the settings page and
	-- /natterforever (started below) from loading.
	ns.core.SafeCall("startup", ns.RefreshConflicts)
	ready = true
	for _, fn in ipairs(pending) do
		ns.core.SafeCall("startup", fn)
	end
	pending = nil
end)
