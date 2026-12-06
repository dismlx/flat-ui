local _, ns = ...

local TM = ns.TestMode
if type(TM) ~= "table" then
	return
end

local CASTS = {
	{ id = "castPlayer", game = "PlayerCastingBarFrame", module = "castbars", opt = "player", label = "Cast bar", offset = 0, ticks = 5,
		names = { channel = "Drain Life" } },
	{ id = "castTarget", game = "TargetFrameSpellBar", module = "castbars", opt = "target", label = "Target cast bar", unit = "target", offset = 0.8,
		small = true, kick = "ready", aim = "> You", round = "target", names = { cast = "Fireball", shield = "Polymorph" }, darkNames = { cast = "Fear" } },
	{ id = "castFocus", game = "FocusFrameSpellBar", module = "castbars", opt = "focus", label = "Focus cast bar", unit = "focus", offset = 1.6,
		small = true, kick = "far", cool = 1.5, aim = "> You", names = { cast = "Frostbolt", shield = "Fear" } },
	{ id = "castPet", game = "PetCastingBarFrame", module = "castbars", opt = "pet", label = "Pet cast bar", unit = "pet", offset = 2.4,
		round = "pet", names = { cast = "Firebolt" } },
	{ id = "castBoss", game = "Boss1TargetFrameSpellBar", module = "unitframes", opt = "boss", label = "Boss cast bar", unit = "boss", offset = 1.2,
		small = true, names = { cast = "Shadow Bolt Volley", shield = "Enrage" } },
}
local ROUNDS = {
	player = { { "cast", 2.5, 0.5 }, { "channel", 2.5, 0.5 }, { "interrupted", 1, 0 } },
	enemy = { { "cast", 2.5, 0.5 }, { "shield", 2.5, 0.5 } },
	target = { { "cast", 1.8, 0 }, { "interrupted", 1, 0.5 }, { "shield", 2.5, 0.5 } },
	pet = { { "cast", 2, 0.5 } },
	dark = { { "channel", 5, 0.6 }, { "interrupted", 1, 0.5 } },
}
local SWINGS = {
	{ id = "swingMain", game = "SwingTimerMainHandFrame", hand = "main", label = "Main hand swing timer", offset = 0 },
	{ id = "swingOff", game = "SwingTimerOffHandFrame", hand = "off", label = "Off hand swing timer", offset = 0.9, classes = { WARRIOR = true, ROGUE = true } },
	{ id = "swingRanged", game = "SwingTimerRangedFrame", hand = "ranged", label = "Ranged swing timer", offset = 0.4, classes = { HUNTER = true } },
}
local SWING_PERIOD = 2.6
local AURA_SIZE, AURA_GAP, AURA_TALL = 30, 5, 42
local DEBUFFS = {
	{ icon = "Interface\\Icons\\Spell_Frost_FrostNova", kind = 1, seconds = 18 },
	{ icon = "Interface\\Icons\\Spell_Shadow_CurseOfSargeras", kind = 2, seconds = 45 },
	{ icon = "Interface\\Icons\\Spell_Nature_CorrosiveBreath", kind = 4, seconds = 130 },
}
local BUFFS = { { kind = nil, seconds = 25 }, { kind = nil, seconds = 290 }, { kind = nil, seconds = 1700 } }
local AURA_GOLD = { 1, 0.82, 0 }
local AURA_WARN, AURA_RED, AURA_GAME_WHITE = 10, { 1, 0.3, 0.3 }, 90
local ROLL_BOX, ROLL_STEP, ROLL_W, ROLL_TIME, ROLL_WARN = "FlatUILootRolls", 100, 277, 10, 5
local ROLL_ITEMS = { { icon = 2, name = "Sturdy Shield", quality = 2 }, { icon = 3, name = "Royal Crown", quality = 3 } }
local MIRROR_TIME = 30
local PLATE_UP, PLATE_ROUND, PLATE_CAST, THREAT_EVERY = 160, 3, 2.5, 3
local THREAT = { "threatGood", "threatTransition", "threatBad" }
local DIM = { 0.66, 0.68, 0.62 }

local function Class()
	if type(UnitClass) ~= "function" then
		return nil
	end
	local ok, _, class = pcall(UnitClass, "player")
	if ok and not ns.IsSecret(class) and type(class) == "string" then
		return class
	end
	return nil
end

local function Phase(round, offset, now)
	local total = 0
	for _, step in ipairs(round) do
		total = total + step[2] + step[3]
	end
	local t = (now + offset) % total
	for _, step in ipairs(round) do
		local length = step[2] + step[3]
		if t < length then
			local run = math.min(1, t / step[2])
			local state = step[1]
			if state == "channel" then
				return state, 1 - run, step[2] * (1 - run), t, step[2]
			elseif state == "interrupted" then
				return state, 1, 0, t, step[2]
			end
			return state, run, step[2] * (1 - run), t, step[2]
		end
		t = t - length
	end
	return round[1][1], 0, round[1][2], 0, round[1][2]
end

local function Now()
	local ok, now = pcall(GetTime)
	return ok and ns.Finite(now) and now or 0
end

local function EditMode()
	return type(ns.EditModeOpen) == "function" and ns.EditModeOpen() == true
end

local function Dark()
	return type(ns.CastDark) == "function" and ns.CastDark() == true
end

local function CastName(spec, state)
	if state == "interrupted" then
		return type(_G.INTERRUPTED) == "string" and _G.INTERRUPTED or "Interrupted"
	end
	return Dark() and spec.darkNames and spec.darkNames[state] or spec.names[state]
end

local function KickOf(spec, state, into)
	if spec.cool and state == "cast" and ns.Finite(into) and into < spec.cool then
		return "cooling"
	end
	return spec.kick
end

local function CastStandIn(spec)
	local function Round()
		if spec.opt == "player" and Dark() then
			return ROUNDS.dark
		end
		return ROUNDS[spec.round or (spec.opt == "player" and "player" or "enemy")]
	end
	local function PlainBar(holder)
		local bar = CreateFrame("StatusBar", nil, holder)
		ns.Own[bar] = true
		bar:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
		bar:SetSize(150, 10)
		bar:SetStatusBarTexture(ns.BarFile("game"))
		bar:SetMinMaxValues(0, 1)
		bar:SetValue(0)
		local back = bar:CreateTexture(nil, "BACKGROUND")
		ns.Own[back] = true
		back:SetAllPoints(bar)
		back:SetColorTexture(0, 0, 0, 0.5)
		local spark = bar:CreateTexture(nil, "OVERLAY")
		ns.Own[spark] = true
		spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
		pcall(spark.SetBlendMode, spark, "ADD")
		spark:SetSize(6, 16)
		local name = ns.OwnText(bar, "OVERLAY", "GameFontHighlightSmall")
		if name then
			name:SetPoint("CENTER", bar, "CENTER", 0, 0)
		end
		return { plain = true, bar = bar, spark = spark, name = name, w = 150 }
	end
	local function Plain(row, state, part, name)
		local r, g, b = 1, 0.7, 0
		if state == "shield" then
			r, g, b = 0.7, 0.7, 0.7
		elseif state == "interrupted" then
			r, g, b = 1, 0, 0
		end
		part = ns.Finite(part) and math.max(0, math.min(1, part)) or 0
		row.bar:SetStatusBarColor(r, g, b)
		row.bar:SetValue(part)
		row.spark:ClearAllPoints()
		row.spark:SetPoint("CENTER", row.bar, "LEFT", row.w * part, 0)
		row.spark:SetShown(state ~= "interrupted")
		if row.name and (name or row.state ~= state) then
			row.name:SetText(name or CastName(spec, state))
		end
		row.state = state
	end
	local function Shows(holder, state, part, left, into, total)
		if spec.opt == "player" and state == "interrupted" and holder.row.state ~= "interrupted" and type(ns.CastKickedSample) == "function" then
			pcall(ns.CastKickedSample)
		end
		if spec.opt == "target" and holder.row.state ~= state then
			if state == "cast" and type(ns.CastWatchSample) == "function" then
				pcall(ns.CastWatchSample, "target")
			elseif state == "interrupted" and type(ns.CastLandSample) == "function" then
				pcall(ns.CastLandSample)
				if type(ns.CastLandWordSample) == "function" then
					pcall(ns.CastLandWordSample)
				end
			end
		end
		if holder.row.plain then
			Plain(holder.row, state, part)
		else
			if spec.cool then
				ns.DrawCasts.CastKick(holder.row, KickOf(spec, state, into), spec.cool - (into or 0), state)
			end
			ns.DrawCasts.CastProgress(holder.row, state, part, left, holder.row.state ~= state and CastName(spec, state) or nil, total)
		end
		holder.row.bar:SetAlpha(state == "interrupted" and not Dark() and (0.45 + 0.55 * math.abs(math.cos(into * 6))) or 1)
	end
	TM.StandIn({
		id = spec.id,
		module = spec.module,
		game = spec.game,
		label = spec.label,
		fit = true,
		gate = spec.unit and function()
			return (type(ns.DrawCasts) == "table" or spec.opt == "boss") and TM.Shown(spec.unit)
		end or nil,
		Build = function(holder)
			if type(ns.DrawCasts) ~= "table" and spec.opt == "boss" then
				holder.row = PlainBar(holder)
				return
			end
			holder.row = ns.DrawCasts.Cast(holder, { opt = spec.opt, small = spec.small, shield = true, time = "",
				name = spec.opt == "player" and "Shadow Bolt" or spec.names.cast, rank = spec.opt == "player" and "Rank 3" or nil,
				ticks = spec.ticks, aim = spec.aim, kick = spec.cool and "cooling" or nil })
			holder.row.bar:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
		end,
		Paint = function(holder, w, h)
			local state, part, left, into, total = Phase(Round(), spec.offset, Now())
			if holder.row.plain then
				local row = holder.row
				row.w = ns.Finite(w) and w or 150
				row.bar:SetSize(row.w, ns.Finite(h) and h or 10)
				Plain(row, state, part, CastName(spec, state))
			else
				ns.DrawCasts.PaintCast(holder.row, spec.opt, state, part, w, h, CastName(spec, state), KickOf(spec, state, into))
			end
			Shows(holder, state, part, left, into, total)
		end,
		Animate = function(holder, _, now)
			Shows(holder, Phase(Round(), spec.offset, now))
		end,
	})
end

local function SwingPlays(spec)
	local api = C_CVar
	if type(api) == "table" and type(api.GetCVarBool) == "function" then
		local ok, on = pcall(api.GetCVarBool, "showSwingTimer")
		if ok and not ns.IsSecret(on) and on == false then
			return false
		end
	end
	local frame = rawget(_G, spec.game)
	local visibility = type(frame) == "table" and not ns.Forbidden(frame) and rawget(frame, "visibility") or nil
	local enum = type(Enum) == "table" and not ns.IsSecret(Enum) and Enum.EditModeSwingTimerVisibility
	local hidden = type(enum) == "table" and ns.Finite(enum.Hidden) and enum.Hidden or 2
	if not ns.IsSecret(visibility) and visibility == hidden then
		return false
	end
	if spec.hand == "main" or type(UnitAttackSpeed) ~= "function" then
		return true
	end
	local ok, _, off, ranged = pcall(UnitAttackSpeed, "player")
	local speed = spec.hand == "off" and off or ranged
	if not ok or ns.IsSecret(speed) then
		return true
	end
	return ns.Finite(speed) and speed > 0
end

local function SwingStandIn(spec)
	local function Shows(holder, now)
		local run = ((now + spec.offset) / SWING_PERIOD) % 1
		ns.DrawCasts.SwingProgress(holder.row, run, SWING_PERIOD * (1 - run))
	end
	TM.StandIn({
		id = spec.id,
		module = "swing",
		game = spec.game,
		label = spec.label,
		fit = true,
		gate = function()
			if spec.classes then
				local class = Class()
				if class == nil or spec.classes[class] ~= true then
					return false
				end
			end
			return SwingPlays(spec)
		end,
		Build = function(holder)
			holder.row = ns.DrawCasts.Swing(holder, spec.hand, SWING_PERIOD)
			holder.row.timer:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
		end,
		Paint = function(holder, w)
			ns.DrawCasts.PaintSwing(holder.row, w)
			Shows(holder, Now())
		end,
		Animate = function(holder, _, now)
			Shows(holder, now)
		end,
	})
end

local function HasAura(filter)
	local api = C_UnitAuras
	if type(api) ~= "table" or ns.IsSecret(api) or type(api.GetAuraSlots) ~= "function" or InCombatLockdown() then
		return true
	end
	local ok, _, first = pcall(api.GetAuraSlots, "player", filter, 1)
	if not ok or ns.IsSecret(first) then
		return true
	end
	return first ~= nil
end

local function AuraTime(seconds)
	local fn = _G.SecondsToTimeAbbrev
	if type(fn) ~= "function" then
		return ("%d"):format(seconds)
	end
	local ok, form, number = pcall(fn, seconds)
	if not ok or type(form) ~= "string" then
		return ("%d"):format(seconds)
	end
	local cooldown = _G.COOLDOWN_DURATION_MIN
	local format = ns.Get("hud.enabled") == true and ns.Get("hud.durationFormat")
	if format == "clock" and seconds < 3600 then
		if seconds >= 60 then
			return ("%d:%02d"):format(math.floor(seconds / 60), math.floor(seconds % 60))
		end
		return ("%d"):format(math.max(0, seconds))
	end
	if format == "clock" and seconds < 86400 then
		return ("%dh%02d"):format(math.floor(seconds / 3600), math.floor(seconds % 3600 / 60))
	end
	if (format == "tight" or format == "clock") and type(cooldown) == "string" and not cooldown:find("%%d%s") then
		form = form:gsub("(%%d)%s+", "%1")
	end
	local done, text = pcall(string.format, form, number)
	return done and text or ""
end

local function AuraColour(holder, cell, left)
	if holder.mode == "warn" and left < holder.under then
		cell.time:SetTextColor(AURA_RED[1], AURA_RED[2], AURA_RED[3])
	elseif holder.mode == "game" and left >= AURA_GAME_WHITE then
		cell.time:SetTextColor(AURA_GOLD[1], AURA_GOLD[2], AURA_GOLD[3])
	else
		cell.time:SetTextColor(1, 1, 1)
	end
end

local function AuraStandIn(id, game, label, list, filter)
	local function Times(holder, now)
		for index, aura in ipairs(list) do
			local exact = aura.seconds - (now % aura.seconds)
			local left = math.ceil(exact)
			local words
			if exact > 0 and exact < (holder.tenths or 0) then
				words = ("%.1f"):format(exact)
			end
			local cell = holder.cells[index]
			local shown = words or left
			if cell.left ~= shown then
				cell.left = shown
				cell.time:SetText(words or AuraTime(left))
				AuraColour(holder, cell, words and exact or left)
			end
		end
	end
	TM.StandIn({
		id = id,
		module = "hud",
		game = game,
		label = label,
		corner = "TOPRIGHT",
		gate = function()
			local frame = rawget(_G, game)
			return type(frame) == "table" and not ns.Forbidden(frame) and ns.MoverShown(frame) == true
		end,
		real = function()
			return EditMode() or HasAura(filter)
		end,
		Build = function(holder)
			local DH = ns.DrawHud
			holder.cells = {}
			local width = #list * AURA_SIZE + (#list - 1) * AURA_GAP
			for index, aura in ipairs(list) do
				local x = width - index * AURA_SIZE - (index - 1) * AURA_GAP
				holder.cells[index] = DH.Aura(holder, x, 0, AURA_SIZE, aura.icon or DH.ICONS[index], aura.kind and DH.DebuffColour(aura.kind) or nil)
			end
		end,
		Paint = function(holder)
			local colour = ns.Get("hud.durationColour")
			local on = ns.Get("hud.enabled") == true
			holder.mode = on and (colour == "warn" or colour == "white") and colour or "game"
			holder.under = type(ns.AuraWarnAt) == "function" and ns.AuraWarnAt() or AURA_WARN
			holder.tenths = on and type(ns.AuraTenthsAt) == "function" and ns.AuraTenthsAt() or 0
			for index, aura in ipairs(list) do
				local cell = holder.cells[index]
				ns.DrawHud.PaintAura(cell, aura.kind)
				cell.left = nil
			end
			Times(holder, Now())
			return #list * AURA_SIZE + (#list - 1) * AURA_GAP, AURA_TALL
		end,
		Animate = function(holder, _, now)
			Times(holder, now)
		end,
	})
end

local function RollShown()
	for index = 1, 4 do
		local frame = _G["GroupLootFrame" .. index]
		if type(frame) == "table" and type(ns.MoverShown) == "function" and ns.MoverShown(frame) == true then
			return true
		end
	end
	return false
end

local function RollTimers(holder, now)
	local sound = ns.Get("hud.lootRolls") == true and ns.Get("hud.lootRollTime") == true and ns.Get("hud.lootRollSound") ~= "none"
		and type(ns.LootRollSound) == "function"
	for index, roll in ipairs(holder.rolls) do
		local run = ((now + (index - 1) * 3) % ROLL_TIME) / ROLL_TIME
		local secs = math.max(1, math.ceil(60 * (1 - run)))
		roll.timer:SetValue(100 * (1 - run))
		ns.DrawHud.RollTime(roll, secs)
		if sound and secs <= ROLL_WARN and ns.Finite(roll.lastSecs) and roll.lastSecs > ROLL_WARN and TM.Sound("hud.lootRoll") then
			ns.LootRollSound()
		end
		roll.lastSecs = secs
	end
end

TM.StandIn({
	id = "loot",
	module = "hud",
	game = "UIParent",
	label = "Loot rolls",
	corner = "BOTTOMLEFT",
	real = RollShown,
	Build = function(holder)
		local DH = ns.DrawHud
		holder.rolls = {}
		for index, item in ipairs(ROLL_ITEMS) do
			holder.rolls[index] = DH.Roll(holder, DH.ICONS[item.icon], item.name, DH.QUALITY[item.quality], ROLL_W)
		end
	end,
	Paint = function(holder)
		local down = ns.Get("hud.lootRollsGrow") == "down" and type(ns.MoverSaved) == "function" and ns.MoverSaved(ROLL_BOX) == true
		local x, y
		if type(ns.MoverSpot) == "function" then
			x, y = ns.MoverSpot(ROLL_BOX, down and "TOP" or "BOTTOM")
		end
		for index, roll in ipairs(holder.rolls) do
			local frame = roll.roll.frame
			frame:ClearAllPoints()
			if ns.Finite(x) and ns.Finite(y) then
				if down then
					frame:SetPoint("TOP", holder, "BOTTOMLEFT", x, y - ROLL_STEP * (index - 1))
				else
					frame:SetPoint("BOTTOM", holder, "BOTTOMLEFT", x, y + ROLL_STEP * (index - 1))
				end
				ns.DrawHud.PaintRoll(roll)
				frame:Show()
			else
				frame:Hide()
			end
		end
		RollTimers(holder, Now())
		return 1, 1
	end,
	Animate = function(holder, _, now)
		RollTimers(holder, now)
	end,
})

local function MirrorShown()
	local container = _G.MirrorTimerContainer
	if type(container) ~= "table" or ns.IsSecret(container) or ns.Forbidden(container) or type(ns.MoverShown) ~= "function" then
		return true
	end
	local timers = container.mirrorTimers
	if type(timers) ~= "table" or ns.IsSecret(timers) then
		return true
	end
	for _, timer in pairs(timers) do
		if type(timer) == "table" and not ns.IsSecret(timer) and ns.MoverShown(timer) == true then
			return true
		end
	end
	return false
end

TM.StandIn({
	id = "mirror",
	module = "hud",
	game = "MirrorTimerContainer",
	label = "Timer bars",
	corner = "TOP",
	real = MirrorShown,
	Build = function(holder)
		holder.mirror = ns.DrawHud.Mirror(holder)
		holder.mirror.frame:SetPoint("TOP", holder, "TOP", 0, 0)
	end,
	Paint = function(holder)
		ns.DrawHud.PaintMirror(holder.mirror)
		ns.DrawHud.MirrorTime(holder.mirror, MIRROR_TIME - Now() % MIRROR_TIME, MIRROR_TIME)
		return 206, 32
	end,
	Animate = function(holder, _, now)
		ns.DrawHud.MirrorTime(holder.mirror, MIRROR_TIME - now % MIRROR_TIME, MIRROR_TIME)
	end,
})

local function Rounds(spec, now)
	local round = math.floor(now / THREAT_EVERY)
	spec.questHave = 3 + round % 6
	if spec.combo ~= nil then
		spec.combo = 1 + round % 5
	end
end

local function PlateMoves(holder, now)
	local P, p, spec = ns.SetupDrawPlates, holder.plate, holder.spec
	local t = now % PLATE_ROUND
	local run = math.min(1, t / PLATE_CAST)
	P.CastProgress(p, run, PLATE_CAST * (1 - run))
	local threat = THREAT[math.floor(now / THREAT_EVERY) % #THREAT + 1]
	if spec.threat ~= threat then
		spec.threat = threat
		Rounds(spec, now)
		P.Health(p, spec)
		if p.o and p.m then
			P.Combo(p, spec, p.o, p.m)
			P.Threat(p, spec, p.o, p.m)
			P.QuestMark(p, spec, p.o, p.m)
			if type(ns.PlateMarkSample) == "function" then
				pcall(ns.PlateMarkSample, p, spec, p.o, p.m)
			end
		end
	end
end

TM.StandIn({
	id = "plate",
	module = "nameplates",
	game = "UIParent",
	label = "Sample nameplate",
	corner = "CENTER",
	real = function()
		return false
	end,
	Build = function(holder)
		local P = ns.SetupDrawPlates
		holder.state = { stage = holder, plates = {}, parts = {}, outlines = {}, still = function() return not TM.Moving() end }
		holder.plate = P.NewPlate(holder.state, holder)
		holder.caption = ns.OwnText(holder, "OVERLAY", "GameFontHighlightSmall")
		if holder.caption then
			holder.caption:SetText("Sample nameplate")
			holder.caption:SetTextColor(DIM[1], DIM[2], DIM[3])
		end
		local class = Class()
		holder.spec = { name = "Defias Pillager", level = 18, health = 0.7, auras = { count = 3 }, quest = true, target = true,
			overpower = class == "WARRIOR" or class == "HUNTER", combo = (class == "ROGUE" or class == "DRUID") and 1 or nil,
			cast = { name = "Shadow Bolt", share = 0, left = PLATE_CAST } }
	end,
	Paint = function(holder)
		local P, p, spec = ns.SetupDrawPlates, holder.plate, holder.spec
		local now = Now()
		local run = math.min(1, (now % PLATE_ROUND) / PLATE_CAST)
		spec.cast.share, spec.cast.left = run, PLATE_CAST * (1 - run)
		spec.threat = THREAT[math.floor(now / THREAT_EVERY) % #THREAT + 1]
		Rounds(spec, now)
		local box = P.Plate(p, spec, P.Sets())
		p.f:ClearAllPoints()
		p.f:SetPoint("BOTTOM", holder, "CENTER", 0, PLATE_UP)
		if holder.caption then
			holder.caption:ClearAllPoints()
			holder.caption:SetPoint("TOP", p.f, "BOTTOM", 0, (box and ns.Finite(box.b) and box.b or 0) - 4)
		end
		return 1, 1
	end,
	Animate = function(holder, _, now)
		PlateMoves(holder, now)
	end,
})

for _, spec in ipairs(CASTS) do
	CastStandIn(spec)
end
for _, spec in ipairs(SWINGS) do
	SwingStandIn(spec)
end
AuraStandIn("debuffs", "DebuffFrame", "Debuffs", DEBUFFS, "HARMFUL")
AuraStandIn("buffs", "BuffFrame", "Buffs", BUFFS, "HELPFUL")

local RING_EVERY = 3
local ring = { next = 0 }
local watcher = CreateFrame("Frame")
ns.Own[watcher] = true

local function RingSample(_, elapsed)
	if not (TM.IsOn() and TM.Moving()) or type(ns.CursorRingSample) ~= "function" then
		return
	end
	ring.next = ring.next - (elapsed or 0)
	if ring.next <= 0 then
		ring.next = RING_EVERY
		pcall(ns.CursorRingSample)
	end
end

if type(TM.Watch) == "function" then
	TM.Watch(function(on)
		ring.next = 0
		if type(ns.CursorRingChanged) == "function" then
			pcall(ns.CursorRingChanged)
		end
		watcher:SetScript("OnUpdate", on and RingSample or nil)
	end)
end
