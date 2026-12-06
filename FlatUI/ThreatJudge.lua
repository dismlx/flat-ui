local _, ns = ...

local KEY = "threat"
local MOST_SHARE = 999
local GREY = { 0.55, 0.55, 0.55 }
local PET = 0.7
local REARM = 5
local IsSecret = ns.IsSecret

local M = { rows = {}, known = {}, seq = 0, active = false, count = 0 }
ns.ThreatMobs = M
M.GREY = GREY

local function Opt(key)
	return ns.Get(KEY .. "." .. key)
end

local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, value = pcall(fn, ...)
	if ok and not IsSecret(value) then
		return value
	end
	return nil
end

local function Number(key, default)
	local value = Opt(key)
	return ns.Finite(value) and value or default
end

local function Count(fn, most)
	local value = Ask(fn)
	if ns.Finite(value) and value > 0 then
		return math.min(math.floor(value), most)
	end
	return 0
end

local function Roster()
	local list = {}
	local function Add(unit, pet)
		list[#list + 1] = { unit = unit, owner = unit }
		list[#list + 1] = { unit = pet, owner = unit, pet = true }
	end
	if Ask(IsInRaid) == true then
		for index = 1, Count(GetNumGroupMembers, 40) do
			Add("raid" .. index, "raidpet" .. index)
		end
	else
		Add("player", "pet")
		if Ask(IsInGroup) == true then
			for index = 1, Count(GetNumSubgroupMembers, 4) do
				Add("party" .. index, "partypet" .. index)
			end
		end
	end
	return list
end

local function Named(value)
	return IsSecret(value) or (type(value) == "string" and value ~= "")
end

local function Tanking(read)
	local tanking = read.tanking
	if not IsSecret(tanking) and type(tanking) == "boolean" then
		return tanking
	end
	if ns.Finite(read.status) then
		return read.status >= 2
	end
	return nil
end

local function ShareOf(read, me, raw)
	if raw and ns.Finite(read.raw) then
		return math.min(MOST_SHARE, math.max(0, read.raw))
	end
	if me and ns.Finite(read.value) and ns.Finite(me.value) and me.value > 0 then
		return math.min(MOST_SHARE, math.max(0, read.value / me.value * 100))
	end
	return nil
end

local function HolderShare(holder, me)
	if me and ns.Finite(holder.value) and ns.Finite(me.value) and me.value > 0 then
		return math.min(MOST_SHARE, math.max(0, holder.value / me.value * 100))
	end
	if me and ns.Finite(me.raw) and me.raw > 0 then
		return math.min(MOST_SHARE, 10000 / me.raw)
	end
	return nil
end

local function Who(read)
	local who = read.who
	local member = who.member
	local ok, name = pcall(UnitName, who.unit)
	if not ok or not Named(name) then
		name = nil
	end
	local r, g, b = ns.ClassColourOf(member.pet and member.owner or who.unit)
	if not r then
		r, g, b = GREY[1], GREY[2], GREY[3]
	elseif member.pet then
		r, g, b = r * PET, g * PET, b * PET
	end
	return { name = name, plain = not IsSecret(name) and name or nil, r = r, g = g, b = b }
end

local function Bar(share, full)
	if ns.Finite(share) then
		return math.max(0, math.min(100, 100 - share / 2))
	end
	return full
end

function M.Held(mob, me, others, calm, byValue)
	local top, share, hidden = nil, nil, false
	for _, read in ipairs(others) do
		if not (calm and read.who.tank) then
			local value = ShareOf(read, me, not byValue)
			if value == nil then
				hidden = true
			elseif share == nil or value > share then
				top, share = read, value
			end
		end
	end
	local slip = Number("slipAt", 80)
	local was = M.known[mob.key]
	if was and was.state == "slipping" then
		slip = slip - REARM
	end
	local state = "held"
	if share ~= nil and share >= slip then
		state = "slipping"
	elseif share == nil and hidden and ns.Finite(me.status) and me.status == 2 then
		state = "slipping"
	end
	mob.state, mob.share, mob.bar = state, share, Bar(share, 100)
	mob.who = top and Who(top) or nil
end

function M.Taken(mob, me, holder, calm)
	local share = HolderShare(holder, me)
	mob.state = (calm and holder.who.tank) and "theirs" or "lost"
	mob.share, mob.bar, mob.who = share, Bar(share, 0), Who(holder)
end

function M.Unclear(mob, me, others, calm)
	local top, best = nil, nil
	for _, read in ipairs(others) do
		if ns.Finite(read.value) and (best == nil or read.value > best) then
			top, best = read, read.value
		end
	end
	if me and (#others == 0 or (ns.Finite(me.value) and (best == nil or me.value >= best))) then
		M.Held(mob, me, others, calm, true)
	elseif top and (me == nil or ns.Finite(me.value)) then
		M.Taken(mob, me, top, calm)
	else
		mob.state, mob.bar = "withheld", 0
		if me and (IsSecret(me.scaled) or ns.Finite(me.scaled)) then
			mob.bar, mob.secret = me.scaled, me.scaled
		end
	end
end

function M.Judge(unit, members)
	local me, others = nil, {}
	for _, who in ipairs(members) do
		local ok, tanking, status, scaled, raw, value = pcall(UnitDetailedThreatSituation, who.unit, unit)
		if ok and (IsSecret(status) or status ~= nil) then
			local read = { who = who, tanking = tanking, status = status, scaled = scaled, raw = raw, value = value }
			if who.me then
				me = read
			else
				others[#others + 1] = read
			end
		end
	end
	if me == nil and #others == 0 then
		return nil
	end
	local ok, name = pcall(UnitName, unit)
	if not ok or not Named(name) then
		name = nil
	end
	local okMark, marker = pcall(GetRaidTargetIndex, unit)
	if not okMark then
		marker = nil
	end
	local mob = { unit = unit, key = Ask(UnitGUID, unit) or unit, target = Ask(UnitIsUnit, unit, "target") == true }
	mob.name, mob.marker = name, marker
	local calm = Opt("otherTanks") ~= false
	local mine = me and Tanking(me)
	local holder
	if mine ~= true then
		for _, read in ipairs(others) do
			if Tanking(read) == true then
				holder = read
				break
			end
		end
	end
	if mine == true then
		M.Held(mob, me, others, calm, false)
	elseif holder then
		M.Taken(mob, me, holder, calm)
	else
		M.Unclear(mob, me, others, calm)
	end
	return mob
end

function M.Members()
	local list = {}
	local calm = Opt("otherTanks") ~= false
	for _, member in ipairs(Roster()) do
		if Ask(UnitExists, member.unit) == true then
			local own = member.pet and Ask(UnitIsUnit, member.owner, "player") == true
			if not own then
				local me = not member.pet and Ask(UnitIsUnit, member.unit, "player") == true
				local who = { unit = member.unit, member = member, me = me }
				who.tank = calm and not me and ns.ThreatOtherTank({ member = member }) == true
				list[#list + 1] = who
			end
		end
	end
	return list
end

local function Assigned(assignment, unit)
	if type(GetPartyAssignment) ~= "function" then
		return false
	end
	local ok, yes = pcall(GetPartyAssignment, assignment, unit)
	return ok and not IsSecret(yes) and yes ~= nil and yes ~= false
end

function ns.ThreatOtherTank(entry)
	if entry and entry.sample then
		return entry.sample[1] == "Tank"
	end
	local member = entry and entry.member
	if not member or entry.me or member.pet or type(member.unit) ~= "string" then
		return false
	end
	local unit = member.unit
	if Ask(UnitGroupRolesAssigned, unit) == "TANK" or Assigned("MAINTANK", unit) then
		return true
	end
	return Ask(IsInRaid) ~= true and Ask(UnitHasEffectivelyTankAura, unit) == true
end

M.Named, M.Bar = Named, Bar
