local _, ns = ...

local WL = ns.Warlock
local Pk = { rows = {}, offRows = {}, drag = nil }
WL.Picker = Pk

local K = {
	NAME = "FlatUIWarlockSpells", W = 300, PAD = 8, BAR = 24, ROW = 22, ICON = 16, BOX = 14, GRIP = 12, ARROW = 16, HEAD = 18, FOOT = 46, RULE = 9,
	TITLE = "DoT priority", ON = "On the panel", OFF = "Not on the panel", NONE_ON = "No spell on the panel: tick one below.", NONE_OFF = "Every spell you know is on the panel.",
	RESET = "Put back the Affliction order", FOOT_LINE = "Changes apply at once and are kept for this character.",
	UP = { "Move up", "Shift-click: to the top of the list." }, DOWN = { "Move down", "Shift-click: to the bottom of the list." },
	GRIP_TIP = { "Drag to move", "Press here and drag the row to its new place." }, CLOSE_TIP = "Close",
	DIM = { 0.66, 0.68, 0.62 }, ACCENT = { 1, 0.82, 0 }, LINE = { 1, 0.82, 0, 0.9 }, WHITE = "Interface\\Buttons\\WHITE8X8", CROP = 0.08,
}
Pk.K = K

local function Own(object)
	ns.Own[object] = true
	return object
end

local function Try(object, method, ...)
	local fn = object and object[method]
	if type(fn) ~= "function" then
		return false
	end
	return pcall(fn, object, ...)
end

local function Colour(path, r, g, b)
	if type(ns.WindowColour) == "function" then
		local ok, cr, cg, cb = pcall(ns.WindowColour, path)
		if ok and ns.Finite(cr) and ns.Finite(cg) and ns.Finite(cb) then
			return cr, cg, cb
		end
	end
	return r, g, b
end

local function Text(parent, font, justify)
	local text = ns.OwnText(parent, "OVERLAY", font or "GameFontHighlightSmall")
	if not text then
		error("no font string", 0)
	end
	text:SetJustifyH(justify or "LEFT")
	Try(text, "SetWordWrap", false)
	return text
end

local function Fill(parent, layer, r, g, b, a)
	local texture = Own(parent:CreateTexture(nil, layer or "BACKGROUND"))
	texture:SetColorTexture(r, g, b, a or 1)
	return texture
end

local function Edges(frame, r, g, b, a)
	local list = {}
	for index, side in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 }, { "TOPLEFT", "BOTTOMLEFT", 1, nil },
		{ "TOPRIGHT", "BOTTOMRIGHT", 1, nil } }) do
		local edge = Fill(frame, "BORDER", r, g, b, a)
		edge:SetPoint(side[1], frame, side[1], 0, 0)
		edge:SetPoint(side[2], frame, side[2], 0, 0)
		if side[3] then
			edge:SetWidth(side[3])
		else
			edge:SetHeight(side[4])
		end
		list[index] = edge
	end
	return list
end

local function Tip(owner, title, line)
	local tip = GameTooltip
	if not tip then
		return
	end
	Try(tip, "SetOwner", owner, "ANCHOR_RIGHT")
	Try(tip, "SetText", title, 1, 1, 1)
	if line then
		Try(tip, "AddLine", line, K.DIM[1], K.DIM[2], K.DIM[3], true)
	end
	Try(tip, "Show")
end

local function Untip()
	if GameTooltip then
		Try(GameTooltip, "Hide")
	end
end

local function Button(parent, width, height)
	local button = Own(CreateFrame("Button", nil, parent))
	button:SetSize(width, height)
	Try(button, "RegisterForClicks", "LeftButtonUp")
	local hover = Own(button:CreateTexture(nil, "HIGHLIGHT"))
	hover:SetAllPoints(button)
	hover:SetColorTexture(1, 1, 1, 0.12)
	return button
end

local function Shifted()
	return type(IsShiftKeyDown) == "function" and WL.Ask(IsShiftKeyDown) == true
end

function Pk.Arrow(parent, up)
	local button = Button(parent, K.ARROW, K.ARROW)
	local glyph = Text(button, "GameFontHighlightSmall", "CENTER")
	glyph:SetPoint("CENTER", button, "CENTER", 0, 0)
	glyph:SetText(up and "^" or "v")
	return button
end

function Pk.MakeRow(index, on)
	local list = on and Pk.rows or Pk.offRows
	local row = list[index]
	if row then
		return row
	end
	local frame = Own(CreateFrame("Frame", nil, Pk.frame))
	frame:SetSize(K.W - 2 * K.PAD, K.ROW)
	row = { frame = frame, on = on, index = index }
	row.hover = Fill(frame, "BACKGROUND", 1, 1, 1, 0)
	row.hover:SetAllPoints(frame)
	local x = 0
	if on then
		local grip = Button(frame, K.GRIP, K.ROW)
		grip:SetPoint("LEFT", frame, "LEFT", 0, 0)
		for n = 1, 3 do
			local line = Fill(grip, "ARTWORK", 1, 1, 1, 0.5)
			line:SetSize(8, 1)
			line:SetPoint("CENTER", grip, "CENTER", 0, (n - 2) * 3)
		end
		grip:SetScript("OnMouseDown", function()
			Pk.DragStart(row)
		end)
		grip:SetScript("OnMouseUp", function()
			Pk.DragEnd()
		end)
		grip:SetScript("OnEnter", function()
			Tip(grip, K.GRIP_TIP[1], K.GRIP_TIP[2])
		end)
		grip:SetScript("OnLeave", Untip)
		row.grip = grip
		x = K.GRIP + 4
	else
		x = K.GRIP + 4
	end
	local box = Button(frame, K.BOX, K.BOX)
	box:SetPoint("LEFT", frame, "LEFT", x, 0)
	Fill(box, "BACKGROUND", 0, 0, 0, 0.6):SetAllPoints(box)
	Edges(box, 1, 1, 1, 0.5)
	local tick = Fill(box, "ARTWORK", K.ACCENT[1], K.ACCENT[2], K.ACCENT[3], 1)
	tick:SetPoint("TOPLEFT", box, "TOPLEFT", 3, -3)
	tick:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -3, 3)
	row.box, row.tick = box, tick
	box:SetScript("OnClick", function()
		Pk.Check(row)
	end)
	x = x + K.BOX + 6
	local icon = Own(frame:CreateTexture(nil, "ARTWORK"))
	icon:SetSize(K.ICON, K.ICON)
	icon:SetPoint("LEFT", frame, "LEFT", x, 0)
	icon:SetTexCoord(K.CROP, 1 - K.CROP, K.CROP, 1 - K.CROP)
	row.icon = icon
	x = x + K.ICON + 6
	row.name = Text(frame)
	row.name:SetPoint("LEFT", frame, "LEFT", x, 0)
	row.word = Text(frame, "GameFontHighlightSmall", "RIGHT")
	row.word:SetTextColor(K.DIM[1], K.DIM[2], K.DIM[3])
	if on then
		local down = Pk.Arrow(frame, false)
		down:SetPoint("RIGHT", frame, "RIGHT", 0, 0)
		local up = Pk.Arrow(frame, true)
		up:SetPoint("RIGHT", down, "LEFT", -2, 0)
		up:SetScript("OnClick", function()
			Pk.Shift(row, Shifted() and "top" or -1)
		end)
		down:SetScript("OnClick", function()
			Pk.Shift(row, Shifted() and "bottom" or 1)
		end)
		up:SetScript("OnEnter", function()
			Tip(up, K.UP[1], K.UP[2])
		end)
		down:SetScript("OnEnter", function()
			Tip(down, K.DOWN[1], K.DOWN[2])
		end)
		up:SetScript("OnLeave", Untip)
		down:SetScript("OnLeave", Untip)
		row.up, row.down = up, down
		row.word:SetPoint("RIGHT", up, "LEFT", -6, 0)
	else
		row.word:SetPoint("RIGHT", frame, "RIGHT", -2, 0)
	end
	row.name:SetPoint("RIGHT", row.word, "LEFT", -4, 0)
	list[index] = row
	return row
end

function Pk.Build()
	if Pk.frame then
		return
	end
	local frame = Own(CreateFrame("Frame", K.NAME, UIParent))
	frame:SetSize(K.W, 200)
	frame:SetFrameStrata("DIALOG")
	frame:EnableMouse(true)
	Try(frame, "SetClampedToScreen", true)
	frame:Hide()
	Pk.frame = frame
	local r, g, b = Colour("general.backdrop", 0.06, 0.06, 0.06)
	Pk.back = Fill(frame, "BACKGROUND", r, g, b, 0.94)
	Pk.back:SetAllPoints(frame)
	local er, eg, eb = Colour("general.border", 0.3, 0.3, 0.3)
	Edges(frame, er, eg, eb, 1)
	local pr, pg, pb = Colour("windows.panel", 0.12, 0.12, 0.12)
	local bar = Fill(frame, "BORDER", pr, pg, pb, 1)
	bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
	bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
	bar:SetHeight(K.BAR)
	Pk.title = Text(frame, "GameFontHighlight")
	Pk.title:SetPoint("TOPLEFT", frame, "TOPLEFT", K.PAD, -6)
	Pk.title:SetText(K.TITLE)
	local close = Button(frame, 18, 18)
	close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -3)
	local cross = Text(close, "GameFontHighlight", "CENTER")
	cross:SetPoint("CENTER", close, "CENTER", 0, 0)
	cross:SetText("x")
	close:SetScript("OnClick", function()
		Pk.Close()
	end)
	close:SetScript("OnEnter", function()
		Tip(close, K.CLOSE_TIP)
	end)
	close:SetScript("OnLeave", Untip)
	Pk.close = close
	Pk.onHead = Text(frame, "GameFontNormalSmall")
	Pk.onHead:SetText(K.ON)
	Pk.offHead = Text(frame, "GameFontNormalSmall")
	Pk.offHead:SetText(K.OFF)
	Pk.onEmpty = Text(frame)
	Pk.onEmpty:SetText(K.NONE_ON)
	Pk.onEmpty:SetTextColor(K.DIM[1], K.DIM[2], K.DIM[3])
	Pk.offEmpty = Text(frame)
	Pk.offEmpty:SetText(K.NONE_OFF)
	Pk.offEmpty:SetTextColor(K.DIM[1], K.DIM[2], K.DIM[3])
	Pk.rule = Fill(frame, "ARTWORK", 1, 1, 1, 0.12)
	Pk.rule:SetHeight(1)
	local reset = Button(frame, K.W - 2 * K.PAD, 20)
	Fill(reset, "BACKGROUND", pr, pg, pb, 1):SetAllPoints(reset)
	Edges(reset, er, eg, eb, 1)
	local word = Text(reset, "GameFontHighlightSmall", "CENTER")
	word:SetPoint("CENTER", reset, "CENTER", 0, 0)
	word:SetText(K.RESET)
	reset:SetScript("OnClick", function()
		Pk.Reset()
	end)
	Pk.reset = reset
	Pk.foot = Text(frame)
	Pk.foot:SetText(K.FOOT_LINE)
	Pk.foot:SetTextColor(K.DIM[1], K.DIM[2], K.DIM[3])
	Pk.line = Fill(frame, "OVERLAY", K.LINE[1], K.LINE[2], K.LINE[3], K.LINE[4])
	Pk.line:SetHeight(2)
	Pk.line:Hide()
	local ghost = Own(CreateFrame("Frame", nil, frame))
	ghost:SetSize(K.W - 2 * K.PAD, K.ROW)
	ghost:SetFrameLevel(frame:GetFrameLevel() + 20)
	Fill(ghost, "BACKGROUND", pr, pg, pb, 0.9):SetAllPoints(ghost)
	Edges(ghost, K.ACCENT[1], K.ACCENT[2], K.ACCENT[3], 0.8)
	Pk.ghostText = Text(ghost)
	Pk.ghostText:SetPoint("LEFT", ghost, "LEFT", K.GRIP + 4, 0)
	ghost:Hide()
	Pk.ghost = ghost
	frame:SetScript("OnUpdate", function()
		Pk.DragMove()
	end)
	frame:SetScript("OnHide", function()
		Pk.DragCancel()
		Untip()
		if WL.Panel and WL.Panel.Sync then
			pcall(WL.Panel.Sync)
		end
	end)
	Try(frame, "EnableKeyboard", true)
	Try(frame, "SetPropagateKeyboardInput", true)
	frame:SetScript("OnKeyDown", function(_, key)
		if key == "ESCAPE" then
			Try(frame, "SetPropagateKeyboardInput", false)
			Pk.Close()
		else
			Try(frame, "SetPropagateKeyboardInput", true)
		end
	end)
end

function Pk.Place()
	local frame, panel = Pk.frame, WL.Panel and WL.Panel.frame
	frame:ClearAllPoints()
	if panel then
		local top = WL.Ask(panel.GetTop, panel)
		local height = WL.Ask(frame.GetHeight, frame)
		local screen = WL.Ask(UIParent.GetHeight, UIParent)
		if ns.Finite(top) and ns.Finite(height) and ns.Finite(screen) and top + height + 8 > screen then
			frame:SetPoint("TOP", panel, "BOTTOM", 0, -8)
		else
			frame:SetPoint("BOTTOM", panel, "TOP", 0, 8)
		end
	else
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
	end
end

function Pk.Word(family)
	if family.kind == "channel" then
		return WL.D.GROUP_WORDS.channel
	end
	return family.group and WL.D.GROUP_WORDS[family.group] or ""
end

function Pk.Paint()
	if not (Pk.frame and Pk.frame:IsShown()) then
		return
	end
	local order, offs = WL.Order(), {}
	for _, family in ipairs(WL.Fitting()) do
		if not WL.Index(family.key) then
			offs[#offs + 1] = family
		end
	end
	table.sort(offs, function(a, b)
		return WL.Label(a) < WL.Label(b)
	end)
	local y = -(K.BAR + 6)
	Pk.onHead:ClearAllPoints()
	Pk.onHead:SetPoint("TOPLEFT", Pk.frame, "TOPLEFT", K.PAD, y)
	y = y - K.HEAD
	Pk.onTop = y
	for index, family in ipairs(order) do
		local row = Pk.MakeRow(index, true)
		Pk.Fill(row, family, true)
		row.frame:ClearAllPoints()
		row.frame:SetPoint("TOPLEFT", Pk.frame, "TOPLEFT", K.PAD, y)
		row.frame:Show()
		y = y - K.ROW
	end
	for index = #order + 1, #Pk.rows do
		Pk.rows[index].frame:Hide()
		Pk.rows[index].family = nil
	end
	Pk.onEmpty:ClearAllPoints()
	Pk.onEmpty:SetPoint("TOPLEFT", Pk.frame, "TOPLEFT", K.PAD, y - 4)
	Pk.onEmpty:SetShown(#order == 0)
	if #order == 0 then
		y = y - K.ROW
	end
	Pk.onCount = #order
	y = y - 4
	Pk.rule:ClearAllPoints()
	Pk.rule:SetPoint("TOPLEFT", Pk.frame, "TOPLEFT", K.PAD, y)
	Pk.rule:SetPoint("TOPRIGHT", Pk.frame, "TOPRIGHT", -K.PAD, y)
	y = y - K.RULE
	Pk.offHead:ClearAllPoints()
	Pk.offHead:SetPoint("TOPLEFT", Pk.frame, "TOPLEFT", K.PAD, y)
	y = y - K.HEAD
	for index, family in ipairs(offs) do
		local row = Pk.MakeRow(index, false)
		Pk.Fill(row, family, false)
		row.frame:ClearAllPoints()
		row.frame:SetPoint("TOPLEFT", Pk.frame, "TOPLEFT", K.PAD, y)
		row.frame:Show()
		y = y - K.ROW
	end
	for index = #offs + 1, #Pk.offRows do
		Pk.offRows[index].frame:Hide()
		Pk.offRows[index].family = nil
	end
	Pk.offEmpty:ClearAllPoints()
	Pk.offEmpty:SetPoint("TOPLEFT", Pk.frame, "TOPLEFT", K.PAD, y - 4)
	Pk.offEmpty:SetShown(#offs == 0)
	if #offs == 0 then
		y = y - K.ROW
	end
	y = y - 6
	Pk.reset:ClearAllPoints()
	Pk.reset:SetPoint("TOPLEFT", Pk.frame, "TOPLEFT", K.PAD, y)
	y = y - 24
	Pk.foot:ClearAllPoints()
	Pk.foot:SetPoint("TOPLEFT", Pk.frame, "TOPLEFT", K.PAD, y)
	y = y - 16
	Pk.frame:SetHeight(-y + K.PAD)
end

function Pk.Fill(row, family, on)
	row.family = family
	row.icon:SetTexture(WL.FamilyIcon(family))
	row.name:SetText(WL.Label(family))
	row.word:SetText(Pk.Word(family))
	row.tick:SetShown(on)
end

function Pk.Check(row)
	if not row.family or WL.Fighting() then
		return
	end
	WL.Toggle(row.family.key, not row.on)
end

function Pk.Shift(row, step)
	if not row.family or WL.Fighting() then
		return
	end
	WL.Move(row.family.key, step)
end

function Pk.Cursor()
	if type(GetCursorPosition) ~= "function" then
		return nil
	end
	local ok, _, y = pcall(GetCursorPosition)
	if not ok or not ns.Finite(y) then
		return nil
	end
	local scale = WL.Ask(Pk.frame.GetEffectiveScale, Pk.frame)
	return y / (ns.Finite(scale) and scale > 0 and scale or 1)
end

function Pk.DropIndex()
	local y = Pk.Cursor()
	local top = WL.Ask(Pk.frame.GetTop, Pk.frame)
	if not (y and ns.Finite(top) and Pk.onTop) then
		return nil
	end
	local offset = top + Pk.onTop - y
	local index = math.floor(offset / K.ROW + 0.5) + 1
	return math.max(1, math.min(Pk.onCount or 1, index))
end

function Pk.DragStart(row)
	if not row.family or WL.Fighting() then
		return
	end
	Pk.drag = { from = row.index, key = row.family.key }
	Pk.ghostText:SetText(WL.Label(row.family))
	Pk.ghost:Show()
	Pk.line:Show()
	Pk.DragMove()
end

function Pk.DragMove()
	local drag = Pk.drag
	if not drag then
		return
	end
	local y = Pk.Cursor()
	local top = WL.Ask(Pk.frame.GetTop, Pk.frame)
	if y and ns.Finite(top) then
		Pk.ghost:ClearAllPoints()
		Pk.ghost:SetPoint("TOPLEFT", Pk.frame, "TOPLEFT", K.PAD, y - top + K.ROW / 2)
	end
	local index = Pk.DropIndex() or drag.from
	drag.to = index
	Pk.line:ClearAllPoints()
	local lineY = Pk.onTop - (index - 1) * K.ROW + (index > drag.from and -K.ROW or 0)
	Pk.line:SetPoint("TOPLEFT", Pk.frame, "TOPLEFT", K.PAD, lineY)
	Pk.line:SetPoint("TOPRIGHT", Pk.frame, "TOPRIGHT", -K.PAD, lineY)
end

function Pk.DragEnd()
	local drag = Pk.drag
	if not drag then
		return
	end
	Pk.DragMove()
	Pk.DragCancel()
	local to = drag.to or drag.from
	local at = WL.Index(drag.key)
	if at and to ~= drag.from then
		local family = WL.Order()[to]
		local target = family and WL.Index(family.key) or to
		WL.MoveTo(at, target)
	end
end

function Pk.DragCancel()
	Pk.drag = nil
	if Pk.ghost then
		Pk.ghost:Hide()
		Pk.line:Hide()
	end
end

function Pk.Reset()
	if WL.Fighting() then
		return
	end
	WL.Reset()
end

function Pk.IsOpen()
	return Pk.frame ~= nil and Pk.frame:IsShown()
end

function Pk.Open()
	if WL.Fighting() or not WL.On() then
		return false
	end
	Pk.Build()
	Pk.frame:Show()
	Pk.Paint()
	Pk.Place()
	if WL.Panel and WL.Panel.Sync then
		pcall(WL.Panel.Sync)
	end
	return true
end

function Pk.Close()
	if Pk.frame and Pk.frame:IsShown() then
		Pk.frame:Hide()
	end
end

function Pk.Toggle()
	if Pk.IsOpen() then
		Pk.Close()
	else
		Pk.Open()
	end
end

function Pk.Changed()
	Pk.Paint()
end

function Pk.Fight(on)
	if on then
		Pk.Close()
	end
end

function Pk.Sync()
	if not WL.On() then
		Pk.Close()
	end
end
