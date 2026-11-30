local ADDON, ns = ...

local MEDIA = "Interface\\AddOns\\" .. (ADDON or "FlatUI") .. "\\Media\\"
local K = { RAMP = MEDIA .. "Ramp.tga", GLOW = MEDIA .. "Glow.tga", MAIN = 0.75, SPARK = 3, PROUD = 2, BLOOM = 4, DEEP = 0.3, TIP = 1.38, LIFT = 0.25,
	WHITE = 0.8, GLOW_GAIN = 1.39 }
local ORDER = { { 32, "shadow" }, { 4, "fire" }, { 16, "frost" }, { 64, "arcane" }, { 8, "nature" }, { 2, "holy" }, { 1, "physical" } }
local WORDS = { { 6, "shadow" }, { 3, "fire" }, { 5, "frost" }, { 7, "arcane" }, { 4, "nature" }, { 2, "holy" }, { 1, "physical" } }
local SCHOOLS = {
	fire = { "b8340f", "ff8a3d" },
	frost = { "2a6fd6", "9fd4ff" },
	arcane = { "a23bd1", "f08cff" },
	nature = { "2e8b3a", "8ee07a" },
	holy = { "b88a1a", "ffe08a" },
	physical = { "5e666e", "d9dee3" },
}
local FIXED = {
	hostile = { "3a0710", "b8202f", "ff6b78", "ffe2e5", "ff3348" },
	shadow = { "24103f", "7a2bd6", "c58bff", "f3e6ff", "b48cff" },
	crimson = { nil, "c8102e" },
	broken = { "7a0a10", "7a0a10", "7a0a10" },
}

local palettes = {}
local schools = {}

local function Hex(text)
	return tonumber(text:sub(1, 2), 16) / 255, tonumber(text:sub(3, 4), 16) / 255, tonumber(text:sub(5, 6), 16) / 255
end

local function Rgb(text)
	local r, g, b = Hex(text)
	return { r, g, b }
end

local function Round(value)
	return math.floor(value * 1000 + 0.5) / 1000
end

local function Scale(colour, by)
	return { math.min(1, colour[1] * by), math.min(1, colour[2] * by), math.min(1, colour[3] * by) }
end

local function Brighter(colour)
	return { math.min(1, colour[1] * K.TIP + K.LIFT), math.min(1, colour[2] * K.TIP + K.LIFT), math.min(1, colour[3] * K.TIP + K.LIFT) }
end

local function Whiter(colour)
	return { colour[1] + (1 - colour[1]) * K.WHITE, colour[2] + (1 - colour[2]) * K.WHITE, colour[3] + (1 - colour[3]) * K.WHITE }
end

local function Key(pal)
	local parts = {}
	for _, field in ipairs({ "deep", "main", "tip", "spark", "bloom" }) do
		local colour = pal[field]
		parts[#parts + 1] = colour and ("%s,%s,%s"):format(Round(colour[1]), Round(colour[2]), Round(colour[3])) or "-"
	end
	return table.concat(parts, "|")
end

local function Finish(pal)
	pal.key = Key(pal)
	return pal
end

function ns.BandFrom(r, g, b)
	if not (ns.Finite(r) and ns.Finite(g) and ns.Finite(b)) then
		return nil
	end
	local id = ("%s,%s,%s"):format(Round(r), Round(g), Round(b))
	local pal = palettes[id]
	if pal == nil then
		local main = { r, g, b }
		local tip = Brighter(main)
		pal = Finish({ deep = Scale(main, K.DEEP), main = main, tip = tip, spark = Whiter(tip), bloom = Scale(main, K.GLOW_GAIN) })
		palettes[id] = pal
	end
	return pal
end

local function Fixed(name)
	local pal = palettes[name]
	if pal ~= nil then
		return pal
	end
	local stops = FIXED[name]
	if stops then
		if stops[1] == nil then
			pal = ns.BandFrom(Hex(stops[2]))
		else
			pal = { deep = Rgb(stops[1]), main = Rgb(stops[2]), tip = Rgb(stops[3]) }
			if stops[4] then
				pal.spark, pal.bloom = Rgb(stops[4]), Rgb(stops[5])
			end
			pal = Finish(pal)
		end
	else
		local pair = SCHOOLS[name]
		if pair == nil then
			return Fixed("crimson")
		end
		local main, tip = Rgb(pair[1]), Rgb(pair[2])
		pal = Finish({ deep = Scale(main, K.DEEP), main = main, tip = tip, spark = Whiter(tip), bloom = Scale(main, K.GLOW_GAIN) })
	end
	palettes[name] = pal
	return pal
end

function ns.BandNamed(name)
	return Fixed(name)
end

local function FromMask(mask)
	if not ns.Finite(mask) or mask <= 0 then
		return nil
	end
	for _, pair in ipairs(ORDER) do
		if math.floor(mask / pair[1]) % 2 == 1 then
			return pair[2]
		end
	end
	return nil
end

local function Words()
	local given, words = _G.SCHOOL_STRINGS, {}
	for _, pair in ipairs(WORDS) do
		local word
		if type(given) == "table" and not ns.IsSecret(given) then
			local ok, found = pcall(function()
				return given[pair[1]]
			end)
			if ok and not ns.IsSecret(found) and type(found) == "string" and found ~= "" then
				word = found:lower()
			end
		end
		words[#words + 1] = { word or pair[2], pair[2] }
	end
	return words
end

local function FromText(text)
	local lower = text:lower()
	local words = Words()
	for found in lower:gmatch("(%a+) damage") do
		for _, pair in ipairs(words) do
			if found == pair[1] then
				return pair[2]
			end
		end
	end
	local best, at = nil, nil
	for _, pair in ipairs(words) do
		local where = lower:find("%f[%a]" .. pair[1] .. "%f[%A]")
		if where and (at == nil or where < at) then
			best, at = pair[2], where
		end
	end
	return best
end

function ns.SpellSchool(spellID)
	if not ns.Finite(spellID) then
		return nil
	end
	local known = schools[spellID]
	if known ~= nil then
		return known or nil
	end
	local entry = type(ns.CombatSpells) == "table" and ns.CombatSpells[spellID] or nil
	local school = type(entry) == "table" and FromMask(entry.school) or nil
	if school == nil then
		local api = C_Spell
		local read = type(api) == "table" and api.GetSpellDescription or nil
		if type(read) ~= "function" then
			schools[spellID] = false
			return nil
		end
		local ok, text = pcall(read, spellID)
		if not ok or ns.IsSecret(text) or type(text) ~= "string" or text == "" then
			return nil
		end
		school = FromText(text)
	end
	schools[spellID] = school or false
	return school
end

local function Texture(owner, layer, sub)
	local texture = owner:CreateTexture(nil, layer, nil, math.max(-8, math.min(7, sub)))
	ns.Own[texture] = true
	texture:Hide()
	return texture
end

local function Layer(fill)
	local ok, layer, sub = pcall(fill.GetDrawLayer, fill)
	if ok and not ns.IsSecret(layer) and not ns.IsSecret(sub) and type(layer) == "string" and type(sub) == "number" then
		return layer, sub
	end
	return "ARTWORK", 0
end

local function Ramp(texture, left, right)
	if not pcall(texture.SetTexture, texture, K.RAMP, "CLAMP", "CLAMP") then
		texture:SetTexture(K.RAMP)
	end
	texture:SetTexCoord(left, right, 0, 1)
end

local function Place(band)
	local unit = ns.Pixels(band.owner, 1)
	if band.unit == unit then
		return
	end
	band.unit = unit
	local fill, spark, bloom = band.fill, band.spark, band.bloom
	spark:ClearAllPoints()
	spark:SetPoint("TOP", fill, "TOPRIGHT", 0, K.PROUD * unit)
	spark:SetPoint("BOTTOM", fill, "BOTTOMRIGHT", 0, -K.PROUD * unit)
	spark:SetWidth(K.SPARK * unit)
	bloom:ClearAllPoints()
	bloom:SetPoint("TOPLEFT", spark, "TOPLEFT", -K.BLOOM * unit, K.BLOOM * unit)
	bloom:SetPoint("BOTTOMRIGHT", spark, "BOTTOMRIGHT", K.BLOOM * unit, -K.BLOOM * unit)
end

function ns.BandMake(owner, fill)
	if ns.Forbidden(owner) or fill == nil or ns.IsSecret(fill) then
		return nil
	end
	local ok, band = pcall(function()
		local layer, sub = Layer(fill)
		local made = { owner = owner, fill = fill, shown = false, key = false }
		made.base = Texture(owner, layer, sub + 1)
		made.base:SetColorTexture(1, 1, 1, 1)
		made.mid = Texture(owner, layer, sub + 2)
		Ramp(made.mid, 0, 1 / K.MAIN)
		made.tip = Texture(owner, layer, sub + 3)
		Ramp(made.tip, -K.MAIN / (1 - K.MAIN), 1)
		for _, texture in ipairs({ made.base, made.mid, made.tip }) do
			texture:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, 0)
			texture:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
		end
		made.bloom = Texture(owner, layer, sub + 4)
		made.bloom:SetTexture(K.GLOW)
		made.spark = Texture(owner, layer, sub + 5)
		made.spark:SetColorTexture(1, 1, 1, 1)
		made.parts = { made.base, made.mid, made.tip, made.bloom, made.spark }
		Place(made)
		return made
	end)
	if ok and type(band) == "table" then
		return band
	end
	return nil
end

function ns.BandShow(band, on)
	if band == nil then
		return
	end
	on = on and true or false
	if band.shown == on then
		return
	end
	band.shown = on
	band.base:SetShown(on)
	band.mid:SetShown(on)
	band.tip:SetShown(on)
	local lit = on and band.lit == true
	band.spark:SetShown(lit)
	band.bloom:SetShown(lit)
end

function ns.BandPaint(band, pal)
	if band == nil then
		return false
	end
	if pal == nil then
		ns.BandShow(band, false)
		return false
	end
	Place(band)
	if band.key ~= pal.key then
		band.key = pal.key
		band.base:SetVertexColor(pal.deep[1], pal.deep[2], pal.deep[3], 1)
		band.mid:SetVertexColor(pal.main[1], pal.main[2], pal.main[3], 1)
		band.tip:SetVertexColor(pal.tip[1], pal.tip[2], pal.tip[3], 1)
		band.lit = pal.spark ~= nil
		if band.lit then
			band.spark:SetVertexColor(pal.spark[1], pal.spark[2], pal.spark[3], 1)
			band.bloom:SetVertexColor(pal.bloom[1], pal.bloom[2], pal.bloom[3], 1)
		end
		band.shown = nil
	end
	ns.BandShow(band, true)
	return true
end

function ns.BandDim(band, value, dimmed, full)
	if band == nil then
		return
	end
	if ns.IsSecret(value) then
		band.alpha = nil
		for _, texture in ipairs(band.parts) do
			if not (texture.SetAlphaFromBoolean and pcall(texture.SetAlphaFromBoolean, texture, value, dimmed, full)) then
				texture:SetAlpha(full)
			end
		end
		return
	end
	local alpha = value and dimmed or full
	if band.alpha ~= alpha then
		band.alpha = alpha
		for _, texture in ipairs(band.parts) do
			texture:SetAlpha(alpha)
		end
	end
end
