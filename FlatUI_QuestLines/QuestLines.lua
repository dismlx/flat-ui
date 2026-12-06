local _, ns = ...

local KEY = "questlines"
local D = ns.QuestLinesData
local L = { handed = {}, done = {}, log = {}, titles = {}, states = {}, said = {}, lists = {}, stageIds = {}, index = {}, counts = {}, requested = {},
	who = {}, pending = false, held = false, dirty = true, sample = false, quiet = false, loaded = false, entered = false, waitUntil = nil,
	asks = 0, walks = 0, objectives = {} }
local T = {
	OFF = "Flat UI: Quest lines is off. Turn it on at the top of the Quest lines page.",
	UNKNOWN = "Flat UI: no quest line called \"%s\". Lines: %s.",
	FOLLOWING = "Flat UI: following %s. /flatui lines stop %s stops it.",
	FOLLOWED = "Flat UI: %s is on the Next step card. /flatui lines stop %s stops it.",
	NO_CARD = "Flat UI: following %s. Next step card is off on the Quest lines page, so only chat says its steps.",
	STOPPED = "Flat UI: %s is no longer followed. /flatui lines follow %s follows it again.",
	NOT_FOLLOWED = "Flat UI: %s is not followed.",
	WHICH = "Flat UI: name a line: set2, spire, scholo or onyxia.",
	LINE_DONE = "Flat UI: %s is done.",
	SAID = "Flat UI: %s, %d of %d done. Next: %s%s.%s%s",
	PART = "Flat UI: %s, %s done: %d of %d.",
	NEXT = "Flat UI: %s, %d of %d: next %s%s%s.",
	NEXT_DONE = "Flat UI: %s is done.",
	NONE = "Flat UI: no quest line followed or started yet. /flatui lines opens the window.",
	IDS = "Flat UI: %s. Done: %s. In your log: %s. Class hand-ins found: %s.",
	NOTHING = "none",
	WAITING = "Flat UI: Quest lines reads your quest log a moment after you log in. Try again in a few seconds.",
	STATUS = "Quest lines: following %s.",
	WAIT_FACTION = "Quest lines: waiting for the game to give your faction.",
	HELP = {
		"/flatui lines - the Quest lines window; lines <line> opens it on one: set2, spire, scholo, onyxia",
		"/flatui lines follow <line>, stop <line> - follow a line on the card or stop; lines next says each next step, lines ids what the game counts as done",
	},
	WORDS = { done = "Done", later = "Done", log = "In your log", ready = "Ready to hand in", part = "Next", next = "Next", none = "Later" },
	STATE_LOW = { log = "in your log", ready = "ready to hand in" },
	FROM = "From %s, %s",
	TO = "Hand it in to %s, %s",
	STARTS = "Starts from %s",
	STARTS_FROM = "Starts from %s, from %s, %s",
	GHOST = "Seen only with the Extra-Dimensional Ghost Revealer in your bags.",
	COSTS = "Costs %s; you have %s.",
	COSTS_ONLY = "Costs %s.",
	BUY = "Buy the %s from %s: %s list price.",
	REP = "Needs %s with the %s; you are %s.",
	KEY_HAD = "Needs %s: you have it.",
	KEY_NOT = "Needs %s: not yet (%s, %d of %d).",
	LEVEL = "From level %d; you are %d.",
	BANK_KEEP = "%s: it is in your bank.",
	BOSS = "Boss to summon: %s, %s.",
	WHERE = "Where: %s.",
	ONE_OF = "One of these, as Bodley asks:",
	CHOICE = "%s: %s",
	IN_BANK = " (%d in the bank)",
	WORN = ", worn: take it off to hand it in",
	AHEAD = "Fees and buys ahead: %s, at list prices.",
	AHEAD_NONE = "No fees or buys ahead.",
	FOR = { A = "For an Alliance %s.", H = "For a Horde %s." },
	FOR_ANY = "For this character.",
	SAY_REP = " Needs %s with the %s.",
	SAY_KEY = " Needs %s.",
	SAY_BRING = " Bring: %s.",
	SAY_START = ", which starts from %s",
	AND_MORE = "and more",
	STANDING = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" },
	SAMPLE = { [11371] = { 2, 0 }, [12810] = { 20, 0 }, [14342] = { 0, 1 }, [15407] = { 4, 0 }, [22115] = { 1, 0 } },
	CONNECT = { ["outside "] = " ", ["on "] = " ", ["above "] = " ", ["near "] = " ", ["the gates "] = " at " },
}
L.T, L.D, L.KEY = T, D, KEY
ns.QuestLines = L

function L.Ask(fn, ...)
	local errands = ns.Errands
	if type(errands) == "table" and type(errands.Ask) == "function" then
		return errands.Ask(fn, ...)
	end
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b = pcall(fn, ...)
	if not ok or ns.IsSecret(a) then
		return nil
	end
	return a, not ns.IsSecret(b) and b or nil
end

function L.Api(space, name)
	local t = _G[space]
	if type(t) ~= "table" or ns.IsSecret(t) then
		return nil
	end
	local ok, fn = pcall(function()
		return t[name]
	end)
	return ok and type(fn) == "function" and fn or nil
end

function L.Field(t, key)
	if t == nil or ns.IsSecret(t) or type(t) ~= "table" then
		return nil
	end
	local ok, value = pcall(function()
		return t[key]
	end)
	if not ok or ns.IsSecret(value) then
		return nil
	end
	return value
end

function L.Run(fn, ...)
	if type(ns.modules) ~= "table" or ns.modules[KEY] == nil then
		return false
	end
	return ns.Try(KEY, fn, ...)
end

function L.On()
	return ns.ModuleOn(KEY)
end

function L.Opt(key)
	return ns.Get(KEY .. "." .. key)
end

function L.Fighting()
	return L.fight == true or L.Ask(InCombatLockdown) == true
end

function L.Now()
	local now = L.Ask(GetTime)
	return ns.Finite(now) and now or 0
end

function L.Money(copper)
	local errands = ns.Errands
	if type(errands) == "table" and type(errands.Money) == "function" then
		return errands.Money(copper)
	end
	return ("%dg"):format(math.floor((tonumber(copper) or 0) / 10000))
end

function L.Join(parts)
	if #parts <= 1 then
		return parts[1] or ""
	end
	return table.concat(parts, ", ", 1, #parts - 1) .. " and " .. parts[#parts]
end

function L.Who()
	local who = L.who
	local faction = L.Ask(UnitFactionGroup, "player")
	who.side = faction == "Alliance" and "A" or faction == "Horde" and "H" or nil
	who.faction = who.side and faction or nil
	local name, class = L.Ask(UnitClass, "player")
	who.class = type(class) == "string" and D.sets[class] ~= nil and class or nil
	who.className = who.class and type(name) == "string" and name or nil
	local level = L.Ask(UnitLevel, "player")
	who.level = ns.Finite(level) and level or nil
	return who
end

function L.Keep(step, side)
	if step.stage or step.q or step.any then
		return true
	end
	if step.all then
		return step.side == nil or side == nil or step.side == side
	end
	if side == nil then
		return true
	end
	return step[side] ~= nil
end

function L.Steps(key, side)
	local cache = key .. ":" .. (side or "?")
	local list = L.lists[cache]
	if list then
		return list
	end
	list = {}
	for _, step in ipairs(D.lines[key].steps) do
		if L.Keep(step, side) then
			list[#list + 1] = step
		end
	end
	L.lists[cache] = list
	return list
end

function L.StageIds(step)
	local list = L.stageIds[step]
	if list then
		return list
	end
	list = {}
	for _, id in ipairs(step.ids or {}) do
		list[#list + 1] = id
	end
	if step.range then
		for id = step.range[1], step.range[2] do
			list[#list + 1] = id
		end
	end
	for _, id in ipairs(step.more or {}) do
		list[#list + 1] = id
	end
	L.stageIds[step] = list
	return list
end

function L.Members(step, side)
	if step.q then
		return { step.q }
	elseif step.any then
		return step.any
	elseif step.all then
		return step.all
	elseif step.stage then
		return L.StageIds(step)
	end
	local list = {}
	if side then
		list[1] = step[side]
	else
		list[#list + 1] = step.A
		list[#list + 1] = step.H
	end
	return list
end

function L.Index(side)
	local cache = side or "?"
	local index = L.index[cache]
	if index then
		return index
	end
	index = {}
	for _, key in ipairs(D.order) do
		for _, step in ipairs(L.Steps(key, side)) do
			for _, id in ipairs(L.Members(step, side)) do
				index[id] = index[id] or key
			end
		end
	end
	L.index[cache] = index
	return index
end

function L.Find(word)
	if type(word) ~= "string" then
		return nil
	end
	local low = word:lower():match("^%s*(.-)%s*$")
	if low == "" then
		return nil
	end
	for _, key in ipairs(D.order) do
		if key:lower() == low then
			return key
		end
		for _, each in ipairs(D.lines[key].words or {}) do
			if each == low then
				return key
			end
		end
	end
	return nil
end

function L.Labels()
	local labels = {}
	for _, key in ipairs(D.order) do
		labels[#labels + 1] = D.lines[key].label
	end
	return table.concat(labels, ", ")
end

function L.Saved()
	local char = ns.Character()
	local raw = type(char) == "table" and char.questLines or nil
	if type(raw) ~= "table" then
		raw = nil
	end
	local follow, stopped, seen = {}, {}, {}
	local list = raw and raw.follow
	if type(list) == "table" then
		for _, key in ipairs(list) do
			if type(key) == "string" and D.lines[key] and not seen[key] then
				seen[key] = true
				follow[#follow + 1] = key
			end
		end
	end
	local was = raw and raw.stopped
	if type(was) == "table" then
		for _, key in ipairs(D.order) do
			if was[key] == true then
				stopped[key] = true
			end
		end
	end
	local open = raw and raw.open
	return { follow = follow, stopped = stopped, open = type(open) == "string" and D.lines[open] and open or nil }
end

function L.Write(saved)
	local char = ns.Character()
	if type(char) ~= "table" then
		return false
	end
	local raw = char.questLines
	if type(raw) ~= "table" then
		raw = {}
		char.questLines = raw
	end
	raw.follow, raw.stopped, raw.open = saved.follow, saved.stopped, saved.open
	return true
end

function L.Followed()
	return L.Saved().follow
end

function L.IsFollowed(key)
	for _, each in ipairs(L.Followed()) do
		if each == key then
			return true
		end
	end
	return false
end

function L.Remember(key)
	local saved = L.Saved()
	if saved.open ~= key and D.lines[key] then
		saved.open = key
		L.Write(saved)
	end
end

function L.Follow(key, quiet)
	if not D.lines[key] then
		return false
	end
	local saved = L.Saved()
	local had = false
	for _, each in ipairs(saved.follow) do
		had = had or each == key
	end
	if not had then
		saved.follow[#saved.follow + 1] = key
	end
	saved.stopped[key] = nil
	L.Write(saved)
	if not quiet then
		local label = D.lines[key].label
		print(L.Opt("card") == true and T.FOLLOWED:format(label, key) or T.NO_CARD:format(label))
	end
	L.Changed()
	return true
end

function L.Stop(key, quiet)
	if not D.lines[key] then
		return false
	end
	local saved = L.Saved()
	local list = {}
	for _, each in ipairs(saved.follow) do
		if each ~= key then
			list[#list + 1] = each
		end
	end
	saved.follow = list
	saved.stopped[key] = true
	L.Write(saved)
	if not quiet then
		print(T.STOPPED:format(D.lines[key].label, key))
	end
	L.Changed()
	return true
end

function L.Unfollow(key)
	local saved = L.Saved()
	local list = {}
	for _, each in ipairs(saved.follow) do
		if each ~= key then
			list[#list + 1] = each
		end
	end
	saved.follow = list
	L.Write(saved)
end

function L.WindowOpen()
	local fn = ns.QuestLinesIsOpen
	return type(fn) == "function" and fn() == true
end

function L.WindowLine()
	local fn = ns.QuestLinesLine
	return type(fn) == "function" and fn() or nil
end

function L.Wanted()
	if not L.On() then
		return false
	end
	if L.sample or L.WindowOpen() then
		return true
	end
	return (L.Opt("card") == true or L.Opt("say") == true) and #L.Followed() > 0
end

function L.InUse()
	local list, seen = {}, {}
	if L.Opt("card") == true or L.Opt("say") == true then
		for _, key in ipairs(L.Followed()) do
			seen[key] = true
			list[#list + 1] = key
		end
	end
	local open = L.WindowOpen() and L.WindowLine() or nil
	if open and not seen[open] then
		list[#list + 1] = open
	end
	return list
end

function L.Changed()
	L.dirty = true
	L.Schedule()
	L.Sync()
end

function L.Dirty()
	L.dirty = true
	L.Schedule()
end

function L.Schedule()
	if L.pending or not L.entered or not L.Wanted() then
		return
	end
	if L.waitUntil and L.Now() < L.waitUntil then
		return
	end
	L.pending = true
	local function run()
		L.pending = false
		if L.On() then
			L.Run(L.Refresh)
		end
	end
	if not L.Later(0.3, run) then
		if L.On() then
			L.Run(L.Refresh)
		end
		L.pending = false
	end
end

function L.Later(seconds, fn)
	return type(C_Timer) == "table" and type(C_Timer.After) == "function" and pcall(C_Timer.After, seconds, fn)
end

function L.Sync()
	for _, name in ipairs({ "QuestCardSync", "QuestLinesSync" }) do
		local fn = ns[name]
		if type(fn) == "function" then
			fn()
		end
	end
end

function L.IsDone(id)
	if L.done[id] or L.handed[id] then
		return true
	end
	if L.quiet then
		return false
	end
	local fn = L.Api("C_QuestLog", "IsQuestFlaggedCompleted")
	if not fn then
		return false
	end
	L.asks = L.asks + 1
	if L.Ask(fn, id) == true then
		L.done[id] = true
		return true
	end
	return false
end

function L.Known(step, side)
	for _, id in ipairs(L.Members(step, side)) do
		if L.done[id] or L.handed[id] then
			return true
		end
	end
	return false
end

function L.Walk()
	local log, titles = {}, {}
	L.log, L.titles = log, titles
	local count, info = L.Api("C_QuestLog", "GetNumQuestLogEntries"), L.Api("C_QuestLog", "GetInfo")
	if not count or not info then
		return false
	end
	L.walks = L.walks + 1
	local shown, quests = L.Ask(count)
	local n = math.max(ns.Finite(shown) and shown or 0, ns.Finite(quests) and quests or 0)
	for i = 1, math.min(math.floor(n), 100) do
		local entry = L.Ask(info, i)
		local id = L.Field(entry, "questID")
		if ns.Finite(id) and id > 0 and L.Field(entry, "isHeader") ~= true and L.Field(entry, "isHidden") ~= true then
			local title = L.Field(entry, "title")
			log[id] = type(title) == "string" and title or true
			if type(title) == "string" and title ~= "" then
				titles[title] = id
			end
		end
	end
	return true
end

function L.Ready(id)
	if L.quiet then
		return false
	end
	local ready = L.Api("C_QuestLog", "ReadyForTurnIn")
	if ready and L.Ask(ready, id) == true then
		return true
	end
	local complete = L.Api("C_QuestLog", "IsComplete")
	return complete ~= nil and L.Ask(complete, id) == true
end

function L.InLog(id)
	if not L.log[id] then
		return nil
	end
	return L.Ready(id) and "ready" or "log"
end

function L.MarkAll(step)
	local parts, done, inLog = {}, 0, nil
	for _, id in ipairs(step.all) do
		if L.IsDone(id) then
			parts[id] = "done"
			done = done + 1
		elseif L.log[id] then
			parts[id] = L.InLog(id)
			inLog = inLog or id
		end
	end
	if done == #step.all then
		return "done", nil, parts
	elseif inLog then
		return parts[inLog], inLog, parts
	elseif done > 0 then
		return "part", nil, parts
	end
	return nil, nil, parts
end

function L.Mark(step, side)
	if step.all then
		return L.MarkAll(step)
	end
	local members = L.Members(step, side)
	for _, id in ipairs(members) do
		if L.IsDone(id) then
			return "done", id
		end
	end
	for _, id in ipairs(members) do
		if L.log[id] then
			return L.InLog(id), id
		end
	end
	if step.stage then
		local id = L.titles[step.name]
		if id then
			return L.InLog(id), id
		end
	end
	return nil
end

function L.Compute(key)
	local side = L.who.side
	local steps = L.Steps(key, side)
	local line = D.lines[key]
	local state = { key = key, line = line, steps = steps, total = #steps, marks = {}, members = {}, parts = {}, side = side, class = L.who.class, known = true,
		round = L.round }
	local top
	for i = #steps, 1, -1 do
		local mark, member, parts = L.Mark(steps[i], side)
		state.parts[i] = parts
		if mark then
			state.marks[i], state.members[i], top = mark, member, i
			break
		end
	end
	for i = 1, (top or 1) - 1 do
		state.marks[i] = L.Known(steps[i], side) and "done" or "later"
	end
	local nextIndex = 1
	if top then
		nextIndex = state.marks[top] == "done" and top + 1 or top
	end
	if nextIndex > #steps then
		nextIndex = nil
	end
	state.next = nextIndex
	state.count = nextIndex and nextIndex - 1 or #steps
	if nextIndex then
		L.After(state, nextIndex)
		state.parts[nextIndex] = state.parts[nextIndex] or (steps[nextIndex].all and select(3, L.MarkAll(steps[nextIndex]))) or nil
	end
	state.complete = nextIndex == nil or (line.done ~= nil and L.Has(line.done))
	if state.complete then
		state.count = #steps
	end
	L.states[key] = state
	return state
end

function L.After(state, i)
	local step = state.steps[i]
	if state.members[i] or not step.any or not step.after then
		return
	end
	for _, id in ipairs(step.any) do
		local before = step.after[id]
		if before and L.IsDone(before) then
			state.members[i] = id
			return
		end
	end
end

function L.State(key)
	return L.states[key]
end

function L.Refresh()
	if not L.On() then
		L.Sync()
		return
	end
	if L.sample then
		L.Sync()
		return
	end
	if L.waitUntil and L.Now() < L.waitUntil then
		return
	end
	if L.Fighting() then
		L.held = true
		return
	end
	L.held, L.dirty, L.counts, L.objectives, L.round = false, false, {}, {}, (L.round or 0) + 1
	L.Who()
	L.Walk()
	L.loaded = true
	for _, key in ipairs(L.InUse()) do
		L.Compute(key)
	end
	L.Tell()
	L.Sync()
end

function L.RefreshNow()
	if L.sample or not L.entered or (L.waitUntil and L.Now() < L.waitUntil) then
		return false
	end
	L.held, L.dirty, L.counts, L.objectives, L.round = false, false, {}, {}, (L.round or 0) + 1
	L.Who()
	L.Walk()
	L.loaded = true
	for _, key in ipairs(L.InUse()) do
		L.Compute(key)
	end
	return true
end

function L.Tell()
	local follow = L.Followed()
	for _, key in ipairs(follow) do
		local state = L.states[key]
		local id = L.said[key]
		if state and state.round ~= L.round then
			state = nil
		end
		if state and state.complete then
			print(T.LINE_DONE:format(state.line.label))
			L.Unfollow(key)
		elseif state and id and L.Opt("say") == true then
			print(L.SayLine(state, id))
		end
	end
	L.said = {}
end

function L.Person(field, side)
	if type(field) == "table" then
		field = side and field[side] or field.A or field.H
	end
	return field and D.people[field] or nil
end

function L.Text(value, side)
	if type(value) == "table" then
		return side and value[side] or value.A or value.H
	end
	return value
end

function L.Pick(list, side)
	if type(list) ~= "table" then
		return nil
	end
	if list.A or list.H then
		return side and list[side] or list.A or list.H
	end
	return list
end

function L.Where(person)
	for start, joint in pairs(T.CONNECT) do
		if person[2]:sub(1, #start) == start then
			return person[1] .. joint .. person[2]
		end
	end
	return person[1] .. " in " .. person[2]
end

function L.QuestName(id, state)
	if not (state and state.sample) and not L.quiet then
		local fn = L.Api("C_QuestLog", "GetTitleForQuestID")
		local title = fn and L.Ask(fn, id)
		if type(title) == "string" and title ~= "" then
			return title
		end
		local load = L.Api("C_QuestLog", "RequestLoadQuestByID")
		if load and fn and not L.requested[id] then
			L.requested[id] = true
			L.Ask(load, id)
		end
	end
	return D.names[id] or ("Quest " .. tostring(id))
end

function L.ItemName(id)
	if not L.quiet then
		local fn = L.Api("C_Item", "GetItemNameByID")
		local name = fn and L.Ask(fn, id)
		if type(name) == "string" and name ~= "" then
			return name
		end
	end
	return D.items[id] or ("Item " .. tostring(id))
end

function L.Name(state, i)
	local step = state.steps[i]
	local member = state.members[i]
	if step.stage then
		local title = member and L.log[member]
		return type(title) == "string" and not state.sample and title or step.name
	elseif step.all then
		local parts = state.parts[i] or {}
		for _, id in ipairs(step.all) do
			if parts[id] ~= "done" then
				return L.QuestName(id, state)
			end
		end
		return L.QuestName(step.all[1], state)
	end
	return L.QuestName(member or L.Members(step, state.side)[1] or step.A or step.H, state)
end

function L.Place(state, i)
	local step = state.steps[i]
	local person = L.Person(step.from, state.side) or L.Person(step.to, state.side)
	return person and person[2] or ""
end

function L.Count(id)
	if L.quiet then
		local sample = T.SAMPLE[id]
		return sample and sample[1] or 0, sample and sample[2] or 0
	end
	local cached = L.counts[id]
	if cached then
		return cached[1], cached[2]
	end
	local fn = L.Api("C_Item", "GetItemCount")
	local bags, all = 0, 0
	if fn then
		local b = L.Ask(fn, id)
		local a = L.Ask(fn, id, true)
		bags = ns.Finite(b) and math.max(0, b) or 0
		all = ns.Finite(a) and math.max(a, bags) or bags
	end
	local bank = all - bags
	local saved = L.SavedBank(id)
	if saved > bank then
		bank = saved
	end
	L.counts[id] = { bags, bank }
	return bags, bank
end

function L.SavedBank(id)
	local bags = ns.Bags
	local data = type(bags) == "table" and bags.Data or nil
	local mine = type(data) == "table" and data.Mine or nil
	if type(mine) ~= "function" then
		return 0
	end
	local ok, _, bank = pcall(mine, id)
	return ok and ns.Finite(bank) and bank > 0 and bank or 0
end

function L.Has(id)
	local bags, bank = L.Count(id)
	return bags + bank > 0
end

function L.Worn(id)
	if L.quiet then
		return false
	end
	local fn = L.Api("C_Item", "IsEquippedItem")
	return fn ~= nil and L.Ask(fn, id) == true
end

function L.Gold()
	if L.quiet then
		return nil
	end
	local money = L.Ask(GetMoney)
	return ns.Finite(money) and money or nil
end

function L.Reaction(faction)
	if L.quiet then
		return nil
	end
	local fn = L.Api("C_Reputation", "GetFactionDataByID")
	local data = fn and L.Ask(fn, faction)
	local reaction = L.Field(data, "reaction")
	return ns.Finite(reaction) and reaction or nil
end

function L.Standing(n)
	local word = _G["FACTION_STANDING_LABEL" .. n]
	if type(word) == "string" and not ns.IsSecret(word) and word ~= "" then
		return word
	end
	return T.STANDING[n] or tostring(n)
end

function L.Objectives(id)
	if L.quiet then
		return {}
	end
	local cached = L.objectives[id]
	if cached then
		return cached
	end
	local list = {}
	local fn = L.Api("C_QuestLog", "GetQuestObjectives")
	local got = fn and L.Ask(fn, id)
	if type(got) == "table" then
		for i = 1, 10 do
			local entry = L.Field(got, i)
			if entry == nil then
				break
			end
			local text = L.Field(entry, "text")
			if type(text) == "string" and text ~= "" then
				local need = L.Field(entry, "numRequired")
				list[#list + 1] = { text = text, finished = L.Field(entry, "finished") == true, need = ns.Finite(need) and need > 0 and need or nil }
			end
		end
	end
	L.objectives[id] = list
	return list
end

function L.Item(id, need, set, alt)
	local bags, bank = L.Count(id)
	if alt then
		local b, k = L.Count(alt)
		bags, bank = bags + b, bank + k
	end
	local worn = set and L.Worn(id) or false
	return { id = id, name = L.ItemName(id), need = need, bags = bags, bank = bank, have = bags + bank, worn = worn,
		short = worn or bags < need }
end

function L.AddItems(info, list, alt)
	if type(list) ~= "table" then
		return
	end
	for i = 1, #list - 1, 2 do
		info.bring[#info.bring + 1] = L.Item(list[i], list[i + 1], false, alt and alt[list[i]])
	end
end

function L.ItemText(item)
	local text = ("%s %d/%d"):format(item.name, item.have, item.need)
	if item.bank > 0 then
		text = text .. T.IN_BANK:format(item.bank)
	end
	if item.worn then
		text = text .. T.WORN
	end
	return text
end

function L.People(info, step, side, mark)
	local from, to = L.Person(step.from, side), L.Person(step.to, side)
	to = to or from
	if step.start then
		info.who[#info.who + 1] = from and T.STARTS_FROM:format(L.ItemName(step.start), from[1], from[2]) or T.STARTS:format(L.ItemName(step.start))
	elseif from then
		info.who[#info.who + 1] = T.FROM:format(from[1], from[2])
	end
	if to and to ~= from then
		info.who[#info.who + 1] = T.TO:format(to[1], to[2])
	end
	if (from and from.ghost) or (to and to.ghost) then
		info.who[#info.who + 1] = T.GHOST
	end
	local now = (mark == "log" or mark == "ready") and to or from
	if now then
		info.person = now[1] .. ", " .. now[2]
		info.where = L.Where(now)
	elseif step.start then
		info.person = T.STARTS:format(L.ItemName(step.start))
	end
	info.from, info.to = from, to
end

function L.Key(info, key)
	local line = D.lines[key]
	if not line then
		return
	end
	local had = line.done ~= nil and L.Has(line.done)
	local state = L.states[key]
	if not had and not (state and state.side == L.who.side and state.known and state.round == L.round) then
		state = L.Compute(key)
	end
	had = had or (state ~= nil and state.complete)
	local name = "the " .. line.label
	if had then
		info.gates[#info.gates + 1] = { text = T.KEY_HAD:format(name) }
	else
		info.gates[#info.gates + 1] = { text = T.KEY_NOT:format(name, line.short, state and state.count or 0, state and state.total or #line.steps), red = true,
			say = T.SAY_KEY:format(name) }
	end
end

function L.Gates(info, state, i, per)
	local step, line = state.steps[i], state.line
	if step.rep and not (step.buy and L.Has(step.buy[1])) then
		local reaction = L.Reaction(step.rep[1])
		if reaction and reaction < step.rep[2] then
			local faction = D.factions[step.rep[1]] or tostring(step.rep[1])
			info.gates[#info.gates + 1] = { text = T.REP:format(L.Standing(step.rep[2]), faction, L.Standing(reaction)), red = true,
				say = T.SAY_REP:format(L.Standing(step.rep[2]), faction) }
		end
	end
	local key = step.key or (per and per.key)
	if key and not state.sample then
		L.Key(info, key)
	end
	local level = type(line.level) == "table" and (line.level[state.side or "A"] or line.level.A) or line.level
	local mine = not L.quiet and L.who.level or nil
	if ns.Finite(level) and mine and mine < level then
		info.gates[#info.gates + 1] = { text = T.LEVEL:format(level, mine), red = true }
	end
	local keep = line.keep
	if keep and i >= keep[2] and i <= keep[3] then
		local bags, bank = L.Count(keep[1])
		if bags + bank <= 0 then
			info.gates[#info.gates + 1] = { text = keep[4], red = true }
		elseif bags <= 0 then
			info.gates[#info.gates + 1] = { text = T.BANK_KEEP:format(L.ItemName(keep[1])), red = true }
		end
	end
end

function L.Money2(info, step)
	if step.gold then
		local money = L.Gold()
		if money then
			info.gold = { text = T.COSTS:format(L.Money(step.gold), L.Money(money)), red = money < step.gold }
		else
			info.gold = { text = T.COSTS_ONLY:format(L.Money(step.gold)) }
		end
	end
	if step.buy and not L.Has(step.buy[1]) then
		info.buy = { text = T.BUY:format(L.ItemName(step.buy[1]), step.buy[3], L.Money(step.buy[2])) }
	end
end

function L.Choices(info, step)
	if not step.per then
		return
	end
	info.lines[#info.lines + 1] = T.ONE_OF
	for _, id in ipairs(step.any) do
		local per = step.per[id] or {}
		local what = per.boss or (per.bring and L.ItemName(per.bring[1])) or L.QuestName(id)
		info.lines[#info.lines + 1] = T.CHOICE:format(what, per.where or "")
	end
end

function L.Parts(info, state, i)
	local step = state.steps[i]
	local parts = state.parts[i] or {}
	info.parts = {}
	local done = 0
	for _, id in ipairs(step.all) do
		local mark = parts[id]
		done = done + (mark == "done" and 1 or 0)
		info.parts[#info.parts + 1] = { id = id, name = L.QuestName(id, state), mark = mark }
		if mark ~= "done" then
			local per = step.per and step.per[id]
			if per then
				L.AddItems(info, per.bring)
			end
		end
	end
	info.partsDone = done
end

function L.Live(info, member)
	if not member or not L.log[member] then
		return
	end
	info.objectives = {}
	for _, objective in ipairs(L.Objectives(member)) do
		local matched = false
		for _, item in ipairs(info.bring) do
			if objective.text:find(item.name, 1, true) then
				matched = true
				if objective.need then
					item.need = objective.need
					item.short = item.worn or item.bags < item.need
				end
			end
		end
		if not matched then
			info.objectives[#info.objectives + 1] = objective
		end
	end
end

function L.Details(state, i)
	local quiet = L.quiet
	L.quiet = quiet or state.sample == true
	local ok, info = pcall(L.Build, state, i)
	L.quiet = quiet
	if not ok then
		error(info, 0)
	end
	return info
end

function L.Build(state, i)
	local step, side = state.steps[i], state.side
	local mark = state.marks[i] or (i == state.next and "next" or "none")
	local member = state.members[i]
	local info = { index = i, step = step, mark = mark, member = member, name = L.Name(state, i), bring = {}, lines = {}, gates = {}, who = {} }
	local per = member and step.per and step.per[member] or nil
	L.People(info, step, side, mark)
	L.AddItems(info, L.Pick(step.bring, side), step.alt)
	if per then
		L.AddItems(info, per.bring)
		if per.boss then
			info.lines[#info.lines + 1] = T.BOSS:format(per.boss, per.where or "")
		elseif per.where then
			info.lines[#info.lines + 1] = T.WHERE:format(per.where)
		end
	elseif step.any then
		L.Choices(info, step)
	end
	if step.all then
		L.Parts(info, state, i)
	end
	if step.stage and state.class then
		local set = D.sets[state.class]
		for _, slot in ipairs(D.stages[step.stage]) do
			info.bring[#info.bring + 1] = L.Item(set[slot], 1, true)
		end
	end
	L.Live(info, member)
	L.Money2(info, step)
	L.Gates(info, state, i, per)
	info.how = L.Text(step.how, side)
	info.ids = L.Members(step, side)
	info.later = mark == "later"
	return info
end

function L.Word(mark)
	return T.WORDS[mark] or T.WORDS.none
end

function L.NeedParts(info)
	local parts = {}
	for _, objective in ipairs(info.objectives or {}) do
		parts[#parts + 1] = { text = objective.text, red = not objective.finished }
	end
	for _, item in ipairs(info.bring) do
		parts[#parts + 1] = { text = L.ItemText(item), red = item.short }
	end
	if info.gold then
		parts[#parts + 1] = info.gold
	end
	if info.buy then
		parts[#parts + 1] = info.buy
	end
	for _, gate in ipairs(info.gates) do
		parts[#parts + 1] = gate
	end
	return parts
end

function L.Ahead(state)
	local total = 0
	if not state.next then
		return T.AHEAD_NONE
	end
	local quiet = L.quiet
	L.quiet = quiet or state.sample == true
	for i = state.next, state.total do
		local step = state.steps[i]
		total = total + (step.gold or 0)
		if step.buy and not L.Has(step.buy[1]) then
			total = total + step.buy[2]
		end
	end
	L.quiet = quiet
	return total > 0 and T.AHEAD:format(L.Money(total)) or T.AHEAD_NONE
end

function L.ForWho()
	local who = L.who
	local line = T.FOR[who.side or ""]
	if line and who.className then
		return line:format(who.className)
	end
	return T.FOR_ANY
end

function L.Missing(info)
	local list = {}
	for _, item in ipairs(info.bring) do
		if item.short then
			list[#list + 1] = item.worn and item.name or ("%d %s"):format(math.max(1, item.need - item.bags), item.name)
		end
	end
	if #list > 3 then
		return table.concat(list, ", ", 1, 3) .. " " .. T.AND_MORE
	end
	return table.concat(list, ", ")
end

function L.SayLine(state, id)
	local label = state.line.label
	for i, step in ipairs(state.steps) do
		if step.all then
			for _, member in ipairs(step.all) do
				if member == id and state.marks[i] ~= "done" and state.marks[i] ~= "later" then
					local info = L.Details(state, i)
					return T.PART:format(label, L.QuestName(id, state), info.partsDone or 0, #step.all)
				end
			end
		end
	end
	local info = L.Details(state, state.next)
	local from = ""
	if info.from then
		from = ", from " .. L.Where(info.from)
	elseif info.step.start then
		from = T.SAY_START:format(L.ItemName(info.step.start))
	end
	local gate = ""
	for _, each in ipairs(info.gates) do
		if each.say then
			gate = each.say
			break
		end
	end
	local missing = L.Missing(info)
	return T.SAID:format(label, state.count, state.total, info.name, from, gate, missing ~= "" and T.SAY_BRING:format(missing) or "")
end

function L.NextLine(state)
	if state.complete or not state.next then
		return T.NEXT_DONE:format(state.line.label)
	end
	local info = L.Details(state, state.next)
	local low = T.STATE_LOW[info.mark]
	return T.NEXT:format(state.line.label, state.count, state.total, info.name, low and (" (" .. low .. ")") or "", info.person and (", " .. info.person) or "")
end

function L.Started(state)
	for i = 1, state.total do
		if state.marks[i] then
			return true
		end
	end
	return false
end

function L.SlashNext()
	if not L.RefreshNow() then
		print(T.WAITING)
		return
	end
	local list = L.Followed()
	if #list == 0 then
		for _, key in ipairs(D.order) do
			if L.Started(L.Compute(key)) then
				list[#list + 1] = key
			end
		end
	end
	if #list == 0 then
		print(T.NONE)
		return
	end
	for _, key in ipairs(list) do
		print(L.NextLine(L.states[key] or L.Compute(key)))
	end
	L.Sync()
end

function L.SlashIds(word)
	local key = L.Find(word) or (L.WindowOpen() and L.WindowLine()) or L.Followed()[1] or D.order[1]
	if not L.RefreshNow() then
		print(T.WAITING)
		return
	end
	local done, inLog, stage = {}, {}, {}
	for _, step in ipairs(L.Steps(key, L.who.side)) do
		for _, id in ipairs(L.Members(step, L.who.side)) do
			if L.IsDone(id) then
				done[#done + 1] = tostring(id)
				if step.stage then
					stage[#stage + 1] = tostring(id)
				end
			end
			if L.log[id] then
				inLog[#inLog + 1] = tostring(id)
				if step.stage then
					stage[#stage + 1] = tostring(id)
				end
			end
		end
		if step.stage and L.titles[step.name] then
			stage[#stage + 1] = tostring(L.titles[step.name])
		end
	end
	local function List(list)
		return #list > 0 and table.concat(list, ", ") or T.NOTHING
	end
	print(T.IDS:format(D.lines[key].label, List(done), List(inLog), List(stage)))
end

function L.Slash(rest)
	if not L.On() then
		print(T.OFF)
		return
	end
	local text = type(rest) == "string" and rest:match("^%s*(.-)%s*$") or ""
	local verb, more = text:match("^(%S+)%s*(.-)$")
	verb = verb and verb:lower() or ""
	if verb == "" then
		local toggle = ns.QuestLinesToggle
		if type(toggle) == "function" then
			toggle()
		end
	elseif verb == "follow" or verb == "stop" then
		local key = L.Find(more)
		if not key then
			print(more == "" and T.WHICH or T.UNKNOWN:format(more, L.Labels()))
		elseif verb == "follow" then
			L.Follow(key)
		elseif not L.IsFollowed(key) then
			L.Stop(key, true)
			print(T.NOT_FOLLOWED:format(D.lines[key].label))
		else
			L.Stop(key)
		end
	elseif verb == "next" then
		L.SlashNext()
	elseif verb == "ids" then
		L.SlashIds(more)
	else
		local key = L.Find(text)
		if not key then
			print(T.UNKNOWN:format(text, L.Labels()))
			return
		end
		local open = ns.QuestLinesOpen
		if type(open) == "function" then
			open(key)
		end
	end
end

function L.Accepted(a, b)
	local id = ns.Finite(b) and b or a
	if not ns.Finite(id) then
		return
	end
	if L.Opt("autoFollow") == true then
		local key = L.Index(L.who.side)[id]
		local saved = L.Saved()
		if key and not saved.stopped[key] and not L.IsFollowed(key) then
			saved.follow[#saved.follow + 1] = key
			L.Write(saved)
			print(T.FOLLOWING:format(D.lines[key].label, key))
			L.Sync()
		end
	end
	L.Dirty()
end

function L.TurnedIn(id)
	if not ns.Finite(id) then
		return
	end
	L.handed[id], L.done[id] = true, true
	local key = L.Index(L.who.side)[id]
	if key and L.IsFollowed(key) then
		L.said[key] = id
	end
	L.Dirty()
end

function L.Entered()
	L.entered = true
	L.Who()
	L.waitUntil = L.Now() + 2
	local function go()
		L.waitUntil = nil
		if L.On() then
			L.Dirty()
			L.Sync()
		end
	end
	if not L.Later(2, go) then
		go()
	end
end

function L.Peace()
	L.Sync()
	if L.held then
		L.held = false
		L.Dirty()
	end
end

function L.Status()
	local lines = {}
	if not L.On() then
		return lines
	end
	if L.entered and not L.who.side then
		lines[#lines + 1] = T.WAIT_FACTION
	end
	local follow = L.Followed()
	if #follow > 0 then
		local parts = {}
		for _, key in ipairs(follow) do
			local state, label = L.states[key], D.lines[key].label
			parts[#parts + 1] = state and state.known and not state.sample and ("%s (%d of %d)"):format(label, state.count, state.total) or label
		end
		lines[#lines + 1] = T.STATUS:format(L.Join(parts))
	end
	return lines
end

function L.Clean(...)
	for i = 1, select("#", ...) do
		if ns.IsSecret((select(i, ...))) then
			return false
		end
	end
	return true
end

function L.SampleState()
	local side = L.who.side or "A"
	local steps = L.Steps("set2", side)
	local state = { key = "set2", line = D.lines.set2, steps = steps, total = #steps, marks = {}, members = {}, parts = {}, side = side,
		class = L.who.class, known = true, sample = true, next = 12, count = 11 }
	for i = 1, 11 do
		state.marks[i] = "done"
	end
	state.marks[12] = "log"
	return state
end

function ns.QuestLinesWindowLines()
	local lines = {}
	local follow = {}
	for _, key in ipairs(L.Followed()) do
		follow[key] = true
	end
	for index, key in ipairs(D.order) do
		local state, text = L.states[key], D.lines[key].label
		if state and state.known then
			text = ("%s: %d of %d"):format(text, state.count, state.total)
			if follow[key] then
				text = text .. ", followed"
			end
		elseif follow[key] then
			text = text .. ": followed"
		end
		lines[#lines + 1] = { index, text }
	end
	return lines
end

function ns.QuestLinesWindowPick(index)
	local key = D.order[index]
	if not key then
		return false, nil
	end
	if not L.On() then
		return false, T.OFF
	end
	local open = ns.QuestLinesOpen
	if type(open) ~= "function" then
		return false, nil
	end
	return open(key) ~= false, nil
end

function ns.QuestLinesCardChanged()
	L.Changed()
end

ns.Register(KEY, {
	label = "Quest lines",
	counted = false,
	Start = function()
		L.fight = L.Ask(InCombatLockdown) == true
		if L.entered then
			L.Dirty()
		end
	end,
	Refresh = function()
		L.Changed()
	end,
	events = {
		PLAYER_ENTERING_WORLD = function()
			L.fight = L.Ask(InCombatLockdown) == true
			L.Run(L.Entered)
		end,
		QUEST_ACCEPTED = function(a, b)
			L.Run(L.Accepted, a, b)
		end,
		QUEST_TURNED_IN = function(id)
			L.Run(L.TurnedIn, id)
		end,
		QUEST_REMOVED = function()
			L.Dirty()
		end,
		QUEST_LOG_UPDATE = function()
			L.Dirty()
		end,
		UNIT_QUEST_LOG_CHANGED = function()
			L.Dirty()
		end,
		BAG_UPDATE_DELAYED = function()
			L.Dirty()
		end,
		PLAYERBANKSLOTS_CHANGED = function()
			L.Dirty()
		end,
		BANKFRAME_OPENED = function()
			L.Dirty()
		end,
		PLAYER_MONEY = function()
			L.Dirty()
		end,
		PLAYER_LEVEL_UP = function()
			L.Dirty()
		end,
		UPDATE_FACTION = function()
			L.Dirty()
		end,
		QUEST_DATA_LOAD_RESULT = function()
			L.Dirty()
		end,
		GET_ITEM_INFO_RECEIVED = function()
			L.Dirty()
		end,
		ITEM_DATA_LOAD_RESULT = function()
			L.Dirty()
		end,
		PLAYER_REGEN_DISABLED = function()
			L.fight = true
			L.Sync()
		end,
		PLAYER_REGEN_ENABLED = function()
			L.fight = false
			L.Run(L.Peace)
		end,
	},
	filters = {
		UNIT_QUEST_LOG_CHANGED = function(unit)
			return not ns.IsSecret(unit) and unit == "player"
		end,
		QUEST_ACCEPTED = function(...)
			return L.Clean(...)
		end,
		QUEST_TURNED_IN = function(...)
			return L.Clean(...)
		end,
		QUEST_REMOVED = function(...)
			return L.Clean(...)
		end,
		QUEST_DATA_LOAD_RESULT = function(id, ok)
			return L.Clean(id, ok) and ns.Finite(id) and L.requested[id] == true and ok == true
		end,
		GET_ITEM_INFO_RECEIVED = function(id, ok)
			return L.Clean(id, ok) and ns.Finite(id) and D.items[id] ~= nil and ok == true
		end,
		ITEM_DATA_LOAD_RESULT = function(id, ok)
			return L.Clean(id, ok) and ns.Finite(id) and D.items[id] ~= nil and ok == true
		end,
		PLAYERBANKSLOTS_CHANGED = function(...)
			return L.Clean(...)
		end,
		PLAYER_LEVEL_UP = function(...)
			return L.Clean(...)
		end,
	},
	slash = { lines = function(rest)
		L.Slash(rest)
	end },
	help = T.HELP,
	Status = function()
		return L.Status()
	end,
})

if ns.TestMode then
	ns.TestMode.Register("questlines", { module = KEY, label = "Quest lines", refresh = true,
		Start = function()
			L.sample = true
			L.Sync()
		end,
		Stop = function()
			L.sample = false
			L.Sync()
			L.Dirty()
		end })
end
