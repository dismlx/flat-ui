local ADDON, ns = ...

local WL = ns.Warlock
local P = { recs = {}, slots = {}, states = {}, alpha = 0, goal = 0, elapsed = 0, clock = 0, seen = {}, told = false }
WL.Panel = P

local MEDIA = "Interface\\AddOns\\" .. (ADDON or "FlatUI") .. "\\Media\\"
local K = {
	NAME = "FlatUIWarlockDots", DEBUFFS = "FlatUIWarlockDebuffs", GAP = 8, BAR = 6, BAR_GAP = 3, NEXT = 1.25, CROP = 0.08, THIN = 1, BOLD = 2,
	DASH = 6, DASH_GAP = 4, MISSING_ALPHA = 0.45, COVERED_ALPHA = 0.6, CHANNEL_ALPHA = 0.8, PULSE_LOW = 0.55, PULSE = 0.6, FADE_IN = 0.2,
	FADE_OUT = 0.25, TICK = 0.1, SKULL = 28, EDIT = 14, POP = 84, DEBUFF = 30, DEBUFF_MAX = 6, SPOT_Y = 330, DEBUFF_X = 300,
	GOLD = { 1, 0.82, 0 }, RED = { 0.9, 0.2, 0.2 }, AMBER = { 1, 0.7, 0.2 }, VIOLET = { 0.62, 0.32, 1 }, DARK = { 0, 0, 0 },
	WHITE = "Interface\\Buttons\\WHITE8X8", GLOW = MEDIA .. "Glow.tga", EDGE = MEDIA .. "Outline2.tga",
	SLOT = "wl_", POP_SLOT = "trance", GROUP = "mine",
	TIP_ON = "On your target: %s left.", TIP_ON_PLAIN = "On your target.", TIP_OFF = "Not on your target.", TIP_NEXT = "Next to cast.",
	TIP_BANE = "Another of your banes is on your target.", TIP_CURSE = "Another of your curses is on your target.", TIP_CHANNEL = "Channelling.",
	TIP_CLICK = "Click: choose and order the spells.", REFUSED = "Warlock: the game refused its own icon for debuffs, so in fights the panel shows Flat UI's count from your casts.",
	SECONDS = "%d s", TENTHS = "%.1f s",
	NIGHT = { EDGE = { 0.604, 0.561, 0.690 }, EDGE_PX = 1.2, BACK = { 1, 1, 1 }, BACK_A = 0.1, NEXT = { 1, 0.82, 0.4 }, NEXT_PX = 3, NEXT_A = 0.18, GROW = 1.22,
		MISS = { 0.761, 0.227, 0.42 }, MISS_A = 0.22, MISS_ALPHA = 0.75, DASH = 4, DASH_GAP = 3, CHAN = { 0.435, 0.827, 1 }, CHAN_PX = 3, CHAN_A = 0.18,
		BAR = { 0.561, 0.82, 0.541 }, BAR_H = 3, BAR_GAP = 2, AURA_A = 0.08,
		POP_BACK = { 0.102, 0.039, 0.149 }, POP_EDGE = { 0.231, 0.086, 0.322 }, POP_PX = 1.5, VOID = { 0.165, 0.059, 0.239 }, VOID_A = 0.95,
		VOID_OUT = { 0.071, 0.024, 0.11 }, VOID_OUT_A = 0.7, RING_BASE = { 0.353, 0.118, 0.471 }, RING_BASE_A = 0.35, RING = { 0.478, 0.169, 0.702 }, RING_PX = 3,
		POP_TEXT = { 0.949, 0.902, 1 } },
	POP_TEXT = { 0.85, 0.75, 1 }, POP_SHADE = { 0.22, 0.04, 0.34 }, POP_SHADE_A = 0.95, POP_ICON = { 0.5, 0.36, 0.7 }, SHADE = 28, VOID = 40,
}
P.K = K

local function Dark()
	return ns.ThemeDark ~= nil and ns.ThemeDark() == true
end
P.Dark = Dark

local function Own(object)
	ns.Own[object] = true
	return object
end

local function Try(object, method, ...)
	local fn = object and object[method]
	if type(fn) ~= "function" then
		return false
	end
	return pcall(fn, object, ...)
end

local function Tex(parent, layer, sub)
	local texture = Own(parent:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0))
	return texture
end

local function Colour(texture, c, a)
	texture:SetColorTexture(c[1], c[2], c[3], a or 1)
end

local function Seconds(left)
	if not ns.Finite(left) or left <= 0 then
		return ""
	end
	if left >= 10 then
		return K.SECONDS:format(math.floor(left + 0.5))
	end
	return K.TENTHS:format(left)
end
P.Seconds = Seconds

function P.Spot()
	if type(ns.MoverSpot) == "function" then
		local ok, x, y = pcall(ns.MoverSpot, K.NAME, "BOTTOM")
		if ok and ns.Finite(x) and ns.Finite(y) then
			return x, y
		end
	end
	return nil
end

function P.Place()
	local frame = P.frame
	if not frame then
		return
	end
	local x, y = P.Spot()
	frame:ClearAllPoints()
	if x then
		frame:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", x, y)
	else
		frame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, K.SPOT_Y)
	end
end

function P.Placed()
	P.Place()
	P.PlaceDebuffs()
end

function P.EdgeSet(frame, thick)
	local list = {}
	for index = 1, 4 do
		list[index] = Tex(frame, "OVERLAY", 6)
	end
	list[1]:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	list[1]:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, -thick)
	list[2]:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, thick)
	list[2]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
	list[3]:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	list[3]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", thick, 0)
	list[4]:SetPoint("TOPLEFT", frame, "TOPRIGHT", -thick, 0)
	list[4]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
	return list
end

function P.Edges(rec)
	rec.thin = P.EdgeSet(rec.frame, K.THIN)
	rec.bold = P.EdgeSet(rec.frame, K.BOLD)
	rec.sets = {}
	rec.edges = rec.thin
	rec.dashes = {}
end

function P.EdgeFor(rec, thick)
	if thick == K.THIN then
		return rec.thin
	elseif thick == K.BOLD then
		return rec.bold
	end
	local set = rec.sets[thick]
	if not set then
		set = P.EdgeSet(rec.frame, thick)
		rec.sets[thick] = set
	end
	return set
end

function P.HideEdges(rec, keep)
	local lists = { rec.thin, rec.bold }
	for _, list in pairs(rec.sets) do
		lists[#lists + 1] = list
	end
	for _, list in ipairs(lists) do
		if list ~= keep then
			for _, t in ipairs(list) do
				t:Hide()
			end
		end
	end
end

function P.SetEdges(rec, thick, c)
	local use = P.EdgeFor(rec, thick)
	for _, t in ipairs(use) do
		Colour(t, c)
		t:Show()
	end
	P.HideEdges(rec, use)
	for _, dash in ipairs(rec.dashes) do
		dash:Hide()
	end
	rec.edges = use
	rec.dashed = false
end

function P.DashSpec()
	if Dark() then
		return K.NIGHT.DASH, K.NIGHT.DASH_GAP, K.NIGHT.EDGE_PX
	end
	return K.DASH, K.DASH_GAP, K.BOLD
end

function P.PlaceDashes(rec, size)
	local long, gap, thick = P.DashSpec()
	local spec = size .. ":" .. long .. ":" .. gap .. ":" .. thick
	if rec.dashSpec == spec then
		return
	end
	rec.dashSize, rec.dashSpec = size, spec
	local step = long + gap
	local count = math.max(1, math.floor((size + gap) / step))
	local frame, used = rec.frame, 0
	for index = #rec.dashes + 1, count * 4 do
		rec.dashes[index] = Tex(frame, "OVERLAY", 6)
	end
	for side = 1, 4 do
		for n = 0, count - 1 do
			used = used + 1
			local dash, at = rec.dashes[used], n * step
			dash:ClearAllPoints()
			if side == 1 then
				dash:SetPoint("TOPLEFT", frame, "TOPLEFT", at, 0)
				dash:SetPoint("BOTTOMRIGHT", frame, "TOPLEFT", at + long, -thick)
			elseif side == 2 then
				dash:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", at, thick)
				dash:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", at + long, 0)
			elseif side == 3 then
				dash:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -at)
				dash:SetPoint("BOTTOMRIGHT", frame, "TOPLEFT", thick, -at - long)
			else
				dash:SetPoint("TOPLEFT", frame, "TOPRIGHT", -thick, -at)
				dash:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, -at - long)
			end
		end
	end
	rec.dashUsed = used
	for index = used + 1, #rec.dashes do
		rec.dashes[index]:Hide()
	end
end

function P.SetDashes(rec, c)
	P.HideEdges(rec, nil)
	for index = 1, rec.dashUsed or 0 do
		local dash = rec.dashes[index]
		Colour(dash, c)
		dash:Show()
	end
	rec.dashed = true
end

function P.Bar(parent, c)
	local bar = Own(CreateFrame("StatusBar", nil, parent))
	bar:SetStatusBarTexture(K.WHITE)
	bar:SetStatusBarColor(c[1], c[2], c[3], 1)
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	local back = Tex(bar, "BACKGROUND")
	back:SetAllPoints(bar)
	Colour(back, K.DARK, 0.6)
	return bar, back
end

function P.MakeRec(index)
	local frame = Own(CreateFrame("Frame", nil, P.frame))
	frame:SetSize(64, 64)
	local rec = { frame = frame, index = index }
	rec.glow = Tex(frame, "BACKGROUND", -1)
	rec.glow:SetTexture(K.GLOW)
	rec.glow:SetPoint("TOPLEFT", frame, "TOPLEFT", -12, 12)
	rec.glow:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 12, -12)
	Try(rec.glow, "SetBlendMode", "ADD")
	rec.glow:Hide()
	rec.back = Tex(frame, "BACKGROUND")
	rec.back:SetAllPoints(frame)
	Colour(rec.back, K.DARK, 0.7)
	rec.icon = Tex(frame, "ARTWORK")
	rec.icon:SetAllPoints(frame)
	rec.icon:SetTexCoord(K.CROP, 1 - K.CROP, K.CROP, 1 - K.CROP)
	rec.tint = Tex(frame, "ARTWORK", 1)
	rec.tint:SetAllPoints(frame)
	rec.tint:Hide()
	P.Edges(rec)
	rec.bar, rec.barBack = P.Bar(frame, K.GOLD)
	rec.bar:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, -K.BAR_GAP)
	rec.bar:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 0, -K.BAR_GAP)
	rec.bar:SetHeight(K.BAR)
	rec.barSpec = K.BAR .. ":" .. K.BAR_GAP
	rec.chan = P.Bar(frame, K.VIOLET)
	rec.chan:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 2, 2)
	rec.chan:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
	rec.chan:SetAlpha(0)
	local top = Own(CreateFrame("Frame", nil, frame))
	top:SetAllPoints(frame)
	top:SetFrameLevel(frame:GetFrameLevel() + 12)
	rec.top = top
	rec.wash = Tex(top, "ARTWORK")
	rec.wash:SetAllPoints(top)
	Colour(rec.wash, K.DARK, 1)
	rec.wash:SetAlpha(0)
	rec.warn = P.EdgeSet(top, K.BOLD)
	for _, t in ipairs(rec.warn) do
		Colour(t, K.AMBER)
		t:Hide()
	end
	rec.text = ns.OwnText(top, "OVERLAY", "NumberFontNormalLarge")
	if rec.text then
		rec.text:SetPoint("CENTER", top, "CENTER", 0, 0)
	end
	frame:SetScript("OnEnter", function()
		P.Enter(rec)
	end)
	frame:SetScript("OnLeave", function()
		P.Leave(rec)
	end)
	frame:SetScript("OnMouseUp", function(_, mouse)
		P.Click(mouse)
	end)
	P.recs[index] = rec
	return rec
end

function P.Build()
	if P.frame then
		return true
	end
	local frame = Own(CreateFrame("Frame", K.NAME, UIParent))
	frame:SetSize(1, 1)
	frame:SetFrameStrata("MEDIUM")
	frame:SetAlpha(0)
	P.frame = frame
	P.Place()
	frame:SetScript("OnUpdate", function(_, elapsed)
		P.Update(elapsed)
	end)
	frame:SetScript("OnEnter", function()
		P.Hover(true)
	end)
	frame:SetScript("OnLeave", function()
		P.Hover(false)
	end)
	frame:SetScript("OnMouseUp", function(_, mouse)
		P.Click(mouse)
	end)
	local edit = Own(CreateFrame("Button", nil, frame))
	edit:SetSize(K.EDIT, K.EDIT)
	local glyph = Tex(edit, "ARTWORK")
	glyph:SetAllPoints(edit)
	if ns.PanelNav and ns.PanelNav.Cell then
		pcall(ns.PanelNav.Cell, glyph, "more")
	end
	edit:SetScript("OnClick", function()
		P.Click("LeftButton")
	end)
	edit:SetScript("OnEnter", function()
		P.Hover(true)
	end)
	edit:SetScript("OnLeave", function()
		P.Hover(false)
	end)
	edit:SetAlpha(0)
	P.edit = edit
	if WL.Marker and WL.Marker.MakeSkull then
		local ok, skull = pcall(WL.Marker.MakeSkull, frame, K.SKULL, "target")
		P.skull = ok and skull or nil
	end
	P.BuildSlots()
	P.Mouse()
	return true
end

function P.Mouse()
	local on = not WL.Fighting() and P.goal == 1
	if P.frame then
		P.frame:EnableMouse(on)
		for _, rec in ipairs(P.recs) do
			rec.frame:EnableMouse(on)
		end
		if P.edit then
			P.edit:EnableMouse(on)
			if not on then
				P.edit:SetAlpha(0)
			end
		end
	end
end

function P.Hover(on)
	P.hover = on and not WL.Fighting()
	if P.edit then
		P.edit:SetAlpha(P.hover == true and 1 or 0)
	end
end

function P.Click()
	if WL.Fighting() then
		if not P.told then
			P.told = true
			print(WL.T.OPEN_FIGHT)
		end
		return
	end
	if WL.Picker and WL.Picker.Toggle then
		WL.Picker.Toggle()
	end
end

function P.Colours(seconds)
	local ok, options = pcall(function()
		local curve = C_CurveUtil.CreateColorCurve()
		curve:SetType(Enum.LuaCurveType.Step)
		local amber = P.Amber()
		curve:AddPoint(0, CreateColor(amber[1], amber[2], amber[3], 1))
		curve:AddPoint(seconds, CreateColor(1, 1, 1, 1))
		return { textColor = { curve = curve, property = Enum.DurationTextBindingProperty.RemainingDuration } }
	end)
	return ok and options or nil
end

function P.TimeOptions()
	local direction = type(Enum) == "table" and type(Enum.StatusBarTimerDirection) == "table" and Enum.StatusBarTimerDirection.RemainingTime
	local interpolation = type(Enum) == "table" and type(Enum.StatusBarInterpolation) == "table" and Enum.StatusBarInterpolation.Immediate
	return { interpolation = interpolation or 0, direction = direction or 1 }
end

function P.InitSlot(slot, button)
	slot.button = button
	Try(button, "SetHideTooltipInCombat", true)
	Try(button, "EnableMouse", false)
	local icon = Tex(button, "ARTWORK")
	icon:SetAllPoints(button)
	icon:SetTexCoord(K.CROP, 1 - K.CROP, K.CROP, 1 - K.CROP)
	slot.icon = icon
	slot.iconOk = Try(button, "SetIcon", icon)
	local height, gap = P.BarSpec()
	local bar = P.Bar(button, Dark() and K.NIGHT.BAR or K.GOLD)
	bar:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -gap)
	bar:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", 0, -gap)
	bar:SetHeight(height)
	slot.bar = bar
	slot.barSpec = height .. ":" .. gap
	slot.barOk = Try(button, "SetDurationBar", bar, P.TimeOptions())
	local text = ns.OwnText(button, "OVERLAY", "NumberFontNormalLarge")
	if text then
		text:SetPoint("CENTER", button, "CENTER", 0, 0)
		slot.text = text
		slot.textOk = P.SlotText(slot) or Try(button, "SetDurationText", text)
	end
end

function P.SlotText(slot)
	local amber = P.Amber()
	local options = P.Colours(math.max(1, WL.Opt("lowTime") or 3))
	local ok = options ~= nil and Try(slot.button, "SetDurationText", slot.text, options)
	slot.textTone = ok and amber or nil
	return ok
end

function P.BuildSlots()
	if P.container or P.refused or WL.Fighting() then
		return
	end
	local ok, container = pcall(CreateFrame, "AuraContainer", nil, P.frame, "CustomAuraContainerTemplate")
	if not ok or type(container) ~= "table" then
		P.refused = true
		ns.Note(WL.KEY, K.REFUSED)
		return
	end
	Own(container)
	P.container = container
	Try(container, "SetAllPoints", P.frame)
	Try(container, "SetFrameLevel", P.frame:GetFrameLevel() + 4)
	Try(container, "SetEditModePreviewEnabled", false)
	Try(container, "SetUnit", "target")
	container:SetAlpha(0)
end

function P.Slot(family)
	local slot = P.slots[family.key]
	if slot then
		return slot
	end
	if not P.container or #family.ids == 0 or WL.Fighting() then
		return nil
	end
	slot = { key = K.SLOT .. family.key, family = family }
	local set = {}
	for _, id in ipairs(family.ids) do
		set[id] = true
	end
	local ok = pcall(P.container.AddAuraSlot, P.container, slot.key, "HARMFUL|PLAYER", { candidateFilters = { includeSpellIDs = set },
		initializeFrame = function(button)
			pcall(P.InitSlot, slot, button)
		end })
	if not ok then
		P.refused = true
		ns.Note(WL.KEY, K.REFUSED)
		return nil
	end
	slot.enabled = true
	P.slots[family.key] = slot
	return slot
end

function P.Slots(order)
	if not P.container or WL.Fighting() then
		return
	end
	local wanted = {}
	for index, family in ipairs(order) do
		if family.kind ~= "channel" then
			local slot = P.Slot(family)
			local rec = P.recs[index]
			if slot and rec then
				wanted[family.key] = true
				if slot.button then
					Try(slot.button, "ClearAllPoints")
					Try(slot.button, "SetAllPoints", rec.frame)
				end
				if not slot.enabled then
					slot.enabled = Try(P.container, "SetAuraSlotEnabled", slot.key, true)
				end
			end
		end
	end
	for key, slot in pairs(P.slots) do
		if not wanted[key] and slot.enabled then
			if Try(P.container, "SetAuraSlotEnabled", slot.key, false) then
				slot.enabled = false
			end
		end
	end
end

function P.AurasOpen()
	local secrets = C_Secrets
	local call = type(secrets) == "table" and secrets.ShouldAurasBeSecret
	if type(call) == "function" then
		local ok, answer = pcall(call)
		return ok and not ns.IsSecret(answer) and answer == false
	end
	return not WL.Fighting()
end

function P.Read()
	local units = C_UnitAuras
	if type(units) ~= "table" or type(units.GetUnitAuras) ~= "function" or not P.AurasOpen() then
		return nil
	end
	local ok, list = pcall(units.GetUnitAuras, "target", "HARMFUL|PLAYER")
	if not ok or ns.IsSecret(list) or type(list) ~= "table" then
		return nil
	end
	local found = {}
	for _, aura in ipairs(list) do
		if type(aura) == "table" and not ns.IsSecret(aura) then
			local id, name = aura.spellId, aura.name
			local family = (WL.Whole(id) and WL.FamilyOfId(id)) or (WL.Text(name) and WL.FamilyOfName(name)) or nil
			if family then
				local expires, length = aura.expirationTime, aura.duration
				found[family.key] = { expires = ns.Finite(expires) and expires > 0 and expires or nil, length = ns.Finite(length) and length > 0 and length or nil }
				if found[family.key].length then
					P.seen[family.key] = found[family.key].length
				end
			end
		end
	end
	if WL.Track and WL.Track.Seed then
		pcall(WL.Track.Seed, found)
	end
	return found
end

function P.TargetState()
	if type(ns.TrackerTarget) ~= "function" then
		return nil
	end
	local ok, answer = pcall(ns.TrackerTarget)
	return ok and answer or nil
end

function P.Ledger()
	if WL.Track and WL.Track.LedgerFor then
		local ok, ledger = pcall(WL.Track.LedgerFor, "target")
		if ok and type(ledger) == "table" then
			return ledger
		end
	end
	return {}
end

function P.Compute()
	local order = WL.Order()
	local now, low = WL.Now(), WL.Opt("lowTime") or 3
	local reading = (not WL.Fighting()) and P.Read() or nil
	local live = reading ~= nil
	local ledger = live and {} or P.Ledger()
	local onKeys = {}
	if live then
		for key, info in pairs(reading) do
			onKeys[key] = info
		end
	else
		for key, expires in pairs(ledger) do
			onKeys[key] = { expires = expires, guess = true }
		end
	end
	local states, nextAt, filler = {}, nil, nil
	for index, family in ipairs(order) do
		local st = { family = family, key = family.key, index = index }
		if family.kind == "channel" then
			st.state = (P.channel and P.channel.key == family.key) and "channelling" or "channel"
			filler = filler or index
		else
			local info = onKeys[family.key]
			if info then
				st.state = "on"
				st.expires, st.length = info.expires, info.length or P.seen[family.key] or family.du
				st.left = info.expires and (info.expires - now) or nil
				st.guess = info.guess
				if st.left and st.left < low then
					st.low = true
				end
			else
				st.state = "missing"
				if family.group then
					for key in pairs(onKeys) do
						local other = WL.Family(key)
						if other and other.key ~= family.key and other.group == family.group then
							st.state, st.cover = "covered", family.group
						end
					end
				end
				if st.state == "missing" and not nextAt then
					nextAt = index
				end
			end
		end
		states[index] = st
	end
	local pick = nextAt or filler
	if pick then
		states[pick].next = true
	end
	return states, live
end

function P.SampleStates()
	local base = WL.Now()
	local function Fam(key)
		return WL.Family(key)
	end
	return {
		{ family = Fam("corruption"), key = "corruption", state = "on", left = 12, length = 18, expires = base + 12 },
		{ family = Fam("agony"), key = "agony", state = "on", left = 2, length = 24, low = true, expires = base + 2 },
		{ family = Fam("siphon"), key = "siphon", state = "missing", next = true },
		{ family = Fam("immolate"), key = "immolate", state = "missing" },
		{ family = Fam("drainlife"), key = "drainlife", state = "channelling", sample = true },
	}, true
end

function P.Wanted()
	if not (WL.On() and WL.Opt("dots")) then
		return false
	end
	if P.sampling then
		return true
	end
	if #WL.Order() == 0 then
		return false
	end
	if WL.Picker and WL.Picker.IsOpen and WL.Picker.IsOpen() then
		return true
	end
	local target = P.TargetState()
	if target == nil then
		return P.goal == 1
	end
	return target == "attackable"
end

function P.Layout(states)
	if WL.Fighting() and P.laid == #states then
		return
	end
	if WL.Fighting() then
		return
	end
	P.laid = #states
	local size = WL.Opt("size") or 64
	local height, gap, grow = P.BarSpec()
	local big = math.floor(size * grow + 0.5)
	local x = 0
	for index, st in ipairs(states) do
		local rec = P.recs[index] or P.MakeRec(index)
		local side = st.next and big or size
		rec.frame:ClearAllPoints()
		rec.frame:SetPoint("BOTTOMLEFT", P.frame, "BOTTOMLEFT", x, height + gap)
		rec.frame:SetSize(side, side)
		P.PlaceBar(rec, rec.bar, rec.frame)
		rec.chan:SetHeight(math.max(4, math.floor(side / 3)))
		rec.frame:Show()
		rec.side = side
		P.PlaceDashes(rec, side)
		x = x + side + K.GAP
	end
	for index = #states + 1, #P.recs do
		P.recs[index].frame:Hide()
	end
	local width = math.max(1, x - K.GAP)
	if P.skull then
		P.skull.window:ClearAllPoints()
		P.skull.window:SetPoint("BOTTOMLEFT", P.frame, "BOTTOMLEFT", x, height + gap)
	end
	if P.edit then
		P.edit:ClearAllPoints()
		P.edit:SetPoint("TOPLEFT", P.frame, "TOPLEFT", width + 2, 0)
	end
	for _, slot in pairs(P.slots) do
		if slot.bar and slot.button then
			P.PlaceBar(slot, slot.bar, slot.button)
		end
	end
	P.frame:SetSize(width, big + height + gap)
	P.width = width
end

function P.BarSpec()
	if Dark() then
		return K.NIGHT.BAR_H, K.NIGHT.BAR_GAP, K.NIGHT.GROW
	end
	return K.BAR, K.BAR_GAP, K.NEXT
end

function P.PlaceBar(owner, bar, frame)
	local height, gap = P.BarSpec()
	local spec = height .. ":" .. gap
	if owner.barSpec == spec or WL.Fighting() then
		return
	end
	owner.barSpec = spec
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, -gap)
	bar:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 0, -gap)
	bar:SetHeight(height)
end

function P.BarTone(st)
	if not Dark() then
		return st.low and K.AMBER or K.GOLD
	end
	return st.next and K.NIGHT.NEXT or K.NIGHT.BAR
end

function P.Amber()
	return Dark() and K.NIGHT.NEXT or K.AMBER
end

function P.Look(rec, st)
	local family = st.family
	rec.st = st
	rec.icon:SetTexture(WL.FamilyIcon(family))
	local fight = WL.Fighting() and not st.sample and not P.sampling
	local state = st.state
	rec.glow:Hide()
	rec.icon:SetDesaturated(state == "missing")
	local alpha
	if Dark() then
		alpha = P.NightEdges(rec, st)
	else
		alpha = P.FlatEdges(rec, st)
	end
	rec.alpha = alpha
	rec.frame:SetAlpha(alpha)
	local timed = state == "on" and not fight
	rec.timed = timed and st.length ~= nil
	rec.bar:SetAlpha(rec.timed and 1 or 0)
	local tone = P.BarTone(st)
	rec.bar:SetStatusBarColor(tone[1], tone[2], tone[3], 1)
	local chan = Dark() and K.NIGHT.CHAN or K.VIOLET
	rec.chan:SetStatusBarColor(chan[1], chan[2], chan[3], 1)
	local slot = fight and P.slots[family.key] or nil
	rec.warnOn = (slot ~= nil and state == "on" and st.low) and true or false
	local amber = P.Amber()
	for _, t in ipairs(rec.warn) do
		Colour(t, amber)
		t:SetShown(rec.warnOn)
	end
	rec.wash:SetAlpha(0)
	if rec.text then
		rec.text:SetShown(timed)
		rec.text:SetTextColor(st.low and amber[1] or 1, st.low and amber[2] or 1, st.low and amber[3] or 1)
	end
	P.Channel(rec, st)
	P.Times(rec, WL.Now())
end

function P.FlatEdges(rec, st)
	local state, alpha = st.state, 1
	Colour(rec.back, K.DARK, 0.7)
	rec.tint:Hide()
	if state == "missing" then
		alpha = K.MISSING_ALPHA
		P.SetDashes(rec, K.RED)
	elseif state == "covered" or state == "channel" then
		alpha = state == "covered" and K.COVERED_ALPHA or K.CHANNEL_ALPHA
		P.SetEdges(rec, K.THIN, K.DARK)
	elseif state == "channelling" then
		P.SetEdges(rec, K.BOLD, K.VIOLET)
		rec.glow:SetVertexColor(K.VIOLET[1], K.VIOLET[2], K.VIOLET[3], 0.9)
		rec.glow:Show()
	elseif st.low then
		P.SetEdges(rec, K.BOLD, K.AMBER)
	else
		P.SetEdges(rec, K.THIN, K.DARK)
	end
	if st.next then
		alpha = 1
		P.SetEdges(rec, K.BOLD, K.GOLD)
		rec.glow:SetVertexColor(K.GOLD[1], K.GOLD[2], K.GOLD[3], 0.8)
		rec.glow:Show()
	end
	return alpha
end

function P.NightEdges(rec, st)
	local N, state, alpha = K.NIGHT, st.state, 1
	local wash, washAlpha
	if st.next then
		P.SetEdges(rec, N.NEXT_PX, N.NEXT)
		wash, washAlpha = N.NEXT, N.NEXT_A
	elseif state == "missing" then
		alpha = N.MISS_ALPHA
		P.SetDashes(rec, N.MISS)
		wash, washAlpha = N.MISS, N.MISS_A
	elseif state == "channelling" then
		P.SetEdges(rec, N.CHAN_PX, N.CHAN)
		wash, washAlpha = N.CHAN, N.CHAN_A
	else
		if state == "covered" then
			alpha = K.COVERED_ALPHA
		elseif state == "channel" then
			alpha = K.CHANNEL_ALPHA
		end
		P.SetEdges(rec, N.EDGE_PX, N.EDGE)
	end
	Colour(rec.back, N.BACK, N.BACK_A)
	if wash then
		Colour(rec.tint, wash, washAlpha)
		rec.tint:Show()
	else
		rec.tint:Hide()
	end
	return alpha
end

function P.Times(rec, now)
	local st = rec.st
	if not st or st.state ~= "on" or not rec.timed then
		if rec.text and st and st.state ~= "on" then
			rec.text:SetText("")
		end
		return
	end
	local left = st.expires and (st.expires - now) or st.left
	if st.sample then
		left = st.left
	end
	if ns.Finite(left) and ns.Finite(st.length) and st.length > 0 then
		rec.bar:SetMinMaxValues(0, st.length)
		rec.bar:SetValue(math.max(0, math.min(st.length, left)))
	end
	if rec.text then
		rec.text:SetText(Seconds(left))
	end
end

function P.Channel(rec, st)
	local ch = P.channel
	if st.state ~= "channelling" then
		if rec.chanBound then
			rec.chanBound = nil
		end
		rec.chan:SetAlpha(0)
		return
	end
	rec.chan:SetAlpha(0.8)
	if st.sample or P.sampling then
		rec.chan:SetMinMaxValues(0, 5)
		rec.chan:SetValue(5 - ((WL.Now() - (P.sampleStart or WL.Now())) % 5))
		rec.chanBound = "sample"
		return
	end
	if not ch or rec.chanBound == ch then
		return
	end
	rec.chanBound = ch
	ch.timer = false
	local fn = UnitChannelDuration
	if type(fn) == "function" then
		local ok, duration = pcall(fn, "player")
		if ok and duration ~= nil then
			local options = P.TimeOptions()
			ch.timer = Try(rec.chan, "SetTimerDuration", duration, options.interpolation, options.direction)
		end
	end
	if not ch.timer then
		rec.chan:SetMinMaxValues(0, 1)
		rec.chan:SetValue(1)
	end
end

function P.ChannelTimes(rec, now)
	local ch, st = P.channel, rec.st
	if not (ch and st and st.state == "channelling" and rec.chanBound == ch and not ch.timer) then
		return
	end
	if ns.Finite(ch.ends) and ns.Finite(ch.starts) and ch.ends > ch.starts then
		rec.chan:SetMinMaxValues(0, ch.ends - ch.starts)
		rec.chan:SetValue(math.max(0, ch.ends - now))
	end
end

function P.Paint()
	if not P.frame then
		return
	end
	local states, live
	if P.sampling then
		states, live = P.SampleStates()
	else
		states, live = P.Compute()
	end
	P.states, P.live = states, live
	P.Layout(states)
	if not P.sampling then
		local order = {}
		for index, st in ipairs(states) do
			order[index] = st.family
		end
		P.Slots(order)
	end
	for index, st in ipairs(states) do
		local rec = P.recs[index]
		if st.family and rec and index <= (P.laid or 0) then
			P.Look(rec, st)
		end
	end
	local tone = Dark() and K.NIGHT.BAR or K.GOLD
	for _, slot in pairs(P.slots) do
		if slot.bar and not WL.Fighting() then
			slot.bar:SetStatusBarColor(tone[1], tone[2], tone[3], 1)
			if slot.textTone and slot.textTone ~= P.Amber() then
				P.SlotText(slot)
			end
		end
	end
	if P.container then
		P.container:SetAlpha((WL.Fighting() and not P.sampling) and 1 or 0)
	end
	if P.skull and WL.Marker and WL.Marker.SkullShown then
		pcall(WL.Marker.SkullShown, P.skull, WL.Opt("skull") and WL.Opt("marker") ~= false)
	end
end

function P.Pulsing()
	for _, st in ipairs(P.states) do
		if st.low or st.state == "channelling" then
			return true
		end
	end
	return false
end

function P.Update(elapsed)
	local step = ns.Finite(elapsed) and elapsed or 0
	if P.alpha ~= P.goal then
		local rate = P.goal > P.alpha and K.FADE_IN or K.FADE_OUT
		local value = P.alpha + (P.goal > P.alpha and 1 or -1) * step / rate
		P.alpha = math.max(0, math.min(1, value))
		if (P.goal == 1 and P.alpha >= 1) or (P.goal == 0 and P.alpha <= 0) then
			P.alpha = P.goal
		end
		P.frame:SetAlpha(P.alpha)
	end
	if P.alpha == 0 and P.goal == 0 then
		return
	end
	P.clock = P.clock + step
	local now = WL.Now()
	for _, rec in ipairs(P.recs) do
		local st = rec.st
		if st and rec.frame:IsShown() then
			if st.low then
				local wave = 0.5 + 0.5 * math.cos(P.clock * math.pi * 2 / (K.PULSE * 2))
				if rec.warnOn then
					rec.wash:SetAlpha((1 - K.PULSE_LOW) * (1 - wave))
				else
					rec.frame:SetAlpha(K.PULSE_LOW + (1 - K.PULSE_LOW) * wave)
				end
			end
			P.ChannelTimes(rec, now)
		end
	end
	P.elapsed = P.elapsed + step
	if P.elapsed < K.TICK then
		return
	end
	P.elapsed = 0
	if P.sampling then
		for _, rec in ipairs(P.recs) do
			if rec.st and rec.st.state == "channelling" then
				P.Channel(rec, rec.st)
			end
		end
		return
	end
	local repaint = false
	for _, rec in ipairs(P.recs) do
		local st = rec.st
		if st and rec.frame:IsShown() then
			P.Times(rec, now)
			if st.state == "on" and st.expires and not st.low and st.expires - now < (WL.Opt("lowTime") or 3) then
				repaint = true
			elseif st.state == "on" and st.expires and st.expires - now < -0.45 then
				repaint = true
			end
		end
	end
	if repaint then
		P.Paint()
	end
end

function P.Show(on)
	local frame = P.frame
	if not frame then
		return
	end
	local goal = on and 1 or 0
	if P.goal ~= goal then
		P.goal = goal
		P.Mouse()
	end
end

function P.Sync()
	if not WL.IsWarlock() then
		return
	end
	local wanted = WL.On() and (WL.Opt("dots") or P.sampling)
	if wanted then
		P.Build()
		P.Mouse()
	end
	if P.frame then
		local show = P.Wanted()
		if show then
			P.Paint()
		end
		P.Show(show)
	end
	P.SyncPop()
	P.SyncDebuffs()
end
P.Changed = P.Sync

function P.Aura(unit)
	if unit == "target" then
		P.Sync()
	end
end

function P.Target()
	P.Sync()
end

function P.Health(unit)
	if unit ~= "target" then
		return
	end
	local state = P.TargetState()
	if state ~= P.lastTarget then
		P.lastTarget = state
		P.Sync()
	end
end

function P.Spells()
	P.Sync()
end

function P.Fight(on)
	P.told = false
	P.Mouse()
	if on then
		P.Hover(false)
	else
		P.BuildSlots()
	end
	P.Sync()
end

function P.ChannelStart(_, _, spellID)
	local family = WL.Whole(spellID) and WL.FamilyOfId(spellID) or nil
	if not family then
		local name = UnitChannelInfo and WL.Ask(UnitChannelInfo, "player") or nil
		family = WL.Text(name) and WL.FamilyOfName(name) or nil
	end
	if not (family and family.kind == "channel") then
		P.channel = nil
		P.Sync()
		return
	end
	local ch = { key = family.key }
	if type(UnitChannelInfo) == "function" then
		local ok, _, _, _, starts, ends = pcall(UnitChannelInfo, "player")
		if ok and ns.Finite(starts) and ns.Finite(ends) then
			ch.starts, ch.ends = starts / 1000, ends / 1000
		end
	end
	P.channel = ch
	P.Sync()
end

function P.ChannelUpdate()
	local ch = P.channel
	if not ch then
		return
	end
	for _, rec in ipairs(P.recs) do
		if rec.chanBound == ch then
			rec.chanBound = nil
		end
	end
	if type(UnitChannelInfo) == "function" then
		local ok, _, _, _, starts, ends = pcall(UnitChannelInfo, "player")
		if ok and ns.Finite(starts) and ns.Finite(ends) then
			ch.starts, ch.ends = starts / 1000, ends / 1000
		end
	end
	P.Sync()
end

function P.ChannelStop()
	if P.channel then
		P.channel = nil
		P.Sync()
	end
end

function P.Succeeded()
	if WL.Fighting() then
		P.Sync()
	end
end

function P.Combat(unit)
	if WL.Fighting() and (unit == nil or unit == "target") then
		P.Sync()
	end
end

function P.Flash(seconds)
	if P.TargetState() == "attackable" then
		P.Sync()
		return
	end
	WL.Sample(seconds)
end

function P.Sample(on)
	P.sampling = on and true or nil
	P.sampleStart = WL.Now()
	P.Sync()
end

function P.SampleTick()
	P.sampleStart = WL.Now()
	for _, rec in ipairs(P.recs) do
		rec.chanBound = nil
	end
	P.Sync()
end

function P.Tip(rec)
	local st = rec.st
	local tip = GameTooltip
	if not (st and st.family and tip) or WL.Fighting() then
		return
	end
	Try(tip, "SetOwner", rec.frame, "ANCHOR_TOP")
	local id = WL.KnownId(st.family)
	if not (id and Try(tip, "SetSpellByID", id)) then
		Try(tip, "SetText", WL.Label(st.family))
	end
	local line
	if st.state == "on" then
		line = st.left and K.TIP_ON:format(Seconds(st.left)) or K.TIP_ON_PLAIN
	elseif st.state == "covered" then
		line = st.cover == "bane" and K.TIP_BANE or K.TIP_CURSE
	elseif st.state == "channelling" then
		line = K.TIP_CHANNEL
	elseif st.state == "missing" then
		line = K.TIP_OFF
	end
	if line then
		Try(tip, "AddLine", line, 1, 1, 1, true)
	end
	if st.next then
		Try(tip, "AddLine", K.TIP_NEXT, K.GOLD[1], K.GOLD[2], K.GOLD[3], true)
	end
	Try(tip, "AddLine", K.TIP_CLICK, 0.66, 0.68, 0.62, true)
	Try(tip, "Show")
end

function P.Enter(rec)
	P.Hover(true)
	P.Tip(rec)
end

function P.Leave()
	P.Hover(false)
	local tip = GameTooltip
	if tip then
		Try(tip, "Hide")
	end
end

function P.PopDress(owner)
	local look = { owner = owner }
	look.void = Tex(owner, "BACKGROUND", -3)
	look.void:SetTexture(K.GLOW)
	look.void:SetPoint("TOPLEFT", owner, "TOPLEFT", -K.VOID, K.VOID)
	look.void:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", K.VOID, -K.VOID)
	look.void:Hide()
	look.shade = Tex(owner, "BACKGROUND", -2)
	look.shade:SetTexture(K.GLOW)
	look.shade:SetPoint("TOPLEFT", owner, "TOPLEFT", -K.SHADE, K.SHADE)
	look.shade:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", K.SHADE, -K.SHADE)
	look.back = Tex(owner, "BACKGROUND", 1)
	look.back:SetAllPoints(owner)
	look.back:Hide()
	look.icon = Tex(owner, "ARTWORK")
	look.icon:SetAllPoints(owner)
	look.icon:SetTexCoord(K.CROP, 1 - K.CROP, K.CROP, 1 - K.CROP)
	look.icon:SetTexture(WL.SpellIcon(WL.D.SHADOW_BOLT) or 136197)
	look.edges = P.EdgeSet(owner, K.NIGHT.POP_PX)
	local inner = Own(CreateFrame("Frame", nil, owner))
	inner:SetAllPoints(owner)
	look.inner = inner
	local ring = Own(CreateFrame("Frame", nil, owner))
	ring:SetPoint("TOPLEFT", owner, "TOPLEFT", -K.NIGHT.RING_PX, K.NIGHT.RING_PX)
	ring:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", K.NIGHT.RING_PX, -K.NIGHT.RING_PX)
	look.ring = ring
	look.base = P.EdgeSet(ring, K.NIGHT.RING_PX)
	look.text = ns.OwnText(owner, "OVERLAY", "NumberFontNormalLarge")
	if look.text then
		look.text:SetPoint("BOTTOM", owner, "BOTTOM", 0, 6)
	end
	return look
end

function P.PopPaint(look, made)
	local dark = Dark()
	if not look or look.dark == dark or (WL.Fighting() and not made) then
		return
	end
	look.dark = dark
	local N = K.NIGHT
	local shade = dark and N.VOID or K.POP_SHADE
	look.shade:SetVertexColor(shade[1], shade[2], shade[3], dark and N.VOID_A or K.POP_SHADE_A)
	look.void:SetVertexColor(N.VOID_OUT[1], N.VOID_OUT[2], N.VOID_OUT[3], N.VOID_OUT_A)
	look.void:SetShown(dark)
	Colour(look.back, N.POP_BACK, 1)
	look.back:SetShown(dark)
	look.icon:SetVertexColor(K.POP_ICON[1], K.POP_ICON[2], K.POP_ICON[3], 1)
	for _, t in ipairs(look.edges) do
		Colour(t, N.POP_EDGE)
		t:SetShown(dark)
	end
	for _, t in ipairs(look.base) do
		Colour(t, N.RING_BASE, N.RING_BASE_A)
		t:SetShown(dark)
	end
	local text = dark and N.POP_TEXT or K.POP_TEXT
	if look.text then
		look.text:SetTextColor(text[1], text[2], text[3])
	end
	local cd = look.cd
	if cd then
		local swipe = dark and N.RING or K.VIOLET
		Try(cd, "SetSwipeColor", swipe[1], swipe[2], swipe[3], 1)
		local at = dark and "ring" or (look.cdAt and "inner")
		if at ~= look.cdAt then
			cd:ClearAllPoints()
			cd:SetAllPoints(at == "ring" and look.ring or look.inner)
			look.cdAt = at
		end
	end
end

function P.PopInit(button)
	P.popButton = button
	Try(button, "SetHideTooltipInCombat", true)
	Try(button, "EnableMouse", false)
	Try(button, "SetAllPoints", P.popHolder)
	local look = P.PopDress(button)
	P.popLook = look
	P.popIcon = look.icon
	local hidden = Tex(button, "BACKGROUND", -4)
	hidden:SetAllPoints(button)
	hidden:SetAlpha(0)
	Try(button, "SetIcon", hidden)
	local made, ring = pcall(CreateFrame, "Cooldown", nil, button, "CooldownFrameTemplate")
	if made and ring then
		Own(ring)
		ring:SetAllPoints(button)
		Try(ring, "SetSwipeTexture", K.EDGE)
		Try(ring, "SetSwipeColor", K.VIOLET[1], K.VIOLET[2], K.VIOLET[3], 1)
		Try(ring, "SetDrawEdge", false)
		Try(ring, "SetDrawBling", false)
		Try(ring, "SetReverse", true)
		Try(ring, "SetHideCountdownNumbers", true)
		Try(button, "SetDurationCooldown", ring)
		P.popRing = ring
		look.cd = ring
	end
	if look.text then
		Try(button, "SetDurationText", look.text)
		P.popText = look.text
	end
	P.PopPaint(look, true)
	local cover = Tex(button, "OVERLAY", 7)
	cover:SetAllPoints(button)
	cover:SetColorTexture(0.03, 0, 0.06, 1)
	cover:SetAlpha(0)
	local ok, group = pcall(cover.CreateAnimationGroup, cover)
	if ok and group then
		local fade = group:CreateAnimation("Alpha")
		fade:SetFromAlpha(1)
		fade:SetToAlpha(0)
		fade:SetDuration(0.4)
		Try(group, "SetToFinalAlpha", true)
		Try(button, "AddAuraShownAnimation", group)
	end
end

function P.SyncPop()
	if WL.Fighting() then
		return
	end
	local on = WL.On() and WL.Opt("nightfall") and true or false
	if not on then
		if P.pop then
			P.pop:Hide()
		end
		if P.popSample then
			P.popSample:Hide()
		end
		return
	end
	if not P.popHolder then
		local holder = Own(CreateFrame("Frame", nil, UIParent))
		holder:SetSize(K.POP, K.POP)
		holder:SetFrameStrata("MEDIUM")
		P.popHolder = holder
	end
	local holder = P.popHolder
	holder:ClearAllPoints()
	if P.frame then
		holder:SetPoint("BOTTOM", P.frame, "TOP", 0, 2)
	else
		local x, y = P.Spot()
		holder:SetPoint("BOTTOM", UIParent, x and "BOTTOMLEFT" or "BOTTOM", x or 0, (y or K.SPOT_Y) + 120)
	end
	if not P.pop and not P.popRefused and not WL.Fighting() then
		local ok, container = pcall(CreateFrame, "AuraContainer", nil, holder, "CustomAuraContainerTemplate")
		if ok and type(container) == "table" then
			Own(container)
			Try(container, "SetAllPoints", holder)
			Try(container, "SetEditModePreviewEnabled", false)
			Try(container, "SetUnit", "player")
			local added = pcall(container.AddAuraSlot, container, K.POP_SLOT, "HELPFUL", { candidateFilters = { includeSpellIDs = { [WL.D.TRANCE] = true } },
				initializeFrame = function(button)
					pcall(P.PopInit, button)
				end })
			P.pop = container
			P.popRefused = not added or nil
		else
			P.popRefused = true
		end
	end
	if P.pop then
		P.pop:Show()
	end
	P.PopPaint(P.popLook)
	P.PopSample()
end

function P.PopSample()
	local show = P.sampling and WL.On() and WL.Opt("nightfall")
	if show and not P.popSample then
		local frame = Own(CreateFrame("Frame", nil, P.popHolder))
		frame:SetAllPoints(P.popHolder)
		local look = P.PopDress(frame)
		if look.text then
			look.text:SetText(Seconds(8))
		end
		P.popSample, P.popSampleLook = frame, look
		P.PopPaint(look, true)
	end
	if P.popSample then
		P.PopPaint(P.popSampleLook)
		P.popSample:SetShown(show and true or false)
	end
end

function P.DebuffInit(button)
	Try(button, "SetHideTooltipInCombat", true)
	Try(button, "EnableMouse", false)
	Try(button, "SetSize", K.DEBUFF, K.DEBUFF)
	local look = { back = Tex(button, "BACKGROUND", -1), edges = P.EdgeSet(button, K.THIN) }
	look.back:SetAllPoints(button)
	P.auraLooks = P.auraLooks or {}
	P.auraLooks[#P.auraLooks + 1] = look
	P.AuraPaint(look)
	local icon = Tex(button, "ARTWORK")
	icon:SetAllPoints(button)
	icon:SetTexCoord(K.CROP, 1 - K.CROP, K.CROP, 1 - K.CROP)
	Try(button, "SetIcon", icon)
	local text = ns.OwnText(button, "OVERLAY", "GameFontHighlightSmall")
	if text then
		text:SetPoint("TOP", button, "BOTTOM", 0, -1)
		Try(button, "SetDurationText", text)
	end
end

function P.AuraPaint(look)
	local N, dark = K.NIGHT, Dark()
	local tone = dark and ns.ThemePaletteId() or false
	if look.dark == dark and look.tone == tone then
		return
	end
	look.dark, look.tone = dark, tone
	Colour(look.back, N.BACK, N.AURA_A)
	look.back:SetShown(dark)
	for _, t in ipairs(look.edges) do
		Colour(t, ns.ThemeRoleTable("accent"))
		t:SetShown(dark)
	end
end

function P.Excluded()
	local set = {}
	for _, family in ipairs(WL.Order()) do
		for _, id in ipairs(family.ids) do
			set[id] = true
		end
	end
	return set
end

function P.PlaceDebuffs()
	local holder = P.debuffHolder
	if not holder or WL.Fighting() then
		return
	end
	local x, y
	if type(ns.MoverSpot) == "function" then
		local ok, sx, sy = pcall(ns.MoverSpot, K.DEBUFFS, "BOTTOMRIGHT")
		if ok and ns.Finite(sx) and ns.Finite(sy) then
			x, y = sx, sy
		end
	end
	holder:ClearAllPoints()
	if x then
		holder:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", x, y)
	else
		holder:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOM", K.DEBUFF_X + 108, K.SPOT_Y)
	end
end

function P.SyncDebuffs()
	if WL.Fighting() then
		return
	end
	for _, look in ipairs(P.auraLooks or {}) do
		P.AuraPaint(look)
	end
	local on = WL.On() and WL.Opt("debuffs") and true or false
	if not on then
		if P.debuffHolder then
			P.debuffHolder:Hide()
		end
		return
	end
	if not P.debuffHolder then
		local holder = Own(CreateFrame("Frame", nil, UIParent))
		holder:SetSize(K.DEBUFF * K.DEBUFF_MAX + 3 * (K.DEBUFF_MAX - 1), K.DEBUFF + 3)
		P.debuffHolder = holder
		P.PlaceDebuffs()
	end
	P.debuffHolder:Show()
	if P.debuffs or P.debuffsRefused then
		if P.debuffs then
			Try(P.debuffs, "SetAuraGroupCandidateFilters", K.GROUP, { excludeSpellIDs = P.Excluded() })
		end
		return
	end
	local ok, container = pcall(CreateFrame, "AuraContainer", nil, P.debuffHolder, "CustomAuraContainerTemplate")
	if not ok or type(container) ~= "table" then
		P.debuffsRefused = true
		return
	end
	Own(container)
	Try(container, "SetPoint", "BOTTOMRIGHT", P.debuffHolder, "BOTTOMRIGHT", 0, 0)
	Try(container, "SetEditModePreviewEnabled", false)
	Try(container, "SetUnit", "target")
	local added = pcall(container.AddAuraGroup, container, K.GROUP, "HARMFUL|PLAYER", { candidateFilters = { excludeSpellIDs = P.Excluded() },
		maxFrameCount = K.DEBUFF_MAX, layout = { elementSpacing = 3, elementWidth = K.DEBUFF, elementHeight = K.DEBUFF },
		initializeFrame = function(button)
			pcall(P.DebuffInit, button)
		end })
	P.debuffs = container
	P.debuffsRefused = not added or nil
end

function P.Status()
	if P.refused then
		return { K.REFUSED }
	end
	return {}
end

function P.Check()
	local lines = {}
	local target = P.TargetState()
	lines[#lines + 1] = ("Target: %s."):format(target == "attackable" and "an enemy" or target == "none" and "none" or "unknown")
	for _, st in ipairs(P.states or {}) do
		if st.family then
			lines[#lines + 1] = ("%s: %s%s%s."):format(WL.Label(st.family), st.state, st.next and ", next" or "", st.low and ", falling off" or "")
		end
	end
	return lines
end
