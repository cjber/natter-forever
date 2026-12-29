---@type string, CFNamespace
local _, ns = ...

if ns.broken then
	return
end
local L = ns.L
local KEY = "chatHistory"
local Chat = ns.Chat

ns.Feature({
	key = KEY,
	category = "Chat",
	section = "Messages",
	name = "Chat history after a reload",
	tooltip = "Up to 128 lines of each chat window come back after a reload or logging out, above a Before your "
		.. "/reload line. Kept for this character only, and lines the game keeps secret are left out.",
	default = false,
	conflicts = { { addon = "Prat-3.0" }, { addon = "Chattynator" } },
})

---@class CFChatHistory
local Model = {}
ns.ChatHistory = Model

-- The client's chat frames call SetMaxLines(128), and BackFillMessage does nothing on a full frame. The combat log's
-- limit is set separately by the client and can be higher, so the cap still applies there.
local CAP = 128

-- The divider the client's own Communities chat uses for a date: a line 165 by 8 with three texels of padding, the
-- shape Blizzard_Communities gives it. Its label follows on the same line.
---@return string
function Model.Divider()
	-- art-ok: the client's own chat date line uses this atlas at 165 by 8
	return CreateAtlasMarkup("communities-chat-date-line", 165, 8, 0, 3)
end

---@param body string
---@return boolean
local function IsDivider(body)
	local divider = Model.Divider()
	return body:sub(1, #divider) == divider
end

-- The newest `CAP` lines, oldest first.
---@param lines CFChatHistoryLine[]
---@return CFChatHistoryLine[]
function Model.Keep(lines)
	if #lines <= CAP then
		return lines
	end
	local kept = {}
	for index = #lines - CAP + 1, #lines do
		kept[#kept + 1] = lines[index]
	end
	return kept
end

-- Retail's ChatFrameUtil.RefreshMaskedChatFrame revisits these events when settings or docking change.
-- Battle.net names can also be masked on outgoing whispers.
local messageMasks = {
	CHAT_MSG_WHISPER = "whisperMessageMasking",
	CHAT_MSG_BN_WHISPER = "whisperMessageMasking",
	CHAT_MSG_PARTY = "groupMessageMasking",
	CHAT_MSG_PARTY_LEADER = "groupMessageMasking",
	CHAT_MSG_RAID = "groupMessageMasking",
	CHAT_MSG_RAID_LEADER = "groupMessageMasking",
	CHAT_MSG_RAID_WARNING = "groupMessageMasking",
}

-- RefreshMaskedChatFrame changes the displayed text but keeps the argument table. Only lines we
-- restored have a previously saved copy. Never take the hidden body from a live message's arguments.
local restored = setmetatable({}, { __mode = "k" })

-- Keep the event for masking. An empty event marks a known plain line. Older saves lack the field.
local function Capture(lines, text, r, g, b, info, access, kind, event, args, ...)
	if not Chat.ReadableLine(text, r, g, b, info, access, kind, event, args, ...) or type(text) ~= "string" then
		return
	end
	if IsDivider(text) then
		return
	end
	if restored[args] then
		lines[#lines + 1] = restored[args]
		return
	end
	local line = { text = text, r = r, g = g, b = b }
	if ns.isRetail then
		line.event = event or ""
		-- GetMaskedMessageDisplayText exempts the local player's own group messages.
		if
			messageMasks[event] == "groupMessageMasking"
			and args
			and args[12]
			and args[12] == ns.Readable(UnitGUID("player"))
		then
			line.event = ""
		end
	end
	lines[#lines + 1] = line
end

-- An unavailable window is different from an empty one. Keep its previous history on logout.
---@param frame ScrollingMessageFrame
---@return CFChatHistoryLine[]?
function Model.Read(frame)
	if (ns.isRetail and ns.ChatRestricted()) or not ns.Usable(frame) then
		return nil
	end
	local lines = {}
	if not (frame.GetNumMessages and frame.GetMessageInfo) then
		if ns.isRetail then
			return nil
		end
		return lines
	end
	for index = 1, frame:GetNumMessages() do
		Capture(lines, frame:GetMessageInfo(index))
	end
	return Model.Keep(lines)
end

-- Save the docked frames now. PLAYER_LOGOUT is the last point the frames still hold their lines, on /reload as well
-- as on logging out, and saved variables are written after it.
function Model.Save()
	if not ns.Active(KEY) or (ns.isRetail and ns.ChatRestricted()) then
		return
	end
	local db = NatterForeverCharDB
	if type(db) ~= "table" then
		return
	end
	db.chatHistory = db.chatHistory or {}
	for _, frame in ipairs(Chat.Docked()) do
		local name = Chat.Name(frame)
		if name then
			local lines = Model.Read(frame)
			if lines then
				db.chatHistory[name] = #lines > 0 and lines or nil
			end
		end
	end
end

-- Saved text can contain links, names and message text in one string. Hide the entire line when any
-- applicable mask is on. A line without a source event could be either a whisper or a group message.
local function Masked(frame, event)
	local function Enabled(setting)
		return ns.Readable(ChatFrameUtil.IsMaskingEnabled(setting, frame)) ~= false
	end
	if not event and (Enabled("whisperMessageMasking") or Enabled("groupMessageMasking")) then
		return true
	end
	if messageMasks[event] and Enabled(messageMasks[event]) then
		return true
	end
	if not event or event == "CHAT_MSG_BN_WHISPER" or event == "CHAT_MSG_BN_WHISPER_INFORM" then
		return Enabled("battleTagNameMasking") or Enabled("realIDNameMasking") or Enabled("playerBattleTagNameMasking")
	end
	return false
end

local function Backfill(frame, line)
	local event = line.event
	if not ns.isRetail or (event and not messageMasks[event] and event ~= "CHAT_MSG_BN_WHISPER_INFORM") then
		frame:BackFillMessage(line.text, line.r, line.g, line.b)
		return
	end
	-- RefreshMaskedChatFrame calls the formatter with the destination frame. Use its Battle.net refresh
	-- path for unclassified lines too, retaining their stricter policy across subsequent reloads.
	local function Format(_, _, destination)
		if not ns.Usable(destination) or Masked(destination, event) then
			return "*****"
		end
		return line.text
	end
	local text = Format(nil, true, frame)
	local args = { text }
	restored[args] = line
	frame:BackFillMessage(text, line.r, line.g, line.b, nil, nil, nil, event or "CHAT_MSG_BN_WHISPER", args, Format)
end

-- Replay the saved lines above what the client already printed, skipping even the saved dividers. BackFillMessage
-- puts each line above the frame's current lines, so one divider goes in first and the saved lines after it, newest
-- first: the oldest saved line ends up at the top, then the newest saved line, then the divider, then the login and
-- current-session lines below.
---@param frame ScrollingMessageFrame
---@param lines CFChatHistoryLine[]
function Model.Show(frame, lines)
	local shown = {}
	for _, line in ipairs(lines) do
		local body = ns.Readable(line) and ns.Readable(line.text)
		if type(body) == "string" and ns.ReadableArgs(line.r, line.g, line.b, line.event) and not IsDivider(body) then
			shown[#shown + 1] = line
		end
	end
	if #shown == 0 then
		return
	end
	frame:BackFillMessage(Model.Divider() .. " " .. L["Before your /reload"], 0.5, 0.5, 0.5)
	for index = #shown, 1, -1 do
		Backfill(frame, shown[index])
	end
end

local replayed = false

-- Once per login, after the client has built its chat frames, put each docked frame's saved lines back.
function Model.Replay()
	if replayed then
		return
	end
	replayed = true
	local db = type(NatterForeverCharDB) == "table" and NatterForeverCharDB.chatHistory
	if not ns.db[KEY] then
		if type(NatterForeverCharDB) == "table" then
			NatterForeverCharDB.chatHistory = nil
		end
		return
	end
	if not ns.Active(KEY) then
		return
	end
	if type(db) ~= "table" then
		return
	end
	for _, frame in ipairs(Chat.Docked()) do
		local name = Chat.Name(frame)
		local lines = name and db[name]
		if type(lines) == "table" and #lines > 0 then
			ns.core.SafeCall("chat history", Model.Show, frame, lines)
		end
	end
end

ns.On("PLAYER_LOGOUT", Model.Save)
ns.On("PLAYER_ENTERING_WORLD", function()
	C_Timer.After(0, Model.Replay)
end)
ns.OnSettingChanged(KEY, function()
	if not ns.db[KEY] and type(NatterForeverCharDB) == "table" then
		NatterForeverCharDB.chatHistory = nil
	end
end)
