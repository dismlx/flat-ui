local _, ns = ...

local Kit = {}
ns.ClassKit = Kit

local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, value = pcall(fn, ...)
	if not ok or ns.IsSecret(value) then
		return nil
	end
	return value
end
Kit.Ask = Ask

local function Text(value)
	return type(value) == "string" and not ns.IsSecret(value) and value ~= ""
end
Kit.Text = Text

local function Whole(value)
	return ns.Finite(value) and value > 0 and value == math.floor(value)
end
Kit.Whole = Whole

local function Known(id)
	local book = C_SpellBook
	if type(book) == "table" and type(book.IsSpellKnown) == "function" then
		return Ask(book.IsSpellKnown, id) == true
	end
	if type(IsSpellKnown) == "function" then
		return Ask(IsSpellKnown, id) == true
	end
	return false
end

local function FindKnown(family)
	for index = #family.ids, 1, -1 do
		if Known(family.ids[index]) then
			return family.ids[index]
		end
	end
	for _, name in ipairs(family.names) do
		local ok, ids = pcall(ns.SpellRanks, name)
		if ok and type(ids) == "table" then
			local best
			for _, id in ipairs(ids) do
				if Whole(id) and (best == nil or id > best) then
					best = id
				end
			end
			if best then
				return best
			end
		end
	end
	return nil
end

Kit.FindKnown = FindKnown

local function DefaultPlace(default, order, key)
	local at
	for index, each in ipairs(default) do
		if each == key then
			at = index
			break
		end
	end
	if not at then
		return #order + 1
	end
	local rank = {}
	for index, each in ipairs(default) do
		rank[each] = index
	end
	local place = nil
	for index, each in ipairs(order) do
		if rank[each] and rank[each] < at then
			place = index + 1
		end
	end
	if place then
		return place
	end
	for index, each in ipairs(order) do
		if rank[each] and rank[each] > at then
			return index
		end
	end
	return #order + 1
end

local function Own(object)
	ns.Own[object] = true
	return object
end
Kit.Own = Own

local function Try(object, method, ...)
	local fn = object and object[method]
	if type(fn) ~= "function" then
		return false
	end
	return pcall(fn, object, ...)
end
Kit.Try = Try

local function Tex(parent, layer, sub)
	local texture = Own(parent:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0))
	return texture
end
Kit.Tex = Tex

local function Colour(texture, c, a)
	texture:SetColorTexture(c[1], c[2], c[3], a or 1)
end
Kit.Colour = Colour

function Kit.Visuals(P, K)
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
end

function Kit.Buttons(WL, S, K)
	local function Dark()
		return ns.ThemeDark ~= nil and ns.ThemeDark() == true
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

	S.Count, S.Known, S.Highest = Count, Known, Highest
	return S
end

function Kit.Core(C, spec)
	local T = spec.texts
	C.KEY, C.T, C.TOKEN = spec.key, T, spec.token
	C.known, C.fight, C.class = nil, false, nil
	C.Ask, C.Text, C.Whole = Ask, Text, Whole

	function C.Opt(name)
		return ns.Get(spec.key .. "." .. name)
	end

	function C.Class()
		if C.class then
			return C.class
		end
		if type(UnitClass) ~= "function" then
			return nil
		end
		local ok, _, token = pcall(UnitClass, "player")
		if ok and Text(token) then
			C.class = token
			return token
		end
		return nil
	end

	function C.Is()
		return C.Class() == spec.token
	end

	function C.On()
		return C.Is() and ns.Enabled(spec.key) == true
	end

	function C.Now()
		local now = Ask(GetTime)
		return ns.Finite(now) and now or 0
	end

	function C.Fighting()
		if type(InCombatLockdown) == "function" then
			return Ask(InCombatLockdown) == true
		end
		return C.fight == true
	end

	function C.SpellName(id)
		local spell = C_Spell
		if not (Whole(id) and type(spell) == "table") then
			return nil
		end
		local name = Ask(spell.GetSpellName, id)
		return Text(name) and name or nil
	end

	function C.SpellIcon(id)
		local spell = C_Spell
		if not (Whole(id) and type(spell) == "table") then
			return nil
		end
		local icon = Ask(spell.GetSpellTexture, id)
		return (ns.Finite(icon) or Text(icon)) and icon or nil
	end

	function C.Families()
		if C.list then
			return C.list
		end
		local list, byKey, byId, byName = {}, {}, {}, {}
		local function Add(family)
			if byKey[family.key] then
				return
			end
			list[#list + 1] = family
			byKey[family.key] = family
			family.set = {}
			for _, id in ipairs(family.ids) do
				byId[id] = family
				family.set[id] = true
			end
			for _, name in ipairs(family.names) do
				byName[name:lower()] = family
			end
		end
		for _, family in ipairs(spec.families) do
			Add(family)
		end
		for _, family in ipairs(spec.extras and spec.extras() or {}) do
			Add(family)
		end
		C.list, C.byKey, C.byId, C.byName = list, byKey, byId, byName
		return list
	end

	function C.Family(key)
		C.Families()
		return C.byKey[key]
	end

	function C.FamilyOfId(id)
		C.Families()
		return Whole(id) and C.byId[id] or nil
	end

	function C.FamilyOfName(name)
		C.Families()
		return Text(name) and C.byName[name:lower()] or nil
	end

	function C.KnownId(family)
		if not family then
			return nil
		end
		C.known = C.known or {}
		local id = C.known[family.key]
		if id == nil then
			id = FindKnown(family) or false
			C.known[family.key] = id
		end
		return id or nil
	end

	function C.Label(family)
		return family.label or C.SpellName(C.KnownId(family)) or family.names[1]
	end

	function C.FamilyIcon(family)
		return C.SpellIcon(C.KnownId(family) or family.ids[#family.ids]) or 134400
	end

	function C.Fitting()
		local out = {}
		for _, family in ipairs(C.Families()) do
			if C.KnownId(family) then
				out[#out + 1] = family
			end
		end
		return out
	end

	function C.Store()
		if not C.Is() then
			return nil
		end
		local char = ns.Character()
		if type(char) ~= "table" then
			return nil
		end
		local store = char[spec.store]
		if type(store) ~= "table" then
			store = {}
			char[spec.store] = store
		end
		if type(store.seen) ~= "table" then
			store.seen = {}
		end
		if type(store.order) ~= "table" then
			store.order = {}
			for _, key in ipairs(spec.default) do
				if C.KnownId(C.Family(key)) then
					store.order[#store.order + 1] = key
				end
			end
			for _, family in ipairs(C.Fitting()) do
				store.seen[family.key] = true
			end
		end
		return store
	end

	function C.Index(key)
		local store = C.Store()
		for index, each in ipairs(store and store.order or {}) do
			if each == key then
				return index
			end
		end
		return nil
	end

	function C.Order()
		local out, store = {}, C.Store()
		for _, key in ipairs(store and store.order or {}) do
			local family = C.Family(key)
			if family and C.KnownId(family) then
				out[#out + 1] = family
			end
		end
		return out
	end

	function C.Learn()
		C.known = nil
		local store = C.Store()
		if not store then
			return false
		end
		local changed = false
		for _, key in ipairs(spec.default) do
			if not store.seen[key] and C.KnownId(C.Family(key)) then
				store.seen[key] = true
				if not C.Index(key) then
					table.insert(store.order, DefaultPlace(spec.default, store.order, key), key)
					changed = true
				end
			end
		end
		for _, family in ipairs(C.Fitting()) do
			store.seen[family.key] = true
		end
		return changed
	end

	function C.Changed()
		for _, part in ipairs({ C.Panel, C.Picker }) do
			if type(part) == "table" and type(part.Changed) == "function" then
				pcall(part.Changed)
			end
		end
		if type(ns.RefreshPanel) == "function" then
			pcall(ns.RefreshPanel)
		end
	end

	function C.Toggle(key, on)
		local store, family = C.Store(), C.Family(key)
		if not (store and family) then
			return false
		end
		store.seen[key] = true
		local at = C.Index(key)
		if on and not at then
			store.order[#store.order + 1] = key
		elseif not on and at then
			table.remove(store.order, at)
		else
			return false
		end
		C.Changed()
		return true
	end

	function C.MoveTo(from, to)
		local store = C.Store()
		local order = store and store.order
		if not (order and order[from]) then
			return false
		end
		to = math.max(1, math.min(#order, to))
		if to == from then
			return false
		end
		local key = table.remove(order, from)
		table.insert(order, to, key)
		C.Changed()
		return true
	end

	function C.Move(key, step)
		local at = C.Index(key)
		if not at then
			return false
		end
		local shown, place = C.Order(), nil
		for index, family in ipairs(shown) do
			if family.key == key then
				place = index
			end
		end
		if not place then
			return false
		end
		local to = step == "top" and 1 or step == "bottom" and #shown or place + step
		to = math.max(1, math.min(#shown, to))
		if to == place then
			return false
		end
		return C.MoveTo(at, C.Index(shown[to].key))
	end

	function C.Reset()
		local store = C.Store()
		if not store then
			return false
		end
		C.known = nil
		store.order = {}
		store.seen = {}
		for _, key in ipairs(spec.default) do
			if C.KnownId(C.Family(key)) then
				store.order[#store.order + 1] = key
			end
		end
		C.Changed()
		return true
	end

	function C.Ordinal(n)
		return T.ORDINALS[n] or (n .. "th")
	end

	function C.Place(key)
		local shown = 0
		for _, family in ipairs(C.Order()) do
			shown = shown + 1
			if family.key == key then
				return shown
			end
		end
		return nil
	end

	function C.Unused()
		return not C.Is()
	end

	function C.SpellLines()
		local rows, offs = {}, {}
		for _, family in ipairs(C.Order()) do
			rows[#rows + 1] = { family.key, T.ON_LINE:format(C.Label(family), C.Ordinal(#rows + 1)) }
		end
		for _, family in ipairs(C.Fitting()) do
			if not C.Index(family.key) then
				offs[#offs + 1] = { family.key, T.OFF_LINE:format(C.Label(family)), C.Label(family) }
			end
		end
		table.sort(offs, function(a, b)
			return a[3] < b[3]
		end)
		for _, row in ipairs(offs) do
			rows[#rows + 1] = { row[1], row[2] }
		end
		return rows
	end

	function C.OnLines()
		local rows = {}
		for _, family in ipairs(C.Order()) do
			rows[#rows + 1] = { family.key, T.PLACE_LINE:format(C.Label(family), C.Ordinal(#rows + 1)) }
		end
		return rows
	end

	function C.SpellPick(key)
		local family = C.Family(key)
		if not (family and C.KnownId(family)) then
			return false, T.NO_SPELL
		end
		local on = C.Index(key) == nil
		C.Toggle(key, on)
		if on then
			return true, T.ADDED:format(C.Label(family), C.Ordinal(C.Place(key) or 1))
		end
		return true, T.REMOVED:format(C.Label(family))
	end

	local function Shift(key, step)
		local family = C.Family(key)
		if not (family and C.Index(key)) then
			return false, T.NO_SPELL
		end
		C.Move(key, step)
		return true, T.MOVED:format(C.Label(family), C.Ordinal(C.Place(key) or 1))
	end

	function C.Earlier(key)
		return Shift(key, -1)
	end

	function C.Later(key)
		return Shift(key, 1)
	end

	return C
end

function Kit.Module(C, spec)
	local T = C.T
	local function Each(name, ...)
		for _, part in ipairs(spec.parts) do
			local obj = C[part]
			local fn = type(obj) == "table" and obj[name]
			if type(fn) == "function" then
				local ok, err = pcall(fn, ...)
				if not ok then
					geterrorhandler()(err)
				end
			end
		end
	end
	C.Each = Each

	function C.Sync()
		Each("Sync")
	end

	function C.Shown(part, option)
		return function()
			if not C.On() or not C.Opt(option) then
				return false
			end
			local fn = C[part] and C[part].Shown
			return type(fn) ~= "function" or fn(option) ~= false
		end
	end

	function C.Moved()
		Each("Placed")
	end

	function C.Status()
		if not C.Is() then
			return { T.UNUSED }
		end
		local names = {}
		for _, family in ipairs(C.Order()) do
			names[#names + 1] = C.Label(family)
		end
		local lines = { #names > 0 and T.ORDER:format(table.concat(names, ", ")) or T.ORDER_NONE }
		for _, part in ipairs(spec.parts) do
			local fn = type(C[part]) == "table" and C[part].Status
			if type(fn) == "function" then
				local ok, more = pcall(fn)
				if ok and type(more) == "table" then
					for _, line in ipairs(more) do
						lines[#lines + 1] = line
					end
				end
			end
		end
		return lines
	end

	function C.Sample(seconds, stop)
		C.sampling = not stop
		Each("Sample", not stop)
		if stop or not (C_Timer and C_Timer.After) then
			return
		end
		C.sampleToken = (C.sampleToken or 0) + 1
		local mine = C.sampleToken
		C_Timer.After(seconds or 8, function()
			if C.sampleToken == mine and not C.testMode then
				C.Sample(nil, true)
			end
		end)
	end

	function C.Slash(rest)
		local word = type(rest) == "string" and rest:lower():match("^%s*(.-)%s*$") or ""
		if not C.Is() then
			print(T.NOT)
			return
		elseif not ns.Enabled(spec.key) then
			print(T.OFF)
			return
		end
		if word == "" or word == "spells" then
			if C.Fighting() then
				print(T.OPEN_FIGHT)
				return
			end
			if C.Picker and C.Picker.Open then
				C.Picker.Open()
			end
		elseif word == "reset" then
			C.Reset()
			print(T.RESET)
		elseif word == "test" then
			C.Sample(8)
		elseif word == "status" then
			for _, line in ipairs(C.Status()) do
				print(line)
			end
		else
			for _, line in ipairs(T.HELP) do
				print(line)
			end
		end
	end

	local function Mine(unit)
		return not ns.IsSecret(unit) and unit == "player"
	end

	local function Always()
		return true
	end

	local events = {
		PLAYER_ENTERING_WORLD = { Always, function()
			C.fight = Ask(InCombatLockdown) == true
			C.Learn()
			C.Sync()
		end },
		SPELLS_CHANGED = { Always, function()
			C.Learn()
			Each("Spells")
			C.Sync()
		end },
		PLAYER_REGEN_DISABLED = { Always, function()
			C.fight = true
			Each("Fight", true)
		end },
		PLAYER_REGEN_ENABLED = { Always, function()
			C.fight = false
			Each("Fight", false)
		end },
		PLAYER_TARGET_CHANGED = { Always, function()
			Each("Target")
		end },
		UNIT_AURA = { function(unit)
			return not ns.IsSecret(unit) and (unit == "target" or unit == "player")
		end, function(unit)
			Each("Aura", unit)
		end },
		UNIT_SPELLCAST_SUCCEEDED = { Mine, function(...)
			Each("Succeeded", ...)
		end },
		UNIT_HEALTH = { function(unit)
			return not ns.IsSecret(unit) and (unit == "target" or unit == "player")
		end, function(unit)
			Each("Health", unit)
		end },
		UNIT_POWER_UPDATE = { Mine, function(...)
			Each("Power", ...)
		end },
		UNIT_MAXPOWER = { Mine, function(...)
			Each("Power", ...)
		end },
		SPELL_UPDATE_COOLDOWN = { Always, function()
			Each("Cooldowns")
		end },
		SPELL_UPDATE_USABLE = { Always, function()
			Each("Usable")
		end },
		UPDATE_SHAPESHIFT_FORM = { Always, function()
			Each("Form")
		end },
		UPDATE_SHAPESHIFT_FORMS = { Always, function()
			Each("Form")
		end },
		PLAYER_TOTEM_UPDATE = { Always, function(...)
			Each("Totems", ...)
		end },
		UNIT_INVENTORY_CHANGED = { Mine, function()
			Each("Weapons")
		end },
		BAG_UPDATE_DELAYED = { Always, function()
			Each("Bags")
		end },
	}
	C.events = events

	ns.Register(spec.key, {
		label = spec.label,
		counted = false,
		Start = function()
			if not C.Is() then
				return
			end
			C.fight = Ask(InCombatLockdown) == true
			C.Learn()
			C.Sync()
		end,
		Refresh = function()
			if not C.Is() then
				return
			end
			C.Sync()
		end,
		slash = { [spec.slash] = function(rest)
			C.Slash(rest)
		end },
		help = T.HELP,
		Status = function()
			return C.Status()
		end,
	})

	for event, pair in pairs(events) do
		ns.AddEvent(spec.key, event, pair[2], function(...)
			return C.Is() and pair[1](...)
		end)
	end

	if ns.TestMode then
		ns.TestMode.Register(spec.key, { module = spec.key, label = spec.label, every = 4,
			Start = function()
				if C.Is() then
					C.testMode = true
					C.Sample(nil, false)
				end
			end,
			Stop = function()
				C.testMode = false
				if C.Is() then
					C.Sample(nil, true)
				end
			end,
			Tick = function()
				if C.testMode then
					Each("SampleTick")
				end
			end })
	end
	return C
end

function Kit.Texts(name, word)
	local lower = name:lower()
	return {
		UNUSED = name .. ": not used, your character is not a " .. lower .. ".",
		ORDER = name .. ": priority panel: %s.",
		ORDER_NONE = name .. ": priority panel: no spell on it yet.",
		PANEL_NOW = name .. ": the panel now: %s.",
		OPEN_FIGHT = "Flat UI: the spell list opens out of a fight.",
		RESET = "Flat UI: the " .. lower .. " priority panel is back to its first order.",
		OFF = "Flat UI: " .. name .. " tools are off. Tick " .. name .. " tools on the " .. name .. " page.",
		NOT = "Flat UI: " .. name .. " tools are for " .. word .. " only.",
		ADDED = "%s is on the priority panel, %s.",
		REMOVED = "%s is off the priority panel.",
		MOVED = "%s is %s on the priority panel.",
		NO_SPELL = "No such spell on the list.",
		ON_LINE = "%s: on, %s",
		OFF_LINE = "%s: off",
		PLACE_LINE = "%s: %s",
		HELP = {
			"/flatui " .. lower .. " - open the priority panel's spell list",
			"/flatui " .. lower .. " reset - put back the first order",
			"/flatui " .. lower .. " test - show the panel and buttons as samples",
			"/flatui " .. lower .. " status - what the panel and buttons show now",
		},
		ORDINALS = { "1st", "2nd", "3rd" },
	}
end

function Kit.PickerK(name, title)
	return {
		NAME = name, W = 300, PAD = 8, BAR = 24, ROW = 22, ICON = 16, BOX = 14, GRIP = 12, ARROW = 16, HEAD = 18, FOOT = 46, RULE = 9,
		TITLE = title, ON = "On the panel", OFF = "Not on the panel", NONE_ON = "No spell on the panel: tick one below.", NONE_OFF = "Every spell you know is on the panel.",
		RESET = "Put back the first order", FOOT_LINE = "Changes apply at once and are kept for this character.",
		UP = { "Move up", "Shift-click: to the top of the list." }, DOWN = { "Move down", "Shift-click: to the bottom of the list." },
		GRIP_TIP = { "Drag to move", "Press here and drag the row to its new place." }, CLOSE_TIP = "Close",
		DIM = { 0.66, 0.68, 0.62 }, ACCENT = { 1, 0.82, 0 }, LINE = { 1, 0.82, 0, 0.9 }, WHITE = "Interface\\Buttons\\WHITE8X8", CROP = 0.08,
	}
end

function Kit.Class(C, cfg)
	C.D = C.D or {}
	C.D.GROUP_WORDS = C.D.GROUP_WORDS or {}
	Kit.Core(C, { key = cfg.key, token = cfg.token, store = cfg.key, families = C.D.FAMILIES, default = C.D.DEFAULT, texts = Kit.Texts(cfg.label, cfg.plural) })
	C.Panel = Kit.Panel(C, C.Panel or {}, Kit.PanelK(cfg.panel, cfg.spotY))
	C.Picker = Kit.Picker(C, { rows = {}, offRows = {}, drag = nil }, Kit.PickerK(cfg.picker, cfg.label .. " priority"))
	local parts = { "Panel", "Picker" }
	for _, part in ipairs(cfg.parts or {}) do
		parts[#parts + 1] = part
	end
	Kit.Module(C, { key = cfg.key, label = cfg.label, slash = cfg.key, parts = parts })
	local prefix = cfg.label
	ns[prefix .. "Unused"] = C.Unused
	ns[prefix .. "SpellLines"] = C.SpellLines
	ns[prefix .. "OnLines"] = C.OnLines
	ns[prefix .. "SpellPick"] = C.SpellPick
	ns[prefix .. "Earlier"] = C.Earlier
	ns[prefix .. "Later"] = C.Later
	ns[prefix .. "Moved"] = C.Moved
	ns[prefix .. "ShownPanel"] = C.Shown("Panel", "panel")
	ns[prefix .. "LookChanged"] = function()
		if C.On() and not C.Fighting() and C.Panel.Changed then
			pcall(C.Panel.Changed)
		end
	end
	return C
end

function ns.TrackerTarget()
	local exists = Ask(UnitExists, "target")
	if exists == nil then
		return nil
	elseif exists ~= true then
		return "none"
	end
	local attack, dead = Ask(UnitCanAttack, "player", "target"), Ask(UnitIsDeadOrGhost, "target")
	if attack == nil or dead == nil then
		return nil
	end
	return (attack == true and dead ~= true) and "attackable" or "none"
end
