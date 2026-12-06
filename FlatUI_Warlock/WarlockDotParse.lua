local _, ns = ...

local WL = ns.Warlock
local Parse = {}
WL.Parse = Parse

Parse.KNOWN_TICK_INTERVALS = { ["Curse of Agony"] = 2, ["Bane of Agony"] = 2 }

local AGONY = { 0.5, 0.5, 0.5, 0.5, 1, 1, 1, 1, 1.5, 1.5, 1.5, 1.5 }
Parse.TICK_SHAPES = { ["Bane of Agony"] = AGONY, ["Curse of Agony"] = AGONY }

Parse.SCHOOL_BY_NAME = { ["Siphon Life"] = 32, ["Corruption"] = 32 }

Parse.IGNORED_SPELLS = {
	["Rain of Fire"] = true, ["Hellfire"] = true, ["Drain Life"] = true, ["Drain Soul"] = true, ["Drain Mana"] = true,
	["Health Funnel"] = true, ["Wrack"] = true,
}

Parse.PROJECTILE_DOTS = {}

Parse.SCHOOL_MASKS = { Physical = 1, Holy = 2, Fire = 4, Nature = 8, Frost = 16, Shadow = 32, Arcane = 64 }

Parse.AVOIDED_ACTIONS = { MISS = true, DODGE = true, PARRY = true, EVADE = true, IMMUNE = true, DEFLECT = true, RESIST = true, REFLECT = true }

Parse.MELEE_ONLY_AVOIDS = { DODGE = true, PARRY = true, DEFLECT = true }

function Parse.SchoolFromWords(words)
	local school = Parse.SCHOOL_MASKS.Physical
	for word in words:gmatch("%a+") do
		if Parse.SCHOOL_MASKS[word] then
			school = Parse.SCHOOL_MASKS[word]
		end
	end
	return school
end

function Parse.PlainNumbers(desc)
	for _ = 1, 2 do
		desc = desc:gsub("(%d),(%d%d%d)%f[^%d]", "%1%2")
	end
	return desc
end

function Parse.Dot(desc)
	if type(desc) ~= "string" or ns.IsSecret(desc) then
		return nil
	end
	desc = Parse.PlainNumbers(desc)
	if desc:find("^Heals") then
		return nil
	end
	local total, school, duration
	for amount, words, secs in desc:gmatch("(%d+)%s*([%a ]-)%s*damage over (%d+%.?%d*) sec") do
		total, school, duration = tonumber(amount), Parse.SchoolFromWords(words), tonumber(secs)
	end
	if total and duration and duration > 0 then
		return total, school, duration
	end
	local amount, words, every = desc:match("(%d+)%s*([%a ]-)%s*damage every (%d+%.?%d*) sec")
	if not amount then
		amount, every = desc:match("(%d+) health.-every (%d+%.?%d*) sec")
		words = ""
	end
	local lasts = desc:match("[Ll]asts (%d+%.?%d*) sec")
	if amount and every and lasts then
		every, lasts = tonumber(every), tonumber(lasts)
		if every > 0 and lasts > 0 then
			return tonumber(amount) * math.floor(lasts / every + 0.5), Parse.SchoolFromWords(words), lasts, every
		end
	end
	return nil
end

function Parse.Upfront(head)
	local lo, hi = head:match("(%d+) to (%d+)")
	if lo then
		return (tonumber(lo) + tonumber(hi)) / 2
	end
	return tonumber(head:match("(%d+)[^%d]-damage")) or 0
end

function Parse.Direct(desc)
	if type(desc) ~= "string" or ns.IsSecret(desc) then
		return nil
	end
	if not (desc:find("damage") or desc:find("health")) then
		return nil
	end
	desc = Parse.PlainNumbers(desc)
	local at
	for found in desc:gmatch("()%d+[%a ]-damage over %d") do
		at = found
	end
	if not at then
		return 0
	end
	return Parse.Upfront(desc:sub(1, at - 1))
end

function Parse.Spell(spellID)
	local spell = C_Spell
	if not (WL.Whole(spellID) and type(spell) == "table") then
		return nil
	end
	local name = WL.SpellName(spellID)
	if not name or Parse.IGNORED_SPELLS[name] then
		return nil
	end
	local desc = WL.Ask(spell.GetSpellDescription, spellID)
	local total, school, duration, interval = Parse.Dot(desc)
	if not total then
		return nil
	end
	school = Parse.SCHOOL_BY_NAME[name] or school
	interval = interval or Parse.KNOWN_TICK_INTERVALS[name] or 3
	return { name = name, spellID = spellID, total = total, school = school, duration = duration, interval = interval,
		shape = Parse.TICK_SHAPES[name], direct = Parse.Direct(desc), projectile = Parse.PROJECTILE_DOTS[name] }
end
