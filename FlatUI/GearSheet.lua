local _, ns = ...

local IsSecret, Finite = ns.IsSecret, ns.Finite

local function Index(t, key)
	return t[key]
end

local function Field(t, key)
	if t == nil or IsSecret(t) or type(t) ~= "table" then
		return nil
	end
	local ok, value = pcall(Index, t, key)
	if ok and not IsSecret(value) then
		return value
	end
	return nil
end

local function Num(value)
	if Finite(value) then
		return value
	end
	return nil
end

local function Text(value)
	if not IsSecret(value) and type(value) == "string" then
		return value
	end
	return nil
end

local function Table(value)
	if value ~= nil and not IsSecret(value) and type(value) == "table" then
		return value
	end
	return nil
end

do
	local LINES, RED_LEAST, OTHER_MOST = 60, 0.9, 0.25

	local function Call(fn, ...)
		if type(fn) ~= "function" then
			return nil, "missing"
		end
		local ok, value = pcall(fn, ...)
		if not ok then
			return nil, "refused"
		elseif IsSecret(value) then
			return nil, "withheld"
		end
		return value
	end

	local function Api(space, name)
		local fn = Field(_G[space], name)
		if type(fn) == "function" then
			return fn
		end
		return nil
	end

	local function Clean(value)
		local text = Text(value)
		if not text then
			return nil
		end
		text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		text = text:match("^%s*(.-)%s*$")
		if text == "" then
			return nil
		end
		return text
	end

	local function Red(colour)
		local r, g, b = Num(Field(colour, "r")), Num(Field(colour, "g")), Num(Field(colour, "b"))
		return r ~= nil and g ~= nil and b ~= nil and r >= RED_LEAST and g <= OTHER_MOST and b <= OTHER_MOST
	end

	function ns.ItemTipLines(given, link, slot)
		local lines = Table(given)
		if not lines then
			local data
			if slot then
				data = Call(Api("C_TooltipInfo", "GetInventoryItem"), "player", slot)
			elseif link then
				data = Call(Api("C_TooltipInfo", "GetHyperlink"), link)
			end
			lines = Table(Field(data, "lines"))
		end
		local out = {}
		for index = 1, LINES do
			local line = Table(Field(lines, index))
			if not line then
				break
			end
			out[#out + 1] = { left = Clean(Field(line, "leftText")), right = Clean(Field(line, "rightText")), kind = Num(Field(line, "type")),
				red = Red(Field(line, "leftColor")) }
		end
		return out
	end
end

do
	local K = {
		MISS = 5, CRIT = 5, PER_SKILL = 0.04, PER_LEVEL = 5, CRUSH_FROM = 15, CRUSH_PER = 2, CRUSH_LESS = 15,
		BOSS = 3, MAX_LEVEL = 60,
		ROLL = { "missed", "dodged", "parried", "blocked", "crit", "crush" },
		READS = { { "dodge", "GetDodgeChance" }, { "parry", "GetParryChance" }, { "block", "GetBlockChance" }, { "blockValue", "GetShieldBlock" },
			{ "fromAgility", "GetDodgeChanceFromAttribute" } },
	}

	local T = {
		NO_STATS = "The game has not given your stats yet.",
		NO_DEFENSE = "The game gave no defense skill, so there is no attack table to work out.",
	}

	local held = { registered = false, snap = nil, version = 0 }

	local function Global(name)
		local fn = Field(_G, name)
		if type(fn) == "function" then
			return fn
		end
		return nil
	end

	local function Api(space, name)
		local fn = Field(Field(_G, space), name)
		if type(fn) == "function" then
			return fn
		end
		return nil
	end

	local function Pack(ok, ...)
		return ok, select("#", ...), { ... }
	end

	local function Call(fn, ...)
		if type(fn) ~= "function" then
			return nil, "missing"
		end
		local ok, count, answers = Pack(pcall(fn, ...))
		if not ok then
			return nil, "refused"
		end
		for index = 1, count do
			if IsSecret(answers[index]) then
				return nil, "withheld"
			end
		end
		return answers
	end

	local function First(fn, at, ...)
		local answers, why = Call(fn, ...)
		if answers then
			return Num(answers[at])
		elseif why == "missing" then
			return nil
		end
		return false
	end

	local function Ask(fn, ...)
		if type(fn) ~= "function" then
			return nil
		end
		local ok, value = pcall(fn, ...)
		if ok then
			return value
		end
		return nil
	end

	local function Model()
		local M = ns.SpellModel
		if type(M) == "table" then
			return M
		end
		return nil
	end

	local function InCombat()
		local answers, why = Call(Global("InCombatLockdown"))
		if not answers then
			return why ~= "missing"
		end
		return answers[1] == true
	end

	local function Copy(t)
		local out = {}
		for key, value in pairs(t) do
			out[key] = value
		end
		return out
	end

	local function ReadSnapshot(stats)
		local s = {}
		local level = First(Global("UnitLevel"), 1, "player")
		local answers, why = Call(Global("UnitDefenseSkill") or Global("UnitDefense"), "player")
		if level == false or (not answers and why ~= "missing") then
			return nil
		end
		s.level = level
		local base, modifier = answers and Num(answers[1]), answers and Num(answers[2])
		s.defense = base and math.max(0, base + (modifier or 0)) or nil
		for _, read in ipairs(K.READS) do
			local value = First(Global(read[2]), 1)
			if value == false then
				return nil
			end
			s[read[1]] = value
		end
		local armor = First(Global("UnitArmor"), 2, "player")
		if armor == false then
			return nil
		end
		s.armor = armor
		answers = Call(Api("C_PaperDollInfo", "OffhandHasShield"))
		if answers and type(answers[1]) == "boolean" then
			s.shield = answers[1]
		else
			s.shield = (s.block or 0) > 0
		end
		if not s.shield then
			s.block, s.blockValue = 0, nil
		end
		local stat = Field(stats, "stat")
		s.strength, s.agility = Num(Field(stat, 1)), Num(Field(stat, 2))
		if s.fromAgility and s.agility and s.agility > 0 then
			s.perAgility = s.fromAgility * 100 / s.agility
		end
		return s
	end

	local function Same(a, b)
		if not (a and b) then
			return false
		end
		for key, value in pairs(a) do
			if b[key] ~= value then
				return false
			end
		end
		for key in pairs(b) do
			if a[key] == nil then
				return false
			end
		end
		return true
	end

	local function AfterRead(stats)
		local s = ReadSnapshot(stats)
		if s and not Same(held.snap, s) then
			held.snap, held.version = s, held.version + 1
		end
	end

	local function Register()
		if held.registered then
			return true
		end
		local M = Model()
		if not (M and type(M.AfterRead) == "function") then
			return false
		end
		held.registered = pcall(M.AfterRead, AfterRead) == true
		return held.registered
	end

	local function Snapshot()
		Register()
		local M = not held.snap and Model() or nil
		if M then
			Ask(M.Mark, "stats")
			Ask(M.Stats)
		end
		return held.snap
	end

	local function Attacker(level)
		local against = ns.Installed("chat") and ns.Get("chat.gearAgainst") or "auto"
		if against == "auto" then
			against = level >= K.MAX_LEVEL and "boss" or "level"
		end
		if against == "boss" then
			return level + K.BOSS, true
		end
		return level, false
	end

	local function Clamp(value)
		return math.max(0, math.min(100, value))
	end

	local function ArmorPct(armor, attacker)
		if not armor then
			return nil
		end
		local answers = Call(Api("C_PaperDollInfo", "GetArmorEffectiveness"), math.max(0, armor), attacker)
		local value = answers and Num(answers[1])
		return value and value * 100 or nil
	end

	local function Work(s, attacker)
		local cap, skill = s.level * K.PER_LEVEL, attacker * K.PER_LEVEL
		local diff, fall = skill - s.defense, (skill - cap) * K.PER_SKILL
		local raw = {
			missed = Clamp(K.MISS - diff * K.PER_SKILL),
			dodged = math.max(0, (s.dodge or 0) - fall),
			parried = (s.parry or 0) > 0 and math.max(0, s.parry - fall) or 0,
			blocked = (s.block or 0) > 0 and math.max(0, s.block - fall) or 0,
			crit = Clamp(K.CRIT + diff * K.PER_SKILL),
		}
		local crushing = skill - math.min(s.defense, cap)
		raw.crush = crushing >= K.CRUSH_FROM and Clamp(crushing * K.CRUSH_PER - K.CRUSH_LESS) or 0
		local t = { attacker = attacker, estimate = {}, immuneAt = skill + K.CRIT / K.PER_SKILL }
		local est = t.estimate
		est.dodged = fall ~= 0 and (s.dodge or 0) > 0
		est.parried = fall ~= 0 and (s.parry or 0) > 0
		est.blocked = (fall ~= 0 and (s.block or 0) > 0) or s.guess == true
		local left, any = 100, false
		for _, key in ipairs(K.ROLL) do
			local got = math.min(raw[key], left)
			if got < raw[key] - 1e-9 then
				est[key] = true
			end
			t[key], left = got, left - got
			any = any or est[key] == true
		end
		t.hit, est.hit = left, any
		t.armor = ArmorPct(s.armor, attacker)
		t.blockValue = s.shield and s.blockValue or nil
		return t
	end

	local S = { Model = Model, InCombat = InCombat, Copy = Copy, Register = Register, Snapshot = Snapshot, Attacker = Attacker, Work = Work }

	function S.Version()
		return held.version
	end

	function S.Sheet()
		Register()
		local M = Model()
		local stats = M and Table(Ask(M.Stats))
		local s = Snapshot()
		if not s then
			return nil, T.NO_STATS
		elseif not (s.defense and s.level) then
			return nil, T.NO_DEFENSE
		end
		local attacker, boss = Attacker(s.level)
		local secret = Call(Api("C_Secrets", "ShouldUnitStatsBeSecret"))
		local out = { snap = Copy(s), cap = s.level * K.PER_LEVEL, level = Work(s, s.level),
			old = InCombat() or (stats ~= nil and stats.old == true) or (secret ~= nil and secret[1] == true) }
		if boss then
			out.boss = Work(s, attacker)
		end
		return out
	end

	function S.Against(level)
		if not Num(level) then
			return nil, false
		end
		return Attacker(level)
	end

	function S.ArmorPct(armor, attacker)
		if not (Num(armor) and Num(attacker)) then
			return nil
		end
		return ArmorPct(armor, attacker)
	end

	ns.AvoidSheet = S
end
