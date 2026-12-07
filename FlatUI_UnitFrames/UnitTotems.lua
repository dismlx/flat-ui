local _, ns = ...

local X = ns.UnitFrameExtra
local KEY = "unitframes"
local PART = "Totem bar"
local MOVER = "FlatUITotems"
local ORDER = { 2, 1, 3, 4 }
local SAMPLES = {
	[1] = { icon = "Interface\\Icons\\Spell_Fire_SearingTotem", length = 42 },
	[2] = { icon = "Interface\\Icons\\Spell_Nature_EarthBindTotem", length = 300 },
	[3] = { icon = "Interface\\Icons\\INV_Spear_04", length = 300 },
	[4] = { icon = "Interface\\Icons\\Spell_Nature_Windfury", length = 300 },
}
local SIZE, SPACING, EMPTY_ALPHA, TICK, CROP = 22, 9, 0.35, 0.1, 0.08
local HANG_X, HANG_Y, FALL_X, FALL_Y, ABOVE = -7.5, 12.5, 110, -125, 5
local FONT = "GameFontHighlightSmall"
local BUTTON = "FlatUITotemButton"
local LINE_WAITS = "Unit frames: Totem bar: a change waits for the end of the fight."
local LINE_BROKEN = "Unit frames: Totem bar: the game did not make the bar's buttons, so the game's totems stay under the player frame until /reload."
local LINE_NO_INFO = "Unit frames: Totem bar: the game gives no totem information, so the game's totems stay under the player frame."
local LINE_STOPPED = "Unit frames: Totem bar: stopped; the game's totems come back when the fight ends."
local LINE_SHOWS = "Unit frames: Totem bar: the game refused to hide its totems, so they show as well."
local FADE_NOTE = "Unit frames: Totem bar stopped. The game refused a change of opacity on a region of a frame."
local TELL_WAITS = "Flat UI: the totem bar changes when the fight ends."
local LENT = "The game's totem frame"
local REFUSED = {
	sweep = "Unit frames: Totem bar: the game refused a sweep from the totem's duration, so a hidden totem shows no sweep.",
	time = "Unit frames: Totem bar: the game refused the time text of a totem, so a hidden totem shows no time.",
	icon = "Unit frames: Totem bar: the game refused the icon of a hidden totem, so it shows the last known icon.",
	presence = "Unit frames: Totem bar: the game refused a part of a hidden totem, so a totem in a slot the game hides is not shown.",
}

local IsSecret, Finite = ns.IsSecret, ns.Finite

local B = { entries = {}, off = {}, later = false, broken = false, noInfo = false, used = false, fight = false, sampling = false, testStart = 0 }

local function Opt(key)
	return ns.Get(KEY .. "." .. key)
end

local function Own(object)
	ns.Own[object] = true
	return object
end

local function Fighting()
	if type(InCombatLockdown) ~= "function" then
		return false
	end
	local ok, value = pcall(InCombatLockdown)
	return not ok or IsSecret(value) or value == true
end

local function Now()
	local ok, now = pcall(GetTime)
	if ok and Finite(now) then
		return now
	end
	return 0
end

local function Shaman()
	if type(UnitClass) ~= "function" then
		return false
	end
	local ok, _, token = pcall(UnitClass, "player")
	return ok and not IsSecret(token) and token == "SHAMAN"
end

local function Asked()
	return ns.Enabled(KEY) and Opt("totemBar") == true and Shaman()
end

local function Wanted()
	return Asked() and not ns.PartStopped(KEY, PART) and not B.broken and not B.noInfo
end

local function Dropped()
	return ns.PartStopped(KEY, PART) or B.broken or B.noInfo or ns.IsStopped(KEY)
end

local function Number(key, fallback, low, high)
	local value = Opt(key)
	if not Finite(value) then
		return fallback
	end
	return math.max(low, math.min(high, value))
end

local function Look()
	local grow = Opt("totemBarGrow")
	if grow ~= "left" and grow ~= "down" and grow ~= "up" then
		grow = "right"
	end
	return Number("totemBarSize", SIZE, 16, 48), Number("totemBarSpacing", SPACING, 0, 20), grow
end

local function TimeHeight()
	if Opt("totemTimer") == false then
		return 0
	end
	local entry, height = B.entries[1], 10
	if entry then
		local ok, _, size = pcall(entry.time.GetFont, entry.time)
		if ok and Finite(size) and size > 0 then
			height = size
		end
	end
	return math.ceil(height) + 2
end

local function LayKey()
	local size, spacing, grow = Look()
	return ("%s:%s:%s:%s"):format(size, spacing, grow, TimeHeight())
end

local function Sampling()
	local TM = ns.TestMode
	return B.sampling and type(TM) == "table" and type(TM.IsOn) == "function" and TM.IsOn() == true
end

local function Try(part, call)
	if B.off[part] then
		return false
	end
	if not pcall(call) then
		B.off[part] = true
		ns.Note(KEY, REFUSED[part])
		return false
	end
	return true
end

local function Tooltip(entry, cover)
	local tip = GameTooltip
	tip:SetOwner(cover, "ANCHOR_BOTTOMRIGHT")
	local shown = type(tip.SetTotem) == "function" and pcall(tip.SetTotem, tip, entry.slot)
	if not shown and not entry.secret then
		local ok, _, name = pcall(GetTotemInfo, entry.slot)
		if ok and not IsSecret(name) and type(name) == "string" and name ~= "" then
			tip:SetText(name)
			shown = true
		end
	end
	local ok, lines = pcall(tip.NumLines, tip)
	if not shown or (ok and Finite(lines) and lines == 0) then
		tip:Hide()
		return
	end
	tip:Show()
end

local function Enter(entry, cover)
	if entry.sample or not (entry.secret or entry.expires) or type(GameTooltip) ~= "table" then
		return
	end
	if not pcall(Tooltip, entry, cover) then
		pcall(GameTooltip.Hide, GameTooltip)
	end
end

local function Leave(cover)
	if type(GameTooltip) ~= "table" then
		return
	end
	local ok, owned = pcall(GameTooltip.IsOwned, GameTooltip, cover)
	if ok and not IsSecret(owned) and owned == true then
		pcall(GameTooltip.Hide, GameTooltip)
	end
end

local function Cover(entry)
	local made, cover = pcall(CreateFrame, "Button", BUTTON .. entry.index, B.panel, "SecureActionButtonTemplate")
	if not made or IsSecret(cover) or type(cover) ~= "table" then
		return nil
	end
	Own(cover)
	local done = pcall(function()
		cover:SetFrameLevel(entry.frame:GetFrameLevel() + 5)
		cover:RegisterForClicks("RightButtonUp")
		cover:SetAttribute("useOnKeyDown", false)
		cover:SetAttribute("type2", "destroytotem")
		cover:SetAttribute("totem-slot", entry.slot)
		cover:SetScript("OnEnter", function(self)
			X.run(PART, Enter, entry, self)
		end)
		cover:SetScript("OnLeave", function(self)
			X.run(PART, Leave, self)
		end)
		cover:EnableMouse(false)
	end)
	if not done then
		pcall(cover.Hide, cover)
		return nil
	end
	return cover
end

local function Entry(index, slot)
	local icon = ns.IconNew(B.panel)
	if not icon then
		return nil
	end
	ns.SetOutline(icon.outline, true, true)
	local frame, cooldown = icon.frame, icon.cooldown
	pcall(cooldown.SetHideCountdownNumbers, cooldown, true)
	pcall(cooldown.SetReverse, cooldown, false)
	local time = ns.OwnText(frame, "OVERLAY", FONT)
	if not time then
		return nil
	end
	time:SetPoint("TOP", frame, "BOTTOM", 0, -2)
	time:SetWordWrap(false)
	pcall(time.SetShadowOffset, time, 1, -1)
	pcall(time.SetShadowColor, time, 0, 0, 0, 1)
	local empty = Own(CreateFrame("Frame", nil, B.panel))
	ns.SetOutline(ns.Outline(empty, empty), true, true)
	empty:SetAlpha(EMPTY_ALPHA)
	empty:Hide()
	local entry = { index = index, slot = slot, frame = frame, texture = icon.texture, cooldown = cooldown, outline = icon.outline, time = time, empty = empty }
	entry.cover = Cover(entry)
	if not entry.cover then
		return nil
	end
	return entry
end

local function Level()
	local frame, level = _G.PlayerFrame, 0
	if frame ~= nil and not IsSecret(frame) and not ns.Forbidden(frame) then
		local ok, got = pcall(frame.GetFrameLevel, frame)
		if ok and Finite(got) then
			level = got
		end
	end
	if B.level ~= level and pcall(B.panel.SetFrameLevel, B.panel, level + ABOVE) then
		B.level = level
	end
end

local function Broke()
	B.broken = true
	for _, entry in ipairs(B.entries) do
		pcall(entry.cover.Hide, entry.cover)
		pcall(entry.frame.Hide, entry.frame)
	end
	if B.panel then
		pcall(B.panel.Hide, B.panel)
	end
	return false
end

local function Build()
	if B.broken then
		return false
	elseif B.panel then
		return true
	elseif Fighting() then
		return false
	end
	local ok = pcall(function()
		local panel = Own(CreateFrame("Frame", nil, UIParent))
		panel:SetFrameStrata("LOW")
		panel:SetSize(1, 1)
		panel:Hide()
		B.panel = panel
		B.ticker = Own(CreateFrame("Frame", nil, panel))
	end)
	if not ok or not B.panel or not B.ticker then
		return Broke()
	end
	Level()
	for index, slot in ipairs(ORDER) do
		local made, entry = pcall(Entry, index, slot)
		if not made or not entry then
			return Broke()
		end
		B.entries[index] = entry
	end
	return true
end

local function Lay()
	local key = LayKey()
	if B.laid == key then
		return false
	end
	local size, spacing, grow = Look()
	local height, count = TimeHeight(), #B.entries
	for index, entry in ipairs(B.entries) do
		local step = (grow == "left" or grow == "up") and count - index or index - 1
		local x, y = 0, 0
		if grow == "right" or grow == "left" then
			x = step * (size + spacing)
		else
			y = -step * (size + height + spacing)
		end
		for _, region in ipairs({ entry.frame, entry.empty, entry.cover }) do
			region:ClearAllPoints()
			region:SetPoint("TOPLEFT", B.panel, "TOPLEFT", x, y)
			region:SetSize(size, size)
		end
	end
	if grow == "right" or grow == "left" then
		B.panel:SetSize(count * size + (count - 1) * spacing, size + height)
	else
		B.panel:SetSize(size, count * (size + height) + (count - 1) * spacing)
	end
	B.laid = key
	return true
end

local function Place()
	local spots = type(ns.Spots) == "function" and ns.Spots() or nil
	local saved = type(spots) == "table" and type(ns.CleanSpot) == "function" and ns.CleanSpot(spots[MOVER]) or nil
	local point = saved and saved.point or "TOPRIGHT"
	local x, y
	if saved and type(ns.MoverSpot) == "function" then
		x, y = ns.MoverSpot(MOVER, point)
	end
	local key, anchor = nil, nil
	if Finite(x) and Finite(y) then
		key = ("spot:%s:%.2f:%.2f"):format(point, x, y)
	else
		anchor = _G.PlayerFrame
		if anchor == nil or IsSecret(anchor) or ns.Forbidden(anchor) then
			anchor = nil
		end
		key = anchor and "player" or "screen"
	end
	Level()
	B.hung = anchor ~= nil
	if B.placed == key then
		return false
	end
	local panel = B.panel
	panel:ClearAllPoints()
	if anchor then
		panel:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", HANG_X, HANG_Y)
	elseif key == "screen" then
		panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", FALL_X, FALL_Y)
	else
		panel:SetPoint(point, UIParent, "BOTTOMLEFT", x, y)
	end
	B.placed = key
	return true
end

local function GameButtons(fn)
	local frame = _G.TotemFrame
	local pool = frame ~= nil and not IsSecret(frame) and not ns.Forbidden(frame) and frame.totemPool
	if type(pool) == "table" and not IsSecret(pool) and type(pool.EnumerateActive) == "function" then
		for button in pool:EnumerateActive() do
			fn(button)
		end
	end
end

local function Quiet(button)
	X.mouse(PART, button, true)
end

local function Lend(on)
	local H, hold = ns.HideFrames, ns.FrameHold
	local lend = type(H) == "table" and type(H.Lend) == "function" and H.Lend or (type(hold) == "table" and hold.Lend)
	if type(lend) ~= "function" then
		return false
	end
	local ok, held = pcall(lend, "TotemFrame", LENT, on)
	return ok and held == true
end

local function Blank()
	local frame = _G.TotemFrame
	if frame == nil or IsSecret(frame) or ns.Forbidden(frame) then
		return
	end
	if B.hung then
		Lend(false)
	elseif Lend(true) then
		X.release(PART)
		return
	end
	if X.off(PART) then
		return
	end
	X.fade(PART, frame, true)
	if X.off(PART) then
		B.shows = true
		ns.ClearNote(KEY, FADE_NOTE)
		return
	end
	GameButtons(Quiet)
end

local function Unbind(entry)
	if entry.bound then
		entry.bound = false
		pcall(entry.binding.Disable, entry.binding)
		entry.time:SetText("")
	end
	if entry.secret then
		entry.secret = false
		entry.seconds = nil
		pcall(entry.frame.SetAlpha, entry.frame, 1)
		pcall(entry.empty.SetAlpha, entry.empty, EMPTY_ALPHA)
	end
end

local function Write(entry, now)
	local left = entry.expires and entry.expires - now
	if not Finite(left) then
		return
	end
	local seconds = math.max(0, math.ceil(left))
	local stamp = ns.settingsStamp or 0
	if entry.seconds == seconds and entry.stamp == stamp then
		return
	end
	entry.seconds, entry.stamp = seconds, stamp
	if type(ns.TotemTimeText) == "function" then
		ns.TotemTimeText(entry.time, seconds)
	else
		entry.time:SetFormattedText("%d", seconds)
	end
end

local function Showing(entry, icon, start, length, sample, now)
	Unbind(entry)
	entry.sample = sample
	entry.frame:Show()
	entry.empty:Hide()
	if icon ~= nil then
		entry.texture:SetTexture(icon)
	end
	if entry.start ~= start or entry.length ~= length then
		entry.start, entry.length, entry.seconds = start, length, nil
		pcall(entry.cooldown.SetCooldown, entry.cooldown, start, length)
	end
	entry.expires = start + length
	Write(entry, now)
end

local function Clear(entry)
	entry.sample, entry.expires, entry.start, entry.length, entry.seconds = nil, nil, nil, nil, nil
	pcall(entry.cooldown.Clear, entry.cooldown)
end

local function Gone(entry)
	Unbind(entry)
	Clear(entry)
	entry.frame:Hide()
	entry.empty:SetShown(Opt("totemBarEmpty") == true)
end

local function Curve(entry)
	local mode = ns.Get("hud.durationColour")
	local warn = type(ns.AuraWarnAt) == "function" and ns.AuraWarnAt() or 10
	local key = mode == "warn" and ("warn:" .. warn) or tostring(mode)
	if entry.curve == key then
		return
	end
	entry.curve = key
	pcall(function()
		if mode == "warn" or mode == "white" then
			local curve = C_CurveUtil.CreateColorCurve()
			curve:SetType(Enum.LuaCurveType.Step)
			if mode == "warn" then
				curve:AddPoint(0, CreateColor(1, 0.3, 0.3, 1))
				curve:AddPoint(warn, CreateColor(1, 1, 1, 1))
			else
				curve:AddPoint(0, CreateColor(1, 1, 1, 1))
			end
			entry.binding:SetTextColorCurve(curve, Enum.DurationTextBindingProperty.RemainingDuration)
		else
			entry.binding:ClearTextColorCurve()
		end
	end)
end

local function Bind(entry, duration)
	if not entry.binding then
		entry.binding = C_DurationUtil.CreateDurationTextBinding()
		entry.binding:SetFontString(entry.time)
	end
	Curve(entry)
	entry.binding:SetDuration(duration)
	entry.binding:Enable()
	entry.bound = true
end

local function Hidden(entry)
	Clear(entry)
	local ok, have, _, _, _, icon = pcall(GetTotemInfo, entry.slot)
	if B.off.presence or not ok or not (IsSecret(have) or type(have) == "boolean") then
		Unbind(entry)
		entry.frame:Hide()
		entry.empty:Hide()
		return
	end
	entry.secret = true
	entry.frame:Show()
	if not Try("presence", function() entry.frame:SetAlphaFromBoolean(have, 1, 0) end) then
		Unbind(entry)
		entry.frame:Hide()
		entry.empty:Hide()
		return
	end
	if Opt("totemBarEmpty") == true then
		entry.empty:Show()
		Try("presence", function() entry.empty:SetAlphaFromBoolean(have, 0, EMPTY_ALPHA) end)
	else
		entry.empty:Hide()
	end
	Try("icon", function() entry.texture:SetTexture(icon) end)
	local gave, duration = pcall(GetTotemDuration, entry.slot)
	if not gave or IsSecret(duration) or duration == nil then
		duration = nil
	end
	if duration then
		Try("sweep", function() entry.cooldown:SetCooldownFromDurationObject(duration) end)
	end
	if duration and Opt("totemTimer") ~= false and Try("time", function() Bind(entry, duration) end) then
		if ns.Get("hud.durationFormat") ~= "game" and type(ns.TotemTimeNote) == "function" then
			ns.TotemTimeNote()
		end
	elseif entry.bound then
		entry.bound = false
		pcall(entry.binding.Disable, entry.binding)
		entry.time:SetText("")
	else
		entry.time:SetText("")
	end
end

local function Info(slot)
	if type(ns.TotemSlotHidden) == "function" and ns.TotemSlotHidden(slot) then
		return nil, "hidden"
	elseif type(ns.TotemInfo) ~= "function" then
		return nil, "missing"
	end
	return ns.TotemInfo(slot)
end

local function Mice()
	if Fighting() then
		return
	end
	for _, entry in ipairs(B.entries) do
		local want = B.fight or entry.secret or (entry.expires ~= nil and not entry.sample)
		if entry.mouse ~= want and pcall(entry.cover.EnableMouse, entry.cover, want) then
			entry.mouse = want
		end
	end
end

local Read

local function Step()
	local now, again = Now(), false
	for _, entry in ipairs(B.entries) do
		if entry.sample and entry.expires and entry.expires <= now then
			again = true
		elseif entry.expires then
			Write(entry, now)
		end
	end
	if again then
		Read()
	end
end

local function Tick(_, elapsed)
	B.acc = (B.acc or 0) + (Finite(elapsed) and elapsed or 0)
	if B.acc >= TICK then
		B.acc = 0
		X.run(PART, Step)
	end
end

local function Ticking(on)
	if B.ticker and B.ticking ~= on then
		B.ticking = on
		B.ticker:SetScript("OnUpdate", on and Tick or nil)
	end
end

local function Visuals()
	for _, entry in ipairs(B.entries) do
		Unbind(entry)
		Clear(entry)
		pcall(entry.frame.Hide, entry.frame)
		pcall(entry.empty.Hide, entry.empty)
	end
	Ticking(false)
end

local Off

local function Later()
	if B.later then
		return
	end
	B.later = true
	ns.OutOfCombat(function()
		B.later = false
		if ns.IsStopped(KEY) then
			pcall(Off)
		else
			X.run(PART, B.Update)
		end
	end)
end

local function Settled()
	local key = ("%s:%s:%s:%s"):format(tostring(B.used), tostring(B.placed), tostring(B.laid), tostring(Opt("totemBarEmpty")))
	if B.settled == key then
		return
	end
	B.settled = key
	if type(ns.MoverRelabel) == "function" then
		pcall(ns.MoverRelabel)
	end
	if type(ns.HitTableMoved) == "function" then
		pcall(ns.HitTableMoved)
	end
end

function Off()
	if not B.used then
		X.release(PART)
		Lend(false)
		return
	end
	if Fighting() then
		if Dropped() then
			Visuals()
		end
		X.tell(TELL_WAITS)
		Later()
		return
	end
	B.used = false
	Visuals()
	pcall(B.panel.Hide, B.panel)
	X.release(PART)
	Lend(false)
	Settled()
end

function Read()
	if not (B.used and B.panel) or Dropped() then
		return
	end
	local now, sampling, live, sampled = Now(), Sampling(), false, false
	for _, entry in ipairs(B.entries) do
		local info, why = Info(entry.slot)
		if why == "hidden" then
			Hidden(entry)
		elseif not info then
			B.noInfo = true
			Off()
			return
		elseif info.have and Finite(info.start) and Finite(info.duration) and info.duration > 0 then
			Showing(entry, info.icon, info.start, info.duration, false, now)
			live = true
		elseif sampling then
			local sample = SAMPLES[entry.slot]
			local start = B.testStart + math.floor((now - B.testStart) / sample.length) * sample.length
			Showing(entry, sample.icon, start, sample.length, true, now)
			live, sampled = true, true
		else
			Gone(entry)
		end
	end
	Ticking(live and (sampled or Opt("totemTimer") ~= false))
	Mice()
end

local function Paint(entry)
	local flat = Opt("totem") ~= false
	if entry.flat ~= flat then
		entry.flat = flat
		local crop = flat and CROP or 0
		entry.texture:SetTexCoord(crop, 1 - crop, crop, 1 - crop)
		ns.SetOutline(entry.outline, flat, flat)
	end
	pcall(entry.cooldown.SetDrawSwipe, entry.cooldown, Opt("totemSwipe") ~= false)
	local pct = Opt("totemTimeSize")
	if not Finite(pct) then
		pct = 100
	end
	if entry.pct ~= pct and ns.TextSize(entry.time, pct) then
		entry.pct = pct
	end
	entry.time:SetShown(Opt("totemTimer") ~= false)
end

function B.Update()
	if not Wanted() then
		Off()
		return
	end
	if Fighting() then
		for _, entry in ipairs(B.entries) do
			Paint(entry)
		end
		if not B.used or B.laid ~= LayKey() then
			X.tell(TELL_WAITS)
			Later()
		end
		Read()
		if B.used then
			Blank()
		end
		return
	end
	if type(GetTotemInfo) ~= "function" then
		B.noInfo = true
		Off()
		return
	end
	if not Build() then
		return
	end
	for _, entry in ipairs(B.entries) do
		Paint(entry)
	end
	Lay()
	Place()
	B.used = true
	B.panel:Show()
	Read()
	if B.used then
		Blank()
		Settled()
	end
end

function X.afterTotemBar()
	if B.used and not Dropped() then
		X.run(PART, Blank)
	end
end

function ns.TotemBarShown()
	return B.used and B.panel ~= nil and Wanted()
end

function ns.TotemBarRow()
	if ns.TotemBarShown() and B.laid then
		return { B.panel }, B.panel
	end
	return {}
end

function ns.TotemBarHung()
	if ns.TotemBarShown() and B.hung and Opt("totemBarEmpty") == true then
		return B.panel
	end
	return nil
end

function ns.TotemBarFrames()
	if ns.TotemBarShown() then
		return { { frame = B.panel } }
	end
	return {}
end

function ns.TotemBarMoved()
	B.placed = nil
	if not B.panel then
		return
	end
	if Fighting() then
		Later()
	else
		X.run(PART, B.Update)
	end
end

ns.AddEvent(KEY, "PLAYER_TOTEM_UPDATE", function()
	X.run(PART, Read)
end)
ns.AddEvent(KEY, "PLAYER_REGEN_DISABLED", function()
	B.fight = true
	X.run(PART, Read)
end)
ns.AddEvent(KEY, "PLAYER_REGEN_ENABLED", function()
	B.fight = false
	X.run(PART, B.Update)
end)
ns.AddEvent(KEY, "PLAYER_ENTERING_WORLD", function()
	X.run(PART, B.Update)
end)

ns.AddStatus(KEY, function()
	local lines = {}
	if not Asked() then
		return lines
	end
	if B.broken then
		lines[#lines + 1] = LINE_BROKEN
	end
	if B.noInfo then
		lines[#lines + 1] = LINE_NO_INFO
	end
	if B.later and B.used and Dropped() then
		lines[#lines + 1] = LINE_STOPPED
	elseif B.later then
		lines[#lines + 1] = LINE_WAITS
	end
	if B.shows then
		lines[#lines + 1] = LINE_SHOWS
	end
	return lines
end)

table.insert(X.after.refresh, { part = PART, fn = B.Update })

if ns.TestMode then
	ns.TestMode.Register("totembar", { module = KEY, label = "Your totems", every = 0.5,
		Start = function()
			B.sampling, B.testStart = true, Now()
			X.run(PART, Read)
		end,
		Stop = function()
			B.sampling = false
			X.run(PART, Read)
		end,
		Changed = function()
			X.run(PART, Read)
		end,
		Tick = function()
			X.run(PART, Step)
		end })
end
