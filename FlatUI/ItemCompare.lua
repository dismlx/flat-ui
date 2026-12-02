local _, ns = ...

local KEY = "chat"
local CVAR = "alwaysCompareItems"
local OFF = "0"

local result = nil

local function Calls()
	local cvar = _G.C_CVar
	if type(cvar) == "table" and not ns.IsSecret(cvar) then
		return cvar
	end
	return nil
end

local function Text()
	local cvar = Calls()
	if not cvar or type(cvar.GetCVar) ~= "function" then
		return nil
	end
	local ok, value = pcall(cvar.GetCVar, CVAR)
	if ok and not ns.IsSecret(value) and type(value) == "string" then
		return value
	end
	return nil
end

local function Wanted()
	return ns.Enabled(KEY) and ns.Get(KEY .. ".compareShift") == true and not (ns.GivenBack ~= nil and ns.GivenBack())
end

local function Apply()
	local now, db = Text(), ns.Account()
	if now == nil or type(db) ~= "table" then
		return
	end
	if Wanted() then
		result = ns.CVarAim(CVAR, OFF, KEY .. ".compareShift")
		if result == "later" and db.compareGame == nil then
			db.compareGame = now
		elseif result == "refused" then
			db.compareGame = nil
		end
		return
	end
	result = nil
	local game = db.compareGame
	if type(game) ~= "string" then
		return
	end
	if now == OFF and game ~= OFF and ns.CVarAim(CVAR, game, KEY .. ".compareShift") == "later" then
		return
	end
	db.compareGame = nil
	ns.CVarUnqueue(CVAR)
end

local function Held()
	local db = ns.Account()
	return type(db) == "table" and type(db.compareGame) == "string" and Text() == OFF and ns.CVarQueued(CVAR) ~= db.compareGame
end

if ns.GiveBackPart then
	ns.GiveBackPart(20, "item comparison", Held, function()
		local had = Held()
		Apply()
		ns.CVarWhenWritten(CVAR, function()
			local db = ns.Account()
			if type(db) == "table" then
				db.compareGame = nil
			end
		end)
		return had and (ns.CVarQueued(CVAR) ~= nil and "later" or "back") or nil
	end)
end

function ns.ItemCompareHeld()
	return Wanted() and Text() == OFF
end

function ns.ItemCompareSync()
	Apply()
end

ns.AddStatus(KEY, function()
	if not Wanted() or Text() == nil then
		return {}
	end
	if result == "later" then
		return { "Compare items: only while holding Shift, from the next reload." }
	elseif result == "refused" then
		return { "Compare items: the game kept comparing without Shift." }
	end
	return { "Compare items: only while holding Shift." }
end)
