local _, ns = ...

local CVAR = "cameraDistanceMaxZoomFactor"
local TOP, TOP_TEXT, SLACK = 2.6, "2.6", 1e-4
local LABEL = "Maximum camera distance"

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

local function Factor(text)
	local number = type(text) == "string" and tonumber(text) or nil
	return ns.Finite(number) and number or nil
end

local function AtTop(number)
	return number ~= nil and number >= TOP - SLACK
end

local function Write(text, path)
	if ns.CVarTextSame(Text(), text) then
		ns.CVarUnqueue(CVAR)
	else
		ns.CVarQueue(CVAR, text, false, path)
	end
	return Factor(text)
end

local function Default()
	local cvar = Calls()
	if not cvar or type(cvar.GetCVarDefault) ~= "function" then
		return nil
	end
	local ok, text = pcall(cvar.GetCVarDefault, CVAR)
	if ok and not ns.IsSecret(text) and Factor(text) ~= nil and not AtTop(Factor(text)) then
		return text
	end
	return nil
end

local function Refused(on)
	local asked = Factor(ns.CVarAsked(CVAR))
	return asked ~= nil and AtTop(asked) == on and AtTop(Factor(Text())) ~= on
end

local function Apply(on, path)
	local before = Text()
	local now = Factor(before)
	if now == nil then
		return
	end
	local db = ns.Account()
	if type(db) ~= "table" then
		return
	end
	if on then
		if AtTop(now) then
			ns.CVarUnqueue(CVAR)
			result = "ok"
			return
		end
		if Refused(true) then
			ns.CVarUnqueue(CVAR)
			db.cameraGame = nil
			result = "kept"
			print(("Flat UI: the game kept %s off."):format(LABEL))
			return
		end
		if db.cameraGame == nil or AtTop(Factor(db.cameraGame)) then
			db.cameraGame = before
		end
		Write(TOP_TEXT, path)
		result = "later"
		return
	end
	local game = db.cameraGame
	result = nil
	if not AtTop(now) then
		db.cameraGame = nil
		ns.CVarUnqueue(CVAR)
		return
	end
	local queued = Factor(ns.CVarQueued(CVAR))
	if game == nil and queued ~= nil and not AtTop(queued) then
		return
	end
	local back = (Factor(game) ~= nil and not AtTop(Factor(game))) and game or Default()
	if back == nil or Refused(false) then
		db.cameraGame = nil
		ns.CVarUnqueue(CVAR)
		result = back ~= nil and "kept" or nil
		return
	end
	Write(back, path)
end

local function Held()
	local db = ns.Account()
	return type(db) == "table" and db.cameraGame ~= nil and AtTop(Factor(Text())) and ns.CVarQueued(CVAR) == nil
end

if ns.GiveBackPart then
	ns.GiveBackPart(60, "camera distance", Held, function()
		local had = Held()
		Apply(false)
		ns.CVarWhenWritten(CVAR, function()
			local db = ns.Account()
			if type(db) == "table" then
				db.cameraGame = nil
			end
		end)
		if not had then
			return nil
		end
		return ns.CVarQueued(CVAR) ~= nil and "later" or "kept"
	end)
end

function ns.CameraZoomGet()
	local number = Factor(Text())
	if number == nil then
		return nil
	end
	local queued = Factor(ns.CVarQueued(CVAR))
	if queued ~= nil then
		return AtTop(queued)
	end
	return AtTop(number)
end

function ns.CameraZoomSet(def, value)
	Apply(value == true, type(def) == "table" and def.path or nil)
end

function ns.CameraZoomStatus()
	local number = Factor(Text())
	if number == nil then
		return nil
	end
	local queued = Factor(ns.CVarQueued(CVAR))
	if queued ~= nil then
		return LABEL .. (AtTop(queued) and ": on from the next reload." or ": off from the next reload.")
	end
	if result == "kept" then
		return ("%s: the game kept %s."):format(LABEL, AtTop(number) and "on" or "off")
	end
	if AtTop(number) then
		return LABEL .. ": on."
	end
	return nil
end
