local _, ns = ...

local KEY = "unitframes"
local PART = "Party and raid options"
local WRITER = "raidLayout"
local FRAME_NAME = "CompactRaidFrameContainer"
local LINES = {
	refused = "Raid frame layout: Edit Mode did not take it.",
	missing = "Raid frame layout: not available in this build.",
	simple = "Game's party and raid options: set to Simple at the next reload.",
	back = "Game's party and raid options: back as the game has them at the next reload.",
}

local function Plain(value, kind)
	return not ns.IsSecret(value) and type(value) == kind
end

local function EnumValue(kind, name, fallback)
	local enum = type(Enum) == "table" and not ns.IsSecret(Enum) and Enum[kind]
	local value = type(enum) == "table" and not ns.IsSecret(enum) and enum[name]
	return ns.Finite(value) and value or fallback
end

local function DispelType()
	return ("%d"):format(EnumValue("RaidDispelDisplayType", "DispellableByMe", 1))
end

local CVARS = {
	{ "showDispelDebuffs", "1" },
	{ "showPartyPets", "0" },
	{ "raidFramesDisplayClassColor", "1" },
	{ "raidFramesDisplayPowerBars", "0" },
	{ "raidFramesDisplayBuffs", "0" },
	{ "raidFramesDisplayDebuffs", "1" },
	{ "raidFramesDisplayOnlyDispellableDebuffs", "1" },
	{ "raidFramesDispelIndicatorType", DispelType },
	{ "raidFramesHealthText", "none" },
	{ "raidFramesDisplayAggroHighlight", "0" },
	{ "raidOptionDisplayPets", "0" },
	{ "raidOptionDisplayMainTankAndAssist", "0" },
}

local group = { refused = {}, notes = {}, queued = false, mode = nil, waiting = false }
local raid = { off = false, checked = false, waiting = false, mode = nil }

local function Calls()
	return type(C_CVar) == "table" and type(C_CVar.GetCVar) == "function" and type(C_CVar.SetCVar) == "function"
end

local function Read(name)
	if not Calls() then
		return nil
	end
	local ok, value = pcall(C_CVar.GetCVar, name)
	if ok and Plain(value, "string") then
		return value
	end
	return nil
end

local function Same(a, b)
	if type(a) ~= "string" or type(b) ~= "string" then
		return false
	end
	local x, y = tonumber(a), tonumber(b)
	if x and y then
		return math.abs(x - y) < 1e-6
	end
	return a == b
end

local function Want(var)
	local value = var[2]
	if type(value) == "function" then
		return value()
	end
	return value
end

local function TellSetting(name, text)
	if not (type(Settings) == "table" and type(Settings.GetSetting) == "function" and type(Settings.SetValue) == "function") then
		return false
	end
	local ok, setting = pcall(Settings.GetSetting, name)
	if not ok or setting == nil or ns.IsSecret(setting) or type(setting) ~= "table" then
		return false
	end
	local okValue, current = pcall(function()
		return setting:GetValue()
	end)
	local value = text
	if okValue and not ns.IsSecret(current) then
		if type(current) == "boolean" then
			if text ~= "0" and text ~= "1" then
				return false
			end
			value = text == "1"
		elseif type(current) == "number" then
			value = tonumber(text)
			if value == nil then
				return false
			end
		end
	end
	return pcall(Settings.SetValue, name, value, true) and Same(Read(name), text)
end

local function Write(name, text)
	if not TellSetting(name, text) then
		pcall(C_CVar.SetCVar, name, text)
	end
	return Read(name)
end

local function Records(make)
	local db = ns.Character()
	if type(db) ~= "table" then
		return nil
	end
	if type(db.groupCvars) ~= "table" then
		if not make then
			return nil
		end
		db.groupCvars = {}
	end
	return db.groupCvars
end

local function Refused(name, kept)
	if group.refused[name] then
		return
	end
	group.refused[name] = true
	local line = ("%s: the game kept %s."):format(name, kept or "its own value")
	group.notes[#group.notes + 1] = line
	ns.Note(KEY, line)
end

local function Simple()
	return ns.Enabled(KEY) and ns.Get(KEY .. ".groupGame") == "simple" and not (ns.GivenBack ~= nil and ns.GivenBack())
end

local function Record(store, name)
	local rec = store and store[name]
	if type(rec) ~= "table" or not Plain(rec.game, "string") then
		if store and rec ~= nil then
			store[name] = nil
		end
		return nil
	end
	return rec
end

local function StillRefused(rec, value)
	if not Plain(rec.refused, "string") then
		return false
	end
	if Same(rec.refused, value) then
		return true
	end
	rec.refused = nil
	return false
end

local function Apply(store, name, current, want, now)
	local rec = Record(store, name)
	if Same(current, want) then
		if rec and Same(rec.game, want) then
			store[name] = nil
		elseif rec then
			rec.wrote, rec.refused = current, nil
		end
		return store, false
	end
	if group.refused[name] then
		return store, false
	end
	if rec and StillRefused(rec, want) then
		Refused(name, current)
		return store, false
	end
	if not now then
		return store, true
	end
	if not rec then
		store = Records(true)
		if not store then
			return store, false
		end
		rec = { game = current }
		store[name] = rec
	elseif not Plain(rec.wrote, "string") or not Same(current, rec.wrote) then
		rec.game = current
	end
	local kept = Write(name, want)
	if not Plain(kept, "string") then
		Refused(name, kept)
		store[name] = nil
		return store, false
	end
	if Same(kept, want) then
		if Same(kept, rec.game) then
			store[name] = nil
		else
			rec.wrote = kept
		end
		return store, false
	end
	Refused(name, kept)
	rec.refused = want
	rec.wrote = not Same(kept, rec.game) and kept or nil
	return store, false
end

local function PutBack(store, name, current, now)
	local rec = Record(store, name)
	if not rec then
		return store, false
	end
	if Plain(rec.wrote, "string") and Same(current, rec.wrote) and not Same(current, rec.game) then
		if group.refused[name] then
			return store, false
		end
		if StillRefused(rec, rec.game) then
			Refused(name, current)
			return store, false
		end
		if not now then
			return store, true
		end
		local kept = Write(name, rec.game)
		if Same(kept, rec.game) then
			store[name] = nil
		else
			rec.refused = rec.game
			Refused(name, kept)
		end
	else
		store[name] = nil
	end
	return store, false
end

local function Waiting(simple, any)
	group.waiting = any
	ns.ClearNote(KEY, LINES.simple)
	ns.ClearNote(KEY, LINES.back)
	if any then
		ns.Note(KEY, simple and LINES.simple or LINES.back)
	end
end

local function SyncGroup(now)
	if not Calls() then
		return
	end
	if InCombatLockdown() then
		if not now and not group.queued then
			group.queued = true
			ns.OutOfCombat(function()
				group.queued = false
				SyncGroup()
			end)
		end
		return
	end
	local simple = Simple()
	group.mode = simple
	local store, any = Records(false), false
	for _, var in ipairs(CVARS) do
		local name = var[1]
		local current = Read(name)
		if current ~= nil then
			local wait
			if simple then
				store, wait = Apply(store, name, current, Want(var), now)
			else
				store, wait = PutBack(store, name, current, now)
			end
			any = any or wait
		end
	end
	if store and next(store) == nil then
		local db = ns.Character()
		if type(db) == "table" then
			db.groupCvars = nil
		end
	end
	Waiting(simple, any)
end

function ns.GroupGameNow()
	if group.waiting then
		SyncGroup(true)
	end
end

local function Held()
	if not Calls() then
		return false
	end
	for name, rec in pairs(Records(false) or {}) do
		local current = Read(name)
		if type(rec) == "table" and Plain(rec.game, "string") and Plain(rec.wrote, "string") and Same(current, rec.wrote) and not Same(current, rec.game) then
			return true
		end
	end
	return false
end

if ns.GiveBackPart then
	ns.GiveBackPart(65, "party and raid options", Held, function()
		if not Held() then
			return nil
		end
		SyncGroup()
		if group.waiting then
			return "later"
		end
		return Held() and "kept" or "back"
	end)
end

function ns.GroupGameChanged()
	for _, line in ipairs(group.notes) do
		ns.ClearNote(KEY, line)
	end
	group.refused, group.notes = {}, {}
	SyncGroup()
end

local function RaidOn()
	return ns.Enabled(KEY) and ns.Get(KEY .. ".raidLayout") == "columns"
end

local FIELDS = {
	{ "RaidGroupDisplayType", 13, function()
		return EnumValue("RaidGroupDisplayType", "CombineGroupsVertical", 2)
	end },
	{ "SortPlayersBy", 14, function()
		return EnumValue("SortPlayersBy", "Group", 1)
	end },
	{ "RowSize", 15, 10 },
	{ "FrameWidth", 10, 0 },
	{ "FrameHeight", 11, 4 },
	{ "DisplayBorder", 12, 0 },
}

local function FieldId(field)
	return EnumValue("EditModeUnitFrameSetting", field[1], field[2])
end

local function FieldValue(field)
	local value = field[3]
	if type(value) == "function" then
		return value()
	end
	return value
end

local function RaidRow(layout)
	local systems = type(layout) == "table" and layout.systems
	if type(systems) ~= "table" then
		return nil
	end
	local unitFrame = EnumValue("EditModeSystem", "UnitFrame", 3)
	local index = EnumValue("EditModeUnitFrameSystemIndices", "Raid", 5)
	for _, row in ipairs(systems) do
		if type(row) == "table" and ns.Finite(row.system) and ns.Finite(row.systemIndex) and row.system == unitFrame and row.systemIndex == index
			and type(row.settings) == "table" then
			return row
		end
	end
	return nil
end

local function Find(row, setting)
	local hidden = false
	for _, item in ipairs(row.settings) do
		if type(item) == "table" then
			if ns.IsSecret(item.setting) then
				hidden = true
			elseif ns.Finite(item.setting) and item.setting == setting then
				if ns.IsSecret(item.value) then
					return nil, true
				end
				return item, false
			end
		end
	end
	return nil, hidden
end

local function Differs(item, want)
	return not item or not ns.Finite(item.value) or item.value ~= want
end

local function WantedFor(layout)
	if not RaidOn() then
		return nil
	end
	local row = RaidRow(layout)
	if not row then
		return false
	end
	local unknown = false
	for _, field in ipairs(FIELDS) do
		local item, hidden = Find(row, FieldId(field))
		if hidden then
			unknown = true
		elseif Differs(item, FieldValue(field)) then
			return true
		end
	end
	if unknown then
		return nil
	end
	return false
end

local function Sign()
	local parts = {}
	for index, field in ipairs(FIELDS) do
		parts[index] = tostring(FieldId(field)) .. "=" .. tostring(FieldValue(field))
	end
	return table.concat(parts, ",")
end

local function WriteTo(layout, note)
	if raid.off or not RaidOn() then
		return false
	end
	local LS = ns.LayoutSpots
	local row = RaidRow(layout)
	if not row or type(LS) ~= "table" or type(LS.SetField) ~= "function" then
		return false
	end
	local changed = false
	for _, field in ipairs(FIELDS) do
		local id, want = FieldId(field), FieldValue(field)
		local item, hidden = Find(row, id)
		if not hidden and Differs(item, want) then
			local before = item and ns.Finite(item.value) and item.value or nil
			LS.SetField(row, id, want)
			if type(note) == "function" then
				note(FRAME_NAME, row, id, before)
			end
			changed = true
		end
	end
	return changed
end

local function Call(name, ...)
	local LS = ns.LayoutSpots
	if type(LS) == "table" and type(LS[name]) == "function" then
		return LS[name](...)
	end
end

local function SyncRaid(forget)
	local on = RaidOn()
	local was = raid.mode
	raid.mode = on
	if not on then
		Call("Unwrite", WRITER, forget == true or was == true)
	end
	Call("Recheck")
end

function ns.RaidLayoutChanged()
	raid.off = false
	ns.ClearNote(KEY, LINES.refused)
	SyncRaid(true)
end

local function Check()
	if raid.checked then
		return
	end
	if InCombatLockdown() then
		raid.waiting = true
		return
	end
	raid.waiting = false
	raid.checked = true
	if not RaidOn() then
		SyncRaid()
		return
	end
	if not (ns.LayoutSpots and type(ns.LayoutSpots.AddWriter) == "function") then
		ns.Note(KEY, LINES.missing)
		return
	end
	if Call("WriterState", WRITER) == "refused" then
		raid.off = true
		ns.Note(KEY, LINES.refused)
	end
end

local function OnRefresh()
	if Simple() ~= group.mode then
		SyncGroup()
	end
	if RaidOn() ~= raid.mode then
		SyncRaid()
	end
end

local function Soon(fn)
	if C_Timer and C_Timer.After then
		C_Timer.After(0, fn)
	else
		fn()
	end
end

if ns.LayoutSpots and type(ns.LayoutSpots.AddWriter) == "function" then
	ns.LayoutSpots.AddWriter(WRITER, { label = "Raid frame layout", Wanted = WantedFor, Write = WriteTo, Sign = Sign })
end

local X = ns.UnitFrameExtra
if type(X) == "table" and type(X.after) == "table" and type(X.after.refresh) == "table" then
	table.insert(X.after.refresh, { part = PART, fn = OnRefresh })
end

local boot = CreateFrame("Frame")
pcall(boot.RegisterEvent, boot, "PLAYER_ENTERING_WORLD")
pcall(boot.RegisterEvent, boot, "EDIT_MODE_LAYOUTS_UPDATED")
pcall(boot.RegisterEvent, boot, "PLAYER_REGEN_ENABLED")
boot:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_ENTERING_WORLD" then
		Soon(function()
			pcall(SyncGroup)
		end)
	end
	if event == "EDIT_MODE_LAYOUTS_UPDATED" or (event == "PLAYER_ENTERING_WORLD" and not RaidOn()) then
		Soon(function()
			pcall(Check)
		end)
	elseif raid.waiting then
		Soon(function()
			pcall(Check)
		end)
	end
end)
