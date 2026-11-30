local ADDON_NAME, ns = ...

local KEY, PART, ROW = "windows", "guide skin", "windows.polestarSkin"
local GUIDE, ID, NAME = "Polestar", "flatui", "Flat UI"
local MEDIA = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\"
local DESC = "Flat UI's look: the colours of its Theme, its thin borders, its fonts and its own arrow."
local UNKNOWN = "Windows: the guide window skin needs a newer version of that guide, so it keeps its own look."
local REFUSED = "Windows: the guide window skin was refused (%s), so that guide keeps its own look."
local TEXT = { text = { 0.95, 0.95, 0.95 }, textDim = { 0.76, 0.76, 0.77 }, textMuted = { 0.6, 0.6, 0.62 } }
local SHARE = { panel = 0.95, menu = 0.97, divider = 0.6, rowLine = 0.35, hover = 0.12, selected = 0.25, thumb = 0.7 }
local PATHS = { "general.backdrop", "general.border", KEY .. ".panel", KEY .. ".accent" }
local ARROW = { GLOW = 112, RING = 62, GLOW_ALPHA = 0.35, RING_ALPHA = 0.8 }
local ROW_BAR, ROW_INSET = 2, 2

local S = { glows = setmetatable({}, { __mode = "k" }), answer = {} }

local function Read(t, key)
	if t == nil or ns.IsSecret(t) or type(t) ~= "table" then
		return nil
	end
	local ok, value = pcall(function()
		return t[key]
	end)
	if not ok or ns.IsSecret(value) then
		return nil
	end
	return value
end

local function IsFrame(value)
	return type(value) == "table" and not ns.IsSecret(value) and type(Read(value, "CreateTexture")) == "function" and not ns.Forbidden(value)
end

local function Flag(frame, key)
	local value = Read(frame, key)
	return value ~= nil and value ~= false
end

local function Wanted()
	return ns.Enabled(KEY) and not ns.PartStopped(KEY, PART) and ns.Get(ROW) == true
end

local function Present()
	local api = rawget(_G, "C_AddOns")
	local check = type(api) == "table" and not ns.IsSecret(api) and api.IsAddOnLoaded or rawget(_G, "IsAddOnLoaded")
	if type(check) ~= "function" then
		return false
	end
	local ok, loaded = pcall(check, GUIDE)
	return ok and not ns.IsSecret(loaded) and loaded == true
end

local function Api()
	local theme = Read(rawget(_G, GUIDE), "Theme")
	local version = Read(theme, "API_VERSION")
	if type(Read(theme, "RegisterSkin")) ~= "function" or not ns.Finite(version) or version < 2 then
		return nil
	end
	return theme
end

local function Clamp(value)
	if not ns.Finite(value) then
		return 0
	end
	return math.min(1, math.max(0, value))
end

local function C(r, g, b, a)
	return { Clamp(r), Clamp(g), Clamp(b), a == nil and 1 or Clamp(a) }
end

local function Opacity()
	local opacity = ns.Get(KEY .. ".opacity")
	return Clamp(ns.WindowOpacity((ns.Finite(opacity) and opacity or 80) / 100))
end

local function Tokens()
	local br, bg, bb = ns.WindowColour("general.backdrop")
	local pr, pg, pb = ns.WindowColour(KEY .. ".panel")
	local er, eg, eb = ns.WindowColour("general.border")
	local ar, ag, ab = ns.WindowColour(KEY .. ".accent")
	local tr, tg, tb = ns.WindowTitleRGB()
	local dark = ns.ThemeDark()
	local alpha = Opacity()
	local tokens = {
		bg = C(br, bg, bb, alpha), panel = C(pr, pg, pb, math.max(alpha, SHARE.panel)), panelAlt = C(pr, pg, pb), sidebar = C(br, bg, bb),
		footer = C(br, bg, bb), sky = C(br, bg, bb), star = C(1, 1, 1, 0),
		accent = C(ar, ag, ab), accent2 = C(ar, ag, ab), accentLine = C(ar, ag, ab), progress = C(ar, ag, ab), pinFill = C(ar, ag, ab),
		glow = dark and C(er, eg, eb) or C(ar, ag, ab), pinRing = C(er, eg, eb),
		windowBorder = C(er, eg, eb), border = C(er, eg, eb), divider = C(er, eg, eb, SHARE.divider), separator = C(er, eg, eb, SHARE.divider),
		rowLine = C(er, eg, eb, SHARE.rowLine), hover = C(ar, ag, ab, SHARE.hover), padSelect = C(ar, ag, ab, SHARE.hover),
		selected = C(ar, ag, ab, SHARE.selected), thumb = C(ar, ag, ab, SHARE.thumb), track = C(pr, pg, pb),
		menuBg = C(pr, pg, pb, SHARE.menu), control = C(pr, pg, pb), inputBg = C(br, bg, bb),
	}
	for name, rgb in pairs(TEXT) do
		tokens[name] = C(rgb[1], rgb[2], rgb[3])
	end
	if ns.Finite(tr) and ns.Finite(tg) and ns.Finite(tb) then
		tokens.title = C(tr, tg, tb)
	end
	return tokens
end

local function Font()
	if not ns.Enabled("fonts") or (ns.FontsLatin ~= nil and not ns.FontsLatin()) then
		return nil
	end
	local body = ns.FontFile(ns.Get("fonts.body"))
	if type(body) ~= "string" or body == "" then
		return "game"
	end
	local titles = ns.FontFile(ns.Get("fonts.titles"))
	return { regular = body, medium = body, semibold = type(titles) == "string" and titles ~= "" and titles or body }
end

local function Answer()
	S.answer.tokens, S.answer.font = Tokens(), Font()
end

local function Resolve()
	if not Wanted() then
		return nil
	end
	S.answer.tokens, S.answer.font = nil, nil
	if ns.EachPart(KEY, PART, Answer) then
		return S.answer.tokens, S.answer.font
	end
	return nil
end

local function Store(kit, frame)
	local store = Read(kit, "store")
	if type(store) ~= "function" then
		return nil
	end
	local own = store(frame)
	if type(own) ~= "table" or ns.IsSecret(own) then
		return nil
	end
	return own
end

local function Window(frame, kit)
	local want = Wanted() and ns.ThemeDark() and not Flag(frame, "psBare") and not Flag(frame, "psLight")
	local record = S.glows[frame]
	if record == nil then
		local own = want and IsFrame(frame) and Store(kit, frame)
		if not own then
			return
		end
		record = ns.ThemeGlow(frame, frame)
		if record == nil then
			return
		end
		S.glows[frame] = record
		own.flatGlow = record.parts
	end
	ns.ThemeGlowPaint(record, false)
	ns.ThemeGlowPaint(record, want)
end

local function PaintWindow(frame, base, kit)
	base(frame)
	ns.EachPart(KEY, PART, Window, frame, kit)
end

local function Piece(dial, own, key, file, size, blend)
	local texture = own[key]
	if texture == nil then
		texture = dial:CreateTexture(nil, "BACKGROUND", nil, -8)
		ns.Own[texture] = true
		texture:SetTexture(MEDIA .. file)
		if blend then
			texture:SetBlendMode(blend)
		end
		texture:SetPoint("CENTER", dial, "CENTER", 0, 0)
		texture:SetSize(size, size)
		own[key] = texture
	end
	return texture
end

local function Arrow(parts)
	local dial = Read(parts, "dial")
	if not IsFrame(dial) then
		return
	end
	local on = Wanted() and ns.ThemeDark()
	local own = Store(S.kit, dial)
	if own == nil or (not on and own.flatGlow == nil) then
		return
	end
	local glow = Piece(dial, own, "flatGlow", "Glow.tga", ARROW.GLOW, "ADD")
	local ring = Piece(dial, own, "flatRing", "Ring.tga", ARROW.RING)
	if on then
		local ar, ag, ab = ns.WindowColour(KEY .. ".accent")
		local er, eg, eb = ns.WindowColour("general.border")
		glow:SetVertexColor(ar, ag, ab, ARROW.GLOW_ALPHA)
		ring:SetVertexColor(er, eg, eb, ARROW.RING_ALPHA)
	end
	glow:SetShown(on)
	ring:SetShown(on)
end

local function ArrowHook(_, _, parts)
	ns.EachPart(KEY, PART, Arrow, parts)
end

local function Row(row, info)
	if not IsFrame(row) then
		return
	end
	local on = Wanted() and Read(info, "current") == true and Read(info, "done") ~= true
	local own = Store(S.kit, row)
	if own == nil then
		return
	end
	local bar = own.flatBar
	if bar == nil then
		if not on then
			return
		end
		bar = row:CreateTexture(nil, "ARTWORK")
		ns.Own[bar] = true
		bar:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -ROW_INSET)
		bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, ROW_INSET)
		bar:SetWidth(ROW_BAR)
		own.flatBar = bar
	end
	if on then
		local ar, ag, ab = ns.WindowColour(KEY .. ".accent")
		bar:SetColorTexture(ar, ag, ab, 1)
	end
	bar:SetShown(on)
end

local function RowHook(row, _, info)
	ns.EachPart(KEY, PART, Row, row, info)
end

local function Spec()
	return {
		api = 2, name = NAME, addon = ADDON_NAME, desc = DESC, base = "polestar", arrow = "halo",
		media = { dart = MEDIA .. "Dart.tga", dartEdge = MEDIA .. "DartEdge.tga" },
		resolve = Resolve, paint = { window = PaintWindow }, hooks = { arrow = ArrowHook, guideRow = RowHook },
	}
end

local function Sign()
	if not Wanted() then
		return "off"
	end
	local parts = { ns.ThemeDark() and "dark" or "flat", ("%.3f"):format(Opacity()) }
	for _, path in ipairs(PATHS) do
		local r, g, b = ns.WindowColour(path)
		parts[#parts + 1] = ("%.3f,%.3f,%.3f"):format(Clamp(r), Clamp(g), Clamp(b))
	end
	local tr, tg, tb = ns.WindowTitleRGB()
	parts[#parts + 1] = ns.Finite(tr) and ("%.3f,%.3f,%.3f"):format(Clamp(tr), Clamp(tg), Clamp(tb)) or "-"
	local font = Font()
	parts[#parts + 1] = type(font) == "table" and (font.regular .. "+" .. font.semibold) or tostring(font)
	return table.concat(parts, "|")
end

local function Register()
	if S.tried or not Wanted() then
		return
	end
	local theme = Api()
	if theme == nil then
		ns.Note(KEY, UNKNOWN)
		return
	end
	S.tried = true
	local ok, accepted, message = pcall(Read(theme, "RegisterSkin"), ID, Spec())
	if ok and not ns.IsSecret(accepted) and accepted == true then
		S.theme, S.kit, S.sign = theme, Read(theme, "SkinKit"), Sign()
	else
		local why = ok and message or accepted
		ns.Note(KEY, REFUSED:format(type(why) == "string" and not ns.IsSecret(why) and why or "no reason given"))
	end
end

local function Repaint()
	S.waiting = false
	local current, refresh = Read(S.theme, "SkinId"), Read(S.theme, "Refresh")
	if type(current) ~= "function" or type(refresh) ~= "function" then
		return
	end
	local ok, id = pcall(current)
	if ok and not ns.IsSecret(id) and id == ID then
		pcall(refresh)
	end
end

local function Update()
	Register()
	if S.theme == nil then
		return
	end
	local sign = Sign()
	if sign == S.sign then
		return
	end
	S.sign = sign
	if InCombatLockdown() then
		if not S.waiting then
			S.waiting = true
			ns.OutOfCombat(Repaint)
		end
		return
	end
	Repaint()
end

function ns.PolestarSkinRefresh()
	if Present() then
		ns.EachPart(KEY, PART, Update)
	end
end

ns.AddEvent(KEY, "ADDON_LOADED", ns.PolestarSkinRefresh, function(name)
	return not ns.IsSecret(name) and name == GUIDE
end)
