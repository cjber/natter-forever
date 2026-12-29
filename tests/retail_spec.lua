-- Parse the actual load lists, including those in the packaged addon.
local loader = dofile("tools/forever_sim/loader.lua")
local file = assert(io.open("NatterForever.toc"))
local source = file:read("*a")
file:close()
local function Files(flavor)
	local toc = loader.parseToc(source, flavor)
	assert(toc.metadata.Interface == "16001, 120107")
	local files = {}
	for _, path in ipairs(toc.files) do
		files[path] = true
	end
	return files
end
local retail, forever = Files("retail"), Files("forever")
assert(retail["Core/Retail.lua"] and not forever["Core/Retail.lua"])
assert(forever["Core/Forever.lua"] and not retail["Core/Forever.lua"])
assert(retail["Data/Credits.lua"] and forever["Data/Credits.lua"], "both games load the player credits")
for path in pairs(forever) do
	if path:match("^Chat/") then
		assert(retail[path], path)
	end
end

local secret = setmetatable({}, { __index = error, __concat = error, __tostring = error, __lt = error })
local privateTable = setmetatable({}, { __index = error })
local restricted, permitted, forbidden = false, true, false
local events, hooks, filters, timers = {}, {}, {}, {}
local db, char = {}, {}
local level = 42
local function Register(t, key, fn)
	t[key] = t[key] or {}
	table.insert(t[key], fn)
end
local function Fire(event, ...)
	for _, fn in ipairs(events[event]) do
		fn(...)
	end
end
local env = setmetatable({
	NatterForeverCharDB = char,
	canaccessvalue = function(value)
		return not rawequal(value, secret)
	end,
	canaccesstable = function(value)
		assert(not rawequal(value, secret))
		return not rawequal(value, privateTable)
	end,
	Enum = {
		AddOnRestrictionType = { Chat = 5 },
		AddOnRestrictionState = { Inactive = 0 },
		ClubMemberPresence = { Online = 1, Away = 4, Busy = 5 },
		ForbiddenAspect = { ScriptBindings = 2, ScriptedInput = 64 },
	},
	C_RestrictedActions = {
		IsAddOnRestrictionActive = function(kind)
			assert(kind == 5)
			return restricted
		end,
		CheckAllowProtectedFunctions = function(_, silent)
			assert(silent)
			return permitted
		end,
	},
	C_Club = {
		GetGuildClubId = function()
			assert(not restricted)
			return 3
		end,
		GetClubMembers = function()
			return { secret, 1, 2, 3, 4, 5 }
		end,
		GetMemberInfo = function(_, id)
			assert(type(id) == "number")
			return ({
				privateTable,
				{ name = secret },
				{ name = "Reader", level = secret, zone = secret, presence = secret },
				{ name = "Away", level = level, zone = "City", presence = 4 },
				{ name = "Mobile", zone = "Stale", presence = 2 },
			})[id]
		end,
	},
	IsInGuild = function()
		return true
	end,
	GetGuildInfo = function()
		return secret
	end,
	UnitExists = function()
		return false
	end,
	UnitName = function()
		return "Self"
	end,
	Ambiguate = function(name)
		return name
	end,
	GetCVar = function()
		return secret
	end,
	SetCVar = error,
	GetPlayerInfoByGUID = function(guid)
		assert(guid == "public")
		return secret, secret, secret
	end,
	C_Container = {
		GetContainerNumSlots = function()
			return 0
		end,
	},
	C_Item = {
		GetItemIconByID = function()
			return secret
		end,
	},
	C_Timer = {
		After = function(_, fn)
			table.insert(timers, fn)
		end,
	},
	LinkUtil = {
		RegisterLinkHandler = function(key, fn)
			hooks[key] = fn
		end,
	},
	FCF_SetTemporaryWindowType = function() end,
	FCF_SetWindowName = function() end,
	hooksecurefunc = function(name, fn)
		hooks[name] = fn
	end,
	CreateAtlasMarkup = function()
		return "divider"
	end,
	time = function()
		return 10
	end,
}, { __index = _G })
env._G = env
local ns = {
	db = db,
	core = {
		SafeCall = function(_, fn, ...)
			return fn(...)
		end,
	},
	L = setmetatable({}, {
		__index = function(_, key)
			return key
		end,
	}),
	Feature = function(feature)
		assert(feature.default == false)
		db[feature.key] = true
	end,
	Active = function(key)
		return db[key]
	end,
	On = function(event, fn)
		Register(events, event, fn)
	end,
	OnSettingChanged = function(key, fn)
		Register(events, key, fn)
	end,
	Init = function(fn)
		fn()
	end,
}
for _, path in ipairs(loader.parseToc(source, "retail").files) do
	if path == "Core/Secret.lua" or path == "Core/Retail.lua" or path == "Core/Import.lua" or path:match("^Chat/") then
		setfenv(assert(loadfile(path)), env)("NatterForever", ns)
	end
end
assert(ns.isRetail and not db.chatClassColorSaved and not db.chatWhisperModeSaved)
assert(not ns.Readable(secret) and not ns.Readable(privateTable))
assert(ns.ChatClassLevels.Level("Reader") == nil and ns.ChatClassLevels.Level("Away") == 42)
level = 43
Fire("CLUB_MEMBER_UPDATED", 4, 4)
Fire("CLUB_MEMBER_ADDED", 3, secret)
assert(ns.ChatClassLevels.Level("Away") == 42)
Fire("CLUB_MEMBER_UPDATED", 3, 4)
assert(ns.ChatClassLevels.Level("Away") == 43)
level = 44
Fire("CLUB_MEMBERS_UPDATED", 3)
assert(ns.ChatClassLevels.Level("Away") == 44)
local card = ns.ChatPlayerCard
assert(card.Lines("Away")[1] == "Zone: City" and #card.Lines("Mobile") == 0)
assert(#card.Lines("Reader", { [2] = "Reader", [12] = "public" }) == 0)
assert(#card.Lines("Reader", { [2] = "Reader", [12] = secret }) == 0)
assert(ns.ChatItemIcons.Add("|Hitem:1") == "|Hitem:1")
hooks.natterforeverurl(nil, nil, privateTable)
hooks.natterforeverurl(nil, nil, { options = secret })

-- The registry can load after Natter. Delayed and immediate registrations protect the whole argument list.
local calls = 0
local function Count()
	calls = calls + 1
end
ns.Chat.Filter({ "CHAT_MSG_SAY" }, Count)
ns.Chat.NameFilter(Count)
env.ChatFrameUtil = {
	AddMessageEventFilter = function(event, fn)
		Register(filters, event, fn)
	end,
	AddSenderNameFilter = function(fn)
		Register(filters, "name", fn)
	end,
}
Fire("PLAYER_ENTERING_WORLD")
ns.Chat.Filter({ "CHAT_MSG_SAY" }, Count)
ns.Chat.NameFilter(Count)
for _, key in ipairs({ "CHAT_MSG_SAY", "name" }) do
	local list = filters[key]
	for i = #list - 1, #list do
		local fn = list[i]
		fn({}, key, secret)
		fn({}, key, "text", secret)
		fn({}, key, "text", "Reader", nil, nil, secret)
		restricted = true
		fn({}, key, "text", "Reader")
		restricted = false
		fn({}, key, "text", "Reader")
	end
end
assert(calls == 4)

-- A secret elsewhere on an otherwise readable line must prevent transformation, folding and saving.
local frame = {
	GetName = function()
		return "ChatFrame1"
	end,
	IsForbidden = function()
		return forbidden
	end,
	GetNumMessages = function()
		return 8
	end,
	GetMessageInfo = function(_, i)
		local args = { "text", "Reader", [11] = 17 }
		if i == 3 then
			args[2] = secret
		end
		if i == 4 then
			args[11] = secret
		end
		if i == 5 then
			args[12] = secret
		end
		if i == 6 then
			args[14] = secret
		end
		if i == 7 then
			args = privateTable
		end
		return i == 1 and secret or "line", i == 2 and secret or 1, 1, 1, nil, nil, nil, "CHAT_MSG_SAY", args
	end,
}
env.CHAT_FRAMES, env.ChatFrame1 = { "ChatFrame1" }, frame
env.GENERAL_CHAT_DOCK = {}
env.FCFDock_GetChatFrames = function()
	return { frame }
end
for i = 1, 8 do
	assert((ns.Chat.LineArgs(17, frame:GetMessageInfo(i)) ~= nil) == (i == 8))
end
ns.ChatHistory.Save()
local saved = char.chatHistory.ChatFrame1
assert(#saved == 1 and saved[1].text == "line" and saved[1].r == 1)
local getMessage = frame.GetMessageInfo
frame.GetMessageInfo = nil
ns.ChatHistory.Save()
assert(char.chatHistory.ChatFrame1 == saved)
frame.GetMessageInfo = getMessage
forbidden = true
ns.ChatHistory.Save()
assert(char.chatHistory.ChatFrame1 == saved)
forbidden, restricted = false, true
ns.ChatHistory.Save()
assert(char.chatHistory.ChatFrame1 == saved)
assert(ns.GuildMembers()() == nil)
restricted = false
local transforms = 0
function frame:TransformMessages(matches, replace)
	assert(not matches(self:GetMessageInfo(5)) and matches(self:GetMessageInfo(8)))
	assert(replace(self:GetMessageInfo(8)) == "short")
	transforms = transforms + 1
end
for _, blocked in ipairs({ true, false }) do
	ns.ChatShortNames.Queue(frame, 17, "line", "short")
	restricted = blocked
	table.remove(timers)()
end
assert(transforms == 1)

-- Direct whisper events bypass the message filters. Neither route may record a private conversation.
Fire("CHAT_MSG_WHISPER", secret, "Reader")
Fire("CHAT_MSG_WHISPER_INFORM", "text", "Reader", nil, secret)
Fire("CHAT_MSG_WHISPER", "text", secret)
restricted = true
Fire("CHAT_MSG_WHISPER", "text", "Reader")
assert(not char.chatPlayers)
restricted = false
Fire("CHAT_MSG_WHISPER", "text", "Reader")
assert(char.chatPlayers.reader.whispers == 1)
env.UnitExists = function()
	return true
end
env.UnitIsPlayer = env.UnitExists
env.GetNumGroupMembers = function()
	return 2
end
env.GetRealZoneText = function()
	return secret
end
env.UnitName = function(unit)
	return ({ player = "Self", party1 = secret, party2 = "Friend" })[unit]
end
ns.ChatPlayerRecord.Group()
assert(char.chatPlayers.friend.time == 10 and char.chatPlayers.friend.zone == nil)
env.UnitName = function()
	return secret
end
assert(ns.Chat.Player() == nil)

-- ChatFrameOverrides filters a whisper before routing it to one dedicated window.
local caption
env.ChatFrame1Tab = {
	SetText = function(_, text)
		caption = text
	end,
}
frame.isTemporary, frame.chatType, frame.chatTarget, frame.name = true, "WHISPER", "READER", "Reader"
hooks.FCF_SetTemporaryWindowType(frame, "WHISPER", secret)
assert(not caption)
hooks.FCF_SetTemporaryWindowType(frame, "WHISPER", "READER")
assert(not caption, "the client sets the window name")
for _, fn in ipairs(filters.CHAT_MSG_WHISPER) do
	fn(frame, "CHAT_MSG_WHISPER", "hi", "Other")
	fn(frame, "CHAT_MSG_WHISPER", "hi", "Reader", nil, secret)
	fn(frame, "CHAT_MSG_WHISPER", "hi", "Reader")
end
assert(caption == "(1) Reader")
frame.name, caption = "Updated", "Updated"
assert(hooks.FCF_SetWindowName, "a masking refresh renames the tab")
hooks.FCF_SetWindowName(frame)
table.remove(timers)()
assert(caption == "(1) Updated", "an updated display name keeps the unread count")
local function Reuse(name, target, blocked)
	restricted, frame.name, frame.chatTarget = blocked, name, target
	caption = name
	hooks.FCF_SetWindowName(frame)
	hooks.FCF_SetTemporaryWindowType(frame, "WHISPER", target)
	restricted, frame.chatTarget = false, name:upper()
	table.remove(timers)()
	assert(caption == name, "a pending rename cannot restore the previous count")
	for _, fn in ipairs(filters.CHAT_MSG_WHISPER) do
		fn(frame, "CHAT_MSG_WHISPER", "hi", name)
	end
	assert(caption == "(1) " .. name, "reused tab starts at one for " .. name .. ", got " .. caption)
end
Reuse("Other", "OTHER", true)
Reuse("Reader", secret, false)
local scripts = {}
local fresh = {
	isTemporary = true,
	chatType = "WHISPER",
	HasAnyForbiddenAspects = function()
		return false
	end,
	HookScript = function(_, script)
		scripts[script] = true
	end,
	GetNumMessages = function()
		return 0
	end,
	AddMessage = error,
}
restricted = true
hooks.FCF_SetTemporaryWindowType(fresh, "WHISPER", "Friend")
assert(scripts.OnHyperlinkEnter and scripts.OnHyperlinkLeave, "player card hooks survive chat restrictions")
restricted, db.chatWhisperUnread = true, false
Fire("chatWhisperUnread")
assert(caption == "(1) Reader")
restricted = false
Fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 0)
assert(caption == "Reader", "disabling the option during a restriction clears the old prefix once allowed")

-- A suggestion can outlive the permissions, cursor and text that produced it.
local text, cursor, aspect, written = "say [sw", 7
local box = {
	HasAnyForbiddenAspects = function(_, kind)
		return aspect == kind
	end,
	HookScript = error,
	GetText = function()
		return text
	end,
	GetCursorPosition = function()
		return cursor
	end,
	SetText = function(_, value)
		written = value
	end,
	SetCursorPosition = function(_, value)
		assert(value == #written)
	end,
	SetFocus = function()
		assert(written)
	end,
}
local function Complete()
	ns.ChatBagLinks.Complete(box, { link = "[Sword]", lower = "sword" })
end
aspect = 2
assert(not ns.Chat.CanHook(box))
aspect = 64
Complete()
aspect, permitted = nil, false
Complete()
permitted, restricted = true, true
Complete()
restricted, text = false, secret
Complete()
text, cursor = "say [sw", secret
Complete()
text, cursor = "say [ax", 7
Complete()
assert(not written)
text = "say [sw"
Complete()
assert(written == "say [Sword]")

local other = {
	chatPlayers = { friend = { time = 2, zone = secret }, [secret] = { time = 1 } },
	chatHistory = {
		ChatFrame1 = {
			{ text = "first" },
			secret,
			privateTable,
			{ text = secret },
			{ text = "private", r = secret },
			{ text = "private event", event = secret },
			{ text = "invalid event", event = { secret } },
			{ text = "last" },
		},
	},
}
local legacy = {}
ns.MoveFromChatForever(legacy, { importedFromTweaks = true, chatHistory = other.chatHistory })
local moved = legacy.chatHistory.ChatFrame1
assert(moved[1].text == "first" and moved[2] and moved[2].text == "last" and #moved == 2, "compact legacy history")
local imported = {}
ns.ImportTweaksPlayers(imported, other)
ns.ImportTweaksHistory(imported, other)
other.chatPlayers.friend.time = secret
assert(imported.chatPlayers.friend.time == 2 and imported.chatPlayers.friend.zone == nil)
local importedLines = imported.chatHistory.ChatFrame1
assert(#importedLines == 2 and importedLines[1].text == "first" and importedLines[2].text == "last")
assert(other.chatHistory == nil)

print("retail: load lists, guild, filters, history, records, whispers, links and protected input passed")
