local _, ns = ...

local MEDIA = "Interface\\AddOns\\FlatUI\\Media\\"
local STAR, GLOW = MEDIA .. "Star.tga", MEDIA .. "Glow.tga"
local PATH = "general.selfSparkle"
local MODES = { always = true, rest = true }
local COLOURS = { white = { 0.8, 0.9, 1 }, gold = { 1, 0.8, 0.32 } }
local WHITEN = 0.35
local HEIGHTS = { Gnome = 1, Goblin = 1.2, Dwarf = 1.35, Scourge = 1.75, Human = 1.85, Orc = 1.9, BloodElf = 1.9, Troll = 2.1, Pandaren = 2.1,
	NightElf = 2.2, Worgen = 2.2, Draenei = 2.25, Tauren = 2.45 }
local HEIGHT, MOUNT = 1.85, 1.3
local LENS, TILT = 0.87, math.rad(20)
local NEAR = 1.2
local PLACES = {
	feet = { wide = 0.45, deep = 0.45, high = 0.55, bias = 1.8, rise = 0.2 },
	around = { wide = 0.38, deep = 0.2, high = 1.05, bias = 1, rise = 0.15 },
}
local LIFE, LIFE_SPREAD = 1.15, 0.75
local STAR_SIZE, SMALLEST, LARGEST = 0.17, 5, 72
local GLOW_SIZE, GLOW_ALPHA = 2.2, 0.35
local STILL_ALPHA = 0.75
local SAMPLE = 4
local SHOULDER_EVERY = 1
local GAP = 0.5
local EVENTS = { "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }

local frame, listener
local stars = {}
local broken
local sampleUntil
local fighting = false
local still
local drawnAt
local shoulder, shoulderAt = 0, -math.huge
local look = { place = PLACES.feet, r = 1, g = 1, b = 1, amount = 12, size = 1, fit = 1, height = HEIGHT }
local Stop

local function Fail(err)
	if broken then
		return
	end
	broken = tostring(err)
	pcall(Stop)
	geterrorhandler()(err)
end

local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b = pcall(fn, ...)
	if ok and not ns.IsSecret(a) and not ns.IsSecret(b) then
		return a, b
	end
	return nil
end

local function Mode()
	local mode = ns.Enabled("sparkles") and ns.Get(PATH) or nil
	return MODES[mode] and mode or nil
end

local function InFight()
	local value = Ask(_G.UnitAffectingCombat, "player")
	if type(value) == "boolean" then
		return value
	end
	return InCombatLockdown() == true
end

local function Number(path, low, high, fallback)
	local value = ns.Get(path)
	if not ns.Finite(value) then
		return fallback
	end
	return math.max(low, math.min(high, value))
end

local function Paint(star)
	star.art:SetVertexColor(look.r, look.g, look.b, 1)
	star.glow:SetVertexColor(look.r, look.g, look.b, 1)
end

local function Read()
	local place = PLACES[ns.Get(PATH .. "Place")] or PLACES.feet
	if place ~= look.place then
		look.place = place
		still = nil
		drawnAt = nil
	end
	local pick = ns.Get(PATH .. "Colour")
	local r, g, b
	if pick == "class" then
		r, g, b = ns.ClassColour()
		if ns.Finite(r) and ns.Finite(g) and ns.Finite(b) then
			r, g, b = r + (1 - r) * WHITEN, g + (1 - g) * WHITEN, b + (1 - b) * WHITEN
		end
	end
	if not (ns.Finite(r) and ns.Finite(g) and ns.Finite(b)) then
		local colour = COLOURS[pick] or COLOURS.white
		r, g, b = colour[1], colour[2], colour[3]
	end
	look.r, look.g, look.b = r, g, b
	look.amount = math.floor(Number(PATH .. "Amount", 4, 24, 12) + 0.5)
	look.size = Number(PATH .. "Size", 50, 200, 100) / 100
	look.fit = Number(PATH .. "Fit", 50, 150, 100) / 100
	local _, race = Ask(_G.UnitRace, "player")
	look.height = type(race) == "string" and HEIGHTS[race] or HEIGHT
	for _, star in ipairs(stars) do
		Paint(star)
	end
end

local function Make()
	if frame then
		return frame
	end
	frame = CreateFrame("Frame", nil, UIParent)
	ns.Own[frame] = true
	frame:SetFrameStrata("BACKGROUND")
	frame:SetFrameLevel(1)
	frame:EnableMouse(false)
	frame:SetAllPoints(UIParent)
	frame:Hide()
	return frame
end

local function Texture(file, layer)
	local art = frame:CreateTexture(nil, layer, nil, 0)
	ns.Own[art] = true
	art:SetTexture(file)
	art:SetBlendMode("ADD")
	pcall(art.SetSnapToPixelGrid, art, false)
	pcall(art.SetTexelSnappingBias, art, 0)
	art:Hide()
	return art
end

local function Seed(star, now, fresh)
	local place = look.place
	local angle = math.random() * 2 * math.pi
	local reach = math.sqrt(math.random())
	star.gx = math.cos(angle) * reach * place.wide
	star.gz = math.sin(angle) * reach * place.deep
	star.up = place.high * math.random() ^ place.bias
	star.scale = 0.6 + 0.4 * math.random()
	star.turn = (math.random() < 0.5 and -1 or 1) * (0.5 + math.random()) * math.pi / 2
	star.phase = math.random() * 2 * math.pi
	star.life = LIFE + LIFE_SPREAD * math.random()
	star.born = fresh and now - star.life * math.random() or now
end

local function Count(now)
	for index = 1, math.max(look.amount, #stars) do
		local star = stars[index]
		if index <= look.amount then
			if not star then
				star = { glow = Texture(GLOW, "BACKGROUND"), art = Texture(STAR, "ARTWORK") }
				stars[index] = star
				Paint(star)
				Seed(star, now, true)
			end
		elseif star then
			star.art:Hide()
			star.glow:Hide()
		end
	end
end

local function HideStars()
	for _, star in ipairs(stars) do
		star.art:Hide()
		star.glow:Hide()
	end
end

local function Height()
	local height = look.height
	if Ask(_G.IsMounted) == true then
		height = height + MOUNT
	end
	return height * look.fit
end

local function Shoulder(now)
	if now - shoulderAt < SHOULDER_EVERY then
		return shoulder
	end
	shoulderAt = now
	shoulder = 0
	local cvar = _G.C_CVar
	if type(cvar) ~= "table" or ns.IsSecret(cvar) or Ask(cvar.GetCVar, "CameraKeepCharacterCentered") == "1" then
		return shoulder
	end
	local text = Ask(cvar.GetCVar, "test_cameraOverShoulder")
	local value = type(text) == "string" and tonumber(text) or nil
	if ns.Finite(value) then
		shoulder = value
	end
	return shoulder
end

local function View()
	local ui = UIParent
	local scale = Ask(ui.GetEffectiveScale, ui)
	if not ns.Finite(scale) or scale <= 0 then
		return nil
	end
	local world = _G.WorldFrame
	if world and not ns.Forbidden(world) then
		local own = Ask(world.GetEffectiveScale, world)
		local x, y = Ask(world.GetCenter, world)
		local high = Ask(world.GetHeight, world)
		if ns.Finite(own) and ns.Finite(x) and ns.Finite(y) and ns.Finite(high) and high > 0 then
			return x * own / scale, y * own / scale, high * own / scale
		end
	end
	local x, y = Ask(ui.GetCenter, ui)
	local high = Ask(ui.GetHeight, ui)
	if ns.Finite(x) and ns.Finite(y) and ns.Finite(high) and high > 0 then
		return x, y, high
	end
	return nil
end

local function Shine(t)
	if t < 0.2 then
		return t / 0.2
	end
	local left = (1 - t) / 0.8
	return left * left
end

local function Grow(t)
	if t < 0.3 then
		return 0.55 + 0.45 * (t / 0.3)
	end
	return 1 - 0.3 * ((t - 0.3) / 0.7)
end

local function Wanted(now)
	if sampleUntil then
		if now < sampleUntil then
			return true
		end
		sampleUntil = nil
	end
	local mode = Mode()
	return mode == "always" or (mode == "rest" and not fighting)
end

local function Draw(now)
	if not Wanted(now) then
		Stop()
		return
	end
	local zoom = Ask(_G.GetCameraZoom)
	local cx, cy, high = View()
	if not ns.Finite(zoom) or zoom < NEAR or not cx then
		HideStars()
		return
	end
	local motion = ns.Motion
	local level = motion and motion.Level() or "full"
	local fresh = not drawnAt or now - drawnAt > GAP
	drawnAt = now
	local height = Height()
	local per = LENS * high / (zoom + height * math.sin(TILT))
	local fx = cx - Shoulder(now) * per
	local fy = cy - height * math.cos(TILT) * per
	local rise = motion and motion.Amount(1) or 1
	local calm = motion and motion.Time(1) or 1
	local stretch = ns.Finite(calm) and calm > 0 and calm or 1
	if level == "off" then
		if not still then
			for _, star in ipairs(stars) do
				Seed(star, now, false)
			end
			still = true
		end
	else
		fresh = fresh or still == true
		still = nil
	end
	for index = 1, look.amount do
		local star = stars[index]
		if star then
			local t, shine, grow, turn = 0, STILL_ALPHA, 0.85, 0
			if level ~= "off" then
				if fresh then
					Seed(star, now, true)
				end
				t = (now - star.born) / (star.life * stretch)
				if not ns.Finite(t) or t < 0 then
					Seed(star, now, true)
				elseif t >= 1 then
					local left = t - math.floor(t)
					Seed(star, now, false)
					star.born = now - left * star.life * stretch
				end
				t = math.max(0, math.min(0.999, (now - star.born) / (star.life * stretch)))
				shine = Shine(t)
				if level == "full" then
					shine = shine * (0.8 + 0.2 * math.sin(t * 14 + star.phase))
				end
				grow = Grow(t)
				turn = star.turn * t * rise
			end
			local up = star.up + look.place.rise * t * rise
			local x = fx + star.gx * height * per
			local y = fy + (up * math.cos(TILT) - star.gz * math.sin(TILT)) * height * per
			local size = math.max(SMALLEST, math.min(LARGEST, STAR_SIZE * height * per * star.scale * look.size)) * grow
			local art, glow = star.art, star.glow
			art:ClearAllPoints()
			art:SetPoint("CENTER", frame, "BOTTOMLEFT", x, y)
			art:SetSize(size, size)
			art:SetAlpha(math.max(0, math.min(1, shine)))
			pcall(art.SetRotation, art, turn)
			glow:ClearAllPoints()
			glow:SetPoint("CENTER", frame, "BOTTOMLEFT", x, y)
			glow:SetSize(size * GLOW_SIZE, size * GLOW_SIZE)
			glow:SetAlpha(math.max(0, math.min(1, shine * GLOW_ALPHA)))
			art:Show()
			glow:Show()
		end
	end
end

local function Step()
	local now = GetTime()
	if not ns.Finite(now) then
		return
	end
	local ok, err = pcall(Draw, now)
	if not ok then
		Fail(err)
	end
end

Stop = function()
	still = nil
	drawnAt = nil
	if frame then
		frame:SetScript("OnUpdate", nil)
		frame:Hide()
	end
	HideStars()
end

local function Start()
	local now = GetTime()
	if broken or not ns.Finite(now) or not Wanted(now) then
		Stop()
		return
	end
	Make()
	Read()
	Count(now)
	frame:Show()
	frame:SetScript("OnUpdate", Step)
end

local function Listen()
	if listener then
		return
	end
	listener = CreateFrame("Frame")
	ns.Own[listener] = true
	for _, event in ipairs(EVENTS) do
		pcall(listener.RegisterEvent, listener, event)
	end
	listener:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then
			fighting = true
		elseif event == "PLAYER_REGEN_ENABLED" then
			fighting = false
		else
			fighting = InFight()
		end
		local ok, err = pcall(Start)
		if not ok then
			Fail(err)
		end
	end)
end

function ns.SelfSparkleChanged()
	if broken then
		return
	end
	local ok, err = pcall(function()
		if Mode() then
			fighting = InFight()
			Listen()
		end
		Start()
	end)
	if not ok then
		Fail(err)
	end
end

function ns.SelfSparkleSample()
	if broken or InFight() then
		return false
	end
	local zoom = Ask(_G.GetCameraZoom)
	if not ns.Finite(zoom) or zoom < NEAR then
		return false
	end
	local now = GetTime()
	if not ns.Finite(now) then
		return false
	end
	sampleUntil = now + SAMPLE
	local ok, err = pcall(Start)
	if not ok then
		Fail(err)
		return false
	end
	return frame ~= nil and frame:IsShown() == true
end

function ns.SelfSparkleStatus()
	if broken then
		return "Sparkles on your character: stopped. " .. broken
	end
	local mode = Mode()
	if mode == "always" then
		return "Sparkles on your character: on."
	elseif mode == "rest" then
		return "Sparkles on your character: on, out of combat."
	end
	return nil
end
