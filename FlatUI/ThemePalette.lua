local _, ns = ...

local PALETTES = {
	starcaller = {
		name = "Starcaller",
		backdrop = { 0.027, 0.027, 0.035 },
		panel = { 0.071, 0.031, 0.039 },
		edge = { 0.478, 0.039, 0.063 },
		accent = { 0.784, 0.063, 0.180 },
		calmEdge = { 0.239, 0.039, 0.055 },
		partEdge = { 0.137, 0.125, 0.133 },
		troughEdge = { 0.227, 0.063, 0.125 },
		trough = { 0.027, 0.024, 0.039 },
		lift = { 1, 1, 1, 0.07 },
		auraBack = { 1, 1, 1, 0.08 },
		barBack = { 0.0858, 0.0858, 0.0932 },
		portraitBack = { 0.124, 0.124, 0.132 },
		badge = { 0.851, 0.706, 0.290 },
		rim = { 0.910, 0.867, 1 },
		text = { 0.949, 0.941, 1 },
		title = { 0.541, 0.529, 0.573 },
		quiet = { 0.722, 0.706, 0.745 },
		label = { 0.800, 0.788, 0.820 },
		social = { 1, 0.353, 0.431 },
		opacity = 0.94,
		glowRest = 0.22,
		glowOver = 0.42,
		classes = { WARLOCK = { 0.608, 0.349, 0.910 } },
		classText = { WARLOCK = { 0.690, 0.486, 1 } },
		bands = {
			hostile = { "3a0710", "b8202f", "ff6b78", "ffe2e5", "ff3348" },
			self = { "2e1650", "8758d2", "c79bff", "f3e6ff", "a66cff" },
			hero = { "2a0c4d", "7a2bd6", "c58bff", "f3e6ff", "b48cff" },
			shadow = { "24103f", "7a2bd6", "c58bff", "f3e6ff", "b48cff" },
			crimson = { nil, "c8102e" },
			broken = { "7a0a10", "7a0a10", "7a0a10" },
		},
		tone = { window = "070709", sidebar = "070709", card = "12080A", raised = "1A0B0E", hover = "2A1014", stage = "050507",
			tooltip = "070709", ["line-faint"] = "24080C", line = "3D0A0E", ["line-strong"] = "7A0A10" },
		flourish = { shadow = "07060A", sever = "FF3348", skull = "E8DDFF", main = "A66CFF", rend = "B8202F", crimson = "FF3348", tip = "C79BFF",
			spark = "F3E6FF", deep = "8758D2", bind = "C8102E" },
	},
}

local S = { id = "starcaller" }

local function Active()
	return PALETTES[S.id] or PALETTES.starcaller
end

function ns.ThemePalette()
	return Active()
end

function ns.ThemePaletteId()
	return PALETTES[S.id] and S.id or "starcaller"
end

function ns.ThemeRole(name)
	local colour = Active()[name]
	if type(colour) ~= "table" then
		return nil
	end
	if colour[4] == nil then
		return colour[1], colour[2], colour[3]
	end
	return colour[1], colour[2], colour[3], colour[4]
end

function ns.ThemeRoleTable(name)
	local colour = Active()[name]
	if type(colour) ~= "table" then
		return nil
	end
	return colour
end

local function Byte(value)
	return math.max(0, math.min(255, math.floor(value * 255 + 0.5)))
end

function ns.ThemeRoleHex(name)
	local r, g, b = ns.ThemeRole(name)
	if r == nil then
		return nil
	end
	return ("%02x%02x%02x"):format(Byte(r), Byte(g), Byte(b))
end

function ns.ThemeRoleValue(name)
	local value = Active()[name]
	if type(value) == "number" then
		return value
	end
	return nil
end

function ns.ThemeClassRole(set, token)
	local colours = Active()[set]
	local colour = type(colours) == "table" and type(token) == "string" and colours[token] or nil
	if type(colour) ~= "table" then
		return nil
	end
	return colour[1], colour[2], colour[3]
end

function ns.ThemeBandStops(name)
	local bands = Active().bands
	return type(bands) == "table" and type(name) == "string" and bands[name] or nil
end

function ns.ThemeTone()
	return Active().tone
end

function ns.ThemeFlourish()
	return Active().flourish
end
