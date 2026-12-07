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
		tool = { edge = { 0.604, 0.561, 0.690 }, glow = { 0.627, 0.431, 1 }, ring = { 0.478, 0.169, 0.702 }, ringBase = { 0.353, 0.118, 0.471 },
			popEdge = { 0.231, 0.086, 0.322 }, void = { 0.165, 0.059, 0.239 }, popBack = { 0.102, 0.039, 0.149 }, voidOut = { 0.071, 0.024, 0.11 },
			text = { 0.949, 0.902, 1 } },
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
	neutral = {
		name = "Neutral",
		backdrop = { 0.027, 0.027, 0.035 },
		panel = { 0.071, 0.075, 0.086 },
		edge = { 0.369, 0.400, 0.443 },
		accent = { 0.604, 0.655, 0.729 },
		calmEdge = { 0.180, 0.196, 0.220 },
		partEdge = { 0.137, 0.137, 0.149 },
		troughEdge = { 0.165, 0.176, 0.200 },
		trough = { 0.027, 0.027, 0.039 },
		lift = { 1, 1, 1, 0.07 },
		auraBack = { 1, 1, 1, 0.08 },
		barBack = { 0.0858, 0.0858, 0.0932 },
		portraitBack = { 0.124, 0.124, 0.132 },
		badge = { 0.851, 0.706, 0.290 },
		rim = { 0.867, 0.894, 0.933 },
		text = { 0.933, 0.941, 0.957 },
		title = { 0.541, 0.549, 0.573 },
		quiet = { 0.714, 0.722, 0.745 },
		label = { 0.792, 0.800, 0.824 },
		social = { 0.510, 0.773, 1 },
		opacity = 0.94,
		glowRest = 0.22,
		glowOver = 0.42,
		classes = {},
		classText = {},
		bands = {
			hostile = { "3a0710", "b8202f", "ff6b78", "ffe2e5", "ff3348" },
			self = { nil, "7d8ea8" },
			hero = { "24103f", "7a2bd6", "c58bff", "f3e6ff", "b48cff" },
			shadow = { "24103f", "7a2bd6", "c58bff", "f3e6ff", "b48cff" },
			crimson = { nil, "9aa7ba" },
			broken = { "5e6671", "5e6671", "5e6671" },
		},
		tone = { window = "070709", sidebar = "070709", card = "111215", raised = "17191D", hover = "202329", stage = "050507",
			tooltip = "070709", ["line-faint"] = "1A1C20", line = "2E3238", ["line-strong"] = "5E6671" },
		flourish = { shadow = "07060A", sever = "FF3348", skull = "DDE4EE", main = "A66CFF", rend = "B8202F", crimson = "FF3348", tip = "C79BFF",
			spark = "F3E6FF", deep = "8758D2", bind = "9AA7BA" },
	},
}
local CLASSES = {
	{ "WARRIOR", "warrior", "Warrior", "C27A3A" },
	{ "PALADIN", "paladin", "Paladin", "D9649E" },
	{ "HUNTER", "hunter", "Hunter", "7DAF3E" },
	{ "ROGUE", "rogue", "Rogue", "D6B42C" },
	{ "PRIEST", "priest", "Priest", "D9D0AE" },
	{ "SHAMAN", "shaman", "Shaman", "2F7FE0" },
	{ "MAGE", "mage", "Mage", "3FB8DC" },
	{ "DRUID", "druid", "Druid", "E07A1E" },
}
local SHARE = { edge = 0.61, calm = 0.30, trough = 0.28, faint = 0.18, panel = 0.055, raised = 0.095, hover = 0.175, rim = 0.85, social = 0.35 }
local TOOL = { ringBase = 0.70, popEdge = 0.47, void = 0.34, popBack = 0.21, voidOut = 0.15, glow = 0.3, text = 0.9, grey = 0.62, edge = 0.6 }
local ORDER = { "starcaller", "neutral" }
local OWN = { WARLOCK = "starcaller" }
local BASE, PLAIN, FOLLOW = "starcaller", "neutral", "class"
local PATH = "windows.palette"
local S = { class = nil }

local function Byte(value)
	return math.max(0, math.min(255, math.floor(value * 255 + 0.5)))
end

local function Hex(colour)
	return ("%02X%02X%02X"):format(Byte(colour[1]), Byte(colour[2]), Byte(colour[3]))
end

local function Rgb(hex)
	return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 }
end

local function Times(colour, by)
	return { colour[1] * by, colour[2] * by, colour[3] * by }
end

local function Over(base, colour, by)
	return { math.min(1, base[1] + colour[1] * by), math.min(1, base[2] + colour[2] * by), math.min(1, base[3] + colour[3] * by) }
end

local function Lighter(colour, by)
	return { colour[1] + (1 - colour[1]) * by, colour[2] + (1 - colour[2]) * by, colour[3] + (1 - colour[3]) * by }
end

local function Tool(seed)
	local grey = TOOL.grey * TOOL.edge
	return { edge = { seed[1] * (1 - TOOL.edge) + grey, seed[2] * (1 - TOOL.edge) + grey, seed[3] * (1 - TOOL.edge) + grey },
		glow = Lighter(seed, TOOL.glow), ring = seed, ringBase = Times(seed, TOOL.ringBase), popEdge = Times(seed, TOOL.popEdge), void = Times(seed, TOOL.void),
		popBack = Times(seed, TOOL.popBack), voidOut = Times(seed, TOOL.voidOut), text = Lighter(seed, TOOL.text) }
end

PALETTES[PLAIN].tool = Tool(PALETTES[PLAIN].accent)

local function Derive(name, hex)
	local base, seed = PALETTES[PLAIN], Rgb(hex)
	local back = base.backdrop
	local p = {}
	for key, value in pairs(base) do
		p[key] = value
	end
	p.name, p.seed, p.accent = name, hex, seed
	p.edge, p.calmEdge, p.troughEdge = Times(seed, SHARE.edge), Times(seed, SHARE.calm), Times(seed, SHARE.trough)
	p.panel, p.rim, p.social = Over(back, seed, SHARE.panel), Lighter(seed, SHARE.rim), Lighter(seed, SHARE.social)
	p.classes, p.classText, p.tool = {}, {}, Tool(seed)
	local edge = Hex(p.edge)
	p.bands = { hostile = base.bands.hostile, self = { nil, hex }, hero = base.bands.hero, shadow = base.bands.shadow, crimson = { nil, hex },
		broken = { edge, edge, edge } }
	p.tone = { window = base.tone.window, sidebar = base.tone.sidebar, tooltip = base.tone.tooltip, stage = base.tone.stage,
		card = Hex(Over(back, seed, SHARE.panel)), raised = Hex(Over(back, seed, SHARE.raised)), hover = Hex(Over(back, seed, SHARE.hover)),
		["line-faint"] = Hex(Times(seed, SHARE.faint)), line = Hex(p.calmEdge), ["line-strong"] = edge }
	local flourish = {}
	for role, value in pairs(PALETTES[BASE].flourish) do
		flourish[role] = value
	end
	flourish.skull, flourish.bind = Hex(p.rim), hex
	p.flourish = flourish
	return p
end

for _, class in ipairs(CLASSES) do
	PALETTES[class[2]] = Derive(class[3], class[4])
	ORDER[#ORDER + 1] = class[2]
	OWN[class[1]] = class[2]
end

local function PlayerClass()
	if S.class == nil and type(UnitClass) == "function" then
		local ok, _, token = pcall(UnitClass, "player")
		if ok and not ns.IsSecret(token) and type(token) == "string" and token ~= "" then
			S.class = token
		end
	end
	return S.class
end

local function Chosen()
	local id = type(ns.Get) == "function" and ns.Get(PATH) or nil
	if id == FOLLOW then
		return OWN[PlayerClass() or ""] or PLAIN
	end
	return type(id) == "string" and PALETTES[id] ~= nil and id or BASE
end

local function Active()
	return PALETTES[Chosen()]
end

function ns.ThemePalette()
	return Active()
end

function ns.ThemePaletteId()
	return Chosen()
end

function ns.ThemePaletteIds()
	local ids = {}
	for index, id in ipairs(ORDER) do
		ids[index] = id
	end
	return ids
end

function ns.ThemePaletteName(id)
	local palette = PALETTES[id]
	return palette and palette.name or nil
end

function ns.ThemePaletteOfClass(token)
	return type(token) == "string" and OWN[token] or PLAIN
end

function ns.ThemeClassPalette(token)
	local id = type(token) == "string" and OWN[token] or nil
	return id and PALETTES[id] or nil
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

function ns.ThemeTool(name)
	local tool = Active().tool
	local colour = type(tool) == "table" and tool[name] or nil
	return type(colour) == "table" and colour or nil
end

function ns.ThemeTone()
	return Active().tone
end

function ns.ThemeFlourish(themed)
	if themed == false then
		return PALETTES[BASE].flourish
	end
	return Active().flourish
end

ns.GAME_DEBUFF = { { 0.2, 0.6, 1 }, { 0.6, 0, 1 }, { 0.6, 0.4, 0 }, { 0, 0.6, 0 }, { 0.8, 0, 0 } }

function ns.GameDebuffColour(kind)
	return ns.GAME_DEBUFF[kind] or ns.GAME_DEBUFF[5]
end
