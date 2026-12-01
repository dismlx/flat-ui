local _, ns = ...

local WL = ns.Warlock
local D = WL.D
local S = { stones = {}, summons = {}, pets = {}, marks = {}, looks = {}, petSlots = {}, last = {} }
WL.Shards = S

local K = {
	SHARDS = "FlatUIWarlockShards", STONES = "FlatUIWarlockStones", SUMMONS = "FlatUIWarlockSummons", PET = "FlatUIWarlockPet", TAP = "FlatUIWarlockLifeTap",
	GAP = 3, COUNT_W = 71, COUNT_H = 33, TAP_SIZE = 38, CROP = 0.08, PET_MAX = 4, PET_SLOTS = 10,
	WHITE = "Interface\\Buttons\\WHITE8X8", RED = { 0.9, 0.2, 0.2 }, AMBER = { 1, 0.7, 0.2 }, GOLD = { 1, 0.82, 0 }, EDGE = { 0, 0, 0 },
	SPOTS = { FlatUIWarlockShards = { 0, 330 }, FlatUIWarlockStones = { -260, 252 }, FlatUIWarlockSummons = { 300, 252 }, FlatUIWarlockPet = { 300, 292 },
		FlatUIWarlockLifeTap = { -200, 330 } },
	ANCHOR = { FlatUIWarlockSummons = { "BOTTOMRIGHT", 90 }, FlatUIWarlockPet = { "BOTTOMLEFT", -71.5 } },
	TIP_SHARDS = "Soul Shards in your bags: %d.", TIP_USE = "Click: use your %s. Right-click: make one.", TIP_MAKE = "Click: make one (1 Soul Shard).",
	TIP_CAST = "Click: cast it.", TIP_TAP = "Click: cast Life Tap. You can cast it %d more times at your health now.", TIP_TAP_PLAIN = "Click: cast Life Tap.",
	STATUS = "Warlock: Soul Shards: %d. Stones: %s.", STONE_PART = "%s %d",
	WAIT = "Warlock: the buttons change as the fight ends.",
	BACK = { 0, 0, 0 }, BACK_A = 0.7, WHITE_TEXT = { 1, 1, 1 },
	NIGHT = { CELL = { 1, 1, 1 }, CELL_A = 0.07, PET_A = 0.06, TAP = { 0.353, 0.784, 0.471 }, TAP_A = 0.2, TAP_PX = 1.8, EDGE_PX = 1,
		BOX = { 0.761, 0.227, 0.42 }, BOX_A = 0.25, RED = { 1, 0.42, 0.42 }, AMBER = { 1, 0.82, 0.4 } },
}
S.K = K

local function Dark()
	return ns.ThemeDark ~= nil and ns.ThemeDark() == true
end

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

local function Count(id)
	local item = C_Item
	if type(item) ~= "table" or type(item.GetItemCount) ~= "function" then
		return 0
	end
	local ok, n = pcall(item.GetItemCount, id, false, true)
	if ok and ns.Finite(n) and n > 0 then
		return n
	end
	return 0
end
S.Count = Count

local function Known(id)
	local book = C_SpellBook
	if type(book) == "table" and type(book.IsSpellKnown) == "function" then
		return WL.Ask(book.IsSpellKnown, id) == true
	end
	return false
end

local function Highest(list)
	for index = #list, 1, -1 do
		if Known(list[index]) then
			return list[index]
		end
	end
	return nil
end

function S.Spot(name, point)
	if type(ns.MoverSpot) == "function" then
		local ok, x, y = pcall(ns.MoverSpot, name, point or "BOTTOM")
		if ok and ns.Finite(x) and ns.Finite(y) then
			return x, y
		end
	end
	return nil
end

function S.Holder(name, width, height)
	local holder = S[name]
	if holder then
		return holder
	end
	holder = Own(CreateFrame("Frame", name, UIParent))
	holder:SetSize(width, height)
	holder:SetFrameStrata("MEDIUM")
	S[name] = holder
	S.PlaceOne(name)
	return holder
end

function S.PlaceOne(name)
	local holder = S[name]
	if not holder or WL.Fighting() then
		return
	end
	local anchor = K.ANCHOR[name]
	local point = anchor and anchor[1] or "BOTTOM"
	local x, y = S.Spot(name, point)
	holder:ClearAllPoints()
	if x then
		holder:SetPoint(point, UIParent, "BOTTOMLEFT", x, y)
	else
		local spot = K.SPOTS[name]
		holder:SetPoint(point, UIParent, "BOTTOM", spot[1] + (anchor and anchor[2] or 0), spot[2])
	end
end

function S.Placed()
	if WL.Fighting() then
		S.Queue()
		return
	end
	for name in pairs(K.SPOTS) do
		S.PlaceOne(name)
	end
end

function S.Edges(button, px)
	local list = {}
	for index = 1, 4 do
		local edge = Own(button:CreateTexture(nil, "OVERLAY", nil, 5))
		edge:Hide()
		list[index] = edge
	end
	list[1]:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
	list[1]:SetPoint("BOTTOMRIGHT", button, "TOPRIGHT", 0, -px)
	list[2]:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, px)
	list[2]:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
	list[3]:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
	list[3]:SetPoint("BOTTOMRIGHT", button, "BOTTOMLEFT", px, 0)
	list[4]:SetPoint("TOPLEFT", button, "TOPRIGHT", -px, 0)
	list[4]:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
	return list
end

function S.Dress(look)
	local N = K.NIGHT
	if not Dark() then
		look.back:SetColorTexture(K.BACK[1], K.BACK[2], K.BACK[3], K.BACK_A)
		for _, edge in ipairs(look.edges) do
			edge:Hide()
		end
		return
	end
	local back, alpha = N.CELL, N.CELL_A
	local r, g, b = ns.WindowColour("general.border")
	if look.kind == "pet" then
		alpha = N.PET_A
	elseif look.kind == "tap" then
		back, alpha = N.TAP, N.TAP_A
		r, g, b = N.TAP[1], N.TAP[2], N.TAP[3]
	end
	look.back:SetColorTexture(back[1], back[2], back[3], alpha)
	for _, edge in ipairs(look.edges) do
		edge:SetColorTexture(r, g, b, 1)
		edge:Show()
	end
end

function S.DressAll()
	for _, look in pairs(S.looks) do
		S.Dress(look)
	end
	S.CountTone(S.shards)
end

function S.Look(button, size, kind)
	local look = { button = button, kind = kind or "cell" }
	look.back = Own(button:CreateTexture(nil, "BACKGROUND"))
	look.back:SetAllPoints(button)
	look.back:SetColorTexture(K.BACK[1], K.BACK[2], K.BACK[3], K.BACK_A)
	look.edges = S.Edges(button, look.kind == "tap" and K.NIGHT.TAP_PX or K.NIGHT.EDGE_PX)
	look.icon = Own(button:CreateTexture(nil, "ARTWORK"))
	look.icon:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
	look.icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
	look.icon:SetTexCoord(K.CROP, 1 - K.CROP, K.CROP, 1 - K.CROP)
	local made, cd = pcall(CreateFrame, "Cooldown", nil, button, "CooldownFrameTemplate")
	if made and cd then
		Own(cd)
		cd:SetAllPoints(look.icon)
		Try(cd, "SetDrawEdge", false)
		Try(cd, "SetHideCountdownNumbers", true)
		look.cd = cd
	end
	local top = Own(CreateFrame("Frame", nil, button))
	top:SetAllPoints(button)
	top:SetFrameLevel(button:GetFrameLevel() + 4)
	look.top = top
	look.count = ns.OwnText(top, "OVERLAY", "NumberFontNormal")
	if look.count then
		look.count:SetPoint("BOTTOMRIGHT", top, "BOTTOMRIGHT", -2, 2)
	end
	look.dot = Own(top:CreateTexture(nil, "OVERLAY"))
	look.dot:SetSize(5, 5)
	look.dot:SetPoint("TOPRIGHT", top, "TOPRIGHT", -2, -2)
	look.dot:SetColorTexture(K.RED[1], K.RED[2], K.RED[3], 1)
	look.dot:Hide()
	look.auto = Own(top:CreateTexture(nil, "OVERLAY"))
	look.auto:SetSize(6, 6)
	look.auto:SetPoint("TOPLEFT", top, "TOPLEFT", 2, -2)
	look.auto:SetColorTexture(K.GOLD[1], K.GOLD[2], K.GOLD[3], 1)
	look.auto:Hide()
	button:SetSize(size, size)
	S.looks[button] = look
	S.Dress(look)
	return look
end

function S.Secure(name, parent, size, kind)
	if WL.Fighting() then
		return nil
	end
	local made, button = pcall(CreateFrame, "Button", name, parent, "SecureActionButtonTemplate")
	if not made or not button then
		return nil
	end
	Own(button)
	button:RegisterForClicks("AnyUp", "AnyDown")
	local look = S.Look(button, size, kind)
	button:SetScript("OnEnter", function()
		S.Tip(button)
	end)
	button:SetScript("OnLeave", function()
		if GameTooltip then
			Try(GameTooltip, "Hide")
		end
	end)
	return button, look
end

function S.Plain(parent, size, kind)
	local button = Own(CreateFrame("Frame", nil, parent))
	local look = S.Look(button, size, kind)
	return button, look
end

function S.Attr(button, pairsList)
	if WL.Fighting() then
		return false
	end
	local wanted = {}
	for i = 1, #pairsList, 2 do
		wanted[pairsList[i]] = pairsList[i + 1]
	end
	S.attrs = S.attrs or setmetatable({}, { __mode = "k" })
	local old = S.attrs[button] or {}
	for key in pairs(old) do
		if wanted[key] == nil then
			button:SetAttribute(key, nil)
		end
	end
	for key, value in pairs(wanted) do
		if old[key] ~= value then
			button:SetAttribute(key, value)
		end
	end
	S.attrs[button] = wanted
	return true
end

function S.Size()
	local size = WL.Opt("buttonSize")
	return ns.Finite(size) and size or 32
end

function S.Queue()
	if S.queued then
		return
	end
	S.queued = true
	ns.OutOfCombat(function()
		S.queued = false
		S.Apply()
	end)
end

function S.StoneInfo(stone)
	local carried, total = nil, 0
	for _, id in ipairs(stone.items) do
		local n = Count(id)
		if n > 0 then
			total = total + n
			carried = carried or id
		end
	end
	return carried, total, Highest(stone.make)
end

function S.StoneAttrs(stone, carried, make)
	local list = {}
	if carried then
		if stone.macro then
			list = { "*type1", "macro", "*macrotext1", "/use [@target,help,nodead][@player] item:" .. carried }
		else
			list = { "*type1", "item", "*item1", "item:" .. carried }
			if stone.slot then
				list[#list + 1] = "*target-slot1"
				list[#list + 1] = stone.slot
			end
		end
	elseif make then
		list = { "*type1", "spell", "*spell1", make }
	end
	if make then
		list[#list + 1] = "*type2"
		list[#list + 1] = "spell"
		list[#list + 1] = "*spell2"
		list[#list + 1] = make
	end
	return list
end

function S.ApplyStones()
	local on = WL.On() and WL.Opt("stones") == true and not WL.sampling
	local holder = S.FlatUIWarlockStones
	if not on then
		if holder then
			holder:Hide()
		end
		return
	end
	local size = S.Size()
	holder = S.Holder(K.STONES, size * 2 + K.GAP, size * 2 + K.GAP)
	holder:SetSize(size * 2 + K.GAP, size * 2 + K.GAP)
	holder:Show()
	for index, stone in ipairs(D.STONES) do
		local rec = S.stones[index]
		if not rec then
			local button, look = S.Secure("FlatUIWarlockStone" .. index, holder, size)
			if not button then
				return
			end
			rec = { button = button, look = look, stone = stone }
			S.stones[index] = rec
		end
		local col, row = (index - 1) % 2, math.floor((index - 1) / 2)
		rec.button:SetSize(size, size)
		rec.button:ClearAllPoints()
		rec.button:SetPoint("TOPLEFT", holder, "TOPLEFT", col * (size + K.GAP), -row * (size + K.GAP))
		local carried, total, make = S.StoneInfo(stone)
		rec.carried, rec.total, rec.make = carried, total, make
		S.Attr(rec.button, S.StoneAttrs(stone, carried, make))
		rec.button:SetShown(carried ~= nil or make ~= nil)
	end
	S.PaintStones()
end

function S.PaintStones()
	local shards = Count(D.SHARD)
	for _, rec in ipairs(S.stones) do
		local carried, total = S.StoneInfo(rec.stone)
		rec.total = total
		local look = rec.look
		local icon = carried and WL.Ask(C_Item and C_Item.GetItemIconByID, carried) or WL.SpellIcon(rec.make) or WL.Ask(C_Item and C_Item.GetItemIconByID, rec.stone.items[1])
		look.icon:SetTexture(icon or 134400)
		if look.count then
			look.count:SetText(tostring(total))
		end
		local usable = carried ~= nil or S.CanCast(rec.make)
		S.Dim(look, usable, carried == nil and shards == 0)
		S.Cooldown(look, carried, carried == nil and rec.make or nil)
	end
end

function S.CanCast(id)
	if not id then
		return false
	end
	local spell = C_Spell
	if type(spell) ~= "table" or type(spell.IsSpellUsable) ~= "function" then
		return true
	end
	local ok, usable = pcall(spell.IsSpellUsable, id)
	if not ok or ns.IsSecret(usable) then
		return S.last[id] ~= false
	end
	S.last[id] = usable == true
	return usable == true
end

function S.Dim(look, usable, noShard)
	look.icon:SetDesaturated(not usable)
	look.icon:SetAlpha(usable and 1 or 0.5)
	look.dot:SetShown(noShard and true or false)
end

function S.Cooldown(look, item, spell)
	local cd = look.cd
	if not cd then
		return
	end
	if item and C_Item and type(C_Item.GetItemCooldown) == "function" then
		local ok, start, duration = pcall(C_Item.GetItemCooldown, item)
		if ok then
			pcall(cd.SetCooldown, cd, start, duration)
		end
	elseif spell and C_Spell and type(C_Spell.GetSpellCooldown) == "function" then
		local ok, info = pcall(C_Spell.GetSpellCooldown, spell)
		if ok and type(info) == "table" and not ns.IsSecret(info) then
			pcall(cd.SetCooldown, cd, info.startTime, info.duration)
		end
	end
end

function S.ApplySummons()
	local on = WL.On() and WL.Opt("summons") == true and not WL.sampling
	local holder = S.FlatUIWarlockSummons
	if not on then
		if holder then
			holder:Hide()
		end
		return
	end
	local size = S.Size()
	holder = S.Holder(K.SUMMONS, (size + K.GAP) * #D.SUMMONS - K.GAP, size)
	holder:SetSize((size + K.GAP) * #D.SUMMONS - K.GAP, size)
	holder:Show()
	local shown = 0
	for index, summon in ipairs(D.SUMMONS) do
		local rec = S.summons[index]
		if not rec then
			local button, look = S.Secure("FlatUIWarlockSummon" .. index, holder, size)
			if not button then
				return
			end
			rec = { button = button, look = look, summon = summon }
			S.summons[index] = rec
		end
		local known = Known(summon.id)
		rec.button:SetSize(size, size)
		rec.button:ClearAllPoints()
		if known then
			rec.button:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -shown * (size + K.GAP), 0)
			shown = shown + 1
			S.Attr(rec.button, { "*type1", "spell", "*spell1", summon.id })
		else
			S.Attr(rec.button, {})
		end
		rec.known = known
		rec.button:SetShown(known)
	end
	S.PaintSummons()
end

function S.PaintSummons()
	local shards = Count(D.SHARD)
	for _, rec in ipairs(S.summons) do
		if rec.known then
			rec.look.icon:SetTexture(WL.SpellIcon(rec.summon.id) or 134400)
			if rec.look.count then
				rec.look.count:SetText("")
			end
			S.Dim(rec.look, S.CanCast(rec.summon.id), rec.summon.shards > 0 and shards == 0)
			S.Cooldown(rec.look, nil, rec.summon.id)
		end
	end
end

function S.PetKeys()
	local found = {}
	if type(GetPetActionInfo) ~= "function" then
		return found
	end
	local rank = {}
	for index, name in ipairs(D.PET_KEYS) do
		rank[name] = index
	end
	for slot = 1, K.PET_SLOTS do
		local ok, name, texture, isToken, _, autoAllowed, autoOn = pcall(GetPetActionInfo, slot)
		if ok and WL.Text(name) and not ns.IsSecret(isToken) and not isToken and rank[name] then
			found[#found + 1] = { slot = slot, name = name, icon = (not ns.IsSecret(texture)) and texture or nil, rank = rank[name],
				auto = not ns.IsSecret(autoAllowed) and not ns.IsSecret(autoOn) and autoAllowed and autoOn and true or false }
		end
	end
	table.sort(found, function(a, b)
		return a.rank < b.rank
	end)
	while #found > K.PET_MAX do
		table.remove(found)
	end
	return found
end

function S.ApplyPet()
	local on = WL.On() and WL.Opt("petKeys") == true and not WL.sampling
	local holder = S.FlatUIWarlockPet
	local pet = WL.Ask(UnitExists, "pet") == true
	if not on then
		if holder then
			holder:Hide()
		end
		return
	end
	local size = S.Size()
	holder = S.Holder(K.PET, (size + K.GAP) * K.PET_MAX - K.GAP, size)
	holder:SetSize((size + K.GAP) * K.PET_MAX - K.GAP, size)
	local keys = pet and S.PetKeys() or {}
	S.petSlots = keys
	for index = 1, K.PET_MAX do
		local rec = S.pets[index]
		if not rec then
			local button, look = S.Secure("FlatUIWarlockPet" .. index, holder, size, "pet")
			if not button then
				return
			end
			rec = { button = button, look = look }
			S.pets[index] = rec
		end
		local key = keys[index]
		rec.key = key
		rec.button:SetSize(size, size)
		rec.button:ClearAllPoints()
		rec.button:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", (index - 1) * (size + K.GAP), 0)
		if key then
			S.Attr(rec.button, { "*type1", "pet", "*action1", key.slot })
			rec.look.icon:SetTexture(key.icon or 134400)
			rec.look.auto:SetShown(key.auto)
		else
			S.Attr(rec.button, {})
		end
		rec.button:SetShown(key ~= nil)
	end
	holder:SetShown(#keys > 0)
end

function S.LifeTapId()
	return Highest(D.LifeTapRanks())
end

function S.Cost(id)
	local spell = C_Spell
	if not (id and type(spell) == "table" and type(spell.GetSpellPowerCost) == "function") then
		return nil
	end
	local ok, costs = pcall(spell.GetSpellPowerCost, id)
	if not ok or ns.IsSecret(costs) or type(costs) ~= "table" then
		return nil
	end
	local healthType = type(Enum) == "table" and type(Enum.PowerType) == "table" and Enum.PowerType.HealthCost or -2
	for _, entry in ipairs(costs) do
		if type(entry) == "table" and not ns.IsSecret(entry) then
			local kind, name, cost = entry.type, entry.name, entry.cost
			if not ns.IsSecret(kind) and not ns.IsSecret(name) and (kind == healthType or name == "HEALTH") and ns.Finite(cost) and cost > 0 then
				return cost
			end
		end
	end
	return nil
end

function S.Taps(id)
	local cost = S.Cost(id)
	if not cost then
		return nil
	end
	local okHealth, health = pcall(UnitHealth, "player")
	local okMost, most = pcall(UnitHealthMax, "player")
	if not (okHealth and okMost) or not ns.Finite(health) or not ns.Finite(most) then
		return nil
	end
	local keep = WL.Opt("lifeTapKeep")
	keep = ns.Finite(keep) and keep or 0
	return math.max(0, math.floor((health - most * keep / 100) / cost))
end

function S.Tones()
	if Dark() then
		return K.NIGHT.RED, K.NIGHT.AMBER, K.WHITE_TEXT
	end
	return K.RED, K.AMBER, K.WHITE_TEXT
end

function S.TapColour(text, n)
	local red, amber, white = S.Tones()
	local tone = n == 0 and red or n <= 2 and amber or white
	text:SetTextColor(tone[1], tone[2], tone[3])
end

function S.ApplyTap()
	local id = S.LifeTapId()
	local on = WL.On() and WL.Opt("lifeTap") == true and id ~= nil and not WL.sampling
	local holder = S.FlatUIWarlockLifeTap
	if not on then
		if holder then
			holder:Hide()
		end
		return
	end
	holder = S.Holder(K.TAP, K.TAP_SIZE, K.TAP_SIZE)
	holder:Show()
	if not S.tap then
		local button, look = S.Secure("FlatUIWarlockLifeTapButton", holder, K.TAP_SIZE, "tap")
		if not button then
			return
		end
		button:SetAllPoints(holder)
		S.tap = { button = button, look = look }
	end
	S.tap.id = id
	S.Attr(S.tap.button, { "*type1", "spell", "*spell1", id })
	S.tap.look.icon:SetTexture(WL.SpellIcon(id) or 134400)
	S.PaintTap()
end

function S.PaintTap()
	local tap = S.tap
	if not (tap and tap.look.count) then
		return
	end
	local n = S.Taps(tap.id)
	if n == nil then
		tap.look.count:SetText("")
	else
		tap.look.count:SetText(tostring(n))
		S.TapColour(tap.look.count, n)
	end
	tap.taps = n
end

function S.PaintButtonTaps()
	local on = WL.On() and WL.Opt("lifeTapButtons") == true
	for button, mark in pairs(S.marks) do
		mark.frame:SetShown(false)
		S.marks[button] = mark
	end
	if not on or type(ns.ButtonsFor) ~= "function" then
		return
	end
	local ok, buttons = pcall(ns.ButtonsFor, "spell", D.LIFE_TAP_KEY)
	if not ok or type(buttons) ~= "table" then
		return
	end
	for _, button in ipairs(buttons) do
		local mark = S.marks[button]
		if not mark and not WL.Fighting() then
			local frame = Own(CreateFrame("Frame", nil, button))
			frame:SetAllPoints(button)
			pcall(frame.SetFrameLevel, frame, (button:GetFrameLevel() or 0) + 5)
			local text = ns.OwnText(frame, "OVERLAY", "NumberFontNormal")
			if text then
				text:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
			end
			mark = { frame = frame, text = text }
			S.marks[button] = mark
		end
		if mark and mark.text then
			local id
			if type(ns.ButtonAction) == "function" then
				local okAction, kind, spellID = pcall(ns.ButtonAction, button)
				if okAction and kind == "spell" then
					id = spellID
				end
			end
			local n = id and S.Taps(id) or nil
			mark.text:SetText(n and tostring(n) or "")
			if n then
				S.TapColour(mark.text, n)
			end
			mark.frame:SetShown(n ~= nil)
		end
	end
end

function S.ApplyCount()
	local on = WL.On() and WL.Opt("shards") == true
	local frame = S.count
	if not on then
		if frame and not WL.Fighting() then
			frame:Hide()
		end
		return
	end
	if not frame then
		frame = S.Holder(K.SHARDS, K.COUNT_W, K.COUNT_H)
		local icon = Own(frame:CreateTexture(nil, "ARTWORK"))
		icon:SetSize(K.COUNT_H, K.COUNT_H)
		icon:SetPoint("LEFT", frame, "LEFT", 0, 0)
		icon:SetTexCoord(K.CROP, 1 - K.CROP, K.CROP, 1 - K.CROP)
		icon:SetTexture(WL.Ask(C_Item and C_Item.GetItemIconByID, D.SHARD) or D.SHARD_ICON)
		local text = ns.OwnText(frame, "OVERLAY", "NumberFontNormalHuge")
		if text then
			text:SetPoint("LEFT", icon, "RIGHT", 6, 0)
		end
		local box = Own(frame:CreateTexture(nil, "BACKGROUND"))
		box:SetAllPoints(frame)
		box:Hide()
		S.box = box
		frame.flatIcon, frame.flatText = icon, text
		frame:EnableMouse(true)
		frame:SetScript("OnEnter", function()
			S.CountTip()
		end)
		frame:SetScript("OnLeave", function()
			if GameTooltip then
				Try(GameTooltip, "Hide")
			end
		end)
		S.count = frame
	end
	if not WL.Fighting() then
		frame:Show()
	end
	S.PaintCount()
end

function S.PaintCount(value)
	local frame = S.count
	if not (frame and frame.flatText) then
		return
	end
	local n = value or Count(D.SHARD)
	S.shards = n
	frame.flatText:SetText(tostring(n))
	S.CountTone(n)
end

function S.CountTone(n)
	local frame = S.count
	if not (frame and frame.flatText) then
		return
	end
	local low = WL.Opt("shardsLow")
	low = ns.Finite(low) and low or 3
	local red, amber, white = S.Tones()
	local tone = white
	S.tone = "white"
	if n == 0 then
		tone, S.tone = red, "red"
	elseif low > 0 and ns.Finite(n) and n <= low then
		tone, S.tone = amber, "amber"
	end
	frame.flatText:SetTextColor(tone[1], tone[2], tone[3])
	if S.box then
		local box = K.NIGHT.BOX
		S.box:SetColorTexture(box[1], box[2], box[3], K.NIGHT.BOX_A)
		S.box:SetShown(Dark())
	end
end

function S.CountTip()
	if WL.Fighting() or not GameTooltip then
		return
	end
	Try(GameTooltip, "SetOwner", S.count, "ANCHOR_TOP")
	Try(GameTooltip, "SetText", K.TIP_SHARDS:format(Count(D.SHARD)))
	Try(GameTooltip, "Show")
end

function S.Tip(button)
	local tip = GameTooltip
	if WL.Fighting() or not tip then
		return
	end
	Try(tip, "SetOwner", button, "ANCHOR_TOP")
	for _, rec in ipairs(S.stones) do
		if rec.button == button then
			if rec.carried then
				Try(tip, "SetItemByID", rec.carried)
				local name = WL.Ask(C_Item and C_Item.GetItemNameByID, rec.carried) or rec.stone.label
				Try(tip, "AddLine", K.TIP_USE:format(name), 0.66, 0.68, 0.62, true)
			elseif rec.make then
				Try(tip, "SetSpellByID", rec.make)
				Try(tip, "AddLine", K.TIP_MAKE, 0.66, 0.68, 0.62, true)
			end
			Try(tip, "Show")
			return
		end
	end
	for _, rec in ipairs(S.summons) do
		if rec.button == button then
			Try(tip, "SetSpellByID", rec.summon.id)
			Try(tip, "AddLine", K.TIP_CAST, 0.66, 0.68, 0.62, true)
			Try(tip, "Show")
			return
		end
	end
	if S.tap and S.tap.button == button then
		Try(tip, "SetSpellByID", S.tap.id)
		Try(tip, "AddLine", S.tap.taps and K.TIP_TAP:format(S.tap.taps) or K.TIP_TAP_PLAIN, 0.66, 0.68, 0.62, true)
		Try(tip, "Show")
		return
	end
	for _, rec in ipairs(S.pets) do
		if rec.button == button and rec.key then
			Try(tip, "SetPetAction", rec.key.slot)
			Try(tip, "Show")
			return
		end
	end
end

function S.Apply()
	if not WL.IsWarlock() then
		return
	end
	S.ApplyCount()
	if WL.Fighting() then
		S.Queue()
		return
	end
	S.DressAll()
	S.Placed()
	S.ApplyStones()
	S.ApplySummons()
	S.ApplyPet()
	S.ApplyTap()
	S.PaintButtonTaps()
	S.SampleLook()
end

function S.Sync()
	S.Apply()
end

function S.Bags()
	S.PaintCount()
	if WL.Fighting() then
		S.PaintStones()
		S.Queue()
		return
	end
	S.Apply()
end

function S.Spells()
	S.Apply()
end

function S.Pet()
	if WL.Fighting() then
		S.Queue()
		return
	end
	S.ApplyPet()
end

function S.Cooldowns()
	S.PaintStones()
	S.PaintSummons()
end

function S.Usable()
	S.PaintStones()
	S.PaintSummons()
end

function S.Fight(on)
	if not on then
		S.Apply()
	end
end

function S.Health(unit)
	if unit == "player" then
		S.PaintTap()
		S.PaintButtonTaps()
	end
end

function S.Buttons()
	if not WL.Fighting() then
		S.PaintButtonTaps()
	end
end

function S.Sample(on)
	S.sampling = on and true or nil
	S.Apply()
	if not on and S.sample then
		S.sample:Hide()
	end
end

function S.SampleTick()
end

function S.SampleLook()
	if not S.sampling or WL.Fighting() then
		if S.sample then
			S.sample:Hide()
		end
		return
	end
	S.PaintCount(2)
	if not S.sample then
		local frame = Own(CreateFrame("Frame", nil, UIParent))
		frame:SetAllPoints(UIParent)
		S.sample = frame
		S.sampleParts = {}
		local size = S.Size()
		local function Row(name, list, kind)
			local x, y = S.Spot(name)
			local holder = Own(CreateFrame("Frame", nil, frame))
			holder:SetSize(1, 1)
			if x then
				holder:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", x, y)
			else
				holder:SetPoint("BOTTOM", UIParent, "BOTTOM", K.SPOTS[name][1], K.SPOTS[name][2])
			end
			for index, item in ipairs(list) do
				local button, look = S.Plain(holder, size, kind)
				button:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", item.x or (index - 1) * (size + K.GAP), item.y or 0)
				look.icon:SetTexture(item.icon or 134400)
				if look.count and item.count then
					look.count:SetText(tostring(item.count))
				end
				S.sampleParts[#S.sampleParts + 1] = button
			end
		end
		local stones = {}
		for index, stone in ipairs(D.STONES) do
			local col, row = (index - 1) % 2, math.floor((index - 1) / 2)
			stones[index] = { icon = WL.Ask(C_Item and C_Item.GetItemIconByID, stone.items[1]), count = index == 1 and 1 or 0,
				x = col * (size + K.GAP) - size, y = (1 - row) * (size + K.GAP) }
		end
		Row(K.STONES, stones)
		local summons = {}
		for index, summon in ipairs(D.SUMMONS) do
			summons[index] = { icon = WL.SpellIcon(summon.id) }
		end
		Row(K.SUMMONS, summons)
		local demon = WL.SpellIcon(697)
		Row(K.PET, { { icon = demon }, { icon = demon }, { icon = demon } }, "pet")
	end
	S.sample:Show()
end

function S.Status()
	if not WL.IsWarlock() then
		return {}
	end
	local parts = {}
	for _, stone in ipairs(D.STONES) do
		local _, total = S.StoneInfo(stone)
		parts[#parts + 1] = K.STONE_PART:format(stone.label, total)
	end
	return { K.STATUS:format(Count(D.SHARD), table.concat(parts, ", ")) }
end
