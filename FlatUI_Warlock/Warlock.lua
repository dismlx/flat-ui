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

ns.ClassKit.Core(WL, { key = KEY, token = "WARLOCK", store = "warlock", families = D.FAMILIES, extras = D.Extras, default = D.DEFAULT, texts = T })
WL.IsWarlock = WL.Is
ns.WarlockUnused = WL.Unused
ns.WarlockSpellLines = WL.SpellLines
ns.WarlockOnLines = WL.OnLines
ns.WarlockSpellPick = WL.SpellPick
ns.WarlockEarlier = WL.Earlier
ns.WarlockLater = WL.Later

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
