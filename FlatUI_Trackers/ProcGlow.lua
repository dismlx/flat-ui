local _, ns = ...

local KEY = "trackers"

local active, seq = {}, 0
local users, glows, drawn, gameAlert
local Refresh, Play, Want, LookOf, GOLD
do
	local Kit = ns.ButtonGlowKit
	users, glows, drawn, gameAlert = Kit.users, Kit.glows, Kit.drawn, Kit.gameAlert
	Refresh, Play, Want, LookOf, GOLD = Kit.Refresh, Kit.Play, Kit.Want, Kit.LookOf, Kit.GOLD
end
local hooked = false

local function Plain(value, kind)
	return type(value) == kind and not ns.IsSecret(value)
end

local function Wanted()
	return ns.Enabled(KEY) and ns.Get(KEY .. ".glow") == true
end

local function TextWanted()
	return ns.Enabled(KEY) and ns.Get(KEY .. ".glowTime") == true
end

local function Timed(entry)
	local time = type(entry) == "table" and entry.time
	return Plain(time, "number") and time > 0
end

local function SetOf(rec)
	local entry = rec.entry
	if entry.glow == false or not (Wanted() or (TextWanted() and Timed(entry))) then
		return {}
	end
	return rec.up
end

local function Colour(entry)
	if type(ns.ProcColour) == "function" then
		local ok, r, g, b = pcall(ns.ProcColour, entry)
		if ok and Plain(r, "number") and Plain(g, "number") and Plain(b, "number") then
			return r, g, b
		end
	end
	return GOLD[1], GOLD[2], GOLD[3]
end

local function SpellName(id)
	if not (C_Spell and C_Spell.GetSpellName) then
		return nil
	end
	local ok, name = pcall(C_Spell.GetSpellName, id)
	if ok and Plain(name, "string") and name ~= "" then
		return name
	end
	return nil
end

local GAME_BARS = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarLeftButton", "MultiBarRightButton",
	"MultiBar5Button", "MultiBar6Button", "MultiBar7Button" }

local function Unstyled(names, set)
	if type(ns.ButtonAction) ~= "function" or next(names) == nil then
		return
	end
	local list = {}
	if type(ns.OwnOn) == "function" and ns.OwnOn() == true then
		local ok, buttons = pcall(ns.OwnButtons)
		for _, button in ipairs(ok and type(buttons) == "table" and buttons or {}) do
			list[#list + 1] = button
		end
	elseif not ns.HandsOff() then
		for _, bar in ipairs(GAME_BARS) do
			for index = 1, 12 do
				local button = _G[bar .. index]
				if Plain(button, "table") and not ns.Forbidden(button) then
					list[#list + 1] = button
				end
			end
		end
	end
	for _, button in ipairs(list) do
		if not set[button] then
			local ok, kind, _, name = pcall(ns.ButtonAction, button)
			if ok and kind == "spell" and Plain(name, "string") and names[name:lower()] then
				set[button] = true
			end
		end
	end
end

local function Holders(entry, any)
	local set, seen = {}, {}
	if (entry.glow == false and not any) or type(entry.lights) ~= "table" then
		return set
	end
	for index = 1, any and #entry.lights or math.min(#entry.lights, 40) do
		local id = entry.lights[index]
		local name = Plain(id, "number") and SpellName(id)
		if name and not seen[name:lower()] then
			seen[name:lower()] = true
			if type(ns.ButtonsFor) == "function" then
				for _, button in ipairs(ns.ButtonsFor("spell", name:lower())) do
					set[button] = true
				end
			end
		end
	end
	if not ns.Enabled("actionbars") or next(set) == nil then
		Unstyled(seen, set)
	end
	return set
end

local function Release(button, id)
	local list = users[button]
	if list then
		list[id] = nil
		if next(list) == nil then
			users[button] = nil
		end
	end
	Refresh(button)
end

local Sync

local function Apply(rec, set, carry)
	local id = rec.entry.id
	for button in pairs(rec.set) do
		if not set[button] then
			Release(button, id)
		end
	end
	local r, g, b = Colour(rec.entry)
	for button in pairs(set) do
		Sync(button)
		local list = users[button]
		if not list then
			list = {}
			users[button] = list
		end
		list[id] = { r, g, b, rec.order, rec.entry, textOnly = not Wanted() }
		Refresh(button, carry)
	end
	rec.set = set
end

function Sync(button)
	if not Plain(button, "table") then
		return
	end
	if type(ns.ButtonIsOwn) == "function" and ns.ButtonIsOwn(button) then
		gameAlert[button] = nil
		return
	end
	local manager = ActionButtonSpellAlertManager
	if type(manager) ~= "table" or type(manager.HasAlert) ~= "function" then
		return
	end
	local ok, has = pcall(manager.HasAlert, manager, button)
	local now = ok and has == true or nil
	if gameAlert[button] ~= now then
		gameAlert[button] = now
		if users[button] then
			Refresh(button)
		end
	end
end

local asked, waiting = {}, false

local function Settle()
	waiting = false
	local list = {}
	for button in pairs(asked) do
		list[#list + 1] = button
		asked[button] = nil
	end
	for _, button in ipairs(list) do
		Sync(button)
	end
end

local function Ask(_, button)
	if not Plain(button, "table") then
		return
	end
	if not (C_Timer and C_Timer.After) then
		Sync(button)
		return
	end
	asked[button] = true
	if not waiting then
		waiting = true
		C_Timer.After(0, Settle)
	end
end

local function Hook()
	if hooked or type(ActionButtonSpellAlertManager) ~= "table" or type(hooksecurefunc) ~= "function" then
		return
	end
	if type(ns.OwnLookOnly) == "function" and ns.OwnLookOnly() then
		return
	end
	if ns.HandsOff() and not ns.Enabled("actionbars") then
		return
	end
	local manager = ActionButtonSpellAlertManager
	if type(manager.ShowAlert) ~= "function" or type(manager.HideAlert) ~= "function" then
		return
	end
	hooked = true
	pcall(hooksecurefunc, manager, "ShowAlert", Ask)
	pcall(hooksecurefunc, manager, "HideAlert", Ask)
end

local prepared = {}

function ns.ProcGlowPrepare(entries)
	if type(entries) == "table" then
		prepared = entries
	end
	local glow, text = Wanted(), TextWanted()
	if not (glow or text) or InCombatLockdown() then
		return
	end
	for _, entry in ipairs(prepared) do
		if type(entry) == "table" and entry.glow ~= false and (glow or Timed(entry)) then
			for button in pairs(Holders(entry)) do
				if glows[button] == nil then
					Want(button)
				end
			end
		end
	end
end

function ns.ProcGlowStart(entry, again)
	if type(entry) ~= "table" or entry.id == nil then
		return
	end
	if type(ns.CooldownProcs) == "function" and entry.glow ~= false then
		pcall(ns.CooldownProcs, entry, true)
	end
	Hook()
	local rec = active[entry.id]
	if not rec then
		seq = seq + 1
		rec = { order = seq, set = {} }
		active[entry.id] = rec
	end
	rec.entry = entry
	rec.up = Holders(entry, true)
	local set = SetOf(rec)
	for button in pairs(set) do
		Sync(button)
	end
	Apply(rec, set, again == true)
end

function ns.ProcGlowStop(entry)
	if type(ns.CooldownProcs) == "function" then
		pcall(ns.CooldownProcs, entry, false)
	end
	local rec = type(entry) == "table" and active[entry.id]
	if rec then
		active[entry.id] = nil
		Apply(rec, {})
	end
end

function ns.ProcGlowChanged(path)
	for _, rec in pairs(active) do
		rec.up = Holders(rec.entry, true)
		Apply(rec, SetOf(rec))
	end
	for _, made in pairs(glows) do
		if made and made.playing then
			Play(made)
		end
	end
	if path == KEY .. ".glowStyle" then
		for _, name in ipairs({ "ProcArtChanged", "CooldownProcLook" }) do
			if type(ns[name]) == "function" then
				pcall(ns[name])
			end
		end
	end
	if path ~= KEY .. ".glowStyle" and type(ns.ProcPreview) == "function" then
		ns.ProcPreview()
	end
end

local BAR_FRAMES = { ActionButton = "MainActionBar", MultiBarBottomLeftButton = "MultiBarBottomLeft", MultiBarBottomRightButton = "MultiBarBottomRight",
	MultiBarRightButton = "MultiBarRight", MultiBarLeftButton = "MultiBarLeft", MultiBar5Button = "MultiBar5", MultiBar6Button = "MultiBar6",
	MultiBar7Button = "MultiBar7" }
local barOf = setmetatable({}, { __mode = "k" })

local function OnBar(button, name, own)
	local n = type(ns.OwnBar) == "function" and ns.OwnBar(button)
	if n then
		return own ~= nil and type(ns.OwnBarFrame) == "function" and rawequal(ns.OwnBarFrame(n), own)
	end
	local bar = barOf[button]
	if bar == nil then
		local ok, full = pcall(button.GetName, button)
		local prefix = ok and Plain(full, "string") and full:match("^(.-)%d+$")
		bar = prefix and BAR_FRAMES[prefix] or false
		barOf[button] = bar
	end
	return bar == name
end

function ns.ProcUpOn(name)
	if not Plain(name, "string") or next(active) == nil then
		return false
	end
	local own = type(ns.OwnBarOf) == "function" and ns.OwnBarOf(name) or nil
	local mode = ns.TestMode
	local testing = type(mode) == "table" and type(mode.IsOn) == "function" and mode.IsOn() == true
	local held = testing and type(ns.ProcHeld) == "function" and ns.ProcHeld or nil
	for _, rec in pairs(active) do
		if not (held and held(rec.entry) and not (type(ns.ProcReal) == "function" and ns.ProcReal(rec.entry))) then
			if rec.bars == nil or rec.barsOf ~= rec.up then
				rec.barsOf, rec.bars = rec.up, {}
			end
			local on = rec.bars[name]
			if on == nil then
				on = false
				for button in pairs(rec.up or {}) do
					if OnBar(button, name, own) then
						on = true
						break
					end
				end
				rec.bars[name] = on
			end
			if on then
				return true
			end
		end
	end
	return false
end

function ns.ProcGlowLine(entry)
	if ns.Get(KEY .. ".glow") ~= true then
		return TextWanted() and Timed(entry) and entry.glow ~= false and "Glow: off, the seconds left show alone on the button" or "Glow: off"
	end
	if entry.glow == false then
		return "Glow: none, any spell uses this proc"
	end
	local rec = active[entry.id]
	local set = rec and rec.set or Holders(entry)
	local n, border, animation = 0, false, false
	for button in pairs(set) do
		n = n + 1
		local list = users[button]
		border = border or (list ~= nil and list[entry.id] ~= nil and drawn[button] == true)
		local made = glows[button]
		animation = made and LookOf(made) or animation
	end
	if n == 0 then
		local light = Plain(entry.lights and entry.lights[1], "number") and SpellName(entry.lights[1])
		return ("Glow: no button holds %s"):format(light or (Plain(entry.name, "string") and entry.name) or "this proc")
	end
	return ("Glow: %d %s, border %s, animation %s%s"):format(n, n == 1 and "button" or "buttons", border and "yes" or "no",
		animation == "game" and "yes, as the game has it" or animation == "soft" and "yes, soft" or "no",
		ns.Enabled("actionbars") and "" or ns.Installed("actionbars") and " (no border while Restyle action bars is off)" or " (no border: Action bars is not installed)")
end

if type(ns.OnButtonsChanged) == "function" then
	ns.OnButtonsChanged(function()
		for _, rec in pairs(active) do
			rec.up = Holders(rec.entry, true)
			Apply(rec, SetOf(rec))
		end
	end)
end

if type(ns.OnButtonsChanged) == "function" then
	ns.OnButtonsChanged(function()
		if next(active) ~= nil then
			Hook()
		end
		ns.ProcGlowPrepare()
	end)
end
