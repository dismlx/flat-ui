local _, ns = ...

local KEY, PART = "combattext", "pet warnings"
local MOVER, WIDTH, TALL, X, Y, HEIGHT, GAP, ICON_GAP = "FlatUICombatCues", 200, 170, 0, 100, 25, 2, 4
local BREATHE_TO, BREATHE_TIME, FASTEST, PACE_STEP, WARN_FADE = 0.55, 0.6, 0.2, 0.05, 0.25
local GRACE_WORLD, GRACE_BACK, GRACE_LEFT, POLL, PAINT_GAP, LOW_AT = 6, 4, 1.5, 1, 1, 0.35
local WORDS = { missing = "Pet missing", dead = "Pet dead", low = "Pet" }
local CLASSES = { HUNTER = true, WARLOCK = true }
local SUMMONS = { WARLOCK = { 30146, 691, 712, 697, 688 }, HUNTER = { 883 } }
local REVIVE = 982
local SACRIFICE = { 18789, 18790, 18791, 18792 }
local ICONS = { WARLOCK = "Interface\\Icons\\Spell_Shadow_SummonImp", HUNTER = "Interface\\Icons\\Ability_Hunter_BeastCall" }
local KITS = { spell = 1, chimes = 2, bell = 3, warhorn = 4, raid = 5, alarm = 6, whisper = 7 }
local SAMPLE_SHARE = 0.23
local UNIT_EVENTS = { UNIT_HEALTH = true, UNIT_MAXHEALTH = true }
local PLAYER_EVENTS = { UNIT_PET = true, UNIT_ENTERED_VEHICLE = true, UNIT_EXITED_VEHICLE = true }
local EVENTS = { "UNIT_PET", "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE", "PLAYER_ENTERING_WORLD", "PLAYER_UPDATE_RESTING", "PLAYER_MOUNT_DISPLAY_CHANGED",
	"PLAYER_CONTROL_GAINED", "PLAYER_CONTROL_LOST", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "PET_BAR_UPDATE" }

local S = { missingShown = 0, lowShown = 0, sounds = 0 }

local function Opt(key)
	return ns.Get(KEY .. "." .. key)
end

local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, answer = pcall(fn, ...)
	if ok and not ns.IsSecret(answer) then
		return answer
	end
	return nil
end

local function Now()
	local now = Ask(GetTime)
	return ns.Finite(now) and now or nil
end

local function Class()
	if S.class == nil then
		local ok, _, token = pcall(UnitClass, "player")
		if ok and not ns.IsSecret(token) and type(token) == "string" then
			S.class = token
		end
	end
	return S.class
end

local function PetClass()
	return CLASSES[Class()] == true
end

local function On()
	return ns.Enabled(KEY) and not ns.PartStopped(KEY, PART) and PetClass()
end

local function MissingWanted()
	return On() and Opt("petMissing") == true
end

local function LowWanted()
	return On() and Opt("petLow") == true
end

local function InterfaceShown()
	if UIParent == nil or ns.Forbidden(UIParent) then
		return false
	end
	return Ask(UIParent.IsShown, UIParent) == true
end

local function Known(id)
	local book = type(C_SpellBook) == "table" and C_SpellBook or {}
	return Ask(book.IsSpellKnown, id) == true or Ask(book.IsSpellKnownOrInSpellBook, id) == true or Ask(IsPlayerSpell, id) == true or Ask(IsSpellKnown, id) == true
end

local function FindSummon()
	for _, id in ipairs(SUMMONS[Class()] or {}) do
		if Known(id) then
			return id
		end
	end
	return nil
end

local function Texture(id)
	local file = id and (Ask(type(C_Spell) == "table" and C_Spell.GetSpellTexture, id) or Ask(GetSpellTexture, id))
	if (type(file) == "number" and file > 0) or (type(file) == "string" and file ~= "") then
		return file
	end
	return ICONS[Class()]
end

local function Sound(key)
	local sound = ns.SOUNDS and ns.SOUNDS[KITS[Opt(key)] or 0]
	if sound and InterfaceShown() and type(ns.PlayKit) == "function" and ns.PlayKit(sound[1]) then
		S.sounds = S.sounds + 1
	end
end

local function Template()
	local ok, font = pcall(function()
		return _G.CombatTextFont
	end)
	if ok and not ns.IsSecret(font) and type(font) == "table" then
		return "CombatTextFont"
	end
	return "NumberFontNormalHuge"
end

local function Breathe(region)
	local ok, group, pulse = pcall(function()
		local made = region:CreateAnimationGroup()
		made:SetLooping("BOUNCE")
		local fade = made:CreateAnimation("Alpha")
		fade:SetFromAlpha(1)
		fade:SetToAlpha(BREATHE_TO)
		fade:SetDuration(BREATHE_TIME)
		pcall(fade.SetSmoothing, fade, "IN_OUT")
		return made, fade
	end)
	if ok and not ns.IsSecret(group) and type(group) == "table" then
		return group, pulse
	end
	return nil, nil
end

local function Animate(group, play)
	if group then
		pcall(group.Stop, group)
		if play then
			pcall(group.Play, group)
		end
	end
end

local function MakeRec(frame, template, icon)
	local made, holder = pcall(CreateFrame, "Frame", nil, frame)
	if not made or ns.IsSecret(holder) or type(holder) ~= "table" then
		return nil
	end
	ns.Own[holder] = true
	local ok, body = pcall(CreateFrame, "Frame", nil, holder)
	if not ok or ns.IsSecret(body) or type(body) ~= "table" then
		return nil
	end
	ns.Own[body] = true
	local line = ns.OwnText(body, "OVERLAY", template)
	if not line then
		return nil
	end
	for _, each in ipairs({ holder, body }) do
		pcall(each.SetAllPoints, each, frame)
		pcall(each.EnableMouse, each, false)
	end
	pcall(holder.Hide, holder)
	pcall(line.SetJustifyH, line, "CENTER")
	local rec = { holder = holder, body = body, line = line, on = false }
	if icon then
		local done, tex = pcall(body.CreateTexture, body, nil, "OVERLAY")
		if done and not ns.IsSecret(tex) and type(tex) == "table" then
			ns.Own[tex] = true
			pcall(tex.SetTexCoord, tex, 0.08, 0.92, 0.08, 0.92)
			rec.icon = tex
		end
	end
	rec.breathe, rec.pulse = Breathe(body)
	return rec
end

local function Make()
	if S.frame then
		return true
	elseif S.unmade or type(CreateFrame) ~= "function" or UIParent == nil then
		return false
	end
	local made, frame = pcall(CreateFrame, "Frame", nil, UIParent)
	if not made or ns.IsSecret(frame) or type(frame) ~= "table" then
		S.unmade = true
		return false
	end
	ns.Own[frame] = true
	pcall(frame.SetSize, frame, WIDTH, TALL)
	pcall(frame.SetFrameStrata, frame, "HIGH")
	pcall(frame.EnableMouse, frame, false)
	local template = Template()
	local missing, low = MakeRec(frame, template, true), MakeRec(frame, template, false)
	if not (missing and low) then
		pcall(frame.Hide, frame)
		S.unmade = true
		return false
	end
	local read, file = pcall(missing.line.GetFont, missing.line)
	if read and not ns.IsSecret(file) and type(file) == "string" and file ~= "" then
		S.file = file
	end
	S.frame, S.missing, S.low = frame, missing, low
	return true
end

local function Place()
	local frame = S.frame
	if not frame then
		return
	end
	local x, y
	if type(ns.MoverSpot) == "function" then
		x, y = ns.MoverSpot(MOVER, "CENTER")
	end
	frame:ClearAllPoints()
	if ns.Finite(x) and ns.Finite(y) then
		frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
	else
		frame:SetPoint("CENTER", UIParent, "CENTER", X, Y)
	end
end

local function Height()
	local size = Opt("petMissingSize")
	return HEIGHT * (ns.Finite(size) and size or 100) / 100
end

local function Slot()
	if ns.Get("combattext.lowHealth") == true then
		return 3
	elseif ns.Get("combattext.noTarget") == true then
		return 1
	end
	return 0
end

local function Look(rec, colour)
	local height = Height()
	local line = rec.line
	local set, result = false, nil
	if S.file then
		set, result = pcall(line.SetFont, line, S.file, height, "OUTLINE")
	end
	if not set or result == false then
		pcall(line.SetTextHeight, line, height)
	end
	pcall(line.SetTextColor, line, ns.Colour(KEY .. "." .. colour))
	if rec.icon then
		pcall(rec.icon.SetSize, rec.icon, height, height)
	end
end

local function Lay()
	if not S.frame then
		return
	end
	local size = ns.Get("combattext.noTargetSize")
	local step = HEIGHT * (ns.Finite(size) and size or 100) / 100 + GAP
	local slot, height = Slot(), Height()
	local lowSlot = slot + ((S.sampled and Opt("petMissing") == true) and 1 or 0)
	Look(S.missing, "petMissingColour")
	Look(S.low, "petLowColour")
	local missing, low = S.missing.line, S.low.line
	missing:ClearAllPoints()
	missing:SetPoint("TOP", S.frame, "CENTER", S.missing.icon and (height + ICON_GAP) / 2 or 0, -GAP - step * slot)
	if S.missing.icon then
		S.missing.icon:ClearAllPoints()
		S.missing.icon:SetPoint("RIGHT", missing, "LEFT", -ICON_GAP, 0)
	end
	low:ClearAllPoints()
	low:SetPoint("TOP", S.frame, "CENTER", 0, -GAP - step * lowSlot)
end

local function Fade(rec)
	if rec.fade == nil then
		local body, holder = rec.body, rec.holder
		local ok, group = pcall(function()
			local made = body:CreateAnimationGroup()
			local fade = made:CreateAnimation("Alpha")
			fade:SetFromAlpha(1)
			fade:SetToAlpha(0)
			fade:SetDuration(WARN_FADE)
			made:SetToFinalAlpha(true)
			made:SetScript("OnFinished", function()
				rec.fading = nil
				pcall(holder.Hide, holder)
				pcall(body.SetAlpha, body, 1)
			end)
			return made
		end)
		rec.fade = ok and not ns.IsSecret(group) and type(group) == "table" and group or false
	end
	return rec.fade or nil
end

local function StopFade(rec, hide)
	if not rec.fading then
		return
	end
	rec.fading = nil
	Animate(rec.fade or nil, false)
	if hide then
		pcall(rec.holder.Hide, rec.holder)
	end
	pcall(rec.body.SetAlpha, rec.body, 1)
end

local function Show(rec, on, quick)
	quick = quick or S.quick
	if rec.on == on then
		if quick and not on then
			StopFade(rec, true)
		end
		return false
	end
	rec.on = on
	if on then
		StopFade(rec, false)
		pcall(rec.holder.Show, rec.holder)
		Animate(rec.breathe, true)
		return true
	end
	Animate(rec.breathe, false)
	pcall(rec.body.SetAlpha, rec.body, 1)
	local fade = not quick and InterfaceShown() and Fade(rec)
	if fade and pcall(fade.Play, fade) then
		rec.fading = true
	else
		pcall(rec.holder.Hide, rec.holder)
	end
	return false
end

local function Pace(rec, ratio)
	local seconds = BREATHE_TIME
	if ns.Finite(ratio) then
		seconds = math.max(FASTEST, math.min(BREATHE_TIME, BREATHE_TIME * ratio))
		seconds = math.floor(seconds / PACE_STEP + 0.5) * PACE_STEP
	end
	if rec.pace == seconds or not rec.pulse then
		return
	end
	rec.pace = seconds
	pcall(rec.pulse.SetDuration, rec.pulse, seconds)
	if rec.on then
		Animate(rec.breathe, true)
	end
end

local function Away()
	return Ask(IsMounted) == true or Ask(UnitOnTaxi, "player") == true or Ask(UnitIsDeadOrGhost, "player") == true or Ask(IsResting) == true
		or Ask(UnitInVehicle, "player") == true or Ask(UnitHasVehicleUI, "player") == true
end

local function Sacrificed()
	if Class() ~= "WARLOCK" or type(C_UnitAuras) ~= "table" or type(C_UnitAuras.GetPlayerAuraBySpellID) ~= "function" then
		return false
	end
	for _, id in ipairs(SACRIFICE) do
		local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
		if not ok or ns.IsSecret(aura) then
			return S.sacrificed == true
		elseif aura ~= nil then
			S.sacrificed = true
			return true
		end
	end
	S.sacrificed = false
	return false
end

local function PetState()
	local exists = Ask(UnitExists, "pet")
	if type(exists) ~= "boolean" then
		return nil
	elseif not exists then
		return S.died and "dead" or "gone"
	end
	local dead = Ask(UnitIsDead, "pet")
	if dead == true then
		S.died = true
		return "dead"
	elseif dead == false then
		S.died = false
	end
	return "out"
end

local Run, JudgeMissing

local function StopPoll()
	local token = S.poll
	S.poll = nil
	if token and token.handle and type(token.handle.Cancel) == "function" then
		pcall(token.handle.Cancel, token.handle)
	end
end

local function StartPoll()
	if S.poll or type(C_Timer) ~= "table" or type(C_Timer.NewTicker) ~= "function" then
		return
	end
	local token = {}
	S.poll = token
	local ok, handle = pcall(C_Timer.NewTicker, POLL, function()
		if S.poll == token then
			Run(JudgeMissing)
		end
	end)
	token.handle = ok and not ns.IsSecret(handle) and handle or nil
	if not token.handle then
		S.poll = nil
	end
end

local function Grace(seconds)
	local now = Now()
	if now then
		S.graceUntil = math.max(S.graceUntil or 0, now + seconds)
	end
end

local function PaintMissing(state)
	local rec = S.missing
	local dead = state == "dead" and Class() == "HUNTER"
	rec.line:SetText(dead and WORDS.dead or WORDS.missing)
	if rec.icon then
		local file = Texture(dead and Known(REVIVE) and REVIVE or S.summon)
		pcall(rec.icon.SetTexture, rec.icon, file)
		pcall(rec.icon.SetShown, rec.icon, file ~= nil)
	end
end

JudgeMissing = function()
	if S.sampled or not S.missing then
		return
	end
	if not (MissingWanted() and S.summon) then
		StopPoll()
		Show(S.missing, false)
		return
	end
	local away = Away()
	if S.away and not away then
		Grace(GRACE_BACK)
	end
	S.away = away
	local state = PetState()
	if state == "gone" and S.lastState == "out" then
		Grace(GRACE_LEFT)
	end
	if state ~= nil then
		S.lastState = state
	end
	if state == nil then
		StartPoll()
		return
	elseif state == "out" then
		StopPoll()
		Show(S.missing, false)
		return
	end
	StartPoll()
	local now = Now()
	local waiting = not now or (S.graceUntil ~= nil and now < S.graceUntil)
	if away or waiting or Sacrificed() then
		Show(S.missing, false)
		return
	end
	PaintMissing(state)
	if Show(S.missing, true) and not S.quick then
		S.missingShown = S.missingShown + 1
		Sound("petMissingSound")
	end
end

local function LowAt()
	local at = Opt("petLowAt")
	if ns.Finite(at) and at > 0 and at <= 100 then
		return at / 100
	end
	return LOW_AT
end

local function Curve()
	if S.curveRefused then
		return nil
	end
	local at = LowAt()
	if S.curve and S.curveAt == at then
		return S.curve
	end
	local ok, curve = pcall(function()
		local made = C_CurveUtil.CreateCurve()
		made:SetType(Enum.LuaCurveType.Step)
		made:AddPoint(0, 1)
		made:AddPoint(at, 0)
		return made
	end)
	if ok and curve ~= nil and not ns.IsSecret(curve) then
		S.curve, S.curveAt = curve, at
		return curve
	end
	S.curveRefused = true
	return nil
end

local function Hundred()
	local ok, curve = pcall(function()
		return CurveConstants.ScaleTo100
	end)
	if ok and curve ~= nil and not ns.IsSecret(curve) then
		return curve
	end
	return nil
end

local function HiddenAlpha(holder, curve)
	holder:SetAlpha(UnitHealthPercent("pet", true, curve))
end

local function HiddenShare(line, hundred)
	line:SetFormattedText("%s %.0f%%", WORDS.low, UnitHealthPercent("pet", true, hundred))
end

local function PaintHidden(rec)
	local curve = Curve()
	if not curve then
		return false
	elseif not pcall(HiddenAlpha, rec.holder, curve) then
		if type(UnitHealthPercent) ~= "function" or Ask(UnitExists, "pet") == true then
			S.curveRefused = true
		end
		return false
	end
	local hundred = Hundred()
	if hundred and pcall(HiddenShare, rec.line, hundred) then
		S.hiddenShare = true
	else
		S.hiddenWords = true
		pcall(rec.line.SetText, rec.line, WORDS.low .. " low")
	end
	S.hiddenShown = true
	Pace(rec, nil)
	return true
end

local function PaintLow()
	S.paintAt = Now()
	local rec = S.low
	if S.sampled or not rec then
		return
	end
	local dead = Ask(UnitIsDead, "pet") == true
	if not LowWanted() or Ask(UnitExists, "pet") ~= true or dead then
		S.under = false
		Show(rec, false, dead)
		return
	end
	local okHealth, health = pcall(UnitHealth, "pet")
	local okMost, most = pcall(UnitHealthMax, "pet")
	if okHealth and okMost and ns.Finite(health) and ns.Finite(most) and most > 0 then
		local share, at = health / most, LowAt()
		local under = health > 0 and share < at
		if under then
			rec.line:SetFormattedText("%s %d%%", WORDS.low, math.floor(share * 100))
			pcall(rec.holder.SetAlpha, rec.holder, 1)
			Pace(rec, share / at)
		end
		local fell = under and S.under == false
		S.under = under
		Show(rec, under)
		if fell then
			S.lowShown = S.lowShown + 1
			Sound("petLowSound")
		end
		return
	end
	S.under = nil
	if (okHealth and ns.IsSecret(health)) or (okMost and ns.IsSecret(most)) then
		Show(rec, PaintHidden(rec))
	else
		Show(rec, false)
	end
end

local function AskPaint()
	local now = Now()
	local last = S.paintAt
	if not now or not last or now < last or now - last >= PAINT_GAP then
		Run(PaintLow)
		return
	end
	if S.paintWait or type(C_Timer) ~= "table" or type(C_Timer.After) ~= "function" then
		return
	end
	local token = {}
	S.paintWait = token
	if not pcall(C_Timer.After, PAINT_GAP - (now - last), function()
		if S.paintWait == token then
			S.paintWait = nil
			Run(PaintLow)
		end
	end) then
		S.paintWait = nil
	end
end

local function JudgeBoth()
	JudgeMissing()
	PaintLow()
end

local function Spells()
	S.summon = FindSummon()
	JudgeMissing()
end

local function Watch()
	if Ask(UnitExists, "pet") ~= true then
		return false
	end
	local dead = Ask(UnitIsDead, "pet")
	if type(dead) ~= "boolean" or dead == (S.died == true) then
		return false
	end
	S.died = dead
	JudgeMissing()
	PaintLow()
	if S.low.on then
		StopFade(S.missing, true)
	elseif S.missing.on then
		StopFade(S.low, true)
	end
	return true
end

local function OnEvent(_, event, unit)
	if UNIT_EVENTS[event] then
		if not ns.IsSecret(unit) and unit == "pet" then
			local flipped = false
			Run(function()
				flipped = Watch()
			end)
			if not flipped then
				AskPaint()
			end
		end
	elseif PLAYER_EVENTS[event] then
		if not ns.IsSecret(unit) and unit == "player" then
			Run(JudgeBoth)
		end
	elseif event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" then
		Run(Spells)
	else
		if event == "PLAYER_ENTERING_WORLD" then
			Grace(GRACE_WORLD)
		elseif event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
			Grace(GRACE_BACK)
		end
		Run(JudgeBoth)
	end
end

local function Listen(on)
	if on and not S.listening then
		if not S.listener then
			local made, frame = pcall(CreateFrame, "Frame")
			if not made or ns.IsSecret(frame) or type(frame) ~= "table" then
				return
			end
			ns.Own[frame] = true
			frame:SetScript("OnEvent", OnEvent)
			S.listener = frame
		end
		local frame = S.listener
		for event in pairs(UNIT_EVENTS) do
			local done = false
			if frame.RegisterUnitEvent then
				local ok, result = pcall(frame.RegisterUnitEvent, frame, event, "pet")
				done = ok and (ns.IsSecret(result) or result ~= false)
			end
			if not done then
				pcall(frame.RegisterEvent, frame, event)
			end
		end
		for _, event in ipairs(EVENTS) do
			pcall(frame.RegisterEvent, frame, event)
		end
		S.listening = true
	elseif not on and S.listening then
		pcall(S.listener.UnregisterAllEvents, S.listener)
		S.listening = false
	end
end

local function HideAll()
	Listen(false)
	StopPoll()
	S.paintWait, S.sampled, S.under = nil, nil, false
	for _, rec in ipairs({ S.missing or false, S.low or false }) do
		if rec then
			Show(rec, false, true)
		end
	end
end

Run = function(fn)
	if ns.PartStopped(KEY, PART) then
		return
	end
	if not ns.EachPart(KEY, PART, fn, {}) and ns.PartStopped(KEY, PART) then
		pcall(HideAll)
	end
end

local function Apply()
	if not (MissingWanted() or LowWanted()) then
		HideAll()
		return
	end
	if not Make() then
		return
	end
	if not S.started then
		S.started = true
		Grace(GRACE_WORLD)
	end
	S.summon = FindSummon()
	Listen(true)
	Place()
	Lay()
	JudgeMissing()
	PaintLow()
end

ns.AddStatus(KEY, function()
	local lines = {}
	if not ns.Enabled(KEY) or ns.PartStopped(KEY, PART) or not PetClass() or not (Opt("petMissing") == true or Opt("petLow") == true) then
		return lines
	end
	if S.unmade then
		lines[1] = "Pet warnings: the game would not make their text, so none shows."
		return lines
	end
	if Opt("petMissing") == true then
		if S.summon then
			lines[#lines + 1] = ("Pet missing warning: %d shown."):format(S.missingShown)
		else
			lines[#lines + 1] = "Pet missing warning: waits until you know a spell that brings a pet."
		end
	end
	if Opt("petLow") == true then
		lines[#lines + 1] = ("Pet low health warning: under %d%% health, %d shown."):format(math.floor(LowAt() * 100 + 0.5), S.lowShown)
		if S.curveRefused then
			lines[#lines + 1] = "Pet low health warning: the game would not give your pet's health through a curve, so in a fight it shows only while the game gives the number."
		elseif S.hiddenWords and not S.hiddenShare then
			lines[#lines + 1] = "Pet low health warning: in a fight the game would not give the share as a number, so the line says Pet low."
		end
	end
	return lines
end)

function ns.PetCuesRefresh()
	Run(Apply)
	if ns.PartStopped(KEY, PART) or not ns.Enabled(KEY) then
		pcall(HideAll)
	end
end

function ns.PetCuesShown()
	return ns.Enabled(KEY) and PetClass() and (Opt("petMissing") == true or Opt("petLow") == true)
end

function ns.PetCuesUnused()
	return Class() ~= nil and not PetClass()
end

function ns.PetCuesIcon()
	if not PetClass() then
		return nil
	end
	return Texture(S.summon or FindSummon())
end

function ns.PetCuesMoved()
	if S.frame then
		Run(Place)
	end
end

local function Sample(sound)
	if not Make() then
		return
	end
	S.sampled = true
	S.summon = S.summon or FindSummon()
	Place()
	Lay()
	local missing, low = Opt("petMissing") == true, Opt("petLow") == true
	if missing then
		PaintMissing("gone")
		StopFade(S.missing, false)
		Show(S.missing, true)
	end
	if low then
		S.low.line:SetFormattedText("%s %d%%", WORDS.low, math.floor(SAMPLE_SHARE * 100 + 0.5))
		pcall(S.low.holder.SetAlpha, S.low.holder, 1)
		Pace(S.low, SAMPLE_SHARE / LowAt())
		StopFade(S.low, false)
		Show(S.low, true)
	end
	local key = (missing and KITS[Opt("petMissingSound")] and "petMissingSound") or (low and "petLowSound") or nil
	if sound and key then
		Sound(key)
	end
end

function ns.PetCuesSample(sound)
	if not (On() and (Opt("petMissing") == true or Opt("petLow") == true)) or not InterfaceShown() then
		return
	end
	Run(function()
		Sample(sound)
	end)
	return S.sampled == true
end

function ns.PetCuesUnsample()
	if not S.sampled then
		return
	end
	Run(function()
		S.sampled, S.quick = nil, true
		Show(S.missing, false)
		Show(S.low, false)
		S.under = nil
		local ok, err = pcall(function()
			Lay()
			JudgeMissing()
			PaintLow()
		end)
		S.quick = nil
		if not ok then
			error(err, 0)
		end
	end)
end
