-- Settings import (Core/Import.lua, Core/Core.lua): the chat options this addon took from Tweaks Forever are copied
-- once on the first login, an absent Tweaks Forever is a no-op, and a later change there never overwrites a choice
-- made here. The defaults still fill every key the copy did not provide.

local function Load(env, ns)
	setfenv(assert(loadfile("Core/Secret.lua")), env)("NatterForever", ns)
	setfenv(assert(loadfile("Core/Import.lua")), env)("NatterForever", ns)
end

-- The module on its own: a source table copies its named keys and saves values, a missing one copies nothing, and the
-- flag stops a second read.
do
	local env = setmetatable({
		TweaksForeverDB = {
			chatShortNames = true,
			chatItemIcons = false,
			chatWhisperTabs = true,
			chatClassColorSaved = "1",
			chatWhisperModeSaved = "",
			unrelated = true,
		},
	}, { __index = _G })
	local ns = {}
	Load(env, ns)
	local db = {}
	assert(ns.ImportTweaks(db, env.TweaksForeverDB), "the first import runs")
	assert(db.chatShortNames == true and db.chatItemIcons == false, "both on and off values are copied")
	assert(db.chatWhisperTabs == true, "a switched-on option is copied")
	assert(db.chatClassColorSaved == "1" and db.chatWhisperModeSaved == "", "the saved CVar values come too")
	assert(db.unrelated == nil, "a key that did not move is not copied")
	assert(db.importedFromTweaks == true, "the import is remembered")

	env.TweaksForeverDB.chatShortNames = false
	env.TweaksForeverDB.chatWebLinks = true
	assert(not ns.ImportTweaks(db, env.TweaksForeverDB), "a later load imports nothing")
	assert(db.chatShortNames == true and db.chatWebLinks == nil, "a later change in Tweaks is not copied")

	local fresh = {}
	assert(ns.ImportTweaks(fresh, nil), "an absent Tweaks Forever still marks the first load")
	assert(next(fresh) ~= nil and fresh.importedFromTweaks == true, "and copies no setting")

	-- This character's player records come once; a later Tweaks record is not read again.
	local tweaksChar = { chatPlayers = { thrall = { grouped = 1 } } }
	local char = {}
	ns.ImportTweaksPlayers(char, tweaksChar)
	assert(char.chatPlayers.thrall.grouped == 1, "the player records are copied")
	assert(char.importedFromTweaks == true, "the character copy is remembered")
	tweaksChar.chatPlayers = { jaina = { grouped = 2 } }
	ns.ImportTweaksPlayers(char, tweaksChar)
	assert(char.chatPlayers.jaina == nil, "a later Tweaks record is not copied")
	local own = { chatPlayers = { varian = { grouped = 3 } } }
	ns.ImportTweaksPlayers(own, { chatPlayers = { thrall = {} } })
	assert(own.chatPlayers.thrall == nil and own.chatPlayers.varian, "a character's own records are kept")

	-- Saved chat lines move once from Tweaks to a character without them.
	local lines = { ChatFrame1 = { { text = "hi", r = 1, g = 1, b = 1 } } }
	local historyChar, historySource = {}, { chatHistory = lines }
	ns.ImportTweaksHistory(historyChar, historySource)
	assert(historyChar.chatHistory.ChatFrame1[1].text == "hi", "the saved chat lines move across")
	assert(historySource.chatHistory == nil, "and leave Tweaks")
	local ownHistory = { chatHistory = { ChatFrame1 = { { text = "mine", r = 1, g = 1, b = 1 } } } }
	local tweaksHistory = { chatHistory = { ChatFrame1 = { { text = "theirs", r = 1, g = 1, b = 1 } } } }
	ns.ImportTweaksHistory(ownHistory, tweaksHistory)
	local merged = ownHistory.chatHistory.ChatFrame1
	assert(#merged == 2 and merged[1].text == "theirs" and merged[2].text == "mine", "older Tweaks lines go first")
	assert(tweaksHistory.chatHistory == nil, "and leave Tweaks too")
	-- A second move finds Tweaks' later lines newer, so they go after this addon's own.
	local laterHistory = { chatHistory = { ChatFrame1 = { { text = "later", r = 1, g = 1, b = 1 } } } }
	ns.ImportTweaksHistory(ownHistory, laterHistory)
	local again = ownHistory.chatHistory.ChatFrame1
	assert(
		#again == 3 and again[1].text == "theirs" and again[2].text == "mine" and again[3].text == "later",
		"after the first move, Tweaks lines go after this addon's own"
	)
	assert(laterHistory.chatHistory == nil, "and leave Tweaks again")
	-- A login without Tweaks loaded decides nothing: lines Tweaks saved before it was disabled still go first.
	local unloaded = { chatHistory = { ChatFrame1 = { { text = "mine", r = 1, g = 1, b = 1 } } } }
	ns.ImportTweaksHistory(unloaded, nil)
	ns.ImportTweaksHistory(unloaded, { chatHistory = { ChatFrame1 = { { text = "stale", r = 1, g = 1, b = 1 } } } })
	assert(unloaded.chatHistory.ChatFrame1[1].text == "stale", "Tweaks lines from before it was disabled go first")
	-- A login with Tweaks loaded and nothing to move does: lines it saves later are newer.
	local empty = { chatHistory = { ChatFrame1 = { { text = "mine", r = 1, g = 1, b = 1 } } } }
	ns.ImportTweaksHistory(empty, {})
	ns.ImportTweaksHistory(empty, { chatHistory = { ChatFrame1 = { { text = "later", r = 1, g = 1, b = 1 } } } })
	assert(empty.chatHistory.ChatFrame1[2].text == "later", "lines Tweaks saved after a shared login go last")
end

-- Through Core/Core.lua's login: the saved variables are read before the feature defaults are filled.
do
	local events = {}
	local attached
	local env = setmetatable({
		NatterForeverDB = nil,
		TweaksForeverDB = { chatShortNames = true, chatItemIcons = false, chatClassColorSaved = "1" },
		NatterForeverCharDB = nil,
		C_AddOns = {
			IsAddOnLoaded = function()
				return false
			end,
			GetAddOnMetadata = function()
				return nil
			end,
		},
		CreateFrame = function()
			local frame = {}
			function frame.RegisterEvent()
				return true
			end
			function frame.SetScript(_, script, fn)
				if script == "OnEvent" then
					events[#events + 1] = fn
				end
			end
			return frame
		end,
		Settings = {
			SetOnValueChangedCallback = function() end,
		},
		ForeverCore = {
			Register = function()
				return {
					SafeCall = function(_, fn, ...)
						return pcall(fn, ...)
					end,
					Attach = function(db)
						attached = db
					end,
				}
			end,
		},
	}, { __index = _G })
	env._G = env
	local ns = {
		L = setmetatable({}, {
			__index = function(_, key)
				return key
			end,
		}),
	}
	-- A login as the client runs it: every addon file loads, registers its features, then PLAYER_LOGIN fires.
	local function Login()
		Load(env, ns)
		setfenv(assert(loadfile("Core/Core.lua")), env)("NatterForever", ns)
		ns.Feature({
			key = "chatShortNames",
			category = "Chat",
			section = "Names and links",
			name = "Short channel names",
			default = false,
		})
		ns.Feature({
			key = "chatItemIcons",
			category = "Chat",
			section = "Names and links",
			name = "Item icons in chat",
			default = false,
		})
		ns.Feature({
			key = "chatWebLinks",
			category = "Chat",
			section = "Names and links",
			name = "Clickable web links",
			default = false,
		})
		events[#events]({}, "PLAYER_LOGIN")
	end
	Login()

	assert(env.NatterForeverDB.chatShortNames == true, "login copies a switched-on option")
	assert(env.NatterForeverDB.chatItemIcons == false, "and keeps a switched-off one off")
	assert(env.NatterForeverDB.chatWebLinks == false, "a setting Tweaks never saved takes this addon's default")
	assert(env.NatterForeverDB.chatClassColorSaved == "1", "the saved class colour value comes with it")
	assert(env.NatterForeverDB.importedFromTweaks == true, "login remembers the import")
	assert(attached == env.NatterForeverDB, "the shared services read the same table")
	assert(type(env.NatterForeverCharDB) == "table", "the per-character table exists even when empty")

	-- A /reload keeps the saved values, and a change made in Tweaks after the copy is not read again.
	env.TweaksForeverDB.chatShortNames = false
	env.TweaksForeverDB.chatWebLinks = true
	Login()
	assert(env.NatterForeverDB.chatShortNames == true, "a later Tweaks change does not overwrite this addon")
	assert(env.NatterForeverDB.chatWebLinks == false, "and a newly saved Tweaks key is not copied")

	-- Saved settings from the first name, Chat Forever, move across once, and only when they are this addon's.
	env.NatterForeverDB = nil
	env.ChatForeverDB = { chatShortNames = true, chatWebLinks = true, importedFromTweaks = true }
	Login()
	assert(env.NatterForeverDB.chatWebLinks == true, "the old name's saved option comes across")
	assert(env.NatterForeverDB.movedFromChatForever == true, "the move is remembered")
	env.ChatForeverDB.chatWebLinks = false
	Login()
	assert(env.NatterForeverDB.chatWebLinks == true, "a later change under the old name is not copied again")
	env.NatterForeverDB = nil
	env.ChatForeverDB = { someOtherAddonsKey = true }
	Login()
	assert(env.NatterForeverDB.someOtherAddonsKey == nil, "another addon's table of the same name is left alone")

	-- A fresh install without Tweaks Forever: nothing to copy, the defaults fill in, and the first load is recorded.
	env.NatterForeverDB = nil
	env.TweaksForeverDB = nil
	Login()
	assert(env.NatterForeverDB.importedFromTweaks == true, "an absent Tweaks Forever is a no-op with the flag set")
	assert(env.NatterForeverDB.chatShortNames == false, "every option starts off")

	-- Chat history lines move across on login only while the option is on.
	env.NatterForeverDB = nil
	env.NatterForeverCharDB = nil
	local tweaksLines = { ChatFrame1 = { { text = "hi", r = 1, g = 1, b = 1 } } }
	env.TweaksForeverDB = { chatHistory = true }
	env.TweaksForeverCharDB = { chatHistory = tweaksLines }
	Login()
	assert(
		env.NatterForeverCharDB.chatHistory.ChatFrame1[1].text == "hi",
		"login moves chat history lines when the option is on"
	)
	assert(env.TweaksForeverCharDB.chatHistory == nil, "and the moved lines leave Tweaks")
	env.NatterForeverDB = nil
	env.NatterForeverCharDB = nil
	local keptLines = { ChatFrame1 = { { text = "stay", r = 1, g = 1, b = 1 } } }
	env.TweaksForeverDB = { chatHistory = false }
	env.TweaksForeverCharDB = { chatHistory = keptLines }
	Login()
	assert(env.NatterForeverCharDB.chatHistory == nil, "login does not move chat history while the option is off")
	assert(env.TweaksForeverCharDB.chatHistory == keptLines, "and Tweaks keeps its lines")
end

print("import: ok")
