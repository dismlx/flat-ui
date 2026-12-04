local _, ns = ...

local KEY = "windows"
local DARK = { ["general.backdrop"] = "backdrop", ["general.border"] = "edge", ["windows.accent"] = "accent", ["windows.panel"] = "panel" }
local CALM = { window = "calmEdge", part = "partEdge", trough = "troughEdge", aura = "accent" }
local BACKS = { trough = "trough", panel = "panel", lift = "lift", aura = "auraBack" }
local PLATE = { KEY = "nameplates", ROWS = { targetColour = true, targetMarkColour = true, healthTextColour = true } }
local CALM_AREA = "bags"
local GLOW = { SIZE = 8, STEP = 0.1 }
local SIDES = { "top", "bottom", "left", "right" }
local FADES = { top = { "VERTICAL", true }, bottom = { "VERTICAL", false }, left = { "HORIZONTAL", false }, right = { "HORIZONTAL", true } }
local REFRESH = { "windows", "bags", "hud", "chat", "trinkets", "nameplates", "warlock", "unitframes", "castbars", "threat", "healermana", "partycd", "defensives",
	"datapanels", "swing", "charges" }
local TITLE = { FONT = "GameFontNormalSmall",
	ESCAPES = { "^|c%x%x%x%x%x%x%x%x", "^|cn[^:|]*:", "^|r", "^|W", "^|w", "^|T.-|t", "^|A.-|a", "^|H.-|h", "^|h", "^|K.-|k", "^|n", "^||" } }

local glows = setmetatable({}, { __mode = "k" })
local titles = setmetatable({}, { __mode = "k" })
local words = setmetatable({}, { __mode = "k" })
local driver
local wait = 0

local function Dark()
	return ns.Get(KEY .. ".theme") == "dark"
end
ns.ThemeDark = Dark
ns.ThemeModern = Dark

function ns.WindowColour(path)
	local role = Dark() and DARK[path]
	if role then
		local r, g, b = ns.ThemeRole(role)
		return r, g, b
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
		local r, g, b = ns.ThemeRole(calm)
		return r, g, b
	end
	return ns.WindowColour("general.border")
end

function ns.ThemeBackRGB(outline)
	local back = outline ~= nil and Dark() and BACKS[outline.calm]
	if back then
		return ns.ThemeRole(back)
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
			return ns.ThemeRole("text")
		end
		return ns.ThemeRole("accent")
	end
	return ns.Colour(path)
end

function ns.ThemePlateStock(row)
	return Dark() and PLATE.ROWS[row] == true and Stock(PLATE.KEY .. "." .. row)
end

function ns.ThemeTextRGB()
	return ns.ThemeRole("text")
end

function ns.GameClassRGB(token)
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

function ns.ThemeClassRGB(token)
	if Dark() then
		local r, g, b = ns.ThemeClassRole("classes", token)
		if r ~= nil then
			return r, g, b
		end
	end
	return ns.GameClassRGB(token)
end

function ns.ThemeClassTextRGB(token)
	if Dark() then
		local r, g, b = ns.ThemeClassRole("classText", token)
		if r ~= nil then
			return r, g, b
		end
	end
	return ns.ThemeClassRGB(token)
end

function ns.ThemeCursorRGB()
	if Dark() and Stock("general.cursorRingColour") then
		return ns.ThemeRole("accent")
	end
	return ns.Colour("general.cursorRingColour")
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
		return math.max(alpha, ns.ThemeRoleValue("opacity") or alpha)
	end
	return alpha
end

function ns.WindowTitleRGB()
	if ns.Get(KEY .. ".titleOwn") == true then
		return ns.Colour(KEY .. ".titleColour")
	end
	if Dark() then
		return ns.ThemeRole("title")
	end
	return nil
end

function ns.ThemeHeaderRGB()
	if Dark() then
		return ns.ThemeRole("accent")
	end
	return nil
end

function ns.ThemeBodyRGB()
	if Dark() then
		return ns.ThemeRole("text")
	end
	return nil
end

function ns.ThemeQuietRGB()
	if Dark() then
		return ns.ThemeRole("quiet")
	end
	return nil
end

function ns.ThemeLabelRGB()
	if Dark() then
		return ns.ThemeRole("label")
	end
	return nil
end

local function Escape(text, at)
	for _, pattern in ipairs(TITLE.ESCAPES) do
		local from, to = text:find(pattern, at)
		if from == at then
			return to
		end
	end
	return at
end

function ns.ThemeUpper(text)
	if ns.IsSecret(text) or type(text) ~= "string" then
		return text
	end
	if not text:find("|", 1, true) then
		return text:upper()
	end
	local out, at = {}, 1
	while at <= #text do
		local bar = text:find("|", at, true)
		if bar == nil then
			out[#out + 1] = text:sub(at):upper()
			break
		end
		out[#out + 1] = text:sub(at, bar - 1):upper()
		local stop = Escape(text, bar)
		out[#out + 1] = text:sub(bar, stop)
		at = stop + 1
	end
	return table.concat(out)
end

function ns.ThemeTitleWords(text)
	if ns.IsSecret(text) or type(text) ~= "string" then
		return nil
	end
	return ns.ThemeUpper(text)
end

function ns.ThemePlain(text)
	if ns.IsSecret(text) or type(text) ~= "string" then
		return text
	end
	return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", ""))
end

function ns.ThemeStock(path, dark)
	local def = type(ns.Def) == "function" and ns.Def(path) or nil
	local value = ns.Get(path)
	if Dark() and type(def) == "table" then
		local stock = def.default
		if value == stock or (type(value) == "string" and type(stock) == "string" and value:lower() == stock:lower()) then
			return dark
		end
	end
	return value
end

local function Usable(text)
	return type(text) == "table" and not ns.IsSecret(text) and not ns.Forbidden(text) and type(text.GetText) == "function" and type(text.SetText) == "function"
end

function ns.ThemeWords(text, on, change)
	if not Usable(text) then
		return
	end
	local rec = words[text]
	local ok, now = pcall(text.GetText, text)
	local plain = ok and not ns.IsSecret(now) and type(now) == "string"
	if on then
		if not plain or type(change) ~= "function" or (rec and now == rec.ours) then
			return
		end
		local done, new = pcall(change, now)
		if done and type(new) == "string" and new ~= now then
			words[text] = { game = now, ours = new }
			pcall(text.SetText, text, new)
		elseif rec then
			words[text] = nil
		end
		return
	end
	if rec and plain and now == rec.ours then
		pcall(text.SetText, text, rec.game)
	end
	words[text] = nil
end

local function Same(font, file, size, flags)
	if type(font) ~= "table" or type(font.GetFont) ~= "function" then
		return false
	end
	local ok, otherFile, otherSize, otherFlags = pcall(font.GetFont, font)
	if not ok or ns.IsSecret(otherFile) or ns.IsSecret(otherSize) or ns.IsSecret(otherFlags) then
		return false
	end
	return otherFile == file and otherSize == size and (otherFlags or "") == (flags or "")
end

local function Keep(text, rec)
	local okFont, font = pcall(text.GetFontObject, text)
	rec.font = okFont and not ns.IsSecret(font) and font or nil
	local okFile, file, size, flags = pcall(text.GetFont, text)
	local usable = okFile and type(file) == "string" and not ns.IsSecret(file) and ns.Finite(size) and not ns.IsSecret(flags)
	rec.file, rec.size, rec.flags = nil, nil, nil
	if usable and not Same(rec.font, file, size, flags) then
		rec.file, rec.size, rec.flags = file, size, type(flags) == "string" and flags or ""
	end
	local okColour, r, g, b, a = pcall(text.GetTextColor, text)
	if okColour and ns.Finite(r) and ns.Finite(g) and ns.Finite(b) then
		rec.r, rec.g, rec.b, rec.a = r, g, b, ns.Finite(a) and a or 1
	end
	local okText, now = pcall(text.GetText, text)
	rec.text = okText and not ns.IsSecret(now) and type(now) == "string" and now or nil
end

local function TitlePaint(text, rec)
	if Dark() then
		if rec.painted ~= true then
			Keep(text, rec)
		end
		rec.painted = true
		local given = rec.words
		local wanted = ns.ThemeTitleWords(type(given) == "table" and (given.dark or given.flat) or rec.text)
		pcall(text.SetFontObject, text, TITLE.FONT)
		if wanted ~= nil then
			pcall(text.SetText, text, wanted)
			rec.wrote = wanted
		end
		local r, g, b = ns.WindowTitleRGB()
		if not (ns.Finite(r) and ns.Finite(g) and ns.Finite(b)) then
			r, g, b = ns.ThemeRole("title")
		end
		pcall(text.SetTextColor, text, r, g, b, 1)
		return
	end
	if rec.painted ~= true then
		return
	end
	rec.painted = false
	if rec.font ~= nil then
		pcall(text.SetFontObject, text, rec.font)
	end
	if rec.file ~= nil then
		pcall(text.SetFont, text, rec.file, rec.size, rec.flags)
	end
	if rec.r ~= nil then
		pcall(text.SetTextColor, text, rec.r, rec.g, rec.b, rec.a)
	end
	local given = rec.words
	local back = type(given) == "table" and given.flat or rec.text
	if type(back) == "string" then
		pcall(text.SetText, text, back)
	end
end

function ns.ThemeTitle(text, given)
	if not Usable(text) then
		return nil
	end
	local rec = titles[text]
	if rec == nil then
		rec = { painted = false }
		titles[text] = rec
	end
	rec.words = given
	if given == nil and rec.painted == true then
		local ok, now = pcall(text.GetText, text)
		if ok and not ns.IsSecret(now) and type(now) == "string" and now ~= rec.wrote then
			rec.text = now
		end
	end
	TitlePaint(text, rec)
	return rec
end

ns.ThemeTitleFont = TITLE.FONT

function ns.ThemeTitlesRepaint()
	for text, rec in pairs(titles) do
		pcall(TitlePaint, text, rec)
	end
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
	local fade = FADES[side]
	local r, g, b = ns.ThemeRole("accent")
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
			Level(record, ns.ThemeRoleValue(Over(record) and "glowOver" or "glowRest"))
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
	local tone = ns.ThemePaletteId()
	if on and record.tone ~= tone then
		record.tone = tone
		for index, texture in ipairs(record.parts) do
			Shade(texture, SIDES[index])
		end
	end
	if record.on == on then
		return
	end
	record.on = on
	for _, texture in ipairs(record.parts) do
		texture:SetShown(on)
	end
	if on then
		Level(record, ns.ThemeRoleValue("glowRest"))
		Drive()
	end
end

function ns.ThemeGlow(owner, target)
	if ns.Forbidden(owner) or target == nil then
		return nil
	end
	local record = { target = target, parts = {}, tone = ns.ThemePaletteId() }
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
	if ns.CursorRingChanged ~= nil then
		pcall(ns.CursorRingChanged)
	end
	if ns.SelfSparkleChanged ~= nil then
		pcall(ns.SelfSparkleChanged)
	end
	if ns.ThemeTitlesRepaint ~= nil then
		ns.ThemeTitlesRepaint()
	end
	local look = ns.PanelLook
	if type(look) == "table" and type(look.onChange) == "function" then
		pcall(look.onChange, "accent")
	end
end
