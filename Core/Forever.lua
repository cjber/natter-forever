---@type string, CFNamespace
local _, ns = ...

if ns.broken then
	return
end

---@return fun(): string?, number?, string?, boolean?
function ns.GuildMembers()
	local index, count = 0, GetNumGuildMembers and GetNumGuildMembers() or 0
	return function()
		while index < count do
			index = index + 1
			local name, _, _, level, _, zone, _, _, online = GetGuildRosterInfo(index)
			name = ns.Readable(name)
			if name then
				return name, ns.Readable(level), ns.Readable(zone), ns.Readable(online)
			end
		end
	end
end
