local _, ns = ...

local KEY = "trackers"
local ATLAS = "UI-HUD-ActionBar-Proc-Loop-Flipbook"
local START_ATLAS = "UI-HUD-ActionBar-Proc-Start-Flipbook"
local START_SIZE, START_SECONDS = 150 / 45, 0.7
local SCALE = 1.4
local GOLD = { 1, 0.82, 0 }
local SOFT = { RING = 1, RING_ALPHA = 0.5, HALO = 10, HALO_ALPHA = 0.6, LOW = 0.4, HIGH = 0.85, SECONDS = 1.8, EDGE = 0.25,
	FILE = "Interface\\AddOns\\FlatUI\\Media\\Shadow.tga" }
local REFUSED = "Proc glow: the game refused a call on an action button in a fight. The border is drawn without the glow."

local users = setmetatable({}, { __mode = "k" })
local glows = setmetatable({}, { __mode = "k" })
local pending = setmetatable({}, { __mode = "k" })
local gameAlert = setmetatable({}, { __mode = "k" })
local drawn = setmetatable({}, { __mode = "k" })
local ownGame = setmetatable({}, { __mode = "k" })

local function Plain(value, kind)
	return type(value) == kind and not ns.IsSecret(value)
end

local function Note(text)
	ns.Note(ns.Installed(KEY) and KEY or "actionbars", text)
end

local function Mark(button, r, g, b)
	if type(ns.SetButtonMark) ~= "function" then
		return false
	end
	return ns.SetButtonMark(button, "proc", r, g, b)
end

local function Style()
	return ns.Get(KEY .. ".glowStyle") == "game" and "game" or "soft"
end

local function LookOf(made)
	if Style() == "game" and made.textured then
		return "game"
	end
	if made.soft then
		return "soft"
	end
	return made.textured and "game" or nil
end

local function Refused()
	Note(REFUSED)
end

local ROWS, COLUMNS, FRAMES, SECONDS = 6, 5, 30, 1

local function ParentOf(button)
	if type(ns.ButtonIsOwn) == "function" and ns.ButtonIsOwn(button) then
		return button
	end
	local ok, parent = pcall(button.GetParent, button)
	if ok and Plain(parent, "table") then
		return parent
	end
	return UIParent
end

local function Cell(texture, box, index)
	local column, row = index % COLUMNS, math.floor(index / COLUMNS)
	local width, height = (box.right - box.left) / COLUMNS, (box.bottom - box.top) / ROWS
	texture:SetTexCoord(box.left + column * width, box.left + (column + 1) * width, box.top + row * height, box.top + (row + 1) * height)
end

local FADE_OUT = 0.2

local function Stopped(made)
	made.fadeLeft = nil
	if made.unmark then
		made.unmark = nil
		if users[made.button] == nil then
			Mark(made.button, nil)
			drawn[made.button] = nil
		end
	end
	if made.time then
		made.shown = nil
		made.time:Hide()
	end
	made.mark = nil
	if not pcall(function()
		made.frame:SetScript("OnUpdate", nil)
		made.frame:SetAlpha(0)
		made.alpha = 0
		if made.soft then
			made.soft.pulse:Pause()
		end
	end) then
		Refused()
	end
end

local TIME_SPOTS = { TOPLEFT = { 2, -2, "LEFT" }, TOPRIGHT = { -2, -2, "RIGHT" }, BOTTOMLEFT = { 2, 2, "LEFT" }, BOTTOMRIGHT = { -2, 2, "RIGHT" } }
local TIME_CORNERS = { "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }
local TIME_TAKES = {
	topright = { TOPRIGHT = true }, topleft = { TOPLEFT = true }, top = { TOPLEFT = true, TOPRIGHT = true },
	bottomright = { BOTTOMRIGHT = true }, bottomleft = { BOTTOMLEFT = true }, bottom = { BOTTOMLEFT = true, BOTTOMRIGHT = true },
}
local TIME_LAST, TIME_GROW = 2, 1.15

local function TextOn(made)
	if not ns.Enabled("actionbars") then
		return false
	end
	if type(ns.ButtonIsOn) ~= "function" then
		return true
	end
	local ok, on = pcall(ns.ButtonIsOn, made.button)
	return ok and on == true
end

local function Corner(hot, name, count)
	local takes = { TIME_TAKES[hot] or {}, TIME_TAKES[count] or {}, TIME_TAKES[name] or {} }
	for tier = #takes, 1, -1 do
		for _, corner in ipairs(TIME_CORNERS) do
			local taken = false
			for index = 1, tier do
				taken = taken or takes[index][corner] == true
			end
			if not taken then
				return corner
			end
		end
	end
	return TIME_CORNERS[1]
end

local function Place(made)
	local text = made.time
	local hot, name, count = "topright", "bottom", "bottomright"
	if TextOn(made) then
		hot, name, count = ns.Get("actionbars.hotkeyPoint"), ns.Get("actionbars.namePoint"), ns.Get("actionbars.countPoint")
	end
	local key = ("%s:%s:%s"):format(tostring(hot), tostring(name), tostring(count))
	if made.timeAt == key then
		return
	end
	local corner = Corner(hot, name, count)
	local spot = TIME_SPOTS[corner]
	if pcall(function()
		text:ClearAllPoints()
		text:SetPoint(corner, made.button, corner, spot[1], spot[2])
		text:SetJustifyH(spot[3])
	end) then
		made.timeAt = key
	end
end

local function Look(made, last)
	local on = TextOn(made)
	local size = on and tonumber(ns.Get("actionbars.hotkeySize")) or 100
	local flags = on and type(ns.OutlineFlags) == "function" and ns.OutlineFlags(ns.Get("actionbars.textOutline")) or nil
	ns.TextStyle(made.time, { percent = size * (last and TIME_GROW or 1), flags = flags })
end

local function Count(made, seconds)
	local text = made.time
	if not text then
		return
	end
	made.timeClock = (made.timeClock or 0) - seconds
	if made.timeClock > 0 then
		return
	end
	made.timeClock = 0.1
	if made.fadeLeft and made.shown then
		return
	end
	local mark, left = made.mark, nil
	if type(mark) == "table" and type(mark[5]) == "table" and type(ns.ProcEnds) == "function" and ns.Get(KEY .. ".glowTime") == true then
		local ok, ends = pcall(ns.ProcEnds, mark[5])
		local okNow, now = pcall(GetTime)
		if ok and okNow and Plain(ends, "number") and Plain(now, "number") then
			left = ends - now
		end
	end
	if not (left and left > 0) then
		if made.shown then
			made.shown = nil
			text:Hide()
		end
		return
	end
	local n = math.ceil(left)
	local last = n <= TIME_LAST
	if last then
		text:SetTextColor(1, 1, 1)
	else
		text:SetTextColor(mark[1], mark[2], mark[3])
	end
	if made.shown ~= n then
		if made.shown == nil then
			Place(made)
		end
		Look(made, last)
		made.shown = n
		text:SetText(n)
		text:Show()
	end
end

local function Tick(made, seconds)
	made.clock = made.clock + seconds
	local ok, visible = pcall(made.button.IsVisible, made.button)
	local wanted = ok and visible == true and 1 or 0
	local left = made.fadeLeft
	if left then
		left = left - seconds
		if left <= 0 then
			Stopped(made)
			return
		end
		made.fadeLeft = left
		wanted = wanted * left / FADE_OUT
	end
	if made.alpha ~= wanted then
		made.alpha = wanted
		made.frame:SetAlpha(wanted)
	end
	Count(made, seconds)
	if wanted <= 0 or made.look ~= "game" then
		return
	end
	local start = made.start
	if start and made.clock < START_SECONDS then
		if made.bursting ~= true then
			made.bursting = true
			start:SetAlpha(1)
			made.texture:SetAlpha(0)
		end
		Cell(start, made.startBox, math.min(FRAMES - 1, math.floor(made.clock / START_SECONDS * FRAMES)))
		return
	end
	if made.bursting ~= false then
		made.bursting = false
		if start then
			start:SetAlpha(0)
		end
		made.texture:SetAlpha(1)
	end
	local clock = made.clock - (start and START_SECONDS or 0)
	Cell(made.texture, made, math.floor((clock % SECONDS) / SECONDS * FRAMES))
end

local function AtlasBox(name)
	if not (C_Texture and C_Texture.GetAtlasInfo) then
		return nil
	end
	local asked, info = pcall(C_Texture.GetAtlasInfo, name)
	if not (asked and Plain(info, "table")) then
		return nil
	end
	local box = { left = 0, right = 1, top = 0, bottom = 1 }
	for key, field in pairs({ left = "leftTexCoord", right = "rightTexCoord", top = "topTexCoord", bottom = "bottomTexCoord" }) do
		if Plain(info[field], "number") then
			box[key] = info[field]
		end
	end
	return box
end

local function Halo(frame, spill)
	local e, pieces = SOFT.EDGE, {}
	local function Piece(left, right, top, bottom)
		local texture = frame:CreateTexture(nil, "ARTWORK", nil, 0)
		ns.Own[texture] = true
		texture:SetTexture(SOFT.FILE)
		texture:SetTexCoord(left, right, top, bottom)
		pieces[#pieces + 1] = texture
		return texture
	end
	for _, side in ipairs({
		{ "BOTTOMLEFT", "TOPLEFT", "BOTTOMRIGHT", "TOPRIGHT", e, 1 - e, 0, e, "SetHeight" },
		{ "TOPLEFT", "BOTTOMLEFT", "TOPRIGHT", "BOTTOMRIGHT", e, 1 - e, 1 - e, 1, "SetHeight" },
		{ "TOPRIGHT", "TOPLEFT", "BOTTOMRIGHT", "BOTTOMLEFT", 0, e, e, 1 - e, "SetWidth" },
		{ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT", 1 - e, 1, e, 1 - e, "SetWidth" },
	}) do
		local piece = Piece(side[5], side[6], side[7], side[8])
		piece:SetPoint(side[1], frame, side[2], 0, 0)
		piece:SetPoint(side[3], frame, side[4], 0, 0)
		piece[side[9]](piece, spill)
	end
	for _, corner in ipairs({
		{ "BOTTOMRIGHT", "TOPLEFT", 0, e, 0, e }, { "BOTTOMLEFT", "TOPRIGHT", 1 - e, 1, 0, e },
		{ "TOPRIGHT", "BOTTOMLEFT", 0, e, 1 - e, 1 }, { "TOPLEFT", "BOTTOMRIGHT", 1 - e, 1, 1 - e, 1 },
	}) do
		local piece = Piece(corner[3], corner[4], corner[5], corner[6])
		piece:SetPoint(corner[1], frame, corner[2], 0, 0)
		piece:SetSize(spill, spill)
	end
	return pieces
end

function ns.ProcGlowTint(look, r, g, b)
	if type(look) ~= "table" or (look.r == r and look.g == g and look.b == b) then
		return
	end
	look.r, look.g, look.b = r, g, b
	if look.ring then
		ns.SetOutlineColour(look.ring, r, g, b)
	end
	for _, piece in ipairs(look.halo) do
		piece:SetVertexColor(r, g, b, SOFT.HALO_ALPHA)
	end
end

function ns.ProcGlowSoftFit(look)
	if type(look) ~= "table" or type(look.halo) ~= "table" or not look.frame then
		return
	end
	local spill = ns.Pixels(look.frame, SOFT.HALO)
	if look.spill == spill then
		return
	end
	look.spill = spill
	for index, piece in ipairs(look.halo) do
		if index <= 2 then
			piece:SetHeight(spill)
		elseif index <= 4 then
			piece:SetWidth(spill)
		else
			piece:SetSize(spill, spill)
		end
	end
end

function ns.ProcGlowSoft(parent, anchor)
	local frame = CreateFrame("Frame", nil, parent)
	ns.Own[frame] = true
	frame:SetAllPoints(anchor)
	frame:SetAlpha(0)
	local look = { frame = frame, high = SOFT.HIGH }
	look.ring = ns.Outline(frame, frame)
	if look.ring then
		ns.SetOutline(look.ring, true, false)
		ns.SetOutlineThickness(look.ring, SOFT.RING)
		ns.SetOutlineAlpha(look.ring, SOFT.RING_ALPHA, nil)
	end
	look.spill = ns.Pixels(frame, SOFT.HALO)
	look.halo = Halo(frame, look.spill)
	local pulse = frame:CreateAnimationGroup()
	local breathe = pulse:CreateAnimation("Alpha")
	breathe:SetFromAlpha(SOFT.LOW)
	breathe:SetToAlpha(SOFT.HIGH)
	breathe:SetDuration(SOFT.SECONDS)
	breathe:SetSmoothing("IN_OUT")
	pulse:SetLooping("BOUNCE")
	look.pulse = pulse
	ns.ProcGlowTint(look, GOLD[1], GOLD[2], GOLD[3])
	return look
end

local function Fit(made)
	local ok, w, h = pcall(made.button.GetSize, made.button)
	if not (ok and Plain(w, "number") and Plain(h, "number") and w > 0 and h > 0) or (made.width == w and made.height == h) then
		return
	end
	made.width, made.height = w, h
	made.frame:SetSize(w * SCALE, h * SCALE)
	if made.start then
		made.start:SetSize(w * START_SIZE, h * START_SIZE)
	end
end

local function MakeGlow(button)
	local width, height = 36, 36
	local frame = CreateFrame("Frame", nil, ParentOf(button))
	frame:SetSize(width * SCALE, height * SCALE)
	frame:SetPoint("CENTER", button, "CENTER", 0, 0)
	local okLevel, level = pcall(button.GetFrameLevel, button)
	if okLevel and Plain(level, "number") then
		frame:SetFrameLevel(level + 10)
	end
	local made = { frame = frame, button = button, clock = 0, alpha = 0, plays = 0, stops = 0, left = 0, right = 1, top = 0, bottom = 1 }
	local atlas = false
	if C_Texture and C_Texture.GetAtlasInfo then
		local asked, info = pcall(C_Texture.GetAtlasInfo, ATLAS)
		atlas = asked and info ~= nil
		if atlas and Plain(info, "table") then
			for key, field in pairs({ left = "leftTexCoord", right = "rightTexCoord", top = "topTexCoord", bottom = "bottomTexCoord" }) do
				if Plain(info[field], "number") then
					made[key] = info[field]
				end
			end
		end
	end
	if atlas then
		local texture = frame:CreateTexture(nil, "ARTWORK", nil, 0)
		texture:SetAllPoints(frame)
		if pcall(texture.SetAtlas, texture, ATLAS) then
			made.texture, made.textured = texture, true
			texture:SetAlpha(0)
		else
			texture:Hide()
		end
	end
	local box = made.textured and AtlasBox(START_ATLAS)
	if box then
		local start = frame:CreateTexture(nil, "ARTWORK", nil, 1)
		start:SetPoint("CENTER", frame, "CENTER", 0, 0)
		start:SetSize(width * START_SIZE, height * START_SIZE)
		if pcall(start.SetAtlas, start, START_ATLAS) then
			start:SetAlpha(0)
			made.start, made.startBox = start, box
		else
			start:Hide()
		end
	end
	local fine, soft = pcall(ns.ProcGlowSoft, frame, button)
	if fine and type(soft) == "table" then
		made.soft = soft
	end
	local time = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	ns.Own[time] = true
	time:Hide()
	made.time = time
	Fit(made)
	Place(made)
	made.step = function(_, seconds)
		Tick(made, seconds)
	end
	frame:SetAlpha(0)
	frame:Show()
	return made
end

local function SetLook(made, look, carry)
	made.look, made.bursting = look, nil
	local soft = made.soft
	if look == "text" then
		if made.texture then
			made.texture:SetAlpha(0)
		end
		if made.start then
			made.start:SetAlpha(0)
		end
	end
	if look == "soft" then
		if made.texture then
			made.texture:SetAlpha(0)
		end
		if made.start then
			made.start:SetAlpha(0)
		end
		ns.ProcGlowSoftFit(soft)
		soft.frame:SetAlpha(1)
		if not carry then
			soft.pulse:Stop()
		end
		soft.pulse:Play()
	elseif soft then
		soft.pulse:Stop()
		soft.frame:SetAlpha(0)
	end
end

local function Play(made, carry)
	local look = made.textOnly and "text" or LookOf(made)
	if made.playing then
		if look and look ~= made.look and not pcall(SetLook, made, look, true) then
			Refused()
		end
		return
	end
	if not look then
		return
	end
	made.unmark = nil
	made.timeClock = 0
	if made.fadeLeft then
		made.fadeLeft = nil
		carry = true
	end
	made.playing = true
	made.plays = made.plays + 1
	made.alpha = 1
	made.clock = carry and math.max(made.clock, START_SECONDS) or 0
	if not pcall(function()
		Fit(made)
		SetLook(made, look, carry)
		made.frame:SetAlpha(1)
		made.frame:SetScript("OnUpdate", made.step)
		Tick(made, 0)
	end) then
		Refused()
	end
end

local function Halt(made, now)
	if not made.playing then
		if now and made.fadeLeft then
			Stopped(made)
		end
		return
	end
	made.playing = false
	made.stops = made.stops + 1
	if now then
		Stopped(made)
	else
		made.fadeLeft = FADE_OUT
	end
end

local Refresh

local function Want(button)
	if glows[button] ~= nil or pending[button] then
		return
	end
	pending[button] = true
	ns.OutOfCombat(function()
		pending[button] = nil
		if glows[button] ~= nil then
			return
		end
		local ok, made = pcall(MakeGlow, button)
		if ok then
			glows[button] = made
		else
			glows[button] = false
			Note("Proc glow: a button could not take the glow frame. " .. tostring(made))
		end
		Refresh(button)
	end)
end

Refresh = function(button, carry)
	local list, first = users[button], nil
	for _, mark in pairs(list or {}) do
		if first == nil or mark[4] < first[4] then
			first = mark
		end
	end
	local made = glows[button]
	if made and (first ~= nil or ownGame[button]) then
		made.mark = first
	end
	if first == nil and made and (made.playing or made.fadeLeft) and not ownGame[button] then
		made.unmark = true
		Halt(made)
		return
	end
	local markOnly = first ~= nil and first.textOnly == true
	if made then
		made.textOnly = markOnly and not ownGame[button]
	end
	if first == nil or markOnly then
		Mark(button, nil)
		drawn[button] = nil
		if first == nil and not ownGame[button] then
			if made then
				Halt(made)
			end
			return
		end
	else
		drawn[button] = Mark(button, first[1], first[2], first[3]) or nil
	end
	if gameAlert[button] then
		if made then
			Halt(made, true)
		end
	elseif made then
		if made.soft then
			local colour = (not markOnly and first) or GOLD
			ns.ProcGlowTint(made.soft, colour[1], colour[2], colour[3])
		end
		Play(made, carry)
	elseif made == nil then
		Want(button)
	end
end

function ns.ProcGlowOwn(button, on)
	if not Plain(button, "table") then
		return
	end
	local now = on == true or nil
	if ownGame[button] == now then
		return
	end
	ownGame[button] = now
	if now or glows[button] ~= nil then
		Refresh(button)
	end
end

ns.ButtonGlowKit = { users = users, glows = glows, drawn = drawn, gameAlert = gameAlert, Refresh = Refresh, Play = Play, Want = Want, LookOf = LookOf, GOLD = GOLD }
