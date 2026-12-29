---@type string, CFNamespace
local _, ns = ...

if ns.broken then
	return
end

-- The feature keys whose values this addon took from Tweaks Forever while the chat options lived there, and the two
-- saved CVar values that belong to two of them. Copied once, matched by key, so a player who had an option on keeps
-- it. A key Tweaks never saved is left out and this addon's default applies.
local KEYS = {
	"chatShortNames",
	"chatClassLevels",
	"chatTimestamps",
	"chatFoldRepeats",
	"chatItemIcons",
	"chatMentions",
	"chatWebLinks",
	"chatHistory",
	"chatWhisperTabs",
	"chatWhisperUnread",
	"chatLastGrouped",
	"chatPlayerCard",
	"chatBagLinks",
}

-- The account saved values the class colour and whisper tab options keep beside their feature key.
local SAVED = { "chatClassColorSaved", "chatWhisperModeSaved" }

-- True once this addon has looked for Tweaks Forever's saved settings. Kept in NatterForeverDB.
local FLAG = "importedFromTweaks"

-- True once this character has logged in with Tweaks Forever loaded beside this addon. Kept in NatterForeverCharDB.
local HISTORY_FLAG = "movedHistoryFromTweaks"

-- This addon was first published as Chat Forever, with its saved variables in ChatForeverDB and ChatForeverCharDB.
-- Another addon uses those names, so a table counts as this addon's only when it carries FLAG, which every login of
-- the old name wrote. Copies what the new table lacks, once, and the flag stops a second copy.
local MOVED = "movedFromChatForever"

-- A loaded addon can still change the tables it saved. On Retail take a snapshot of readable
-- fields so a later write there cannot put a private value in this character's records.
local function Imported(value, visiting)
	if not ns.isRetail then
		return value
	end
	value = ns.Readable(value)
	if type(value) ~= "table" then
		return value
	end
	visiting = visiting or {}
	if visiting[value] then
		return nil
	end
	visiting[value] = true
	local copy = {}
	for key, field in pairs(value) do
		if ns.ReadableArgs(key) and (type(key) == "string" or type(key) == "number") then
			copy[key] = Imported(field, visiting)
		end
	end
	visiting[value] = nil
	return copy
end

-- Append one readable line at a time. Skipping a private line must leave no hole in the array.
local function AppendLines(merged, lines)
	for _, line in ipairs(lines) do
		if not ns.isRetail then
			merged[#merged + 1] = line
		elseif
			type(ns.Readable(line)) == "table"
			and type(ns.Readable(line.text)) == "string"
			and ns.ReadableArgs(line.r, line.g, line.b, line.event)
			and (line.event == nil or type(line.event) == "string")
		then
			merged[#merged + 1] = { text = line.text, r = line.r, g = line.g, b = line.b, event = line.event }
		end
	end
end

local function MergeHistory(history, incoming, later)
	for name, lines in pairs(incoming) do
		if type(ns.Readable(name)) == "string" and type(ns.Readable(lines)) == "table" then
			local existing = history[name] or {}
			local merged = {}
			AppendLines(merged, later and existing or lines)
			AppendLines(merged, later and lines or existing)
			history[name] = merged
		end
	end
end

---@param db table this addon's saved variables, account or character
---@param old table<string, any>? the global the old name saved, when its addon loaded this session
function ns.MoveFromChatForever(db, old)
	old = ns.Readable(old)
	if type(db) ~= "table" or db[MOVED] or type(old) ~= "table" or not ns.Readable(old[FLAG]) then
		return
	end
	for key, value in pairs(old) do
		if ns.ReadableArgs(key) and (type(key) == "string" or type(key) == "number") and db[key] == nil then
			-- The account option is a boolean. Only the character table holds per-window arrays.
			if ns.isRetail and key == "chatHistory" and type(ns.Readable(value)) == "table" then
				db.chatHistory = {}
				MergeHistory(db.chatHistory, value, false)
			else
				db[key] = Imported(value)
			end
		end
	end
	db[MOVED] = true
end

-- Copy the player's current chat settings from Tweaks Forever the first time this addon loads, then remember that the
-- copy happened so a later change there never overwrites a choice made here. A session without Tweaks Forever is a
-- no-op: there is nothing to carry and the flag still goes in, so installing Tweaks later does not import its
-- defaults over this addon's settings.
---@param db CFDatabase this addon's account saved variables
---@param source table<string, any>? the other addon's saved variables
function ns.ImportTweaks(db, source)
	if type(db) ~= "table" or db[FLAG] then
		return false
	end
	source = ns.Readable(source)
	if type(source) == "table" then
		for _, keys in ipairs({ KEYS, SAVED }) do
			for _, key in ipairs(keys) do
				local value = ns.Readable(source[key])
				if value ~= nil then
					db[key] = value
				end
			end
		end
	end
	db[FLAG] = true
	return true
end

-- Copy this character's player records (the "Grouped with you" line and the player card read them) from Tweaks
-- Forever once, the same way: a character that already has its own records, or has looked before, keeps them.
---@param char table this addon's per-character saved variables
---@param source table<string, any>? the other addon's per-character saved variables
function ns.ImportTweaksPlayers(char, source)
	if type(char) ~= "table" or char[FLAG] then
		return
	end
	source = ns.Readable(source)
	if char.chatPlayers == nil and type(source) == "table" then
		local players = Imported(source.chatPlayers)
		if type(players) == "table" then
			char.chatPlayers = players
		end
	end
	char[FLAG] = true
end

-- Move this character's saved chat lines from Tweaks Forever, so Tweaks does not replay or clear the same lines on its
-- own login. On the first move Tweaks' lines are older than anything saved here and go above it. After that, Tweaks
-- only saves lines while this addon is disabled, so its lines are newer and go below what is already saved here. The
-- flag waits for a login with Tweaks loaded: lines it saved before it was disabled are still the older ones.
---@param char table this addon's per-character saved variables
---@param source table<string, any>? the other addon's per-character saved variables
function ns.ImportTweaksHistory(char, source)
	source = ns.Readable(source)
	if type(char) ~= "table" or type(source) ~= "table" then
		return
	end
	local later = char[HISTORY_FLAG]
	local incoming = ns.Readable(source.chatHistory)
	if type(incoming) == "table" then
		local history = char.chatHistory or {}
		MergeHistory(history, incoming, later)
		char.chatHistory = history
		source.chatHistory = nil
	end
	char[HISTORY_FLAG] = true
end
