local _, ns = ...

local WL = ns.Warlock
local Tr = { ledger = {}, sent = {}, recent = {}, dots = {}, casting = nil, elapsed = 0, hits = {}, immune = {} }
WL.Track = Tr

local K = {
	TICK_WINDOW = 0.45, TICK_WINDOW_ANCHORED = 0.25, MISSED_TICKS = 2, IMMUNE_DROPS = 2, AVOID_WINDOW = 0.4, AVOID_BEFORE = 0.25, LINGER = 0.45,
	SENT_KEEP = 10, HOUSEKEEP = 0.1, TICK_TOLERANCE = 0.25, FIRST_TOLERANCE = 0.3, CRIT_MIN = 1.3, CRIT_MAX = 2.3, PLATES = 40,
	STATUS = "Warlock: DoT damage band: %d %s tracked on %d %s; %d tick %s learned.",
}
Tr.K = K

local function Ask(fn, ...)
	return WL.Ask(fn, ...)
end

function Tr.PlateToken(unit)
	if type(unit) == "string" and unit:match("^nameplate%d+$") then
		return unit
	end
	local plates = C_NamePlate
	if type(plates) ~= "table" or type(plates.GetNamePlateForUnit) ~= "function" then
		return nil
	end
	local ok, plate = pcall(plates.GetNamePlateForUnit, unit)
	if not ok or ns.IsSecret(plate) or type(plate) ~= "table" then
		return nil
	end
	local token = plate.namePlateUnitToken
	if not WL.Text(token) then
		local frame = plate.UnitFrame
		token = type(frame) == "table" and not ns.IsSecret(frame) and frame.unit or nil
	end
	if not WL.Text(token) or not token:match("^nameplate%d+$") then
		return nil
	end
	return token
end

function Tr.UnitKey(unit)
	local guid = Ask(UnitGUID, unit)
	if WL.Text(guid) then
		return guid
	end
	local token = Tr.PlateToken(unit)
	if token then
		return "plate:" .. token
	end
	if unit == "target" then
		return "target"
	end
	return nil
end

function Tr.Duration(spellID, family)
	local du = WL.D.Durations()[spellID]
	if ns.Finite(du) and du > 0 then
		return du
	end
	local seen = WL.Panel and WL.Panel.seen and WL.Panel.seen[family.key]
	if ns.Finite(seen) and seen > 0 then
		return seen
	end
	if type(family.du) == "table" then
		for index, id in ipairs(family.ids) do
			if id == spellID and ns.Finite(family.du[index]) then
				return family.du[index]
			end
		end
		return family.du[#family.du]
	end
	return ns.Finite(family.du) and family.du > 0 and family.du or nil
end

function Tr.Seed(found)
	local key = Tr.UnitKey("target")
	if not key then
		return
	end
	local entry = {}
	for familyKey, info in pairs(found) do
		if ns.Finite(info.expires) then
			entry[familyKey] = info.expires
		end
	end
	Tr.ledger[key] = entry
end

function Tr.Prune(key, now)
	local entry = Tr.ledger[key]
	if not entry then
		return nil
	end
	for familyKey, expires in pairs(entry) do
		if expires + K.LINGER < now then
			entry[familyKey] = nil
		end
	end
	return entry
end

function Tr.LedgerFor(unit)
	local key = Tr.UnitKey(unit)
	if not key then
		return {}
	end
	local out = {}
	for familyKey, expires in pairs(Tr.Prune(key, WL.Now()) or {}) do
		out[familyKey] = expires
	end
	return out
end

function Tr.Dropped(key, familyKey)
	local entry = Tr.ledger[key]
	if entry then
		entry[familyKey] = nil
	end
end

function Tr.Sent(unit, target, castGUID, spellID)
	local now = WL.Now()
	for guid, info in pairs(Tr.sent) do
		if now - info.at > K.SENT_KEEP then
			Tr.sent[guid] = nil
		end
	end
	if not WL.Text(castGUID) then
		return
	end
	local key
	if WL.Text(target) then
		local named = Ask(UnitName, "target")
		if not WL.Text(named) or named == target or target:match("^" .. named:gsub("%p", "%%%0") .. "%-") then
			key = Tr.UnitKey("target")
		else
			local focus = Ask(UnitName, "focus")
			if WL.Text(focus) and focus == target then
				key = Tr.UnitKey("focus")
			end
		end
	else
		key = Tr.UnitKey("target")
	end
	Tr.sent[castGUID] = { key = key, at = now, spell = WL.Whole(spellID) and spellID or nil }
end

function Tr.Succeeded(unit, castGUID, spellID)
	if not (WL.Text(castGUID) and WL.Whole(spellID)) then
		return
	end
	local sent = Tr.sent[castGUID]
	Tr.sent[castGUID] = nil
	if not (sent and sent.key) then
		return
	end
	local now = WL.Now()
	local family = WL.FamilyOfId(spellID)
	if family and family.kind ~= "channel" then
		local duration = Tr.Duration(spellID, family)
		if duration then
			local entry = Tr.ledger[sent.key] or {}
			Tr.ledger[sent.key] = entry
			local previous = entry[family.key]
			if family.group then
				for otherKey in pairs(entry) do
					local other = WL.Family(otherKey)
					if other and other.key ~= family.key and other.group == family.group then
						entry[otherKey] = nil
					end
				end
			end
			entry[family.key] = now + duration
			Tr.recent[#Tr.recent + 1] = { key = sent.key, family = family.key, at = now, previous = previous, school = family.school }
		end
	end
	Tr.NewDot(sent.key, spellID, now)
	Tr.casting = nil
end

function Tr.CastStart(unit, castGUID, spellID)
	if not WL.Whole(spellID) then
		return
	end
	Tr.casting = { spellID = spellID, at = WL.Now(), guid = castGUID }
end

function Tr.CastEnd()
	Tr.casting = nil
end

function Tr.ExpectedTick(dot)
	if dot.normalTicks > 0 then
		return dot.tickSum / dot.normalTicks
	end
	local learned = WL.Learner and WL.Learner.Tick and WL.Learner.Tick(dot.tickKey)
	return dot.learnedAtApply or learned or (dot.total / dot.totalTicks)
end

function Tr.Shape(dot, number)
	local shape = dot.shape
	if not shape then
		return 1
	end
	local i = math.ceil(math.min(math.max(number, 1), dot.totalTicks) / dot.totalTicks * #shape)
	return shape[math.max(1, math.min(i, #shape))]
end

function Tr.NewDot(key, spellID, now)
	local info = WL.Parse and WL.Parse.Spell(spellID)
	if not info then
		return
	end
	local npc = key:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
	local immuneKey = npc and (info.name .. ":" .. npc) or nil
	local totalTicks = math.max(1, math.floor(info.duration / info.interval + 0.5))
	local learned = WL.Learner and WL.Learner.Tick and WL.Learner.Tick(spellID)
	local dot = { spellID = spellID, name = info.name, school = info.school, total = info.total, duration = info.duration, interval = info.interval,
		totalTicks = totalTicks, shape = info.shape, appliedAt = now, expiresAt = now + info.duration, nextTickAt = now + info.interval,
		ticksSeen = 0, missed = 0, normalTicks = 0, tickSum = 0, tickKey = spellID, learnedAtApply = learned, directPart = info.direct,
		immuneKey = immuneKey, travel = info.projectile and 1.5 or 0 }
	if immuneKey and (Tr.immune[immuneKey] or 0) >= K.IMMUNE_DROPS then
		dot.doubtful = true
	end
	local dots = Tr.dots[key] or {}
	Tr.dots[key] = dots
	dot.previous = dots[info.name]
	dots[info.name] = dot
	Tr.lastCast = { key = key, name = info.name, at = now, school = info.school }
	if WL.Learner and WL.Learner.Cast then
		pcall(WL.Learner.Cast, dot)
	end
	if WL.Marker and WL.Marker.Landed then
		pcall(WL.Marker.Landed, key, info.school)
	end
	Tr.Wake()
end

function Tr.Melee(action)
	return WL.Parse ~= nil and WL.Parse.MELEE_ONLY_AVOIDS[action] == true
end

function Tr.Avoided(key, action, school, now)
	for index = #Tr.recent, 1, -1 do
		local r = Tr.recent[index]
		if now - r.at > K.AVOID_WINDOW + 1 then
			table.remove(Tr.recent, index)
		elseif r.key == key and now - r.at <= K.AVOID_WINDOW and now - r.at >= -K.AVOID_BEFORE then
			local family = WL.Family(r.family)
			local spellSchool = family and family.school
			if not (Tr.Melee(action) and spellSchool and spellSchool ~= 1) then
				local entry = Tr.ledger[key]
				if entry then
					entry[r.family] = r.previous
				end
				table.remove(Tr.recent, index)
				break
			end
		end
	end
	local last = Tr.lastCast
	if not (last and last.key == key and now - last.at <= K.AVOID_WINDOW) then
		return
	end
	local dots = Tr.dots[key]
	local dot = dots and dots[last.name]
	if not dot or dot.ticksSeen > 0 then
		return
	end
	if Tr.Melee(action) and dot.school ~= 1 then
		return
	end
	if ns.Finite(school) and school ~= dot.school and action ~= "IMMUNE" then
		dot.doubtful = true
		return
	end
	dot.avoided = true
	dots[last.name] = dot.previous
	if WL.Learner and WL.Learner.Avoided then
		pcall(WL.Learner.Avoided, dot)
	end
	Tr.lastCast = nil
end

function Tr.Plausible(dot, amount, crit)
	local expected = Tr.ExpectedTick(dot)
	if not ns.Finite(expected) or expected <= 0 then
		return true
	end
	if crit then
		local ratio = amount / expected
		return ratio >= K.CRIT_MIN and ratio <= K.CRIT_MAX
	end
	local tolerance = dot.normalTicks > 0 and K.TICK_TOLERANCE or K.FIRST_TOLERANCE
	return math.abs(amount - expected) <= math.max(1, expected * tolerance)
end

function Tr.Tick(key, school, amount, crit, now)
	local dots = Tr.dots[key]
	if not dots then
		return
	end
	local best, gap
	for _, dot in pairs(dots) do
		if dot.school == school then
			local window = dot.ticksSeen > 0 and K.TICK_WINDOW_ANCHORED or K.TICK_WINDOW
			local late = dot.ticksSeen == 0 and dot.travel or 0
			local off = now - dot.nextTickAt
			if off >= -window and off <= window + late and (not gap or math.abs(off) < gap) then
				if not ns.Finite(amount) or Tr.Plausible(dot, amount, crit) then
					best, gap = dot, math.abs(off)
				end
			end
		end
	end
	if not best then
		return
	end
	best.ticksSeen = best.ticksSeen + 1
	best.missed = 0
	local number = math.max(1, math.floor((now - best.appliedAt) / best.interval + 0.5))
	best.nextTickAt = now + best.interval
	best.expiresAt = best.appliedAt + best.duration + (now - (best.appliedAt + number * best.interval))
	if best.immuneKey then
		Tr.immune[best.immuneKey] = nil
	end
	if ns.Finite(amount) and amount > 0 and not crit then
		local factor = Tr.Shape(best, number)
		best.normalTicks = best.normalTicks + 1
		best.tickSum = best.tickSum + amount / factor
		if WL.Learner and WL.Learner.Readable then
			pcall(WL.Learner.Readable, best, amount / factor)
		end
	elseif WL.Learner and WL.Learner.Hidden then
		pcall(WL.Learner.Hidden, best, Tr.Shape(best, number))
	end
end

function Tr.Combat(unit, action, descriptor, amount, school)
	if ns.IsSecret(action) or type(action) ~= "string" then
		return
	end
	local key = Tr.UnitKey(unit)
	if not key then
		return
	end
	local now = WL.Now()
	local seen = Tr.hits[key]
	local stamp = tostring(action) .. ":" .. tostring(ns.Finite(school) and school or "?") .. ":" .. tostring(ns.Finite(amount) and amount or "?")
	if seen and seen.at == now and seen.stamp == stamp and seen.unit ~= unit then
		return
	end
	Tr.hits[key] = { at = now, stamp = stamp, unit = unit }
	school = ns.Finite(school) and school or nil
	if WL.Parse and WL.Parse.AVOIDED_ACTIONS[action] then
		Tr.Avoided(key, action, school, now)
		if WL.Panel and WL.Panel.Combat then
			WL.Panel.Combat(unit)
		end
		return
	end
	if action ~= "WOUND" or not school then
		return
	end
	local crit = not ns.IsSecret(descriptor) and descriptor == "CRITICAL"
	Tr.Tick(key, school, (not ns.IsSecret(amount)) and amount or nil, crit, now)
	if WL.Marker and WL.Marker.Refresh then
		WL.Marker.Refresh()
	end
end

function Tr.Observable(key)
	if Tr.UnitKey("target") == key or Tr.UnitKey("focus") == key then
		return true
	end
	for i = 1, K.PLATES do
		local unit = "nameplate" .. i
		if Ask(UnitExists, unit) == true and Tr.UnitKey(unit) == key then
			return true
		end
	end
	return false
end

function Tr.Housekeep(now)
	local any = false
	for key, dots in pairs(Tr.dots) do
		local observable = nil
		for name, dot in pairs(dots) do
			local late = (dot.ticksSeen == 0 and dot.travel) or 0
			while dot.nextTickAt < now - K.TICK_WINDOW - late and dot.nextTickAt <= dot.expiresAt do
				dot.nextTickAt = dot.nextTickAt + dot.interval
				if dot.ticksSeen == 0 then
					if observable == nil then
						observable = Tr.Observable(key)
					end
					if observable then
						dot.missed = dot.missed + 1
					end
				end
			end
			if now > dot.expiresAt + K.TICK_WINDOW then
				dots[name] = nil
			elseif dot.ticksSeen == 0 and dot.missed >= K.MISSED_TICKS then
				dots[name] = nil
				if dot.immuneKey and not dot.avoided then
					Tr.immune[dot.immuneKey] = (Tr.immune[dot.immuneKey] or 0) + 1
				end
				local family = WL.FamilyOfName(name)
				if family then
					Tr.Dropped(key, family.key)
				end
			else
				any = true
			end
		end
		if next(dots) == nil then
			Tr.dots[key] = nil
		end
	end
	return any
end

function Tr.Remaining(dot)
	if dot.nextTickAt > dot.expiresAt + dot.interval / 2 then
		return 0
	end
	local ticksLeft = math.max(0, math.min(dot.totalTicks, math.floor((dot.expiresAt - dot.nextTickAt) / dot.interval + 0.5) + 1))
	local average = Tr.ExpectedTick(dot)
	if not dot.shape then
		return ticksLeft * average
	end
	local total = 0
	for number = math.max(1, dot.totalTicks - ticksLeft + 1), dot.totalTicks do
		total = total + average * Tr.Shape(dot, number)
	end
	return total
end

function Tr.Waiting(dot)
	return dot.ticksSeen == 0 and dot.doubtful == true
end

function Tr.Breakdown(key)
	local list = {}
	for name, dot in pairs(key and Tr.dots[key] or {}) do
		if not Tr.Waiting(dot) then
			list[#list + 1] = { name = name, spellID = dot.spellID, school = dot.school, appliedAt = dot.appliedAt, damage = Tr.Remaining(dot) }
		end
	end
	table.sort(list, function(a, b)
		return a.appliedAt < b.appliedAt
	end)
	local total = 0
	for _, row in ipairs(list) do
		total = total + row.damage
	end
	return list, total
end

function Tr.ForUnit(unit)
	return Tr.Breakdown(Tr.UnitKey(unit))
end

function Tr.Wake()
	if not Tr.ticker then
		local frame = CreateFrame("Frame")
		ns.Own[frame] = true
		frame:SetScript("OnUpdate", function(_, elapsed)
			Tr.Update(elapsed)
		end)
		Tr.ticker = frame
	end
	Tr.ticker:Show()
end

function Tr.Update(elapsed)
	Tr.elapsed = Tr.elapsed + (ns.Finite(elapsed) and elapsed or 0)
	if Tr.elapsed < K.HOUSEKEEP then
		return
	end
	Tr.elapsed = 0
	local any = Tr.Housekeep(WL.Now())
	if WL.Marker and WL.Marker.Refresh then
		pcall(WL.Marker.Refresh)
	end
	if not any and Tr.ticker then
		Tr.ticker:Hide()
	end
end

function Tr.Target()
	local key = Tr.UnitKey("target")
	if key ~= "target" then
		Tr.dots.target = nil
		Tr.ledger.target = nil
	end
	Tr.casting = nil
	if WL.Marker and WL.Marker.Refresh then
		pcall(WL.Marker.Refresh)
	end
end

function Tr.Health(unit)
	if unit == "target" and Ask(UnitIsDeadOrGhost, "target") == true then
		local key = Tr.UnitKey("target")
		if key then
			Tr.ledger[key] = nil
			Tr.dots[key] = nil
		end
	end
end

function Tr.PlateRemoved(unit)
	if WL.Text(unit) then
		Tr.dots["plate:" .. unit] = nil
		Tr.ledger["plate:" .. unit] = nil
	end
end

function Tr.PlateAdded(unit)
	Tr.PlateRemoved(unit)
end

function Tr.Status()
	local dots, mobs = 0, 0
	for _, list in pairs(Tr.dots) do
		local n = 0
		for _ in pairs(list) do
			n = n + 1
		end
		if n > 0 then
			dots, mobs = dots + n, mobs + 1
		end
	end
	local learned = WL.Learner and WL.Learner.Count and WL.Learner.Count() or 0
	return { K.STATUS:format(dots, dots == 1 and "DoT" or "DoTs", mobs, mobs == 1 and "enemy" or "enemies", learned, learned == 1 and "size" or "sizes") }
end

function Tr.Check()
	local lines = {}
	local list, total = Tr.ForUnit("target")
	for _, row in ipairs(list) do
		lines[#lines + 1] = ("%s: %d still to come."):format(row.name, math.floor(row.damage + 0.5))
	end
	lines[#lines + 1] = ("Damage still to come on your target: %d."):format(math.floor(total + 0.5))
	return lines
end
