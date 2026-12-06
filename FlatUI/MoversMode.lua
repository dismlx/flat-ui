local _, ns = ...

local MM = {}
ns.MoversMode = MM

local KEY = "movers"
local GRID = 32
local GRID_ALPHA, CENTRE_ALPHA = { dim = 0.12, bright = 0.25 }, 0.4
local BAR_W, BAR_H = 722, 40
local LIST_W, LIST_H, ROW_H, LIST_TOP = 240, 400, 24, 66
local SIDE_W, SIDE_H = 224, 226
local GROUP_W, GROUP_H, GROUP_BUTTON, GROUP_ROW = 300, 248, 134, 34
local SWEEP_MIN, SWEEP_FILL, BURST = 4, 0.12, 1
local STEPS_KEPT, SHIFT_STEP = 100, 10
local GROUPS = { "Hidden", "Unit frames", "Action bars", "Flat UI", "Windows", "Other" }
local UNITS = { PlayerFrame = true, TargetFrame = true, FocusFrame = true, PetFrame = true, PartyFrame = true, CompactRaidFrameContainer = true,
	BossTargetFrameContainer = true }
local BARS = { MainActionBar = true, MultiBarBottomLeft = true, MultiBarBottomRight = true, MultiBarRight = true, MultiBarLeft = true, MultiBar5 = true,
	MultiBar6 = true, MultiBar7 = true, StanceBar = true, PetActionBar = true, PossessActionBar = true, MultiCastActionBarFrame = true }
local ARROWS = { UP = { 0, 1 }, DOWN = { 0, -1 }, LEFT = { -1, 0 }, RIGHT = { 1, 0 } }
local SCALE_MIN, SCALE_MAX, SCALE_STEP = 50, 200, 5
local WINDOW_MIN, WINDOW_MAX = 60, 150
local TRACK_W = 80
local LABEL_INSET, LABEL_MIN_W, LINE_H, FRONT_LEVEL = 3, 24, 10, 600

local S = { snapshot = {}, last = {}, undo = {}, redo = {}, hidden = {}, list = true, texts = {}, chosen = {} }
local ui = { lines = {}, paints = {}, rows = {} }

local function Kit()
	return ns.MoverKit
end

local function Look()
	return ns.PanelLook
end

local function Try(fn, ...)
	return ns.Try(KEY, fn, ...)
end

local function Hangs(method, ...)
	local H = ns.MoverHangs
	local call = type(H) == "table" and H[method] or nil
	if type(call) ~= "function" then
		return nil
	end
	local ok, first, second = pcall(call, ...)
	if ok then
		return first, second
	end
	if not S.hangsTold then
		S.hangsTold = true
		geterrorhandler()(first)
	end
	return nil
end

local function SameHang(a, b)
	if a == nil or b == nil or a == b then
		return a == b
	end
	return Hangs("Same", a, b) == true
end

local function Copy(entry)
	if type(entry) ~= "table" then
		return nil
	end
	return { point = entry.point, rel = entry.rel, x = entry.x, y = entry.y, scale = entry.scale, kind = entry.kind, label = entry.label,
		hang = entry.hang }
end

local function Same(a, b)
	if a == nil or b == nil then
		return a == b
	end
	return a.point == b.point and a.rel == b.rel and math.abs(a.x - b.x) < 0.001 and math.abs(a.y - b.y) < 0.001 and a.scale == b.scale
		and SameHang(a.hang, b.hang)
end

local function CopyAll(saved)
	local all = {}
	for name, entry in pairs(saved or {}) do
		all[name] = Copy(entry)
	end
	return all
end

local function Differing()
	local saved, names = Kit().Saved() or {}, {}
	for name, entry in pairs(saved) do
		if not Same(Copy(entry), S.snapshot[name]) then
			names[#names + 1] = name
		end
	end
	for name in pairs(S.snapshot) do
		if saved[name] == nil then
			names[#names + 1] = name
		end
	end
	table.sort(names)
	return names
end

local function Merged(name)
	local group = S.group
	if not group then
		return false
	end
	for index = #S.undo, 1, -1 do
		local step = S.undo[index]
		if step[3] ~= group then
			return false
		elseif step[1] == name then
			return true
		end
	end
	return false
end

function MM.Changed(name)
	if not (S.session and not S.undoing and not S.muted and name) then
		return
	end
	local now = Copy((Kit().Saved() or {})[name])
	if not Same(now, S.last[name]) then
		if not Merged(name) then
			S.undo[#S.undo + 1] = { name, S.last[name] or false, S.group }
			if #S.undo > STEPS_KEPT then
				table.remove(S.undo, 1)
			end
		end
		S.redo = {}
		S.last[name] = now
	end
end

function MM.Mute(on)
	S.muted = on == true
end

function MM.Forget(name)
	S.last[name] = nil
end

function MM.ProfileChanged()
	if not S.session then
		return
	end
	local saved = Kit().Saved()
	S.snapshot, S.last, S.undo, S.redo = CopyAll(saved), CopyAll(saved), {}, {}
	if ui.list then
		MM.Layout()
		MM.Refresh(true)
	end
end

function MM.Group(on)
	S.group = on and {} or nil
end

local function Step(from, to)
	local step = table.remove(from)
	if not step then
		return
	end
	local names = {}
	S.burst = nil
	repeat
		to[#to + 1] = { step[1], Copy((Kit().Saved() or {})[step[1]]) or false, step[3] }
		S.undoing = true
		Kit().Restore(step[1], step[2] or nil)
		S.undoing = false
		S.last[step[1]] = Copy((Kit().Saved() or {})[step[1]])
		names[step[1]] = true
		local nextStep = from[#from]
		step = nextStep and step[3] and nextStep[3] == step[3] and table.remove(from) or nil
	until not step
	while #to > STEPS_KEPT do
		table.remove(to, 1)
	end
	MM.Choose(names)
	MM.Refresh(true)
end

function MM.Undo()
	Step(S.undo, S.redo)
end

function MM.Redo()
	Step(S.redo, S.undo)
end

function MM.Discard()
	S.undoing = true
	for _, name in ipairs(Differing()) do
		Kit().Restore(name, S.snapshot[name])
	end
	S.undoing = false
	S.undo, S.redo, S.last = {}, {}, CopyAll(Kit().Saved())
end

local function Make(kind, parent)
	local frame = CreateFrame(kind, nil, parent or UIParent)
	ns.Own[frame] = true
	return frame
end

local function Painted(fn)
	ui.paints[#ui.paints + 1] = fn
	fn()
end

local function Fill(frame, layer, token, alpha)
	local texture = frame:CreateTexture(nil, layer or "BACKGROUND", nil, 0)
	ns.Own[texture] = true
	if token then
		Painted(function()
			Look().Solid(texture, token, alpha)
		end)
	end
	return texture
end

local function Surface(frame, token, edge)
	local outline = ns.Outline(frame, frame, true)
	Painted(function()
		Look().Backing(outline, token, 1, edge or "line")
	end)
	return outline
end

local function Text(parent, font, token, justify)
	local text = parent:CreateFontString(nil, "OVERLAY", font)
	local object = Look().Object(font)
	if object then
		text:SetFontObject(object)
	end
	text:SetJustifyH(justify or "LEFT")
	Painted(function()
		text:SetTextColor(Look().Colour(token or "text"))
	end)
	return text
end

local function ShowTip(owner, tip)
	local tooltip = _G.GameTooltip
	if type(tip) ~= "function" or tooltip == nil or ns.IsSecret(tooltip) then
		return
	end
	local ok, title, line = pcall(tip)
	if not ok or type(title) ~= "string" then
		return
	end
	tooltip:SetOwner(owner, "ANCHOR_BOTTOM")
	tooltip:SetText(title, 1, 1, 1)
	if type(line) == "string" and line ~= "" then
		local r, g, b = Look().Colour("text-dim")
		tooltip:AddLine(line, r, g, b, true)
	end
	tooltip:Show()
end

local function HideTip(owner)
	local tooltip = _G.GameTooltip
	if tooltip == nil or ns.IsSecret(tooltip) then
		return
	end
	local ok, owned = pcall(tooltip.IsOwned, tooltip, owner)
	if ok and owned == true then
		tooltip:Hide()
	end
end

local function Tipped(frame, tip, hover)
	frame:SetScript("OnEnter", function()
		if hover then
			hover(true)
		end
		ShowTip(frame, tip)
	end)
	frame:SetScript("OnLeave", function()
		if hover then
			hover(false)
		end
		HideTip(frame)
	end)
end

local function Over(frame)
	local ok, over = pcall(frame.IsMouseOver, frame)
	return not ok or ns.IsSecret(over) or over ~= false
end

local function Released(frame, onClick, held)
	local down
	frame:SetScript("OnMouseDown", function(_, mouseButton)
		down = mouseButton
		if held then
			held(true)
		end
	end)
	frame:SetScript("OnMouseUp", function(self, mouseButton)
		local wanted = down ~= nil and down == mouseButton
		down = nil
		if held then
			held(false)
		end
		if wanted and Over(self) then
			onClick(mouseButton)
		end
	end)
	frame:HookScript("OnHide", function()
		down = nil
		if held then
			held(false)
		end
	end)
end

local function Button(parent, text, width, onClick, primary, tip)
	local button = Make("Frame", parent)
	button:SetSize(width, 28)
	button:EnableMouse(true)
	local outline = ns.Outline(button, button, true)
	local label = Text(button, "GameFontHighlight", primary and "on-accent" or "text", "CENTER")
	label:SetPoint("CENTER", button, "CENTER", 0, 0)
	label:SetText(text)
	local over, down = false, false
	local function Paint()
		local held = down and over
		local fill = primary and (held and "accent-pressed" or over and "accent-hover" or "accent") or (held and "card" or over and "hover" or "raised")
		Look().Backing(outline, fill, 1, "line-strong")
		label:SetPoint("CENTER", button, "CENTER", 0, held and -1 or 0)
	end
	Painted(Paint)
	button:SetScript("OnEnter", function()
		over = true
		Paint()
		ShowTip(button, tip)
	end)
	button:SetScript("OnLeave", function()
		over = false
		Paint()
		HideTip(button)
	end)
	Released(button, function(mouseButton)
		if mouseButton == "LeftButton" then
			Try(onClick)
		end
	end, function(held)
		down = held
		Paint()
	end)
	return button, label
end

MM.Button, MM.Surface, MM.Text, MM.Tipped = Button, Surface, Text, Tipped

local function Field(parent, width, onEnter)
	local box = Make("EditBox", parent)
	box:SetSize(width, 24)
	box:SetAutoFocus(false)
	box:SetTextInsets(6, 6, 0, 0)
	box:SetMaxLetters(24)
	box:SetFontObject(Look().FontFor("GameFontHighlight"))
	local outline = ns.Outline(box, box, true)
	local focused = false
	local function Paint()
		Look().Backing(outline, "raised", 1, focused and "accent" or "line")
	end
	Painted(function()
		box:SetTextColor(Look().Colour("text"))
		Paint()
	end)
	box:SetScript("OnEditFocusGained", function()
		focused = true
		Paint()
	end)
	box:SetScript("OnEditFocusLost", function()
		focused = false
		Paint()
	end)
	box:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
	end)
	if onEnter then
		box:SetScript("OnEnterPressed", function(self)
			Try(onEnter, self:GetText())
			self:ClearFocus()
		end)
	end
	return box
end

function MM.DrawGrid()
	if not ui.screen then
		return
	end
	local width, height = Kit().ScreenSize()
	local mode = Look().Get("grid")
	local r, g, b = Look().Colour("accent")
	local key = table.concat({ tostring(width), tostring(height), mode, r, g, b }, "|")
	if ui.gridKey == key then
		return
	end
	ui.gridKey = key
	local used = 0
	if width and mode ~= "off" then
		local function Line(vertical, k)
			used = used + 1
			local line = ui.lines[used]
			if not line then
				line = ui.screen:CreateTexture(nil, "BACKGROUND", nil, 1)
				ns.Own[line] = true
				ui.lines[used] = line
			end
			line:ClearAllPoints()
			line:SetColorTexture(r, g, b, k == 0 and CENTRE_ALPHA or GRID_ALPHA[mode])
			if vertical then
				line:SetSize(1, height)
				line:SetPoint("CENTER", UIParent, "CENTER", k * GRID, 0)
			else
				line:SetSize(width, 1)
				line:SetPoint("CENTER", UIParent, "CENTER", 0, k * GRID)
			end
			line:Show()
		end
		for k = -math.floor(width / 2 / GRID), math.floor(width / 2 / GRID) do
			Line(true, k)
		end
		for k = -math.floor(height / 2 / GRID), math.floor(height / 2 / GRID) do
			Line(false, k)
		end
	end
	for index = used + 1, #ui.lines do
		ui.lines[index]:Hide()
	end
end

function MM.Resized()
	MM.DrawGrid()
end

local function Shows(name)
	local sweep = S.sweep
	local chosen = S.chosen[name] == true
	if not (sweep and sweep.moved) then
		return chosen
	end
	local hit = sweep.hits[name] == true
	if sweep.mode == "add" then
		return chosen or hit
	elseif sweep.mode == "take" then
		return chosen and not hit
	end
	return hit
end

function MM.Paint(name)
	local look = Kit().looks[name]
	if not look then
		return
	end
	local L = Look()
	local outline = look.outline
	local text = S.texts[name]
	if Shows(name) then
		ns.SetOutlineColour(outline, L.Colour("accent"))
		ns.SetOutlineAlpha(outline, 1)
		local r, g, b = L.Colour("accent")
		ns.SetOutlineFill(outline, r, g, b, 0.18)
	elseif look.placedByGame then
		ns.SetOutlineColour(outline, L.Colour("text-faint"))
		ns.SetOutlineAlpha(outline, 0.6)
		local r, g, b = L.Colour("window")
		ns.SetOutlineFill(outline, r, g, b, 0.25)
	else
		ns.SetOutlineColour(outline, L.Colour("text-dim"))
		ns.SetOutlineAlpha(outline, S.hover == name and 1 or 0.6)
		local r, g, b = L.Colour("window")
		ns.SetOutlineFill(outline, r, g, b, 0.45)
	end
	if text then
		text:SetTextColor(L.Colour("text"))
	end
end

local function LineHeight(text)
	local ok, height = pcall(text.GetLineHeight, text)
	if ok and ns.Finite(height) and height > 0 then
		return height
	end
	return LINE_H
end

local function Fit(handle, text)
	local width, height = handle:GetWidth(), handle:GetHeight()
	text:SetShown(ns.Finite(width) and ns.Finite(height) and width - 2 * LABEL_INSET >= LABEL_MIN_W and height >= LineHeight(text))
end

function MM.Style(name, handle, outline, text)
	S.texts[name] = text
	local object = Look().Object("GameFontHighlightSmall")
	if object then
		text:SetFontObject(object)
	end
	text:SetWordWrap(false)
	text:ClearAllPoints()
	text:SetPoint("LEFT", handle, "LEFT", LABEL_INSET, 0)
	text:SetPoint("RIGHT", handle, "RIGHT", -LABEL_INSET, 0)
	ns.SetOutlineThickness(outline, 1)
	handle:SetScript("OnSizeChanged", function()
		Fit(handle, text)
	end)
	handle:SetScript("OnEnter", function()
		S.hover = name
		MM.Paint(name)
		Try(MM.Front, name)
	end)
	handle:SetScript("OnLeave", function()
		if S.hover == name then
			S.hover = nil
			Try(MM.Front, nil)
		end
		MM.Paint(name)
	end)
	Fit(handle, text)
	MM.Paint(name)
end

function MM.Front(name)
	local handle = name and Kit().handles[name]
	local text = name and S.texts[name]
	local words = text and text:GetText()
	if not (handle and handle:IsShown() and type(words) == "string" and words ~= "") then
		if ui.front then
			ui.front:Hide()
		end
		return
	end
	if not ui.front then
		local front = Make("Frame")
		front:SetFrameStrata("HIGH")
		front:SetFrameLevel(FRONT_LEVEL)
		ui.frontEdges = ns.Outline(front, front, true)
		ns.KeepOutline(ui.frontEdges)
		ns.SetOutline(ui.frontEdges, true, false)
		ns.SetOutlineThickness(ui.frontEdges, 1)
		local plate = Make("Frame", front)
		plate:SetClampedToScreen(true)
		plate:SetPoint("CENTER", front, "CENTER", 0, 0)
		Surface(plate, "raised", "line-strong")
		ui.frontText = Text(plate, "GameFontHighlightSmall", "text", "CENTER")
		ui.frontText:SetPoint("CENTER", plate, "CENTER", 0, 0)
		ui.front, ui.frontPlate = front, plate
	end
	ui.front:ClearAllPoints()
	ui.front:SetAllPoints(handle)
	ns.SetOutlineColour(ui.frontEdges, Look().Colour(S.chosen[name] and "accent" or "text"))
	if ui.frontWords ~= words then
		ui.frontWords = words
		ui.frontText:SetText(words)
		ui.frontPlate:SetSize(ui.frontText:GetStringWidth() + 12, LineHeight(ui.frontText) + 6)
	end
	ui.front:Show()
end

function MM.Hidden(name)
	return S.hidden[name] == true
end

local function Held(fn)
	return type(fn) == "function" and fn() == true
end

local function Modified()
	return Held(IsShiftKeyDown) or Held(IsControlKeyDown)
end

local function Count()
	local count = 0
	for _ in pairs(S.chosen) do
		count = count + 1
	end
	return count
end

local function Names()
	local names = {}
	for name in pairs(S.chosen) do
		names[#names + 1] = name
	end
	table.sort(names)
	return names
end

function MM.Chosen(name)
	return S.chosen[name] == true
end

local function Remouse()
	local kit = Kit()
	if not kit.IsOpen() then
		return
	end
	for name in pairs(kit.handles) do
		Try(kit.ShowHandle, name)
	end
end

function MM.Picking()
	return S.picking ~= nil
end

function MM.StopPicking()
	if S.picking == nil then
		return
	end
	S.picking = nil
	Remouse()
	MM.Refresh(true)
end

function MM.Choose(set)
	local was = S.chosen
	local changed, count, only = false, 0, nil
	for name in pairs(set) do
		count, only = count + 1, name
		changed = changed or not was[name]
	end
	for name in pairs(was) do
		changed = changed or not set[name]
	end
	if not changed then
		return
	end
	S.chosen, S.selected, S.press, S.burst, S.told = set, count == 1 and only or nil, nil, nil, nil
	if S.picking ~= nil and S.picking ~= S.selected then
		S.picking = nil
		Remouse()
	end
	for name in pairs(was) do
		MM.Paint(name)
	end
	for name in pairs(set) do
		MM.Paint(name)
	end
	MM.Layout()
	MM.Refresh(true)
end

function MM.Select(name)
	local set = {}
	if name then
		set[name] = true
	end
	MM.Choose(set)
end

function MM.Toggle(name)
	local set = {}
	for other in pairs(S.chosen) do
		set[other] = true
	end
	set[name] = not set[name] or nil
	MM.Choose(set)
end

local HangOn

function MM.Press(name, button)
	S.press = nil
	if not name then
		return
	end
	if S.picking ~= nil then
		local from = S.picking
		if button == "RightButton" then
			MM.StopPicking()
		elseif button == "LeftButton" and name ~= from then
			S.picking = nil
			Remouse()
			HangOn(from, name)
			MM.Refresh(true)
		end
		return
	end
	if button == "LeftButton" and Modified() then
		MM.Toggle(name)
	elseif S.chosen[name] and Count() > 1 then
		S.press = button == "LeftButton" and name or nil
	else
		MM.Select(name)
	end
end

function MM.Let(name, dragged)
	local pressed = S.press
	S.press = nil
	if pressed == name and not dragged then
		MM.Select(name)
	end
end

local function CanMove(name, alone)
	local kit = Kit()
	local look = kit.looks[name]
	if S.hidden[name] or not (look and look.shown and not look.placedByGame and kit.handles[name] and kit.Describe(name)) then
		return false
	end
	local H = ns.HideFrames
	local key = not alone and H and H.Key(name)
	return not (key and H.Hidden(key))
end

local function Movable()
	local names, skipped = {}, {}
	local alone = Count() == 1
	for _, name in ipairs(Names()) do
		local list = CanMove(name, alone) and names or skipped
		list[#list + 1] = name
	end
	return names, skipped
end

local function Joined(names)
	local labels = {}
	for index, name in ipairs(names) do
		local info = Kit().Describe(name)
		labels[index] = info and info.label or name
	end
	if #labels < 2 then
		return labels[1] or ""
	end
	return table.concat(labels, ", ", 1, #labels - 1) .. " and " .. labels[#labels]
end

local function Skipped(names)
	if #names == 0 or Count() < 2 then
		return
	end
	local key = table.concat(names, "|")
	if S.told == key then
		return
	end
	S.told = key
	print(("Flat UI: %s %s put: hidden frames, frames not on screen now and frames the game places are left out of group moves."):format(Joined(names),
		#names == 1 and "stays" or "stay"))
end

local function Boxes(names)
	local kit, boxes = Kit(), {}
	for _, name in ipairs(names) do
		local left, bottom, width, height = kit.Rect(kit.handles[name])
		if left then
			boxes[#boxes + 1] = { left, bottom, width, height, name }
		end
	end
	return boxes
end

local function Clamp(boxes, dx, dy)
	local sw, sh = Kit().ScreenSize()
	if not sw then
		return dx, dy
	end
	for _, box in pairs(boxes) do
		dx = math.max(math.min(0, -box[1]), math.min(math.max(0, sw - box[1] - box[3]), dx))
		dy = math.max(math.min(0, -box[2]), math.min(math.max(0, sh - box[2] - box[4]), dy))
	end
	return dx, dy
end

local function Up(name)
	local saved, at, chain = Kit().Saved() or {}, name, {}
	for _ = 1, 16 do
		local entry = saved[at]
		local hang = type(entry) == "table" and entry.hang or nil
		at = type(hang) == "table" and hang.to or nil
		if at == nil then
			break
		end
		chain[#chain + 1] = at
	end
	return chain
end

local function Pulled(name, moved)
	for _, up in ipairs(Up(name)) do
		if moved[up] then
			return true
		end
	end
	return false
end

local function Ordered(boxes)
	local depth, index = {}, {}
	for at, box in ipairs(boxes) do
		depth[box], index[box] = #Up(box[5]), at
	end
	table.sort(boxes, function(a, b)
		if depth[a] ~= depth[b] then
			return depth[a] < depth[b]
		end
		return index[a] < index[b]
	end)
	return boxes
end

local function Put(box, left, bottom)
	local kit = Kit()
	local info = kit.Describe(box[5])
	if info then
		kit.Commit(box[5], info, left, bottom, box[3], box[4])
	end
	kit.ShowHandle(box[5])
end

local function Shift(boxes, dx, dy)
	for _, box in ipairs(Ordered(boxes)) do
		Put(box, box[1] + dx, box[2] + dy)
	end
end

local function Fighting()
	return type(InCombatLockdown) == "function" and InCombatLockdown()
end

local function Grouped(fn, ...)
	MM.Group(true)
	local ok, err = pcall(fn, ...)
	MM.Group(false)
	if not ok then
		error(err, 0)
	end
	MM.Refresh(true)
end

local function LabelOf(name)
	local info = name and Kit().Describe(name)
	return info and info.label or name or ""
end

local function HangOf(name)
	local entry = name and (Kit().Saved() or {})[name]
	local hang = type(entry) == "table" and entry.hang or nil
	if hang ~= nil and Hangs("Valid", hang) == true then
		return hang
	end
	return nil
end

local function Reaches(from, name)
	for _, up in ipairs(Up(from)) do
		if up == name then
			return true
		end
	end
	return false
end

local function Stays(name)
	local kit = Kit()
	local info, look, label = kit.Describe(name), kit.looks[name], LabelOf(name)
	if info and info.kind == "window" then
		return ("Flat UI: %s is a window, so it cannot hang on another frame."):format(label)
	elseif info and info.part then
		return ("Flat UI: %s moves with its unit frame, so it cannot hang on another frame."):format(label)
	elseif info and info.own then
		return ("Flat UI: %s cannot hang on another frame, but other frames can hang on it."):format(label)
	elseif (look and look.placedByGame) or kit.Unmovable(name) then
		return ("Flat UI: %s is placed by the game, so other frames can hang on it but it cannot hang on them."):format(label)
	end
	return ("Flat UI: %s is placed by Edit Mode, so other frames can hang on it but it cannot hang on them."):format(label)
end

local function Told(why, fallback)
	if type(why) == "string" and not ns.IsSecret(why) and why ~= "" then
		print(why:find("^Flat UI: ") and why or "Flat UI: " .. why)
	else
		print(fallback)
	end
end

function HangOn(name, to)
	if Hangs("Follows", name) ~= true then
		print(Stays(name))
		return
	end
	if Reaches(to, name) then
		print(("Flat UI: %s already hangs on %s, so they cannot hang on each other."):format(LabelOf(to), LabelOf(name)))
		return
	end
	Grouped(function()
		local ok, why = Hangs("Attach", name, to)
		if not ok then
			Told(why, ("Flat UI: %s cannot hang on %s now."):format(LabelOf(name), LabelOf(to)))
			return
		end
		local hang = HangOf(name)
		if hang and hang.to == to then
			Hangs("Insert", name, to, hang.side)
		end
	end)
end

local function HangPick()
	local name = S.selected
	if not (name and ns.MoverHangs) then
		return
	end
	if S.picking == name then
		MM.StopPicking()
		return
	end
	if Hangs("Follows", name) ~= true then
		print(Stays(name))
		return
	end
	S.picking = name
	Remouse()
	MM.Refresh(true)
end

local function Unhang()
	local name = S.selected
	if not (name and HangOf(name)) then
		return
	end
	if S.picking ~= nil then
		S.picking = nil
		Remouse()
	end
	Grouped(function()
		local ok, why = Hangs("LetGo", name)
		if not ok then
			Told(why, ("Flat UI: %s cannot let go now."):format(LabelOf(name)))
		end
	end)
end

local function HangTip()
	local name = S.selected
	if name ~= nil and S.picking == name then
		return "Stop", "Stops picking without hanging this frame on another."
	elseif name and ns.MoverHangs and Hangs("Follows", name) ~= true then
		return "Hang on…", (Stays(name):gsub("^Flat UI: ", ""))
	end
	return "Hang on…", "Then click another box. This frame keeps its side, edges and gap to that frame, and follows it when it grows, moves, shows or "
		.. "hides. If frames already hang on that side, this one slots in between and they move along to make room. Escape or a right-click stops. "
		.. "Undo takes it back in one step."
end

local function LetGoTip()
	if HangOf(S.selected) then
		return "Let go", "Keeps this frame where it is and stops it following the frame it hangs on. Undo takes it back."
	end
	return "Let go", "This frame hangs on nothing."
end

local function Burst()
	local now = type(GetTime) == "function" and GetTime() or 0
	if not ns.Finite(now) then
		now = 0
	end
	local burst, top = S.burst, S.undo[#S.undo]
	if not (burst and now - burst.at <= BURST and now >= burst.at and top and top[3] == burst.group) then
		burst = { group = {} }
		S.burst = burst
	end
	burst.at = now
	return burst.group
end

local function Nudge(dx, dy)
	local names, skipped = Movable()
	local boxes = Boxes(names)
	Skipped(skipped)
	if #boxes == 0 then
		return false
	end
	dx, dy = Clamp(boxes, dx, dy)
	if dx ~= 0 or dy ~= 0 then
		S.group = Burst()
		local ok, err = pcall(Shift, boxes, dx, dy)
		S.group = nil
		if not ok then
			error(err, 0)
		end
	end
	MM.Refresh(true)
	return true
end

local function LetGo()
	local carry = S.carry
	S.carry = nil
	if not carry then
		return
	end
	local kit = Kit()
	for name in pairs(carry.followers) do
		local look = kit.looks[name]
		if look then
			look.left = nil
		end
		if kit.IsOpen() then
			Try(kit.ShowHandle, name)
		end
	end
end

function MM.Carried(name)
	local carry = S.carry
	return carry ~= nil and carry.followers[name] ~= nil
end

function MM.Lift(name)
	LetGo()
	local kit = Kit()
	local lead = kit.handles[name]
	if not (lead and S.chosen[name] and Count() > 1) then
		return
	end
	local left, bottom = kit.Rect(lead)
	local names, skipped = Movable()
	local followers, any, others = {}, false, {}
	for _, box in ipairs(Boxes(names)) do
		if box[5] ~= name then
			followers[box[5]], any = box, true
		end
	end
	for _, other in ipairs(skipped) do
		if other ~= name then
			others[#others + 1] = other
		end
	end
	Skipped(others)
	if left and any then
		S.carry = { lead = name, left = left, bottom = bottom, dx = 0, dy = 0, followers = followers }
	end
end

local function Follow(carry, left, bottom)
	local dx, dy = Clamp(carry.followers, left - carry.left, bottom - carry.bottom)
	if dx ~= carry.dx or dy ~= carry.dy then
		carry.dx, carry.dy = dx, dy
		local handles = Kit().handles
		for name, box in pairs(carry.followers) do
			local handle = handles[name]
			if handle then
				handle:ClearAllPoints()
				handle:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", box[1] + dx, box[2] + dy)
			end
		end
	end
	return carry.left + dx, carry.bottom + dy
end

function MM.Carry(name, left, bottom)
	local carry = S.carry
	if not (carry and carry.lead == name and left and bottom) then
		return left, bottom
	end
	local ok, newLeft, newBottom = pcall(Follow, carry, left, bottom)
	if ok and newLeft then
		return newLeft, newBottom
	end
	return left, bottom
end

local function Land(carry, name, info, left, bottom, width, height, middle)
	local kit = Kit()
	local dx, dy = Clamp(carry.followers, left - carry.left, bottom - carry.bottom)
	left, bottom = carry.left + dx, carry.bottom + dy
	local sw = kit.ScreenSize()
	if middle and not (sw and math.abs(left + width / 2 - sw / 2) < 1) then
		middle = nil
	end
	local boxes, others = {}, {}
	if not info.part then
		boxes[1] = { left, bottom, width, height, name, lead = true }
	end
	if dx ~= 0 or dy ~= 0 then
		for _, box in pairs(carry.followers) do
			others[#others + 1] = box
		end
		table.sort(others, function(a, b)
			return a[5] < b[5]
		end)
	end
	for _, box in ipairs(others) do
		boxes[#boxes + 1] = box
	end
	for _, box in ipairs(Ordered(boxes)) do
		if box.lead then
			kit.Commit(name, info, left, bottom, width, height, middle)
		else
			Put(box, box[1] + dx, box[2] + dy)
		end
	end
	if info.part then
		kit.Commit(name, info, left, bottom, width, height, middle)
	end
end

function MM.Drop(name, info, left, bottom, width, height, middle)
	local carry = S.carry
	if not (carry and carry.lead == name) then
		LetGo()
		return Kit().Commit(name, info, left, bottom, width, height, middle)
	end
	local ok, err = pcall(Grouped, Land, carry, name, info, left, bottom, width, height, middle)
	LetGo()
	if not ok then
		error(err, 0)
	end
end

local ARRANGE = {
	left = function(box, edge)
		return edge[1], box[2]
	end,
	right = function(box, edge)
		return edge[3] - box[3], box[2]
	end,
	top = function(box, edge)
		return box[1], edge[4] - box[4]
	end,
	bottom = function(box, edge)
		return box[1], edge[2]
	end,
	middleX = function(box, edge)
		return (edge[1] + edge[3] - box[3]) / 2, box[2]
	end,
	middleY = function(box, edge)
		return box[1], (edge[2] + edge[4] - box[4]) / 2
	end,
}

local function Line(boxes, how)
	local edge = { math.huge, math.huge, -math.huge, -math.huge }
	for _, box in ipairs(boxes) do
		edge[1], edge[2] = math.min(edge[1], box[1]), math.min(edge[2], box[2])
		edge[3], edge[4] = math.max(edge[3], box[1] + box[3]), math.max(edge[4], box[2] + box[4])
	end
	local moved = {}
	for _, box in ipairs(Ordered(boxes)) do
		local left, bottom = ARRANGE[how](box, edge)
		if math.abs(left - box[1]) >= 0.5 or math.abs(bottom - box[2]) >= 0.5 or Pulled(box[5], moved) then
			Put(box, left, bottom)
			moved[box[5]] = true
		end
	end
end

local function Spread(boxes, axis)
	local at = axis == "y" and 2 or 1
	local spans = {}
	for index, box in ipairs(boxes) do
		spans[index] = { box[at], box[at + 2] }
	end
	local starts, target, moved = ns.MoversSnap.Spread(spans) or {}, {}, {}
	for index, box in ipairs(boxes) do
		target[box] = starts[index]
	end
	for _, box in ipairs(Ordered(boxes)) do
		local start = target[box]
		if start and (math.abs(start - box[at]) >= 0.5 or Pulled(box[5], moved)) then
			Put(box, axis == "y" and box[1] or start, axis == "y" and start or box[2])
			moved[box[5]] = true
		end
	end
end

local function Arrange(how)
	if Fighting() then
		return
	end
	local names, skipped = Movable()
	local boxes = Boxes(names)
	local spread = how == "x" or how == "y"
	Skipped(skipped)
	if #boxes < (spread and 3 or 2) then
		print(spread and "Flat UI: Distribute needs three or more selected frames that can move."
			or "Flat UI: Align and Centre need two or more selected frames that can move.")
		return
	end
	Grouped(spread and Spread or Line, boxes, how)
end

local function ResetThese()
	if Fighting() then
		return
	end
	local kit = Kit()
	local saved = kit.Saved() or {}
	local names = {}
	local movable, skipped = Movable()
	Skipped(skipped)
	for _, name in ipairs(movable) do
		if saved[name] ~= nil then
			names[#names + 1] = name
		end
	end
	if #names == 0 then
		print("Flat UI: None of the selected frames that can move has been moved.")
		return
	end
	Grouped(function()
		for _, name in ipairs(names) do
			kit.Restore(name, nil)
		end
	end)
end

local function HideThese()
	local H = ns.HideFrames
	if Fighting() or not H then
		return
	end
	local keys, seen, keyless, all = {}, {}, {}, true
	for _, name in ipairs(Names()) do
		local key = H.Key(name)
		if key and not seen[key] then
			seen[key] = true
			keys[#keys + 1] = key
			all = all and H.Ticked(key)
		elseif not key then
			keyless[#keyless + 1] = name
		end
	end
	if #keys > 0 then
		for _, key in ipairs(keys) do
			if H.Ticked(key) == all then
				H.Set(key, not all)
			end
		end
		for _, name in ipairs(Names()) do
			Kit().ShowHandle(name)
		end
		MM.Layout()
		MM.Refresh(true)
	end
	local told = "hide:" .. table.concat(keyless, "|")
	if #keyless > 0 and S.told ~= told then
		S.told = told
		print(("Flat UI: %s %s no row on the Hidden frames page, so %s."):format(Joined(keyless), #keyless == 1 and "has" or "have",
			#keyless == 1 and "it stays" or "they stay"))
	end
end

local function Centre(name)
	local kit = Kit()
	local look = kit.looks[name]
	local handle = kit.handles[name]
	if not (look and look.shown and handle) then
		return nil
	end
	local left, bottom, width, height = kit.Rect(handle)
	local sw, sh = kit.ScreenSize()
	if not (left and sw) then
		return nil
	end
	return left + width / 2 - sw / 2, bottom + height / 2 - sh / 2
end

local function Rounded(value)
	return math.floor(value + 0.5)
end

local function Place(x, y)
	local name = S.selected
	local kit = Kit()
	local handle = name and kit.handles[name]
	local info = name and kit.Describe(name)
	local sw, sh = kit.ScreenSize()
	if not (handle and info and sw and kit.Readable(name) and not (kit.looks[name] or {}).placedByGame) then
		return
	end
	local left, bottom, width, height = kit.Rect(handle)
	if not left then
		return
	end
	if x then
		left = sw / 2 + x - width / 2
	end
	if y then
		bottom = sh / 2 + y - height / 2
	end
	kit.Commit(name, info, left, bottom, width, height)
	kit.ShowHandle(name)
	MM.Refresh(true)
end

local function ScaleOf(name)
	return Kit().Percent(name) or 100
end

local function Range(info)
	if info and info.kind == "window" then
		return WINDOW_MIN, WINDOW_MAX
	end
	return SCALE_MIN, SCALE_MAX
end

local function SetScale(percent)
	local name = S.selected
	local info = name and Kit().Describe(name)
	percent = tonumber(percent)
	if not (info and percent) or info.noScale then
		MM.Refresh(true)
		return
	end
	local low, high = Range(info)
	percent = math.max(low, math.min(high, Rounded(percent / SCALE_STEP) * SCALE_STEP))
	ns.SetMoverScale({ frame = name }, percent)
	MM.Refresh(true)
end

local GROUP_ACTIONS = {
	{ "Align left", "left", "Lines up their left edges with the one furthest left." },
	{ "Align right", "right", "Lines up their right edges with the one furthest right." },
	{ "Align top", "top", "Lines up their top edges with the highest one." },
	{ "Align bottom", "bottom", "Lines up their bottom edges with the lowest one." },
	{ "Centre horizontally", "middleX", "Puts their middles on one up and down line, halfway across the space they cover together." },
	{ "Centre vertically", "middleY", "Puts their middles on one level line, halfway up the space they cover together." },
	{ "Distribute across", "x", "Keeps the two outer frames where they are and makes the gaps between them all the same, in their order across the screen. "
		.. "Needs three or more." },
	{ "Distribute down", "y", "Keeps the top and bottom frames where they are and makes the gaps between them all the same, in their order down the screen. "
		.. "Needs three or more." },
}

local function BuildGroup(panel)
	local body = Make("Frame", panel)
	body:SetAllPoints(panel)
	body:Hide()
	ui.groupBody, ui.spread = body, {}
	for index, action in ipairs(GROUP_ACTIONS) do
		local button, label = Button(body, action[1], GROUP_BUTTON, function()
			Arrange(action[2])
		end, nil, function()
			return action[1], action[3] .. " Undo takes it back in one step."
		end)
		local column, row = (index - 1) % 2, math.floor((index - 1) / 2)
		button:SetPoint("TOPLEFT", body, "TOPLEFT", 12 + column * (GROUP_BUTTON + 8), -36 - row * GROUP_ROW)
		if action[2] == "x" or action[2] == "y" then
			ui.spread[#ui.spread + 1] = label
		end
	end
	local reset = Button(body, "Reset these", GROUP_BUTTON, ResetThese, nil, function()
		return "Reset these", "Puts each selected frame you moved back where the game has it; hidden frames, frames not on screen now and frames the game "
			.. "places stay put. Undo takes them all back in one step."
	end)
	reset:SetPoint("TOPLEFT", body, "TOPLEFT", 12, -36 - 4 * GROUP_ROW)
	local hide
	hide, ui.groupHide = Button(body, "Hide these", GROUP_BUTTON, HideThese, nil, function()
		if ui.groupHideText == "Show these" then
			return "Show these", "Shows every selected frame again that a tick on the Hidden frames page hides."
		end
		return "Hide these", "Hides every selected frame that has a row on the Hidden frames page, as a tick there does. The Hidden group of the frame list "
			.. "shows each one again with its eye."
	end)
	hide:SetPoint("TOPLEFT", body, "TOPLEFT", 12 + GROUP_BUTTON + 8, -36 - 4 * GROUP_ROW)
	ui.groupHideButton = hide
	ui.groupNote = Text(body, "GameFontHighlightSmall", "text-dim")
	ui.groupNote:SetPoint("TOPLEFT", body, "TOPLEFT", 12, -40 - 5 * GROUP_ROW)
	ui.groupNote:SetWidth(GROUP_W - 24)
end

local function BuildInspector()
	local panel = Make("Frame")
	panel:SetFrameStrata("FULLSCREEN_DIALOG")
	panel:SetFrameLevel(20)
	panel:SetSize(SIDE_W, SIDE_H)
	panel:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -16, -64)
	panel:EnableMouse(true)
	Surface(panel, "card")
	ui.side = panel
	ui.sideTitle = Text(panel, "GameFontNormal", "text")
	ui.sideTitle:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -10)
	ui.sideTitle:SetWidth(SIDE_W - 24)
	ui.sideNone = Text(panel, "GameFontHighlightSmall", "text-dim")
	ui.sideNone:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -38)
	ui.sideNone:SetWidth(SIDE_W - 24)
	ui.sideNone:SetText("Select a frame. Drag across empty space to select every box it touches, Shift to add them, Ctrl to take them away. "
		.. "Shift or Ctrl and click a box adds it or takes it away. Ctrl-A selects every box that can move.")
	local body = Make("Frame", panel)
	body:SetAllPoints(panel)
	ui.sideBody = body
	local function Label(text, x, y)
		local label = Text(body, "GameFontHighlightSmall", "text-dim")
		label:SetPoint("TOPLEFT", body, "TOPLEFT", x, y)
		label:SetText(text)
		return label
	end
	Label("X", 12, -36)
	ui.x = Field(body, 64, function(text)
		local value = tonumber(text)
		if value then
			Place(value, nil)
		end
	end)
	ui.x:SetPoint("TOPLEFT", body, "TOPLEFT", 34, -32)
	Label("Y", 112, -36)
	ui.y = Field(body, 64, function(text)
		local value = tonumber(text)
		if value then
			Place(nil, value)
		end
	end)
	ui.y:SetPoint("TOPLEFT", body, "TOPLEFT", 134, -32)
	Label("Scale", 12, -70)
	local track = Make("Frame", body)
	track:SetSize(TRACK_W, 20)
	track:SetPoint("TOPLEFT", body, "TOPLEFT", 76, -68)
	track:EnableMouse(true)
	local groove = Fill(track, "BACKGROUND", "raised")
	groove:SetPoint("LEFT", track, "LEFT", 0, 0)
	groove:SetSize(TRACK_W, 4)
	local bar = Fill(track, "ARTWORK", "accent")
	bar:SetPoint("LEFT", track, "LEFT", 0, 0)
	bar:SetSize(1, 4)
	ui.track, ui.trackBar = track, bar
	local function FromCursor()
		local x = Kit().Cursor()
		local left = Kit().Rect(track)
		local low, high = Range(S.selected and Kit().Describe(S.selected))
		if x and left then
			SetScale(low + math.max(0, math.min(1, (x - left) / TRACK_W)) * (high - low))
		end
	end
	local function Stop()
		ui.sliding = false
		track:SetScript("OnUpdate", nil)
	end
	track:SetScript("OnMouseDown", function()
		ui.sliding = true
		Try(FromCursor)
		track:SetScript("OnUpdate", function()
			if ui.sliding then
				Try(FromCursor)
			end
		end)
	end)
	track:SetScript("OnMouseUp", Stop)
	track:SetScript("OnHide", Stop)
	ui.scale = Field(body, 48, function(text)
		SetScale((text:gsub("%%", "")))
	end)
	ui.scale:SetPoint("TOPLEFT", body, "TOPLEFT", 164, -66)
	ui.hangLine = Text(body, "GameFontHighlightSmall", "text-dim")
	ui.hangLine:SetPoint("TOPLEFT", body, "TOPLEFT", 12, -98)
	ui.hangLine:SetWidth(SIDE_W - 24)
	ui.hangLine:SetWordWrap(false)
	ui.hangLine:SetText("Hangs on nothing")
	local hangOn, letGo
	hangOn, ui.hangOnLabel = Button(body, "Hang on…", 96, HangPick, nil, HangTip)
	hangOn:SetPoint("TOPLEFT", body, "TOPLEFT", 12, -118)
	letGo, ui.letGoLabel = Button(body, "Let go", 96, Unhang, nil, LetGoTip)
	letGo:SetPoint("TOPLEFT", body, "TOPLEFT", 116, -118)
	local centre = Button(body, "Centre", 96, function()
		if S.selected and Kit().Centre(S.selected) then
			MM.Refresh(true)
		end
	end)
	centre:SetPoint("TOPLEFT", body, "TOPLEFT", 12, -152)
	local reset = Button(body, "Reset", 96, function()
		local name = S.selected
		if name and (Kit().Saved() or {})[name] then
			Kit().Restore(name, nil)
			MM.Refresh(true)
		end
	end)
	reset:SetPoint("TOPLEFT", body, "TOPLEFT", 116, -152)
	ui.hide, ui.hideLabel = Button(body, "Hide frame", 200, function()
		local key = S.selected and ns.HideFrames and ns.HideFrames.Key(S.selected)
		if key then
			ns.HideFrames.Toggle(key)
			Kit().ShowHandle(S.selected)
			MM.Layout()
			MM.Refresh(true)
		end
	end)
	ui.hide:SetPoint("TOPLEFT", body, "TOPLEFT", 12, -186)
	BuildGroup(panel)
end

local function RefreshGroup(count)
	local names, skipped = Movable()
	ui.sideTitle:SetText(("%d frames selected"):format(count))
	for _, label in ipairs(ui.spread) do
		label:SetAlpha(#names >= 3 and 1 or 0.4)
	end
	local H, any, all = ns.HideFrames, false, true
	for _, name in ipairs(Names()) do
		local key = H and H.Key(name)
		if key then
			any, all = true, all and H.Ticked(key)
		end
	end
	ui.groupHideText = any and all and "Show these" or "Hide these"
	ui.groupHide:SetText(ui.groupHideText)
	ui.groupHide:SetAlpha(any and 1 or 0.4)
	ui.groupHideButton:SetShown(H ~= nil)
	local note = "Drag one of them to move them all. The arrow keys move them, Shift ten at a time."
	if #skipped == 1 then
		note = "1 of them stays put: it is hidden, not on screen now or placed by the game."
	elseif #skipped > 1 then
		note = ("%d of them stay put: hidden, not on screen now or placed by the game."):format(#skipped)
	end
	if ui.groupText ~= note then
		ui.groupText = note
		ui.groupNote:SetText(note)
	end
end

function MM.Refresh(force)
	if not (ui.side and S.session) then
		return
	end
	local count = Count()
	local group = count > 1
	if ui.wide ~= group then
		ui.wide = group
		ui.side:SetSize(group and GROUP_W or SIDE_W, group and GROUP_H or SIDE_H)
	end
	ui.groupBody:SetShown(group)
	ui.undoLabel:SetAlpha(#S.undo > 0 and 1 or 0.4)
	ui.redoLabel:SetAlpha(#S.redo > 0 and 1 or 0.4)
	if group then
		ui.sideBody:Hide()
		ui.sideNone:Hide()
		ui.chip:Hide()
		RefreshGroup(count)
		return
	end
	local kit = Kit()
	local name = S.selected
	local info = name and kit.Describe(name)
	local look = name and kit.looks[name]
	ui.sideBody:SetShown(info ~= nil)
	ui.sideNone:SetShown(info == nil)
	ui.sideTitle:SetText(info and info.label or "Inspector")
	local readable = info ~= nil and kit.Readable(name) and look ~= nil and look.shown == true and not look.placedByGame
	local x, y
	if readable then
		x, y = Centre(name)
	end
	if info then
		ui.x:EnableMouse(readable)
		ui.y:EnableMouse(readable)
		if readable and x then
			if force or not ui.x:HasFocus() then
				ui.x:SetText(tostring(Rounded(x)))
			end
			if force or not ui.y:HasFocus() then
				ui.y:SetText(tostring(Rounded(y)))
			end
		else
			ui.x:SetText("Not available")
			ui.y:SetText("Not available")
		end
		local percent = ScaleOf(name)
		if force or not ui.scale:HasFocus() then
			ui.scale:SetText(percent .. "%")
		end
		local low, high = Range(info)
		ui.trackBar:SetWidth(math.max(1, TRACK_W * (percent - low) / (high - low)))
		ui.track:EnableMouse(not info.noScale)
		ui.trackBar:SetShown(not info.noScale)
		local hang, picking = HangOf(name), S.picking ~= nil and S.picking == name
		if picking then
			ui.hangLine:SetText("Click a box to hang it on")
		elseif hang then
			ui.hangLine:SetText(("Hangs on: %s, %s"):format(LabelOf(hang.to), hang.side))
		else
			ui.hangLine:SetText("Hangs on nothing")
		end
		ui.hangOnLabel:SetText(picking and "Stop" or "Hang on…")
		ui.hangOnLabel:SetAlpha((picking or Hangs("Follows", name) == true) and 1 or 0.4)
		ui.letGoLabel:SetAlpha(hang and 1 or 0.4)
	end
	local handle = info and kit.handles[name]
	if handle and readable and x then
		ui.chipText:SetText(("X %d  Y %d"):format(Rounded(x), Rounded(y)))
		ui.chip:SetWidth(ui.chipText:GetStringWidth() + 16)
		ui.chip:ClearAllPoints()
		ui.chip:SetPoint("BOTTOM", handle, "TOP", 0, 4)
		ui.chip:Show()
	else
		ui.chip:Hide()
	end
	local hide = info and ns.HideFrames and ns.HideFrames.Key(name)
	ui.hide:SetShown(hide ~= nil)
	if hide then
		ui.hideLabel:SetText(ns.HideFrames.Ticked(hide) and "Show frame" or "Hide frame")
	end
end

local function GroupOf(info)
	if info.kind == "window" then
		return "Windows"
	elseif info.name:find("^FlatUIBarBlock") then
		return "Action bars"
	elseif info.units then
		return "Unit frames"
	elseif info.own then
		return "Flat UI"
	elseif UNITS[info.name] then
		return "Unit frames"
	elseif BARS[info.name] then
		return "Action bars"
	end
	return "Other"
end

local function Entries()
	local kit = Kit()
	local filter = (ui.search and ui.search:GetText() or ""):lower()
	local names = {}
	for _, info in ipairs(kit.LIST) do
		names[#names + 1] = info.name
	end
	local extra = {}
	for name in pairs(kit.Saved() or {}) do
		if not kit.BY_NAME[name] then
			extra[#extra + 1] = name
		end
	end
	table.sort(extra)
	for _, name in ipairs(extra) do
		names[#names + 1] = name
	end
	local groups = {}
	for _, group in ipairs(GROUPS) do
		groups[group] = {}
	end
	local H, listed = ns.HideFrames, {}
	for _, name in ipairs(names) do
		local info = kit.Describe(name)
		if info and (info.owner == nil or ns.Installed(info.owner)) and (filter == "" or info.label:lower():find(filter, 1, true)) then
			local key = H and H.Key(name)
			local hidden = key ~= nil and H.Hidden(key)
			local list = groups[hidden and "Hidden" or GroupOf(info)]
			list[#list + 1] = { name = name, label = info.label, hide = hidden and key or nil }
			if hidden then
				listed[key] = true
			end
		end
	end
	for _, row in ipairs(H and H.List() or {}) do
		if not listed[row.key] and (filter == "" or row.label:lower():find(filter, 1, true)) then
			groups.Hidden[#groups.Hidden + 1] = { label = row.label, hide = row.key }
		end
	end
	local entries = {}
	for _, group in ipairs(GROUPS) do
		if #groups[group] > 0 then
			entries[#entries + 1] = { head = group }
			for _, entry in ipairs(groups[group]) do
				entries[#entries + 1] = entry
			end
		end
	end
	return entries
end

local function RowCount()
	return math.floor((LIST_H - LIST_TOP - 6) / ROW_H)
end

local function BuildRow(index)
	local row = Make("Frame", ui.list)
	row:SetSize(LIST_W - 12, ROW_H)
	row:SetPoint("TOPLEFT", ui.list, "TOPLEFT", 6, -(LIST_TOP + (index - 1) * ROW_H))
	row:EnableMouse(true)
	row:EnableMouseWheel(true)
	row.back = Fill(row, "BACKGROUND")
	row.back:SetAllPoints(row)
	row.label = Text(row, "GameFontHighlight", "text-dim")
	row.label:SetPoint("LEFT", row, "LEFT", 8, 0)
	row.label:SetWidth(LIST_W - 12 - 44)
	row.eye = Make("Frame", row)
	row.eye:SetSize(14, 14)
	row.eye:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.eye:EnableMouse(true)
	row.icon = row.eye:CreateTexture(nil, "ARTWORK", nil, 0)
	ns.Own[row.icon] = true
	row.icon:SetAllPoints(row.eye)
	ns.PanelNav.Cell(row.icon, "eye")
	row:SetScript("OnEnter", function()
		row.over = true
		MM.Layout()
	end)
	row:SetScript("OnLeave", function()
		row.over = false
		MM.Layout()
	end)
	Released(row, function(mouseButton)
		if mouseButton == "LeftButton" and row.entry and row.entry.name then
			Try(Modified() and MM.Toggle or MM.Select, row.entry.name)
		end
	end)
	Released(row.eye, function(mouseButton)
		local name = row.entry and row.entry.name
		local hide = row.entry and row.entry.hide
		if mouseButton == "LeftButton" and hide then
			Try(ns.HideFrames.Set, hide, false)
			if name then
				Try(Kit().ShowHandle, name)
			end
			MM.Layout()
			MM.Refresh(true)
		elseif mouseButton == "LeftButton" and name then
			S.hidden[name] = not S.hidden[name] or nil
			Try(Kit().ShowHandle, name)
			MM.Layout()
			MM.Refresh(true)
		end
	end)
	row:SetScript("OnMouseWheel", function(_, delta)
		MM.Scroll(delta > 0 and -3 or 3)
	end)
	ui.rows[index] = row
	return row
end

function MM.Scroll(by)
	S.offset = (S.offset or 0) + by
	MM.Layout()
end

function MM.Layout()
	if not ui.list then
		return
	end
	ui.entries = Entries()
	local count = RowCount()
	S.offset = math.max(0, math.min(math.max(0, #ui.entries - count), S.offset or 0))
	local L = Look()
	for index = 1, count do
		local row = ui.rows[index] or BuildRow(index)
		local entry = ui.entries[S.offset + index]
		row.entry = entry
		row:SetShown(entry ~= nil)
		if entry then
			row.label:SetText(entry.head or entry.label)
			if entry.head then
				row.back:SetColorTexture(0, 0, 0, 0)
				row.label:SetTextColor(L.Colour("text-faint"))
			else
				local chosen = entry.name ~= nil and S.chosen[entry.name] == true
				local fill = chosen and "raised" or row.over and "hover" or nil
				if fill then
					L.Solid(row.back, fill)
				else
					row.back:SetColorTexture(0, 0, 0, 0)
				end
				row.label:SetTextColor(L.Colour(chosen and "text" or "text-dim"))
				row.icon:SetVertexColor(L.Colour("text-dim"))
				row.icon:SetAlpha((entry.hide or (entry.name and S.hidden[entry.name])) and 0.35 or 1)
			end
			row.eye:SetShown(entry.name ~= nil or entry.hide ~= nil)
		end
	end
	ui.empty:SetShown(#ui.entries == 0)
end

local function BuildList()
	local panel = Make("Frame")
	panel:SetFrameStrata("FULLSCREEN_DIALOG")
	panel:SetFrameLevel(20)
	panel:SetSize(LIST_W, LIST_H)
	panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -64)
	panel:EnableMouse(true)
	panel:EnableMouseWheel(true)
	panel:SetScript("OnMouseWheel", function(_, delta)
		MM.Scroll(delta > 0 and -3 or 3)
	end)
	Surface(panel, "card")
	ui.list = panel
	local title = Text(panel, "GameFontNormal", "text")
	title:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -10)
	title:SetText("Frames")
	ui.search = Field(panel, LIST_W - 24, nil)
	ui.search:SetHeight(22)
	ui.search:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -34)
	ui.search:SetScript("OnTextChanged", function()
		S.offset = 0
		MM.Layout()
	end)
	ui.hint = Text(panel, "GameFontHighlightSmall", "text-faint")
	ui.hint:SetPoint("TOPLEFT", ui.search, "TOPLEFT", 8, -5)
	ui.hint:SetText("Find a frame")
	ui.search:SetScript("OnEditFocusGained", function()
		ui.hint:Hide()
	end)
	ui.search:SetScript("OnEditFocusLost", function(self)
		ui.hint:SetShown(self:GetText() == "")
	end)
	ui.empty = Text(panel, "GameFontHighlightSmall", "text-dim")
	ui.empty:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -(LIST_TOP + 6))
	ui.empty:SetText("No frames.")
end

local GRID_CHOICES = { { "off", "Off", "No grid behind the frames." }, { "dim", "Dim", "A faint grid behind the frames, the middle of the screen marked." },
	{ "bright", "Bright", "A brighter grid behind the frames, the middle of the screen marked." } }

local function UndoSteps(list)
	local count, group = 0, nil
	for _, step in ipairs(list or S.undo) do
		if not (step[3] ~= nil and step[3] == group) then
			count = count + 1
		end
		group = step[3]
	end
	return count
end

local TIPS = {
	snap = function(on)
		return on and "Snap: On" or "Snap: Off", "A dragged box snaps to the middle of the screen and to the other boxes. Click to turn it "
			.. (on and "off." or "on.")
	end,
	samples = function(on)
		return on and "Samples: On" or "Samples: Off", "Test mode: frames that are hidden until a fight, a target or a group show samples in their "
			.. "boxes while you place them."
	end,
	list = function()
		return "Frame list", "Shows or hides the list of frames at the left. Click a name to choose its frame, Shift or Ctrl and click to add it or take it away. "
			.. "Drag across empty space to select every box it touches, Shift to add them, Ctrl to take them away; Ctrl-A selects every box that can move, "
			.. "and Escape lets them go. The arrow keys move what is selected, Shift ten at a time."
	end,
	undo = function()
		local count, again = UndoSteps(), UndoSteps(S.redo)
		local redo = again > 0 and (" %d to redo."):format(again) or ""
		if count == 0 then
			return "Undo", "Nothing to undo yet. Ctrl-Z does the same." .. redo
		end
		return "Undo", ("Puts back the last change, %d to undo. Ctrl-Z does the same."):format(count) .. redo
	end,
	redo = function()
		local again = UndoSteps(S.redo)
		if again == 0 then
			return "Redo", "Nothing to redo. Redo puts back what Undo took away. Ctrl-Y does the same."
		end
		return "Redo", ("Puts back what Undo took away, %d to redo. Ctrl-Y does the same."):format(again)
	end,
	done = function()
		return "Done", "Ends the session and keeps the changes. Escape asks first."
	end,
}

local function PaintSegments()
	local L = Look()
	for _, segment in ipairs(ui.segments or {}) do
		local chosen = L.Get("grid") == segment.id
		local hover = segment.hover == true and not chosen
		L.Backing(segment.outline, chosen and "accent" or hover and "hover" or "card", chosen and 0.18 or 1, chosen and "accent" or "line")
		segment.label:SetTextColor(L.Colour((chosen or hover) and "text" or "text-dim"))
	end
end

local function SnapOn()
	return ns.Get("movers.snap") == "middle" or Look().Get("snapFrames") == "on"
end

local function PaintSwitch(on, hover, back, knob, track, place)
	local L = Look()
	if hover then
		L.Solid(back, on and "accent-hover" or "hover")
	else
		L.Solid(back, on and "accent" or "raised")
	end
	L.Solid(knob, on and "on-accent" or "text-dim")
	if place then
		place(on)
	else
		knob:ClearAllPoints()
		knob:SetPoint("LEFT", track, "LEFT", on and 18 or 2, 0)
	end
end

local function SwitchClick(on)
	local kit = ns.PanelKit
	if type(kit) == "table" and type(kit.SwitchClick) == "function" then
		kit.SwitchClick(on == true)
	end
end

local function PaintToggle()
	PaintSwitch(SnapOn(), ui.snapHover, ui.trackBack, ui.knob, ui.toggle, ui.placeSnap)
end

local function SamplesOn()
	local test = ns.TestMode
	return type(test) == "table" and test.Source() ~= nil
end

local function PaintSamples()
	PaintSwitch(SamplesOn(), ui.samplesHover, ui.samplesBack, ui.samplesKnob, ui.samples, ui.placeSamples)
end

function MM.TestChanged()
	if ui.samples then
		PaintSamples()
	end
end

local function BuildToolbar()
	local bar = Make("Frame")
	bar:SetFrameStrata("FULLSCREEN_DIALOG")
	bar:SetFrameLevel(20)
	bar:SetSize(BAR_W, BAR_H)
	bar:SetPoint("TOP", UIParent, "TOP", 0, -8)
	bar:EnableMouse(true)
	Surface(bar, "card")
	ui.bar = bar
	bar:SetScript("OnHide", function()
		ui.snapHover, ui.samplesHover = nil, nil
		for _, entry in ipairs(ui.segments or {}) do
			entry.hover = nil
		end
		if ui.samplesKnob then
			PaintSegments()
			PaintToggle()
			PaintSamples()
		end
	end)
	local title = Text(bar, "GameFontNormal", "text")
	title:SetPoint("LEFT", bar, "LEFT", 12, 0)
	title:SetText("Movers")
	local group = Make("Frame", bar)
	group:SetSize(150, 24)
	group:SetPoint("LEFT", bar, "LEFT", 76, 0)
	ui.segments = {}
	for index, choice in ipairs(GRID_CHOICES) do
		local segment = Make("Frame", group)
		segment:SetSize(50, 24)
		segment:SetPoint("LEFT", group, "LEFT", (index - 1) * 50, 0)
		segment:EnableMouse(true)
		local entry = { id = choice[1], outline = ns.Outline(segment, segment, true) }
		entry.label = Text(segment, "GameFontHighlight", "text-dim", "CENTER")
		entry.label:SetPoint("CENTER", segment, "CENTER", 0, 0)
		entry.label:SetText(choice[2])
		Released(segment, function(mouseButton)
			if mouseButton == "LeftButton" then
				Try(ns.Set, "panel.grid", choice[1])
				MM.DrawGrid()
				PaintSegments()
			end
		end)
		Tipped(segment, function()
			return "Grid: " .. choice[2], choice[3] .. " Kept for your account."
		end, function(over)
			entry.hover = over
			PaintSegments()
		end)
		ui.segments[index] = entry
	end
	Painted(PaintSegments)
	local snap = Text(bar, "GameFontHighlightSmall", "text-dim")
	snap:SetPoint("LEFT", bar, "LEFT", 238, 0)
	snap:SetText("Snap")
	local toggle = Make("Frame", bar)
	toggle:SetSize(32, 16)
	toggle:SetPoint("LEFT", bar, "LEFT", 274, 0)
	toggle:EnableMouse(true)
	ui.toggle = toggle
	ui.trackBack = Fill(toggle, "BACKGROUND")
	ui.trackBack:SetAllPoints(toggle)
	ui.knob = Fill(toggle, "ARTWORK")
	ui.knob:SetSize(12, 12)
	local kit = ns.PanelKit
	local slider = type(kit) == "table" and type(kit.Slider) == "function" and kit.Slider or nil
	ui.placeSnap = slider and slider(ui.knob, toggle, toggle) or nil
	Released(toggle, function(mouseButton)
		if mouseButton == "LeftButton" then
			local on = SnapOn()
			Try(ns.Set, "movers.snap", on and "off" or "middle")
			Try(ns.Set, "panel.snapFrames", on and "off" or "on")
			PaintToggle()
			SwitchClick(SnapOn())
			ShowTip(toggle, function()
				return TIPS.snap(SnapOn())
			end)
		end
	end)
	Tipped(toggle, function()
		return TIPS.snap(SnapOn())
	end, function(over)
		ui.snapHover = over
		PaintToggle()
	end)
	Painted(PaintToggle)
	local samplesText = Text(bar, "GameFontHighlightSmall", "text-dim")
	samplesText:SetPoint("LEFT", bar, "LEFT", 318, 0)
	samplesText:SetText("Samples")
	local samples = Make("Frame", bar)
	samples:SetSize(32, 16)
	samples:SetPoint("LEFT", bar, "LEFT", 368, 0)
	samples:EnableMouse(true)
	ui.samples = samples
	ui.samplesBack = Fill(samples, "BACKGROUND")
	ui.samplesBack:SetAllPoints(samples)
	ui.samplesKnob = Fill(samples, "ARTWORK")
	ui.samplesKnob:SetSize(12, 12)
	ui.placeSamples = slider and slider(ui.samplesKnob, samples, samples) or nil
	Released(samples, function(mouseButton)
		if mouseButton == "LeftButton" and type(ns.TestMode) == "table" then
			local ok, err = pcall(ns.TestMode.Toggle, "movers")
			if not ok then
				geterrorhandler()(err)
			end
			PaintSamples()
			SwitchClick(SamplesOn())
		end
	end)
	Tipped(samples, function()
		return TIPS.samples(SamplesOn())
	end, function(over)
		ui.samplesHover = over
		PaintSamples()
	end)
	Painted(PaintSamples)
	local listButton = Button(bar, "Frame list", 80, function()
		S.list = not S.list
		ui.list:SetShown(S.list)
		if S.list then
			MM.Layout()
		end
	end, nil, TIPS.list)
	listButton:SetPoint("LEFT", bar, "LEFT", 412, 0)
	ui.undo, ui.undoLabel = Button(bar, "Undo", 64, function()
		MM.Undo()
		ShowTip(ui.undo, TIPS.undo)
	end, nil, TIPS.undo)
	ui.undo:SetPoint("LEFT", bar, "LEFT", 500, 0)
	ui.redo, ui.redoLabel = Button(bar, "Redo", 64, function()
		MM.Redo()
		ShowTip(ui.redo, TIPS.redo)
	end, nil, TIPS.redo)
	ui.redo:SetPoint("LEFT", bar, "LEFT", 572, 0)
	local done = Button(bar, "Done", 70, function()
		Kit().Close()
	end, true, TIPS.done)
	done:SetPoint("LEFT", bar, "LEFT", 644, 0)
end

local function BuildAsk()
	local shade = Make("Frame")
	shade:SetFrameStrata("FULLSCREEN_DIALOG")
	shade:SetFrameLevel(40)
	shade:SetAllPoints(UIParent)
	shade:EnableMouse(true)
	local back = shade:CreateTexture(nil, "BACKGROUND", nil, 0)
	ns.Own[back] = true
	back:SetAllPoints(shade)
	back:SetColorTexture(0, 0, 0, 0.5)
	shade:Hide()
	local box = Make("Frame", shade)
	box:SetFrameLevel(50)
	box:SetSize(400, 140)
	box:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	box:EnableMouse(true)
	Surface(box, "card", "line-strong")
	local title = Text(box, "GameFontNormal", "text")
	title:SetPoint("TOPLEFT", box, "TOPLEFT", 20, -20)
	title:SetText("Keep your changes?")
	ui.askText = Text(box, "GameFontHighlight", "text-dim")
	ui.askText:SetPoint("TOPLEFT", box, "TOPLEFT", 20, -48)
	ui.askText:SetWidth(360)
	local keepMoving = Button(box, "Keep moving", 100, function()
		shade:Hide()
	end)
	keepMoving:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 20, 20)
	local discard = Button(box, "Discard", 88, function()
		shade:Hide()
		MM.Discard()
		Kit().Close()
	end)
	discard:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -116, 20)
	local keep = Button(box, "Keep", 88, function()
		shade:Hide()
		Kit().Close()
	end, true)
	keep:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -20, 20)
	ui.ask = shade
end

function MM.Request()
	local names = Differing()
	if #names == 0 then
		Kit().Close()
		return
	end
	if not ui.ask then
		BuildAsk()
	end
	ui.askText:SetText(#names == 1 and "1 frame moved." or ("%d frames moved."):format(#names))
	ui.ask:Show()
end

local function ButtonHeld()
	if type(IsMouseButtonDown) ~= "function" then
		return true
	end
	local ok, down = pcall(IsMouseButtonDown, "LeftButton")
	return not ok or ns.IsSecret(down) or down ~= false
end

local function Swept(sweep)
	local kit, hits = Kit(), {}
	for name, handle in pairs(kit.handles) do
		local look = kit.looks[name]
		if look and look.shown and not look.placedByGame then
			local left, bottom, width, height = kit.Rect(handle)
			if left and left < sweep.right and left + width > sweep.left and bottom < sweep.top and bottom + height > sweep.bottom then
				hits[name] = true
			end
		end
	end
	local was = sweep.hits
	sweep.hits = hits
	for name in pairs(was) do
		if not hits[name] then
			MM.Paint(name)
		end
	end
	for name in pairs(hits) do
		if not was[name] then
			MM.Paint(name)
		end
	end
end

local function SweepEnd(cancel)
	local sweep = S.sweep
	S.sweep = nil
	if ui.screen then
		ui.screen:SetScript("OnUpdate", nil)
	end
	if ui.sweep then
		ui.sweep:Hide()
	end
	if not sweep then
		return
	end
	for name in pairs(sweep.hits) do
		MM.Paint(name)
	end
	for name in pairs(S.chosen) do
		MM.Paint(name)
	end
	if cancel == true or (not sweep.moved and sweep.mode ~= "set") then
		return
	end
	local set = {}
	if sweep.mode ~= "set" then
		for name in pairs(S.chosen) do
			set[name] = true
		end
	end
	if sweep.moved then
		for name in pairs(sweep.hits) do
			set[name] = sweep.mode ~= "take" or nil
		end
	end
	MM.Choose(set)
end

local function SweepStep()
	local sweep = S.sweep
	if not sweep then
		ui.screen:SetScript("OnUpdate", nil)
		return
	end
	if not ButtonHeld() then
		Try(SweepEnd)
		return
	end
	local x, y = Kit().Cursor()
	if not x then
		return
	end
	if not sweep.moved then
		if math.abs(x - sweep.x) < SWEEP_MIN and math.abs(y - sweep.y) < SWEEP_MIN then
			return
		end
		sweep.moved = true
		for name in pairs(S.chosen) do
			MM.Paint(name)
		end
	end
	local left, right = math.min(x, sweep.x), math.max(x, sweep.x)
	local bottom, top = math.min(y, sweep.y), math.max(y, sweep.y)
	if sweep.left == left and sweep.right == right and sweep.bottom == bottom and sweep.top == top then
		return
	end
	sweep.left, sweep.right, sweep.bottom, sweep.top = left, right, bottom, top
	ui.sweep:ClearAllPoints()
	ui.sweep:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, bottom)
	ui.sweep:SetSize(math.max(1, right - left), math.max(1, top - bottom))
	ui.sweep:Show()
	Swept(sweep)
end

local function SweepStart()
	SweepEnd(true)
	local x, y = Kit().Cursor()
	if not x then
		return
	end
	for _, field in ipairs({ ui.x, ui.y, ui.scale, ui.search }) do
		field:ClearFocus()
	end
	S.sweep = { x = x, y = y, hits = {}, mode = Held(IsShiftKeyDown) and "add" or Held(IsControlKeyDown) and "take" or "set" }
	ui.screen:SetScript("OnUpdate", function()
		Try(SweepStep)
	end)
end

local function BuildSweep()
	local screen = ui.screen
	screen:EnableMouse(true)
	screen:SetScript("OnMouseDown", function(_, mouseButton)
		if S.picking ~= nil then
			if mouseButton == "RightButton" then
				Try(MM.StopPicking)
			end
		elseif mouseButton == "LeftButton" then
			Try(SweepStart)
		end
	end)
	screen:SetScript("OnMouseUp", function(_, mouseButton)
		if mouseButton == "LeftButton" and S.sweep then
			Try(SweepEnd)
		end
	end)
	screen:SetScript("OnHide", function()
		if S.sweep then
			SweepEnd(true)
		end
	end)
	local frame = Make("Frame")
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetFrameLevel(4)
	local outline = ns.Outline(frame, frame, true)
	ns.SetOutlineThickness(outline, 1)
	Painted(function()
		local r, g, b = Look().Colour("accent")
		ns.SetOutlineColour(outline, r, g, b)
		ns.SetOutlineAlpha(outline, 1)
		ns.SetOutlineFill(outline, r, g, b, SWEEP_FILL)
	end)
	frame:Hide()
	ui.sweep = frame
end

local function SelectAll()
	local kit, set = Kit(), {}
	for name in pairs(kit.handles) do
		local look = kit.looks[name]
		if look and look.shown and not look.placedByGame and not S.hidden[name] then
			set[name] = true
		end
	end
	MM.Choose(set)
end

local function BuildKeys()
	local keys = Make("Frame")
	keys:SetFrameStrata("FULLSCREEN_DIALOG")
	keys:SetFrameLevel(1)
	keys:SetScript("OnKeyDown", function(self, key)
		local handled = false
		if key == "ESCAPE" then
			handled = true
			local cancelled = false
			if ns.BarBlockGripCancel then
				Try(function()
					cancelled = ns.BarBlockGripCancel()
				end)
			end
			if cancelled then
				handled = true
			elseif ui.ask and ui.ask:IsShown() then
				ui.ask:Hide()
			elseif S.picking ~= nil then
				Try(MM.StopPicking)
			elseif S.sweep then
				Try(SweepEnd, true)
			elseif next(S.chosen) then
				Try(MM.Select, nil)
			else
				Try(MM.Request)
			end
		elseif (key == "Y" or (key == "Z" and type(IsShiftKeyDown) == "function" and IsShiftKeyDown())) and type(IsControlKeyDown) == "function"
			and IsControlKeyDown() and not (ui.ask and ui.ask:IsShown()) then
			handled = true
			Try(MM.Redo)
		elseif key == "Z" and type(IsControlKeyDown) == "function" and IsControlKeyDown() and not (ui.ask and ui.ask:IsShown()) then
			handled = true
			Try(MM.Undo)
		elseif key == "A" and type(IsControlKeyDown) == "function" and IsControlKeyDown() and not (ui.ask and ui.ask:IsShown()) then
			handled = true
			Try(SelectAll)
		elseif ARROWS[key] and next(S.chosen) and not (ui.ask and ui.ask:IsShown()) then
			local step = type(IsShiftKeyDown) == "function" and IsShiftKeyDown() and SHIFT_STEP or 1
			Try(function()
				handled = Nudge(ARROWS[key][1] * step, ARROWS[key][2] * step)
			end)
		end
		self:SetPropagateKeyboardInput(not handled)
	end)
	ui.keys = keys
end

local function BuildChip()
	local chip = Make("Frame")
	chip:SetFrameStrata("FULLSCREEN_DIALOG")
	chip:SetFrameLevel(5)
	chip:SetSize(100, 18)
	local outline = ns.Outline(chip, chip, true)
	Painted(function()
		Look().Backing(outline, "accent", 0.18, "accent")
	end)
	ui.chip = chip
	ui.chipText = Text(chip, "GameFontHighlightSmall", "text", "CENTER")
	ui.chipText:SetPoint("CENTER", chip, "CENTER", 0, 0)
	chip:Hide()
end

local function Build()
	ui.screen = Make("Frame")
	ui.screen:SetFrameStrata("BACKGROUND")
	ui.screen:SetAllPoints(UIParent)
	local dim = ui.screen:CreateTexture(nil, "BACKGROUND", nil, 0)
	ns.Own[dim] = true
	dim:SetAllPoints(ui.screen)
	dim:SetColorTexture(0, 0, 0, 0.4)
	BuildToolbar()
	BuildList()
	BuildInspector()
	BuildChip()
	BuildSweep()
	BuildKeys()
end

local function Tick(_, elapsed)
	ui.clock = (ui.clock or 0) + elapsed
	if ui.clock < 0.1 then
		return
	end
	ui.clock = 0
	Try(MM.Refresh, false)
	Try(MM.Front, S.hover)
	ui.listClock = (ui.listClock or 0) + 1
	if ui.listClock >= 3 and S.list then
		ui.listClock = 0
		Try(MM.Layout)
	end
end

local function Show()
	if not ui.screen then
		Build()
	end
	for _, fn in ipairs(ui.paints) do
		fn()
	end
	ui.gridKey = nil
	MM.DrawGrid()
	ui.screen:Show()
	ui.bar:Show()
	ui.list:SetShown(S.list)
	ui.side:Show()
	ui.keys:EnableKeyboard(true)
	ui.keys:Show()
	ui.bar:SetScript("OnUpdate", Tick)
	MM.Layout()
	MM.Refresh(true)
end

local function Unchoose()
	local was = S.chosen
	S.chosen, S.selected, S.press, S.burst, S.told, S.picking = {}, nil, nil, nil, nil, nil
	for name in pairs(was) do
		MM.Paint(name)
	end
end

local function HideAll()
	if not ui.screen then
		return
	end
	ui.bar:SetScript("OnUpdate", nil)
	S.picking = nil
	SweepEnd(true)
	LetGo()
	ns.MoversSnap.Hide()
	ui.sliding = false
	ui.keys:EnableKeyboard(false)
	for _, name in ipairs({ "screen", "bar", "list", "side", "chip", "front", "keys", "ask", "sweep" }) do
		if ui[name] then
			ui[name]:Hide()
		end
	end
end

function MM.Opened(source)
	local kit = Kit()
	S.source = source
	if not (S.paused and S.session) then
		S.session = true
		S.snapshot = CopyAll(kit.Saved())
		S.last = CopyAll(kit.Saved())
		S.undo, S.redo, S.hidden, S.hover, S.offset = {}, {}, {}, nil, 0
		S.panel = false
		Unchoose()
	end
	if type(ns.PanelShown) == "function" and ns.PanelShown() then
		S.panel = true
		S.panelMode = type(ns.PanelMode) == "function" and ns.PanelMode() or nil
		ns.PanelKit.Hide()
	end
	S.paused = nil
	Show()
end

function MM.Ready()
	MM.Layout()
	MM.Refresh(true)
end

function MM.Closed()
	HideAll()
	if S.paused then
		return
	end
	S.session = false
	S.snapshot, S.last, S.undo, S.redo, S.hidden, S.hover = {}, {}, {}, {}, {}, nil
	Unchoose()
	if S.panel then
		S.panel = false
		local mode = S.panelMode
		S.panelMode = nil
		if type(ns.PanelShown) == "function" and not ns.PanelShown() then
			if mode and ns.OpenPanelMode then
				ns.OpenPanelMode(mode)
			else
				ns.OpenPanel()
			end
		end
	end
	local test = ns.TestMode
	if type(test) == "table" and test.Source() == "movers" then
		if type(ns.PanelShown) == "function" and ns.PanelShown() then
			test.Pass("panel")
		else
			test.Off("movers")
		end
	end
end

function MM.Pause()
	if S.session then
		S.paused = true
	end
end

function MM.Abandon()
	if S.paused then
		S.paused = nil
		MM.Closed()
	end
end

function MM.Holding()
	return S.session == true and S.panel == true
end

function MM.Resume()
	if not (S.paused and S.session) then
		return nil
	end
	return S.source == "editmode" and "slash" or S.source or "slash"
end

function MM.State()
	return S, ui
end
