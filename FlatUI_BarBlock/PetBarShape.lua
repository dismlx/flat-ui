local _, ns = ...

local KEY = "barblock"
local WRITER = "petbar"
local FRAME = "PetActionBar"
local SETTING = { Orientation = 0, NumRows = 1 }
local ORDER = { "Orientation", "NumRows" }
local LINES = {
	refused = "Pet bar shape: Edit Mode did not take it.",
	missing = "Pet bar shape: not available in this build.",
}
local TOLERANCE = 0.01

local state = { off = false, checked = false, waiting = false, on = nil }

local function Opt(name)
	return ns.Get(KEY .. "." .. name)
end

local function On()
	local shape = Opt("petBar")
	return ns.Enabled(KEY) and shape ~= nil and shape ~= "others" and not ns.HandsOff()
end

local function EnumValue(kind, name, fallback)
	local enum = type(Enum) == "table" and not ns.IsSecret(Enum) and Enum[kind]
	local value = type(enum) == "table" and not ns.IsSecret(enum) and enum[name]
	return ns.Finite(value) and value or fallback
end

local function Setting(name)
	return EnumValue("EditModeActionBarSetting", name, SETTING[name])
end

local function Wanted()
	local column = Opt("petBar") == "column"
	return {
		Orientation = column and EnumValue("ActionBarOrientation", "Vertical", 1) or EnumValue("ActionBarOrientation", "Horizontal", 0),
		NumRows = 1,
	}
end

local function Rows(layout)
	local LS, frame = ns.LayoutSpots, _G[FRAME]
	if type(LS) ~= "table" or type(LS.Entry) ~= "function" or frame == nil then
		return {}
	end
	local row = LS.Entry(layout, frame)
	if type(row) ~= "table" then
		return {}
	end
	return { { FRAME, row } }
end

local function Find(row, setting)
	if type(row.settings) ~= "table" then
		return nil, false
	end
	local hidden = false
	for _, item in ipairs(row.settings) do
		if type(item) == "table" then
			if ns.IsSecret(item.setting) then
				hidden = true
			elseif item.setting == setting then
				return item, ns.IsSecret(item.value)
			end
		end
	end
	return nil, hidden
end

local function Plain(value)
	return not ns.IsSecret(value) and type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function Same(item, value)
	return item ~= nil and Plain(item.value) and math.abs(item.value - value) <= TOLERANCE
end

local function WantedFor(layout)
	if not On() then
		return false
	end
	local want = Wanted()
	local unknown = false
	for _, pair in ipairs(Rows(layout)) do
		for _, field in ipairs(ORDER) do
			local item, hidden = Find(pair[2], Setting(field))
			if hidden then
				unknown = true
			elseif not Same(item, want[field]) then
				return true
			end
		end
	end
	if unknown then
		return nil
	end
	return false
end

local function Sign()
	local want, parts = Wanted(), {}
	for index, field in ipairs(ORDER) do
		parts[index] = tostring(want[field])
	end
	return table.concat(parts, ",")
end

local function WriteTo(layout, note)
	if state.off or not On() then
		return false
	end
	local want = Wanted()
	local changed = false
	for _, pair in ipairs(Rows(layout)) do
		local name, row = pair[1], pair[2]
		if type(row.settings) ~= "table" then
			row.settings = {}
		end
		for _, field in ipairs(ORDER) do
			local setting = Setting(field)
			local item, hidden = Find(row, setting)
			if not hidden and not Same(item, want[field]) then
				local before = item and item.value
				if item then
					item.value = want[field]
				else
					row.settings[#row.settings + 1] = { setting = setting, value = want[field] }
				end
				if type(note) == "function" then
					note(name, row, setting, before)
				end
				changed = true
			end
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

local function Sync()
	local now = On()
	state.off = false
	if now then
		Call("Rewrite", WRITER)
	else
		Call("Unwrite", WRITER, state.on == true)
	end
	state.on = now
	Call("Recheck")
end

function ns.PetBarChanged()
	ns.ClearNote(KEY, LINES.refused)
	Sync()
	ns.RefreshModule(KEY)
end

function ns.PetBarSync()
	if state.on ~= nil and On() ~= state.on then
		Sync()
	end
end

local function Check()
	if state.checked then
		return
	end
	if InCombatLockdown() then
		state.waiting = true
		return
	end
	state.waiting = false
	state.checked = true
	if not On() then
		Sync()
		return
	end
	if not (ns.LayoutSpots and type(ns.LayoutSpots.AddWriter) == "function") or _G[FRAME] == nil then
		ns.Note(KEY, LINES.missing)
		return
	end
	if Call("WriterState", WRITER) == "refused" then
		state.off = true
		ns.Note(KEY, LINES.refused)
	end
end

local function Soon(fn)
	if type(C_Timer) == "table" and type(C_Timer.After) == "function" and pcall(C_Timer.After, 0, fn) then
		return
	end
	fn()
end

if ns.LayoutSpots and type(ns.LayoutSpots.AddWriter) == "function" then
	ns.LayoutSpots.AddWriter(WRITER, { label = "Pet bar shape", Wanted = WantedFor, Write = WriteTo, Sign = Sign })
end

local boot = CreateFrame("Frame")
ns.Own[boot] = true
pcall(boot.RegisterEvent, boot, "PLAYER_ENTERING_WORLD")
pcall(boot.RegisterEvent, boot, "EDIT_MODE_LAYOUTS_UPDATED")
pcall(boot.RegisterEvent, boot, "PLAYER_REGEN_ENABLED")
boot:SetScript("OnEvent", function(_, event)
	if state.on == nil and event == "PLAYER_ENTERING_WORLD" then
		state.on = On()
	end
	if event == "EDIT_MODE_LAYOUTS_UPDATED" or (event == "PLAYER_ENTERING_WORLD" and not On()) or state.waiting then
		Soon(function()
			pcall(Check)
		end)
	end
end)
