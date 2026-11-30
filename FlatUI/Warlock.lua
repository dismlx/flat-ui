local _, ns = ...

local WL = ns.Warlock
local D = WL.D
local KEY = "warlock"
WL.KEY = KEY

local T = {
	UNUSED = "Warlock: not used, your character is not a warlock.",
	ORDER = "Warlock: DoT priority: %s.",
	ORDER_NONE = "Warlock: DoT priority: no spell on the panel yet.",
	FIGHT = "Warlock: in fights, on and off come from the game; the next to cast and the pulse come from Flat UI's count from your casts.",
	SHARDS = "Warlock: Soul Shards: %d. Stones: %s.",
	SUMMON = "Warlock: summon lines: %d sent, %d held, %d refused.",
	OPEN_FIGHT = "Flat UI: the spell list opens out of a fight.",
	RESET = "Flat UI: the DoT priority panel is back to the Affliction order.",
	OFF = "Flat UI: Warlock tools are off. Tick Warlock tools on the Warlock page.",
	NOT = "Flat UI: Warlock tools are for warlocks only.",
	ADDED = "%s is on the DoT priority panel, %s.",
	REMOVED = "%s is off the DoT priority panel.",
	MOVED = "%s is %s on the DoT priority panel.",
	NO_SPELL = "No such spell on the list.",
	ON_LINE = "%s: on, %s",
	OFF_LINE = "%s: off",
	PLACE_LINE = "%s: %s",
	HELP = {
		"/flatui warlock - open the DoT priority spell list",
		"/flatui warlock reset - put back the Affliction order",
		"/flatui warlock test - show the panel, count and buttons as samples",
		"/flatui warlock summon test - sample summon lines, only in your own chat",
		"/flatui warlock check - what the panel and the DoT damage band know now",
	},
	ORDINALS = { "1st", "2nd", "3rd" },
}
WL.T = T

WL.known, WL.fight, WL.class = nil, false, nil

function WL.Opt(name)
	return ns.Get(KEY .. "." .. name)
end

function WL.Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, value = pcall(fn, ...)
	if not ok or ns.IsSecret(value) then
		return nil
	end
	return value
end

function WL.Text(value)
	return type(value) == "string" and not ns.IsSecret(value) and value ~= ""
end

function WL.Whole(value)
	return ns.Finite(value) and value > 0 and value == math.floor(value)
end

function WL.Class()
	if WL.class then
		return WL.class
	end
	if type(UnitClass) ~= "function" then
		return nil
	end
	local ok, _, token = pcall(UnitClass, "player")
	if ok and WL.Text(token) then
		WL.class = token
		return token
	end
	return nil
end

function WL.IsWarlock()
	return WL.Class() == "WARLOCK"
end

function WL.On()
	return WL.IsWarlock() and ns.Enabled(KEY) == true
end

function WL.Now()
	local now = WL.Ask(GetTime)
	return ns.Finite(now) and now or 0
end

function WL.Fighting()
	if type(InCombatLockdown) == "function" then
		return WL.Ask(InCombatLockdown) == true
	end
	return WL.fight == true
end

function WL.SpellName(id)
	local spell = C_Spell
	if not (WL.Whole(id) and type(spell) == "table") then
		return nil
	end
	local name = WL.Ask(spell.GetSpellName, id)
	return WL.Text(name) and name or nil
end

function WL.SpellIcon(id)
	local spell = C_Spell
	if not (WL.Whole(id) and type(spell) == "table") then
		return nil
	end
	local icon = WL.Ask(spell.GetSpellTexture, id)
	return (ns.Finite(icon) or WL.Text(icon)) and icon or nil
end

function WL.Families()
	if WL.list then
		return WL.list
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
	for _, family in ipairs(D.FAMILIES) do
		Add(family)
	end
	for _, family in ipairs(D.Extras()) do
		Add(family)
	end
	WL.list, WL.byKey, WL.byId, WL.byName = list, byKey, byId, byName
	return list
end

function WL.Family(key)
	WL.Families()
	return WL.byKey[key]
end

function WL.FamilyOfId(id)
	WL.Families()
	return WL.Whole(id) and WL.byId[id] or nil
end

function WL.FamilyOfName(name)
	WL.Families()
	return WL.Text(name) and WL.byName[name:lower()] or nil
end

local function Known(id)
	local book = C_SpellBook
	if type(book) == "table" and type(book.IsSpellKnown) == "function" then
		return WL.Ask(book.IsSpellKnown, id) == true
	end
	if type(IsSpellKnown) == "function" then
		return WL.Ask(IsSpellKnown, id) == true
	end
	return false
end

local function FindKnown(family)
	for index = #family.ids, 1, -1 do
		if Known(family.ids[index]) then
			return family.ids[index]
		end
	end
	if type(ns.TrackerRanks) ~= "function" then
		return nil
	end
	for _, name in ipairs(family.names) do
		local ok, ids = pcall(ns.TrackerRanks, name)
		if ok and type(ids) == "table" then
			local best
			for _, id in ipairs(ids) do
				if WL.Whole(id) and (best == nil or id > best) then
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

function WL.KnownId(family)
	if not family then
		return nil
	end
	WL.known = WL.known or {}
	local id = WL.known[family.key]
	if id == nil then
		id = FindKnown(family) or false
		WL.known[family.key] = id
	end
	return id or nil
end

function WL.Label(family)
	return WL.SpellName(WL.KnownId(family)) or family.names[1]
end

function WL.FamilyIcon(family)
	return WL.SpellIcon(WL.KnownId(family) or family.ids[#family.ids]) or 134400
end

function WL.Fitting()
	local out = {}
	for _, family in ipairs(WL.Families()) do
		if WL.KnownId(family) then
			out[#out + 1] = family
		end
	end
	return out
end

function WL.Store()
	if not WL.IsWarlock() then
		return nil
	end
	local char = ns.Character()
	if type(char) ~= "table" then
		return nil
	end
	local store = char.warlock
	if type(store) ~= "table" then
		store = {}
		char.warlock = store
	end
	if type(store.seen) ~= "table" then
		store.seen = {}
	end
	if type(store.order) ~= "table" then
		store.order = {}
		for _, key in ipairs(D.DEFAULT) do
			if WL.KnownId(WL.Family(key)) then
				store.order[#store.order + 1] = key
			end
		end
		for _, family in ipairs(WL.Fitting()) do
			store.seen[family.key] = true
		end
	end
	return store
end

function WL.Index(key)
	local store = WL.Store()
	for index, each in ipairs(store and store.order or {}) do
		if each == key then
			return index
		end
	end
	return nil
end

function WL.Order()
	local out, store = {}, WL.Store()
	for _, key in ipairs(store and store.order or {}) do
		local family = WL.Family(key)
		if family and WL.KnownId(family) then
			out[#out + 1] = family
		end
	end
	return out
end

local function DefaultPlace(order, key)
	local at
	for index, each in ipairs(D.DEFAULT) do
		if each == key then
			at = index
			break
		end
	end
	if not at then
		return #order + 1
	end
	local rank = {}
	for index, each in ipairs(D.DEFAULT) do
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

function WL.Learn()
	WL.known = nil
	local store = WL.Store()
	if not store then
		return false
	end
	local changed = false
	for _, key in ipairs(D.DEFAULT) do
		if not store.seen[key] and WL.KnownId(WL.Family(key)) then
			store.seen[key] = true
			if not WL.Index(key) then
				table.insert(store.order, DefaultPlace(store.order, key), key)
				changed = true
			end
		end
	end
	for _, family in ipairs(WL.Fitting()) do
		store.seen[family.key] = true
	end
	return changed
end

function WL.Changed()
	for _, part in ipairs({ WL.Panel, WL.Picker }) do
		if type(part) == "table" and type(part.Changed) == "function" then
			pcall(part.Changed)
		end
	end
	if type(ns.RefreshPanel) == "function" then
		pcall(ns.RefreshPanel)
	end
end

function WL.Toggle(key, on)
	local store, family = WL.Store(), WL.Family(key)
	if not (store and family) then
		return false
	end
	store.seen[key] = true
	local at = WL.Index(key)
	if on and not at then
		store.order[#store.order + 1] = key
	elseif not on and at then
		table.remove(store.order, at)
	else
		return false
	end
	WL.Changed()
	return true
end

function WL.MoveTo(from, to)
	local store = WL.Store()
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
	WL.Changed()
	return true
end

function WL.Move(key, step)
	local at = WL.Index(key)
	if not at then
		return false
	end
	local shown, place = WL.Order(), nil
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
	return WL.MoveTo(at, WL.Index(shown[to].key))
end

function WL.Reset()
	local store = WL.Store()
	if not store then
		return false
	end
	WL.known = nil
	store.order = {}
	store.seen = {}
	for _, key in ipairs(D.DEFAULT) do
		if WL.KnownId(WL.Family(key)) then
			store.order[#store.order + 1] = key
		end
	end
	WL.Changed()
	return true
end

function WL.Ordinal(n)
	return T.ORDINALS[n] or (n .. "th")
end

function WL.Place(key)
	local shown = 0
	for _, family in ipairs(WL.Order()) do
		shown = shown + 1
		if family.key == key then
			return shown
		end
	end
	return nil
end

function ns.WarlockUnused()
	return not WL.IsWarlock()
end

function ns.WarlockSpellLines()
	local rows, offs = {}, {}
	for _, family in ipairs(WL.Order()) do
		rows[#rows + 1] = { family.key, T.ON_LINE:format(WL.Label(family), WL.Ordinal(#rows + 1)) }
	end
	for _, family in ipairs(WL.Fitting()) do
		if not WL.Index(family.key) then
			offs[#offs + 1] = { family.key, T.OFF_LINE:format(WL.Label(family)), WL.Label(family) }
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

function ns.WarlockOnLines()
	local rows = {}
	for _, family in ipairs(WL.Order()) do
		rows[#rows + 1] = { family.key, T.PLACE_LINE:format(WL.Label(family), WL.Ordinal(#rows + 1)) }
	end
	return rows
end

function ns.WarlockSpellPick(key)
	local family = WL.Family(key)
	if not (family and WL.KnownId(family)) then
		return false, T.NO_SPELL
	end
	local on = WL.Index(key) == nil
	WL.Toggle(key, on)
	if on then
		return true, T.ADDED:format(WL.Label(family), WL.Ordinal(WL.Place(key) or 1))
	end
	return true, T.REMOVED:format(WL.Label(family))
end

local function Shift(key, step)
	local family = WL.Family(key)
	if not (family and WL.Index(key)) then
		return false, T.NO_SPELL
	end
	WL.Move(key, step)
	return true, T.MOVED:format(WL.Label(family), WL.Ordinal(WL.Place(key) or 1))
end

function ns.WarlockEarlier(key)
	return Shift(key, -1)
end

function ns.WarlockLater(key)
	return Shift(key, 1)
end

function ns.WarlockLookChanged()
	if not WL.On() or WL.Fighting() then
		return
	end
	if WL.Panel and WL.Panel.Flash then
		pcall(WL.Panel.Flash, 4)
	end
end

local function Each(name, ...)
	for _, part in ipairs({ WL.Track, WL.Learner, WL.Marker, WL.Picker, WL.Panel, WL.Shards, WL.Summon }) do
		local fn = type(part) == "table" and part[name]
		if type(fn) == "function" then
			local ok, err = pcall(fn, ...)
			if not ok then
				geterrorhandler()(err)
			end
		end
	end
end
WL.Each = Each

function WL.Sync()
	Each("Sync")
end

function ns.WarlockMoved()
	Each("Placed")
end

local function Shown(part, option)
	return function()
		if not WL.On() or not WL.Opt(option) then
			return false
		end
		local fn = WL[part] and WL[part].Shown
		return type(fn) ~= "function" or fn(option) ~= false
	end
end
ns.WarlockShownDots = Shown("Panel", "dots")
ns.WarlockShownDebuffs = Shown("Panel", "debuffs")
ns.WarlockShownShards = Shown("Shards", "shards")
ns.WarlockShownStones = Shown("Shards", "stones")
ns.WarlockShownSummons = Shown("Shards", "summons")
ns.WarlockShownPet = Shown("Shards", "petKeys")
ns.WarlockShownLifeTap = Shown("Shards", "lifeTap")

function WL.Status()
	if not WL.IsWarlock() then
		return { T.UNUSED }
	end
	local lines = {}
	local names = {}
	for _, family in ipairs(WL.Order()) do
		names[#names + 1] = WL.Label(family)
	end
	lines[#lines + 1] = #names > 0 and T.ORDER:format(table.concat(names, ", ")) or T.ORDER_NONE
	lines[#lines + 1] = T.FIGHT
	for _, part in ipairs({ WL.Panel, WL.Track, WL.Shards, WL.Summon }) do
		local fn = type(part) == "table" and part.Status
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

function WL.Check()
	local lines = { "Warlock check:" }
	for _, part in ipairs({ WL.Panel, WL.Track, WL.Learner }) do
		local fn = type(part) == "table" and part.Check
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

function WL.Slash(rest)
	local word = type(rest) == "string" and rest:lower():match("^%s*(.-)%s*$") or ""
	if not WL.IsWarlock() then
		print(T.NOT)
		return
	elseif not ns.Enabled(KEY) then
		print(T.OFF)
		return
	end
	if word == "" or word == "spells" then
		if WL.Fighting() then
			print(T.OPEN_FIGHT)
			return
		end
		if WL.Picker and WL.Picker.Open then
			WL.Picker.Open()
		end
	elseif word == "reset" then
		WL.Reset()
		print(T.RESET)
	elseif word == "test" then
		if WL.Sample then
			WL.Sample(8)
		end
	elseif word == "summon test" then
		if WL.Summon and WL.Summon.Test then
			WL.Summon.Test()
		end
	elseif word == "check" then
		for _, line in ipairs(WL.Check()) do
			print(line)
		end
	else
		for _, line in ipairs(T.HELP) do
			print(line)
		end
	end
end

function WL.Sample(seconds, stop)
	WL.sampling = not stop
	Each("Sample", not stop)
	if stop or not (C_Timer and C_Timer.After) then
		return
	end
	WL.sampleToken = (WL.sampleToken or 0) + 1
	local mine = WL.sampleToken
	C_Timer.After(seconds or 8, function()
		if WL.sampleToken == mine and not WL.testMode then
			WL.Sample(nil, true)
		end
	end)
end

local function Mine(unit)
	return not ns.IsSecret(unit) and unit == "player"
end

local function Enemy(unit)
	if ns.IsSecret(unit) or type(unit) ~= "string" then
		return false
	end
	return unit == "target" or unit == "focus" or unit:match("^nameplate%d+$") ~= nil
end

local function Gate(test)
	return function(...)
		return WL.IsWarlock() and test(...)
	end
end

local function Always()
	return true
end

WL.events = {
	PLAYER_ENTERING_WORLD = { Always, function()
		WL.fight = WL.Ask(InCombatLockdown) == true
		WL.Learn()
		WL.Sync()
	end },
	SPELLS_CHANGED = { Always, function()
		WL.Learn()
		Each("Spells")
		WL.Sync()
	end },
	PLAYER_REGEN_DISABLED = { Always, function()
		WL.fight = true
		Each("Fight", true)
	end },
	PLAYER_REGEN_ENABLED = { Always, function()
		WL.fight = false
		Each("Fight", false)
	end },
	PLAYER_TARGET_CHANGED = { Always, function()
		Each("Target")
	end },
	PLAYER_FOCUS_CHANGED = { Always, function()
		Each("Focus")
	end },
	UNIT_AURA = { function(unit)
		return not ns.IsSecret(unit) and (unit == "target" or unit == "player")
	end, function(unit)
		Each("Aura", unit)
	end },
	UNIT_SPELLCAST_SENT = { Mine, function(...)
		Each("Sent", ...)
	end },
	UNIT_SPELLCAST_START = { Mine, function(...)
		Each("CastStart", ...)
	end },
	UNIT_SPELLCAST_STOP = { Mine, function(...)
		Each("CastEnd", "stop", ...)
	end },
	UNIT_SPELLCAST_FAILED = { Mine, function(...)
		Each("CastEnd", "failed", ...)
	end },
	UNIT_SPELLCAST_INTERRUPTED = { Mine, function(...)
		Each("CastEnd", "interrupted", ...)
	end },
	UNIT_SPELLCAST_SUCCEEDED = { Mine, function(...)
		Each("Succeeded", ...)
	end },
	UNIT_SPELLCAST_CHANNEL_START = { Mine, function(...)
		Each("ChannelStart", ...)
	end },
	UNIT_SPELLCAST_CHANNEL_UPDATE = { Mine, function(...)
		Each("ChannelUpdate", ...)
	end },
	UNIT_SPELLCAST_CHANNEL_STOP = { Mine, function(...)
		Each("ChannelStop", ...)
	end },
	UNIT_COMBAT = { Enemy, function(...)
		Each("Combat", ...)
	end },
	UNIT_HEALTH = { function(unit)
		return Enemy(unit) or Mine(unit)
	end, function(unit)
		Each("Health", unit)
	end },
	UNIT_MAXHEALTH = { function(unit)
		return Enemy(unit) or Mine(unit)
	end, function(unit)
		Each("Health", unit)
	end },
	NAME_PLATE_UNIT_ADDED = { Always, function(unit)
		Each("PlateAdded", unit)
	end },
	NAME_PLATE_UNIT_REMOVED = { Always, function(unit)
		Each("PlateRemoved", unit)
	end },
	BAG_UPDATE_DELAYED = { Always, function()
		Each("Bags")
	end },
	BAG_UPDATE_COOLDOWN = { Always, function()
		Each("Cooldowns")
	end },
	SPELL_UPDATE_COOLDOWN = { Always, function()
		Each("Cooldowns")
	end },
	SPELL_UPDATE_USABLE = { Always, function()
		Each("Usable")
	end },
	UNIT_PET = { Mine, function()
		Each("Pet")
	end },
	PET_BAR_UPDATE = { Always, function()
		Each("Pet")
	end },
	ACTIONBAR_SLOT_CHANGED = { Always, function()
		Each("Buttons")
	end },
}

ns.Register(KEY, {
	label = "Warlock",
	counted = false,
	Start = function()
		if not WL.IsWarlock() then
			return
		end
		WL.fight = WL.Ask(InCombatLockdown) == true
		WL.Learn()
		WL.Sync()
	end,
	Refresh = function()
		if not WL.IsWarlock() then
			return
		end
		WL.Sync()
	end,
	slash = { warlock = function(rest)
		WL.Slash(rest)
	end },
	help = T.HELP,
	Status = function()
		return WL.Status()
	end,
})

for event, pair in pairs(WL.events) do
	ns.AddEvent(KEY, event, pair[2], Gate(pair[1]))
end

if ns.TestMode then
	ns.TestMode.Register(KEY, { module = KEY, label = "Warlock", every = 4,
		Start = function()
			if WL.IsWarlock() then
				WL.testMode = true
				WL.Sample(nil, false)
			end
		end,
		Stop = function()
			WL.testMode = false
			if WL.IsWarlock() then
				WL.Sample(nil, true)
			end
		end,
		Tick = function()
			if WL.testMode then
				Each("SampleTick")
			end
		end })
end
