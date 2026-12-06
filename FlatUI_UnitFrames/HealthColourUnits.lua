local _, ns = ...

local X = ns.UnitFrameExtra
local H = ns.HealthCurve
local PART, WHITE, TELL_LOW, weak = H.PART, H.WHITE, H.TELL_LOW, H.weak
local Get, Step, Tint, Probe, FrameOn, Drive = H.Get, H.Step, H.Tint, H.Probe, H.FrameOn, H.Drive
local bars, painted = setmetatable({}, weak), setmetatable({}, weak)
local raids = setmetatable({}, weak)

function X.leftFile()
	local file = X.fillFile("health")
	if file == nil then
		file = ns.BarTexture()
	end
	return file or WHITE
end

function X.healthLeft(rec, entry)
	local bar = entry.bar
	if FrameOn(rec) then
		bars[bar], painted[bar] = rec, true
		Drive()
		return true
	end
	if painted[bar] then
		painted[bar], bars[bar] = nil, nil
		ns.RestoreFill(bar)
	end
	return false
end

local function RefreshFrames()
	local module = ns.modules and ns.modules.unitframes
	if module ~= nil and type(module.Refresh) == "function" then
		pcall(module.Refresh)
	end
end

local function PaintFrame(bar, rec)
	if not (FrameOn(rec) and rec.made and X.active(rec)) then
		return
	end
	local unit = X.unitOf(rec)
	if type(unit) ~= "string" or ns.IsSecret(unit) then
		return
	end
	local ok, exists = pcall(UnitExists, unit)
	if ok and exists == true and not ns.IsSecret(exists) then
		Tint(bar, unit)
	end
end

local function StepFrames()
	for bar, rec in pairs(bars) do
		if not ns.Forbidden(bar) then
			ns.EachPart("unitframes", PART, PaintFrame, bar, rec)
		end
	end
	if ns.PartStopped("unitframes", PART) and next(painted) ~= nil then
		RefreshFrames()
	end
end

local function RaidOn(rec)
	return rec.kind == "raid" and rec.made == true and Get("unitframes.healthByLeft") == true and Get("unitframes.flat") == true and ns.Enabled("unitframes")
		and not ns.PartStopped("unitframes", PART) and X.active(rec) and Probe(false)
end

local function RaidBar(rec)
	local entry = rec.byRole and rec.byRole.health
	local bar = entry and entry.bar
	if bar ~= nil and not ns.IsSecret(bar) and not ns.Forbidden(bar) then
		return bar
	end
	return nil
end

local function RaidLive(rec)
	local unit = X.unitOf(rec)
	if type(unit) ~= "string" or ns.IsSecret(unit) then
		return nil
	end
	local ok, exists = pcall(UnitExists, unit)
	if not ok or ns.IsSecret(exists) or exists ~= true then
		return nil
	end
	local okOnline, online = pcall(UnitIsConnected, unit)
	if okOnline and not ns.IsSecret(online) and online == false then
		return nil
	end
	return unit
end

local function PaintRaid(rec, fromGame)
	local bar = RaidBar(rec)
	if bar == nil then
		return
	end
	local r = raids[rec]
	local unit = RaidOn(rec) and RaidLive(rec) or nil
	if unit ~= nil then
		if r == nil then
			r = {}
			raids[rec] = r
		end
		if fromGame or not r.painted then
			r.game = { bar:GetStatusBarColor() }
		end
		r.painted = true
		Tint(bar, unit)
		Drive()
	elseif r ~= nil and r.painted then
		r.painted = nil
		local game = r.game
		if game ~= nil and not fromGame then
			bar:SetStatusBarColor(game[1], game[2], game[3], game[4])
		end
	end
end

local function StepRaids()
	for rec, r in pairs(raids) do
		if r.painted or RaidOn(rec) then
			if not ns.EachPart("unitframes", PART, PaintRaid, rec, false) and ns.PartStopped("unitframes", PART) then
				pcall(PaintRaid, rec, false)
			end
		end
	end
end

local raidFollow = {}

local function OnRaidColour(frame)
	if type(ns.IsPlate) == "function" and ns.IsPlate(frame) then
		return
	end
	local rec = X.known(frame)
	if rec ~= nil and rec.kind == "raid" and (raids[rec] ~= nil or RaidOn(rec)) then
		ns.EachPart("unitframes", PART, PaintRaid, rec, true)
	end
end

local function ApplyRaid(rec)
	if rec.kind ~= "raid" then
		return
	end
	if raids[rec] == nil and not RaidOn(rec) then
		return
	end
	if raidFollow.on == nil then
		raidFollow.on = ns.FollowGlobal("CompactUnitFrame_UpdateHealthColor", OnRaidColour) == true
	end
	PaintRaid(rec, false)
end

table.insert(X.after.apply, { part = PART, fn = ApplyRaid })
table.insert(X.after.raid, { part = PART, fn = ApplyRaid })

local LOW_FRAMES = "Low health border"
local LOW_KINDS = { player = true, pet = true, party = true, partypet = true, raid = true }
local ENEMY_KINDS = { target = true, focus = true, boss = true, tot = true }
local PULSE = { low = 0.35, fall = 0.55, beat = 0.15 }
local RADIUS = { slight = 1, soft = 2 }
local lows = setmetatable({}, weak)

local function Yes(ok, value)
	return ok and not ns.IsSecret(value) and value == true
end

local function Takes(rec)
	return LOW_KINDS[rec.kind] == true or (ENEMY_KINDS[rec.kind] == true and Get("unitframes.lowHealthTarget") == true)
end

local function LowOn(rec)
	return Takes(rec) and rec.made == true and Get("unitframes.lowHealth") == true and X.active(rec)
		and not ns.PartStopped("unitframes", LOW_FRAMES) and Probe(false)
end

local function MakeLow(rec)
	local entry = rec.byRole.health
	local box = entry and entry.target
	if box == nil or ns.Forbidden(box) then
		return nil
	end
	local under = entry.outline and entry.outline.holder or box
	local ok, level = pcall(under.GetFrameLevel, under)
	local holder = X.frame(box, ok and X.number(level) and level + 1 or nil)
	holder:SetAllPoints(box)
	holder:Hide()
	local pulse = X.frame(holder)
	pulse:SetAllPoints(holder)
	local outline = ns.Outline(pulse, pulse)
	if outline == nil then
		return nil
	end
	ns.SetOutline(outline, true, false)
	local line = pulse:CreateTexture(nil, "OVERLAY", nil, 7)
	ns.Own[line] = true
	line:Hide()
	local beat = nil
	if type(pulse.CreateAnimationGroup) == "function" then
		local okGroup, group = pcall(pulse.CreateAnimationGroup, pulse)
		local made = okGroup and group ~= nil and pcall(group.SetLooping, group, "REPEAT")
		for order, alphas in ipairs({ { 1, PULSE.low, PULSE.fall, "IN_OUT" }, { PULSE.low, 1, PULSE.beat, "OUT" } }) do
			local okFade, fade = false, nil
			if made then
				okFade, fade = pcall(group.CreateAnimation, group, "Alpha")
			end
			made = okFade and fade ~= nil and pcall(fade.SetFromAlpha, fade, alphas[1]) and pcall(fade.SetToAlpha, fade, alphas[2])
				and pcall(fade.SetDuration, fade, alphas[3]) and pcall(fade.SetOrder, fade, order) and pcall(fade.SetSmoothing, fade, alphas[4])
		end
		if made then
			beat = group
		end
	end
	local low = { holder = holder, pulse = pulse, beat = beat, outline = outline, line = line }
	rec.lowHealth = low
	lows[rec] = true
	return low
end

local function Rounded(rec, low)
	local entry = rec.byRole.health
	local rim = entry and type(X.rimLine) == "function" and X.rimLine(entry.outline) or nil
	local radius = nil
	if rim ~= nil and Yes(pcall(rim.IsShown, rim)) then
		radius = RADIUS[Get("unitframes.corners")]
	end
	if radius ~= low.radius then
		low.radius = radius
		low.rounded = radius ~= nil and type(X.shape) == "function" and X.shape(low.line, radius, true) == true
		if low.rounded and low.rim ~= rim then
			low.line:ClearAllPoints()
			low.line:SetAllPoints(rim)
			low.rim = rim
		end
	end
	return low.rounded == true
end

local function Beat(low, on)
	local beat = low.beat
	if beat == nil then
		return
	end
	if on then
		local okSeen, seen = pcall(low.holder.IsVisible, low.holder)
		on = not (okSeen and not ns.IsSecret(seen) and seen == false)
	end
	if on then
		if not Yes(pcall(beat.IsPlaying, beat)) then
			local now = type(GetTime) == "function" and GetTime() or nil
			if not (ns.Finite(now) and pcall(beat.Play, beat, false, now % (PULSE.fall + PULSE.beat))) then
				pcall(beat.Play, beat)
			end
		end
	elseif low.beating ~= false then
		pcall(beat.Stop, beat)
		low.pulse:SetAlpha(1)
	end
	low.beating = on and true or false
end

local function PaintLow(rec)
	local low = rec.lowHealth
	if low == nil then
		return
	end
	local unit = LowOn(rec) and X.unitOf(rec) or nil
	local show = type(unit) == "string" and not ns.IsSecret(unit) and Yes(pcall(UnitExists, unit)) and not Yes(pcall(UnitIsDeadOrGhost, unit))
	if show then
		local ok, connected = pcall(UnitIsConnected, unit)
		show = not (ok and not ns.IsSecret(connected) and connected == false)
	end
	if not show then
		Beat(low, false)
		if low.shown then
			low.shown = nil
			low.holder:Hide()
		end
		return
	end
	local r, g, b = ns.Colour("unitframes.lowHealthColour")
	ns.SetOutlineColour(low.outline, r, g, b)
	local round = Rounded(rec, low)
	ns.SetOutlineEdges(low.outline, not round)
	low.line:SetShown(round)
	if round then
		low.line:SetVertexColor(r, g, b, 1)
	end
	local at = Get("unitframes.lowHealthAt")
	if ENEMY_KINDS[rec.kind] and not Yes(pcall(UnitCanAssist, "player", unit)) then
		at = Get("unitframes.lowHealthTargetAt")
	end
	low.holder:SetAlpha(UnitHealthPercent(unit, true, Step(ns.Finite(at) and at or 20)))
	if not low.shown then
		low.shown = true
		low.holder:Show()
	end
	Beat(low, Get("unitframes.lowHealthPulse") == true)
end

local function StepLow()
	for rec in pairs(lows) do
		local low = rec.lowHealth
		if low ~= nil and (low.shown or LowOn(rec)) then
			X.run(LOW_FRAMES, PaintLow, rec)
		end
	end
end

local ApplyLow
function ApplyLow(rec, on)
	if not (LOW_KINDS[rec.kind] or ENEMY_KINDS[rec.kind]) then
		return
	end
	if not (on and LowOn(rec)) then
		PaintLow(rec)
		return
	end
	if rec.lowHealth == nil then
		if InCombatLockdown() then
			X.tell(TELL_LOW)
			if not rec.lowQueued then
				rec.lowQueued = true
				ns.OutOfCombat(function()
					rec.lowQueued = nil
					X.run(LOW_FRAMES, ApplyLow, rec, X.active(rec))
				end)
			end
			return
		end
		if MakeLow(rec) == nil then
			return
		end
	end
	Drive()
	PaintLow(rec)
end

table.insert(X.after.apply, { part = LOW_FRAMES, fn = ApplyLow })
table.insert(X.after.raid, { part = LOW_FRAMES, fn = ApplyLow })

H.steps[1], H.steps[2], H.steps[3] = StepFrames, StepRaids, StepLow
