local _, ns = ...

local X = ns.UnitFrameExtra
local KEY = "unitframes"
local PART = "Dark bars"
local LOOK = "Dark frame look"
local K = { DIM = 0.42, FULL = 1, NEAR = 0.02, BADGE = 14, LEAST = 10, SHARE = 0.32, RIM = 1, INSET = 2, MASK = "CircleMaskScalable",
	AURA_A = 0.08,
	HOSTILE = { target = true, focus = true, tot = true, boss = true }, BADGED = { player = true, target = true, focus = true },
	REPAINT = { target = true, focus = true, tot = true, boss = true, party = true, partypet = true },
	NOTE = "Unit frames: a bar could not take the Modern band and keeps its flat fill.",
	BADGE_NOTE = "Unit frames: the class badge could not be drawn on a portrait, which shows without it." }
local S = { byBar = setmetatable({}, { __mode = "k" }), shift = nil, followed = setmetatable({}, { __mode = "k" }),
	typed = false, waiting = setmetatable({}, { __mode = "k" }), auras = setmetatable({}, { __mode = "k" }) }

local Paint, Look

local function Opt(key)
	return ns.Get(KEY .. "." .. key)
end

local function Dark()
	return ns.ThemeDark ~= nil and ns.ThemeDark() == true
end

local function Stopped(part)
	return ns.PartStopped(KEY, part)
end

local function Wanted(rec)
	return Dark() and rec.made == true and X.active(rec) and Opt("flat") == true and not Stopped(PART)
end

local function LeftFill(rec, entry)
	if type(X.healthLeft) == "function" then
		return X.healthLeft(rec, entry) == true
	end
	return ns.HealthLeftFrameOn ~= nil and ns.HealthLeftFrameOn(rec) == true
end

local function Want(rec, entry)
	if not Wanted(rec) or entry.flatOn ~= true then
		return false
	end
	if entry.role == "health" then
		return not LeftFill(rec, entry) and not (Opt("lookLostColour") == true and Opt("backdrop") == true)
	end
	return rec.kind ~= "raid" or Opt("raidCells") == true
end

local function Answer(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, value, more = pcall(fn, ...)
	if not ok then
		return nil
	end
	return value, more
end

local function Bool(value)
	if ns.IsSecret(value) or type(value) ~= "boolean" then
		return nil
	end
	return value
end

local function ClassToken(unit)
	if Bool(Answer(UnitIsPlayer, unit)) ~= true then
		return nil
	end
	local _, token = Answer(UnitClass, unit)
	if ns.IsSecret(token) or type(token) ~= "string" or token == "" then
		return nil
	end
	return token
end

local function Token(rec, entry)
	local token
	if rec.kind == "raid" then
		local unit = X.unitOf(rec)
		if unit ~= nil then
			local _, found = Answer(UnitPowerType, unit)
			token = found
		end
	else
		local ok, found = pcall(function()
			return entry.bar.powerToken
		end)
		token = ok and found or nil
	end
	if ns.IsSecret(token) or type(token) ~= "string" then
		return nil
	end
	return token
end

local function BarColour(bar)
	local ok, r, g, b = pcall(bar.GetStatusBarColor, bar)
	if ok and ns.Finite(r) and ns.Finite(g) and ns.Finite(b) then
		return r, g, b
	end
	return nil
end

local function Near(r, g, b, token)
	local gr, gg, gb = ns.GameClassRGB(token)
	return gr ~= nil and math.abs(gr - r) <= K.NEAR and math.abs(gg - g) <= K.NEAR and math.abs(gb - b) <= K.NEAR
end

local function RaidBand(rec, entry)
	local r, g, b = BarColour(entry.bar)
	if r == nil then
		return nil
	end
	local unit = X.unitOf(rec)
	local token = unit ~= nil and ClassToken(unit) or nil
	if token ~= nil and Near(r, g, b, token) then
		return ns.BandFrom(ns.ThemeClassRGB(token))
	end
	return ns.BandFrom(r, g, b)
end

local function HostileUnit(unit)
	if unit == nil or ns.Get("general.reactionOwn") == true or X.tapped(unit) or Bool(Answer(UnitIsPlayer, unit)) ~= false then
		return false
	end
	local reaction = Answer(UnitReaction, unit, "player")
	return ns.Finite(reaction) and reaction <= 3
end

local function Hostile(rec)
	local by = X.healthBy(rec)
	return (by == "reaction" or by == "class") and HostileUnit(X.unitOf(rec))
end

local function Own(entry)
	if ns.Finite(entry.fillR) and ns.Finite(entry.fillG) and ns.Finite(entry.fillB) then
		return ns.BandFrom(entry.fillR, entry.fillG, entry.fillB)
	end
	return nil
end

local function Pick(rec, entry)
	local kind = rec.kind
	if entry.role == "power" then
		local token = Token(rec, entry)
		if token == "MANA" then
			return ns.BandNamed("mana")
		elseif kind == "raid" then
			local r, g, b = BarColour(entry.bar)
			return r ~= nil and ns.BandFrom(r, g, b) or nil
		end
		return Own(entry) or ns.BandFrom(ns.PowerColour(token))
	end
	if kind == "player" then
		return ns.BandNamed("self")
	elseif kind == "pet" then
		return ns.BandNamed("pet")
	elseif kind == "raid" then
		return RaidBand(rec, entry)
	elseif K.HOSTILE[kind] and Hostile(rec) then
		return ns.BandNamed("hostile")
	end
	return Own(entry)
end

local function Band(rec, entry)
	if entry.band ~= nil then
		return entry.band or nil
	end
	if InCombatLockdown() then
		if not S.waiting[rec] then
			S.waiting[rec] = true
			ns.OutOfCombat(function()
				S.waiting[rec] = nil
				X.run(PART, Paint, rec)
			end)
		end
		return nil
	end
	local fill = entry.fill or ns.FillRegion(entry.bar)
	if fill == nil then
		return nil
	end
	local band = ns.BandMake(entry.bar, fill)
	entry.band = band or false
	if band then
		S.byBar[entry.bar] = rec
	else
		ns.Note(KEY, K.NOTE)
	end
	return band
end

local function Offline(rec, band)
	local unit = X.unitOf(rec)
	local connected = nil
	if unit ~= nil then
		connected = Answer(UnitIsConnected, unit)
	end
	if ns.IsSecret(connected) then
		ns.BandDim(band, connected, K.FULL, K.DIM)
	else
		ns.BandDim(band, connected == false, K.DIM, K.FULL)
	end
end

local function OnValue()
	local shift = S.shift
	if shift ~= nil and shift.band.shown == true then
		X.run(PART, ns.BandShift, shift.band, "player", shift.from, shift.to, shift.low, shift.high)
	end
end

local function Shift(entry, band)
	local at = tonumber(Opt("lowHealthAt")) or 20
	at = math.max(1, math.min(50, at))
	local shift = S.shift
	if shift == nil then
		shift = {}
		S.shift = shift
	end
	shift.band = band
	shift.from, shift.to, shift.low, shift.high = ns.BandNamed("self"), ns.BandNamed("hostile"), at, 2 * at
	if not S.followed[entry.bar] then
		S.followed[entry.bar] = ns.Follow(entry.bar, "SetValue", OnValue) == true
	end
	ns.BandShift(band, "player", shift.from, shift.to, shift.low, shift.high)
end

local function Plain(outline)
	if outline.darkThemed then
		outline.darkThemed, outline.themed = nil, nil
		if outline.calm ~= nil then
			ns.ThemeCalm(outline, nil)
		else
			ns.RepaintOutline(outline)
		end
	end
end

local function Trough(entry, on)
	local outline = entry.outline
	if outline == nil then
		return
	elseif not on then
		Plain(outline)
	elseif outline.calm ~= "trough" or not outline.themed then
		outline.darkThemed = outline.darkThemed or not outline.themed
		ns.ThemeCalm(outline, "trough")
		ns.ThemeOutline(outline)
	end
end

local function Back(outline, colour, on)
	if outline == nil then
		return
	end
	if on then
		if not outline.themed then
			outline.darkThemed = true
			ns.ThemeOutline(outline)
		end
		ns.SetOutlineFill(outline, colour[1], colour[2], colour[3], ns.WindowOpacity(ns.OutlineBackdropAlpha(outline)))
		outline.darkFill = true
	elseif outline.darkFill then
		outline.darkFill = nil
		ns.SetOutlineFill(outline, nil, nil, nil, nil)
		if Dark() then
			Plain(outline)
		end
	end
end

local function Smaller(entry)
	local slot, bar = entry.slot, entry.bar
	if slot == nil then
		return false
	end
	local ok, sw, sh = pcall(slot.GetSize, slot)
	local answered, bw, bh = pcall(bar.GetSize, bar)
	return ok and answered and ns.Finite(sw) and ns.Finite(sh) and ns.Finite(bw) and ns.Finite(bh) and (sw < bw - 0.5 or sh < bh - 0.5)
end

local function ClassAtlas(unit)
	local token = unit ~= nil and ClassToken(unit) or nil
	if token == nil then
		return nil
	end
	local atlas = Answer(GetClassAtlas, token)
	if ns.IsSecret(atlas) or type(atlas) ~= "string" or atlas == "" then
		return nil
	end
	return atlas
end

local function Round(frame, texture, inset)
	local unit = ns.Pixels(frame, 1)
	texture:SetPoint("TOPLEFT", frame, "TOPLEFT", inset * unit, -inset * unit)
	texture:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset * unit, inset * unit)
	return pcall(function()
		local mask = frame:CreateMaskTexture()
		ns.Own[mask] = true
		mask:SetAllPoints(texture)
		mask:SetAtlas(K.MASK, false, nil, nil, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		texture:AddMaskTexture(mask)
	end) == true
end

local function MakeBadge(pic)
	local ok, badge = pcall(function()
		local frame = X.frame(pic.frame)
		local okLevel, level = pcall(pic.frame.GetFrameLevel, pic.frame)
		if okLevel and ns.Finite(level) then
			frame:SetFrameLevel(level + 3)
		end
		pcall(frame.EnableMouse, frame, false)
		local made = { frame = frame, rim = X.layer(frame, "ARTWORK", 1, true), disc = X.layer(frame, "ARTWORK", 2, true), icon = X.layer(frame, "ARTWORK", 3, true) }
		made.rim:SetColorTexture(0, 0, 0, 1)
		local r, g, b = ns.ThemeRole("badge")
		made.disc:SetColorTexture(r, g, b, 1)
		made.round = Round(frame, made.rim, 0)
		made.round = Round(frame, made.disc, K.RIM) and made.round
		made.round = Round(frame, made.icon, K.INSET) and made.round
		made.rim:Show()
		made.disc:Show()
		frame:Hide()
		return made
	end)
	if ok and type(badge) == "table" then
		return badge
	end
	return false
end

local function PlaceBadge(rec, badge)
	local pic, frame = rec.pic, badge.frame
	local left = rec.parts.side ~= "right"
	local size = ns.Pixels(pic.frame, K.BADGE)
	if ns.Finite(pic.side) and pic.side > 0 then
		size = math.max(ns.Pixels(pic.frame, K.LEAST), pic.side * K.SHARE)
	end
	local key = ("%s%.2f"):format(left and "l" or "r", size)
	if badge.placed == key or InCombatLockdown() then
		return
	end
	badge.placed = key
	local corner = left and "BOTTOMRIGHT" or "BOTTOMLEFT"
	frame:ClearAllPoints()
	frame:SetPoint(corner, pic.frame, corner, 0, 0)
	frame:SetSize(size, size)
end

local function Badge(rec, on)
	local pic = rec.pic
	local atlas = nil
	if on and K.BADGED[rec.kind] and pic.drawn == true and pic.style ~= "icon" then
		atlas = ClassAtlas(X.unitOf(rec))
	end
	if atlas ~= nil and pic.badge == nil then
		if InCombatLockdown() then
			atlas = nil
			if not S.waiting[pic] then
				S.waiting[pic] = true
				ns.OutOfCombat(function()
					S.waiting[pic] = nil
					X.run(LOOK, Look, rec)
				end)
			end
		else
			pic.badge = MakeBadge(pic)
			if pic.badge == false then
				ns.Note(KEY, K.BADGE_NOTE)
			end
		end
	end
	local badge = pic.badge
	if not badge then
		return
	end
	if atlas ~= nil and badge.atlas ~= atlas then
		badge.atlas = pcall(badge.icon.SetAtlas, badge.icon, atlas, false) and atlas or nil
	end
	local shown = atlas ~= nil and badge.atlas == atlas
	if shown then
		PlaceBadge(rec, badge)
	end
	badge.icon:SetShown(shown)
	badge.frame:SetShown(shown and badge.placed ~= nil)
end

function Look(rec)
	if not rec.made then
		return
	end
	local on = Dark() and X.active(rec) and not Stopped(LOOK)
	if rec.body ~= nil then
		Back(rec.body.outline, ns.ThemeRoleTable("barBack"), on)
	end
	if rec.pic ~= nil then
		Back(rec.pic.outline, ns.ThemeRoleTable("portraitBack"), on)
		Badge(rec, on)
	end
end

local function Aura(aura, on)
	local outline = aura.outline
	if outline == nil then
		return
	end
	if on and Dark() and not Stopped(LOOK) then
		local was = aura.themeAccent
		if outline.r == nil or (was ~= nil and outline.r == was[1] and outline.g == was[2] and outline.b == was[3]) then
			local r, g, b = ns.ThemeRole("accent")
			ns.SetOutlineColour(outline, r, g, b)
			aura.themeAccent = { r, g, b }
		end
		ns.SetOutline(outline, true, true)
		ns.SetOutlineFill(outline, 1, 1, 1, K.AURA_A)
		ns.SetOutlineThickness(outline, K.RIM)
		S.auras[aura] = true
	elseif S.auras[aura] then
		S.auras[aura] = nil
		ns.SetOutlineFill(outline, nil, nil, nil, nil)
		ns.SetOutlineThickness(outline, nil)
		ns.SetOutline(outline, on, false)
	end
end

local function OnPowerType(bar)
	local known = not ns.IsSecret(bar) and S.byBar[bar] or nil
	if known ~= nil then
		X.run(PART, Paint, known)
	end
end

function Paint(rec)
	if not rec.made then
		return
	end
	local dark = Dark() and not Stopped(PART)
	if dark and not S.typed then
		S.typed = ns.FollowGlobal("UnitFrameManaBar_UpdateType", OnPowerType) == true
	end
	for _, entry in ipairs(rec.bars) do
		if dark or Dark() then
			Trough(entry, dark)
		end
		local want = Want(rec, entry)
		local band = want and Band(rec, entry) or entry.band or nil
		if band then
			if want then
				local cut = entry.cut
				ns.BandMask(band, cut and cut.mask, cut and cut.on, Smaller(entry))
				if ns.BandPaint(band, Pick(rec, entry)) then
					Offline(rec, band)
					if rec.kind == "player" and entry.role == "health" then
						Shift(entry, band)
					end
				end
			else
				ns.BandShow(band, false)
			end
		end
	end
	Look(rec)
end

local function Raid(rec)
	if rec.kind == "raid" then
		Paint(rec)
	end
end

local was = X.unitChanged
function X.unitChanged(rec)
	if was ~= nil then
		was(rec)
	end
	if K.REPAINT[rec.kind] and rec.made then
		X.run(PART, Paint, rec)
	end
end

local wasAll = X.unitsChanged
function X.unitsChanged()
	if wasAll ~= nil then
		wasAll()
	end
	for _, rec in pairs(X.records) do
		if K.REPAINT[rec.kind] and rec.made then
			X.run(PART, Paint, rec)
		end
	end
end

function ns.UnitBandOwn(holder, bar, fill, pal, outline)
	if type(holder) ~= "table" or bar == nil then
		return false
	end
	if outline ~= nil and Dark() then
		Trough({ outline = outline }, not Stopped(PART))
	end
	local on = pal ~= nil and Dark() and ns.Enabled(KEY) and not Stopped(PART)
	if on and holder.band == nil then
		if InCombatLockdown() then
			return false
		end
		holder.band = ns.BandMake(bar, fill or ns.FillRegion(bar)) or false
	end
	local band = holder.band or nil
	if band == nil then
		return false
	end
	if on then
		return ns.BandPaint(band, pal)
	end
	ns.BandShow(band, false)
	return false
end

ns.UnitBandHostile = HostileUnit

function ns.UnitBandStatus()
	if not Dark() or not ns.Enabled(KEY) then
		return nil
	end
	if Stopped(PART) then
		return "Unit frames dark bars: stopped"
	end
	local banded, waited = 0, 0
	for _, rec in pairs(X.records) do
		for _, entry in ipairs(rec.bars or {}) do
			if entry.band and entry.band.shown == true then
				banded = banded + 1
			end
		end
		if S.waiting[rec] then
			waited = waited + 1
		end
	end
	return ("Unit frames dark bars: on, %d banded, %d waiting for the end of a fight"):format(banded, waited)
end

table.insert(X.after.apply, { part = PART, fn = Paint })
table.insert(X.after.colour, { part = PART, fn = Raid })
table.insert(X.after.raid, { part = PART, fn = Paint })
table.insert(X.after.picture, { part = LOOK, fn = Look })
table.insert(X.after.layout, { part = LOOK, fn = Look })
table.insert(X.after.aura, { part = LOOK, fn = Aura })
