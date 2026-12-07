local _, ns = ...

local LOOT = "outlineModeShowLootEffectWhenDisabled"
local VARS = {
	{ name = LOOT, key = "sparkleGame", kind = "loot" },
	{ name = "graphicsParticleDensity", key = "sparkleParticleGame", kind = "particle", label = "Particle Density" },
	{ name = "raidGraphicsParticleDensity", key = "sparkleRaidParticleGame", kind = "particle", raid = true, label = "raid Particle Density" },
	{ name = "graphicsSpellDensity", key = "sparkleSpellGame", kind = "spell", label = "Spell Density" },
	{ name = "raidGraphicsSpellDensity", key = "sparkleRaidSpellGame", kind = "spell", raid = true, label = "raid Spell Density" },
}
local STRENGTHS = { game = "As the game has it", strong = "Strong", strongest = "Strongest" }
local WATCHED = { graphicsquality = true, raidgraphicsquality = true }
for _, var in ipairs(VARS) do
	WATCHED[var.name:lower()] = true
end
local SETTLE = 1

local settling = false
local results = {}

local function Calls()
	local cvar = _G.C_CVar
	if type(cvar) == "table" and not ns.IsSecret(cvar) then
		return cvar
	end
	return nil
end

local function Text(name)
	local cvar = Calls()
	if not cvar or type(cvar.GetCVar) ~= "function" then
		return nil
	end
	local ok, value = pcall(cvar.GetCVar, name)
	if ok and not ns.IsSecret(value) and type(value) == "string" then
		return value
	end
	return nil
end

local function Number(text)
	local number = type(text) == "string" and tonumber(text) or nil
	return ns.Finite(number) and number or nil
end

local function Wrote(var, db)
	local store = db and db.sparkleWrote
	local text = type(store) == "table" and store[var.name] or nil
	return type(text) == "string" and text or nil
end

local function KeepWrote(var, db, text)
	if not db then
		return
	end
	local store = type(db.sparkleWrote) == "table" and db.sparkleWrote or nil
	if store == nil and text ~= nil then
		store = {}
		db.sparkleWrote = store
	end
	if store then
		store[var.name] = text
		if next(store) == nil then
			db.sparkleWrote = nil
		end
	end
end

local function Video(name)
	local video = _G.C_VideoOptions
	local call = type(video) == "table" and not ns.IsSecret(video) and video[name] or nil
	if type(call) ~= "function" then
		return nil
	end
	local ok, answer = pcall(call)
	if ok and not ns.IsSecret(answer) then
		return answer
	end
	return nil
end

local function Wanted()
	return ns.Enabled("sparkles") and ns.Get("general.questSparkle") == true and not (ns.GivenBack ~= nil and ns.GivenBack())
end

local function Strength()
	local choice = ns.Get("general.sparkleStrength")
	return (choice == "strong" or choice == "strongest") and choice or nil
end

local function Offered(var, level)
	local check = _G.IsGraphicsSettingValueSupported
	if type(check) ~= "function" then
		return level
	end
	for value = level, 0, -1 do
		local ok, reason = pcall(check, var.name, value, var.raid == true)
		if not ok or ns.IsSecret(reason) or type(reason) ~= "number" or reason <= 0 then
			return value
		end
	end
	return nil
end

local function Target(var)
	if not Wanted() then
		return nil
	end
	if var.kind == "loot" then
		return 1
	end
	local strength = Strength()
	if strength == nil or Text(LOOT) == nil then
		return nil
	end
	local top
	if var.kind == "spell" then
		if Video("IsSpellVisualDensitySystemSupported") ~= true then
			return nil
		end
		top = 2
	else
		top = Video("IsSecondaryLightingSupported") == false and 5 or 4
	end
	return Offered(var, strength == "strongest" and top or top - 1)
end

local function Settle(var, db)
	local now = Text(var.name)
	local value = Number(now)
	if value == nil then
		results[var.name] = nil
		return
	end
	local kept = db and db[var.key]
	if type(kept) ~= "string" or Number(kept) == nil then
		kept = nil
	end
	local mine = Wrote(var, db) or (kept ~= nil and var.kind == "loot" and "1" or nil)
	local queued = Number(ns.CVarQueued(var.name))
	local ours = kept ~= nil and Number(kept) ~= Number(mine) and (Number(mine) == value or (queued == Number(mine) and Number(kept) == value))
	if not ours then
		kept = nil
		if db then
			db[var.key] = nil
		end
		KeepWrote(var, db, nil)
	end
	local own = ours and kept or now
	local ownValue = Number(own)
	local target = Target(var)
	local raise = target ~= nil and ownValue < target
	local want = raise and target or ownValue
	if want == value then
		if ours or target ~= nil then
			ns.CVarUnqueue(var.name)
		end
		if not raise and db then
			db[var.key] = nil
			KeepWrote(var, db, nil)
		end
		results[var.name] = target ~= nil and "ok" or nil
		return
	end
	local text = raise and tostring(target) or own
	local aim = ns.CVarAim(var.name, text, var.kind == "loot" and "general.questSparkle" or "general.sparkleStrength")
	if raise then
		if aim == "later" and db then
			db[var.key] = own
			KeepWrote(var, db, text)
		end
		results[var.name] = aim
		return
	end
	if aim == "refused" and db then
		db[var.key] = nil
		KeepWrote(var, db, nil)
	end
	results[var.name] = target ~= nil and aim or nil
end

local function Apply()
	if Text(LOOT) == nil then
		return
	end
	local db = type(FlatUIDB) == "table" and FlatUIDB or nil
	for _, var in ipairs(VARS) do
		Settle(var, db)
	end
end

local function Back(var, db)
	local kept = db and db[var.key]
	return type(kept) == "string" and ns.CVarTextSame(ns.CVarQueued(var.name), kept)
end

local function Held()
	local db = type(FlatUIDB) == "table" and FlatUIDB or nil
	for _, var in ipairs(VARS) do
		local kept = db and db[var.key]
		local mine = Number(Wrote(var, db) or (type(kept) == "string" and var.kind == "loot" and "1" or nil))
		if type(kept) == "string" and mine ~= nil and mine == Number(Text(var.name)) and mine ~= Number(kept) and not Back(var, db) then
			return true
		end
	end
	return false
end

if ns.GiveBackPart then
	ns.GiveBackPart(50, "graphics settings for the quest sparkle", Held, function()
		local had = Held()
		Apply()
		local waits = false
		for _, var in ipairs(VARS) do
			if ns.CVarQueued(var.name) ~= nil then
				waits = true
				ns.CVarWhenWritten(var.name, function()
					local db = type(FlatUIDB) == "table" and FlatUIDB or nil
					if db then
						db[var.key] = nil
						KeepWrote(var, db, nil)
					end
				end)
			end
		end
		if not had then
			return nil
		end
		return waits and "later" or "back"
	end)
end

function ns.SparkleChanged(path)
	Apply()
	if ns.SparkleGlowChanged then
		ns.SparkleGlowChanged(path)
	end
end

function ns.SparkleCVar(name)
	if type(name) ~= "string" or ns.IsSecret(name) or not WATCHED[name:lower()] then
		return
	end
	if settling then
		return
	end
	if C_Timer and C_Timer.After then
		settling = true
		C_Timer.After(SETTLE, function()
			settling = false
			Apply()
		end)
	else
		Apply()
	end
end

local function Joined(list)
	local last = table.remove(list)
	return #list > 0 and (table.concat(list, ", ") .. " and " .. last) or last
end

local function StrengthStatus()
	local any, refused, later = false, {}, {}
	for _, var in ipairs(VARS) do
		if var.kind ~= "loot" and Text(var.name) ~= nil then
			any = true
			if results[var.name] == "refused" then
				refused[#refused + 1] = var.label
			elseif ns.CVarQueued(var.name) ~= nil then
				later[#later + 1] = var.label
			end
		end
	end
	if not any then
		return nil
	end
	local strength = Strength()
	local line = "Sparkle strength: " .. STRENGTHS[strength or "game"] .. "."
	if #refused > 0 then
		line = line .. " The game kept its own " .. Joined(refused) .. "."
	end
	if #later > 0 then
		local verb = #later == 1 and " changes" or " change"
		line = line .. " The game's " .. Joined(later) .. verb .. " at the next reload."
	end
	return line
end

function ns.SparkleStatus()
	if Text(LOOT) == nil then
		return nil
	end
	if not Wanted() then
		local db = type(FlatUIDB) == "table" and FlatUIDB or nil
		local line = Back(VARS[1], db) and "Quest item sparkle: off. The game's own value comes back at the next reload and applies from the game's next start." or nil
		for index = 2, #VARS do
			if Back(VARS[index], db) then
				return (line or "Quest item sparkle: off.") .. " Your own graphics values come back at the next reload."
			end
		end
		return line
	end
	local line
	if results[LOOT] == "later" then
		line = "Quest item sparkle: on from the next reload."
	elseif results[LOOT] == "refused" then
		line = "Quest item sparkle: on, but the game kept it off."
	else
		line = "Quest item sparkle: on."
	end
	local strength = StrengthStatus()
	return strength and (line .. " " .. strength) or line
end
