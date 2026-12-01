local _, ns = ...

local KEY = "windows"
local DARK = {
	["general.backdrop"] = { 0.027, 0.027, 0.035 },
	["general.border"] = { 0.478, 0.039, 0.063 },
	["windows.accent"] = { 0.784, 0.063, 0.180 },
	["windows.panel"] = { 0.071, 0.031, 0.039 },
}
local MIN_ALPHA = 0.94
local CALM = { window = { 0.239, 0.039, 0.055 }, part = { 0.137, 0.125, 0.133 }, trough = { 0.227, 0.063, 0.125 } }
local BACKS = { trough = { 0.027, 0.024, 0.039 } }
local PLATE = { KEY = "nameplates", ROWS = { targetColour = true, targetMarkColour = true, healthTextColour = true }, TEXT = { 0.949, 0.941, 1 },
	CLASS = { WARLOCK = { 0.608, 0.349, 0.910 } }, CLASS_TEXT = { WARLOCK = { 0.690, 0.486, 1 } } }
local CALM_AREA = "bags"
local GLOW = { SIZE = 8, REST = 0.22, OVER = 0.42, STEP = 0.1 }
local SIDES = { "top", "bottom", "left", "right" }
local FADES = { top = { "VERTICAL", true }, bottom = { "VERTICAL", false }, left = { "HORIZONTAL", false }, right = { "HORIZONTAL", true } }
local REFRESH = { "windows", "bags", "chat", "trinkets", "nameplates", "warlock" }

local glows = setmetatable({}, { __mode = "k" })
local driver
local wait = 0

local function Dark()
	return ns.Get(KEY .. ".theme") == "dark"
end
ns.ThemeDark = Dark

function ns.WindowColour(path)
	local dark = Dark() and DARK[path]
	if dark then
		return dark[1], dark[2], dark[3]
	end
	if path == "general.border" then
		return ns.BorderRGB()
	end
	return ns.Colour(path)
end

function ns.ThemeEdgeRGB(outline)
	local tone = outline ~= nil and (outline.calm or (outline.area == CALM_AREA and "part")) or nil
	local calm = tone and Dark() and CALM[tone]
	if calm then
		return calm[1], calm[2], calm[3]
	end
	return ns.WindowColour("general.border")
end

function ns.ThemeBackRGB(outline)
	local back = outline ~= nil and Dark() and BACKS[outline.calm]
	if back then
		return back[1], back[2], back[3]
	end
	return ns.WindowColour("general.backdrop")
end

local function Stock(path)
	local def = type(ns.Def) == "function" and ns.Def(path) or nil
	local value = ns.Get(path)
	return type(def) == "table" and type(def.default) == "string" and type(value) == "string" and value:lower() == def.default:lower()
end

function ns.ThemePlateRGB(row)
	local path = PLATE.KEY .. "." .. row
	if Dark() and PLATE.ROWS[row] and Stock(path) then
		if row == "healthTextColour" then
			return PLATE.TEXT[1], PLATE.TEXT[2], PLATE.TEXT[3]
		end
		local accent = DARK[KEY .. ".accent"]
		return accent[1], accent[2], accent[3]
	end
	return ns.Colour(path)
end

function ns.ThemePlateStock(row)
	return Dark() and PLATE.ROWS[row] == true and Stock(PLATE.KEY .. "." .. row)
end

function ns.ThemeTextRGB()
	return PLATE.TEXT[1], PLATE.TEXT[2], PLATE.TEXT[3]
end

function ns.ThemeClassRGB(token)
	local own = Dark() and type(token) == "string" and PLATE.CLASS[token]
	if own then
		return own[1], own[2], own[3]
	end
	local colours = RAID_CLASS_COLORS
	local colour = type(token) == "string" and type(colours) == "table" and not ns.IsSecret(colours) and colours[token] or nil
	if type(colour) ~= "table" or ns.IsSecret(colour) then
		return nil
	end
	local r, g, b = colour.r, colour.g, colour.b
	if ns.Finite(r) and ns.Finite(g) and ns.Finite(b) then
		return r, g, b
	end
	return nil
end

function ns.ThemeClassTextRGB(token)
	local own = Dark() and type(token) == "string" and PLATE.CLASS_TEXT[token]
	if own then
		return own[1], own[2], own[3]
	end
	return ns.ThemeClassRGB(token)
end

function ns.ThemeCalm(outline, tone)
	if outline ~= nil and outline.calm ~= tone then
		outline.calm = tone
		ns.RepaintOutline(outline)
	end
	return outline
end

function ns.WindowOpacity(alpha)
	if not ns.Finite(alpha) then
		alpha = 0.8
	end
	if Dark() then
		return math.max(alpha, MIN_ALPHA)
	end
	return alpha
end

function ns.WindowTitleRGB()
	if ns.Get(KEY .. ".titleOwn") == true then
		return ns.Colour(KEY .. ".titleColour")
	end
	if Dark() then
		local accent = DARK[KEY .. ".accent"]
		return accent[1], accent[2], accent[3]
	end
	return nil
end

function ns.WindowCheckRGB(r, g, b)
	if Dark() then
		return ns.WindowColour(KEY .. ".accent")
	end
	return r, g, b
end

local function Place(texture, side, target)
	if side == "top" then
		texture:SetPoint("BOTTOMLEFT", target, "TOPLEFT", 0, 0)
		texture:SetPoint("BOTTOMRIGHT", target, "TOPRIGHT", 0, 0)
		texture:SetHeight(GLOW.SIZE)
	elseif side == "bottom" then
		texture:SetPoint("TOPLEFT", target, "BOTTOMLEFT", 0, 0)
		texture:SetPoint("TOPRIGHT", target, "BOTTOMRIGHT", 0, 0)
		texture:SetHeight(GLOW.SIZE)
	elseif side == "left" then
		texture:SetPoint("TOPRIGHT", target, "TOPLEFT", 0, 0)
		texture:SetPoint("BOTTOMRIGHT", target, "BOTTOMLEFT", 0, 0)
		texture:SetWidth(GLOW.SIZE)
	else
		texture:SetPoint("TOPLEFT", target, "TOPRIGHT", 0, 0)
		texture:SetPoint("BOTTOMLEFT", target, "BOTTOMRIGHT", 0, 0)
		texture:SetWidth(GLOW.SIZE)
	end
end

local function Shade(texture, side)
	local accent, fade = DARK[KEY .. ".accent"], FADES[side]
	local r, g, b = accent[1], accent[2], accent[3]
	local ok = pcall(function()
		local strong, none = CreateColor(r, g, b, 1), CreateColor(r, g, b, 0)
		texture:SetColorTexture(1, 1, 1, 1)
		if fade[2] then
			texture:SetGradient(fade[1], strong, none)
		else
			texture:SetGradient(fade[1], none, strong)
		end
	end)
	if not ok then
		texture:SetColorTexture(r, g, b, 0.35)
	end
end

local function Level(record, alpha)
	if record.level ~= alpha then
		record.level = alpha
		for _, texture in ipairs(record.parts) do
			texture:SetAlpha(alpha)
		end
	end
end

local function Over(record)
	local target = record.target
	local ok, visible = pcall(target.IsVisible, target)
	if not ok or ns.IsSecret(visible) or visible ~= true then
		return false
	end
	local read, over = pcall(target.IsMouseOver, target)
	return read and not ns.IsSecret(over) and over == true
end

local function Tick(_, elapsed)
	wait = wait - (ns.Finite(elapsed) and elapsed or 0)
	if wait > 0 then
		return
	end
	wait = GLOW.STEP
	local any = false
	for record in pairs(glows) do
		if record.on then
			any = true
			Level(record, Over(record) and GLOW.OVER or GLOW.REST)
		end
	end
	if not any and driver then
		driver:Hide()
	end
end

local function Drive()
	if driver == nil then
		driver = CreateFrame("Frame")
		ns.Own[driver] = true
		driver:SetScript("OnUpdate", Tick)
	end
	wait = 0
	driver:Show()
end

function ns.ThemeGlowPaint(record, on)
	on = on and true or false
	if record.on == on then
		return
	end
	record.on = on
	for _, texture in ipairs(record.parts) do
		texture:SetShown(on)
	end
	if on then
		Level(record, GLOW.REST)
		Drive()
	end
end

function ns.ThemeGlow(owner, target)
	if ns.Forbidden(owner) or target == nil then
		return nil
	end
	local record = { target = target, parts = {} }
	for _, side in ipairs(SIDES) do
		local texture = owner:CreateTexture(nil, "BACKGROUND", nil, -8)
		ns.Own[texture] = true
		Place(texture, side, target)
		Shade(texture, side)
		texture:Hide()
		record.parts[#record.parts + 1] = texture
	end
	glows[record] = true
	return record
end

local function Glow(outline)
	return ns.ThemeGlow(outline.owner, outline.target)
end

function ns.ThemeOutline(outline, glow)
	if outline == nil then
		return nil
	end
	outline.themed = true
	if glow and outline.glow == nil then
		outline.glow = Glow(outline)
	end
	ns.RepaintOutline(outline)
	return outline
end

function ns.ThemeChanged()
	ns.RepaintOutlines()
	for _, key in ipairs(REFRESH) do
		ns.RefreshModule(key)
	end
	if ns.XpBarRedraw ~= nil then
		ns.XpBarRedraw()
	end
	local look = ns.PanelLook
	if type(look) == "table" and type(look.onChange) == "function" then
		pcall(look.onChange, "accent")
	end
end
