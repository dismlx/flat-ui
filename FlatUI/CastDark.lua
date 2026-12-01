local _, ns = ...

local KEY, PART = "castbars", "dark look"
local K = {
	DIM = 0.42, HERO = 0.8, RIM = { 0.910, 0.867, 1 }, RIM_PX = 1.2, RIM_GAP = 1, FLASH = { 0.784, 0.063, 0.180 }, FLASH_UP = 0.08, FLASH_END = 0.3,
	FLICK_FROM = 0.06, FLICK_TO = 0.16, FLICK_END = 0.25, FLICK_LOW = 0.15, LIFT = { 0.0858, 0.0858, 0.0932 }, GAP = 4, PAD = 4, NAME = 34,
	TOTAL = 56, ROOM = 40, TRIES = 10, SHIELD = { 1.45, 1.65 }, DOT = " · ", FULL = "^ui%-castingbar%-full%-", SHAKE = "InterruptShakeAnim",
	FX = { "EnergyGlow", "Flakes01", "Flakes02", "Flakes03", "BaseGlow", "WispGlow", "Sparkles01", "Sparkles02", "Shine", "StandardGlow", "CraftGlow",
		"ChannelShadow", "InterruptGlow", "ChargeGlow", "ChargeFlash" },
}
local KINDS = { player = "hero", pet = "pet", target = "enemy", focus = "enemy" }
local BARS = { { "PlayerCastingBarFrame", "player" }, { "OverlayPlayerCastingBarFrame", "player" }, { "PetCastingBarFrame", "pet" },
	{ "TargetFrameSpellBar", "target" }, { "FocusFrameSpellBar", "focus" } }
local S = { banded = 0, waited = 0, shook = 0, queued = false }
local weak = { __mode = "k" }
local fx, hooked, icons, counted = setmetatable({}, weak), setmetatable({}, weak), setmetatable({}, weak), setmetatable({}, weak)
local waiting = setmetatable({}, weak)

local function Plain(value, kind)
	return not ns.IsSecret(value) and type(value) == kind
end

local function Part(bar, name)
	local ok, part = pcall(function()
		return bar[name]
	end)
	if ok and type(part) == "table" and not ns.IsSecret(part) then
		return part
	end
	return nil
end

local function Ask(region, method)
	local fn = region ~= nil and region[method] or nil
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b = pcall(fn, region)
	if ok and not ns.IsSecret(a) and not ns.IsSecret(b) then
		return a, b
	end
	return nil
end

local function Now()
	local ok, now = pcall(GetTime)
	return ok and ns.Finite(now) and now or 0
end

function ns.CastDark()
	return type(ns.ThemeDark) == "function" and ns.ThemeDark() == true and ns.Enabled(KEY) and not ns.IsStopped(KEY) and not ns.PartStopped(KEY, PART)
end

local function Locked(bar)
	return InCombatLockdown() and ns.MaybeProtected(bar)
end

local function Wait(bar)
	if not waiting[bar] then
		waiting[bar] = true
		S.waited = S.waited + 1
	end
	if not S.queued then
		S.queued = true
		ns.OutOfCombat(function()
			S.queued = false
			for done in pairs(waiting) do
				waiting[done] = nil
			end
			pcall(ns.CastDarkSync)
		end)
	end
end

local function Lifted(outline)
	return K.LIFT[1], K.LIFT[2], K.LIFT[3], ns.WindowOpacity(ns.OutlineBackdropAlpha(outline))
end

local function Edge(outline, on)
	if outline == nil then
		return
	end
	if on then
		ns.ThemeOutline(outline)
		ns.SetOutlineThickness(outline, 1)
		ns.SetOutlineFill(outline, Lifted(outline))
	else
		ns.SetOutlineFill(outline, nil, nil, nil, nil)
		ns.SetOutlineThickness(outline, nil)
		ns.SetOutlineAlpha(outline, nil, nil)
		outline.themed = nil
		ns.RepaintOutline(outline)
	end
end

local function Trough(bar, record, on)
	local outline = type(ns.CastOutline) == "function" and ns.CastOutline(bar) or nil
	if on and outline ~= nil then
		if record.darkTrough ~= outline then
			if Locked(bar) then
				Wait(bar)
				return
			end
			Edge(record.darkTrough, false)
			record.darkTrough = outline
			ns.ThemeOutline(outline)
			ns.SetOutlineThickness(outline, 1)
		end
		ns.SetOutlineFill(outline, Lifted(outline))
	elseif not on and record.darkTrough ~= nil then
		Edge(record.darkTrough, false)
		record.darkTrough = nil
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
	return tostring(record.kind or state)
end

local function Palette(bar, record, state, kind)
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
	if kind == "hero" then
		return ns.BandHero(record.bandSchool or "crimson")
	end
	return ns.BandNamed(record.bandSchool or "crimson")
end

local function RimOf(bar, record)
	local rim = record.darkRim
	if rim == nil then
		if Locked(bar) then
			Wait(bar)
			return nil
		end
		rim = ns.BandRim(bar, KEY, K.RIM_PX, K.RIM_GAP) or false
		record.darkRim = rim
	end
	return rim or nil
end

local function RimOff(record)
	local rim = record.darkRim
	if rim then
		ns.BandRimShow(rim, false)
	end
end

local function Texts(bar, record)
	if record.darkName ~= nil then
		return record.darkName or nil, record.darkCue or nil
	end
	if Locked(bar) then
		Wait(bar)
		return nil
	end
	local name, cue = ns.OwnText(bar, "OVERLAY", "GameFontHighlightSmall"), ns.OwnText(bar, "OVERLAY", "GameFontHighlightSmall")
	if name == nil or cue == nil then
		record.darkName = false
		return nil
	end
	name:SetText("")
	name:Hide()
	cue:SetText("")
	cue:Hide()
	pcall(name.SetWordWrap, name, false)
	pcall(cue.SetWordWrap, cue, false)
	cue:SetJustifyH("LEFT")
	record.darkName, record.darkCue = name, cue
	return name, cue
end

local function GameText(bar, record, fade)
	local text = Part(bar, "Text")
	if text == nil then
		return
	end
	if fade and not record.darkText then
		ns.SetFaded(text, true)
		record.darkText = true
	elseif not fade and record.darkText then
		record.darkText = nil
		ns.SetFaded(text, false)
		if type(ns.CastText) == "function" then
			ns.CastText(bar)
		end
	end
end

local function NameOff(bar, record, give)
	local name, cue = record.darkName, record.darkCue
	if name then
		name:Hide()
		cue:Hide()
		record.darkWords, record.darkCueText = nil, nil
	end
	if give then
		GameText(bar, record, false)
	end
end

local function Style(record, text, name, cue)
	local ok, file, size = pcall(text.GetFont, text)
	if not ok or not Plain(file, "string") or not ns.Finite(size) or size <= 0 then
		return
	end
	local percent = ns.Get("castbars.textSize")
	percent = ns.Finite(percent) and percent > 0 and percent or 100
	local thick = ns.Get("castbars.textOutline") == "thick"
	local own = ns.Get("castbars.textOwn") == true
	local hex = own and tostring(ns.Get("castbars.textColour")) or "white"
	local key = ("%s|%s|%s|%s|%s"):format(file, size, percent, tostring(thick), hex)
	if record.darkFont == key then
		return
	end
	local r, g, b = 1, 1, 1
	if own then
		r, g, b = ns.Colour("castbars.textColour")
	end
	local want = thick and "THICKOUTLINE" or "OUTLINE"
	for _, fs in ipairs({ name, cue }) do
		pcall(fs.SetFont, fs, file, size * percent / 100, want)
		pcall(fs.SetTextColor, fs, r, g, b)
	end
	record.darkFont = key
end

local function Inset()
	return ns.Get("castbars.timeTotal") == true and K.TOTAL or K.NAME
end

local function PlaceName(bar, record, name, kind)
	local spot = kind == "enemy" and "left" or ("centre" .. Inset())
	if record.darkSpot == spot then
		return
	end
	if Locked(bar) then
		Wait(bar)
		return
	end
	name:ClearAllPoints()
	if kind == "enemy" then
		name:SetPoint("LEFT", bar, "LEFT", K.PAD, 0)
		name:SetJustifyH("LEFT")
	else
		local inset = Inset()
		name:SetPoint("LEFT", bar, "LEFT", inset, 0)
		name:SetPoint("RIGHT", bar, "RIGHT", -inset, 0)
		name:SetJustifyH("CENTER")
	end
	record.darkCue:ClearAllPoints()
	record.darkCue:SetPoint("LEFT", name, "RIGHT", 0, 0)
	record.darkSpot = spot
end

local function CueText(record, state)
	if (state ~= "cast" and state ~= "channel" and state ~= "withheld") or type(ns.InterruptReady) ~= "function" or type(ns.InterruptName) ~= "function" then
		return nil
	end
	local ready = ns.InterruptReady(record.option)
	if ready ~= true and ready ~= "far" then
		return nil
	end
	local spell = ns.InterruptName()
	if not Plain(spell, "string") or spell == "" then
		return nil
	end
	return K.DOT .. ns.ThemeUpper(spell)
end

local function Cue(record, cue, state, shield)
	local words = CueText(record, state)
	if words == nil then
		cue:Hide()
		record.darkCueText = nil
		return
	end
	if record.darkCueText ~= words then
		cue:SetText(words)
		record.darkCueText = words
	end
	if state == "withheld" and ns.IsSecret(shield) then
		if not (cue.SetAlphaFromBoolean and pcall(cue.SetAlphaFromBoolean, cue, shield, 0, 1)) then
			cue:SetAlpha(1)
		end
	else
		cue:SetAlpha(1)
	end
	cue:Show()
end

local function Fit(bar, record, name, cue)
	local width = Ask(bar, "GetWidth")
	if not ns.Finite(width) then
		return
	end
	local room = width - K.ROOM - K.PAD
	if cue:IsShown() then
		local used = Ask(cue, "GetStringWidth")
		room = room - (ns.Finite(used) and used or 0)
	end
	room = math.max(1, room)
	if record.darkRoom ~= room then
		name:SetWidth(room)
		record.darkRoom = room
	end
end

local function Name(bar, record, kind, state, shield)
	local text = Part(bar, "Text")
	if text == nil or ns.Get("castbars.textShow") == false then
		NameOff(bar, record, true)
		return
	end
	local ok, words = pcall(text.GetText, text)
	if not ok or not Plain(words, "string") then
		NameOff(bar, record, true)
		return
	end
	local name, cue = Texts(bar, record)
	if name == nil then
		return
	end
	Style(record, text, name, cue)
	PlaceName(bar, record, name, kind)
	if record.darkWords ~= words then
		name:SetText(ns.ThemeUpper(words))
		record.darkWords = words
	end
	name:Show()
	GameText(bar, record, true)
	if kind == "enemy" then
		Cue(record, cue, state, shield)
		Fit(bar, record, name, cue)
	else
		cue:Hide()
	end
end

local function Flash(bar, record, now)
	local fill = record.fill
	local ok, atlas = pcall(fill.GetAtlas, fill)
	if ok and Plain(atlas, "string") then
		local full = atlas:lower():find(K.FULL) ~= nil
		if full and record.darkFull == false and ns.Get("castbars.flash") ~= "off" then
			record.flashAt = now
		end
		record.darkFull = full
	end
	local at = record.flashAt
	if at == nil then
		return
	end
	local t = now - at
	local rim = t >= 0 and t < K.FLASH_END and RimOf(bar, record) or nil
	if rim == nil then
		record.flashAt = nil
		RimOff(record)
		return
	end
	local alpha = t < K.FLASH_UP and t / K.FLASH_UP or 1 - (t - K.FLASH_UP) / (K.FLASH_END - K.FLASH_UP)
	ns.BandRimShow(rim, true, K.FLASH[1], K.FLASH[2], K.FLASH[3], math.max(0, math.min(1, alpha)))
end

local function Flicker(bar, record, state, now)
	if state == "interrupted" and record.darkState ~= "interrupted" then
		record.flickerAt = now
	end
	local at = record.flickerAt
	if at == nil then
		return
	end
	local outline = type(ns.CastOutline) == "function" and ns.CastOutline(bar) or nil
	local t = now - at
	if outline == nil or t < 0 or t >= K.FLICK_END then
		record.flickerAt = nil
		ns.SetOutlineAlpha(outline, nil, nil)
		return
	end
	ns.SetOutlineAlpha(outline, (t >= K.FLICK_FROM and t < K.FLICK_TO) and K.FLICK_LOW or nil, nil)
end

local function IconEdge(record)
	local edge = record.darkIconEdge
	if edge ~= nil then
		local icon = record.icon
		ns.SetOutline(edge, icon ~= nil and icon:IsShown() == true, true)
	end
end

local function Enemy(bar, record, band, state, shield)
	local rim = RimOf(bar, record)
	if state == "withheld" then
		ns.BandDim(band, shield, K.DIM, 1)
		ns.BandRimShow(rim, true, K.RIM[1], K.RIM[2], K.RIM[3], 1, shield)
	else
		ns.BandDim(band, state == "shield", K.DIM, 1)
		ns.BandRimShow(rim, state == "cast" or state == "channel", K.RIM[1], K.RIM[2], K.RIM[3], 1)
	end
	local d = icons[bar]
	if d and d.edge then
		local icon = Part(bar, "Icon")
		local shown = icon ~= nil and Ask(icon, "IsShown")
		ns.SetOutline(d.edge, d.moved == true and shown ~= false, true)
	end
end

local function Count(bar)
	if not counted[bar] then
		counted[bar] = true
		S.banded = S.banded + 1
	end
end

local function IconBack(bar, record)
	local icon, edge = record.icon, record.darkIconEdge
	if edge ~= nil then
		ns.SetOutline(edge, false, false)
		Edge(edge, false)
		record.darkIconEdge = nil
	end
	if icon ~= nil and record.darkIconAt and not Locked(bar) then
		icon:ClearAllPoints()
		icon:SetPoint("RIGHT", bar, "LEFT", -5, 0)
		record.darkIconAt = nil
	end
end

local function Off(bar, record, how)
	if record.band then
		ns.BandShow(record.band, false)
	end
	RimOff(record)
	NameOff(bar, record, how ~= "hidden")
	record.flashAt = nil
	if record.flickerAt ~= nil then
		record.flickerAt = nil
		ns.SetOutlineAlpha(type(ns.CastOutline) == "function" and ns.CastOutline(bar) or nil, nil, nil)
	end
	if how == "hidden" or how == "none" then
		record.bandFor, record.darkFull, record.darkState = nil, nil, how
		return
	end
	Trough(bar, record, false)
	IconBack(bar, record)
	record.dark, record.bandFor, record.darkFull, record.darkState, record.darkMade = nil, nil, nil, nil, nil
end

local function MakeBand(bar, record, kind)
	local band = ns.BandMake(bar, record.fill, kind == "hero" and K.HERO or nil) or false
	record.band = band
	if not band then
		ns.Note(KEY, "Cast bars: one cast bar could not take the Starcaller Dark Side band and keeps its flat fill.")
	end
	return band
end

local function Ready(bar, record, kind)
	if record.darkMade or Locked(bar) then
		return
	end
	if record.band == nil then
		MakeBand(bar, record, kind)
	end
	RimOf(bar, record)
	local name = Texts(bar, record)
	if name ~= nil then
		PlaceName(bar, record, name, kind)
	end
	Trough(bar, record, true)
	record.dark, record.darkMade = true, true
end

function ns.CastBand(bar, record, state, shield)
	if record == nil or record.key ~= KEY then
		return false
	end
	local kind = KINDS[record.option]
	if state == "off" or kind == nil or not ns.CastDark() or record.fill == nil then
		if record.dark then
			Off(bar, record, "off")
		end
		return false
	end
	if state == "none" or state == "hidden" then
		if record.dark then
			Off(bar, record, state)
		end
		if state == "hidden" then
			Ready(bar, record, kind)
		end
		return false
	end
	local band = record.band
	if band == nil then
		if Locked(bar) then
			Wait(bar)
			return false
		end
		band = MakeBand(bar, record, kind)
	end
	if not band then
		return false
	end
	record.dark = true
	Count(bar)
	Trough(bar, record, true)
	ns.BandPaint(band, Palette(bar, record, state, kind))
	ns.BandSpark(band, ns.Get("castbars.spark") ~= false)
	local now = Now()
	if kind == "enemy" then
		Enemy(bar, record, band, state, shield)
	else
		ns.BandDim(band, state == "shield", K.DIM, 1)
		Flash(bar, record, now)
		IconEdge(record)
	end
	Flicker(bar, record, state, now)
	Name(bar, record, kind, state, shield)
	record.darkState = state
	return true
end

function ns.CastDarkIcon(bar, record, icon)
	if icon == nil or Locked(bar) then
		return
	end
	if record.darkIconAt ~= icon then
		icon:ClearAllPoints()
		icon:SetPoint("RIGHT", bar, "LEFT", -K.GAP, 0)
		record.darkIconAt = icon
	end
	local edge = record.darkIconEdge
	if edge == nil then
		edge = ns.SetOutlineArea(ns.Outline(bar, icon), KEY)
		if edge == nil then
			return
		end
		Edge(edge, true)
		record.darkIconEdge = edge
	end
	ns.SetOutline(edge, true, true)
end

local function Points(region)
	local ok, count = pcall(region.GetNumPoints, region)
	if not ok or not ns.Finite(count) or count < 1 then
		return nil
	end
	local list = {}
	for index = 1, count do
		local got, point, relative, relativePoint, x, y = pcall(region.GetPoint, region, index)
		if not got or not Plain(point, "string") or ns.IsSecret(relative) or not Plain(relativePoint, "string") or not ns.Finite(x) or not ns.Finite(y) then
			return nil
		end
		list[#list + 1] = { point, relative, relativePoint, x, y }
	end
	return list
end

local function Anchor(region, list, w, h)
	region:ClearAllPoints()
	for _, p in ipairs(list) do
		region:SetPoint(p[1], p[2], p[3], p[4], p[5])
	end
	if ns.Finite(w) and ns.Finite(h) then
		region:SetSize(w, h)
	end
end

local function Keep(d, icon, shield)
	if d.points ~= nil then
		return true
	end
	local w, h = Ask(icon, "GetSize")
	d.points, d.w, d.h = Points(icon), w, h
	if shield ~= nil then
		local sw, sh = Ask(shield, "GetSize")
		d.shield, d.sw, d.sh = Points(shield), sw, sh
	end
	return d.points ~= nil
end

local function Ours(bar, icon)
	local list = Points(icon)
	local p = list and #list == 1 and list[1]
	return p and p[1] == "RIGHT" and p[2] == bar and p[3] == "LEFT" and p[4] == -K.GAP and p[5] == 0 or false
end

local function IconOn(bar, d, icon, shield)
	local h = Ask(bar, "GetHeight")
	if not ns.Finite(h) or h <= 0 then
		return
	end
	if d.moved and d.at == h and Ours(bar, icon) then
		return
	end
	if not d.moved then
		d.points = nil
	end
	if not Keep(d, icon, shield) then
		d.points = nil
		ns.Note(KEY, "Cast bars: the place of a spell icon could not be read, so it stays where the game has it.")
		return
	end
	Anchor(icon, { { "RIGHT", bar, "LEFT", -K.GAP, 0 } }, h, h)
	if shield ~= nil and d.shield ~= nil then
		Anchor(shield, { { "CENTER", icon, "CENTER", 0, 0 } }, h * K.SHIELD[1], h * K.SHIELD[2])
	end
	if d.edge == nil then
		d.edge = ns.SetOutlineArea(ns.Outline(bar, icon), KEY) or false
		if d.edge then
			Edge(d.edge, true)
		end
	end
	d.moved, d.at = true, h
end

local function IconOff(d, icon, shield)
	if d.edge then
		ns.SetOutline(d.edge, false, false)
	end
	if not d.moved then
		return
	end
	pcall(Anchor, icon, d.points, d.w, d.h)
	if shield ~= nil and d.shield ~= nil then
		pcall(Anchor, shield, d.shield, d.sw, d.sh)
	end
	d.moved, d.at = nil, nil
end

local function Icon(bar, on, undo)
	local icon = Part(bar, "Icon")
	if icon == nil then
		return
	end
	local d = icons[bar]
	local want = on and (ns.Get("castbars.iconPos") or "game") == "game"
	if (want and undo) or (not want and (d == nil or (not d.moved and not d.edge))) then
		return
	end
	if Locked(bar) then
		Wait(bar)
		return
	end
	if d == nil then
		d = {}
		icons[bar] = d
	end
	local shield = Part(bar, "BorderShield")
	if want then
		IconOn(bar, d, icon, shield)
	else
		IconOff(d, icon, shield)
	end
end

local function Unshake(self)
	if not ns.CastDark() then
		return
	end
	local anim = Part(self, K.SHAKE)
	if anim == nil then
		return
	end
	if Locked(self) then
		S.shook = S.shook + 1
		return
	end
	pcall(anim.Stop, anim)
end

local function Effects(bar, on)
	for _, name in ipairs(K.FX) do
		local region = Part(bar, name)
		if region ~= nil and type(region.SetVertexColor) == "function" then
			if on then
				pcall(region.SetVertexColor, region, 1, 1, 1, 0)
				fx[region] = true
			elseif fx[region] then
				pcall(region.SetVertexColor, region, 1, 1, 1, 1)
				fx[region] = nil
			end
		end
	end
	if on and not hooked[bar] and Part(bar, K.SHAKE) ~= nil then
		hooked[bar] = ns.Follow(bar, "PlayInterruptAnims", Unshake) == true
	end
end

local function Sync(bar, option, on, undo)
	if not (on and undo) then
		Effects(bar, on)
	end
	if option == "target" or option == "focus" then
		Icon(bar, on, undo)
	end
end

function ns.CastDarkSync(undo)
	local on = ns.CastDark()
	for _, entry in ipairs(BARS) do
		local bar = _G[entry[1]]
		if bar ~= nil and not ns.IsSecret(bar) and not ns.Forbidden(bar) then
			if on then
				ns.EachPart(KEY, PART, Sync, bar, entry[2], true, undo)
			else
				pcall(Sync, bar, entry[2], false, undo)
			end
		end
	end
end

ns.AddStatus(KEY, function()
	if not (type(ns.ThemeDark) == "function" and ns.ThemeDark() == true) then
		return {}
	end
	return { ("Starcaller Dark Side look: %s, %d cast bars banded, %d waited for the end of a fight, %d shakes left as the game had them."):format(
		ns.CastDark() and "on" or "off", S.banded, S.waited, S.shook) }
end)
