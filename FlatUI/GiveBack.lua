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
		if type(rec) == "table" and type(rec.wrote) == "string" and Text(name) == rec.wrote and not ns.CVarTextSame(ns.CVarQueued(name), rec.game) then
			return true
		end
	end
	return false
end

local function Forget(name)
	local book = Book(false)
	if book then
		book[name] = nil
		if next(book) == nil then
			ns.Account().gameCVars = nil
		end
	end
end

local function CVarsBack()
	if type(ns.CVarsDrop) == "function" then
		ns.CVarsDrop()
	end
	local had = CVarsHeld()
	local book = Book(false)
	if not book then
		return nil
	end
	local waits, gone = false, {}
	for name, rec in pairs(book) do
		local now = Text(name)
		if type(rec) == "table" and type(rec.game) == "string" and type(rec.wrote) == "string" and now == rec.wrote and now ~= rec.game then
			ns.CVarQueue(name, rec.game)
			ns.CVarWhenWritten(name, function()
				Forget(name)
			end)
			waits = true
		else
			gone[#gone + 1] = name
		end
	end
	for _, name in ipairs(gone) do
		Forget(name)
	end
	return (had and waits) and "later" or nil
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

do
	local KEY = "chat"
	local CVAR = "alwaysCompareItems"
	local OFF = "0"

	local result = nil

	local function Wanted()
		return ns.Enabled(KEY) and ns.Get(KEY .. ".compareShift") == true and not (ns.GivenBack ~= nil and ns.GivenBack())
	end

	local function Apply()
		local now, db = Text(CVAR), ns.Account()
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
		return type(db) == "table" and type(db.compareGame) == "string" and Text(CVAR) == OFF and ns.CVarQueued(CVAR) ~= db.compareGame
	end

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

	function ns.ItemCompareHeld()
		return Wanted() and Text(CVAR) == OFF
	end

	function ns.ItemCompareSync()
		Apply()
	end

	function ns.ItemCompareState()
		return result, Wanted(), Text(CVAR)
	end
end

do
	local KEY = "windows"
	local CVAR = "questTextContrast"
	local DARK = "4"
	local result = nil

	local function Wanted()
		return ns.Enabled(KEY) and ns.Get(KEY .. ".npc") == true and ns.Get(KEY .. ".questPages") == true and not (ns.GivenBack ~= nil and ns.GivenBack())
	end

	local function Apply()
		local now, db = Text(CVAR), ns.Account()
		if now == nil or type(db) ~= "table" then
			return
		end
		if Wanted() then
			result = ns.CVarAim(CVAR, DARK, KEY .. ".questPages")
			if result == "later" and db.questContrastGame == nil then
				db.questContrastGame = now
			elseif result == "refused" then
				db.questContrastGame = nil
			end
			return
		end
		result = nil
		local game = db.questContrastGame
		if type(game) ~= "string" then
			return
		end
		if now == DARK and game ~= DARK and ns.CVarAim(CVAR, game, KEY .. ".questPages") == "later" then
			return
		end
		db.questContrastGame = nil
		ns.CVarUnqueue(CVAR)
	end

	local function Held()
		local db = ns.Account()
		return type(db) == "table" and type(db.questContrastGame) == "string" and Text(CVAR) == DARK and ns.CVarQueued(CVAR) ~= db.questContrastGame
	end

	ns.GiveBackPart(30, "quest page contrast", Held, function()
		local had = Held()
		Apply()
		ns.CVarWhenWritten(CVAR, function()
			local db = ns.Account()
			if type(db) == "table" then
				db.questContrastGame = nil
			end
		end)
		return had and (ns.CVarQueued(CVAR) ~= nil and "later" or "back") or nil
	end)

	function ns.QuestPagesSync()
		Apply()
	end

	function ns.QuestPagesState()
		return result, Wanted(), Text(CVAR)
	end
end

do
	local LEFT = {
		{ key = "unitframes", order = 66, label = "party and raid options", field = "groupCvars", db = "Character" },
		{ key = "combattext", order = 71, label = "combat text settings", field = "cvars", db = "Account", asked = true },
	}

	local function Store(part)
		local db = ns[part.db]()
		local store = type(db) == "table" and db[part.field] or nil
		return type(store) == "table" and store or nil, db
	end

	local function Ours(rec, now)
		return type(rec) == "table" and type(rec.game) == "string" and type(rec.wrote) == "string" and now ~= nil and not ns.CVarTextSame(now, rec.game)
			and (ns.CVarTextSame(now, rec.wrote) or ns.CVarTextSame(now, rec.held))
	end

	local function Drop(part, name)
		local store, db = Store(part)
		if store then
			store[name] = nil
			if next(store) == nil then
				db[part.field] = nil
			end
		end
	end

	local function Names(part)
		local list = {}
		for name in pairs(Store(part) or {}) do
			if type(name) == "string" then
				list[#list + 1] = name
			end
		end
		return list
	end

	local function Held(part)
		local store = not ns.Installed(part.key) and Store(part)
		for _, name in ipairs(store and Names(part) or {}) do
			local rec = store[name]
			if Ours(rec, Text(name)) and not ns.CVarTextSame(ns.CVarQueued(name), rec.game) then
				return true
			end
		end
		return false
	end

	local function Back(part)
		local store, waits = not ns.Installed(part.key) and Store(part), false
		for _, name in ipairs(store and Names(part) or {}) do
			local rec, now = store[name], Text(name)
			if part.asked and type(rec) == "table" and type(rec.wrote) == "string" and now ~= nil and not ns.CVarTextSame(now, rec.wrote)
				and not ns.CVarTextSame(now, rec.game) and ns.CVarTextSame(ns.CVarAsked(name), rec.wrote) then
				rec.wrote, rec.held = now, nil
			end
			if Ours(rec, now) then
				ns.CVarQueue(name, rec.game)
				ns.CVarWhenWritten(name, function()
					Drop(part, name)
				end)
				waits = true
			elseif now ~= nil then
				Drop(part, name)
			end
		end
		return waits
	end

	for _, part in ipairs(LEFT) do
		ns.GiveBackPart(part.order, part.label, function()
			return Held(part)
		end, function()
			return Back(part) and "later" or nil
		end)
	end

	function ns.GiveBackLeftovers()
		for _, part in ipairs(LEFT) do
			Back(part)
		end
	end

	local login = CreateFrame("Frame")
	ns.Own[login] = true
	login:RegisterEvent("PLAYER_LOGIN")
	login:SetScript("OnEvent", function()
		local ok, err = pcall(ns.GiveBackLeftovers)
		if not ok then
			geterrorhandler()(err)
		end
	end)
end
