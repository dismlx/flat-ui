local _, ns = ...

local B = ns.BossAlerts
local KEY = B.KEY
local ENCOUNTER, MAP, ONYXIA, GUARD = 1084, 249, 10184, 267197
local BREATHS = { 1297517, 17086, 18351, 18564, 18576, 18584, 18596, 18609, 18617 }
local NOVA, IGNITE, FIREBALL, KNOCK = 1298428, 1298437, 18392, 19633
local CAST_TIME = { nova = 5, ignite = 2 }
local NAMES = { nova = "Blast Nova", ignite = "Ignite Weapon", fireball = "Fireball", breath = "Deep Breath", knock = "Knock Away" }
local BREATH_TIME, THREAT_TIME, THREAT_AGAIN, CUT_AGAIN, SWITCH = 5, 3, 5, 8, 2
local SAY_THREAT = "Your threat is over the tank's"
local WORD = "[%w\128-\255]"
local IsSecret = ns.IsSecret

local O = { breath = {} }
B.Onyxia = O
for _, id in ipairs(BREATHS) do
	O.breath[id] = true
end

function O.Names()
	if O.names then
		return O.names
	end
	local names, seen = { breath = {} }, {}
	names.nova, names.ignite, names.fireball, names.knock = B.SpellName(NOVA), B.SpellName(IGNITE), B.SpellName(FIREBALL), B.SpellName(KNOCK)
	for _, id in ipairs(BREATHS) do
		local name = B.SpellName(id)
		name = name and name:lower()
		if name and not seen[name] then
			seen[name] = true
			names.breath[#names.breath + 1] = name
		end
	end
	O.names = names
	return names
end

function O.Her(fight)
	if fight.her and B.Ask(UnitExists, fight.her) == true then
		return fight.her
	end
	fight.her = nil
	local first
	for _, unit in ipairs(B.Bosses()) do
		local npc = B.Npc(unit)
		if npc == ONYXIA then
			fight.her = unit
			return unit
		end
		if npc == nil and not first then
			first = unit
		end
	end
	fight.her = first
	return first
end

function B.OnyxiaCheck(fight)
	if not fight.onyxia then
		local yes = fight.id == ENCOUNTER
		if not yes then
			local ok, _, _, _, _, _, _, _, map = pcall(GetInstanceInfo)
			yes = ok and not IsSecret(map) and map == MAP
		end
		for _, unit in ipairs(yes and {} or B.Bosses()) do
			yes = yes or B.Npc(unit) == ONYXIA
		end
		if not yes then
			return
		end
		fight.onyxia = true
		fight.name = fight.name or "Onyxia"
		B.Listen()
	end
	if not fight.id then
		fight.key = tostring(ENCOUNTER)
	end
	O.Her(fight)
	O.Seed()
end

function B.OnyxiaBreathId(id)
	return O.breath[id] == true
end

local function Plain(text)
	text = text:gsub("|T.-|t", " "):gsub("|A.-|a", " "):gsub("|H[^|]*|h", ""):gsub("|h", "")
	return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", ""):lower())
end

local function Alone(text, name)
	local from = 1
	while true do
		local first, last = text:find(name, from, true)
		if not first then
			return false
		end
		if not text:sub(last + 1, last + 1):find(WORD) and not text:sub(1, first - 1):find(WORD .. "%s*$") then
			return true
		end
		from = first + 1
	end
end

function B.OnyxiaBreathText(text)
	local linked = false
	for found in text:gmatch("|Hspell:(%d+)") do
		if O.breath[tonumber(found)] then
			return true
		end
		linked = true
	end
	if linked then
		return false
	end
	local plain = Plain(text)
	if plain:find("%f[%a]deep%s+breath%f[%A]") then
		return true
	end
	for _, name in ipairs(O.Names().breath) do
		if plain:find("[" .. name .. "]", 1, true) or Alone(plain, name) then
			return true
		end
	end
	return false
end

local function Is(entry, id, key)
	if entry.id then
		return entry.id == id
	end
	local label = entry.label
	return label ~= nil and label == O.Names()[key]
end

local function Breath(entry)
	if entry.id then
		return O.breath[entry.id] == true
	end
	local label = entry.label and entry.label:lower()
	if not label then
		return false
	end
	for _, name in ipairs(O.Names().breath) do
		if label == name then
			return true
		end
	end
	return label:find("deep breath", 1, true) ~= nil
end

function O.Hers(unit, her)
	if unit == her then
		return true
	end
	local npc = B.Npc(unit)
	if npc then
		return npc == ONYXIA
	end
	return her == nil and B.Ask(UnitIsBossMob, unit) == true
end

function B.OnyxiaClassify(entry, fresh)
	local fight = B.fight
	if not (fight and fight.onyxia) then
		return
	end
	if O.Hers(entry.unit, O.Her(fight)) then
		entry.her = true
		if Breath(entry) then
			entry.mech, entry.mechLabel, entry.colour = "breath", NAMES.breath, "breath"
		elseif Is(entry, FIREBALL, "fireball") then
			entry.mech, entry.mechLabel, entry.fireball = "fireball", NAMES.fireball, true
			if B.On("fireball") then
				entry.colour = "fireball"
			end
		elseif Is(entry, KNOCK, "knock") then
			entry.mech, entry.mechLabel, entry.colour = "knock", NAMES.knock, "threat"
		end
		return
	end
	if entry.kind ~= "cast" and entry.kind ~= "instant" or not B.On("guards") then
		return
	end
	local npc, guid = B.Npc(entry.unit)
	if (npc and npc ~= GUARD) or (not npc and B.Ask(UnitIsBossMob, entry.unit) == true and entry.unit:find("^boss") == nil) then
		return
	end
	local mech
	if Is(entry, NOVA, "nova") then
		mech = "nova"
	elseif Is(entry, IGNITE, "ignite") then
		mech = "ignite"
	end
	local mark = guid or entry.unit
	local number = fight.guards[mark]
	if not number and (npc == GUARD or mech) then
		fight.guardCount = fight.guardCount + 1
		number = fight.guardCount
		fight.guards[mark] = number
	end
	if not number then
		return
	end
	entry.guard, entry.caster = number, ("Guard %d"):format(number)
	if not mech then
		return
	end
	entry.mech, entry.mechLabel, entry.colour = mech .. number, ("%s: %s"):format(entry.caster, NAMES[mech]), mech
	if fresh and entry.kind == "cast" then
		local now = B.Now()
		B.warns["guard:" .. entry.unit] = { key = "guard:" .. entry.unit, unit = entry.unit, row = "guards", born = now, colour = mech,
			text = ("%s: %s"):format(entry.caster, NAMES[mech]), untilT = entry.ends or now + CAST_TIME[mech] }
	end
end

function B.Mechanic(mech, entry, now)
	local fight = B.fight
	if mech ~= "breath" or not (fight and fight.onyxia) or not B.On("breath") then
		return
	end
	local ends = entry and entry.ends or now + BREATH_TIME
	B.warns.breath = { key = "breath", row = "breath", born = now, colour = "breath", text = NAMES.breath, count = ends, untilT = ends + 0.5 }
	B.Call("Draw")
end

function O.Threat(event, unit)
	local fight = B.fight
	if not (fight and fight.onyxia) or IsSecret(unit) or type(unit) ~= "string" then
		return
	end
	local her = O.Her(fight)
	if not her then
		return
	end
	local status = B.Ask(UnitThreatSituation, unit, her)
	if not ns.Finite(status) then
		return
	end
	local now = B.Now()
	if unit == "player" or B.Ask(UnitIsUnit, unit, "player") == true then
		local was = fight.mine
		fight.mine = status
		if status == 1 and was ~= 1 and B.On("threat") and not B.Tank() and now - (fight.warnedAt or -THREAT_AGAIN) >= THREAT_AGAIN then
			fight.warnedAt = now
			B.warns.threat = { key = "threat", row = "threat", born = now, colour = "threat", text = SAY_THREAT, untilT = now + THREAT_TIME }
			B.Call("Draw")
		end
	end
	O.Top(fight, B.Text(B.Ask(UnitGUID, unit)) or unit, unit, status, now)
end

function O.Cut(fight, now)
	if now - (fight.times.threat or -CUT_AGAIN) >= CUT_AGAIN then
		B.Occur("threat", "Threat cut")
	end
end

function O.Top(fight, mark, unit, status, now)
	local holder = fight.holder
	if status == 3 then
		if holder and holder ~= mark then
			local was = B.Ask(UnitThreatSituation, fight.holderUnit, O.Her(fight))
			if was == 0 or was == 2 then
				O.Cut(fight, now)
			elseif was == 3 then
				fight.was, fight.wasAt = holder, now
			end
		elseif not holder and fight.dropAt and now - fight.dropAt <= SWITCH then
			O.Cut(fight, now)
		end
		fight.holder, fight.holderUnit, fight.dropAt = mark, unit, nil
	elseif holder == mark then
		fight.holder, fight.holderUnit = nil, nil
		if status == 2 then
			O.Cut(fight, now)
		elseif status == 0 then
			fight.dropAt = now
		end
	elseif fight.was == mark then
		fight.was = nil
		if (status == 0 or status == 2) and now - fight.wasAt <= SWITCH then
			O.Cut(fight, now)
		end
	end
end

function O.Seed()
	local fight = B.fight
	local her = O.on and fight and fight.onyxia and not fight.holder and O.Her(fight)
	if not her then
		return
	end
	local units, prefix, count = { "player" }, "party", 4
	if B.Ask(IsInRaid) == true then
		prefix, count = "raid", 40
	end
	for index = 1, count do
		units[#units + 1] = prefix .. index
	end
	for _, unit in ipairs(units) do
		if B.Ask(UnitThreatSituation, unit, her) == 3 then
			fight.holder, fight.holderUnit = B.Text(B.Ask(UnitGUID, unit)) or unit, unit
			return
		end
	end
end

function B.WatchThreat(on)
	local frame = O.frame
	if on and not frame then
		frame = CreateFrame("Frame")
		ns.Own[frame] = true
		frame:SetScript("OnEvent", function(_, event, unit)
			ns.Try(KEY, O.Threat, event, unit)
		end)
		O.frame = frame
	end
	if not frame or O.on == on then
		return
	end
	O.on = on
	if on then
		pcall(frame.RegisterEvent, frame, "UNIT_THREAT_SITUATION_UPDATE")
		O.Seed()
	else
		pcall(frame.UnregisterEvent, frame, "UNIT_THREAT_SITUATION_UPDATE")
	end
end
