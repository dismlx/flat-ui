local _, ns = ...

local M = { KEY = "hud", GREY = { 0.541, 0.529, 0.573 }, PVP = { sanctuary = true, arena = true, friendly = true, hostile = true, contested = true } }
local tints = setmetatable({}, { __mode = "k" })
local glows = setmetatable({}, { __mode = "k" })
local fills = setmetatable({}, { __mode = "k" })
ns.HudTheme = M

function M.Dark()
	return ns.ThemeDark ~= nil and ns.ThemeDark() == true
end

function M.Accent()
	return ns.WindowColour("windows.accent")
end

function M.Title()
	local r, g, b = nil, nil, nil
	if ns.WindowTitleRGB ~= nil then
		r, g, b = ns.WindowTitleRGB()
	end
	if ns.Finite(r) and ns.Finite(g) and ns.Finite(b) then
		return r, g, b
	end
	return M.GREY[1], M.GREY[2], M.GREY[3]
end

local function Readable(fontString)
	return fontString ~= nil and not ns.IsSecret(fontString) and not ns.Forbidden(fontString) and type(fontString.SetTextColor) == "function"
		and type(fontString.GetTextColor) == "function"
end

local function Same(a, b)
	return a ~= nil and b ~= nil and math.abs(a[1] - b[1]) < 0.002 and math.abs(a[2] - b[2]) < 0.002 and math.abs(a[3] - b[3]) < 0.002
end

local function ReadColour(fontString)
	local ok, r, g, b, a = pcall(fontString.GetTextColor, fontString)
	if not ok or ns.IsSecret(r) or ns.IsSecret(g) or ns.IsSecret(b) or ns.IsSecret(a) then
		return nil
	end
	if not (ns.Finite(r) and ns.Finite(g) and ns.Finite(b)) then
		return nil
	end
	return { r, g, b, ns.Finite(a) and a or 1 }
end

function M.Tint(fontString, on, r, g, b)
	if not Readable(fontString) then
		return
	end
	local rec = tints[fontString]
	if on then
		local now = ReadColour(fontString)
		if rec == nil then
			if now == nil then
				return
			end
			rec = {}
			tints[fontString] = rec
		end
		if now ~= nil and not Same(now, rec.wrote) then
			rec.saved = now
		end
		if rec.saved == nil then
			return
		end
		rec.wrote = { r, g, b }
		fontString:SetTextColor(r, g, b)
	elseif rec ~= nil then
		tints[fontString] = nil
		local now = ReadColour(fontString)
		local saved = rec.saved
		if saved ~= nil and (now == nil or Same(now, rec.wrote)) then
			fontString:SetTextColor(saved[1], saved[2], saved[3], saved[4])
		end
	end
end

function M.BuffEdge()
	if M.Dark() then
		return M.Accent()
	end
	return nil
end

function M.Backpack(button, outline, on)
	if outline == nil or not rawequal(button, _G.MainMenuBarBackpackButton) then
		return
	end
	if on and M.Dark() then
		ns.SetOutlineColour(outline, M.Accent())
	else
		ns.SetOutlineColour(outline, nil, nil, nil)
	end
end

function M.Panel(outline)
	if outline ~= nil and M.Dark() then
		ns.ThemeCalm(outline, "panel")
	end
end

function M.Window(outline)
	if outline ~= nil and M.Dark() and outline.glow == nil then
		ns.ThemeOutline(outline, true)
	end
end

function M.Loot(outline, on)
	if outline == nil then
		return
	end
	local dark = on and M.Dark()
	if dark then
		if outline.glow == nil then
			ns.ThemeOutline(outline, true)
		end
		ns.ThemeCalm(outline, "window")
	end
	if dark or outline.calm ~= nil then
		ns.SetOutlineThickness(outline, dark and 1 or nil)
	end
end

function M.Glow(outline, on)
	if outline == nil then
		return
	end
	local edged = outline.backdropOn == true or outline.kept == true or ns.Borderless() ~= true
	local lit = on and outline.shown == true and edged and M.Dark()
	local record = glows[outline]
	if record == nil then
		if not lit then
			return
		end
		record = ns.ThemeGlow(outline.owner, outline.target)
		if record == nil then
			return
		end
		glows[outline] = record
	end
	ns.ThemeGlowPaint(record, lit)
end

local function PvpType()
	local pvp = C_PvP
	if type(pvp) ~= "table" or ns.IsSecret(pvp) or type(pvp.GetZonePVPInfo) ~= "function" then
		return nil, true
	end
	local ok, kind = pcall(pvp.GetZonePVPInfo)
	if not ok then
		return nil, false
	end
	if ns.IsSecret(kind) then
		return nil, false
	end
	return kind, true
end

local ZoneAgain

function M.Zone(zone)
	if zone == nil then
		return
	end
	if M.Dark() then
		ns.FollowGlobal("Minimap_Update", ZoneAgain)
	end
	local kind, known = PvpType()
	local neutral = known and not (type(kind) == "string" and M.PVP[kind])
	local on = neutral and M.Dark() and ns.Enabled(M.KEY) and not ns.PartStopped(M.KEY, "minimap")
	if on then
		local r, g, b = M.Title()
		M.Tint(zone, true, r, g, b)
	else
		M.Tint(zone, false)
	end
end

function ZoneAgain()
	local zone = _G.MinimapZoneText
	if zone == nil or ns.Forbidden(zone) or not ns.Enabled(M.KEY) then
		return
	end
	ns.EachPart(M.KEY, "minimap", M.Zone, zone)
end

local function BarColour(bar)
	if type(bar.GetStatusBarColor) ~= "function" then
		return nil
	end
	local ok, r, g, b, a = pcall(bar.GetStatusBarColor, bar)
	if not ok or ns.IsSecret(r) or ns.IsSecret(g) or ns.IsSecret(b) or ns.IsSecret(a) then
		return nil
	end
	if not (ns.Finite(r) and ns.Finite(g) and ns.Finite(b)) then
		return nil
	end
	return { r, g, b, ns.Finite(a) and a or 1 }
end

function M.Fill(bar, on)
	local rec = bar ~= nil and fills[bar] or nil
	if M.Dark() then
		if on and bar ~= nil and not ns.Forbidden(bar) then
			if rec == nil then
				rec = {}
				fills[bar] = rec
			end
			if not rec.painted then
				rec.colour, rec.painted = BarColour(bar), true
			end
		end
		local r, g, b = M.Accent()
		return r, g, b, false
	end
	if on and rec ~= nil and rec.painted then
		ns.RestoreFill(bar)
	end
	return 1, 1, 1, true
end

function M.FillBack(bar, on)
	local rec = bar ~= nil and fills[bar] or nil
	if rec == nil or not rec.painted or (on and M.Dark()) then
		return
	end
	rec.painted = false
	local c = rec.colour
	if c ~= nil and not ns.Forbidden(bar) and type(bar.SetStatusBarColor) == "function" then
		pcall(bar.SetStatusBarColor, bar, c[1], c[2], c[3], c[4])
	end
end

function M.Heading(text, on)
	if text == nil or ns.Forbidden(text) then
		return
	end
	if on and M.Dark() then
		local r, g, b = M.Title()
		M.Tint(text, true, r, g, b)
	else
		M.Tint(text, false)
	end
end
