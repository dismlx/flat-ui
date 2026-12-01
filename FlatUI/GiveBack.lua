local _, ns = ...

local state = { given = false, waiting = false, parts = {} }

function ns.GivenBack()
	return state.given
end

function ns.GiveBackPart(order, label, has, back, names)
	if type(order) ~= "number" or type(label) ~= "string" or type(has) ~= "function" or type(back) ~= "function" then
		return
	end
	local parts = state.parts
	parts[#parts + 1] = { order = order, label = label, has = has, back = back, names = names == true }
	table.sort(parts, function(a, b)
		return a.order < b.order
	end)
end

local function Text(name)
	local api = _G.C_CVar
	if ns.IsSecret(api) or type(api) ~= "table" or type(api.GetCVar) ~= "function" then
		return nil
	end
	local ok, value = pcall(api.GetCVar, name)
	if ok and not ns.IsSecret(value) and type(value) == "string" then
		return value
	end
	return nil
end

local function Book(make)
	local db = ns.Account()
	if type(db) ~= "table" then
		return nil
	end
	if type(db.gameCVars) ~= "table" then
		if not make then
			return nil
		end
		db.gameCVars = {}
	end
	return db.gameCVars
end

function ns.GameWrite(name, fn, ...)
	if type(name) ~= "string" or type(fn) ~= "function" then
		return false
	end
	local before = Text(name)
	local book = before ~= nil and Book(true) or nil
	local rec = book and book[name]
	if book then
		if type(rec) ~= "table" or type(rec.game) ~= "string" then
			rec = { game = before }
			book[name] = rec
		elseif type(rec.wrote) == "string" and rec.wrote ~= before then
			rec.game, rec.wrote = before, nil
		end
	end
	local results = { pcall(fn, ...) }
	local after = Text(name)
	if rec and after ~= nil then
		if after == rec.game then
			book[name] = nil
		else
			rec.wrote = after
		end
	end
	if book and next(book) == nil then
		ns.Account().gameCVars = nil
	end
	return unpack(results)
end

local function CVarsHeld()
	for name, rec in pairs(Book(false) or {}) do
		if type(rec) == "table" and type(rec.wrote) == "string" and Text(name) == rec.wrote then
			return true
		end
	end
	return false
end

local function CVarsBack()
	if type(ns.CVarsDrop) == "function" then
		ns.CVarsDrop()
	end
	local book = Book(false)
	if not book then
		return nil
	end
	local api, done, kept, waits = _G.C_CVar, false, false, false
	for name, rec in pairs(book) do
		local now = Text(name)
		if type(rec) == "table" and type(rec.game) == "string" and type(rec.wrote) == "string" and now == rec.wrote and now ~= rec.game then
			if type(ns.CVarAtReload) == "function" and ns.CVarAtReload(name) and type(ns.CVarQueue) == "function" then
				ns.CVarQueue(name, rec.game)
				waits = true
			else
				if type(api) == "table" and type(api.SetCVar) == "function" then
					pcall(api.SetCVar, name, rec.game)
				end
				if Text(name) == rec.game then
					done = true
				else
					kept = true
				end
			end
		end
	end
	ns.Account().gameCVars = nil
	return kept and "kept" or (done and "back" or (waits and "later" or nil))
end

ns.GiveBackPart(90, "game settings changed on Flat UI's pages", CVarsHeld, CVarsBack)

local function Stays()
	local lines = {}
	local char = ns.Character()
	if type(char) == "table" and (type(char.readyBars) == "table" and next(char.readyBars) ~= nil
		or type(char.errandsUpranked) == "table" and next(char.errandsUpranked) ~= nil) then
		lines[#lines + 1] = "spells Flat UI put on or moved on your action bars stay there, as the game keeps them"
	end
	return lines
end

local function Joined(list)
	if #list <= 1 then
		return list[1] or ""
	end
	return table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list]
end

function ns.GiveBackHeld()
	local list = {}
	for _, part in ipairs(state.parts) do
		local ok, held = pcall(part.has)
		if ok and held == true then
			list[#list + 1] = part.label
		end
	end
	return list
end

function ns.GiveBackNow()
	if InCombatLockdown() then
		if not state.waiting then
			state.waiting = true
			print("Flat UI: the game's setup is given back when the fight ends.")
			ns.OutOfCombat(function()
				state.waiting = false
				ns.GiveBackNow()
			end)
		end
		return false
	end
	state.given = true
	local back, kept, notes, later, named = {}, {}, {}, {}, 0
	for _, part in ipairs(state.parts) do
		local ok, result, note = pcall(part.back)
		if not ok or result == "kept" then
			kept[#kept + 1] = part.label
		elseif result == "back" then
			back[#back + 1] = part.label
		elseif result == "later" then
			later[#later + 1] = part.label
		elseif result == "named" then
			named = named + 1
		end
		if ok and type(note) == "string" then
			notes[#notes + 1] = note
		end
	end
	for _, line in ipairs(Stays()) do
		notes[#notes + 1] = line
	end
	local parts = {}
	if #back > 0 then
		parts[#parts + 1] = ("gave back the game's own %s."):format(Joined(back))
	elseif #later == 0 and #kept == 0 and named == 0 then
		parts[#parts + 1] = "nothing of the game's setup was changed, so there is nothing to give back."
	end
	for _, line in ipairs({ { later, "the game's own %s come back at the next reload out of a fight." }, { kept, "the game did not take back %s; set it in the game's options." } }) do
		if #line[1] > 0 then
			local text = line[2]:format(Joined(line[1]))
			parts[#parts + 1] = #parts == 0 and text or (text:gsub("^%l", string.upper))
		end
	end
	if #notes > 0 then
		local text = Joined(notes)
		parts[#parts + 1] = "Not given back: " .. text .. "."
	end
	parts[#parts + 1] = "It is safe to turn Flat UI off now. Until a /reload it leaves the game's settings alone."
	print("Flat UI: " .. table.concat(parts, " "))
	if type(ns.RefreshPanel) == "function" then
		pcall(ns.RefreshPanel)
	end
	return true
end

function ns.GiveBackCommand()
	ns.GiveBackNow()
end

function ns.GiveBackLines()
	return { { 1, "Give back now" } }
end

function ns.GiveBackPick(id)
	if id == 1 then
		ns.GiveBackNow()
	end
end

function ns.GiveBackStatus()
	if state.given then
		return "Game setup: given back. Flat UI leaves the game's settings alone until a /reload."
	end
	local held, named, put = {}, false, false
	for _, part in ipairs(state.parts) do
		local ok, has = pcall(part.has)
		if ok and has == true then
			held[#held + 1] = part.label
			named = named or part.names
			put = put or not part.names
		end
	end
	if #held == 0 then
		return nil
	end
	local how = "/flatui giveback puts the game's own back."
	if named and not put then
		how = "/flatui giveback names the one you had, to choose in Edit Mode."
	elseif named then
		how = "/flatui giveback puts the game's own back and names the Edit Mode layout you had, to choose in Edit Mode."
	end
	return ("Game setup: Flat UI changed the game's %s. %s"):format(Joined(held), how)
end
