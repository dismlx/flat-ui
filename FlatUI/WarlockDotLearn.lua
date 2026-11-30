local _, ns = ...

local WL = ns.Warlock
local Le = { tally = {}, untracked = {}, readable = {}, tries = 0 }
WL.Learner = Le

local K = { MIN_FACTORS = 2, RATIO_MIN = 0.5, RATIO_MAX = 2.5, WEIGHT_CAP = 20, RETRIES = 20, RETRY = 0.5 }
Le.K = K

function Le.Store()
	if not WL.IsWarlock() then
		return nil
	end
	local char = ns.Character()
	if type(char) ~= "table" then
		return nil
	end
	local store = char.warlockLearned
	if type(store) ~= "table" then
		store = {}
		char.warlockLearned = store
	end
	for _, part in ipairs({ "ticks", "weights", "immune", "over" }) do
		if type(store[part]) ~= "table" then
			store[part] = {}
		end
	end
	return store
end

function Le.Tick(key)
	if key == nil then
		return nil
	end
	local char = ns.Character()
	local store = type(char) == "table" and char.warlockLearned
	local value = type(store) == "table" and type(store.ticks) == "table" and store.ticks[key] or nil
	return ns.Finite(value) and value > 0 and value or nil
end

function Le.Count()
	local char = ns.Character()
	local store = type(char) == "table" and char.warlockLearned
	local n = 0
	for _ in pairs(type(store) == "table" and type(store.ticks) == "table" and store.ticks or {}) do
		n = n + 1
	end
	return n
end

function Le.For(dot)
	local key = dot.tickKey
	if not key then
		return nil
	end
	local t = Le.tally[key]
	if not t then
		t = { spellID = dot.spellID, name = dot.name, factors = 0, ticks = 0, descTick = dot.total / dot.totalTicks, dots = {} }
		Le.tally[key] = t
	end
	return t
end

function Le.Cast(dot)
	local t = Le.For(dot)
	if t then
		t.dots[#t.dots + 1] = dot
	end
end

function Le.Avoided(dot)
	dot.avoided = true
end

function Le.Hidden(dot, factor)
	local t = Le.For(dot)
	if t then
		t.factors = t.factors + (factor or 1)
		t.ticks = t.ticks + 1
	end
end

function Le.Readable(dot, size)
	local store = Le.Store()
	if not (store and ns.Finite(size) and size > 0) then
		return
	end
	local key = dot.tickKey
	local old, weight = store.ticks[key], math.min(store.weights[key] or 0, K.WEIGHT_CAP)
	if not old then
		weight = 0
	end
	store.ticks[key] = math.floor((((old or 0) * weight + size) / (weight + 1)) * 10 + 0.5) / 10
	store.weights[key] = weight + 1
	Le.readable[key] = true
	local t = Le.For(dot)
	if t then
		t.factors = t.factors + 1
		t.ticks = t.ticks + 1
	end
end

function Le.Take()
	local counted = { keys = Le.tally, untracked = Le.untracked, readable = Le.readable }
	Le.tally, Le.untracked, Le.readable = {}, {}, {}
	return counted
end

function Le.Skip(key, t, counted, totals)
	if t.factors < K.MIN_FACTORS then
		return true
	end
	if counted.readable[key] or #t.dots == 0 or counted.untracked[t.spellID] then
		return true
	end
	for _, dot in ipairs(t.dots) do
		if dot.ticksSeen == 0 and not dot.avoided then
			return true
		end
		if dot.directPart == nil then
			return true
		end
	end
	return totals[t.spellID] == nil
end

function Le.FromMeter(spells, counted)
	local store = Le.Store()
	if not store then
		return 0
	end
	local totals = {}
	for _, row in ipairs(spells or {}) do
		local id, amount = row.spellID, row.totalAmount
		if WL.Whole(id) and ns.Finite(amount) then
			totals[id] = amount
		end
	end
	local learned = 0
	for key, t in pairs(counted.keys) do
		if not Le.Skip(key, t, counted, totals) then
			local direct = 0
			for _, dot in ipairs(t.dots) do
				if not dot.avoided and ns.Finite(dot.directPart) then
					direct = direct + dot.directPart
				end
			end
			local ratio = totals[t.spellID] / (direct + t.descTick * t.factors)
			if ratio >= K.RATIO_MIN and ratio <= K.RATIO_MAX then
				local tick = ratio * t.descTick
				local old, weight = store.ticks[key], math.min(store.weights[key] or 0, K.WEIGHT_CAP)
				if not old then
					weight = 0
				end
				local blended = ((old or 0) * weight + tick * t.factors) / (weight + t.factors)
				store.ticks[key] = math.floor(blended * 10 + 0.5) / 10
				store.weights[key] = weight + t.factors
				learned = learned + 1
			end
		end
	end
	return learned
end

function Le.MeterNow()
	local meter = C_DamageMeter
	if type(meter) ~= "table" or type(meter.GetCombatSessionSourceFromType) ~= "function" then
		return nil, "none"
	end
	if type(meter.IsDamageMeterAvailable) == "function" then
		local ok, available = pcall(meter.IsDamageMeterAvailable)
		if ok and not ns.IsSecret(available) and available == false then
			return nil, "off"
		end
	end
	local enum = type(Enum) == "table" and Enum or {}
	local damage = type(enum.DamageMeterType) == "table" and enum.DamageMeterType.DamageDone or 0
	local current = type(enum.DamageMeterSessionType) == "table" and enum.DamageMeterSessionType.Current or 1
	local ok, rows, why = pcall(function()
		local source = meter.GetCombatSessionSourceFromType(current, damage, UnitGUID("player"))
		if ns.IsSecret(source) or type(source) ~= "table" or ns.IsSecret(source.combatSpells) or type(source.combatSpells) ~= "table" then
			return nil, "wait"
		end
		local list = source.combatSpells
		local n = #list
		if not ns.Finite(n) or n == 0 then
			return nil, "wait"
		end
		local out = {}
		for i = 1, n do
			local row = list[i]
			if type(row) == "table" and not ns.IsSecret(row) then
				if ns.IsSecret(row.totalAmount) or ns.IsSecret(row.spellID) then
					return nil, "wait"
				end
				out[#out + 1] = { spellID = row.spellID, totalAmount = row.totalAmount }
			end
		end
		return out
	end)
	if not ok then
		return nil, "unreadable"
	end
	return rows, why
end

function Le.After(counted, left)
	if WL.Fighting() then
		return
	end
	local rows, why = Le.MeterNow()
	if not rows and why == "wait" and left > 0 and C_Timer and C_Timer.After then
		C_Timer.After(K.RETRY, function()
			Le.After(counted, left - 1)
		end)
		return
	end
	if rows then
		Le.FromMeter(rows, counted)
	end
end

function Le.Fight(on)
	if on then
		return
	end
	local counted = Le.Take()
	if next(counted.keys) == nil then
		return
	end
	Le.After(counted, K.RETRIES)
end

function Le.Check()
	local char = ns.Character()
	local store = type(char) == "table" and char.warlockLearned
	local lines = {}
	for key, value in pairs(type(store) == "table" and type(store.ticks) == "table" and store.ticks or {}) do
		local name = WL.SpellName(key) or tostring(key)
		lines[#lines + 1] = ("Learned tick: %s %s."):format(name, tostring(value))
	end
	table.sort(lines)
	return lines
end
