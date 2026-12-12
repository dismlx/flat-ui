local _, ns = ...

local KEY = "bossalerts"
local BOSSES = 5
local KITS = { spell = 1, chimes = 2, bell = 3, warhorn = 4, raid = 5, alarm = 6, whisper = 7 }
local WARNINGS = { "aimWarn", "breath", "guards", "fireball", "threat" }
local HELP = {
	"/flatui bossalerts - what the boss timers have learned, and what the game hid in the last boss fight",
	"/flatui bossalerts forget - forgets every learned boss timer",
}
local SAY_FORGOT = "Boss alerts: every learned timer is forgotten. Each boss starts again from its next pull."
local IsSecret = ns.IsSecret

local B = { KEY = KEY, entries = {}, warns = {} }
ns.BossAlerts = B

function B.Opt(key)
	return ns.Get(KEY .. "." .. key)
end

function B.On(key)
	return ns.Get(KEY .. "." .. key) == true
end

function B.Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, value = pcall(fn, ...)
	if ok and not IsSecret(value) then
		return value
	end
	return nil
end

function B.Text(value)
	if not IsSecret(value) and type(value) == "string" and value ~= "" then
		return value
	end
	return nil
end

function B.Id(value)
	if not IsSecret(value) and ns.Finite(value) and value > 0 then
		return value
	end
	return nil
end

function B.Now()
	local now = B.Ask(GetTime)
	return ns.Finite(now) and now or 0
end

function B.After(seconds, fn)
	if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
		return (pcall(C_Timer.After, seconds, fn))
	end
	return false
end

function B.Call(name, ...)
	local fn = B[name]
	if type(fn) == "function" then
		return fn(...)
	end
	return nil
end

function B.Npc(unit)
	local guid = B.Text(B.Ask(UnitGUID, unit))
	if not guid then
		return nil, nil
	end
	return tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")), guid
end

function B.Hostile(unit)
	return B.Ask(UnitExists, unit) == true and B.Ask(UnitCanAttack, "player", unit) == true and B.Ask(UnitIsPlayer, unit) ~= true
end

function B.Bosses()
	local list = {}
	for index = 1, BOSSES do
		local unit = "boss" .. index
		if B.Ask(UnitExists, unit) == true then
			list[#list + 1] = unit
		end
	end
	return list
end

function B.InFight()
	local value = B.Ask(UnitAffectingCombat, "player")
	if type(value) == "boolean" then
		return value
	end
	return B.Ask(InCombatLockdown) == true
end

function B.Sound(sample)
	local choice = B.Opt("aimSound")
	local kit = KITS[choice] and ns.SOUNDS and ns.SOUNDS[KITS[choice]]
	if not kit then
		return false
	end
	local mode = ns.TestMode
	if sample and not (type(mode) == "table" and type(mode.Sound) == "function" and mode.Sound("bossalerts.aimed")) then
		return false
	end
	return ns.PlayKit(kit[1], KEY, true)
end

function B.Tank()
	if type(ns.TankAuto) ~= "function" then
		return false
	end
	local ok, tank = pcall(ns.TankAuto)
	return ok and not IsSecret(tank) and tank == true
end

function B.Name(fight)
	if fight.name and fight.key then
		return
	end
	for _, unit in ipairs(B.Bosses()) do
		local npc = B.Npc(unit)
		if not fight.key and npc then
			fight.key = "npc" .. npc
		end
		fight.name = fight.name or B.Text(B.Ask(UnitName, unit))
		if fight.key and fight.name then
			return
		end
	end
end

function B.Listen()
	local fight = ns.Enabled(KEY) and B.fight or nil
	B.Call("WatchBosses", fight ~= nil)
	B.Call("WatchPlates", fight ~= nil and (B.On("plates") or (fight.onyxia == true and B.On("guards"))))
	B.Call("WatchThreat", fight ~= nil and fight.onyxia == true and (B.On("threat") or B.On("timers")))
end

function B.Begin(id, name, byUnits)
	if not ns.Enabled(KEY) then
		return
	end
	local fight = B.fight
	if fight then
		if id ~= nil and fight.byUnits then
			fight.id, fight.byUnits, fight.key, fight.late = id, nil, tostring(id), nil
			fight.name = name or fight.name
			B.Call("OnyxiaCheck", fight)
			B.Call("TimersBegin", fight)
			B.Listen()
			B.Call("Draw")
			return
		end
		if id ~= nil and fight.id == id then
			return
		end
		B.Finish()
	end
	fight = { id = id, name = name, byUnits = byUnits, start = B.Now(), key = id and tostring(id) or nil, guards = {}, guardCount = 0,
		hid = { casts = 0, targets = 0, emotes = 0 }, casts = 0, times = {}, gaps = {}, firsts = {}, labels = {} }
	local encounters = C_InstanceEncounter
	if byUnits and type(encounters) == "table" and B.Ask(encounters.IsEncounterInProgress) == true then
		fight.late = true
	end
	B.fight = fight
	B.Name(fight)
	B.Call("OnyxiaCheck", fight)
	B.Call("TimersBegin", fight)
	B.Listen()
	B.Call("Draw")
end

function B.Finish()
	local fight = B.fight
	if not fight then
		return
	end
	B.fight = nil
	fight.ended = B.Now()
	B.last = fight
	B.Call("TimersFinish", fight)
	B.Listen()
	B.Call("Clear")
	B.Call("Draw")
end

function B.Engaged()
	if not ns.Enabled(KEY) then
		return
	end
	local fight = B.fight
	if fight then
		B.Name(fight)
		B.Call("OnyxiaCheck", fight)
		if fight.byUnits and #B.Bosses() == 0 and not B.InFight() then
			B.Finish()
			return
		end
		B.Call("PlatesCheck")
		B.Call("WatchBosses", true)
		return
	end
	if not B.InFight() then
		return
	end
	for _, unit in ipairs(B.Bosses()) do
		if B.Hostile(unit) then
			B.Begin(nil, nil, true)
			return
		end
	end
end

function B.Calm()
	local fight = B.fight
	if fight and fight.byUnits then
		B.Finish()
	end
end

function B.Whisper(text)
	if not B.fight then
		return
	end
	if B.Text(text) == nil and not IsSecret(text) then
		return
	end
	B.Sound(false)
end

function B.Refresh()
	if not ns.Enabled(KEY) then
		B.Finish()
		B.Call("SamplesOff")
		B.Listen()
		B.Call("Clear")
		B.Call("Draw")
		return
	end
	if not B.fight then
		B.Engaged()
	end
	B.Listen()
	B.Call("Restyle")
	B.Call("Draw")
end

function B.Status()
	local lines = {}
	if not ns.Enabled(KEY) then
		return lines
	end
	local line = B.Call("HidLine", B.fight or B.last)
	if line then
		lines[#lines + 1] = line
	end
	return lines
end

function B.Slash(rest)
	local word = type(rest) == "string" and rest:lower():match("^%s*(%S*)") or ""
	if word == "forget" then
		B.Call("Forget")
		print(SAY_FORGOT)
		return
	end
	for _, line in ipairs(B.Call("Report") or {}) do
		print(line)
	end
end

function ns.BossAlertsBarsShown()
	return ns.Enabled(KEY) and (B.On("casts") or B.On("timers"))
end

function ns.BossAlertsWarningShown()
	if not ns.Enabled(KEY) then
		return false
	end
	for _, key in ipairs(WARNINGS) do
		if B.On(key) then
			return true
		end
	end
	return false
end

function ns.BossAlertsMoved()
	if ns.Enabled(KEY) then
		ns.Try(KEY, B.Call, "Place")
	end
end

ns.Register(KEY, {
	label = "Boss alerts",
	counted = false,
	Start = B.Refresh,
	Refresh = B.Refresh,
	Resized = B.Refresh,
	Status = B.Status,
	events = {
		ENCOUNTER_START = function(id, name)
			B.Begin(B.Id(id), B.Text(name), false)
		end,
		ENCOUNTER_END = function()
			B.Finish()
		end,
		INSTANCE_ENCOUNTER_ENGAGE_UNIT = function()
			B.Engaged()
		end,
		PLAYER_REGEN_DISABLED = function()
			B.Engaged()
		end,
		PLAYER_REGEN_ENABLED = function()
			B.Calm()
		end,
		PLAYER_ENTERING_WORLD = function()
			B.Finish()
			B.Engaged()
		end,
		RAID_BOSS_EMOTE = function(text)
			if B.fight then
				B.Call("Emote", text)
			end
		end,
		RAID_BOSS_WHISPER = function(text)
			B.Whisper(text)
		end,
	},
	slash = { bossalerts = B.Slash },
	help = HELP,
})

if ns.TestMode then
	ns.TestMode.Register("bossalerts", {
		module = KEY,
		label = "Boss alerts",
		refresh = true,
		Start = function()
			B.Call("SamplesOn")
		end,
		Stop = function()
			B.Call("SamplesOff")
		end,
		Changed = function()
			B.Call("Draw")
		end,
	})
end
