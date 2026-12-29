---@type string, CFNamespace
local _, ns = ...

if ns.broken then
	return
end

-- Only the standard TOC entry loads this file. The embedded core has no flavor field.
ns.isRetail = true

function ns.ChatRestricted()
	return ns.Readable(C_RestrictedActions.IsAddOnRestrictionActive(Enum.AddOnRestrictionType.Chat)) ~= false
end

-- Blizzard_Communities reads the guild as a club. Offline and mobile members
-- can have an old zone in the roster.
---@return fun(): string?, number?, string?, boolean?
function ns.GuildMembers()
	local club = not ns.ChatRestricted() and ns.Readable(C_Club.GetGuildClubId()) or nil
	local members = club and ns.Readable(C_Club.GetClubMembers(club))
	local index = 0
	return function()
		while club and members and index < #members do
			index = index + 1
			local id = ns.Readable(members[index])
			local info = id and ns.Readable(C_Club.GetMemberInfo(club, id))
			local name = info and ns.Readable(info.name)
			if info and name then
				local presence, state = ns.Readable(info.presence), Enum.ClubMemberPresence
				return name,
					ns.Readable(info.level),
					ns.Readable(info.zone),
					presence == state.Online or presence == state.Away or presence == state.Busy
			end
		end
	end
end
