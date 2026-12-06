local _, ns = ...

local KEY = "barblock"
local SHOW = "PROXY_SHOW_ACTIONBAR_%d"

local turn = { queued = false, waiting = false, loaded = false, done = {}, extra = {}, on = {}, off = {} }

local function Bars()
	return type(ns.BarFrames) == "table" and ns.BarFrames or {}
end

local function Shown(toggle)
	if type(GetActionBarToggles) ~= "function" then
		return nil
	end
	local ok, value = pcall(function()
		return select(toggle, GetActionBarToggles())
	end)
	if ok and not ns.IsSecret(value) and type(value) == "boolean" then
		return value
	end
	return nil
end

local function Forced()
	local rules = C_GameRules
	if type(rules) ~= "table" or type(rules.IsMultiActionBarVisibilityForced) ~= "function" then
		return false
	end
	local ok, forced = pcall(rules.IsMultiActionBarVisibilityForced)
	return not ok or ns.IsSecret(forced) or forced == true
end

local function Registered(variable)
	if not (type(Settings) == "table" and type(Settings.GetSetting) == "function") then
		return false
	end
	local ok, setting = pcall(Settings.GetSetting, variable)
	return ok and setting ~= nil
end

local function Collect(bars, ids, off, from, look)
	for _, id in ipairs(ids) do
		local bar = bars[id]
		local hidden = look and (type(ns.Installed) ~= "function" or ns.Installed("hide")) and ns.Get("hide.enabled") ~= false and ns.Get("hide." .. id) == true
		local others = bar and type(ns.OthersOwn) == "function" and ns.OthersOwn(bar.frame) == true
		if bar and bar.toggle and not from[bar] and not hidden and not others and Shown(bar.toggle) == false then
			from[bar] = look and "look" or "block"
			off[#off + 1] = bar
		end
	end
end

local function Switched(make)
	local char = ns.Character()
	if type(char) ~= "table" then
		return nil
	end
	if type(char.gameBars) ~= "table" then
		if not make then
			return nil
		end
		char.gameBars = {}
	end
	return char.gameBars
end

local function Restore()
	if turn.restored then
		return
	end
	local char = ns.Character()
	if type(char) ~= "table" then
		return
	end
	turn.restored = true
	for toggle, on in pairs(type(char.barsOn) == "table" and char.barsOn or {}) do
		if on == true and type(toggle) == "number" and toggle >= 1 and toggle <= 7 and not turn.off[toggle] then
			turn.on[toggle] = true
		end
	end
end

local function Keep()
	local char = ns.Character()
	if type(char) ~= "table" then
		return
	end
	local saved = {}
	for toggle in pairs(turn.on) do
		saved[toggle] = true
	end
	char.barsOn = next(saved) ~= nil and saved or nil
end

function ns.BarSwitchQueued(toggle)
	Restore()
	return turn.on[toggle] == true
end

local function TurnOn()
	turn.queued = false
	Restore()
	local enabled = ns.Enabled(KEY)
	if (not enabled and #turn.extra == 0) or Forced() or (ns.GivenBack ~= nil and ns.GivenBack()) then
		return
	end
	turn.loaded = turn.loaded or Registered(SHOW:format(2))
	if not turn.loaded then
		turn.waiting = true
		return
	end
	local bars, off, from, extra = Bars(), {}, {}, turn.extra
	turn.extra = {}
	for _, list in ipairs(enabled and type(ns.BarBlockLists) == "function" and ns.BarBlockLists() or {}) do
		Collect(bars, list, off, from, false)
	end
	Collect(bars, extra, off, from, true)
	if #off == 0 or type(SetActionBarToggles) ~= "function" then
		return
	end
	local names = { block = {}, look = {} }
	for _, bar in ipairs(off) do
		if not turn.on[bar.toggle] then
			turn.on[bar.toggle], turn.off[bar.toggle] = true, nil
			names[from[bar]][#names[from[bar]] + 1] = bar.label
		end
	end
	Keep()
	for _, side in ipairs({ { "block", "the bar blocks" }, { "look", "the look you picked" } }) do
		local list = names[side[1]]
		if #list > 0 then
			for _, name in ipairs(list) do
				turn.done[#turn.done + 1] = name
			end
			print(("Flat UI: turns on %s in the game's options at the next reload, for %s."):format(table.concat(list, ", "), side[2]))
		end
	end
end

function ns.BarSwitchesNow()
	Restore()
	if (next(turn.on) == nil and next(turn.off) == nil) or InCombatLockdown() or type(SetActionBarToggles) ~= "function" then
		return
	end
	local values, was = {}, {}
	for toggle = 1, 7 do
		values[toggle] = Shown(toggle)
		if values[toggle] == nil then
			return
		end
		was[toggle] = values[toggle]
	end
	for toggle in pairs(turn.on) do
		values[toggle] = true
	end
	for toggle in pairs(turn.off) do
		values[toggle] = false
	end
	local on, off = turn.on, turn.off
	turn.on, turn.off = {}, {}
	Keep()
	if not pcall(SetActionBarToggles, unpack(values, 1, 7)) then
		return
	end
	local fresh = {}
	for toggle in pairs(on) do
		if was[toggle] == false then
			fresh[toggle] = true
		end
	end
	local switched = Switched(next(fresh) ~= nil)
	if not switched then
		return
	end
	for toggle in pairs(fresh) do
		switched[toggle] = true
	end
	for toggle in pairs(off) do
		switched[toggle] = nil
	end
	local char = ns.Character()
	if next(switched) == nil and type(char) == "table" then
		char.gameBars = nil
	end
end

local function Held()
	for toggle in pairs(Switched(false) or {}) do
		if type(toggle) == "number" and Shown(toggle) == true then
			return true
		end
	end
	return false
end

local function TurnOff()
	Restore()
	turn.on = {}
	Keep()
	local any, char = false, ns.Character()
	for toggle in pairs(Switched(false) or {}) do
		if type(toggle) == "number" and toggle >= 1 and toggle <= 7 and Shown(toggle) == true then
			turn.off[toggle], any = true, true
		end
	end
	if not any then
		if type(char) == "table" then
			char.gameBars = nil
		end
		return nil
	end
	if type(SetActionBarToggles) ~= "function" then
		turn.off = {}
		return "kept"
	end
	return "later"
end

if ns.GiveBackPart then
	ns.GiveBackPart(80, "action bar switches", Held, TurnOff)
end

local function Queue()
	if turn.queued then
		return
	end
	turn.queued = true
	ns.OutOfCombat(function()
		if ns.Installed(KEY) then
			ns.Try(KEY, TurnOn)
		else
			local ok, err = pcall(TurnOn)
			if not ok then
				geterrorhandler()(err)
			end
		end
	end)
end
ns.BarSwitchQueue = Queue

function ns.BarTurnOn(ids)
	local list = {}
	for _, id in ipairs(type(ids) == "table" and ids or {}) do
		if type(id) == "string" then
			list[#list + 1] = id
		end
	end
	if #list > 0 then
		turn.extra = list
		Queue()
	end
end

local events = CreateFrame("Frame")
ns.Own[events] = true
pcall(events.RegisterEvent, events, "SETTINGS_LOADED")
events:SetScript("OnEvent", function()
	turn.loaded = true
	if turn.waiting then
		turn.waiting = false
		Queue()
	end
end)

ns.ClickPathReporter(function()
	if #turn.done > 0 then
		return "Click path: Flat UI turns on " .. table.concat(turn.done, ", ") .. " in the game's options at the next reload."
	end
	return nil
end, KEY)
