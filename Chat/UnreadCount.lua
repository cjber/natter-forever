---@type string, CFNamespace
local _, ns = ...

if ns.broken then
	return
end

local L = ns.L
local KEY = "chatWhisperUnread"
local Chat = ns.Chat

ns.Feature({
	key = KEY,
	category = "Chat",
	section = "Whispers",
	name = "Unread whispers on tabs",
	tooltip = "A whisper tab you are not reading shows how many whispers have arrived since you last opened it, "
		.. "before the player's name, such as (3) Thrall. The game's own glow marks a new whisper as before.",
	default = false,
	conflicts = { { addon = "WIM" }, { addon = "Prat-3.0" } },
})

local Model = {}

-- [frame] = whispers received since its tab was last selected. Only a window that is not the dock's selected one
-- keeps a count, so the number is always about something the player has not read yet.
---@type table<ScrollingMessageFrame, integer>
local counts = {}

-- The tab text: the count, then the client's own name for the window, so a long name is what the tab cuts off and
-- never the count. The name is read from the frame each time so a reused window and a renamed partner keep the
-- client's name. The tab keeps the width the client gave it: a
-- whisper tab's name may be a secret value, so FCF_SetWindowName and FCFDock_UpdateTabs size it from a fixed set of
-- widths with FCF_SetTabFixedWidth, never from its text. Measuring the text here to widen the tab would leak the
-- name's width and leave the dock's next tab at its old position.
---@param frame ScrollingMessageFrame
function Model.Render(frame)
	if ns.isRetail and (ns.ChatRestricted() or not ns.Usable(frame)) then
		return
	end
	local tab = Chat.Tab(frame)
	local name = ns.Readable(frame.name)
	if not (tab and ns.Usable(tab) and tab.SetText and type(name) == "string" and name ~= "") then
		return
	end
	local count = counts[frame]
	tab:SetText(count and count > 0 and L["(%d) %s"]:format(count, name) or name)
	if count == 0 then
		counts[frame] = nil
	end
end

-- The tab is being read: forget its count and put the client's name back.
---@param frame ScrollingMessageFrame
function Model.Clear(frame)
	if counts[frame] == nil then
		return
	end
	-- Zero keeps a pending clear if Retail cannot restore the tab label yet.
	counts[frame] = 0
	Model.Render(frame)
end

if ns.isRetail then
	-- The event also fires before restrictions start. Its state distinguishes that from the end.
	ns.On("ADDON_RESTRICTION_STATE_CHANGED", function(kind, state)
		if kind == Enum.AddOnRestrictionType.Chat and state == Enum.AddOnRestrictionState.Inactive then
			for frame in pairs(counts) do
				Model.Render(frame)
			end
		end
	end)
end

-- Both clients run filters before checking a window's private message targets.
local function Filter(frame, event, _, sender)
	if not ns.Active(KEY) or not Chat.IsWhisperWindow(frame) or frame == Chat.SelectedWindow() then
		return
	end
	local target = ns.Readable(frame.chatTarget)
	sender = ns.Readable(sender)
	if event ~= "CHAT_MSG_" .. frame.chatType or type(target) ~= "string" or type(sender) ~= "string" then
		return
	end
	if target:lower() == sender:lower() then
		counts[frame] = (counts[frame] or 0) + 1
		Model.Render(frame)
	end
end

ns.OnSettingChanged(KEY, function()
	if ns.Active(KEY) then
		return
	end
	for frame in pairs(counts) do
		Model.Clear(frame)
	end
end)

ns.Init(function()
	Chat.Filter(Chat.WHISPER_EVENTS, Filter)
	-- FCF_SetWindowName already gave the reused tab its new label.
	Chat.OnTemporaryWindow(function(frame)
		counts[frame] = nil
	end)
	-- Retail rewrites the tab name when masking changes. Wait until a possible frame reuse
	-- has cleared the count before adding it to the new display name.
	if ns.isRetail and type(FCF_SetWindowName) == "function" then
		hooksecurefunc("FCF_SetWindowName", function(frame)
			if ns.Usable(frame) and counts[frame] then
				C_Timer.After(0, function()
					if counts[frame] then
						Model.Render(frame)
					end
				end)
			end
		end)
	end
	-- A tab click, the overflow list and gamepad navigation all select through the dock.
	if type(FCFDock_SelectWindow) == "function" then
		hooksecurefunc("FCFDock_SelectWindow", function(_, frame)
			if ns.Active(KEY) and ns.Usable(frame) and frame == Chat.SelectedWindow() then
				Model.Clear(frame)
			end
		end)
	end
end)
