-- luacheck: read globals scenario ADDON
local Walk, Namespace = dofile("tests/sim/clients.lua")(scenario, ADDON)

-- Blizzard's handler runs the registered filters, routes the message and formats it for the chat frame.
local function Message(frame, event, text, id)
	frame:MessageEventHandler(
		event,
		text,
		"Reader",
		"",
		"",
		"",
		"",
		0,
		0,
		"",
		0,
		id,
		"Player-1-1234",
		0,
		false,
		nil,
		false,
		false,
		{ userID = 0 }
	)
end

Walk("Chat messages show item icons in loot", function(sim)
	sim:loadBlizzard("Blizzard_ChatFrameBase")
	sim:login()
	local ns, frame = Namespace(sim), sim.G.ChatFrame1
	sim.world.items[2589] = { name = "Linen Cloth", icon = 12345 }
	local link = "|Hitem:2589|h[Linen Cloth]|h"
	local loot = "You receive loot: " .. link
	Message(frame, "CHAT_MSG_LOOT", loot, 1)
	assert(frame:GetMessageInfo(1) == loot, "loot stays unchanged while icons are off")
	ns.db.chatItemIcons = true
	Message(frame, "CHAT_MSG_LOOT", loot, 2)
	local text = frame:GetMessageInfo(2)
	assert(text:find("|T12345:", 1, true) and text:find("|t " .. link, 1, true), "loot icon before the intact link")
end)

-- The simulator uses a Forever CVar list. Register the Retail settings and deliver the client's update event.
local function Setting(sim, key, value)
	sim.G.RegisterCVar(key, "0")
	assert(sim.G.SetCVar(key, value))
	sim:event("CVAR_UPDATE", key, value)
end

-- The native stub returns an empty string. These plain bodies have no icon or group expressions.
local function PlainText(text)
	return text
end

Walk("Chat messages keep readable whispers and follow Retail masking", function(sim)
	sim:loadBlizzard("Blizzard_ChatFrameBase")
	sim:login()
	sim.impl["C_ChatInfo.ReplaceIconAndGroupExpressions"] = PlainText
	Namespace(sim).db.chatHistory = true
	local frame = sim.G.ChatFrame1
	Message(frame, "CHAT_MSG_WHISPER", "testbody", 1)
	Message(frame, "CHAT_MSG_PARTY", "groupbody", 2)
	Message(frame, "CHAT_MSG_WHISPER_INFORM", "myreply", 3)
	sim:event("PLAYER_LOGOUT")
	sim = sim:reload()
	sim.impl["C_ChatInfo.ReplaceIconAndGroupExpressions"] = PlainText
	frame = sim.G.ChatFrame1
	local function Contains(index, text)
		return frame:GetMessageInfo(index):find(text, 1, true)
	end
	assert(Contains(1, "testbody") and Contains(2, "groupbody"), "readable history comes back")
	if sim.flavor == "forever" then
		return
	end
	Message(frame, "CHAT_MSG_WHISPER", "testbody", 4)
	Setting(sim, "streamerModeDockedChat", "0")
	Setting(sim, "whisperMessageMasking", "1")
	Setting(sim, "streamerNameMasking", "1")
	Setting(sim, "streamerMode", "1")
	assert(Contains(5, "********") and not Contains(5, "testbody"), "the live whisper is masked")
	assert(not Contains(1, "testbody"), "the restored whisper is masked")
	assert(Contains(2, "groupbody") and Contains(3, "myreply"), "group chat and replies stay readable")
	Setting(sim, "groupMessageMasking", "1")
	assert(not Contains(2, "groupbody"), "the restored group message is masked")
	Setting(sim, "streamerModeDockedChat", "1")
	assert(Contains(1, "testbody") and Contains(2, "groupbody"), "the docked chat exemption applies")
	Setting(sim, "streamerModeDockedChat", "0")
	assert(not Contains(1, "testbody"), "the docked whisper is masked again")
	sim:event("PLAYER_LOGOUT")
	local saved = sim.G.NatterForeverCharDB.chatHistory.ChatFrame1
	assert(saved[1].text:find("testbody", 1, true), "a mask does not overwrite previously saved text")
	assert(not saved[4].text:find("testbody", 1, true), "a live masked whisper saves no hidden body")

	local ns = Namespace(sim)
	local older = { chatHistory = { ChatFrame1 = { { text = "unknown" } } } }
	local incoming =
		{ chatHistory = { ChatFrame1 = { saved[1], { text = "account", event = "CHAT_MSG_BN_WHISPER_INFORM" } } } }
	ns.ImportTweaksHistory(incoming, older)
	frame:Clear()
	ns.ChatHistory.Show(frame, incoming.chatHistory.ChatFrame1)
	assert(not Contains(1, "unknown") and not Contains(2, "testbody"), "masking applies at replay too")
	assert(Contains(3, "account"), "outgoing Battle.net names have a separate setting")
	Setting(sim, "realIDNameMasking", "1")
	assert(not Contains(3, "account"), "a Battle.net name can be masked after replay")
	Setting(sim, "streamerMode", "0")
	assert(Contains(1, "unknown") and Contains(2, "testbody") and Contains(3, "account"), "unmask saved lines")
end)
