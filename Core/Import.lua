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

-- True once this character's saved chat lines have been moved from Tweaks Forever. Kept in NatterForeverCharDB.
local HISTORY_FLAG = "movedHistoryFromTweaks"

-- This addon was first published as Chat Forever, with its saved variables in ChatForeverDB and ChatForeverCharDB.
-- Another addon uses those names, so a table counts as this addon's only when it carries FLAG, which every login of
-- the old name wrote. Copies what the new table lacks, once, and the flag stops a second copy.
local MOVED = "movedFromChatForever"

---@param db table this addon's saved variables, account or character
---@param old table<string, any>? the global the old name saved, when its addon loaded this session
function ns.MoveFromChatForever(db, old)
	if type(db) ~= "table" or db[MOVED] or type(old) ~= "table" or not old[FLAG] then
		return
	end
	for key, value in pairs(old) do
		if db[key] == nil then
			db[key] = value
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
	if type(source) == "table" then
		for _, key in ipairs(KEYS) do
			if source[key] ~= nil then
				db[key] = source[key]
			end
		end
		for _, key in ipairs(SAVED) do
			if source[key] ~= nil then
				db[key] = source[key]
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
	if char.chatPlayers == nil and type(source) == "table" and type(source.chatPlayers) == "table" then
		char.chatPlayers = source.chatPlayers
	end
	char[FLAG] = true
end

-- Move this character's saved chat lines from Tweaks Forever, so Tweaks does not replay or clear the same lines on its
-- own login. On the first move Tweaks' lines are older than anything saved here and go above it. After that, Tweaks
-- only saves lines while this addon is disabled, so its lines are newer and go below what is already saved here. The
-- flag is set on the first call for a character even when Tweaks has nothing to move, so lines found later still go
-- below this addon's own.
---@param char table this addon's per-character saved variables
---@param source table<string, any>? the other addon's per-character saved variables
function ns.ImportTweaksHistory(char, source)
	if type(char) ~= "table" then
		return
	end
	local later = char[HISTORY_FLAG]
	if type(source) == "table" and type(source.chatHistory) == "table" then
		local history = char.chatHistory or {}
		for name, lines in pairs(source.chatHistory) do
			local parts = later and { history[name] or {}, lines } or { lines, history[name] or {} }
			local merged = {}
			for _, part in ipairs(parts) do
				for _, line in ipairs(part) do
					merged[#merged + 1] = line
				end
			end
			history[name] = merged
		end
		char.chatHistory = history
		source.chatHistory = nil
	end
	char[HISTORY_FLAG] = true
end
