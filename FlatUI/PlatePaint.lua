local _, ns = ...

local KEY = "nameplates"
local PART = "dark look"
local HOOK = "CompactUnitFrame_UpdateHealthColor"
local EXTRA = ns.PlateExtra
if type(EXTRA) ~= "table" then
	return
end

local K = { NEAR = 0.02, HOSTILE = 3, DIM = 0.42, EDGE = { 0.910, 0.867, 1 }, EDGE_PX = 1, LIFT = 3, TRIES = 10 }

local recs = setmetatable({}, { __mode = "k" })
local queue = setmetatable({}, { __mode = "k" })
local S = { queued = false, all = false, followed = nil, threat = false, waited = 0, painted = 0 }

local function Opt(key)
	return ns.Get(KEY .. "." .. key)
end

local function Soon(fn)
	if C_Timer and C_Timer.After then
		C_Timer.After(0, fn)
	else
		fn()
	end
end

local function Plain(value, kind)
	return not ns.IsSecret(value) and type(value) == kind
end

local function Call(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, answer = pcall(fn, ...)
	if ok and not ns.IsSecret(answer) then
		return answer
	end
	return nil
end

local function Dark()
	return type(ns.ThemeDark) == "function" and ns.ThemeDark() == true
end

local function Wanted()
	return Dark() and ns.Enabled(KEY) and not ns.IsStopped(KEY) and not ns.PartStopped(KEY, PART)
end

local function HealthBar(unitFrame)
	local container = unitFrame.HealthBarsContainer
	if ns.Forbidden(container) then
		return nil
	end
	local bar = container.healthBar
	if ns.Forbidden(bar) then
		return nil
	end
	return bar
end

local function Theme(outline, tone)
	if outline == nil or outline.themed then
		return
	end
	if tone then
		ns.ThemeCalm(outline, tone)
	end
	ns.ThemeOutline(outline)
end

local function Outlines(own)
	if type(own) ~= "table" then
		return
	end
	Theme(own.health, "trough")
	Theme(own.cast, "trough")
	Theme(own.level, "trough")
	Theme(own.iconOutline)
end

local function Locked(unitFrame, bar)
	return InCombatLockdown() and (type(ns.MaybeProtected) ~= "function" or ns.MaybeProtected(unitFrame) or ns.MaybeProtected(bar))
end

local Queue

local function Wait(rec, unitFrame)
	if rec.waiting then
		return
	end
	rec.waiting = true
	S.waited = S.waited + 1
	ns.OutOfCombat(function()
		rec.waiting = nil
		if recs[unitFrame] == rec and not ns.Forbidden(unitFrame) then
			Queue(unitFrame)
		end
	end)
end

local function Band(unitFrame, rec, bar)
	if rec.band ~= nil and rec.bar == bar then
		return rec.band or nil
	end
	if Locked(unitFrame, bar) then
		Wait(rec, unitFrame)
		return nil
	end
	local fill = ns.FillRegion(bar)
	rec.bar = bar
	rec.band = fill and ns.BandMake(bar, fill) or false
	if not rec.band then
		ns.Note(KEY, "Dark look: a nameplate's health bar could not take the energy band and keeps its flat fill.")
	end
	return rec.band or nil
end

local function Near(r, g, b, cr, cg, cb)
	return cr ~= nil and math.abs(r - cr) <= K.NEAR and math.abs(g - cg) <= K.NEAR and math.abs(b - cb) <= K.NEAR
end

local function Choose(unitFrame, bar)
	local ok, r, g, b = pcall(bar.GetStatusBarColor, bar)
	if not (ok and ns.Finite(r) and ns.Finite(g) and ns.Finite(b)) then
		return nil
	end
	local tint = type(ns.PlateTint) == "function" and ns.PlateTint(unitFrame) or nil
	if tint == "target" or tint == "threat" then
		return ns.BandFrom(r, g, b)
	end
	if tint == nil and Opt("healthByLeft") == true then
		return nil
	end
	local unit = unitFrame.unit
	if not Plain(unit, "string") then
		return ns.BandFrom(r, g, b)
	end
	if Call(UnitIsPlayer, unit) == true then
		local token = Call(UnitClassBase, unit)
		if Plain(token, "string") and Near(r, g, b, ns.ClassColourOf(unit)) then
			return ns.BandFrom(ns.ThemeClassRGB(token))
		end
	end
	if ns.Get("general.reactionOwn") ~= true and Call(UnitIsTapDenied, unit) ~= true then
		local reaction = Call(UnitReaction, unit, "player")
		if ns.Finite(reaction) and reaction <= K.HOSTILE then
			return ns.BandNamed("hostile")
		end
	end
	return ns.BandFrom(r, g, b)
end

local function Clear(rec)
	if rec and rec.band then
		ns.BandShow(rec.band, false)
	end
end

local function Paint(unitFrame)
	local rec = recs[unitFrame]
	local own = rec and rec.own
	local bar = HealthBar(unitFrame)
	if not (Wanted() and type(own) == "table" and own.styleOn == true and bar ~= nil) then
		Clear(rec)
		return
	end
	local band = Band(unitFrame, rec, bar)
	if band == nil then
		return
	end
	if ns.BandPaint(band, Choose(unitFrame, bar)) then
		S.painted = S.painted + 1
	end
end

local function Drain()
	S.queued = false
	local all = S.all
	S.all = false
	local list = all and recs or queue
	for unitFrame in pairs(list) do
		queue[unitFrame] = nil
		if not ns.Forbidden(unitFrame) and recs[unitFrame] then
			if ns.IsStopped(KEY) or ns.PartStopped(KEY, PART) then
				pcall(Clear, recs[unitFrame])
			elseif not ns.EachPart(KEY, PART, Paint, unitFrame) and ns.PartStopped(KEY, PART) then
				for _, rec in pairs(recs) do
					pcall(Clear, rec)
				end
			end
		end
	end
	if all then
		for unitFrame in pairs(queue) do
			queue[unitFrame] = nil
		end
	end
end

function Queue(unitFrame)
	if unitFrame == nil then
		S.all = true
	else
		queue[unitFrame] = true
	end
	if not S.queued then
		S.queued = true
		Soon(Drain)
	end
end

local function OnColour(frame)
	if frame ~= nil and not ns.IsSecret(frame) and recs[frame] ~= nil and (Dark() or recs[frame].band) then
		Queue(frame)
	end
end

local function OnThreat(frame)
	if frame ~= nil and not ns.IsSecret(frame) and recs[frame] ~= nil and Dark() then
		Queue(frame)
	end
end

local function Follow()
	if S.followed == nil then
		S.followed = ns.FollowGlobal(HOOK, OnColour) == true
	end
	local threat = ns.PlateThreat
	if not S.threat and type(threat) == "table" and type(threat.OnChange) == "function" then
		S.threat = pcall(threat.OnChange, OnThreat) == true
	end
end

local function Seen(unitFrame, own)
	if ns.Forbidden(unitFrame) then
		return
	end
	local rec = recs[unitFrame]
	if rec == nil then
		rec = {}
		recs[unitFrame] = rec
	end
	if type(own) == "table" then
		rec.own = own
		Outlines(own)
	end
	Follow()
	if Dark() or rec.band then
		Queue(unitFrame)
	end
end

local function Nth(index, ok, ...)
	if ok then
		return (select(index, ...))
	end
	return nil
end

local function SchoolOf(bar, state)
	local id = bar.spellID
	if not ns.Finite(id) then
		local unit = bar.unit
		if not Plain(unit, "string") then
			return nil, false
		end
		local channel = state == "channel" or (state ~= "cast" and Plain(bar.channeling, "boolean") and bar.channeling == true)
		if channel then
			id = Nth(8, pcall(UnitChannelInfo, unit))
		else
			id = Nth(9, pcall(UnitCastingInfo, unit))
		end
		if not ns.Finite(id) and state ~= "cast" and state ~= "channel" then
			if channel then
				id = Nth(9, pcall(UnitCastingInfo, unit))
			else
				id = Nth(8, pcall(UnitChannelInfo, unit))
			end
		end
		if not ns.Finite(id) then
			return nil, false
		end
	end
	local school = ns.SpellSchool(id)
	return school, school == nil
end

local function CastKey(bar, record, state)
	local id = bar.spellID
	if ns.Finite(id) then
		return id
	end
	id = bar.castID
	if Plain(id, "string") or ns.Finite(id) then
		return id
	end
	local most = bar.maxValue
	return ("%s:%s"):format(tostring(record.kind or state), ns.Finite(most) and most or "-")
end

local function Palette(bar, record, state)
	if state == "interrupted" then
		return ns.BandNamed("broken")
	elseif state == "craft" then
		return ns.BandNamed("crimson")
	end
	local key = CastKey(bar, record, state)
	if record.bandFor ~= key then
		record.bandFor, record.bandSchool, record.bandTries = key, nil, 0
	end
	if record.bandSchool == nil and record.bandTries < K.TRIES then
		local school, pending = SchoolOf(bar, record.kind or state)
		record.bandTries = pending and record.bandTries + 1 or K.TRIES
		record.bandSchool = school
	end
	return ns.BandNamed(record.bandSchool or "crimson")
end

local function Edge(bar, record)
	local edge = record.bandEdge
	if edge == nil then
		edge = false
		local ok, frame = pcall(CreateFrame, "Frame", nil, bar)
		if ok and type(frame) == "table" then
			ns.Own[frame] = true
			pcall(frame.EnableMouse, frame, false)
			frame:SetAllPoints(bar)
			local okLevel, level = pcall(bar.GetFrameLevel, bar)
			if okLevel and ns.Finite(level) then
				pcall(frame.SetFrameLevel, frame, level + K.LIFT)
			end
			local outline = ns.SetOutlineArea(ns.Outline(frame, frame), KEY)
			if outline then
				ns.KeepOutline(outline)
				ns.SetOutlineThickness(outline, K.EDGE_PX)
				ns.SetOutlineColour(outline, K.EDGE[1], K.EDGE[2], K.EDGE[3])
				ns.SetOutline(outline, true, false)
				edge = { frame = frame, outline = outline, alpha = nil }
				frame:Hide()
			end
		end
		record.bandEdge = edge
	end
	return edge or nil
end

local function ShowEdge(edge, on, shield)
	if edge == nil then
		return
	end
	if ns.IsSecret(shield) then
		edge.alpha = "secret"
		edge.frame:Show()
		for _, texture in ipairs(edge.outline.edges) do
			if not (texture.SetAlphaFromBoolean and pcall(texture.SetAlphaFromBoolean, texture, shield, 0, 1)) then
				texture:SetAlpha(0)
			end
		end
		return
	end
	if edge.alpha == "secret" then
		for _, texture in ipairs(edge.outline.edges) do
			texture:SetAlpha(1)
		end
	end
	edge.alpha = on
	edge.frame:SetShown(on and true or false)
end

function ns.PlateCastBand(bar, record, state, shield)
	local band = record.band
	if not (state ~= "none" and record.key == KEY and Wanted() and record.fill ~= nil) then
		if band then
			ns.BandShow(band, false)
		end
		ShowEdge(record.bandEdge or nil, false)
		if state == "none" then
			record.bandFor = nil
		end
		return false
	end
	if band == nil then
		if InCombatLockdown() and type(ns.MaybeProtected) == "function" and ns.MaybeProtected(bar) then
			return false
		end
		band = ns.BandMake(bar, record.fill) or false
		record.band = band
		if band then
			Edge(bar, record)
		else
			ns.Note(KEY, "Dark look: a nameplate cast bar could not take the energy band and keeps its flat fill.")
		end
	end
	if not band then
		return false
	end
	ns.BandPaint(band, Palette(bar, record, state))
	local edge = record.bandEdge or nil
	if state == "withheld" then
		ns.BandDim(band, shield, K.DIM, 1)
		ShowEdge(edge, true, shield)
	else
		ns.BandDim(band, state == "shield", K.DIM, 1)
		ShowEdge(edge, state == "cast" or state == "channel")
	end
	return true
end

EXTRA.show[#EXTRA.show + 1] = function(unitFrame, own)
	Seen(unitFrame, own)
end
EXTRA.layout[#EXTRA.layout + 1] = function(unitFrame, own)
	Seen(unitFrame, own)
end
EXTRA.leave[#EXTRA.leave + 1] = function(unitFrame)
	queue[unitFrame] = nil
	pcall(Clear, recs[unitFrame])
end
EXTRA.refresh[#EXTRA.refresh + 1] = function()
	Follow()
	for _, rec in pairs(recs) do
		Outlines(rec.own)
	end
	Queue()
end

ns.AddEvent(KEY, "PLAYER_TARGET_CHANGED", function()
	if Dark() then
		Queue()
	end
end)

EXTRA.status[#EXTRA.status + 1] = function()
	if not Dark() then
		return nil
	end
	return ("Starcaller Dark Side look: %s, %d health bars painted, %d plates waited for the end of a fight."):format(
		Wanted() and "on" or "off", S.painted, S.waited)
end
