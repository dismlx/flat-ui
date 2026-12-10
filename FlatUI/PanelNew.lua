local _, ns = ...

local New = { stamp = 0, petToken = 0 }
ns.PanelNew = New

local Look = ns.PanelLook

local HOLD = 0.25
local FADE, LOW, PEEK_LEVEL, FADE_STEPS = 0.12, 0.15, 950, 4
local BOX_W, BOX_H, GAP, BAR = 380, 160, 12, 28
local BAND = BOX_H + 2 * GAP
local LEFT_X, RIGHT_X, ACROSS = 16, 412, 776
local OFF = { off = true, none = true, never = true, hide = true }
local UPDATED = "Updated settings"
local POINT = "Point at a setting below to see it here."

New.CLEAR = "Clear marks (%d)"
New.UPDATED = UPDATED

local function IsText(value)
	return not ns.IsSecret(value) and type(value) == "string"
end

local function IsVersion(value)
	return IsText(value) and value:find("^%d+[%.%d]*$") ~= nil and value:find("%d") ~= nil
end

local function Whats()
	return type(ns.WhatsNew) == "table" and ns.WhatsNew or nil
end

local function Newer(a, b)
	local w = Whats()
	return w ~= nil and type(w.Newer) == "function" and w.Newer(a, b) == true
end

local function Now()
	if New.now then
		return New.now
	end
	local version = type(ns.WhatsNewVersion) == "function" and ns.WhatsNewVersion() or nil
	if IsVersion(version) then
		New.now = version
	end
	return New.now
end

local function Data()
	local w = Whats()
	return w and type(w.Data) == "function" and w.Data() or {}
end

local function Account()
	local db = type(ns.Account) == "function" and ns.Account() or nil
	return type(db) == "table" and db or nil
end

local function SeenSet(db)
	db = db or Account()
	local seen = db and db.newSeen
	return type(seen) == "table" and seen or nil
end

local function Say(text)
	local host = New.host
	if host and host.Say then
		host.Say(text)
	end
end

local function Later(seconds, fn)
	if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
		C_Timer.After(seconds, fn)
		return true
	end
	return false
end

function New.Since(path)
	local index = New.index
	if not index then
		index = {}
		for _, section in ipairs(Data()) do
			if type(section.rows) == "table" then
				for _, each in ipairs(section.rows) do
					if IsText(each) and index[each] == nil then
						index[each] = section.version
					end
				end
			end
		end
		New.index = index
	end
	return IsText(path) and index[path] or nil
end

function New.From()
	local db = Account()
	local from = db and db.newFrom
	local now = Now()
	if IsVersion(from) and now and Newer(now, from) then
		return from
	end
	return nil
end

local function Between(path, from, upto)
	local since = New.Since(path)
	return since ~= nil and Newer(since, from) and not (upto and Newer(since, upto)) and ns.Def(path) ~= nil and ns.RowShown(path) == true
end

local function Rows(from, upto)
	local list, set = {}, {}
	for _, page in ipairs(type(ns.PAGES) == "table" and ns.PAGES or {}) do
		for _, item in ipairs(page) do
			local path = type(item) == "table" and item.key and item.path
			if IsText(path) and not set[path] and Between(path, from, upto) then
				set[path] = true
				list[#list + 1] = path
			end
		end
	end
	return list, set
end

function New.InBatch(path)
	local from = New.From()
	return from ~= nil and Between(path, from, Now())
end

function New.Batch()
	local from, now = New.From(), Now()
	if not from then
		return {}, {}
	end
	local key = from .. "/" .. tostring(now)
	local cached = New.batch
	if not cached or cached.key ~= key then
		local list, set = Rows(from, now)
		cached = { key = key, list = list, set = set }
		New.batch = cached
	end
	return cached.list, cached.set
end

function New.On()
	return Look.Get("newMarks") ~= "off"
end

function New.Fresh(item)
	if type(item) ~= "table" or not IsText(item.path) or item.read then
		return false
	end
	if not New.On() then
		return false
	end
	local _, set = New.Batch()
	if not set[item.path] then
		return false
	end
	local seen = SeenSet()
	if seen and seen[item.path] == true then
		return false
	end
	return not (ns.PanelTrust and ns.PanelTrust.Changed(item))
end

function New.Count()
	local count = 0
	for _, path in ipairs((New.Batch())) do
		if New.Fresh(ns.Def(path)) then
			count = count + 1
		end
	end
	return count
end

function New.Seen(path)
	if not New.From() then
		return false
	end
	local _, set = New.Batch()
	if not (IsText(path) and set[path]) then
		return false
	end
	local db = Account()
	if not db then
		return false
	end
	if type(db.newSeen) ~= "table" then
		db.newSeen = {}
	end
	if db.newSeen[path] ~= true then
		db.newSeen[path] = true
		New.stamp = New.stamp + 1
	end
	return true
end

function New.Login(db, seen, now)
	if type(db) ~= "table" or not IsVersion(seen) then
		return
	end
	local from = db.newFrom
	if IsVersion(from) then
		local marked = SeenSet(db) or {}
		local open = false
		for _, path in ipairs((Rows(from, seen))) do
			if marked[path] ~= true then
				open = true
				break
			end
		end
		if open then
			db.newFrom = Newer(from, seen) and seen or from
			if type(db.newSeen) ~= "table" then
				db.newSeen = nil
			end
			New.batch = nil
			return
		end
	end
	db.newFrom = seen
	db.newSeen = nil
	New.batch = nil
end

function New.Tag()
	local kit = ns.PanelKit
	local r, g, b = kit.Accent()
	if not (ns.Finite(r) and ns.Finite(g) and ns.Finite(b)) then
		return "  New"
	end
	local function Byte(value)
		return math.floor(math.max(0, math.min(1, value)) * 255 + 0.5)
	end
	local hex = ("%02x%02x%02x"):format(Byte(r), Byte(g), Byte(b))
	if hex ~= New.tagHex then
		New.tagHex = hex
		New.tag = "  |cff" .. hex .. "New|r"
	end
	return New.tag
end

function New.Take(words)
	local rest, spec, at = {}, nil, 1
	while at <= #words do
		local word = words[at]
		if IsText(word) and word:lower() == "#new" then
			spec = spec or {}
			local after = words[at + 1]
			if not spec.version and IsText(after) and after:find("^%d+%.%d+[%.%d]*$") then
				spec.version = after
				at = at + 1
			end
		else
			rest[#rest + 1] = word
		end
		at = at + 1
	end
	if not spec then
		return nil, rest
	end
	if spec.version then
		spec.kind = "version"
	else
		spec.from = New.From()
		spec.kind = spec.from and "batch" or "all"
	end
	return spec, rest
end

function New.Sections(spec)
	if spec.sections then
		return spec.sections
	end
	local list, now = {}, Now()
	local w = Whats()
	if spec.kind == "version" then
		local found = w and w.Find(spec.version)
		if found then
			list[1] = found
		end
	elseif spec.kind == "batch" and spec.from and w then
		for _, section in ipairs(Data()) do
			if Newer(section.version, spec.from) and not (now and Newer(section.version, now)) then
				list[#list + 1] = section
			end
		end
	else
		for _, section in ipairs(Data()) do
			if not (now and Newer(section.version, now)) then
				list[#list + 1] = section
			end
		end
	end
	spec.sections = list
	return list
end

function New.Listed(spec, path)
	if not spec.listed then
		local set = {}
		for _, section in ipairs(New.Sections(spec)) do
			for _, each in ipairs(type(section.rows) == "table" and section.rows or {}) do
				if IsText(each) and ns.Def(each) and ns.RowShown(each) then
					set[each] = true
				end
			end
		end
		spec.listed = set
	end
	return IsText(path) and spec.listed[path] == true
end

function New.UpdatedPaths(spec)
	if spec.updated then
		return spec.updated
	end
	local list, seen = {}, {}
	local w = Whats()
	if w and type(w.RowOfLine) == "function" then
		for _, section in ipairs(New.Sections(spec)) do
			for _, raw in ipairs(type(section.lines) == "table" and section.lines or {}) do
				local path = IsText(raw) and w.RowOfLine(raw) or nil
				if IsText(path) and not seen[path] and not New.Listed(spec, path) and ns.RowShown(path) then
					seen[path] = true
					list[#list + 1] = path
				end
			end
		end
	end
	spec.updated = list
	return list
end

function New.Updated(spec, model)
	local out = {}
	local home = ns.PanelHome
	for _, path in ipairs(New.UpdatedPaths(spec)) do
		local entry, item = home.RowOf(model, path)
		if entry and item then
			out[#out + 1] = { entry = entry, item = item }
		end
	end
	return out
end

function New.Counts(spec)
	local count = 0
	New.Listed(spec, "")
	for _ in pairs(spec.listed) do
		count = count + 1
	end
	return count, #New.UpdatedPaths(spec)
end

local function Range(spec)
	if spec.kind == "batch" then
		return "since " .. spec.from
	elseif spec.kind == "version" then
		return "in " .. spec.version
	end
	local sections = New.Sections(spec)
	local newest, oldest = sections[1], sections[#sections]
	if newest and oldest and newest ~= oldest then
		return ("in %s to %s"):format(oldest.version, newest.version)
	elseif newest then
		return "in " .. newest.version
	end
	return "here"
end

function New.Head(newCount, updatedCount, spec, said)
	local typed = type(said) == "table" and #said > 0 and table.concat(said, " ") or nil
	local parts = {}
	if newCount > 0 then
		parts[#parts + 1] = ("%d new"):format(newCount)
	end
	if updatedCount > 0 then
		parts[#parts + 1] = ("%d updated"):format(updatedCount)
	end
	local head
	if #parts == 0 then
		head = "No settings came " .. Range(spec)
	else
		head = ("%s %s %s"):format(table.concat(parts, " and "), newCount + updatedCount == 1 and "setting" or "settings", Range(spec))
	end
	return typed and ('%s for "%s"'):format(head, typed) or head
end

function New.Empty(spec, rest)
	if type(rest) == "table" and #rest > 0 then
		return "No setting of these versions matches."
	end
	if spec.kind == "version" and #New.Sections(spec) == 0 then
		local data = Data()
		if #data > 0 then
			return ("Flat UI here knows the settings of %s to %s."):format(data[#data].version, data[1].version)
		end
		return "Flat UI here has no notes of the settings of each version."
	end
	return ("No settings came %s."):format(Range(spec))
end

function New.Host(host)
	New.host = host
end

function New.Drawing(path)
	local index = New.drawings
	if not index then
		index = {}
		for _, step in ipairs(type(ns.SETUP_STEPS) == "table" and ns.SETUP_STEPS or {}) do
			for _, row in ipairs(type(step.rows) == "table" and step.rows or {}) do
				if IsText(row[1]) and index[row[1]] == nil then
					index[row[1]] = { drawId = row[3], sentence = row[4], tier = row[2] }
				end
			end
		end
		New.drawings = index
	end
	return IsText(path) and index[path] or nil
end

function New.DrawId(path)
	local info = New.Drawing(path)
	local id = info and info.drawId
	if IsText(id) and id ~= "behaviour" and ns.PanelPreview and ns.PanelPreview.Usable(id) then
		return id
	end
	return nil
end

local function Live(item)
	local host = New.host
	local ok, value = pcall(host and host.Read or function(each) return ns.Get(each.path) end, item)
	if ok then
		return value
	end
	return nil
end

local function Listed(list, value)
	for _, choice in ipairs(list) do
		if type(choice) == "table" and choice[1] == value then
			return true
		end
	end
	return false
end

function New.Pair(item)
	if item.kind == "bool" then
		return false, true
	end
	if item.kind ~= "choice" then
		return nil
	end
	local ok, list = pcall(ns.Choices, item)
	list = ok and type(list) == "table" and list or {}
	local a
	for _, choice in ipairs(list) do
		if type(choice) == "table" and OFF[choice[1]] then
			a = choice[1]
			break
		end
	end
	if a == nil then
		a = item.default
	end
	local live, b = Live(item), nil
	if not ns.IsSecret(live) and live ~= nil and live ~= a and Listed(list, live) then
		b = live
	else
		for _, choice in ipairs(list) do
			if type(choice) == "table" and choice[1] ~= a and not OFF[choice[1]] then
				b = choice[1]
				break
			end
		end
	end
	if a == nil or b == nil then
		return nil
	end
	return a, b
end

function New.TryValue(item)
	if item.kind == "bool" then
		return true
	end
	local live = Live(item)
	if item.kind == "choice" then
		local ok, list = pcall(ns.Choices, item)
		list = ok and type(list) == "table" and list or {}
		local off = ns.IsSecret(live) or live == nil or OFF[live] == true
		if off and IsText(item.path) and item.path:find("^combattext%.announce") and Listed(list, "self") then
			return "self"
		end
		local _, b = New.Pair(item)
		if b ~= nil then
			return b
		end
	end
	return live
end

function New.Gates(entry, item)
	local gates = {}
	local host = New.host
	if not (host and entry and type(entry.page) == "table") then
		return gates
	end
	local ok, needed = pcall(host.Needed, entry.page, item)
	for _, path in ipairs(ok and type(needed) == "table" and needed or {}) do
		if not ns.NeedMet(item, path) then
			local wanted = ns.PanelTrust.Wanted(path, item)
			local value = type(wanted) == "table" and wanted[1] or nil
			if value == nil then
				value = true
			end
			gates[path] = value
		end
	end
	local switch = entry.switchItem
	if type(switch) == "table" and IsText(switch.path) then
		local on = ns.Get(switch.path)
		if not ns.IsSecret(on) and on ~= true then
			gates[switch.path] = true
		end
	end
	return gates
end

local function EntryOf(item)
	local host = New.host
	local model = host and host.Model()
	if not (model and ns.PanelHome and IsText(item.path)) then
		return nil
	end
	return (ns.PanelHome.RowOf(model, item.path))
end

local function With(gates, path, value)
	local over = {}
	for key, each in pairs(gates) do
		over[key] = each
	end
	if path ~= nil then
		over[path] = value
	end
	return over
end

function New.TryView(item)
	local over = With(New.Gates(EntryOf(item), item), item.path, New.TryValue(item))
	return setmetatable(over, { __index = ns.LiveView })
end

local function Slash(module, verb)
	local each = type(ns.modules) == "table" and ns.modules[module]
	local call = type(each) == "table" and type(each.slash) == "table" and each.slash[verb]
	return type(call) == "function" and call or nil
end
New.Slash = Slash

local RUNS = {}

function RUNS.pet(item)
	local done, shown = ns.Viewing(New.TryView(item), ns.PetCuesSample, false)
	if not done then
		error(shown, 0)
	end
	if shown ~= true then
		return false
	end
	New.petToken = New.petToken + 1
	local mine = New.petToken
	if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
		C_Timer.After(6, function()
			if New.petToken == mine and type(ns.PetCuesUnsample) == "function" then
				ns.PetCuesUnsample()
			end
		end)
	end
	return true
end

function RUNS.announce(item)
	local done, err = ns.Viewing(New.TryView(item), Slash("combattext", "announce"), "test")
	if not done then
		error(err, 0)
	end
	return true
end

function RUNS.summon(item)
	local done, err = ns.Viewing(New.TryView(item), Slash("warlock", "warlock"), "summon test")
	if not done then
		error(err, 0)
	end
	return true
end

function RUNS.warlock()
	Slash("warlock", "warlock")("test")
	return true
end

function RUNS.combat()
	Slash("combattext", "combat")("test")
	return true
end

function RUNS.charges()
	Slash("charges", "charges")("test")
	return true
end

function RUNS.absorbs()
	Slash("absorbs", "absorbs")("test")
	return true
end

function RUNS.pulse()
	Slash("pulse", "pulse")("test")
	return true
end

function RUNS.flourish()
	return ns.KillFlourishSample() == true
end

function RUNS.selfsparkle()
	return ns.SelfSparkleSample() == true
end

function RUNS.icons()
	local run = Slash("defensives", "test") or ns.TestIconsSlash
	run("icons")
	return true
end

function RUNS.proc()
	ns.ProcPreview()
	return type(ns.ProcPreviewing) == "function" and ns.ProcPreviewing() == true
end

function RUNS.test()
	return ns.TestMode.On("panel") == true
end

local MISSED = {
	pet = function()
		return "No pet warning to show: the warnings are off, or this character has no pet."
	end,
	proc = function()
		if type(ns.TestMode) == "table" and ns.TestMode.IsOn() then
			return "The proc sample shows with test mode off. Turn it off at the top of the window."
		end
		return "No proc sample to show: Trackers is off or has no proc alert."
	end,
	test = function()
		return "Test mode did not come on. Chat says why."
	end,
	flourish = function()
		return "No sample to show: the flourish is off."
	end,
	selfsparkle = function()
		return "No sample to show in a fight or with the camera in first person."
	end,
}

local READY = {
	pet = function() return type(ns.PetCuesSample) == "function" end,
	announce = function() return Slash("combattext", "announce") ~= nil end,
	combat = function() return Slash("combattext", "combat") ~= nil end,
	summon = function() return Slash("warlock", "warlock") ~= nil end,
	warlock = function() return Slash("warlock", "warlock") ~= nil end,
	charges = function() return Slash("charges", "charges") ~= nil end,
	absorbs = function() return Slash("absorbs", "absorbs") ~= nil end,
	pulse = function() return Slash("pulse", "pulse") ~= nil end,
	flourish = function() return type(ns.KillFlourishSample) == "function" end,
	selfsparkle = function() return type(ns.SelfSparkleSample) == "function" end,
	icons = function()
		return Slash("defensives", "test") ~= nil or type(ns.TestIconsSlash) == "function"
			and (type(ns.OwnBuffsTest) == "function" or type(ns.PartyTest) == "function" or type(ns.EnemyTest) == "function")
	end,
	proc = function() return type(ns.ProcPreview) == "function" end,
	test = function() return type(ns.TestMode) == "table" and type(ns.TestMode.On) == "function" end,
}

New.SHOW = {
	{ prefix = "combattext.pet", label = "Show me", run = "pet", seconds = 6 },
	{ prefix = "combattext.announce", label = "Show me", run = "announce", seconds = 0 },
	{ prefix = "combattext.", label = "Show me", run = "combat", seconds = 6, behaviour = true },
	{ prefix = "charges.", label = "Show me", run = "charges", seconds = 8 },
	{ prefix = "warlock.summon", label = "Show me", run = "summon", seconds = 0 },
	{ prefix = "warlock.", label = "Show me", run = "warlock", seconds = 8 },
	{ prefix = "absorbs.", label = "Show me", run = "absorbs", seconds = 8 },
	{ prefix = "pulse.", label = "Show me", run = "pulse", seconds = 4 },
	{ prefix = "killflourish.", label = "Show me", run = "flourish", seconds = 4 },
	{ prefix = "general.selfSparkle", label = "Show me", run = "selfsparkle", seconds = 4 },
	{ prefix = "defensives.", label = "Show me", run = "icons", seconds = 8 },
	{ prefix = "ownbuffs.", label = "Show me", run = "icons", seconds = 8 },
	{ prefix = "partycd.", label = "Show me", run = "icons", seconds = 8 },
	{ prefix = "enemycd.", label = "Show me", run = "icons", seconds = 8 },
	{ prefix = "trackers.art", label = "Show me", run = "proc", seconds = 4 },
	{ prefix = "trackers.glow", label = "Show me", run = "proc", seconds = 4 },
	{ prefix = "trackers.proc", label = "Show me", run = "proc", seconds = 4 },
	{ prefix = "unitframes.totemBar", label = "Test mode", run = "test", seconds = 6 },
	{ prefix = "hud.xp", label = "Test mode", run = "test", seconds = 6 },
	{ prefix = "bossalerts.", label = "Test mode", run = "test", seconds = 6 },
}

function New.ShowOf(item)
	local path = type(item) == "table" and item.path
	if not IsText(path) or path:find("[Ss]ound$") then
		return nil
	end
	local best
	for _, each in ipairs(New.SHOW) do
		if path:sub(1, #each.prefix) == each.prefix and (not best or #each.prefix > #best.prefix) then
			if not each.behaviour or New.DrawId(path) == nil then
				best = each
			end
		end
	end
	if best and READY[best.run] and READY[best.run]() then
		return best
	end
	return nil
end

function New.Peek(seconds)
	local host = New.host
	local window = host and host.window
	if not (window and ns.Finite(seconds) and seconds > 0) then
		return false
	end
	local catcher = New.catcher
	if not catcher then
		catcher = CreateFrame("Frame", nil, window)
		ns.Own[catcher] = true
		catcher:SetAllPoints(window)
		catcher:EnableMouse(true)
		catcher:SetScript("OnMouseDown", function()
			New.Unpeek()
		end)
		catcher:SetScript("OnEvent", function()
			New.Unpeek()
		end)
		catcher:SetScript("OnHide", function(self)
			New.peekToken = (New.peekToken or 0) + 1
			pcall(self.UnregisterEvent, self, "PLAYER_REGEN_DISABLED")
			window:SetAlpha(1)
			if not self.ending and self:IsShown() then
				self.ending = true
				self:Hide()
				self.ending = nil
			end
		end)
		catcher:Hide()
		New.catcher = catcher
	end
	catcher:SetFrameLevel(window:GetFrameLevel() + PEEK_LEVEL)
	pcall(catcher.RegisterEvent, catcher, "PLAYER_REGEN_DISABLED")
	catcher:Show()
	New.peekToken = (New.peekToken or 0) + 1
	local mine = New.peekToken
	for step = 1, FADE_STEPS do
		local share = step / FADE_STEPS
		if not Later(FADE * share, function()
			if New.peekToken == mine and catcher:IsShown() then
				window:SetAlpha(1 - (1 - LOW) * share)
			end
		end) then
			window:SetAlpha(LOW)
		end
	end
	Later(seconds, function()
		if New.peekToken == mine then
			New.Unpeek()
		end
	end)
	return true
end

function New.Unpeek()
	local catcher = New.catcher
	if catcher and catcher:IsShown() then
		catcher:Hide()
	end
	local host = New.host
	if host and host.window then
		host.window:SetAlpha(1)
	end
end

function New.Peeking()
	return New.catcher ~= nil and New.catcher:IsShown() == true
end

local SAID = {
	announce = "Sample lines are in your chat window, shown only to you.",
	summon = "Sample lines are in your chat window, shown only to you.",
	test = "Test mode is on. Turn it off at the top of the window.",
}

function New.Run(spec, item)
	if InCombatLockdown() then
		Say("Samples show out of combat.")
		return false
	end
	local run = RUNS[spec.run]
	if not run then
		return false
	end
	local ok, shown = pcall(run, item)
	if not ok then
		geterrorhandler()(shown)
		return false
	end
	if shown ~= true then
		local missed = MISSED[spec.run]
		Say(missed and missed() or "No sample to show.")
		return false
	end
	if spec.run ~= "announce" and spec.seconds > 0 then
		New.Peek(spec.seconds)
	end
	Say(SAID[spec.run] or ("A sample for %d seconds. Click the window to bring it back."):format(spec.seconds))
	return true
end

function New.Decorate(row, spec)
	local item = row.item
	local show = spec and item and New.ShowOf(item) or nil
	row.newSpec = show
	if not show then
		if row.newShow then
			row.newShow:Hide()
		end
		return
	end
	if not row.newShow then
		local kit = ns.PanelKit
		local button, label = kit.Button(row.frame, show.label, kit.SMALL, function()
			local each = row.newSpec
			if not each then
				return
			end
			if InCombatLockdown() then
				Say("Samples show out of combat.")
				return
			end
			New.Run(each, row.item)
		end)
		button:SetPoint("RIGHT", row.jump or row.frame, row.jump and "LEFT" or "RIGHT", -8, 0)
		row.newShow, row.newLabel = button, label
		row.Hover(button)
		function row.newUpdate()
			row.newShow:SetShown(row.newSpec ~= nil and not row.over)
			local each = row.newSpec
			if not (each and row.newShow:IsShown()) then
				return
			end
			local fight = InCombatLockdown()
			row.newLabel:SetText(fight and "After the fight" or each.label)
			row.newShow:SetAlpha(fight and 0.4 or 1)
		end
	end
	row.newShow:SetShown(not row.over)
	row.newUpdate()
end

function New.HomeLink(parent, anchor)
	local kit = ns.PanelKit
	local link = kit.Frame(parent)
	link:SetSize(200, 20)
	link:SetPoint("LEFT", anchor, "RIGHT", 8, 0)
	local text = kit.Dim(kit.Label(link, "GameFontHighlight", "LEFT", 200))
	text:SetPoint("LEFT", link, "LEFT", 0, 0)
	kit.Clickable(link, function()
		ns.OpenPanelSearch("#new")
	end)
	link:SetScript("OnEnter", function()
		kit.Tint(text, "accent")
		kit.Tip(("The settings that came since %s, as #new lists them."):format(New.From() or "your last update"))
	end)
	link:SetScript("OnLeave", function()
		kit.Dim(text)
		kit.Tip("")
	end)
	link:Hide()
	New.homeLink = link
	return function()
		local count = New.On() and New.Count() or 0
		text:SetText(count == 1 and "1 new setting" or ("%d new settings"):format(count))
		link:SetShown(count > 0)
	end
end

local function Box(parent, x, tone)
	local kit = ns.PanelKit
	local box = kit.Frame(parent)
	box:SetSize(BOX_W, BOX_H)
	box:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -GAP)
	box:SetClipsChildren(true)
	local back = kit.Fill(box, "BACKGROUND")
	back:SetAllPoints(box)
	kit.Painted(function()
		kit.Solid(back, "stage")
	end)
	local over = kit.Frame(box)
	over:SetAllPoints(box)
	over:SetFrameLevel(box:GetFrameLevel() + 900)
	box.caption = kit.Tint(kit.Label(over, "GameFontHighlightSmall", "LEFT", BOX_W - 16), tone)
	box.caption:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 8, 6)
	box:Hide()
	return box
end

function New.BandBuild()
	local host = New.host
	local kit = ns.PanelKit
	local band = { opened = false }
	local frame = kit.Frame(host.right)
	frame:Hide()
	band.frame = frame
	local bar = kit.Frame(frame)
	bar:SetHeight(BAR)
	bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	band.bar = bar
	band.barText = kit.Dim(kit.Label(bar, "GameFontHighlightSmall", "LEFT"))
	band.barText:SetPoint("LEFT", bar, "LEFT", kit.PAD, 0)
	kit.Clickable(bar, function()
		band.opened = not band.opened
		if host.Research then
			host.Research()
		end
	end)
	local inner = kit.Frame(frame)
	inner:SetHeight(BAND)
	band.inner = inner
	band.a = Box(inner, LEFT_X, "text-dim")
	band.b = Box(inner, RIGHT_X, "accent")
	local panel = kit.Frame(inner)
	panel:SetHeight(BOX_H)
	local back = kit.Fill(panel, "BACKGROUND")
	back:SetAllPoints(panel)
	kit.Painted(function()
		kit.Solid(back, "card")
	end)
	panel.title = kit.Label(panel, "GameFontNormal", "LEFT", ACROSS - 24)
	panel.title:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -12)
	panel.body = kit.Dim(kit.Label(panel, "GameFontHighlightSmall", "LEFT", ACROSS - 24, true))
	panel.body:SetPoint("TOPLEFT", panel.title, "BOTTOMLEFT", 0, -8)
	pcall(panel.body.SetMaxLines, panel.body, 6)
	panel.foot = kit.Dim(kit.Label(panel, "GameFontHighlightSmall", "LEFT", ACROSS - 24, true))
	panel.foot:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 12, 8)
	pcall(panel.foot.SetMaxLines, panel.foot, 2)
	band.panel = panel
	frame:SetScript("OnHide", function()
		New.pending = nil
	end)
	New.band = band
	return band
end

function New.BandSet(top)
	local band = New.band
	local mode = Look.Get("preview")
	if not top or mode == "off" or not New.host then
		New.active = false
		New.pending = nil
		if band then
			band.frame:Hide()
		end
		return 0
	end
	band = band or New.BandBuild()
	New.active = true
	local collapsed = mode == "collapsed"
	local open = not collapsed or band.opened
	local head = collapsed and BAR or 0
	local frame, host = band.frame, New.host
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", host.right, "TOPLEFT", 0, -top)
	frame:SetPoint("TOPRIGHT", host.right, "TOPRIGHT", 0, -top)
	frame:SetHeight(head + (open and BAND or 0))
	band.bar:SetShown(collapsed)
	band.barText:SetText(open and "Hide pictures" or "Show pictures")
	band.inner:ClearAllPoints()
	band.inner:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -head)
	band.inner:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -head)
	band.inner:SetShown(open)
	band.open = open
	band.drawn = nil
	frame:Show()
	if open then
		New.BandUpdate()
	end
	return head + (open and BAND or 0)
end

function New.Shown()
	local band = New.band
	return New.active == true and band ~= nil and band.open == true and band.frame:IsShown() == true
end

function New.Select(item)
	New.selected = type(item) == "table" and item or nil
	New.pending = nil
	New.BandUpdate()
end

local function Clock()
	local now = type(GetTime) == "function" and GetTime() or nil
	return ns.Finite(now) and now or nil
end

function New.Hover(item)
	New.hoverToken = (New.hoverToken or 0) + 1
	if not New.Shown() or type(item) ~= "table" or item == New.selected then
		New.pending = nil
		return
	end
	local mine = New.hoverToken
	New.pending, New.pendingAt = item, Clock()
	local function Rest()
		if New.hoverToken ~= mine or New.pending ~= item or not New.Shown() then
			return
		end
		local now = Clock()
		if now and New.pendingAt and now - New.pendingAt < HOLD - 0.001 then
			Later(HOLD - (now - New.pendingAt), Rest)
			return
		end
		New.Select(item)
	end
	if not Later(HOLD, Rest) then
		New.Select(item)
	end
end

function New.BandUpdate()
	if not New.Shown() then
		return
	end
	local item = New.selected
	local key = tostring(item) .. "|" .. tostring(ns.settingsStamp) .. "|" .. tostring(Look.Key())
	if key == New.band.drawn then
		return
	end
	New.band.drawn = key
	local ok, err = pcall(New.BandPaint, item)
	if not ok then
		geterrorhandler()(err)
	end
end

function New.BandText(title, body, foot, across)
	local band = New.band
	local panel = band.panel
	local x = across and LEFT_X or RIGHT_X
	local width = across and ACROSS or BOX_W
	panel:ClearAllPoints()
	panel:SetPoint("TOPLEFT", band.inner, "TOPLEFT", x, -GAP)
	panel:SetWidth(width)
	panel.title:SetWidth(width - 24)
	panel.body:SetWidth(width - 24)
	panel.foot:SetWidth(width - 24)
	panel.title:SetText(title or "")
	panel.body:SetText(body or "")
	panel.foot:SetText(foot or "")
	panel:Show()
	if across then
		band.a:Hide()
	end
	band.b:Hide()
	band.mode = across and "text" or "one"
end

local function Visible(region)
	if type(region) ~= "table" or type(region.SetPoint) ~= "function" then
		return false
	end
	local okShown, shown = pcall(region.IsVisible or region.IsShown, region)
	local okW, w = pcall(region.GetWidth, region)
	local okH, h = pcall(region.GetHeight, region)
	return okShown and shown == true and okW and okH and ns.Finite(w) and ns.Finite(h) and w > 0 and h > 0
end

local function Paint(which, id, path)
	local D = ns.SetupDraw
	local band = New.band
	local box = band[which]
	box:Show()
	local key = which == "a" and "ctxA" or "ctxB"
	if not band[key] then
		local over = which == "a" and "overA" or "overB"
		local view = setmetatable({}, { __index = function(_, k)
			local values = New[over]
			if values and values[k] ~= nil then
				return values[k]
			end
			return ns.LiveView[k]
		end })
		band[key] = D.Context(box, view)
	end
	local ctx = band[key]
	if not D.PaintIn(ctx, id, BOX_W, BOX_H, 1) then
		box:Hide()
		return false, false
	end
	local ok, shown = pcall(D.In, ctx, function()
		local parts = D.current and D.current.parts or {}
		local region = ns.PanelPreview.Part(parts, path)
		D.MarkRegion(region)
		return Visible(region)
	end)
	return true, ok and shown == true
end

local function Words(item, info)
	local sentence = info and info.sentence
	if IsText(sentence) and sentence ~= "" then
		return sentence
	end
	return IsText(item.tip) and item.tip or ""
end

local function Foot(item)
	local show = New.ShowOf(item)
	if not show then
		return nil
	elseif show.run == "test" then
		return "Test mode shows it."
	elseif show.run == "announce" then
		return "Show me prints its sample lines in your chat window, shown only to you, out of combat."
	elseif show.run == "pet" then
		return ("Show me plays it on your screen for %d seconds, out of combat."):format(show.seconds)
	end
	return ("Show me plays it on your screen for %d seconds, out of combat, as you have it set now."):format(show.seconds)
end

local function Need(entry, item)
	local host = New.host
	if not (host and entry) then
		return nil
	end
	local ok, needed = pcall(host.Needed, entry.page, item)
	for _, path in ipairs(ok and type(needed) == "table" and needed or {}) do
		if not ns.NeedMet(item, path) then
			return ns.PanelTrust.Reason(path, item)
		end
	end
	return nil
end

local function Caption(item, value, live)
	local text = ("%s: %s"):format(item.label or "", ns.PanelTrust.ValueText(item, value))
	if not ns.IsSecret(live) and live == value then
		text = text .. " (now)"
	end
	return text
end

function New.BandPaint(item)
	local band = New.band
	band.a:Hide()
	band.b:Hide()
	if not item then
		New.BandText(nil, POINT, nil, true)
		return
	end
	local info = New.Drawing(item.path)
	local id = New.DrawId(item.path)
	local label = item.label or ""
	local entry = EntryOf(item)
	local function Text(foot)
		local need = Need(entry, item)
		local body = Words(item, info)
		if need then
			body = body .. "\n" .. need
		end
		New.BandText(label, body, foot or Foot(item), true)
	end
	if not id then
		return Text()
	end
	local gates = New.Gates(entry, item)
	local a, b = New.Pair(item)
	local live = Live(item)
	if a ~= nil then
		New.overA, New.overB = With(gates, item.path, a), With(gates, item.path, b)
		local paintedA, shownA = Paint("a", id, item.path)
		local paintedB, shownB = Paint("b", id, item.path)
		if not (paintedA and paintedB) then
			band.a:Hide()
			band.b:Hide()
			return Text("No picture for this setting.")
		end
		if not (shownA and shownB) then
			band.a:Hide()
			band.b:Hide()
			return Text()
		end
		band.a.caption:SetText(Caption(item, a, live))
		band.b.caption:SetText(Caption(item, b, live))
		band.panel:Hide()
		band.mode = "pair"
		return
	end
	New.overA = With(gates)
	local painted, shown = Paint("a", id, item.path)
	if not painted then
		band.a:Hide()
		return Text("No picture for this setting.")
	end
	if not shown then
		band.a:Hide()
		return Text()
	end
	band.a.caption:SetText("Now: " .. ns.PanelTrust.ValueText(item, live))
	New.BandText(label, Words(item, info), "Change it above and the picture follows.", false)
end

function New.Caption(which)
	local band = New.band
	local box = band and band[which]
	return box and box:IsShown() and box.caption:GetText() or nil
end
