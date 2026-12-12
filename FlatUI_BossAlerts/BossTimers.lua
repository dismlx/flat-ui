local _, ns = ...

local B = ns.BossAlerts
local MERGE, KEEP, MOST_SPELLS, MOST_BOSSES = 2, 6, 30, 60
local SAY_NONE = "Boss alerts: nothing learned yet. Each boss's timers start from its second pull."
local SAY_NO_FIGHT = "Boss alerts: no boss fight yet this session."
local IsSecret = ns.IsSecret

local T = {}
B.Timers = T

local function Count(n, one, many)
	return ("%d %s"):format(n, n == 1 and one or many)
end

function B.Seconds(seconds)
	local whole = math.max(0, math.floor(seconds + 0.5))
	if whole < 60 then
		return ("%ds"):format(whole)
	end
	return ("%dm %ds"):format(math.floor(whole / 60), whole % 60)
end

function B.SpellName(id)
	local spell = C_Spell
	if type(spell) == "table" and not IsSecret(spell) and type(spell.GetSpellName) == "function" then
		local name = B.Text(B.Ask(spell.GetSpellName, id))
		if name then
			return name
		end
	end
	return B.Text(B.Ask(GetSpellInfo, id))
end

local function Store(create)
	local account = type(ns.Account) == "function" and ns.Account() or nil
	if type(account) ~= "table" then
		return nil
	end
	if type(account.bossTimes) ~= "table" then
		if not create then
			return nil
		end
		account.bossTimes = {}
	end
	return account.bossTimes
end

local function Size(list)
	local n = 0
	for _ in pairs(list) do
		n = n + 1
	end
	return n
end

local function Generic(mech)
	return type(mech) == "string" and mech:find("^spell%d+$") ~= nil
end

local function Seen(entry)
	local seen = type(entry) == "table" and entry.seen or nil
	if ns.Finite(seen) then
		return seen
	end
	return -1
end

local function Stamp(store)
	local top = 0
	for _, boss in pairs(store or {}) do
		top = math.max(top, Seen(boss))
	end
	return top + 1
end

local function Staler(seen, loose, key, than)
	if loose ~= than.loose then
		return loose
	end
	if seen ~= than.seen then
		return seen < than.seen
	end
	return tostring(key) < tostring(than.key)
end

local function Room(list, most, stamp, generic)
	while Size(list) >= most do
		local drop
		for key, entry in pairs(list) do
			local seen, loose = Seen(entry), Generic(key)
			if seen < stamp and (loose or not generic) and (not drop or Staler(seen, loose, key, drop)) then
				drop = { key = key, seen = seen, loose = loose }
			end
		end
		if not drop then
			return false
		end
		list[drop.key] = nil
	end
	return true
end

local function Boss(key, stamp)
	local store = key and Store(stamp ~= nil) or nil
	if not store then
		return nil
	end
	local boss = store[key]
	if type(boss) ~= "table" or type(boss.spells) ~= "table" then
		if not stamp or (boss == nil and not Room(store, MOST_BOSSES, stamp, false)) then
			return nil
		end
		boss = { spells = {} }
		store[key] = boss
	end
	return boss
end

local function Spell(boss, mech, stamp)
	local spell = boss and boss.spells[mech]
	if type(spell) == "table" then
		spell.gaps = type(spell.gaps) == "table" and spell.gaps or {}
		spell.firsts = type(spell.firsts) == "table" and spell.firsts or {}
		return spell
	end
	if not (boss and stamp) or (spell == nil and not Room(boss.spells, MOST_SPELLS, stamp, Generic(mech))) then
		return nil
	end
	spell = { gaps = {}, firsts = {} }
	boss.spells[mech] = spell
	return spell
end

local function Named(a, b)
	local ga, gb = Generic(a), Generic(b)
	if ga ~= gb then
		return gb
	end
	return a < b
end

local function Median(list)
	local values = {}
	for _, value in ipairs(type(list) == "table" and list or {}) do
		if ns.Finite(value) and value > 0 then
			values[#values + 1] = value
		end
	end
	local n = #values
	if n == 0 then
		return nil
	end
	table.sort(values)
	if n % 2 == 1 then
		return values[(n + 1) / 2]
	end
	return (values[n / 2] + values[n / 2 + 1]) / 2
end

local function Push(list, value)
	list[#list + 1] = math.floor(value * 10 + 0.5) / 10
	while #list > KEEP do
		table.remove(list, 1)
	end
end

function T.Label(fight, mech)
	local label = fight and fight.labels[mech]
	if label then
		return label
	end
	local spell = fight and Spell(Boss(fight.key), mech)
	if spell and B.Text(spell.label) then
		return spell.label
	end
	local id = tonumber(mech:match("^spell(%d+)$"))
	return id and B.SpellName(id) or nil
end

function B.Classify(entry, fresh)
	B.Call("OnyxiaClassify", entry, fresh)
	if not entry.mech and entry.boss and entry.id then
		entry.mech, entry.mechLabel = "spell" .. entry.id, entry.label
	end
	if fresh and entry.mech then
		B.Occur(entry.mech, entry.mechLabel or entry.label, entry)
	end
end

function B.Instant(unit, id)
	local entry = { kind = "instant", unit = unit, id = id, label = B.SpellName(id), boss = unit:find("^boss") ~= nil }
	B.Classify(entry, true)
end

function B.Occur(mech, label, entry)
	local fight = B.fight
	if not fight then
		return false
	end
	local now = B.Now()
	local last = fight.times[mech]
	if last and now - last < MERGE then
		return false
	end
	if last then
		local gaps = fight.gaps[mech] or {}
		gaps[#gaps + 1] = now - last
		fight.gaps[mech] = gaps
	elseif not fight.late then
		fight.firsts[mech] = now - fight.start
	end
	fight.times[mech] = now
	if B.Text(label) and not fight.labels[mech] then
		fight.labels[mech] = label
	end
	B.Call("Mechanic", mech, entry, now)
	T.Next(fight, mech, now)
	return true
end

function T.Colour(mech)
	if mech == "breath" or mech == "fireball" or mech == "threat" then
		return mech
	end
	if mech == "knock" then
		return "threat"
	end
	return mech:match("^(nova)%d+$") or mech:match("^(ignite)%d+$") or "cast"
end

function T.Next(fight, mech, now)
	local key = "timer:" .. mech
	B.entries[key] = nil
	local spell = B.On("timers") and Spell(Boss(fight.key), mech)
	local gap = spell and Median(spell.gaps)
	if gap then
		B.entries[key] = { kind = "timer", mech = mech, label = T.Label(fight, mech) or mech, born = now, starts = now, due = now + gap,
			colour = T.Colour(mech), id = tonumber(mech:match("^spell(%d+)$")) }
	end
	B.Call("Draw")
end

function B.TimersBegin(fight)
	for key, entry in pairs(B.entries) do
		if entry.kind == "timer" then
			B.entries[key] = nil
		end
	end
	local boss = B.On("timers") and Boss(fight.key)
	if not boss then
		return
	end
	local now = B.Now()
	for mech in pairs(boss.spells) do
		local spell = Spell(boss, mech)
		local first = spell and Median(spell.firsts)
		if first and not fight.late and fight.start + first > now + 1 then
			B.entries["timer:" .. mech] = { kind = "timer", mech = mech, label = T.Label(fight, mech) or mech, born = now, starts = fight.start,
				due = fight.start + first, colour = T.Colour(mech), id = tonumber(mech:match("^spell(%d+)$")) }
		end
	end
end

function B.TimersFinish(fight)
	if fight.forgot or not fight.key then
		return
	end
	local mechs, listed = {}, {}
	for _, list in ipairs({ fight.firsts, fight.gaps }) do
		for mech in pairs(list) do
			if type(mech) == "string" and not listed[mech] then
				listed[mech] = true
				mechs[#mechs + 1] = mech
			end
		end
	end
	local stamp = Stamp(Store(false))
	local boss = Boss(fight.key, #mechs > 0 and stamp or nil)
	if not boss then
		return
	end
	boss.seen = stamp
	if fight.name then
		boss.name = fight.name
	end
	table.sort(mechs, Named)
	for _, mech in ipairs(mechs) do
		local spell = Spell(boss, mech, stamp)
		if spell then
			local first, gap = fight.firsts[mech], Median(fight.gaps[mech])
			if ns.Finite(first) then
				Push(spell.firsts, first)
			end
			if gap then
				Push(spell.gaps, gap)
			end
			spell.seen = stamp
			spell.label = fight.labels[mech] or spell.label
		end
	end
end

function B.Forget()
	local account = type(ns.Account) == "function" and ns.Account() or nil
	if type(account) == "table" then
		account.bossTimes = nil
	end
	if B.fight then
		B.fight.forgot = true
	end
	for key, entry in pairs(B.entries) do
		if entry.kind == "timer" then
			B.entries[key] = nil
		end
	end
	B.Call("Draw")
end

function B.Emote(text)
	local fight = B.fight
	if not fight then
		return
	end
	if IsSecret(text) then
		fight.hid.emotes = fight.hid.emotes + 1
		return
	end
	if type(text) ~= "string" or text == "" then
		return
	end
	if fight.onyxia and B.Call("OnyxiaBreathText", text) then
		B.Occur("breath", "Deep Breath")
	end
	for found in text:gmatch("|Hspell:(%d+)") do
		local id = tonumber(found)
		if id and not (fight.onyxia and B.Call("OnyxiaBreathId", id)) then
			B.Occur("spell" .. id, B.SpellName(id) or text:match("|Hspell:" .. found .. "[^|]*|h%[([^%]]+)%]|h"))
		end
	end
end

function B.HidLine(fight)
	if not fight then
		return nil
	end
	local hid = fight.hid
	if hid.casts + hid.targets + hid.emotes == 0 then
		return nil
	end
	local name = fight.name or "the boss"
	local when = fight == B.fight and "in this fight with" or "in the last fight with"
	return ("Boss alerts: %s %s the game hid %d of %s, %s and %s; those show only as the game draws them."):format(when, name, hid.casts,
		Count(fight.casts, "cast", "casts"), Count(hid.targets, "target", "targets"), Count(hid.emotes, "boss emote", "boss emotes"))
end

function B.Report()
	local lines, bosses = {}, {}
	for key, boss in pairs(Store(false) or {}) do
		if type(boss) == "table" and type(boss.spells) == "table" then
			local parts = {}
			for mech in pairs(boss.spells) do
				local spell = Spell(boss, mech)
				local gap, first = Median(spell and spell.gaps), Median(spell and spell.firsts)
				local label = B.Text(spell and spell.label) or T.Label(nil, mech) or mech
				if gap and first then
					parts[#parts + 1] = ("%s every %s, first at %s"):format(label, B.Seconds(gap), B.Seconds(first))
				elseif gap then
					parts[#parts + 1] = ("%s every %s"):format(label, B.Seconds(gap))
				elseif first then
					parts[#parts + 1] = ("%s first at %s"):format(label, B.Seconds(first))
				end
			end
			if #parts > 0 then
				table.sort(parts)
				bosses[#bosses + 1] = ("Boss alerts: %s: %s."):format(B.Text(boss.name) or tostring(key), table.concat(parts, "; "))
			end
		end
	end
	table.sort(bosses)
	for _, line in ipairs(bosses) do
		lines[#lines + 1] = line
	end
	if #lines == 0 then
		lines[1] = SAY_NONE
	end
	local fight = B.fight or B.last
	if not fight then
		lines[#lines + 1] = SAY_NO_FIGHT
	else
		lines[#lines + 1] = B.HidLine(fight) or ("Boss alerts: %s %s the game hid nothing from Flat UI."):format(fight == B.fight and "in this fight with"
			or "in the last fight with", fight.name or "the boss")
	end
	return lines
end
