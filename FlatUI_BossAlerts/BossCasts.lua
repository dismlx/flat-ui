local _, ns = ...

local B = ns.BossAlerts
local KEY = B.KEY
local BOSSES, PLATES = 5, 40
local AGAIN = 0.25
local CAST_EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
	"UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
	"UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_TARGET" }
local ENDS = { UNIT_SPELLCAST_STOP = true, UNIT_SPELLCAST_FAILED = true, UNIT_SPELLCAST_INTERRUPTED = true, UNIT_SPELLCAST_CHANNEL_STOP = true }
local PLATE_EVENTS = { "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED" }
local IsSecret = ns.IsSecret

local C = { watchers = {}, plates = {} }
B.Casts = C

local function Present(value)
	return IsSecret(value) or value ~= nil
end
B.Present = Present

local function Watcher(unit)
	local watcher = C.watchers[unit]
	if watcher then
		return watcher
	end
	local frame = CreateFrame("Frame")
	ns.Own[frame] = true
	watcher = { unit = unit, frame = frame, wide = {}, on = false }
	frame:SetScript("OnEvent", function(_, event, who, ...)
		if watcher.wide[event] and (IsSecret(who) or who ~= unit) then
			return
		end
		ns.Try(KEY, C.Heard, watcher, event, ...)
	end)
	C.watchers[unit] = watcher
	return watcher
end

local function Hear(watcher, on)
	if watcher.on == on then
		return
	end
	watcher.on = on
	local frame = watcher.frame
	if not on then
		for _, event in ipairs(CAST_EVENTS) do
			pcall(frame.UnregisterEvent, frame, event)
		end
		watcher.wide, watcher.lastId, watcher.lastAt = {}, nil, nil
		return
	end
	for _, event in ipairs(CAST_EVENTS) do
		local done = false
		if type(frame.RegisterUnitEvent) == "function" then
			local ok, result = pcall(frame.RegisterUnitEvent, frame, event, watcher.unit)
			done = ok and (IsSecret(result) or result ~= false)
		end
		if not done and pcall(frame.RegisterEvent, frame, event) then
			watcher.wide[event] = true
		end
	end
end

local function Casting(unit)
	local ok, name = pcall(UnitCastingInfo, unit)
	if ok and Present(name) then
		return true, false
	end
	ok, name = pcall(UnitChannelInfo, unit)
	if ok and Present(name) then
		return true, true
	end
	return false, false
end

function C.Heard(watcher, event, _, spellID)
	if not B.fight then
		return
	end
	local unit = watcher.unit
	if event == "UNIT_TARGET" then
		C.Aim(unit)
	elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
		C.Read(unit, event == "UNIT_SPELLCAST_CHANNEL_START", true, spellID)
	elseif event == "UNIT_SPELLCAST_DELAYED" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
		C.Read(unit, event == "UNIT_SPELLCAST_CHANNEL_UPDATE", false, spellID)
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		C.Done(watcher, spellID)
	elseif ENDS[event] then
		C.Ended(unit)
	end
end

function C.Read(unit, channel, fresh, heardId)
	local fight = B.fight
	local read = channel and UnitChannelInfo or UnitCastingInfo
	if not fight or type(read) ~= "function" then
		return
	end
	local ok, name, display, icon, startMs, endMs, _, _, eighth, ninth = pcall(read, unit)
	if not ok or not Present(name) then
		return
	end
	local now = B.Now()
	local old = B.entries[unit]
	local spellID = ninth
	if channel then
		spellID = eighth
	end
	local entry = { kind = "cast", unit = unit, channel = channel, born = now, name = name, icon = icon,
		id = B.Id(heardId) or B.Id(spellID), label = B.Text(name) }
	if old and old.kind == "cast" and not fresh then
		entry.born, entry.sounded, entry.counted = old.born, old.sounded, old.counted
	end
	if Present(display) then
		entry.name = display
	end
	entry.label = entry.label or B.Text(display) or (entry.id and B.Call("SpellName", entry.id))
	local starts, ends = B.Id(startMs), B.Id(endMs)
	if starts and ends and ends > starts then
		entry.starts, entry.ends = starts / 1000, ends / 1000
	end
	local timed = channel and UnitChannelDuration or UnitCastingDuration
	if type(timed) == "function" then
		local got, duration = pcall(timed, unit)
		if got and Present(duration) then
			entry.duration = duration
		end
	end
	local okName, caster = pcall(UnitName, unit)
	if okName and Present(caster) then
		entry.caster = caster
	end
	entry.boss = unit:find("^boss") ~= nil
	B.entries[unit] = entry
	B.Call("Classify", entry, fresh)
	if not (entry.boss or entry.her or entry.guard or B.On("plates")) and B.Npc(unit) then
		B.entries[unit] = nil
		if old then
			B.Call("Unwarn", unit)
			B.Call("Draw")
		end
		return
	end
	if fresh then
		fight.casts = fight.casts + 1
		if IsSecret(name) then
			fight.hid.casts = fight.hid.casts + 1
		end
	end
	C.Aim(unit)
	if fresh then
		local watcher = C.watchers[unit]
		if watcher then
			watcher.lastId, watcher.lastAt = entry.id, now
		end
		B.After(AGAIN, function()
			if B.entries[unit] == entry then
				ns.Try(KEY, C.Aim, unit)
			end
		end)
	end
	B.Call("Draw")
end

function C.Tanking(unit)
	local status = B.Ask(UnitThreatSituation, "player", unit)
	if ns.Finite(status) then
		return status >= 2
	end
	return B.Tank()
end

function C.Aim(unit)
	local entry = B.entries[unit]
	local fight = B.fight
	if not entry or entry.kind ~= "cast" or not fight then
		return
	end
	local target = unit .. "target"
	entry.who, entry.aim, entry.aimSecret, entry.aimHidden = nil, nil, nil, nil
	local ok, who = pcall(UnitName, target)
	if ok and Present(who) then
		entry.who = who
	end
	local okMe, me = pcall(UnitIsUnit, target, "player")
	if okMe and IsSecret(me) then
		entry.aimSecret, entry.aimHidden = me, true
	elseif okMe and type(me) == "boolean" then
		entry.aim = me
	end
	if not entry.counted and ((ok and IsSecret(who)) or entry.aimHidden) then
		entry.counted = true
		fight.hid.targets = fight.hid.targets + 1
	end
	entry.tank = C.Tanking(unit)
	if entry.aim == true and not entry.tank and not entry.sounded then
		entry.sounded = true
		B.Sound(false)
	end
	B.Call("Aimed", entry)
end

function C.Done(watcher, spellID)
	local unit = watcher.unit
	local entry = B.entries[unit]
	local id = B.Id(spellID)
	if entry and entry.kind == "cast" and not entry.channel and id ~= nil and entry.id == id then
		B.entries[unit] = nil
		B.Call("Unwarn", unit)
		B.Call("Draw")
	end
	local now = B.Now()
	local same = id ~= nil and watcher.lastId == id and watcher.lastAt ~= nil and now - watcher.lastAt < 30
	if id and not same then
		B.Call("Instant", unit, id)
	end
end

function C.Ended(unit)
	local busy, channel = Casting(unit)
	if busy then
		C.Read(unit, channel, false)
		return
	end
	if B.entries[unit] then
		B.entries[unit] = nil
		B.Call("Unwarn", unit)
	end
	B.Call("Draw")
end

function C.Boss(unit)
	local guid = B.Text(B.Ask(UnitGUID, unit))
	local unsure, any = false, false
	for index = 1, BOSSES do
		local boss = "boss" .. index
		if B.Ask(UnitExists, boss) == true then
			any = true
			local same = B.Ask(UnitIsUnit, unit, boss)
			if same == true then
				return true
			end
			local other = guid and B.Text(B.Ask(UnitGUID, boss)) or nil
			if other and other == guid then
				return true
			end
			if same == nil and other == nil then
				unsure = true
			end
		end
	end
	return any and unsure and B.Ask(UnitIsBossMob, unit) == true
end

function C.Plate(event, unit)
	if IsSecret(unit) or type(unit) ~= "string" then
		return
	end
	if event == "NAME_PLATE_UNIT_REMOVED" then
		if C.plates[unit] then
			C.plates[unit] = nil
			Hear(Watcher(unit), false)
			if B.entries[unit] then
				B.entries[unit] = nil
				B.Call("Unwarn", unit)
				B.Call("Draw")
			end
		end
		return
	end
	if not B.fight or C.plates[unit] or not B.Hostile(unit) or C.Boss(unit) then
		return
	end
	C.plates[unit] = true
	Hear(Watcher(unit), true)
	local busy, channel = Casting(unit)
	if busy then
		C.Read(unit, channel, false)
	end
end

function B.PlatesCheck()
	for unit in pairs(C.plates) do
		if C.Boss(unit) then
			C.Plate("NAME_PLATE_UNIT_REMOVED", unit)
		end
	end
end

function B.WatchPlates(on)
	local frame = C.plateFrame
	if on and not frame then
		frame = CreateFrame("Frame")
		ns.Own[frame] = true
		frame:SetScript("OnEvent", function(_, event, unit)
			ns.Try(KEY, C.Plate, event, unit)
		end)
		C.plateFrame = frame
	end
	if not frame or C.platesOn == on then
		return
	end
	C.platesOn = on
	for _, event in ipairs(PLATE_EVENTS) do
		if on then
			pcall(frame.RegisterEvent, frame, event)
		else
			pcall(frame.UnregisterEvent, frame, event)
		end
	end
	if on then
		for index = 1, PLATES do
			local unit = "nameplate" .. index
			if B.Ask(UnitExists, unit) == true then
				C.Plate("NAME_PLATE_UNIT_ADDED", unit)
			end
		end
		return
	end
	for unit in pairs(C.plates) do
		C.Plate("NAME_PLATE_UNIT_REMOVED", unit)
	end
end

function B.WatchBosses(on)
	for index = 1, BOSSES do
		local unit = "boss" .. index
		if on or C.watchers[unit] then
			Hear(Watcher(unit), on)
		end
		if on and not B.entries[unit] then
			local busy, channel = Casting(unit)
			if busy then
				C.Read(unit, channel, false)
			end
		end
	end
end
