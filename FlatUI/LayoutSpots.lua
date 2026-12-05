local _, ns = ...

local LS = {}
ns.LayoutSpots = LS

local TOLERANCE = 0.1
local MODE_FOR = 0.5
local NEAR = 2
local KEEP = 4

local queue, queued, waiting = {}, false, false
local pending, refused, kept = {}, {}, {}
local mode = { at = nil, value = nil, name = nil }
local preset = nil
local FLAT = "Flat UI"
local flat = { want = false, state = nil, checked = false, recheck = false, presetName = nil, existing = false, refusedMode = nil, seen = {}, setting = nil, bars = {} }
local wr = { list = {}, pending = {}, refused = {}, kept = {}, unwrite = {} }

local function Soon(fn)
	if C_Timer and C_Timer.After then
		C_Timer.After(0, fn)
	else
		fn()
	end
end

local function Plain(value)
	return not ns.IsSecret(value)
end

local function Copy(anchor)
	if type(anchor) ~= "table" then
		return nil
	end
	local copy = {}
	for key, value in pairs(anchor) do
		copy[key] = value
	end
	return copy
end

function LS.Kind(info, frame, passes)
	if type(info) ~= "table" or not info.system or type(frame) ~= "table" then
		return nil
	end
	if passes == nil then
		passes = info.stack == true
	end
	if passes then
		return "layout"
	end
	local ok, system = pcall(function()
		return frame.system
	end)
	local enum = Enum and Enum.EditModeSystem
	if ok and Plain(system) and enum and enum.ActionBar ~= nil and system == enum.ActionBar then
		return "layout"
	end
	return nil
end

local function Load()
	if not (C_EditMode and type(C_EditMode.GetLayouts) == "function" and type(C_EditMode.SaveLayouts) == "function") then
		return nil
	end
	local manager = EditModePresetLayoutManager
	if type(manager) ~= "table" or type(manager.GetCopyOfPresetLayouts) ~= "function" then
		return nil
	end
	local okInfo, info = pcall(C_EditMode.GetLayouts)
	local okPresets, presets = pcall(manager.GetCopyOfPresetLayouts, manager)
	if not (okInfo and okPresets) or type(info) ~= "table" or type(info.layouts) ~= "table" or type(presets) ~= "table" or #presets == 0 then
		return nil
	end
	local count = #presets
	for index, layout in ipairs(info.layouts) do
		presets[count + index] = layout
	end
	info.layouts = presets
	if type(info.activeLayout) ~= "number" or type(info.layouts[info.activeLayout]) ~= "table" then
		return nil
	end
	return info, count, info.layouts[info.activeLayout]
end

local function Name(layout)
	return type(layout.layoutName) == "string" and layout.layoutName or "?"
end

local function Key(layout)
	return tostring(layout.layoutType) .. ":" .. Name(layout)
end

local function IsPreset(layout, index, count)
	local presetType = Enum and Enum.EditModeLayoutType and Enum.EditModeLayoutType.Preset
	return index <= count or (presetType ~= nil and layout.layoutType == presetType)
end

local function Foreign(layout, index, count)
	return IsPreset(layout, index, count) or not (Name(layout) == FLAT and LS.IsCharacter(layout))
end

function LS.Resolve()
	if InCombatLockdown() then
		return nil, "combat"
	end
	if ns.EditModeOpen() then
		return nil, "editmode"
	end
	local info, count, entry = Load()
	if not info then
		return nil, "unavailable"
	end
	if IsPreset(entry, info.activeLayout, count) then
		return nil, "preset", entry
	end
	return info, entry
end

function LS.Mode()
	if next(pending) ~= nil then
		return "pending"
	end
	local now = type(GetTime) == "function" and GetTime() or 0
	if mode.value and mode.at and now - mode.at < MODE_FOR then
		return mode.value, mode.name
	end
	local info, count, entry = Load()
	if not info then
		mode.value, mode.name = "unavailable", nil
	elseif Foreign(entry, info.activeLayout, count) then
		mode.value, mode.name = "preset", Name(entry)
	else
		mode.value, mode.name = "layout", Name(entry)
	end
	mode.at = now
	return mode.value, mode.name
end

function LS.Invalidate()
	mode.value = nil
end

function LS.Entry(layout, frame)
	local ok, system, index = pcall(function()
		return frame.system, frame.systemIndex
	end)
	if not ok or not Plain(system) or not Plain(index) or type(layout) ~= "table" or type(layout.systems) ~= "table" then
		return nil
	end
	for _, row in ipairs(layout.systems) do
		if type(row) == "table" and row.system == system and row.systemIndex == index then
			return row
		end
	end
	return nil
end

function LS.Agrees(row, spot)
	local anchor = type(row) == "table" and row.anchorInfo
	if type(anchor) ~= "table" or row.anchorInfo2 ~= nil or row.isInDefaultPosition ~= false or type(spot) ~= "table" then
		return false
	end
	return anchor.point == spot.point and anchor.relativeTo == "UIParent" and anchor.relativePoint == (spot.relativePoint or spot.point)
		and type(anchor.offsetX) == "number" and type(anchor.offsetY) == "number"
		and math.abs(anchor.offsetX - spot.x) <= TOLERANCE and math.abs(anchor.offsetY - spot.y) <= TOLERANCE
end

local function Target(frame, spot)
	if type(spot) ~= "table" or type(spot.point) ~= "string" or type(spot.x) ~= "number" or type(spot.y) ~= "number" then
		return nil
	end
	local ok, scale = pcall(frame.GetScale, frame)
	if not ok or not Plain(scale) or type(scale) ~= "number" or scale <= 0 then
		return nil
	end
	return { point = spot.point, relativePoint = spot.point, x = spot.x * scale, y = spot.y * scale }
end

local function Tried()
	local account = ns.Account()
	if type(account) ~= "table" then
		return nil
	end
	if type(account.layoutTried) ~= "table" then
		account.layoutTried = {}
	end
	return account.layoutTried
end

local function IdOf(lkey, name, target)
	return lkey .. "|" .. ("%s|%s|%.3f|%.3f"):format(name, target.point, target.x, target.y)
end

local player = nil

local function Player()
	if player == nil and type(UnitGUID) == "function" then
		local ok, guid = pcall(UnitGUID, "player")
		if ok and not ns.IsSecret(guid) and type(guid) == "string" and guid ~= "" then
			player = guid
		end
	end
	return player
end

local function Owner(lkey)
	local enum = Enum and Enum.EditModeLayoutType
	local own = enum and enum.Character ~= nil and tostring(enum.Character) .. ":" or nil
	return own and lkey:sub(1, #own) == own and Player() or nil
end

local function MoveKey(lkey, name)
	local key = lkey .. "|" .. name
	local guid = Owner(lkey)
	return guid and (key .. "|" .. guid) or key
end

local function RecordKey(lkey)
	local guid = Owner(lkey)
	return guid and (lkey .. "|" .. guid) or lkey
end

local swept = false

local function Records()
	local account = ns.Account()
	if type(account) ~= "table" then
		return nil
	end
	if type(account.layoutBefore) ~= "table" then
		account.layoutBefore = {}
	end
	local records = account.layoutBefore
	if not swept and Player() then
		swept = true
		for key in pairs(records) do
			if type(key) == "string" and Owner(key) and not key:find("|Player%-[^|]+$") then
				records[key] = nil
			end
		end
	end
	return records
end

local function Near(spot, target)
	return type(spot) == "table" and spot.point == target.point and ns.Finite(spot.x) and ns.Finite(spot.y)
		and math.abs(spot.x - target.x) <= NEAR and math.abs(spot.y - target.y) <= NEAR
end

local function Moves(value)
	if type(value) ~= "table" then
		return {}
	end
	if value.point ~= nil then
		return { value }
	end
	return value
end

local function NearMark(value, target)
	for _, spot in ipairs(Moves(value)) do
		if Near(spot, target) then
			return true
		end
	end
	return false
end

local function Unmark(tried, key, target)
	local left = {}
	for _, spot in ipairs(Moves(tried[key])) do
		if not Near(spot, target) then
			left[#left + 1] = spot
		end
	end
	tried[key] = #left > 0 and left or nil
end

local function Remember(tried, key, target)
	local list = { { point = target.point, x = target.x, y = target.y } }
	for _, spot in ipairs(Moves(tried[key])) do
		if #list < KEEP and not Near(spot, target) then
			list[#list + 1] = spot
		end
	end
	tried[key] = list
end

local function Mark(id, lkey)
	local mark = "writer|" .. id .. "|" .. lkey
	local guid = Owner(lkey)
	if guid then
		return mark .. "|" .. guid, mark
	end
	return mark
end

local function Mine(key)
	local guid = key:match("|(Player%-[^|]+)$")
	return guid == nil or guid == Player()
end

local function Refusal(value)
	if value == "refused" or value == "scale" then
		return value
	end
	if type(value) == "string" then
		local kind = value:match("^(%a+)|")
		if kind == "refused" or kind == "scale" then
			return kind
		end
	end
	return nil
end

local function RefusedSign(value)
	local sign = Refusal(value) and value:match("^%a+|(.*)$") or nil
	if sign == "" then
		return nil
	end
	return sign
end

local function SignOf(writer)
	if type(writer) ~= "table" or type(writer.Sign) ~= "function" then
		return nil
	end
	local ok, sign = pcall(writer.Sign)
	if ok and type(sign) == "string" and not ns.IsSecret(sign) then
		return sign
	end
	return nil
end

local function FlatKey()
	local enum = Enum and Enum.EditModeLayoutType
	return tostring(enum and enum.Character) .. ":" .. FLAT
end

local function SaveRefusal()
	flat.state, flat.refusedMode = "refused", ns.Get("movers.presetLayout")
	local char = ns.Character()
	if type(char) == "table" then
		char.flatLayout = { refused = true, mode = flat.refusedMode }
	end
end

local function ClearRefusal()
	flat.refusedMode = nil
	for name in pairs(flat.bars) do
		refused[name] = nil
	end
	flat.bars = {}
	local char = ns.Character()
	if type(char) == "table" and type(char.flatLayout) == "table" and char.flatLayout.refused then
		char.flatLayout.refused, char.flatLayout.mode = nil, nil
	end
end

function LS.DeepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in pairs(value) do
		copy[key] = LS.DeepCopy(item)
	end
	return copy
end

function LS.IsGamepad(layout)
	local enum = Enum and Enum.InputDeviceInterfaceType
	return type(layout) == "table" and enum ~= nil and enum.Gamepad ~= nil and layout.interfaceStyle == enum.Gamepad
end

function LS.IsCharacter(layout)
	local enum = Enum and Enum.EditModeLayoutType
	return enum ~= nil and layout.layoutType == enum.Character
end

function LS.FlatIndex(info, count)
	for index = count + 1, #info.layouts do
		local layout = info.layouts[index]
		if type(layout) == "table" and Name(layout) == FLAT and LS.IsCharacter(layout) then
			return index
		end
	end
	return nil
end

function LS.FlatState()
	return flat.state
end

function LS.CheckDue()
	local char = ns.Character()
	return not flat.checked and type(char) == "table" and type(char.flatLayout) == "table" and (char.flatLayout.tried == true or char.flatLayout.refused == true)
end

function LS.SetField(row, field, value)
	if type(field) == "number" and type(row.settings) == "table" then
		local hidden = false
		for index, entry in ipairs(row.settings) do
			if type(entry) == "table" then
				if ns.IsSecret(entry.setting) then
					hidden = true
				elseif entry.setting == field then
					if value == nil then
						table.remove(row.settings, index)
					else
						entry.value = value
					end
					return
				end
			end
		end
		if value ~= nil and not hidden then
			row.settings[#row.settings + 1] = { setting = field, value = value }
		end
		return
	end
	row[field] = value
end

function LS.Noter(records, lkey, id)
	return function(frameName, row, field, before)
		if type(frameName) ~= "string" or type(row) ~= "table" or field == nil then
			return
		end
		local list = records[lkey]
		if not list then
			list = {}
			records[lkey] = list
		end
		list.settings, list.by, list.rows = list.settings or {}, list.by or {}, list.rows or {}
		local settings = list.settings[frameName] or {}
		list.settings[frameName] = settings
		if settings[field] == nil then
			if before == nil then
				before = false
			end
			settings[field] = before
		end
		list.by[id] = list.by[id] or {}
		list.by[id][frameName] = list.by[id][frameName] or {}
		list.by[id][frameName][field] = true
		list.rows[frameName] = { system = row.system, systemIndex = row.systemIndex }
	end
end

function LS.WroteAny(records, id)
	for key, list in pairs(records or {}) do
		if type(key) == "string" and Mine(key) and type(list) == "table" and type(list.by) == "table" and list.by[id] and next(list.by[id]) ~= nil then
			return true
		end
	end
	return false
end

function LS.PutBack(records, layout, id)
	local rkey = RecordKey(Key(layout))
	local list = records[rkey]
	local owned = list and list.by and list.by[id]
	if not owned then
		return false
	end
	local did = false
	for frameName, fields in pairs(owned) do
		local at = list.rows and list.rows[frameName]
		local row
		for _, candidate in ipairs(layout.systems or {}) do
			if type(candidate) == "table" and at and candidate.system == at.system and candidate.systemIndex == at.systemIndex then
				row = candidate
				break
			end
		end
		for field in pairs(fields) do
			local before = list.settings and list.settings[frameName] and list.settings[frameName][field]
			if row and before ~= nil then
				LS.SetField(row, field, before ~= false and before or nil)
				did = true
			end
			if list.settings and list.settings[frameName] then
				list.settings[frameName][field] = nil
			end
		end
		if list.settings and list.settings[frameName] and next(list.settings[frameName]) == nil then
			list.settings[frameName] = nil
		end
		if list.rows then
			list.rows[frameName] = nil
		end
	end
	list.by[id] = nil
	for _, key in ipairs({ "by", "settings", "rows" }) do
		if type(list[key]) == "table" and next(list[key]) == nil then
			list[key] = nil
		end
	end
	if next(list) == nil then
		records[rkey] = nil
	end
	return did
end

local notice = nil

local function Click()
	if type(ns.ReloadIsForever) == "function" and ns.ReloadIsForever() then
		ns.Reload()
		return
	end
	if LS.Apply() then
		ns.Reload()
	end
end

function LS.NoticeText()
	if flat.want then
		if flat.existing then
			return "Reload to keep moved bars in the Edit Mode layout named Flat UI."
		end
		return "Reload to keep moved bars in a new Edit Mode layout named Flat UI."
	end
	local moved, back = false, false
	for _, item in pairs(pending) do
		if item.release then
			back = true
		else
			moved = true
		end
	end
	local writers = next(wr.pending) ~= nil or next(wr.unwrite) ~= nil
	if not moved and not back and writers then
		return "Reload to keep bar changes in the Edit Mode layout."
	end
	if back and not moved and not writers then
		return "Reload to give moved bars back to the Edit Mode layout."
	end
	return "Reload to keep moved bars in the Edit Mode layout."
end

local function PlaceNotice()
	if not notice or InCombatLockdown() then
		return
	end
	local x, y
	if type(ns.MoverSpot) == "function" then
		x, y = ns.MoverSpot("FlatUILayoutNotice", "TOP")
	end
	notice.frame:ClearAllPoints()
	if ns.Finite(x) and ns.Finite(y) then
		notice.frame:SetPoint("TOP", UIParent, "BOTTOMLEFT", x, y)
	else
		notice.frame:SetPoint("TOP", UIParent, "TOP", 0, -90)
	end
end

local function BuildNotice()
	local ok, frame = pcall(CreateFrame, "Frame", nil, UIParent)
	if not ok or type(frame) ~= "table" then
		return nil
	end
	ns.Own[frame] = true
	frame:SetSize(330, 30)
	frame:SetFrameStrata("DIALOG")
	local outline = ns.Outline(frame, frame, true)
	ns.SetOutlineFill(outline, 0.09, 0.09, 0.09, 0.95)
	local text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	text:SetPoint("LEFT", frame, "LEFT", 10, 0)
	text:SetText(LS.NoticeText())
	local okButton, button = pcall(CreateFrame, "Frame", nil, frame)
	if not okButton or type(button) ~= "table" then
		return nil
	end
	ns.Own[button] = true
	button:SetSize(64, 20)
	button:SetPoint("RIGHT", frame, "RIGHT", -5, 0)
	local face = ns.Outline(button, button, true)
	ns.SetOutlineFill(face, 0.2, 0.2, 0.2, 1)
	local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	label:SetPoint("CENTER", button, "CENTER", 0, 0)
	label:SetText("Reload")
	button:EnableMouse(true)
	button:SetScript("OnMouseUp", function(_, which)
		if which == "LeftButton" then
			Click()
		end
	end)
	if type(ns.SecureReload) == "function" then
		ns.SecureReload(button, LS.Apply)
	end
	return { frame = frame, button = button, text = text }
end

local WATCHED = { "EnterEditMode", "ExitEditMode", "Show", "Hide" }
local watched = {}

local function EditModeTurned()
	LS.EditModeChanged()
end

local function Watch()
	if watched.EnterEditMode and watched.ExitEditMode and watched.Show and watched.Hide then
		return true
	end
	local manager = EditModeManagerFrame
	if type(manager) ~= "table" then
		return false
	end
	for _, method in ipairs(WATCHED) do
		if not watched[method] then
			watched[method] = ns.Follow(manager, method, EditModeTurned) == true
		end
	end
	return watched.EnterEditMode == true and watched.ExitEditMode == true
end

local function ShowNotice()
	if InCombatLockdown() then
		ns.OutOfCombat(ShowNotice)
		return
	end
	local wanted = next(pending) ~= nil or next(wr.pending) ~= nil or next(wr.unwrite) ~= nil
	if wanted or notice ~= nil then
		Watch()
	end
	local editing = (wanted or notice ~= nil) and ns.EditModeOpen()
	if wanted and not editing and not notice then
		notice = BuildNotice()
	end
	if notice then
		if notice.text then
			notice.text:SetText(LS.NoticeText())
			local okWidth, width = pcall(notice.text.GetStringWidth, notice.text)
			if okWidth and Plain(width) and type(width) == "number" then
				notice.frame:SetWidth(math.max(330, math.ceil(width) + 90))
			end
		end
		notice.held = editing and wanted
		PlaceNotice()
		notice.frame:SetShown(not editing and (wanted or notice.saved == true))
	end
end

function LS.ReloadButton()
	return notice and notice.button or nil
end

function ns.LayoutNoticeShown()
	return notice ~= nil
end

function ns.LayoutNoticeWidth()
	if notice then
		local ok, width = pcall(notice.frame.GetWidth, notice.frame)
		if ok and ns.Finite(width) and width > 0 then
			return width
		end
	end
end

function ns.LayoutNoticeMoved()
	ns.OutOfCombat(PlaceNotice)
end

local function Changed()
	LS.Invalidate()
	ShowNotice()
end

local function DropWrites()
	local any = false
	for name, item in pairs(pending) do
		if not item.release then
			pending[name] = nil
			any = true
		end
	end
	if next(wr.pending) ~= nil then
		wr.pending = {}
		any = true
	end
	if flat.want then
		flat.want = false
		any = true
	end
	if next(wr.unwrite) ~= nil then
		wr.unwrite = {}
		any = true
	end
	if any then
		Changed()
	end
end

local function MarkRefusedBars(entry, batch)
	for name, item in pairs(batch) do
		local row, target = LS.Entry(entry, item.frame), Target(item.frame, item.spot)
		if row and target and not LS.Agrees(row, target) then
			refused[name], flat.bars[name] = true, true
			kept[name] = nil
		end
	end
	local records = Records()
	local list = records and records[RecordKey(FlatKey())]
	for name, record in pairs(list or {}) do
		if type(record) == "table" and type(record.wrote) == "table" then
			refused[name], flat.bars[name] = true, true
			kept[name] = nil
		end
	end
end

function LS.CheckAfterReload(entry, isPreset, batch)
	flat.checked = true
	local char = ns.Character()
	local saved = type(char) == "table" and type(char.flatLayout) == "table" and char.flatLayout or nil
	if not saved then
		return
	end
	local inFlat = not isPreset and Name(entry) == FLAT
	if saved.tried == true then
		saved.tried = nil
		if inFlat then
			flat.state = "kept"
			return
		end
		SaveRefusal()
		MarkRefusedBars(entry, batch)
		return
	end
	if saved.refused == true then
		if inFlat then
			flat.state = "kept"
			ClearRefusal()
		elseif saved.mode ~= ns.Get("movers.presetLayout") then
			ClearRefusal()
		elseif isPreset then
			flat.state, flat.refusedMode = "refused", saved.mode
			MarkRefusedBars(entry, batch)
		end
	end
end

local function Flush()
	queued = false
	local again = flat.recheck
	if next(queue) == nil and not again and not LS.CheckDue() then
		return
	end
	if InCombatLockdown() then
		if not waiting then
			waiting = true
			if next(queue) == nil then
				flat.recheck = true
			end
			ns.OutOfCombat(function()
				waiting = false
				if (next(queue) ~= nil or flat.recheck or LS.CheckDue()) and not queued then
					queued = true
					Soon(Flush)
				end
			end)
		end
		return
	end
	flat.recheck = false
	local batch = queue
	queue = {}
	LS.Invalidate()
	if ns.EditModeOpen() then
		flat.recheck = flat.recheck or again
		ShowNotice()
		return
	end
	local info, count, entry = Load()
	if not info then
		preset = nil
		DropWrites()
		return
	end
	if (ns.GivenBack ~= nil and ns.GivenBack()) then
		preset = nil
		DropWrites()
		return
	end
	local isPreset = Foreign(entry, info.activeLayout, count)
	flat.mine = not IsPreset(entry, info.activeLayout, count) and isPreset
	local setting = ns.Get("movers.presetLayout")
	if flat.setting ~= nil and flat.setting ~= setting then
		for name, item in pairs(flat.seen) do
			batch[name] = batch[name] or item
		end
	end
	flat.setting = setting
	if not flat.checked then
		LS.CheckAfterReload(entry, isPreset, batch)
	end
	if flat.state == "refused" and flat.refusedMode ~= ns.Get("movers.presetLayout") then
		flat.state = nil
		ClearRefusal()
	end
	local copyNow = false
	if isPreset then
		flat.presetName = Name(entry)
		flat.existing = LS.FlatIndex(info, count) ~= nil
		if flat.existing and flat.state ~= "refused" then
			flat.state = "elsewhere"
		end
		copyNow = ns.Get("movers.presetLayout") == "make" and flat.state ~= "refused" and not LS.IsGamepad(entry)
		if not copyNow then
			preset = Name(entry)
			DropWrites()
			return
		end
	elseif Name(entry) == FLAT and (flat.state == "refused" or flat.state == "elsewhere") then
		flat.state = "kept"
		ClearRefusal()
	elseif flat.state == "elsewhere" then
		flat.state = nil
	end
	preset = nil
	local tried = Tried()
	local lkey, layoutName = Key(entry), Name(entry)
	local wasWant, changed = flat.want, false
	for name, item in pairs(batch) do
		local frame = item.frame
		local row = LS.Entry(entry, frame)
		local target = Target(frame, item.spot)
		if row and target and not refused[name] then
			local id, key = IdOf(lkey, name, target), MoveKey(lkey, name)
			if LS.Agrees(row, target) then
				kept[name] = layoutName
				if tried then
					tried[id] = nil
					Unmark(tried, key, target)
				end
				if pending[name] then
					pending[name] = nil
					changed = true
				end
			elseif tried and (tried[id] or NearMark(tried[key], target)) then
				refused[name] = true
				kept[name] = nil
				if pending[name] and not pending[name].release then
					pending[name] = nil
					changed = true
				end
			else
				pending[name] = { frame = frame, spot = item.spot }
				changed = true
			end
		end
	end
	local target, tkey = entry, lkey
	if copyNow then
		local at = flat.existing and LS.FlatIndex(info, count) or nil
		target, tkey = at and info.layouts[at] or entry, FlatKey()
	end
	local records = Records()
	for id in pairs(wr.unwrite) do
		local list = records and records[RecordKey(tkey)]
		if type(list) ~= "table" or type(list.by) ~= "table" or not list.by[id] then
			wr.unwrite[id] = nil
		end
		changed = true
	end
	local ids = {}
	for id in pairs(wr.list) do
		ids[#ids + 1] = id
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		local mark, legacy = Mark(id, tkey)
		if tried and legacy then
			tried[legacy] = nil
		end
		local was = tried and tried[mark]
		local ok, wanted = true, nil
		if not wr.unwrite[id] then
			ok, wanted = pcall(wr.list[id].Wanted, target)
		end
		if wr.unwrite[id] or not ok or (wanted ~= true and wanted ~= false) then
			if wr.pending[id] then
				wr.pending[id] = nil
				changed = true
			end
		elseif wanted == true then
			local sign = SignOf(wr.list[id])
			local kind, old = Refusal(was), RefusedSign(was)
			if was ~= nil and not (kind and sign and old and old ~= sign) and (kind or was == true or was == sign) then
				tried[mark] = (kind or "refused") .. "|" .. (old or sign or "")
				wr.refused[id], wr.kept[id] = kind or "refused", nil
				if wr.pending[id] then
					wr.pending[id] = nil
					changed = true
				end
			else
				if was ~= nil then
					tried[mark] = nil
				end
				if not wr.pending[id] then
					wr.pending[id], wr.refused[id], wr.kept[id] = true, nil, nil
					changed = true
				end
			end
		elseif Refusal(was) == "scale" then
			wr.refused[id], wr.kept[id] = "scale", nil
			if wr.pending[id] then
				wr.pending[id] = nil
				changed = true
			end
		else
			local kind, old, sign = Refusal(was), RefusedSign(was), SignOf(wr.list[id])
			if was ~= nil and (not kind or (old and sign and old ~= sign)) then
				tried[mark] = nil
			end
			if was ~= nil and (not kind or wr.refused[id]) then
				wr.kept[id] = true
			end
			wr.refused[id] = nil
			if wr.pending[id] then
				wr.pending[id] = nil
				changed = true
			end
		end
	end
	local any = next(wr.pending) ~= nil
	for _, item in pairs(pending) do
		any = any or not item.release
	end
	if copyNow and next(wr.unwrite) ~= nil then
		if flat.existing then
			any = true
		else
			wr.unwrite = {}
			changed = true
		end
	end
	flat.want = copyNow and any
	if changed or flat.want ~= wasWant or (notice and notice.held) then
		Changed()
	end
end

function LS.Queue(name, frame, spot)
	queue[name] = { frame = frame, spot = spot }
	flat.seen[name] = queue[name]
	if not queued then
		queued = true
		Soon(Flush)
	end
end

function LS.Updated()
	LS.Invalidate()
	if LS.CheckDue() and not queued then
		queued = true
		Soon(Flush)
	end
end

function LS.AddWriter(id, writer)
	if type(id) ~= "string" or type(writer) ~= "table" or type(writer.Wanted) ~= "function" or type(writer.Write) ~= "function" then
		return false
	end
	wr.list[id] = writer
	LS.Recheck()
	return true
end

function LS.Recheck()
	flat.recheck = true
	if not queued then
		queued = true
		Soon(Flush)
	end
end

function LS.EditModeChanged()
	ShowNotice()
end

function LS.Unwrite(id, forget)
	local records = Records()
	if not wr.list[id] and not LS.WroteAny(records, id) then
		return false
	end
	local had = wr.pending[id]
	wr.pending[id], wr.refused[id], wr.kept[id] = nil, nil, nil
	if forget then
		local tried = Tried()
		local prefix = Mark(id, "")
		for key in pairs(tried or {}) do
			if type(key) == "string" and key:sub(1, #prefix) == prefix and Mine(key) then
				tried[key] = nil
			end
		end
	end
	if not LS.WroteAny(records, id) then
		if had then
			Changed()
		end
		return false
	end
	wr.unwrite[id] = true
	LS.Recheck()
	return true
end

function LS.Rewrite(id)
	if not wr.unwrite[id] then
		return false
	end
	wr.unwrite[id] = nil
	Changed()
	LS.Recheck()
	return true
end

function LS.Refuse(id, layout, why)
	if not wr.list[id] or type(layout) ~= "table" then
		return false
	end
	local value = why == "scale" and "scale" or "refused"
	local tried = Tried()
	if tried then
		tried[Mark(id, Key(layout))] = value .. "|" .. (SignOf(wr.list[id]) or "")
	end
	local had = wr.pending[id]
	wr.pending[id], wr.refused[id], wr.kept[id] = nil, value, nil
	if had then
		Changed()
	end
	return true
end

function LS.WriterState(id)
	if wr.pending[id] or wr.unwrite[id] then
		return "pending"
	end
	if wr.refused[id] then
		return "refused", wr.refused[id] == "scale" and "scale" or "refused"
	end
	if wr.kept[id] then
		return "kept"
	end
	return nil
end

function LS.Written(name)
	local records = Records()
	for key, list in pairs(records or {}) do
		if type(key) == "string" and Mine(key) and type(list) == "table" and list[name] then
			return true
		end
	end
	return false
end

local function WriteRow(records, lkey, row, name, target)
	local layoutRecords = records[lkey]
	if not layoutRecords then
		layoutRecords = {}
		records[lkey] = layoutRecords
	end
	local record = layoutRecords[name]
	if not record then
		record = { anchor = Copy(row.anchorInfo), anchor2 = Copy(row.anchorInfo2) or false, default = row.isInDefaultPosition == true }
		layoutRecords[name] = record
	end
	record.wrote = { point = target.point, relativePoint = target.point, x = target.x, y = target.y }
	row.anchorInfo = { point = target.point, relativeTo = "UIParent", relativePoint = target.point, offsetX = target.x, offsetY = target.y }
	row.anchorInfo2 = nil
	row.isInDefaultPosition = false
end

local function Put(info, count, name, frame, spot, commit)
	local records = Records()
	local manager = EditModePresetLayoutManager
	local did = false
	for index = count + 1, #info.layouts do
		local layout = info.layouts[index]
		if not IsPreset(layout, index, count) then
			local lkey = RecordKey(Key(layout))
			local list = records and records[lkey]
			local record = list and list[name]
			local row = LS.Entry(layout, frame)
			if row then
				local ours = false
				if record and type(record.wrote) == "table" then
					ours = LS.Agrees(row, record.wrote)
				elseif not record and spot and index == info.activeLayout and not Foreign(layout, index, count) then
					local target = Target(frame, spot)
					ours = target ~= nil and LS.Agrees(row, target)
				end
				if ours then
					if record then
						row.anchorInfo = Copy(record.anchor)
						row.anchorInfo2 = record.anchor2 or nil
						row.isInDefaultPosition = record.default == true
						did = true
					else
						local ok, default = pcall(manager.GetDefaultSystemAnchorInfo, manager, row.system, row.systemIndex)
						if ok and type(default) == "table" then
							row.anchorInfo = default
							row.anchorInfo2 = nil
							row.isInDefaultPosition = true
							did = true
						end
					end
				end
			end
			if commit and record then
				list[name] = nil
				if next(list) == nil then
					records[lkey] = nil
				end
			end
		end
	end
	return did
end

function LS.CopyRefusal(info, count, entry, existing)
	if LS.IsGamepad(entry) then
		return "A gamepad layout is not copied."
	end
	if not (C_EditMode and type(C_EditMode.SetActiveLayout) == "function" and type(C_EditMode.IsValidLayoutName) == "function") then
		return "Edit Mode cannot make a layout here."
	end
	if existing then
		return nil
	end
	local ok, valid = pcall(C_EditMode.IsValidLayoutName, FLAT)
	if not ok or valid ~= true then
		return "Edit Mode cannot make a layout here."
	end
	local characters = 0
	for index = count + 1, #info.layouts do
		if type(info.layouts[index]) == "table" and LS.IsCharacter(info.layouts[index]) then
			characters = characters + 1
		end
	end
	if characters >= 5 then
		return "Edit Mode has five character layouts. Delete one to make the Flat UI layout."
	end
	return nil
end

local function Say(quiet, text)
	if not quiet then
		print(text)
	end
end

local function Activate(index)
	if not (C_EditMode and type(C_EditMode.SetActiveLayout) == "function") then
		return
	end
	local ok, now = pcall(C_EditMode.GetLayouts)
	local active = ok and type(now) == "table" and now.activeLayout or nil
	if ns.Finite(active) and active == index then
		return
	end
	pcall(C_EditMode.SetActiveLayout, index)
end

local function Save(quiet, reloading)
	if next(pending) == nil and next(wr.pending) == nil and next(wr.unwrite) == nil then
		return true
	end
	if InCombatLockdown() then
		Say(quiet, "Reload is for after the fight.")
		return false
	end
	if ns.EditModeOpen() then
		Say(quiet, "Close Edit Mode first.")
		return false
	end
	local info, count, entry = Load()
	local records = Records()
	if not info or not records then
		Say(quiet, "Edit Mode has no layouts to save into right now.")
		return false
	end
	local presetLayout = Foreign(entry, info.activeLayout, count)
	local makeFlat = presetLayout and flat.want
	local existing = makeFlat and LS.FlatIndex(info, count) or nil
	if quiet and makeFlat and (existing or not IsPreset(entry, info.activeLayout, count)) then
		return true
	end
	if makeFlat then
		local why = LS.CopyRefusal(info, count, entry, existing)
		if why then
			Say(quiet, why)
			return false
		end
	end
	local list, wlist, ulist = pending, wr.pending, wr.unwrite
	pending, wr.pending, wr.unwrite = {}, {}, {}
	local layout, index = entry, info.activeLayout
	if makeFlat then
		if existing then
			layout, index = info.layouts[existing], existing
		else
			layout = LS.DeepCopy(entry)
			layout.layoutName, layout.layoutType = FLAT, Enum.EditModeLayoutType.Character
			index = #info.layouts + 1
			info.layouts[index] = layout
		end
	end
	local lkey, layoutName = Key(layout), Name(layout)
	local rkey = RecordKey(lkey)
	if makeFlat and not existing then
		records[rkey] = nil
	end
	local writable = makeFlat or not presetLayout
	local changed, wrote, wroteBy, noWrite = makeFlat, {}, {}, {}
	for name, item in pairs(list) do
		if item.release then
			if Put(info, count, name, item.frame, item.spot, true) then
				changed = true
			end
		elseif writable then
			local row = LS.Entry(layout, item.frame)
			local target = Target(item.frame, item.spot)
			if row and target and not LS.Agrees(row, target) then
				WriteRow(records, rkey, row, name, target)
				changed = true
				wrote[name] = target
			end
		end
	end
	local ids = {}
	for id in pairs(wlist) do
		ids[#ids + 1] = id
	end
	table.sort(ids)
	if writable then
		for _, id in ipairs(ids) do
			local writer = wr.list[id]
			if writer then
				local ok, did = pcall(writer.Write, layout, LS.Noter(records, rkey, id))
				if ok and did == true then
					changed = true
					wroteBy[id] = true
				else
					noWrite[id] = true
				end
			end
		end
		for id in pairs(ulist) do
			if LS.PutBack(records, layout, id) then
				changed = true
			end
		end
	end
	local triedNow = Tried()
	for id in pairs(noWrite) do
		if triedNow then
			triedNow[Mark(id, lkey)] = SignOf(wr.list[id]) or true
		end
	end
	if not changed then
		Changed()
		return true
	end
	flat.checked = true
	if makeFlat then
		info.activeLayout = index
	end
	local tally = type(ns.BlockedTotal) == "function" and ns.BlockedTotal or nil
	local blocked = tally and tally()
	local ok = pcall(C_EditMode.SaveLayouts, info)
	if ok and tally and Plain(blocked) and Plain(tally()) and tally() > blocked then
		ok = false
	end
	if not ok then
		if makeFlat then
			if not existing then
				records[rkey] = nil
			end
			SaveRefusal()
			flat.want = false
			Say(quiet, "Edit Mode did not take the Flat UI layout.")
		else
			for name in pairs(wrote) do
				refused[name] = true
				kept[name] = nil
			end
			for id in pairs(wroteBy) do
				wr.refused[id] = "refused"
				if triedNow then
					triedNow[Mark(id, lkey)] = "refused|" .. (SignOf(wr.list[id]) or "")
				end
			end
			Say(quiet, "Edit Mode did not take the saved bar positions.")
		end
		Changed()
		return false
	end
	if makeFlat then
		local char = ns.Character()
		if type(char) == "table" then
			char.layoutGame = { name = Name(entry), kind = entry.layoutType }
		end
		if reloading then
			Activate(index)
		end
		flat.want = false
		if type(char) == "table" then
			char.flatLayout = { tried = true }
		end
	end
	local tried = Tried()
	for name, target in pairs(wrote) do
		kept[name] = layoutName
		if tried then
			Remember(tried, MoveKey(lkey, name), target)
		end
	end
	for id in pairs(wroteBy) do
		wr.kept[id] = nil
		if tried then
			tried[Mark(id, lkey)] = SignOf(wr.list[id]) or true
		end
	end
	if notice then
		notice.saved = true
	end
	Changed()
	return true
end

function LS.Apply(reloading)
	return Save(false, reloading == true)
end

function LS.BeforeReload(reloading)
	if InCombatLockdown() or ns.EditModeOpen() then
		return true
	end
	Save(true, reloading == true)
	return true
end

function LS.Release(name, frame, spot)
	local had = LS.Written(name)
	refused[name], kept[name], queue[name], pending[name], flat.seen[name] = nil, nil, nil, nil, nil
	local did = false
	local info, count = Load()
	if info then
		did = Put(info, count, name, frame, spot, false)
		if not did and had then
			Put(info, count, name, frame, spot, true)
		end
	elseif had then
		LS.Forget(name)
	end
	if did then
		pending[name] = { frame = frame, spot = spot, release = true }
	end
	Changed()
	return had or did
end

function LS.Forget(name)
	kept[name], queue[name], pending[name], flat.seen[name] = nil, nil, nil, nil
	Changed()
	local records = Records()
	if not records then
		return
	end
	local info, _, entry = Load()
	if info then
		local rkey = RecordKey(Key(entry))
		local list = records[rkey]
		if list then
			list[name] = nil
			if next(list) == nil then
				records[rkey] = nil
			end
		end
		return
	end
	for lkey, list in pairs(records) do
		if type(lkey) == "string" and Mine(lkey) and type(list) == "table" then
			list[name] = nil
			if next(list) == nil then
				records[lkey] = nil
			end
		end
	end
end

function LS.Status()
	local lines = {}
	local byLayout = {}
	for name, layoutName in pairs(kept) do
		if not refused[name] then
			local list = byLayout[layoutName] or {}
			byLayout[layoutName] = list
			list[#list + 1] = ns.MoverLabel(name) or name
		end
	end
	local later = {}
	for name, item in pairs(pending) do
		if not item.release then
			later[#later + 1] = ns.MoverLabel(name) or name
		end
	end
	if #later > 0 then
		table.sort(later)
		lines[#lines + 1] = ("Kept in the Edit Mode layout after a reload: %s."):format(table.concat(later, ", "))
	end
	for layoutName, labels in pairs(byLayout) do
		table.sort(labels)
		lines[#lines + 1] = ("Kept in the Edit Mode layout %s: %s."):format(layoutName, table.concat(labels, ", "))
	end
	if flat.state == "refused" and flat.existing then
		lines[#lines + 1] = "Edit Mode keeps the layout Flat UI but did not switch to it: choose Flat UI in Edit Mode to keep moved bars in a fight."
	elseif flat.state == "refused" then
		lines[#lines + 1] = "Edit Mode did not keep the Flat UI layout, so moved bars go back to the game's spot in a fight."
	end
	if flat.state == "refused" and type(ns.LayoutTextShow) == "function" then
		lines[#lines + 1] = "The layout is offered as import text under Movers, Edit Mode layout as text."
	end
	if flat.state == "elsewhere" and not preset and flat.presetName and ns.Get("movers.presetLayout") == "make" then
		lines[#lines + 1] = ("Edit Mode layout %s is %s. Choose Flat UI in Edit Mode to keep moved bars in a fight."):format(flat.presetName, flat.mine and "your own" or "a preset")
	end
	if preset and flat.state ~= "refused" then
		if flat.mine then
			lines[#lines + 1] = ("Edit Mode layout %s is your own, and Flat UI leaves it as it is: moved bars go back to the game's spot in a fight."):format(preset)
		else
			lines[#lines + 1] = ("Edit Mode layout %s is a preset: moved bars go back to the game's spot in a fight. Copy the layout in Edit Mode to keep them."):format(preset)
		end
	end
	for id in pairs(wr.refused) do
		local writer = wr.list[id]
		lines[#lines + 1] = ("%s: Edit Mode did not take it."):format(writer and writer.label or id)
	end
	for name in pairs(refused) do
		lines[#lines + 1] = ("%s: Edit Mode did not take the saved spot, so it goes back to the game's spot in a fight."):format(ns.MoverLabel(name) or name)
	end
	local fit = type(ns.EditModeFitStatus) == "function" and ns.EditModeFitStatus() or nil
	if fit then
		lines[#lines + 1] = fit .. "."
	end
	table.sort(lines)
	return lines
end

local function Before()
	local char = ns.Character()
	local game = type(char) == "table" and char.layoutGame
	if type(game) == "table" and type(game.name) == "string" then
		return game, char
	end
	return nil, char
end

local function Find(info, count, game)
	for index, layout in ipairs(info.layouts) do
		local preset = IsPreset(layout, index, count)
		if type(layout) == "table" and Name(layout) == game.name and (layout.layoutType == game.kind or (preset and game.kind == nil)) then
			return index
		end
	end
	return nil
end

function LS.OthersWritten()
	local names = {}
	for lkey, list in pairs(Records() or {}) do
		if type(lkey) == "string" and Mine(lkey) and type(list) == "table" and next(list) ~= nil then
			local layoutKey = lkey:gsub("|Player%-[^|]+$", "")
			if layoutKey ~= FlatKey() then
				names[#names + 1] = (layoutKey:gsub("^[^:]*:", ""))
			end
		end
	end
	table.sort(names)
	return names
end

function LS.GiveBackHeld()
	local game = Before()
	if not game then
		return false
	end
	local info, count, entry = Load()
	return info ~= nil and not Foreign(entry, info.activeLayout, count)
end

function LS.GiveBack()
	local game, char = Before()
	local older = LS.OthersWritten()
	local note = #older > 0 and ("bar spots an earlier Flat UI saved in your Edit Mode layout %s stay; set them in Edit Mode"):format(table.concat(older, ", ")) or nil
	pending, wr.pending, wr.unwrite = {}, {}, {}
	flat.want = false
	if notice then
		notice.saved = nil
	end
	Changed()
	local info, count, entry = Load()
	if not game then
		if info and not Foreign(entry, info.activeLayout, count) then
			local unknown = "the Edit Mode layout named Flat UI stays in use, as an earlier version did not keep which one you had; choose yours in Edit Mode"
			note = note and (note .. ", and " .. unknown) or unknown
		end
		return nil, note
	end
	if not info then
		return "kept", note
	end
	if Foreign(entry, info.activeLayout, count) then
		char.layoutGame = nil
		return nil, note
	end
	if not Find(info, count, game) then
		return "kept", note
	end
	local choose = ("the Edit Mode layout named Flat UI stays in use; choose %s in Edit Mode to go back to it"):format(game.name)
	return "named", note and (note .. ", and " .. choose) or choose
end

if ns.GiveBackPart then
	ns.GiveBackPart(95, "Edit Mode layout", LS.GiveBackHeld, LS.GiveBack, true)
end

function LS.FlatEntry()
	local _, why = LS.Resolve()
	if why == "combat" or why == "editmode" then
		return nil, why
	end
	local info, count, entry = Load()
	if not info or LS.IsGamepad(entry) then
		return nil, "unavailable"
	end
	local index = LS.FlatIndex(info, count)
	local copy = LS.DeepCopy(index and info.layouts[index] or entry)
	copy.layoutName = FLAT
	copy.layoutType = Enum and Enum.EditModeLayoutType and Enum.EditModeLayoutType.Character or copy.layoutType
	local scratch = {}
	local lkey = Key(copy)
	for name, item in pairs(pending) do
		if not item.release then
			local row, target = LS.Entry(copy, item.frame), Target(item.frame, item.spot)
			if row and target then
				WriteRow(scratch, lkey, row, name, target)
			end
		end
	end
	local ids = {}
	for id in pairs(wr.pending) do
		ids[#ids + 1] = id
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		if wr.list[id] then
			pcall(wr.list[id].Write, copy, LS.Noter(scratch, lkey, id))
		end
	end
	return copy
end
