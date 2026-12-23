-- luacheck: read globals scenario ADDON
-- Chat history against the client's real ChatFrame1: replayed lines above one divider across reloads, and the
-- frame's own 128-line limit shared by the saved lines and the divider.
local function Namespace(sim)
	local ns
	for _, entry in ipairs(sim.loader.addons) do
		if entry.name == ADDON then
			ns = entry.ns
		end
	end
	return assert(ns, "Natter Forever loaded")
end

local function Lines(frame)
	local lines = {}
	for index = 1, frame:GetNumMessages() do
		local text = frame:GetMessageInfo(index)
		lines[#lines + 1] = text
	end
	return lines
end

local function Dividers(ns, lines)
	local divider = ns.ChatHistory.Divider()
	local found = {}
	for index, text in ipairs(lines) do
		if text:sub(1, #divider) == divider then
			found[#found + 1] = index
		end
	end
	return found
end

-- Fire PLAYER_LOGOUT as the client does before /reload, so history saves before the reload carries the saved
-- variables into a fresh client.
local function Reload(sim)
	sim:event("PLAYER_LOGOUT")
	return sim:reload()
end

scenario("Chat history survives three reloads above one divider", function(sim)
	dofile("tests/sim/forever_core.lua").install(sim)
	sim:loadBlizzard("Blizzard_ChatFrameBase")
	sim:login()
	local ns = Namespace(sim)
	local G = sim.G
	ns.db.chatHistory = true
	G.ChatFrame1:AddMessage("session line 1", 1, 1, 1)
	for session = 2, 4 do
		sim = Reload(sim)
		ns = Namespace(sim)
		G = sim.G
		sim:advance(0.1)
		G.ChatFrame1:AddMessage("session line " .. session, 1, 1, 1)
		local lines = Lines(G.ChatFrame1)
		local dividers = Dividers(ns, lines)
		local divider = ns.ChatHistory.Divider()
		assert(#dividers == 1, "one divider after reload " .. (session - 1))
		assert(#lines == session + 1, "every line and one divider are present after reload " .. (session - 1))
		for index = 1, session - 1 do
			assert(lines[index] == "session line " .. index, "earlier line " .. index .. " stays above the divider")
		end
		assert(dividers[1] == session, "the divider is directly above this session's line")
		assert(lines[session]:sub(1, #divider) == divider, "the divider follows the earlier lines")
		assert(lines[session + 1] == "session line " .. session, "this session's line stays below the divider")
	end
	sim:expectNoErrors(ADDON)
end)

scenario("Chat history keeps the newest 128 lines on a full frame", function(sim)
	dofile("tests/sim/forever_core.lua").install(sim)
	sim:loadBlizzard("Blizzard_ChatFrameBase")
	sim:login()
	local ns = Namespace(sim)
	local G = sim.G
	assert(G.ChatFrame1:GetMaxLines() == 128, "the client's chat frame holds 128 lines")
	ns.db.chatHistory = true
	for index = 1, 150 do
		G.ChatFrame1:AddMessage("line " .. index, 1, 1, 1)
	end
	assert(G.ChatFrame1:GetNumMessages() == 128, "the client keeps the newest 128 lines")
	sim = Reload(sim)
	ns = Namespace(sim)
	G = sim.G
	sim:advance(0.1)
	assert(G.ChatFrame1:GetMaxLines() == 128, "the frame still holds 128 lines after reload")
	local lines = Lines(G.ChatFrame1)
	assert(#lines <= 128, "the frame holds no more than 128 lines after replay")
	local dividers = Dividers(ns, lines)
	assert(#dividers == 1, "one divider after replay")
	assert(dividers[1] == #lines, "the replayed lines are above the divider")
	assert(lines[#lines - 1] == "line 150", "the newest added line is back")
	local replayed = dividers[1] - 1
	for index = 1, replayed do
		local expected = 150 - replayed + index
		assert(lines[index] == "line " .. expected, "replayed line " .. index .. " is the next newest in order")
	end
	sim:expectNoErrors(ADDON)
end)
