-- luacheck: read globals scenario ADDON Sim
-- Core flow: a player who used the chat options in Tweaks Forever keeps the current settings once, and a later change
-- there does not overwrite them.
local Walk, Namespace = dofile("tests/sim/clients.lua")(scenario, ADDON)

Walk("Chat settings from Tweaks Forever are imported once", function(sim)
	local G = sim.G
	-- Tweaks Forever's saved table is already in the client when this addon logs in.
	G.TweaksForeverDB = {
		chatShortNames = true,
		chatItemIcons = true,
		chatFoldRepeats = false,
		chatHistory = true,
	}
	G.TweaksForeverCharDB = {
		chatHistory = { ChatFrame1 = { { text = "[Varian]: see you tomorrow", r = 1, g = 1, b = 1 } } },
	}
	sim:login()
	local ns = Namespace(sim)
	assert(ns.db.chatShortNames == true, "a switched-on option comes across")
	assert(ns.db.chatItemIcons == true, "and another one does")
	assert(ns.db.chatFoldRepeats == false, "a switched-off option stays off")
	assert(ns.db.chatWebLinks == false, "an option Tweaks never saved takes the default")
	assert(ns.db.importedFromTweaks == true, "the import is remembered")
	assert(G.NatterForeverCharDB.chatHistory, "the saved chat lines come across")
	assert(G.TweaksForeverCharDB.chatHistory == nil, "and leave Tweaks Forever")

	-- The player changes their mind in Tweaks Forever after the copy; a reload does not read it again.
	G.TweaksForeverDB.chatShortNames = false
	G.TweaksForeverDB.chatWebLinks = true
	-- A fresh client with the changed sibling settings in place before PLAYER_LOGIN.
	local saved = sim:savedState()
	sim = Sim.new({ flavor = sim.flavor })
	sim:addon(".", ADDON)
	sim:foreverCore()
	sim.G.TweaksForeverDB = G.TweaksForeverDB
	sim:login({ savedVariables = saved })
	ns = Namespace(sim)
	assert(ns.db.chatShortNames == true, "a later Tweaks change does not overwrite this addon")
	assert(ns.db.chatWebLinks == false, "a newly saved Tweaks key is not copied")
	assert(ns.db.importedFromTweaks == true, "the import happened once")
	sim:expectNoErrors(ADDON)
end)
