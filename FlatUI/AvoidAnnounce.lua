local _, ns = ...

local KEY, PART = "combattext", "announce to your group"
local KINDS = { "DODGE", "PARRY", "BLOCK", "MISS", "RESIST", "IMMUNE", "ABSORB" }
local ROWS = { DODGE = "announceDodge", PARRY = "announceParry", BLOCK = "announceBlock", MISS = "announceMiss", RESIST = "announceResist",
	IMMUNE = "announceImmune", ABSORB = "announceAbsorb" }
local SAID = { DODGE = "Dodged", PARRY = "Parried", BLOCK = "Blocked", MISS = "Missed me", RESIST = "Resisted", IMMUNE = "Immune", ABSORB = "Absorbed" }
local NOUNS = { DODGE = { "dodge", "dodges" }, PARRY = { "parry", "parries" }, BLOCK = { "block", "blocks" }, MISS = { "miss", "misses" },
	RESIST = { "resist", "resists" }, IMMUNE = { "immunity", "immunities" }, ABSORB = { "absorb", "absorbs" } }
local WHOLE = { DODGE = true, PARRY = true, BLOCK = true, MISS = true, RESIST = true, IMMUNE = true, ABSORB = true }
local ZERO = { BLOCK = true, ABSORB = true, RESIST = true }
local PLACES = { RAID = "raid chat", PARTY = "party chat", INSTANCE_CHAT = "instance chat", self = "your own chat window only" }
local TO = { group = "Your group's chat", party = "Party chat only", raid = "Raid chat only", self = "Only me" }
local EVERY = { each = "Each one", summary = "A summary every few seconds", fight = "One line when the fight ends" }
local GAP, TICK, HOLD, SECONDS, LOW, HIGH = 1, 0.2, 30, 5, 3, 15
local OWN = "Announce (only you): "
local SAMPLE_EACH = { { "DODGE" }, { "PARRY" }, { "BLOCK", 245 }, { "BLOCK", false, true }, { "MISS" }, { "RESIST" }, { "IMMUNE" }, { "ABSORB" } }
local SAMPLE_COUNTS = { summary = { DODGE = 3, PARRY = 2, BLOCK = 4, MISS = 1, RESIST = 1, IMMUNE = 1, ABSORB = 1 },
	fight = { DODGE = 12, PARRY = 8, BLOCK = 15, MISS = 3, RESIST = 2, IMMUNE = 1, ABSORB = 2 } }
local SAMPLE_BLOCK = 120
local STALE_EVENTS = { "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED", "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "UPDATE_SHAPESHIFT_FORM",
	"PLAYER_ENTERING_WORLD" }
local HELP = {
	"/flatui announce - where the announce lines of Combat text go now, or why they send nothing",
	"/flatui announce test - sample lines in your own chat window only, never sent to the group",
	"/flatui announce trace - a line in your own chat window for each step of a Grounding Totem announce, until you type it again",
}
local KICK_SAMPLE, DEF_SAMPLE, DEF_LEAST = "Shadow Bolt", { "Shield Wall", 12 }, 60
local LOCK = { WAIT = 0.3, MERGE = 0.5, FRESH = 1, MOST = 8, EARLY = 0.05, LEAST = 1.5, LONGEST = 15, SAMPLE = { "Fizzle", "Kick", 8, 5 } }
local GROUND = { CAST = 8177, AURA = 8178, SLOT = 4, SECS = 45, NEAR = 0.4, FAR = 1.6, AFTER = 0.15, KEEP = 2, MOST = 16, SETTLE = 1, END = 0.5,
	SCAN = 40, LONG = 10, SLACK = 0.5, TRACE = "Grounding trace: ", SAMPLE = { "Polymorph", "Fizzle" }, UNITS = { "player", "party1", "party2", "party3", "party4" },
	PARTY = { party1 = true, party2 = true, party3 = true, party4 = true } }
local SCHOOLS = { [1] = "Physical", [2] = "Holy", [4] = "Fire", [8] = "Nature", [16] = "Frost", [32] = "Shadow", [64] = "Arcane" }
local LABELS = { kicks = "Announce your interrupts", lockout = "Announce when you are interrupted", grounding = "Announce grounded spells" }
local LISTEN = { { "UNIT_SPELLCAST_INTERRUPTED", "lock", "player" }, { "UNIT_SPELLCAST_CHANNEL_STOP", "lock", "player" }, { "LOSS_OF_CONTROL_ADDED", "lock" },
	{ "LOSS_OF_CONTROL_UPDATE", "lock" }, { "UNIT_SPELLCAST_SUCCEEDED", "ground" }, { "UNIT_SPELLCAST_START", "ground" }, { "UNIT_SPELLCAST_CHANNEL_START", "ground" },
	{ "PLAYER_TOTEM_UPDATE", "ground" }, { "UNIT_AURA", "ground" }, { "GROUP_ROSTER_UPDATE", "ground" } }

local IsSecret, Finite = ns.IsSecret, ns.Finite

local function Empty()
	return { n = 0, count = {}, amount = {}, known = {}, partial = {} }
end

local S = { tank = false, roleStale = true, sent = 0, own = 0, held = 0, refused = 0, total = {}, batch = Empty(), kicks = 0, defs = 0, locks = 0, grounds = 0 }
local H = { pending = nil, token = 0 }
local G = { up = false, ends = nil, auras = {}, casts = {}, starts = {}, air = nil, trace = false }
local L = { on = {} }

local Run, Flush, Ready

local function Opt(key)
	return ns.Get(KEY .. "." .. key)
end

local function On()
	return ns.Enabled(KEY) and not ns.PartStopped(KEY, PART) and Opt("announce") == true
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

local function Now()
	local now = Ask(GetTime)
	return Finite(now) and now or nil
end

local function InFight()
	local fight = Ask(UnitAffectingCombat, "player")
	if type(fight) == "boolean" then
		return fight
	end
	return Ask(InCombatLockdown) == true
end

local function Every()
	local every = Opt("announceEvery")
	return EVERY[every] and every or "each"
end

local function Target()
	local to = Opt("announceTo")
	return TO[to] and to or "group"
end

local function Seconds()
	local seconds = Opt("announceSeconds")
	if not Finite(seconds) then
		return SECONDS
	end
	return math.max(LOW, math.min(HIGH, math.floor(seconds + 0.5)))
end

local function Grouped(category)
	if category == nil then
		return Ask(IsInGroup) == true, Ask(IsInRaid) == true
	end
	return Ask(IsInGroup, category) == true, Ask(IsInRaid, category) == true
end

local function Place()
	if type(IsInInstance) ~= "function" then
		return nil
	end
	local ok, _, kind = pcall(IsInInstance)
	if ok and not IsSecret(kind) and type(kind) == "string" then
		return kind
	end
	return nil
end

local function Channel(to, free)
	if free and to == "self" then
		return "self"
	end
	local kind = Place()
	if kind == "pvp" or (kind == "arena" and not free) then
		return nil, free and "you are in a battleground" or "you are in a battleground or arena"
	end
	if Opt("announceInstance") == true and kind ~= "party" and kind ~= "raid" and not (free and kind == "arena") then
		return nil, free and "you are not in a dungeon, raid or arena" or "you are not in a dungeon or raid"
	end
	local home, instance = _G.LE_PARTY_CATEGORY_HOME, _G.LE_PARTY_CATEGORY_INSTANCE
	local inHome, homeRaid = Grouped(Finite(home) and home or nil)
	local inInstance, instanceRaid = false, false
	if Finite(instance) then
		inInstance, instanceRaid = Grouped(instance)
	end
	if not (inHome or inInstance) then
		return nil, "you are not in a group"
	elseif to == "self" then
		return "self"
	elseif to == "party" then
		if inHome then
			return "PARTY"
		elseif not instanceRaid then
			return "INSTANCE_CHAT"
		end
		return nil, "you are in an instance raid and Send to is Party chat only"
	elseif to == "raid" then
		if instanceRaid then
			return "INSTANCE_CHAT"
		elseif homeRaid then
			return "RAID"
		end
		return nil, "you are not in a raid and Send to is Raid chat only"
	elseif inInstance then
		return "INSTANCE_CHAT"
	end
	return homeRaid and "RAID" or "PARTY"
end

local function ReadRole()
	S.roleStale = false
	if type(ns.PlayerRole) ~= "function" then
		S.tank, S.by = false, nil
		return
	end
	local ok, role, _, by = pcall(ns.PlayerRole)
	S.tank = ok and not IsSecret(role) and role == "tank" or false
	S.by = ok and not IsSecret(by) and type(by) == "string" and by or nil
end

local function ReadBlock()
	local value = Ask(GetShieldBlock)
	if Finite(value) then
		S.block = value >= 1 and math.floor(value + 0.5) or nil
	end
	return S.block
end

local function Kind(action, flag, amount)
	if IsSecret(action) or type(action) ~= "string" then
		return nil
	elseif action ~= "WOUND" then
		if not WHOLE[action] then
			return nil
		elseif action == "BLOCK" and Finite(amount) and amount >= 1 then
			return "BLOCK", math.floor(amount + 0.5)
		end
		return action
	elseif IsSecret(flag) then
		return nil
	end
	flag = type(flag) == "string" and flag or ""
	if IsSecret(amount) then
		if flag == "BLOCK" then
			return "BLOCK"
		elseif flag == "BLOCK_REDUCED" then
			return "BLOCK", nil, true
		end
		return nil
	elseif not Finite(amount) or amount == 0 then
		return ZERO[flag] and flag or "MISS"
	elseif amount > 0 and (flag == "BLOCK_REDUCED" or flag == "BLOCK") then
		return "BLOCK", nil, true
	end
	return nil
end

local function Add(batch, kind, amount, partial, times)
	times = times or 1
	batch.n = batch.n + times
	batch.count[kind] = (batch.count[kind] or 0) + times
	if amount then
		batch.amount[kind] = (batch.amount[kind] or 0) + amount * times
		batch.known[kind] = (batch.known[kind] or 0) + times
	end
	if partial then
		batch.partial[kind] = (batch.partial[kind] or 0) + times
	end
end

local function Piece(batch, kind)
	local count = batch.count[kind]
	local amount = batch.known[kind] == count and batch.amount[kind] or nil
	if count == 1 then
		if batch.partial[kind] == 1 then
			return amount and ("Blocked %d of a hit"):format(amount) or "Blocked part of a hit"
		end
		return amount and ("%s %d"):format(SAID[kind], amount) or SAID[kind]
	elseif amount then
		return ("%s x%d (%d)"):format(SAID[kind], count, amount)
	end
	return ("%s x%d"):format(SAID[kind], count)
end

local function Line(batch)
	local parts = {}
	for _, kind in ipairs(KINDS) do
		if (batch.count[kind] or 0) > 0 then
			parts[#parts + 1] = Piece(batch, kind)
		end
	end
	return table.concat(parts, ", ")
end

local function Tally(batch)
	local parts = {}
	for _, kind in ipairs(KINDS) do
		local count = batch.count[kind] or 0
		if count > 0 then
			parts[#parts + 1] = ("%d %s"):format(count, NOUNS[kind][count == 1 and 1 or 2])
		end
	end
	return table.concat(parts, ", ")
end

local function Text(batch, every)
	if every == "summary" then
		return ("Last %d s: %s"):format(Seconds(), Tally(batch))
	elseif every == "fight" then
		return "Fight: " .. Tally(batch)
	end
	return Line(batch)
end

local function Send(text, to)
	local info = C_ChatInfo
	local fn = type(info) == "table" and not IsSecret(info) and info.SendChatMessage or nil
	if type(fn) ~= "function" then
		fn = _G.SendChatMessage
	end
	if type(fn) ~= "function" then
		return false, "the game gives no way to send a chat line"
	end
	local ok, err = pcall(fn, text, to)
	if not ok then
		return false, tostring(err)
	end
	return true
end

local function Out(text, now, wait, choice, stamp, free)
	local to = Channel(choice or Target(), free)
	stamp = stamp or "sentAt"
	if to == nil then
		return true
	elseif to == "self" then
		print(OWN .. text)
		S.own, S[stamp], S.last, S.lastTo = S.own + 1, now, text, to
		return true
	elseif type(ns.MessagesOpen) == "function" and ns.MessagesOpen() == false then
		if wait then
			return false
		end
		S.held = S.held + 1
		return true
	end
	local ok, why = Send(text, to)
	if ok then
		S.sent, S[stamp], S.last, S.lastTo = S.sent + 1, now, text, to
		return true
	end
	S.refused, S.why = S.refused + 1, S.why or why
	return true, not IsSecret(why) and type(why) == "string" and why ~= "" and why or "no reason given"
end

local function Clear()
	S.batch, S.windowEnd, S.overAt = Empty(), nil, nil
end

local function Tick(_, elapsed)
	S.wait = (S.wait or 0) + (Finite(elapsed) and elapsed or TICK)
	if S.wait >= TICK then
		S.wait = 0
		Run(Flush)
	end
end

local function Wake(on)
	if on == (S.awake == true) then
		return
	end
	if on and not S.frame then
		local ok, frame = pcall(CreateFrame, "Frame")
		if not ok or IsSecret(frame) or type(frame) ~= "table" then
			S.unmade = true
			return
		end
		ns.Own[frame] = true
		S.frame = frame
	end
	if S.frame and pcall(S.frame.SetScript, S.frame, "OnUpdate", on and Tick or nil) then
		S.awake = on
	end
end

Flush = function()
	if not On() then
		Clear()
		Wake(false)
		return
	end
	local batch, now, every = S.batch, Now(), Every()
	if batch.n > 0 and now and (S.sentAt == nil or now - S.sentAt >= GAP) then
		if every == "each" then
			Out(Text(batch, every), now)
			S.batch = Empty()
		elseif every == "summary" then
			if S.windowEnd == nil or now >= S.windowEnd then
				Out(Text(batch, every), now)
				S.batch, S.windowEnd = Empty(), nil
			end
		elseif S.overAt and not InFight() then
			if Out(Text(batch, every), now, now - S.overAt < HOLD) then
				S.batch, S.overAt = Empty(), nil
			end
		end
	end
	Wake(S.batch.n > 0 and (every ~= "fight" or S.overAt ~= nil))
end

Run = function(fn, ...)
	if ns.PartStopped(KEY, PART) or ns.IsStopped(KEY) then
		Clear()
		pcall(Wake, false)
		return
	end
	if not ns.EachPart(KEY, PART, fn, {}, ...) and ns.PartStopped(KEY, PART) then
		Clear()
		pcall(Wake, false)
	end
end

local function Hit(_, action, flag, amount)
	if not On() then
		return
	end
	local kind, value, partial = Kind(action, flag, amount)
	if kind == nil or Opt(ROWS[kind]) ~= true then
		return
	end
	if S.roleStale then
		ReadRole()
	end
	if not S.tank or Channel(Target()) == nil then
		return
	end
	if partial then
		value = ReadBlock()
	end
	Add(S.batch, kind, value, partial)
	S.total[kind] = (S.total[kind] or 0) + 1
	if Every() == "summary" and S.windowEnd == nil then
		local now = Now()
		S.windowEnd = now and now + Seconds() or nil
	end
	Flush()
end

local function Begin()
	ReadBlock()
	if S.overAt and Every() == "fight" then
		S.held = S.held + 1
		Clear()
	end
end

local function Finish()
	ReadBlock()
	if Every() == "fight" and S.batch.n > 0 then
		S.overAt = S.overAt or Now()
	end
	Flush()
end

local function Apply()
	Clear()
	S.roleStale = true
	if On() and not InFight() then
		ReadBlock()
	end
	Wake(false)
	Ready()
end

local function Defensives()
	if S.defSet ~= nil then
		return S.defSet
	end
	local data, byClass, kind = ns.ABILITIES, ns.ABILITIES_BY_CLASS, nil
	for index, name in ipairs(type(ns.COOLDOWN_KINDS) == "table" and ns.COOLDOWN_KINDS or {}) do
		if name == "defensive" then
			kind = index
		end
	end
	local ok, _, class = pcall(UnitClass, "player")
	if not ok or IsSecret(class) or type(class) ~= "string" or type(data) ~= "table" or type(byClass) ~= "table" or kind == nil then
		return {}
	end
	local set = {}
	for _, group in ipairs({ class, "ALL" }) do
		for _, index in ipairs(type(byClass[group]) == "table" and byClass[group] or {}) do
			local a = data[index]
			if type(a) == "table" and a.kind == kind and Finite(a.cd) and a.cd >= DEF_LEAST and Finite(a.secs) and a.secs > 0 and type(a.casts) == "table" then
				for _, id in ipairs(a.casts) do
					set[id] = a
				end
			end
		end
	end
	S.defSet = set
	return set
end

local function DefLine(name, secs)
	return ("%s up (%d s)"):format(name, math.floor(secs + 0.5))
end

local function Used(_, _, _, spell)
	if not On() or Opt("announceDefensives") ~= true or IsSecret(spell) or type(spell) ~= "number" then
		return
	end
	local a = Defensives()[spell]
	if a == nil then
		return
	end
	if S.roleStale then
		ReadRole()
	end
	local now = Now()
	if not S.tank or now == nil or Channel(Target()) == nil or (S.defAt and now >= S.defAt and now - S.defAt < GAP) then
		return
	end
	S.defAt, S.defs = now, S.defs + 1
	Out(DefLine(a.name, a.secs), now, nil, nil, "defAt")
end

local function Choice(row)
	local choice = Opt(row)
	return TO[choice] and choice or nil
end

local function KickChoice()
	return Choice("announceKicks")
end

local function LockChoice()
	return Choice("announceLockout")
end

local function NotShaman()
	local ok, _, class = pcall(UnitClass, "player")
	return ok and not IsSecret(class) and type(class) == "string" and class ~= "SHAMAN"
end

local function GroundChoice()
	if NotShaman() then
		return nil
	end
	return Choice("announceGrounding")
end

local function Live()
	return ns.Enabled(KEY) and not ns.PartStopped(KEY, PART)
end

local function LockOn()
	return Live() and LockChoice() ~= nil
end

local function GroundOn()
	return Live() and GroundChoice() ~= nil
end

function ns.AnnounceKicksOn()
	return Live() and KickChoice() ~= nil
end

local function KickLine(name)
	return type(name) == "string" and name ~= "" and ("Interrupted " .. name) or "Interrupted"
end

local function Kicked(_, spell)
	local choice = ns.AnnounceKicksOn() and KickChoice()
	local now = Now()
	if not choice or now == nil or (S.kickAt and now >= S.kickAt and now - S.kickAt < GAP) or Channel(choice) == nil then
		return
	end
	local name = nil
	if Finite(spell) and type(C_Spell) == "table" then
		name = Ask(C_Spell.GetSpellName, spell)
	end
	S.kickAt, S.kicks = now, S.kicks + 1
	Out(KickLine(name), now, nil, choice, "kickAt")
end

function ns.AnnounceKick(spell)
	Run(Kicked, spell)
end

local function Word(value)
	return not IsSecret(value) and type(value) == "string" and value ~= "" and value or nil
end

local function After(secs, fn)
	local timer = C_Timer
	return type(timer) == "table" and not IsSecret(timer) and type(timer.After) == "function" and pcall(timer.After, secs, fn) or false
end

local function SpellName(spell)
	if not Finite(spell) or type(C_Spell) ~= "table" then
		return nil
	end
	return Word(Ask(C_Spell.GetSpellName, spell))
end

local function SpellOf(spell)
	if type(ns.CombatSpellOf) ~= "function" then
		return nil
	end
	local ok, entry = pcall(ns.CombatSpellOf, spell)
	return ok and type(entry) == "table" and entry or nil
end

local function School(mask)
	if not Finite(mask) then
		return nil
	end
	local name = type(C_Spell) == "table" and Word(Ask(C_Spell.GetSchoolString, mask)) or nil
	return name or SCHOOLS[mask]
end

local function Who(guid)
	if guid == nil then
		return nil
	end
	local name = nil
	if type(GetPlayerInfoByGUID) == "function" then
		local ok, _, _, _, _, _, found = pcall(GetPlayerInfoByGUID, guid)
		name = ok and Word(found) or nil
	end
	if name == nil then
		local token = Word(Ask(UnitTokenFromGUID, guid))
		name = token and Word(Ask(UnitName, token)) or nil
	end
	return name
end

local function Whole(secs)
	if not Finite(secs) then
		return nil
	end
	local whole = math.floor(secs + 0.5)
	return whole >= 1 and whole or nil
end

local function Loss(C, index, now)
	local data = Ask(C.GetActiveLossOfControlDataByUnit, "player", index)
	if data == nil then
		data = Ask(C.GetActiveLossOfControlData, index)
	end
	if type(data) ~= "table" then
		return nil
	end
	local ok, kind, mask, start, left, length, spell = pcall(function()
		return data.locType, data.lockoutSchool, data.startTime, data.timeRemaining, data.duration, data.spellID
	end)
	if not ok or IsSecret(kind) or kind ~= "SCHOOL_INTERRUPT" or not Finite(mask) or mask <= 0 then
		return nil
	elseif start ~= nil and not (Finite(start) and now - start <= LOCK.FRESH) then
		return nil
	end
	local found = { school = School(mask), secs = Whole(left) or Whole(length), kick = SpellName(spell), at = Finite(start) and start or now }
	return (found.school or found.secs) and found or nil
end

local function Lock(now)
	local C = C_LossOfControl
	if type(C) ~= "table" or IsSecret(C) then
		return nil
	end
	local count = Ask(C.GetActiveLossOfControlDataCountByUnit, "player")
	if not Finite(count) then
		count = Ask(C.GetActiveLossOfControlDataCount)
	end
	if not Finite(count) then
		return nil
	end
	local best = nil
	for index = 1, math.min(count, LOCK.MOST) do
		local found = Loss(C, index, now)
		if found and (best == nil or found.at >= best.at) then
			best = found
		end
	end
	return best
end

local function Cooled(spell, now)
	if not Finite(spell) then
		return nil
	end
	local start, length, gcd = nil, nil, nil
	local info = type(C_Spell) == "table" and Ask(C_Spell.GetSpellCooldown, spell) or nil
	if type(info) == "table" then
		local ok, a, b, c = pcall(function()
			return info.startTime, info.duration, info.isOnGCD
		end)
		if ok then
			start, length, gcd = a, b, c
		end
	elseif type(GetSpellCooldown) == "function" then
		local ok, a, b = pcall(GetSpellCooldown, spell)
		if ok then
			start, length = a, b
		end
	end
	if not (Finite(start) and Finite(length)) or (not IsSecret(gcd) and gcd == true) then
		return nil
	elseif start < now - LOCK.MERGE or start > now + LOCK.EARLY or length <= LOCK.LEAST or length > LOCK.LONGEST then
		return nil
	end
	local entry = SpellOf(spell)
	local found = { school = entry and School(entry.school) or nil, secs = Whole(start + length - now) }
	return (found.school or found.secs) and found or nil
end

local function LockLine(who, kick, school, secs)
	local head = "Kicked" .. (who and (" by " .. who) or "") .. (kick and (" (" .. kick .. ")") or "")
	if school and secs then
		return ("%s: %s locked %d s"):format(head, school, secs)
	elseif school then
		return ("%s: %s locked"):format(head, school)
	end
	return ("%s: locked out %d s"):format(head, secs)
end

local function Say(p, lock, now)
	H.pending = nil
	local choice = LockOn() and LockChoice()
	if not choice or now == nil or (p.guid == nil and lock == nil) then
		return
	end
	local who = Who(p.guid)
	local line = lock and LockLine(who, lock.kick, lock.school, lock.secs) or (who and ("Interrupted by " .. who)) or nil
	if line == nil or (S.lockAt and now >= S.lockAt and now - S.lockAt < GAP) or Channel(choice, true) == nil then
		return
	end
	S.lockAt, S.locks = now, S.locks + 1
	Out(line, now, nil, choice, "lockAt", true)
end

local function Due(_, token)
	local p, now = H.pending, Now()
	if p and p.token == token and now then
		Say(p, Lock(now) or Cooled(p.spell, now), now)
	end
end

local function LockSeen()
	local p, now = H.pending, Now()
	local lock = p and now and Lock(now) or nil
	if lock then
		Say(p, lock, now)
	end
end

local function Stopped(_, spell, by)
	local choice, now = LockOn() and LockChoice(), Now()
	if not choice or now == nil or Channel(choice, true) == nil then
		return
	end
	local guid = nil
	if not IsSecret(by) then
		local own = Word(Ask(UnitGUID, "player"))
		if type(by) ~= "string" or by == "" or by == own then
			return
		end
		guid = by
	end
	local p = H.pending
	if p and now - p.at < LOCK.MERGE then
		p.guid = p.guid or guid
		return
	end
	H.token = H.token + 1
	p = { at = now, guid = guid, spell = Finite(spell) and spell or nil, token = H.token }
	H.pending = p
	local lock = Lock(now)
	if lock then
		Say(p, lock, now)
	elseif not After(LOCK.WAIT, function()
		Run(Due, p.token)
	end) then
		Due(nil, p.token)
	end
end

local function AirSet()
	if G.air then
		return G.air
	end
	local set = { [GROUND.CAST] = true }
	local lists = type(ns.ClassTrackers) == "table" and ns.ClassTrackers.SHAMAN or nil
	for _, entry in ipairs(type(lists) == "table" and lists or {}) do
		if type(entry) == "table" and entry.slot == "air" and type(entry.spells) == "table" then
			for _, id in ipairs(entry.spells) do
				set[id] = true
			end
		end
	end
	G.air = set
	return set
end

local function Trace(text)
	if G.trace then
		print(GROUND.TRACE .. text)
	end
end

local function SlotRead()
	if type(GetTotemInfo) ~= "function" then
		return nil
	end
	local ok, have, name, start, length, _, _, spell = pcall(GetTotemInfo, GROUND.SLOT)
	if not ok then
		return nil
	elseif IsSecret(have) or IsSecret(name) or IsSecret(start) or IsSecret(length) or IsSecret(spell) then
		return "hidden"
	elseif have ~= true then
		return "none"
	end
	local mine = (Finite(spell) and spell == GROUND.CAST) or (Word(name) ~= nil and name == SpellName(GROUND.CAST))
	return mine and "ground" or "other", Finite(start) and Finite(length) and length > 0 and start + length or nil, Word(name)
end

local function Late(now, unit)
	if now >= (G.ends or 0) - GROUND.END then
		return "the totem's time ran out"
	elseif G.airAt and now - G.airAt <= GROUND.SETTLE then
		return "you cast an air totem"
	elseif Ask(UnitIsDeadOrGhost, "player") == true then
		return "you died"
	elseif unit and unit ~= "player" and (Ask(UnitIsDeadOrGhost, unit) == true or Ask(UnitIsConnected, unit) == false) then
		return "they died or went offline"
	end
	return nil
end

local function Whose(unit)
	if unit == nil or unit == "player" then
		return "you"
	end
	return Word(Ask(UnitName, unit)) or unit
end

local function GroundLine(spell, who)
	spell = spell or "a spell"
	return who and ("Grounded %s from %s"):format(spell, who) or ("Grounded " .. spell)
end

local function Within(c, at, how)
	local back = (how == "aura" or c.far) and GROUND.FAR or GROUND.NEAR
	return c.at <= at + GROUND.AFTER and c.at >= at - back
end

local function Held(choice, now)
	if not choice then
		return "Announce grounded spells is off"
	elseif now == nil then
		return "the game gave no time"
	elseif S.groundAt and now >= S.groundAt and now - S.groundAt < GAP then
		return "at most one line a second"
	end
	local to, why = Channel(choice, true)
	return to == nil and why or nil, to
end

local function Found(at, how, unit)
	local found, aimed, done = {}, {}, false
	for _, c in ipairs(G.casts) do
		if c.used then
			done = done or Within(c, at, how)
		elseif Within(c, at, how) then
			found[#found + 1] = c
			if unit and c.on == unit then
				aimed[#aimed + 1] = c
			end
		end
	end
	return #aimed > 0 and aimed or found, done
end

local function Match(_, at, how, unit)
	if G.droppedAt and G.droppedAt >= at - GROUND.FAR then
		Trace("no line, as too many enemy casts came at once to tell")
		return
	elseif G.airAt and G.airAt >= at - GROUND.SETTLE then
		Trace("no line, as you cast an air totem")
		return
	end
	local found, done = Found(at, how, unit)
	if #found == 0 then
		Trace(done and "no new line, as that cast was already matched"
			or "no line, as no enemy cast at your side was heard at that moment (enemy casts are seen only on your target, focus or a shown nameplate)")
		return
	end
	local who, name, hidden, mixed = found[#found].who, nil, false, false
	for _, c in ipairs(found) do
		c.used = true
		if c.who ~= who then
			who = nil
		end
		if c.name == nil then
			hidden = true
		elseif name and c.name ~= name then
			mixed = true
		end
		name = name or c.name
	end
	if hidden or mixed then
		name = nil
	end
	local line, choice, now = GroundLine(name, who), GroundOn() and GroundChoice(), Now()
	local why, to = Held(choice, now)
	local note = hidden and " (the game hid the spell)" or mixed and " (two spells could have been taken)" or ""
	if why then
		Trace(("matched %s%s, not sent, as %s"):format(line, note, why))
		return
	end
	S.groundAt, S.grounds = now, S.grounds + 1
	local _, refused = Out(line, now, nil, choice, "groundAt", true)
	local shut = to ~= "self" and type(ns.MessagesOpen) == "function" and ns.MessagesOpen() == false
	if refused then
		Trace(("matched %s%s, not sent, as the game refused it: %s"):format(line, note, refused))
		return
	end
	Trace(("matched %s%s, %s"):format(line, note, shut and "held, as the game closed addon chat" or ("sent to " .. PLACES[to])))
end

local function Ended(now, how, unit)
	if not After(GROUND.AFTER, function()
		Run(Match, now, how, unit)
	end) then
		Match(nil, now, how, unit)
	end
end

local function Fresh()
	G.auras = {}
end

local function Gone()
	G.up, G.starts = false, {}
	Fresh()
end

local function Field(t, key)
	if IsSecret(t) then
		return nil, true
	elseif type(t) ~= "table" then
		return nil, false
	end
	local ok, value = pcall(function()
		return t[key]
	end)
	if not ok or IsSecret(value) then
		return nil, true
	end
	return value, false
end

local function Changes(info, A)
	local removed, veiled = false, false
	local gone = Field(info, "removedAuraInstanceIDs")
	if A.id and type(gone) == "table" then
		for index = 1, GROUND.SCAN do
			local id, hid = Field(gone, index)
			if id == nil and not hid then
				break
			elseif Finite(id) and id == A.id then
				removed = true
			end
		end
	end
	local added = Field(info, "addedAuras")
	if type(added) == "table" then
		for index = 1, GROUND.SCAN do
			local aura, hid = Field(added, index)
			if aura == nil and not hid then
				break
			end
			local spell, veil = Field(aura, "spellId")
			if hid or veil then
				veiled = true
			elseif spell == GROUND.AURA then
				local id = Field(aura, "auraInstanceID")
				A.id = Finite(id) and id or A.id
			end
		end
	end
	return removed, veiled
end

local function AuraOpen()
	local secrets = C_Secrets
	if type(secrets) ~= "table" or IsSecret(secrets) then
		return true
	elseif Ask(secrets.ShouldSpellAuraBeSecret, GROUND.AURA) == false then
		return true
	end
	local levels = type(Enum) == "table" and not IsSecret(Enum) and Enum.SecrecyLevel or nil
	local never = type(levels) == "table" and not IsSecret(levels) and levels.NeverSecret or nil
	if never ~= nil and not IsSecret(never) and Ask(secrets.GetSpellAuraSecrecy, GROUND.AURA) == never then
		return true
	end
	return Ask(secrets.ShouldAurasBeSecret) == false
end

local function Lost(now, how, unit, A)
	local left = A.ends
	A.aura, A.ends, A.id, A.doubt = false, nil, nil, nil
	local late = Late(now, unit) or (left and left - now <= GROUND.END and left - now >= -GROUND.END and "it ran out") or nil
	if late then
		Trace(("8178 gone from %s (%s), as %s"):format(Whose(unit), how, late))
		return
	end
	Trace(("8178 gone early from %s (%s)"):format(Whose(unit), how))
	Ended(now, "aura", unit)
end

local function Doubt(A, text)
	if A.doubt ~= text then
		A.doubt = text
		Trace(text)
	end
end

local function HiddenId(unit)
	local call = type(C_UnitAuras) == "table" and not IsSecret(C_UnitAuras) and C_UnitAuras.GetUnitAuraBySpellID or nil
	if type(call) ~= "function" then
		return nil
	end
	local ok, aura = pcall(call, unit, GROUND.AURA)
	local id = ok and Field(aura, "auraInstanceID") or nil
	return Finite(id) and id or nil
end

local function Aura(_, info, unit)
	if type(ns.UnitBuff) ~= "function" then
		return
	end
	unit = unit or "player"
	local A = G.auras[unit]
	if A == nil then
		A = {}
		G.auras[unit] = A
	end
	local removed, veiled = Changes(info, A)
	local aura, why = ns.UnitBuff(unit, GROUND.AURA)
	local now = Now()
	if aura then
		if A.aura ~= true then
			Trace("8178 seen on " .. Whose(unit))
		end
		local id, ends = Field(aura, "auraInstanceID"), Field(aura, "expirationTime")
		A.aura, A.doubt = true, nil
		A.id = Finite(id) and id or A.id
		A.ends = Finite(ends) and ends > 0 and ends or nil
	elseif why == "hidden" then
		local id = HiddenId(unit)
		if removed and id == nil and A.aura == true and now then
			if veiled then
				A.id, A.ends = nil, nil
				Doubt(A, ("8178 changed on %s while the game hid it, so no line"):format(Whose(unit)))
			else
				Lost(now, "its aura went while hidden", unit, A)
			end
			return
		end
		if A.aura ~= true then
			Trace(("8178 seen on %s, the game hiding its details"):format(Whose(unit)))
		end
		if removed or veiled or (A.ends and now and now >= A.ends - GROUND.END) then
			A.ends = nil
		end
		A.aura, A.veiled, A.doubt = true, true, nil
		A.id = id or (not removed and A.id) or nil
	elseif why == "none" and A.aura == true and now then
		if removed or A.veiled or AuraOpen() then
			Lost(now, removed and "its aura went" or "no longer found", unit, A)
		else
			Doubt(A, ("8178 not found on %s, but the game may be hiding it, so no line"):format(Whose(unit)))
		end
	end
end

local function Scan()
	for _, unit in ipairs(GROUND.UNITS) do
		local A = G.auras[unit]
		if (A == nil or A.aura == nil) and (unit == "player" or Ask(UnitExists, unit) == true) then
			Aura(nil, nil, unit)
		end
	end
end

local function Roster()
	for unit in pairs(GROUND.PARTY) do
		G.auras[unit] = nil
	end
	if G.up then
		Scan()
	end
end

local function Totem(_, slot)
	if IsSecret(slot) or slot ~= GROUND.SLOT then
		return
	end
	local now = Now()
	local what, ends, name = SlotRead()
	if what == nil or now == nil then
		return
	elseif what == "ground" then
		if not G.up then
			Fresh()
			Trace("totem up")
		end
		G.up, G.ends, G.name = true, ends or G.ends or now + GROUND.SECS, name or G.name
		Scan()
		return
	elseif what == "hidden" and G.airAt and now - G.airAt <= GROUND.SETTLE then
		return
	elseif what == "other" or not G.up then
		if G.up then
			Trace("totem down, as another air totem took its place")
		end
		Gone()
		return
	end
	local late = Late(now)
	Gone()
	if late then
		Trace("totem down, as " .. late)
		return
	end
	Trace(what == "hidden" and "totem slot hidden by the game, taken as down early" or "totem down early")
	Ended(now, "slot")
end

local function Aimed(aim)
	if Ask(UnitExists, aim) ~= true then
		return nil
	end
	local friend = Ask(UnitIsFriend, "player", aim)
	local name = Word(Ask(UnitName, aim))
	if friend == false or (name and name == (G.name or SpellName(GROUND.CAST))) then
		return false
	elseif friend == true and (Ask(UnitIsPlayer, aim) == true or Ask(UnitIsUnit, aim, "pet") == true) then
		return true
	end
	return nil
end

local function Aim(aim)
	if Ask(UnitExists, aim) ~= true then
		return nil
	end
	for _, unit in ipairs(GROUND.UNITS) do
		if Ask(UnitIsUnit, aim, unit) == true then
			return unit
		end
	end
	return nil
end

local function Begun(_, unit, channel)
	if Ask(UnitCanAttack, "player", unit) ~= true then
		return
	end
	local read = channel and UnitChannelInfo or UnitCastingInfo
	local now = Now()
	if type(read) ~= "function" or now == nil then
		return
	end
	local ok, name, _, _, from, to, _, a, b, c = pcall(read, unit)
	if not ok then
		return
	end
	local id, spell = nil, b
	if not channel then
		id, spell = Word(a), c
	end
	local length = Finite(from) and Finite(to) and to > from and (to - from) / 1000 or GROUND.LONG
	G.starts[unit] = { at = now, ends = now + math.min(length, GROUND.LONG), name = Word(name), spell = Finite(spell) and spell or nil, id = id }
end

local function Started(unit, id, now)
	local start = G.starts[unit]
	if start == nil or now < start.at or now > start.ends + GROUND.SLACK or (start.id and id and start.id ~= id) then
		return nil
	end
	G.starts[unit] = nil
	return start
end

local function Hear(unit, cast, spell)
	local now = Now()
	if now == nil or Ask(UnitCanAttack, "player", unit) ~= true then
		return
	end
	local aim = Aimed(unit .. "target")
	if aim == false then
		return
	end
	local id, name, far = Word(cast), nil, true
	local start = Started(unit, id, now)
	if not Finite(spell) and start then
		spell = start.spell
	end
	if Finite(spell) then
		if type(C_Spell) ~= "table" or Ask(C_Spell.IsSpellHarmful, spell) ~= true then
			return
		end
		local entry = SpellOf(spell)
		if entry and (entry.kind == "area" or entry.area == true or entry.school == 1 or entry.damage == "weapon") then
			return
		end
		far, name = entry == nil or entry.travel == true, SpellName(spell)
	end
	name = name or (start and start.name)
	local who = Word(Ask(UnitName, unit))
	if not Finite(spell) and aim ~= true then
		Trace(("enemy cast %s%s not counted, as its spell is hidden and its target is not a friendly player"):format(name or "hidden", who and (" from " .. who) or ""))
		return
	end
	local list = {}
	for _, c in ipairs(G.casts) do
		if (id and c.id == id) or (c.at == now and c.name == name and c.who == who) then
			return
		elseif now - c.at <= GROUND.KEEP then
			list[#list + 1] = c
		end
	end
	list[#list + 1] = { at = now, name = name, who = who, far = far, id = id, on = Aim(unit .. "target") }
	while #list > GROUND.MOST do
		G.droppedAt = list[1].at
		table.remove(list, 1)
	end
	G.casts = list
	Trace(("enemy cast heard: %s%s"):format(name or "hidden spell", who and (" from " .. who) or ""))
end

local function Cast(_, unit, cast, spell)
	if unit ~= "player" then
		if G.up then
			Hear(unit, cast, spell)
		end
		return
	elseif not Finite(spell) or not AirSet()[spell] then
		return
	end
	local now = Now()
	G.airAt = now
	if spell ~= GROUND.CAST then
		if G.up then
			Trace("totem down, as another air totem took its place")
		end
		Gone()
	elseif now then
		if not G.up then
			Trace("totem up")
		end
		G.up, G.ends = true, now + GROUND.SECS
		Fresh()
	end
end

local function Heard(_, event, unit, a, b, c)
	local plain = not IsSecret(unit)
	if event == "LOSS_OF_CONTROL_ADDED" or event == "LOSS_OF_CONTROL_UPDATE" then
		if H.pending and plain and (unit == nil or unit == "player") then
			Run(LockSeen)
		end
	elseif event == "PLAYER_TOTEM_UPDATE" then
		Run(Totem, unit)
	elseif event == "GROUP_ROSTER_UPDATE" then
		Run(Roster)
	elseif not plain or type(unit) ~= "string" then
		return
	elseif event == "UNIT_AURA" then
		if G.up and (unit == "player" or GROUND.PARTY[unit]) then
			Run(Aura, a, unit)
		end
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if unit == "player" or G.up then
			Run(Cast, unit, a, b)
		end
	elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
		if unit ~= "player" and G.up then
			Run(Begun, unit, event == "UNIT_SPELLCAST_CHANNEL_START")
		end
	elseif unit == "player" then
		Run(Stopped, b, c)
	end
end

local function Listen(event, on, unit)
	local frame = L.frame
	if on == (L.on[event] == true) then
		return
	elseif not on then
		pcall(frame.UnregisterEvent, frame, event)
		L.on[event] = nil
		return
	end
	local ok = unit ~= nil and type(frame.RegisterUnitEvent) == "function" and pcall(frame.RegisterUnitEvent, frame, event, unit)
	if not ok then
		ok = pcall(frame.RegisterEvent, frame, event)
	end
	L.on[event] = ok or nil
end

local function Sync()
	local want = { lock = LockChoice() ~= nil, ground = GroundChoice() ~= nil }
	if not (want.lock or want.ground) and not L.frame then
		return
	end
	if not L.frame then
		local ok, frame = pcall(CreateFrame, "Frame")
		if not ok or IsSecret(frame) or type(frame) ~= "table" or not pcall(frame.SetScript, frame, "OnEvent", Heard) then
			return
		end
		ns.Own[frame] = true
		L.frame = frame
	end
	for _, entry in ipairs(LISTEN) do
		Listen(entry[1], want[entry[2]], entry[3])
	end
end

Ready = function()
	H.pending = nil
	if not GroundOn() then
		Gone()
		G.casts = {}
	elseif not InFight() then
		local what, ends, name = SlotRead()
		if what == "ground" then
			if not G.up then
				Fresh()
			end
			G.up, G.ends, G.name = true, ends or G.ends, name or G.name
			Scan()
		elseif what == "none" or what == "other" then
			Gone()
		end
	end
	Sync()
end

local function ChoiceSummary(label, choice, count, free)
	if not choice then
		return label .. ": off."
	end
	local to, why = nil, nil
	if not ns.Enabled(KEY) then
		why = "Place combat numbers is off"
	elseif ns.PartStopped(KEY, PART) then
		why = "it stopped after an error, until /reload"
	else
		to, why = Channel(choice, free)
	end
	return ("%s: %s; %s. %d %s."):format(label, TO[choice], to and ("now to " .. PLACES[to]) or ("nothing sent now, as " .. why), count, count == 1 and "line" or "lines")
end

local function KickSummary()
	return ChoiceSummary(LABELS.kicks, KickChoice(), S.kicks)
end

local function Reason()
	if not ns.Enabled(KEY) then
		return nil, "Place combat numbers is off"
	elseif ns.PartStopped(KEY, PART) then
		return nil, "it stopped after an error, until /reload"
	elseif Opt("announce") ~= true then
		return nil, "Announce blocks, dodges and parries is off"
	end
	local to, why = Channel(Target())
	if to == nil then
		return nil, why
	end
	ReadRole()
	if not S.tank then
		return nil, S.by and ("you do not count as a tank (%s)"):format(S.by) or "you do not count as a tank"
	end
	return to
end

local function Summary()
	local to, why = Reason()
	local line = ("Announce to your group: %s, %s; %s. %d %s sent"):format(EVERY[Every()], TO[Target()],
		to and ("now to " .. PLACES[to]) or ("nothing sent now, as " .. why), S.sent, S.sent == 1 and "line" or "lines")
	if S.own > 0 then
		line = ("%s, %d shown only to you"):format(line, S.own)
	end
	if S.held > 0 then
		line = ("%s, %d not sent while the game closed addon chat"):format(line, S.held)
	end
	if S.refused > 0 then
		line = ("%s, %d refused by the game (%s)"):format(line, S.refused, tostring(S.why))
	end
	if Opt("announceDefensives") == true then
		line = ("%s; %d %s"):format(line, S.defs, S.defs == 1 and "defensive" or "defensives")
	end
	return line .. "."
end

local function Wanted()
	local list = {}
	for _, kind in ipairs(KINDS) do
		if Opt(ROWS[kind]) == true then
			list[#list + 1] = NOUNS[kind][2]
		end
	end
	return list
end

local function Report()
	if Opt("announce") ~= true then
		print("Announce blocks, dodges and parries: off. It is under Announce to your group on the You and warnings tab of Combat text.")
	else
		print(Summary())
	end
	ReadRole()
	if S.tank then
		print(("You count as a tank (%s)."):format(S.by or "your role"))
	else
		print(S.by and ("You do not count as a tank (%s)."):format(S.by) or "You do not count as a tank.")
	end
	local kinds = Wanted()
	print(("Kinds sent: %s."):format(#kinds > 0 and table.concat(kinds, ", ") or "none, as every kind is off"))
	local counted = Empty()
	for kind, count in pairs(S.total) do
		Add(counted, kind, nil, nil, count)
	end
	print(counted.n > 0 and ("Counted this session: %s."):format(Tally(counted)) or "Counted this session: none.")
	if S.last then
		print(("Last line: %s (%s)."):format(S.last, PLACES[S.lastTo] or "chat"))
	end
	if S.unmade then
		print("The game would not make a timer frame, so a line held back waits for your next block, dodge, parry or miss.")
	end
	print(KickSummary())
	print(ChoiceSummary(LABELS.lockout, LockChoice(), S.locks, true))
	if not NotShaman() then
		print(ChoiceSummary(LABELS.grounding, GroundChoice(), S.grounds, true))
		print(("Grounding trace: %s. /flatui announce trace turns it %s."):format(G.trace and "on" or "off", G.trace and "off" or "on"))
	end
	print(HELP[2])
end

local function Samples(every)
	local lines, kinds = {}, {}
	for _, kind in ipairs(KINDS) do
		if Opt(ROWS[kind]) == true then
			kinds[#kinds + 1] = kind
		end
	end
	if every == "each" then
		for _, sample in ipairs(SAMPLE_EACH) do
			if Opt(ROWS[sample[1]]) == true then
				local batch = Empty()
				Add(batch, sample[1], sample[2] or (sample[3] and (S.block or SAMPLE_BLOCK)) or nil, sample[3])
				lines[#lines + 1] = Line(batch)
			end
		end
		if kinds[1] then
			local batch = Empty()
			Add(batch, kinds[1], nil, nil, 3)
			lines[#lines + 1] = Line(batch)
		end
		return lines
	end
	local batch = Empty()
	for _, kind in ipairs(kinds) do
		Add(batch, kind, nil, nil, SAMPLE_COUNTS[every][kind])
	end
	if batch.n > 0 then
		lines[1] = Text(batch, every)
	end
	return lines
end

local function Test()
	local every = Every()
	if not InFight() then
		ReadBlock()
	end
	print(("Announce blocks, dodges and parries (%s), sample lines shown only to you, never sent:"):format(EVERY[every]))
	local lines = Samples(every)
	if #lines == 0 then
		print("  None, as every kind is off.")
	end
	for _, line in ipairs(lines) do
		print("  " .. line)
	end
	if Opt("announce") == true and Opt("announceDefensives") == true then
		local most = nil
		for _, a in pairs(Defensives()) do
			if most == nil or a.cd > most.cd then
				most = a
			end
		end
		print("  " .. DefLine(most and most.name or DEF_SAMPLE[1], most and most.secs or DEF_SAMPLE[2]))
	end
	local to, why = Reason()
	print(to and ("Now they would go to %s."):format(PLACES[to]) or ("Now nothing would be sent, as %s."):format(why))
	local choice = KickChoice()
	if choice then
		print(("Announce your interrupts (%s), a sample line shown only to you, never sent:"):format(TO[choice]))
		print("  " .. KickLine(KICK_SAMPLE))
		local kickTo, kickWhy = Channel(choice)
		print(kickTo and ("Now it would go to %s."):format(PLACES[kickTo]) or ("Now nothing would be sent, as %s."):format(kickWhy))
	end
	choice = LockChoice()
	if choice then
		local sample = LOCK.SAMPLE
		print(("%s (%s), sample lines shown only to you, never sent:"):format(LABELS.lockout, TO[choice]))
		print("  " .. LockLine(sample[1], sample[2], School(sample[3]), sample[4]))
		print("  Interrupted by " .. sample[1])
		local lockTo, lockWhy = Channel(choice, true)
		print(lockTo and ("Now they would go to %s."):format(PLACES[lockTo]) or ("Now nothing would be sent, as %s."):format(lockWhy))
	end
	choice = GroundChoice()
	if choice then
		print(("%s (%s), sample lines shown only to you, never sent:"):format(LABELS.grounding, TO[choice]))
		print("  " .. GroundLine(GROUND.SAMPLE[1], GROUND.SAMPLE[2]))
		print("  " .. GroundLine(nil, GROUND.SAMPLE[2]))
		local groundTo, groundWhy = Channel(choice, true)
		print(groundTo and ("Now they would go to %s."):format(PLACES[groundTo]) or ("Now nothing would be sent, as %s."):format(groundWhy))
	end
end

function ns.AnnounceSend(text, chatType, target)
	local info = C_ChatInfo
	local fn = type(info) == "table" and not IsSecret(info) and info.SendChatMessage or nil
	if type(fn) ~= "function" then
		fn = _G.SendChatMessage
	end
	if type(fn) ~= "function" then
		return false, "the game gives no way to send a chat line"
	end
	local ok, err = pcall(fn, text, chatType, nil, target)
	if not ok then
		return false, tostring(err)
	end
	return true
end

function ns.AnnounceKicksChanged()
	Run(Apply)
	if type(ns.CastLandSync) == "function" then
		ns.CastLandSync()
	end
end

function ns.AnnounceInstanceUnused()
	local lock, ground = LockChoice(), GroundChoice()
	return Opt("announce") ~= true and KickChoice() == nil and (lock == nil or lock == "self") and (ground == nil or ground == "self")
end

function ns.AnnounceGroundingUnused()
	return NotShaman()
end

function ns.AnnounceChanged(path)
	Run(Apply)
	if path == KEY .. ".announce" and Opt("announce") == true and not InFight() and type(ns.PanelShown) == "function" and ns.PanelShown() == true then
		print("Announce blocks, dodges and parries: on. /flatui announce test shows sample lines in your own chat window only.")
	end
end

local function Traced()
	G.trace = not G.trace
	if not G.trace then
		print("Grounding trace off.")
		return
	end
	print("Grounding trace on: a line in your own chat window for each step of a Grounding Totem announce, until you type /flatui announce trace again.")
	if NotShaman() then
		print("Grounding trace: you are not a shaman, so nothing is traced.")
	elseif not GroundOn() then
		local why = GroundChoice() == nil and "Announce grounded spells is off" or not ns.Enabled(KEY) and "Place combat numbers is off" or "it stopped after an error, until /reload"
		print(("Grounding trace: nothing is traced, as %s."):format(why))
	end
end

local function Slash(rest)
	local word = (type(rest) == "string" and rest or ""):lower():match("^%s*(%S*)") or ""
	if word == "test" then
		Test()
	elseif word == "trace" then
		Traced()
	elseif word == "" then
		Report()
	else
		for _, line in ipairs(HELP) do
			print(line)
		end
	end
end

ns.AddEvent(KEY, "UNIT_COMBAT", function(_, action, flag, amount)
	Run(Hit, action, flag, amount)
end, function(unit)
	return not IsSecret(unit) and unit == "player" and Opt("announce") == true
end)

ns.AddEvent(KEY, "UNIT_SPELLCAST_SUCCEEDED", function(unit, cast, spell)
	Run(Used, unit, cast, spell)
end, function(unit)
	return not IsSecret(unit) and unit == "player" and Opt("announceDefensives") == true and Opt("announce") == true
end)

ns.AddEvent(KEY, "PLAYER_ENTERING_WORLD", function()
	if ns.AnnounceKicksOn() and type(ns.CastLandSync) == "function" then
		ns.CastLandSync()
	end
	if LockChoice() or GroundChoice() then
		Run(Ready)
	end
end)

ns.AddStart(KEY, function()
	if LockChoice() or GroundChoice() then
		Run(Ready)
	end
end)

for _, event in ipairs(STALE_EVENTS) do
	ns.AddEvent(KEY, event, function()
		S.roleStale = true
	end)
end

ns.AddEvent(KEY, "PLAYER_REGEN_DISABLED", function()
	S.roleStale = true
	if Opt("announce") == true then
		Run(Begin)
	end
end)

ns.AddEvent(KEY, "PLAYER_REGEN_ENABLED", function()
	if Opt("announce") == true then
		Run(Finish)
	end
end)

ns.AddEvent(KEY, "PLAYER_EQUIPMENT_CHANGED", function()
	if Opt("announce") == true and not InFight() then
		Run(ReadBlock)
	end
end)

ns.AddStatus(KEY, function()
	local lines = {}
	if On() then
		lines[1] = Summary()
	end
	if ns.AnnounceKicksOn() then
		lines[#lines + 1] = KickSummary()
	end
	if LockOn() and (LockChoice() ~= "self" or S.locks > 0) then
		lines[#lines + 1] = ChoiceSummary(LABELS.lockout, LockChoice(), S.locks, true)
	end
	if GroundOn() and (GroundChoice() ~= "self" or S.grounds > 0) then
		lines[#lines + 1] = ChoiceSummary(LABELS.grounding, GroundChoice(), S.grounds, true)
	end
	return lines
end)

ns.AddSlash(KEY, "announce", Slash, HELP)
