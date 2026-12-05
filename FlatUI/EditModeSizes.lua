local _, ns = ...

local KEY = "movers"
local TOLERANCE = 0.01
local SIZES = {
	{
		id = "trackerHeight", label = "Quest tracker height", frame = "ObjectiveTrackerFrame", own = "trackerOwn", enum = "EditModeObjectiveTrackerSetting",
		fields = { { name = "Height", fallback = 0, option = "trackerHeight", default = 800, min = 400, max = 1000, step = 10 } },
	},
	{
		id = "meterSize", label = "Damage meter size", frame = "DamageMeter", own = "meterOwn", enum = "EditModeDamageMeterSetting",
		fields = {
			{ name = "FrameWidth", fallback = 3, option = "meterWidth", default = 400, min = 200, max = 600, step = 1 },
			{ name = "FrameHeight", fallback = 4, option = "meterHeight", default = 140, min = 120, max = 400, step = 1 },
		},
	},
}

local state = {}
for _, size in ipairs(SIZES) do
	size.missing = size.label .. ": not available in this build."
	state[size.id] = { off = false, checked = false, waiting = false, on = nil }
end

local function Opt(name)
	return ns.Get(KEY .. "." .. name)
end

local function On(size)
	return ns.Enabled(KEY) and Opt(size.own) == true
end

local function EnumValue(kind, name, fallback)
	local enum = type(Enum) == "table" and not ns.IsSecret(Enum) and Enum[kind]
	local value = type(enum) == "table" and not ns.IsSecret(enum) and enum[name]
	return ns.Finite(value) and value or fallback
end

local function Setting(size, field)
	return EnumValue(size.enum, field.name, field.fallback)
end

local function Stored(field)
	local value = tonumber(Opt(field.option))
	if not ns.Finite(value) then
		value = field.default
	end
	local top = math.floor((field.max - field.min) / field.step + 0.5)
	return math.max(0, math.min(top, math.floor((value - field.min) / field.step + 0.5)))
end

local function Rows(size, layout)
	local LS, frame = ns.LayoutSpots, _G[size.frame]
	if type(LS) ~= "table" or type(LS.Entry) ~= "function" or frame == nil then
		return {}
	end
	local row = LS.Entry(layout, frame)
	if type(row) ~= "table" then
		return {}
	end
	return { { size.frame, row } }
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

local function WantedFor(size, layout)
	if not On(size) then
		return false
	end
	local unknown = false
	for _, pair in ipairs(Rows(size, layout)) do
		for _, field in ipairs(size.fields) do
			local item, hidden = Find(pair[2], Setting(size, field))
			if hidden then
				unknown = true
			elseif not Same(item, Stored(field)) then
				return true
			end
		end
	end
	if unknown then
		return nil
	end
	return false
end

local function Sign(size)
	local parts = {}
	for index, field in ipairs(size.fields) do
		parts[index] = tostring(Stored(field))
	end
	return table.concat(parts, ",")
end

local function WriteTo(size, layout, note)
	if state[size.id].off or not On(size) then
		return false
	end
	local changed = false
	for _, pair in ipairs(Rows(size, layout)) do
		local name, row = pair[1], pair[2]
		if type(row.settings) ~= "table" then
			row.settings = {}
		end
		for _, field in ipairs(size.fields) do
			local setting, want = Setting(size, field), Stored(field)
			local item, hidden = Find(row, setting)
			if not hidden and not Same(item, want) then
				local before = item and item.value
				if item then
					item.value = want
				else
					row.settings[#row.settings + 1] = { setting = setting, value = want }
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

local function Sync(size)
	local mine, now = state[size.id], On(size)
	mine.off = false
	if now then
		Call("Rewrite", size.id)
	else
		Call("Unwrite", size.id, mine.on == true)
	end
	mine.on = now
	Call("Recheck")
end

function ns.EditModeSizesChanged()
	for _, size in ipairs(SIZES) do
		Sync(size)
	end
end

function ns.EditModeSizesSync()
	for _, size in ipairs(SIZES) do
		local mine = state[size.id]
		if mine.on ~= nil and On(size) ~= mine.on then
			Sync(size)
		end
	end
end

local function Check(size)
	local mine = state[size.id]
	if mine.checked then
		return
	end
	if InCombatLockdown() then
		mine.waiting = true
		return
	end
	mine.waiting = false
	mine.checked = true
	if not On(size) then
		Sync(size)
		return
	end
	if not (ns.LayoutSpots and type(ns.LayoutSpots.AddWriter) == "function") or _G[size.frame] == nil then
		ns.Note(KEY, size.missing)
		return
	end
	if Call("WriterState", size.id) == "refused" then
		mine.off = true
	end
end

local function Soon(fn)
	if type(C_Timer) == "table" and type(C_Timer.After) == "function" and pcall(C_Timer.After, 0, fn) then
		return
	end
	fn()
end

if ns.LayoutSpots and type(ns.LayoutSpots.AddWriter) == "function" then
	for _, size in ipairs(SIZES) do
		ns.LayoutSpots.AddWriter(size.id, {
			label = size.label,
			Wanted = function(layout)
				return WantedFor(size, layout)
			end,
			Write = function(layout, note)
				return WriteTo(size, layout, note)
			end,
			Sign = function()
				return Sign(size)
			end,
		})
	end
end

local boot = CreateFrame("Frame")
ns.Own[boot] = true
pcall(boot.RegisterEvent, boot, "PLAYER_ENTERING_WORLD")
pcall(boot.RegisterEvent, boot, "EDIT_MODE_LAYOUTS_UPDATED")
pcall(boot.RegisterEvent, boot, "PLAYER_REGEN_ENABLED")
boot:SetScript("OnEvent", function(_, event)
	for _, size in ipairs(SIZES) do
		local mine = state[size.id]
		if mine.on == nil and event == "PLAYER_ENTERING_WORLD" then
			mine.on = On(size)
		end
		if event == "EDIT_MODE_LAYOUTS_UPDATED" or (event == "PLAYER_ENTERING_WORLD" and not On(size)) or mine.waiting then
			Soon(function()
				pcall(Check, size)
			end)
		end
	end
end)
