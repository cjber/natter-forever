-- luacheck: read globals scenario ADDON
-- Core flow: the player turns a chat fix on, reloads, and finds it still on with the saved value.
local Walk, Namespace = dofile("tests/sim/clients.lua")(scenario, ADDON)

Walk("A chat option survives a reload", function(sim)
	local G = sim.G
	sim:loadBlizzard("Blizzard_ChatFrameBase")
	sim:login()
	local ns = Namespace(sim)
	assert(ns.db.chatWebLinks == false, "the option starts off")
	local setting = assert(G.Settings.GetSetting(ns.SettingVariable("chatWebLinks")))
	sim:input(function()
		setting:SetValue(true)
	end)
	assert(G.NatterForeverDB.chatWebLinks == true, "the row writes the saved variable")

	sim = sim:reload()
	G = sim.G
	ns = Namespace(sim)
	assert(G.Settings.GetSetting(ns.SettingVariable("chatWebLinks")):GetValue(), "the row stays checked")
	assert(G.NatterForeverDB.chatWebLinks == true, "the saved value is the one the player chose")
	assert(G.NatterForeverDB.chatShortNames == false, "an option never turned on stays off")
	-- Exercise the saved choice through Blizzard's own chat filters after the reload.
	local url = "https://example.com"
	local function Message(guid)
		local _, text = G.ChatFrameUtil.ProcessMessageEventFilters(
			G.ChatFrame1,
			"CHAT_MSG_SAY",
			url,
			"Reader",
			nil,
			nil,
			nil,
			nil,
			nil,
			nil,
			nil,
			nil,
			17,
			guid
		)
		return text
	end
	assert(Message(nil):find("|Hnatterforeverurl:" .. url, 1, true), "a public address becomes a copy link")
	if ns.isRetail then
		assert(Message(sim.secret.wrap("private")) == url, "a private GUID leaves the whole line alone")
	end
	sim:expectNoErrors(ADDON)
end)
