local _, ns = ...

local WL = {}
ns.Warlock = WL

local D = {}
WL.D = D

D.FAMILIES = {
	{ key = "corruption", kind = "dot", names = { "Corruption" }, ids = { 172, 6222, 6223, 7648, 11671, 11672, 25311 }, du = { 12, 15, 18, 18, 18, 18, 18 }, school = 32 },
	{ key = "agony", kind = "dot", group = "bane", names = { "Bane of Agony", "Curse of Agony" }, ids = { 980, 1014, 6217, 11711, 11712, 11713 }, du = 24, school = 32 },
	{ key = "doom", kind = "dot", group = "bane", names = { "Bane of Doom", "Curse of Doom" }, ids = { 603 }, du = 60, school = 32 },
	{ key = "havoc", kind = "curse", group = "bane", names = { "Bane of Havoc" }, ids = {}, du = 300 },
	{ key = "siphon", kind = "dot", names = { "Siphon Life" }, ids = { 18265, 18879, 18880, 18881 }, du = 30, school = 32 },
	{ key = "immolate", kind = "dot", names = { "Immolate" }, ids = { 348, 707, 1094, 2941, 11665, 11667, 11668, 25309 }, du = 15, school = 4 },
	{ key = "weakness", kind = "curse", group = "curse", names = { "Curse of Weakness" }, ids = { 702, 1108, 6205, 7646, 11707, 11708 }, du = 120 },
	{ key = "recklessness", kind = "curse", group = "curse", names = { "Curse of Recklessness" }, ids = { 704, 7658, 7659, 11717 }, du = 120 },
	{ key = "tongues", kind = "curse", group = "curse", names = { "Curse of Tongues" }, ids = { 1714, 11719 }, du = 30 },
	{ key = "elements", kind = "curse", group = "curse", names = { "Curse of the Elements" }, ids = { 440892, 1311676, 1311677, 1490, 11721, 11722 }, du = 300 },
	{ key = "exhaustion", kind = "curse", group = "curse", names = { "Curse of Exhaustion" }, ids = { 18223 }, du = 12 },
	{ key = "shadow", kind = "curse", group = "curse", names = { "Curse of Shadow" }, ids = {}, du = 300 },
	{ key = "drainlife", kind = "channel", names = { "Drain Life" }, ids = { 689, 699, 709, 7651, 11699, 11700 }, du = 5 },
	{ key = "drainsoul", kind = "channel", names = { "Drain Soul" }, ids = { 1120, 8288, 8289, 11675 }, du = 15 },
	{ key = "wrack", kind = "channel", names = { "Wrack" }, ids = { 1316697 }, du = 6 },
	{ key = "haunt", kind = "dot", names = { "Haunt" }, ids = {}, du = 12 },
	{ key = "unstable", kind = "dot", names = { "Unstable Affliction" }, ids = {}, du = 15 },
}

D.DEFAULT = { "corruption", "agony", "siphon", "drainlife", "drainsoul", "wrack" }

D.GROUP_WORDS = { bane = "Bane", curse = "Curse", channel = "Channel" }

D.SHARD = 6265
D.SHARD_ICON = 134075

D.STONES = {
	{ key = "healthstone", label = "Healthstone", make = { 6201, 6202, 5699, 11729, 11730 },
		items = { 19013, 19012, 9421, 19011, 19010, 5510, 19009, 19008, 5509, 19007, 19006, 5511, 19005, 19004, 5512 } },
	{ key = "soulstone", label = "Soulstone", make = { 693, 20752, 20755, 20756, 20757 }, items = { 16896, 16895, 16893, 16892, 5232 }, macro = true },
	{ key = "spellstone", label = "Spellstone", make = { 2362, 17727, 17728 }, items = { 13603, 13602, 5522 }, slot = 16 },
	{ key = "firestone", label = "Firestone", make = { 6366, 17951, 17952, 17953 }, items = { 13701, 13700, 13699, 1254 }, slot = 16 },
}

D.SUMMONS = { { id = 688, shards = 0 }, { id = 697, shards = 1 }, { id = 712, shards = 1 }, { id = 713, shards = 1 }, { id = 691, shards = 1 }, { id = 698, shards = 1 } }

D.RITUAL = { ids = { [698] = true }, names = { ["Ritual of Summoning"] = true, ["Portal of Summoning"] = true } }

D.PET_KEYS = { "Sacrifice", "Torment", "Suffering", "Seduction", "Soothing Kiss", "Lesser Invisibility", "Spell Lock", "Devour Magic", "Fire Shield", "Phase Shift" }

D.TRANCE = 17941
D.SHADOW_BOLT = 686

D.LIFE_TAP_KEY = "life tap"

D.SAMPLE = { target = "Ann", place = "The Commons, Ironforge" }

function D.ClassRows()
	local data = ns.SpellData
	local fn = type(data) == "table" and type(data.CLASS) == "table" and data.CLASS.WARLOCK
	if type(fn) ~= "function" then
		return {}
	end
	local ok, rows = pcall(fn)
	return ok and type(rows) == "table" and rows or {}
end

function D.Durations()
	if D.durations then
		return D.durations
	end
	local out = {}
	for _, row in ipairs(D.ClassRows()) do
		for _, rank in ipairs(row.ranks or {}) do
			if type(rank[1]) == "number" and type(rank.du) == "number" and rank.du > 0 then
				out[rank[1]] = rank.du / 1000
			end
		end
	end
	D.durations = out
	return out
end

function D.Extras()
	if D.extras then
		return D.extras
	end
	local known, out = {}, {}
	for _, family in ipairs(D.FAMILIES) do
		for _, name in ipairs(family.names) do
			known[name:lower()] = true
		end
	end
	for _, row in ipairs(D.ClassRows()) do
		if row.cmp == "channel" and type(row.key) == "string" and not known[row.key] then
			local ids = {}
			for _, rank in ipairs(row.ranks or {}) do
				ids[#ids + 1] = rank[1]
			end
			local word = row.key:gsub("(%a)(%a*)", function(a, b) return a:upper() .. b end)
			out[#out + 1] = { key = row.key:gsub("%s", ""), kind = "channel", names = { word }, ids = ids, du = 0, extra = true }
		end
	end
	D.extras = out
	return out
end

function D.LifeTapRanks()
	for _, row in ipairs(D.ClassRows()) do
		if row.key == D.LIFE_TAP_KEY then
			local ids = {}
			for _, rank in ipairs(row.ranks or {}) do
				table.insert(ids, 1, rank[1])
			end
			return ids
		end
	end
	return {}
end
