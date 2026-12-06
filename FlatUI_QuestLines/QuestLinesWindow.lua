local _, ns = ...

local KEY, NAME = "questlines", "FlatUIQuestLines"
local K = { W = 460, H = 520, PAD = 12, BAR = 24, CLOSE = 16, LINE_Y = 30, LINE_H = 20, LINE_W = 104, LINE_GAP = 6, SUM_Y = 56, SUM_H = 18,
	FOLLOW_W = 96, ABOUT_Y = 76, PANEL_Y = 108, PANEL_MIN = 64, PANEL_MAX = 160, ROW = 18, ROWS = 20, FOOT = 8, BOTTOM = 30, MARK = 12, PLACE = 150,
	INNER = 436, LINE = 13, FADE = 0.1, BRING = 6, X = 360, Y = -120, SUB = 12 }
local V = { frame = nil, key = nil, selected = nil, offset = 0, rows = {}, buttons = {}, texts = {}, entries = {}, fading = nil, quiet = nil, held = nil }
local T = {
	TITLE = "Quest lines",
	SAMPLE = "Quest lines: sample",
	FOLLOW = "Follow",
	FOLLOWING = "Following",
	SUMMARY = "%d of %d steps done",
	ALL_DONE = "Every step done",
	NEXT = "Next: %s",
	STEP = "Step %d: %s",
	BRING = "Bring:",
	MORE = "and %d more: point at the step",
	CUT = "and more: point at the step",
	READING = "Reading your quest log...",
	LATER = "Counted done: a later step is done.",
	ID = "Quest ID %s",
	IDS = "Quest IDs %s",
	ROW = "%d. %s",
	PART = "%s: %s",
	FOLLOW_TIP = "Follow: puts this line on the Next step card, and says its next step in chat as you hand one in.",
	FOLLOWING_TIP = "Following: click to stop following this line.",
	BAR = "Drag to move the window. /flatui lines opens and closes it.",
	DONE_WORD = "done",
	NOT_YET = "not yet",
}
local TONE = { done = { 0.45, 0.80, 0.45 }, later = { 0.45, 0.80, 0.45 }, ready = { 1, 0.82, 0 }, next = { 1, 1, 1 }, part = { 1, 1, 1 },
	none = { 0.5, 0.5, 0.5 }, red = { 1, 0.35, 0.35 }, dim = { 0.66, 0.68, 0.62 }, plain = { 1, 1, 1 } }
local U, P = {}, {}
ns.QuestLinesView = V

function U.L()
	local engine = ns.QuestLines
	return type(engine) == "table" and engine or nil
end

function U.Own(object)
	ns.Own[object] = true
	return object
end

function U.On()
	local L = U.L()
	return L ~= nil and L.On()
end

function U.Run(fn, ...)
	local L = U.L()
	if L then
		return L.Run(fn, ...)
	end
	return false
end

function U.RGB(path, r, g, b)
	local ok, cr, cg, cb = pcall(ns.WindowColour, path)
	if ok and ns.Finite(cr) and ns.Finite(cg) and ns.Finite(cb) then
		return cr, cg, cb
	end
	return r, g, b
end

function U.Accent()
	local r, g, b = U.RGB("windows.accent", 0.85, 0.85, 0.85)
	return { r, g, b }
end

function U.Tone(mark)
	if mark == "log" then
		return U.Accent()
	end
	return TONE[mark] or TONE.next
end

function U.Colour(text, tone, alpha)
	text:SetTextColor(tone[1], tone[2], tone[3], alpha or 1)
end

function U.Label(parent, font, justify, width)
	local text = ns.OwnText(parent, "OVERLAY", font or "GameFontHighlightSmall")
	if not text then
		error("no font string", 0)
	end
	text:SetJustifyH(justify or "LEFT")
	text:SetWordWrap(false)
	if width then
		text:SetWidth(width)
	end
	return text
end

function U.Texture(parent, layer)
	return U.Own(parent:CreateTexture(nil, layer or "ARTWORK"))
end

function U.Holding()
	local mode = ns.MoversMode
	return type(mode) == "table" and type(mode.Holding) == "function" and mode.Holding() == true
end

function U.Tooltip()
	local tip = _G.GameTooltip
	if type(tip) == "table" and not ns.IsSecret(tip) and not ns.Forbidden(tip) then
		return tip
	end
	return nil
end

function U.Untip(owner)
	local tip = U.Tooltip()
	if not tip then
		return
	end
	local ok, owned = pcall(tip.IsOwned, tip, owner)
	if ok and not ns.IsSecret(owned) and owned == true then
		pcall(tip.Hide, tip)
	end
end

function U.Say(owner, title, lines)
	local tip = U.Tooltip()
	if not tip or not pcall(tip.SetOwner, tip, owner, "ANCHOR_RIGHT") then
		return
	end
	pcall(tip.AddLine, tip, title, 1, 1, 1)
	for _, line in ipairs(lines) do
		local tone = line.tone or TONE.dim
		pcall(tip.AddLine, tip, line.text, tone[1], tone[2], tone[3], true)
	end
	pcall(tip.Show, tip)
end

function U.Edges(frame, list)
	for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 }, { "TOPLEFT", "BOTTOMLEFT", 1, nil },
		{ "TOPRIGHT", "BOTTOMRIGHT", 1, nil } }) do
		local edge = U.Texture(frame, "BORDER")
		edge:SetPoint(side[1], frame, side[1], 0, 0)
		edge:SetPoint(side[2], frame, side[2], 0, 0)
		if side[3] then
			edge:SetWidth(side[3])
		else
			edge:SetHeight(side[4])
		end
		list[#list + 1] = edge
	end
	return list
end

function U.Box(parent, x, y, width, height, text)
	local button = U.Own(CreateFrame("Button", nil, parent))
	button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
	button:SetSize(width, height)
	button:RegisterForClicks("LeftButtonUp")
	local box = { button = button, fill = U.Texture(button, "BACKGROUND"), edges = U.Edges(button, {}), usable = true }
	box.fill:SetAllPoints(button)
	box.label = U.Label(button, "GameFontHighlightSmall", "CENTER", width - 6)
	box.label:SetPoint("CENTER", button, "CENTER", 0, 0)
	box.label:SetText(text or "")
	return box
end

function U.MakeBar(frame)
	local bar = U.Own(CreateFrame("Frame", nil, frame))
	bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	bar:SetHeight(K.BAR)
	bar:EnableMouse(true)
	bar:RegisterForDrag("LeftButton")
	bar:SetScript("OnDragStart", function()
		U.Run(U.DragStart)
	end)
	bar:SetScript("OnDragStop", function()
		U.Run(U.Dropped)
	end)
	bar:SetScript("OnEnter", function()
		U.Say(bar, T.TITLE, { { text = T.BAR } })
	end)
	bar:SetScript("OnLeave", function()
		U.Untip(bar)
	end)
	V.title = U.Label(bar, "GameFontHighlight")
	V.title:SetPoint("LEFT", bar, "LEFT", K.PAD, 0)
	V.title:SetText(T.TITLE)
	ns.ThemeTitle(V.title, { dark = "QUEST LINES", flat = T.TITLE })
	local close = U.Own(CreateFrame("Button", nil, bar))
	close:SetSize(K.CLOSE, K.CLOSE)
	close:SetPoint("RIGHT", bar, "RIGHT", -6, 0)
	close:RegisterForClicks("LeftButtonUp")
	V.strokes = {}
	for _, p in ipairs({ { 4, 4, 12, 12 }, { 4, 12, 12, 4 } }) do
		local line = U.Own(close:CreateLine(nil, "OVERLAY", nil, 2))
		line:SetThickness(1.5)
		line:SetStartPoint("TOPLEFT", close, p[1], -p[2])
		line:SetEndPoint("TOPLEFT", close, p[3], -p[4])
		V.strokes[#V.strokes + 1] = line
	end
	close:SetScript("OnClick", function()
		V.Close()
	end)
	V.close = close
	local rule = U.Texture(frame, "ARTWORK")
	rule:SetPoint("TOPLEFT", frame, "TOPLEFT", K.PAD, -K.BAR)
	rule:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -K.PAD, -K.BAR)
	rule:SetHeight(1)
	V.rule = rule
end

function U.MakeLines(frame)
	local L = U.L()
	V.lineBoxes = {}
	for index, key in ipairs(L.D.order) do
		local x = K.PAD + (index - 1) * (K.LINE_W + K.LINE_GAP)
		local box = U.Box(frame, x, K.LINE_Y, K.LINE_W, K.LINE_H, L.D.lines[key].button)
		box.key = key
		box.button:SetScript("OnClick", function()
			U.Run(V.Show, key)
		end)
		box.button:SetScript("OnEnter", function()
			U.Say(box.button, L.D.lines[key].label, { { text = L.D.lines[key].about } })
		end)
		box.button:SetScript("OnLeave", function()
			U.Untip(box.button)
		end)
		V.lineBoxes[#V.lineBoxes + 1] = box
	end
end

function U.MakeSummary(frame)
	V.summary = U.Label(frame, "GameFontHighlight", "LEFT", K.INNER - K.FOLLOW_W - 8)
	V.summary:SetPoint("TOPLEFT", frame, "TOPLEFT", K.PAD, -(K.SUM_Y + 3))
	local box = U.Box(frame, K.W - K.PAD - K.FOLLOW_W, K.SUM_Y, K.FOLLOW_W, K.SUM_H, T.FOLLOW)
	V.follow = box
	box.button:SetScript("OnClick", function()
		U.Run(V.FollowClick)
	end)
	box.button:SetScript("OnEnter", function()
		local L = U.L()
		local on = V.key and L.IsFollowed(V.key)
		U.Say(box.button, on and T.FOLLOWING or T.FOLLOW, { { text = on and T.FOLLOWING_TIP or T.FOLLOW_TIP } })
	end)
	box.button:SetScript("OnLeave", function()
		U.Untip(box.button)
	end)
	V.about = U.Label(frame, "GameFontHighlightSmall", "LEFT", K.INNER)
	V.about:SetPoint("TOPLEFT", frame, "TOPLEFT", K.PAD, -K.ABOUT_Y)
	V.about:SetWordWrap(true)
	pcall(V.about.SetMaxLines, V.about, 2)
	V.about:SetHeight(28)
end

function U.MakePanel(frame)
	local panel = U.Own(CreateFrame("Frame", nil, frame))
	panel:SetPoint("TOPLEFT", frame, "TOPLEFT", K.PAD, -K.PANEL_Y)
	panel:SetSize(K.INNER, K.PANEL_MIN)
	V.panel = panel
	V.panelEdges = U.Edges(panel, {})
	V.head = U.Label(panel, "GameFontHighlight", "LEFT", K.INNER - 130)
	V.head:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -6)
	V.word = U.Label(panel, "GameFontHighlightSmall", "RIGHT", 120)
	V.word:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -7)
	V.how = U.Label(panel, "GameFontHighlightSmall", "LEFT", K.INNER - 12)
	V.how:SetWordWrap(true)
	pcall(V.how.SetMaxLines, V.how, 4)
end

function U.PanelText(index)
	local text = V.texts[index]
	if not text then
		text = U.Label(V.panel, "GameFontHighlightSmall", "LEFT", K.INNER - 12)
		text:SetWordWrap(true)
		V.texts[index] = text
	end
	return text
end

function U.MakeRow(list, index)
	local button = U.Own(CreateFrame("Button", nil, list))
	button:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -(index - 1) * K.ROW)
	button:SetSize(K.INNER, K.ROW)
	button:RegisterForClicks("LeftButtonUp")
	local row = { button = button, index = index }
	row.fill = U.Texture(button, "BACKGROUND")
	row.fill:SetAllPoints(button)
	row.box = U.Texture(button, "ARTWORK")
	row.box:SetSize(K.MARK, K.MARK)
	row.box:SetPoint("LEFT", button, "LEFT", 2, 0)
	row.hole = U.Texture(button, "OVERLAY")
	row.hole:SetSize(K.MARK - 2, K.MARK - 2)
	row.hole:SetPoint("CENTER", row.box, "CENTER", 0, 0)
	row.dot = U.Texture(button, "OVERLAY")
	row.dot:SetSize(6, 6)
	row.dot:SetPoint("CENTER", row.box, "CENTER", 0, 0)
	row.dash = U.Texture(button, "OVERLAY")
	row.dash:SetSize(8, 2)
	row.dash:SetPoint("CENTER", row.box, "CENTER", 0, 0)
	row.text = U.Label(button, "GameFontHighlight", "LEFT", K.INNER - K.PLACE - 24)
	row.text:SetPoint("LEFT", button, "LEFT", 20, 0)
	row.place = U.Label(button, "GameFontHighlightSmall", "RIGHT", K.PLACE)
	row.place:SetPoint("RIGHT", button, "RIGHT", -2, 0)
	button:SetScript("OnClick", function()
		U.Run(V.RowClick, row)
	end)
	button:SetScript("OnEnter", function()
		U.Run(V.RowTip, row)
	end)
	button:SetScript("OnLeave", function()
		U.Untip(button)
	end)
	V.rows[index] = row
	return row
end

function U.MakeList(frame)
	local list = U.Own(CreateFrame("Frame", nil, frame))
	list:SetSize(K.INNER, K.ROW)
	V.list = list
	for index = 1, K.ROWS do
		U.MakeRow(list, index)
	end
end

function U.MakeFoot(frame)
	V.ahead = U.Label(frame, "GameFontHighlightSmall", "LEFT", 300)
	V.ahead:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", K.PAD, K.FOOT)
	V.forWho = U.Label(frame, "GameFontHighlightSmall", "RIGHT", K.INNER - 300)
	V.forWho:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -K.PAD, K.FOOT)
end

function U.Keys()
	local list = _G.UISpecialFrames
	if type(list) == "table" and not ns.IsSecret(list) then
		for _, listed in ipairs(list) do
			if listed == NAME then
				return
			end
		end
		table.insert(list, NAME)
	end
end

function U.Make()
	local frame = U.Own(CreateFrame("Frame", NAME, UIParent))
	frame:SetFrameStrata("MEDIUM")
	pcall(frame.SetToplevel, frame, true)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:EnableMouseWheel(true)
	pcall(frame.SetDontSavePosition, frame, true)
	frame:SetSize(K.W, K.H)
	frame:Hide()
	V.frame = frame
	V.outline = ns.ThemeOutline(ns.SetOutlineArea(ns.Outline(frame, frame), "windows"), true)
	U.MakeBar(frame)
	U.MakeLines(frame)
	U.MakeSummary(frame)
	U.MakePanel(frame)
	U.MakeList(frame)
	U.MakeFoot(frame)
	U.Keys()
	frame:SetScript("OnMouseWheel", function(_, delta)
		U.Run(V.Scroll, delta)
	end)
	frame:SetScript("OnShow", function()
		frame:SetAlpha(0)
		V.fading = 0
		frame:SetScript("OnUpdate", function(_, elapsed)
			V.fading = (V.fading or 0) + (ns.Finite(elapsed) and elapsed or 0)
			if V.fading >= K.FADE then
				V.fading = nil
				frame:SetAlpha(1)
				frame:SetScript("OnUpdate", nil)
			else
				frame:SetAlpha(V.fading / K.FADE)
			end
		end)
		if type(PlaySound) == "function" and type(SOUNDKIT) == "table" and SOUNDKIT.IG_CHARACTER_INFO_OPEN then
			pcall(PlaySound, SOUNDKIT.IG_CHARACTER_INFO_OPEN)
		end
	end)
	frame:SetScript("OnHide", function()
		frame:SetScript("OnUpdate", nil)
		if V.moving then
			pcall(U.Dropped)
		end
		if not V.quiet and type(PlaySound) == "function" and type(SOUNDKIT) == "table" and SOUNDKIT.IG_CHARACTER_INFO_CLOSE then
			pcall(PlaySound, SOUNDKIT.IG_CHARACTER_INFO_CLOSE)
		end
		for _, row in ipairs(V.rows) do
			U.Untip(row.button)
		end
	end)
end

function U.Rect(frame)
	local ok, left, bottom, width, height = pcall(frame.GetRect, frame)
	local okScale, scale = pcall(frame.GetEffectiveScale, frame)
	local okBase, base = pcall(UIParent.GetEffectiveScale, UIParent)
	if not (ok and okScale and okBase and ns.Finite(left) and ns.Finite(bottom) and ns.Finite(width) and ns.Finite(height) and ns.Finite(scale)
		and ns.Finite(base)) or base <= 0 then
		return nil
	end
	local k = scale / base
	return left * k, bottom * k, width * k, height * k
end

function U.Place()
	local frame = V.frame
	if not frame or V.moving then
		return
	end
	local x, y
	if type(ns.MoverSpot) == "function" then
		local ok, sx, sy = pcall(ns.MoverSpot, NAME, "TOPLEFT")
		if ok and ns.Finite(sx) and ns.Finite(sy) then
			x, y = sx, sy
		end
	end
	if not x and V.dropped then
		local dx, dy = ns.MoverDropped(V.dropped)
		if ns.Finite(dx) and ns.Finite(dy) then
			x, y = dx, dy
		end
	end
	local key = x and ("%.2f:%.2f"):format(x, y) or "start"
	if V.placed == key then
		return
	end
	V.placed = key
	frame:ClearAllPoints()
	if x then
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
	else
		frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", K.X, K.Y)
	end
end

function U.DragStart()
	V.frame:StartMoving()
	V.moving = true
end

function U.Dropped()
	if not V.moving then
		return
	end
	V.moving = false
	local frame = V.frame
	frame:StopMovingOrSizing()
	pcall(frame.SetUserPlaced, frame, false)
	V.placed = nil
	local left, bottom, width, height = U.Rect(frame)
	if not left then
		U.Place()
		return
	end
	local kit = ns.MoverKit
	local info = type(kit) == "table" and type(kit.BY_NAME) == "table" and kit.BY_NAME[NAME] or nil
	local saved = false
	if info and type(kit.Commit) == "function" then
		saved = kit.Commit(NAME, info, left, bottom, width, height) == true
	end
	V.dropped = not saved and ns.MoverDrop(left, bottom + height) or nil
	V.placed = nil
	U.Place()
end

function U.Raise()
	local over = false
	if type(ns.PanelShown) == "function" then
		local ok, shown = pcall(ns.PanelShown)
		over = ok and shown == true
	end
	V.frame:SetFrameStrata(over and "DIALOG" or "MEDIUM")
	pcall(V.frame.Raise, V.frame)
end

function P.Look()
	local r, g, b = U.RGB("general.backdrop", 0.06, 0.06, 0.06)
	local value = ns.Get("windows.opacity")
	ns.SetOutlineFill(V.outline, r, g, b, ns.WindowOpacity(ns.Finite(value) and math.max(0, math.min(1, value / 100)) or 0.8))
	ns.SetOutline(V.outline, true, true)
	local pr, pg, pb = U.RGB("windows.panel", 0.12, 0.12, 0.12)
	local accent = U.Accent()
	V.rule:SetColorTexture(1, 1, 1, 0.07)
	for _, line in ipairs(V.strokes) do
		line:SetColorTexture(1, 1, 1, 0.6)
	end
	for _, edge in ipairs(V.panelEdges) do
		edge:SetColorTexture(accent[1], accent[2], accent[3], 1)
	end
	local boxes = { V.follow }
	for _, box in ipairs(V.lineBoxes) do
		boxes[#boxes + 1] = box
	end
	for _, box in ipairs(boxes) do
		local lit = box.key ~= nil and box.key == V.key
		if lit then
			box.fill:SetColorTexture(accent[1], accent[2], accent[3], 0.35)
		else
			box.fill:SetColorTexture(pr, pg, pb, 1)
		end
		for _, edge in ipairs(box.edges) do
			edge:SetColorTexture(1, 1, 1, lit and 0.6 or 0.2)
		end
		box.label:SetAlpha(box.usable and 1 or 0.45)
	end
end

function P.State()
	local L = U.L()
	if L.sample then
		return L.SampleState()
	end
	local state = V.key and L.State(V.key)
	if state and state.known and state.side == L.who.side then
		return state
	end
	return nil
end

function P.Entries(state)
	local entries = {}
	for i, step in ipairs(state.steps) do
		entries[#entries + 1] = { i = i }
		if step.all then
			for _, id in ipairs(step.all) do
				entries[#entries + 1] = { i = i, member = id }
			end
		end
	end
	return entries
end

function P.Mark(row, mark)
	local accent = U.Accent()
	local tone = U.Tone(mark)
	row.box:Hide()
	row.hole:Hide()
	row.dot:Hide()
	row.dash:Hide()
	if mark == "done" or mark == "later" then
		row.box:SetColorTexture(tone[1], tone[2], tone[3], 1)
		row.box:Show()
	elseif mark == "log" or mark == "next" or mark == "part" then
		local ring = mark == "log" and accent or TONE.plain
		row.box:SetColorTexture(ring[1], ring[2], ring[3], 1)
		local r, g, b = U.RGB("general.backdrop", 0.06, 0.06, 0.06)
		row.hole:SetColorTexture(r, g, b, 1)
		row.box:Show()
		row.hole:Show()
	elseif mark == "ready" then
		row.dot:SetColorTexture(tone[1], tone[2], tone[3], 1)
		row.dot:Show()
	else
		row.dash:SetColorTexture(TONE.none[1], TONE.none[2], TONE.none[3], 1)
		row.dash:Show()
	end
end

function P.Row(row, state, entry)
	local L = U.L()
	local i = entry.i
	local mark = state.marks[i] or (i == state.next and "next" or "none")
	row.entry = entry
	if entry.member then
		local sub = (state.parts[i] or {})[entry.member]
		local part = sub or (mark == "done" and "done" or "none")
		P.Mark(row, part == "none" and (i == state.next and "next" or "none") or part)
		row.text:ClearAllPoints()
		row.text:SetPoint("LEFT", row.button, "LEFT", 20 + K.SUB, 0)
		row.text:SetText(L.QuestName(entry.member, state))
		row.place:SetText((part == "done") and T.DONE_WORD or "")
		U.Colour(row.text, (part == "done") and TONE.dim or TONE.plain)
	else
		P.Mark(row, mark)
		row.text:ClearAllPoints()
		row.text:SetPoint("LEFT", row.button, "LEFT", 20, 0)
		row.text:SetText(T.ROW:format(i, L.Name(state, i)))
		row.place:SetText(L.Place(state, i))
		U.Colour(row.text, (mark == "done" or mark == "later" or mark == "none") and TONE.dim or TONE.plain)
	end
	U.Colour(row.place, TONE.dim)
	local accent = U.Accent()
	if not entry.member and (i == (V.selected or state.next)) then
		row.fill:SetColorTexture(accent[1], accent[2], accent[3], 0.18)
	else
		row.fill:SetColorTexture(accent[1], accent[2], accent[3], 0)
	end
	row.button:Show()
end

function P.Place(label, text, tone, y, room)
	local most = math.max(1, math.floor(room / K.LINE))
	label:ClearAllPoints()
	label:SetPoint("TOPLEFT", V.panel, "TOPLEFT", 6, -y)
	pcall(label.SetMaxLines, label, most)
	label:SetText(text)
	U.Colour(label, tone or TONE.plain)
	label:Show()
	local ok, tall = pcall(label.GetStringHeight, label)
	tall = ok and ns.Finite(tall) and tall > 0 and tall or K.LINE
	return y + math.min(most, math.max(1, math.floor((tall + 2) / K.LINE + 0.5))) * K.LINE
end

function P.Line(index, text, tone, y, room)
	return P.Place(U.PanelText(index), text, tone, y, room)
end

function P.Panel(state)
	local L = U.L()
	local index = V.selected or state.next
	for _, text in ipairs(V.texts) do
		text:Hide()
	end
	V.how:Hide()
	if not index then
		V.head:SetText(T.ALL_DONE)
		V.word:SetText("")
		return K.PANEL_MIN
	end
	local info = L.Details(state, index)
	V.shown = info
	V.head:SetText(V.selected and T.STEP:format(index, info.name) or T.NEXT:format(info.name))
	V.word:SetText(L.Word(info.mark))
	U.Colour(V.word, U.Tone(info.mark))
	local list = {}
	local function Add(text, tone)
		list[#list + 1] = { text = text, tone = tone }
	end
	for _, line in ipairs(info.who) do
		Add(line, TONE.dim)
	end
	for _, gate in ipairs(info.gates) do
		Add(gate.text, gate.red and TONE.red or TONE.dim)
	end
	for _, line in ipairs(info.lines) do
		Add(line, TONE.dim)
	end
	if info.parts then
		for _, part in ipairs(info.parts) do
			Add(T.PART:format(part.name, part.mark == "done" and T.DONE_WORD or (L.T.STATE_LOW[part.mark] or T.NOT_YET)), part.mark == "done" and TONE.dim or TONE.plain)
		end
	end
	local needs = {}
	for _, objective in ipairs(info.objectives or {}) do
		needs[#needs + 1] = { text = objective.text, red = not objective.finished }
	end
	for _, item in ipairs(info.bring) do
		needs[#needs + 1] = { text = L.ItemText(item), red = item.short }
	end
	if #needs > 0 then
		Add(T.BRING, TONE.plain)
		for k = 1, math.min(#needs, K.BRING) do
			Add("  " .. needs[k].text, needs[k].red and TONE.red or TONE.plain)
		end
		if #needs > K.BRING then
			Add(T.MORE:format(#needs - K.BRING), TONE.dim)
		end
	end
	for _, part in ipairs({ info.gold or false, info.buy or false }) do
		if part then
			Add(part.text, part.red and TONE.red or TONE.plain)
		end
	end
	if info.how then
		list[#list + 1] = { text = info.how, tone = TONE.dim, how = true }
	end
	return P.Lay(list)
end

function P.Lay(list)
	local y, n, limit = 24, 0, K.PANEL_MAX - 6
	for k, entry in ipairs(list) do
		local room = limit - y - (k < #list and K.LINE or 0)
		if room < K.LINE then
			n = n + 1
			y = P.Line(n, T.CUT, TONE.dim, y, K.LINE)
			break
		end
		if entry.how then
			y = P.Place(V.how, entry.text, entry.tone, y, math.min(room, 4 * K.LINE))
		else
			n = n + 1
			y = P.Line(n, entry.text, entry.tone, y, room)
		end
	end
	return math.max(K.PANEL_MIN, math.min(K.PANEL_MAX, y + 6))
end

function P.List(state, top)
	local height = K.H - K.BOTTOM - top
	local visible = math.max(1, math.min(K.ROWS, math.floor(height / K.ROW)))
	V.visible = visible
	V.list:ClearAllPoints()
	V.list:SetPoint("TOPLEFT", V.frame, "TOPLEFT", K.PAD, -top)
	V.list:SetHeight(visible * K.ROW)
	V.entries = P.Entries(state)
	V.offset = math.max(0, math.min(V.offset, #V.entries - visible))
	for index, row in ipairs(V.rows) do
		local entry = index <= visible and V.entries[index + V.offset] or nil
		if entry then
			P.Row(row, state, entry)
		else
			row.entry = nil
			row.button:Hide()
		end
	end
end

function P.Empty()
	V.head:SetText(T.READING)
	V.word:SetText("")
	for _, text in ipairs(V.texts) do
		text:Hide()
	end
	V.how:Hide()
	for _, row in ipairs(V.rows) do
		row.entry = nil
		row.button:Hide()
	end
	V.summary:SetText("")
	V.ahead:SetText("")
	V.forWho:SetText("")
	V.panel:SetHeight(K.PANEL_MIN)
end

function P.Paint()
	local L = U.L()
	local frame = V.frame
	if not frame then
		return
	end
	V.title:SetText(L.sample and T.SAMPLE or T.TITLE)
	ns.ThemeTitle(V.title, { dark = "QUEST LINES", flat = L.sample and T.SAMPLE or T.TITLE })
	local line = L.D.lines[V.key or "set2"]
	V.about:SetText(line.about)
	U.Colour(V.about, TONE.dim)
	local state = P.State()
	local followed = V.key and L.IsFollowed(V.key)
	V.follow.label:SetText(followed and T.FOLLOWING or T.FOLLOW)
	V.follow.usable = not L.sample and state ~= nil and (followed or not state.complete)
	P.Look()
	if not state then
		P.Empty()
		return
	end
	local summary = state.complete and T.ALL_DONE or T.SUMMARY:format(state.count, state.total)
	local level = type(line.level) == "table" and (line.level[state.side or "A"] or line.level.A) or line.level
	local mine = not state.sample and L.who.level or nil
	if not state.complete and ns.Finite(level) and mine and mine < level then
		summary = summary .. ". " .. L.T.LEVEL:format(level, mine)
	end
	V.summary:SetText(summary)
	local tall = P.Panel(state)
	V.panel:SetHeight(tall)
	P.List(state, K.PANEL_Y + tall + 6)
	V.ahead:SetText(L.Ahead(state))
	U.Colour(V.ahead, TONE.dim)
	V.forWho:SetText(L.ForWho())
	U.Colour(V.forWho, TONE.dim)
end

function V.Scroll(delta)
	if not ns.Finite(delta) then
		return
	end
	V.offset = math.max(0, V.offset - (delta > 0 and 3 or -3))
	P.Paint()
end

function V.Show(key)
	local L = U.L()
	if not L.D.lines[key] then
		return
	end
	V.key, V.selected = key, nil
	if not L.sample then
		L.Remember(key)
		local state = L.State(key)
		if not (state and state.known and state.round == L.round) then
			L.RefreshNow()
		end
	end
	local state = P.State()
	V.offset = state and state.next and math.max(0, state.next - 4) or 0
	P.Paint()
end

function V.FollowClick()
	local L = U.L()
	if not V.follow.usable or not V.key or L.sample then
		return
	end
	if L.IsFollowed(V.key) then
		L.Stop(V.key)
	else
		L.Follow(V.key)
	end
	P.Paint()
end

function V.RowClick(row)
	local entry = row.entry
	if not entry then
		return
	end
	local state = P.State()
	if not state then
		return
	end
	if V.selected == entry.i then
		V.selected = nil
	else
		V.selected = entry.i
	end
	local mark = state.marks[entry.i]
	if (mark == "log" or mark == "ready") and not state.sample and type(_G.ToggleQuestLog) == "function" and type(ns.OpenAfterFight) == "function" then
		ns.OpenAfterFight(function()
			_G.ToggleQuestLog()
		end, "Flat UI: the quest log opens when the fight ends.")
	end
	P.Paint()
end

function V.RowTip(row)
	local entry = row.entry
	local state = P.State()
	if not entry or not state then
		return
	end
	local L = U.L()
	local info = L.Details(state, entry.i)
	local lines = {}
	for _, line in ipairs(info.who) do
		lines[#lines + 1] = { text = line }
	end
	for _, part in ipairs(L.NeedParts(info)) do
		lines[#lines + 1] = { text = part.text, tone = part.red and TONE.red or TONE.plain }
	end
	for _, line in ipairs(info.lines) do
		lines[#lines + 1] = { text = line }
	end
	if info.how then
		lines[#lines + 1] = { text = info.how }
	end
	local ids = {}
	for k, id in ipairs(info.ids) do
		if k <= 4 then
			ids[#ids + 1] = tostring(id)
		end
	end
	lines[#lines + 1] = { text = (#info.ids > 1 and T.IDS or T.ID):format(table.concat(ids, ", ") .. (#info.ids > 4 and ", ..." or "")) }
	if info.later then
		lines[#lines + 1] = { text = T.LATER }
	end
	U.Say(row.button, T.ROW:format(entry.i, info.name) .. "  " .. L.Word(info.mark), lines)
end

function V.IsOpen()
	if not V.frame then
		return false
	end
	local ok, shown = pcall(V.frame.IsShown, V.frame)
	return ok and shown == true
end

function V.Close(quiet)
	if V.frame then
		V.quiet = quiet == true or nil
		pcall(V.frame.Hide, V.frame)
		V.quiet = nil
	end
end

function V.Pick(key)
	local L = U.L()
	if L.D.lines[key or ""] then
		return key
	end
	local saved = L.Saved()
	if saved.open then
		return saved.open
	end
	if saved.follow[1] then
		return saved.follow[1]
	end
	if L.RefreshNow() then
		for _, each in ipairs(L.D.order) do
			if L.Started(L.Compute(each)) then
				return each
			end
		end
	end
	return L.D.order[1]
end

function V.Open(key)
	if not V.frame then
		U.Make()
	end
	key = V.Pick(key)
	V.key, V.selected = key, nil
	local L = U.L()
	if not L.sample then
		L.Remember(key)
	end
	if not V.IsOpen() then
		U.Place()
		V.frame:Show()
	end
	U.Raise()
	if U.Holding() then
		V.Close(true)
		return true
	end
	V.Show(key)
	return true
end

function ns.QuestLinesOpen(key)
	if not U.On() then
		print(U.L() and U.L().T.OFF or "")
		return false
	end
	return U.Run(V.Open, key)
end

function ns.QuestLinesToggle(key)
	if V.IsOpen() and (key == nil or key == V.key) then
		V.Close()
		return true
	end
	return ns.QuestLinesOpen(key)
end

function ns.QuestLinesIsOpen()
	return V.IsOpen()
end

function ns.QuestLinesLine()
	return V.key
end

function ns.QuestLinesShown()
	return U.On() and V.frame ~= nil
end

function ns.QuestLinesStart(x, y)
	return x, y
end

ns.OnScaleChanged(function()
	if V.frame and not V.moving then
		V.placed = nil
		U.Run(U.Place)
	end
end)

function ns.QuestLinesMoved()
	V.placed, V.dropped = nil, nil
	if V.frame then
		U.Run(U.Place)
	end
end

function ns.QuestLinesSync()
	if not V.frame then
		return
	end
	if not U.On() then
		V.Close(true)
		return
	end
	if V.IsOpen() then
		if U.Holding() then
			V.Close(true)
			return
		end
		U.Run(P.Paint)
	end
end

do
	local name = "FlatUIQuestLinesKey"
	_G["BINDING_NAME_CLICK " .. name .. ":LeftButton"] = "Quest lines window"
	local ok, button = pcall(CreateFrame, "Button", name, UIParent)
	if ok and type(button) == "table" then
		ns.Own[button] = true
		pcall(button.RegisterForClicks, button, "LeftButtonUp")
		button:SetScript("OnClick", function()
			local okRun, err = pcall(ns.QuestLinesToggle)
			if not okRun then
				geterrorhandler()(err)
			end
		end)
	end
end
