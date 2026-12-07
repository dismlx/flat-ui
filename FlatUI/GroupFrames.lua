local _, ns = ...

local RAID_NAMES = { "^CompactPartyFrameMember%d$", "^CompactPartyFramePet%d$", "^CompactRaidGroup%dMember%d$", "^CompactRaidFrame%d+$" }

local function Path(root, ...)
	local value = root
	for index = 1, select("#", ...) do
		if value == nil or ns.IsSecret(value) or type(value) ~= "table" then
			return nil
		end
		value = value[(select(index, ...))]
	end
	if value == nil or ns.IsSecret(value) or type(value) ~= "table" then
		return nil
	end
	return value
end

function ns.PartyFrames(kind)
	local list = {}
	local pool = Path(_G.PartyFrame, "PartyMemberFramePool")
	if pool and type(pool.EnumerateActive) == "function" then
		for frame in pool:EnumerateActive() do
			if kind == "party" then
				list[#list + 1] = frame
			elseif not ns.Forbidden(frame) then
				list[#list + 1] = Path(frame, "PetFrame")
			end
		end
	end
	return list
end

function ns.IsRaidFrame(frame)
	local ok, name = pcall(frame.GetName, frame)
	if ok and not ns.IsSecret(name) and type(name) == "string" then
		for _, pattern in ipairs(RAID_NAMES) do
			if name:find(pattern) then
				return true
			end
		end
	end
	return false
end

function ns.IsGroupFrame(frame)
	if ns.Forbidden(frame) then
		return false
	end
	if ns.IsRaidFrame(frame) then
		return true
	end
	for _, kind in ipairs({ "party", "partypet" }) do
		for _, member in ipairs(ns.PartyFrames(kind)) do
			if rawequal(member, frame) then
				return true
			end
		end
	end
	return false
end
