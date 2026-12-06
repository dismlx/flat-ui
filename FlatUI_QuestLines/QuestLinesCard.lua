local _, ns = ...

local KEY, NAME = "questlines", "FlatUIQuestCard"
local C = { blocks = {}, frame = nil, over = false, placed = nil }
local K = { W = 240, PAD = 6, GAP = 6, TITLE = 14, STEP = 13, WHO = 12, NEED = 12, MORE = 12, X = -300, Y = -200, MOST = 3 }
local T = {
	MORE = "and %d more line: /flatui lines",
	MORES = "and %d more lines: /flatui lines",
	CLICK = "Click: the Quest lines window.",
	COUNTS = "%s: %d in your bags, %d in the bank",
	STEP = "%s%s:|r %s",
	PROGRESS = "%d of %d",
}
local TONE = { done = { 0.45, 0.80, 0.45 }, later = { 0.45, 0.80, 0.45 }, ready = { 1, 0.82, 0 }, next = { 1, 1, 1 }, part = { 1, 1, 1 },
	none = { 0.5, 0.5, 0.5 }, red = { 1, 0.35, 0.35 }, dim = { 0.66, 0.68, 0.62 } }
ns.QuestCard = C

function C.L()
	local engine = ns.QuestLines
	return type(engine) == "table" and engine or nil
end

function C.Own(object)
	ns.Own[object] = true
	return object
end

function C.Code(colour)
	return ("|cff%02x%02x%02x"):format(math.floor(colour[1] * 255 + 0.5), math.floor(colour[2] * 255 + 0.5), math.floor(colour[3] * 255 + 0.5))
end

function C.Accent()
	local ok, r, g, b = pcall(ns.WindowColour, "windows.accent")
	if ok and ns.Finite(r) and ns.Finite(g) and ns.Finite(b) then
		return { r, g, b }
	end
	return { 0.85, 0.85, 0.85 }
end

function C.Tone(mark)
	if mark == "log" then
		return C.Accent()
	end
	return TONE[mark] or TONE.next
end

function C.Label(parent, font, justify)
	local text = ns.OwnText(parent, "OVERLAY", font or "GameFontHighlightSmall")
	if not text then
		error("no font string", 0)
	end
	text:SetJustifyH(justify or "LEFT")
	text:SetWordWrap(false)
	return text
end

function C.Holding()
	local mode = ns.MoversMode
	return type(mode) == "table" and type(mode.Holding) == "function" and mode.Holding() == true
end

function C.Fighting()
	local L = C.L()
	return L ~= nil and L.Fighting()
end

function C.Wanted()
	local L = C.L()
	return L ~= nil and L.On() and ns.Get(KEY .. ".card") == true
end

function C.Lines()
	local L = C.L()
	if not C.Wanted() then
		return {}, 0
	end
	if L.sample then
		return { { key = "set2", state = L.SampleState() } }, 0
	end
	local list, rest = {}, 0
	for _, key in ipairs(L.Followed()) do
		local state = L.State(key)
		if state and state.known and not state.sample and not state.complete and state.next then
			if #list < K.MOST then
				list[#list + 1] = { key = key, state = state }
			else
				rest = rest + 1
			end
		end
	end
	return list, rest
end

function C.MakeBlock(index)
	local frame = C.frame
	local button = C.Own(CreateFrame("Button", nil, frame))
	local block = { button = button }
	button:RegisterForClicks("LeftButtonUp")
	button:SetWidth(K.W - K.PAD * 2)
	block.title = C.Label(button, "GameFontHighlight")
	block.title:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
	block.title:SetWidth(K.W - K.PAD * 2 - 60)
	block.count = C.Label(button, "GameFontHighlightSmall", "RIGHT")
	block.count:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
	block.count:SetWidth(60)
	block.step = C.Label(button, "GameFontHighlightSmall")
	block.step:SetPoint("TOPLEFT", button, "TOPLEFT", 0, -K.TITLE)
	block.step:SetWidth(K.W - K.PAD * 2)
	block.who = C.Label(button, "GameFontHighlightSmall")
	block.who:SetPoint("TOPLEFT", button, "TOPLEFT", 0, -(K.TITLE + K.STEP))
	block.who:SetWidth(K.W - K.PAD * 2)
	block.needs = C.Label(button, "GameFontHighlightSmall")
	block.needs:SetPoint("TOPLEFT", button, "TOPLEFT", 0, -(K.TITLE + K.STEP + K.WHO))
	block.needs:SetWidth(K.W - K.PAD * 2)
	block.needs:SetWordWrap(true)
	pcall(block.needs.SetMaxLines, block.needs, 2)
	button:SetScript("OnClick", function(_, mouse)
		if mouse == "LeftButton" and block.key then
			local open = ns.QuestLinesOpen
			if type(open) == "function" then
				open(block.key)
			end
		end
	end)
	button:SetScript("OnEnter", function()
		C.over = true
		C.Alpha()
		local L = C.L()
		if L then
			L.Run(C.Tip, block)
		end
	end)
	button:SetScript("OnLeave", function()
		C.over = false
		C.Alpha()
		C.Untip(button)
	end)
	C.blocks[index] = block
	return block
end

function C.Make()
	if C.frame then
		return C.frame
	end
	local frame = C.Own(CreateFrame("Frame", NAME, UIParent))
	frame:SetFrameStrata("MEDIUM")
	frame:SetClampedToScreen(true)
	pcall(frame.SetDontSavePosition, frame, true)
	frame:SetSize(K.W, 64)
	frame:Hide()
	C.frame = frame
	C.outline = ns.ThemeOutline(ns.SetOutlineArea(ns.Outline(frame, frame), "windows"), true)
	for index = 1, K.MOST do
		C.MakeBlock(index)
	end
	C.more = C.Label(frame, "GameFontHighlightSmall")
	C.more:SetWidth(K.W - K.PAD * 2)
	C.more:SetTextColor(TONE.dim[1], TONE.dim[2], TONE.dim[3], 1)
	return frame
end

function C.Look()
	local ok, r, g, b = pcall(ns.WindowColour, "general.backdrop")
	if not (ok and ns.Finite(r) and ns.Finite(g) and ns.Finite(b)) then
		r, g, b = 0.06, 0.06, 0.06
	end
	local value = ns.Get("windows.opacity")
	local alpha = ns.WindowOpacity(ns.Finite(value) and math.max(0, math.min(1, value / 100)) or 0.8)
	ns.SetOutlineFill(C.outline, r, g, b, alpha)
	ns.SetOutline(C.outline, true, true)
end

function C.Place()
	local frame = C.frame
	local x, y
	if type(ns.MoverSpot) == "function" then
		local ok, sx, sy = pcall(ns.MoverSpot, NAME, "TOPRIGHT")
		if ok and ns.Finite(sx) and ns.Finite(sy) then
			x, y = sx, sy
		end
	end
	local key = x and ("%.2f:%.2f"):format(x, y) or "start"
	if C.placed == key then
		return
	end
	C.placed = key
	frame:ClearAllPoints()
	if x then
		frame:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", x, y)
	else
		frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", K.X, K.Y)
	end
end

function C.Alpha()
	local frame = C.frame
	if not frame then
		return
	end
	local alpha = 1
	if C.Fighting() and not C.over then
		local value = ns.Get("hud.trackerCombat")
		alpha = ns.Finite(value) and math.max(0, math.min(1, value / 100)) or 1
	end
	frame:SetAlpha(alpha)
end

function C.Needs(info)
	local L = C.L()
	local parts = {}
	for _, part in ipairs(L.NeedParts(info)) do
		parts[#parts + 1] = part.red and (C.Code(TONE.red) .. part.text .. "|r") or part.text
	end
	return table.concat(parts, ", ")
end

function C.Fill(block, entry)
	local L = C.L()
	local state = entry.state
	local info = L.Details(state, state.next)
	block.key, block.info, block.state = entry.key, info, state
	block.title:SetText(state.line.label)
	block.count:SetText(T.PROGRESS:format(state.count, state.total))
	block.count:SetTextColor(TONE.dim[1], TONE.dim[2], TONE.dim[3], 1)
	block.step:SetText(T.STEP:format(C.Code(C.Tone(info.mark)), L.Word(info.mark), info.name))
	block.who:SetText(info.person or "")
	block.who:SetTextColor(TONE.dim[1], TONE.dim[2], TONE.dim[3], 1)
	local needs = C.Needs(info)
	block.needs:SetText(needs)
	local rows = 0
	if needs ~= "" then
		rows = 1
		local ok, width = pcall(block.needs.GetStringWidth, block.needs)
		if ok and ns.Finite(width) and width > K.W - K.PAD * 2 then
			rows = 2
		end
	end
	block.needs:SetHeight(math.max(1, rows * K.NEED))
	local height = K.TITLE + K.STEP + K.WHO + rows * K.NEED
	block.button:SetHeight(height)
	return height
end

function C.Paint()
	local list, rest = C.Lines()
	if #list == 0 or C.Holding() then
		if C.frame then
			C.frame:Hide()
		end
		return
	end
	local frame = C.Make()
	local y = K.PAD
	for index = 1, K.MOST do
		local block = C.blocks[index]
		local entry = list[index]
		if entry then
			if index > 1 then
				y = y + K.GAP
			end
			block.button:ClearAllPoints()
			block.button:SetPoint("TOPLEFT", frame, "TOPLEFT", K.PAD, -y)
			y = y + C.Fill(block, entry)
			block.button:Show()
		else
			block.key, block.info, block.state = nil, nil, nil
			block.button:Hide()
		end
	end
	if rest > 0 then
		C.more:ClearAllPoints()
		C.more:SetPoint("TOPLEFT", frame, "TOPLEFT", K.PAD, -(y + K.GAP))
		C.more:SetText((rest == 1 and T.MORE or T.MORES):format(rest))
		C.more:Show()
		y = y + K.GAP + K.MORE
	else
		C.more:SetText("")
		C.more:Hide()
	end
	frame:SetHeight(y + K.PAD)
	C.Look()
	C.Place()
	C.Alpha()
	frame:Show()
end

function C.Tooltip()
	local tip = _G.GameTooltip
	if type(tip) == "table" and not ns.IsSecret(tip) and not ns.Forbidden(tip) then
		return tip
	end
	return nil
end

function C.Untip(owner)
	local tip = C.Tooltip()
	if not tip then
		return
	end
	local ok, owned = pcall(tip.IsOwned, tip, owner)
	if ok and not ns.IsSecret(owned) and owned == true then
		pcall(tip.Hide, tip)
	end
end

function C.Tip(block)
	local tip, info, state = C.Tooltip(), block.info, block.state
	if not tip or not info or not pcall(tip.SetOwner, tip, block.button, "ANCHOR_LEFT") then
		return
	end
	local L = C.L()
	local dim, red = TONE.dim, TONE.red
	pcall(tip.AddLine, tip, state.line.label, 1, 1, 1)
	pcall(tip.AddLine, tip, L.Word(info.mark) .. ": " .. info.name, 1, 1, 1)
	for _, line in ipairs(info.who) do
		pcall(tip.AddLine, tip, line, dim[1], dim[2], dim[3], true)
	end
	for _, objective in ipairs(info.objectives or {}) do
		local tone = objective.finished and dim or red
		pcall(tip.AddLine, tip, objective.text, tone[1], tone[2], tone[3], true)
	end
	for _, item in ipairs(info.bring) do
		local tone = item.short and red or dim
		pcall(tip.AddLine, tip, T.COUNTS:format(("%s %d/%d"):format(item.name, item.have, item.need), item.bags, item.bank) .. (item.worn and L.T.WORN or ""), tone[1], tone[2], tone[3], true)
	end
	for _, part in ipairs({ info.gold or false, info.buy or false }) do
		if part then
			local tone = part.red and red or dim
			pcall(tip.AddLine, tip, part.text, tone[1], tone[2], tone[3], true)
		end
	end
	for _, gate in ipairs(info.gates) do
		local tone = gate.red and red or dim
		pcall(tip.AddLine, tip, gate.text, tone[1], tone[2], tone[3], true)
	end
	pcall(tip.AddLine, tip, T.CLICK, dim[1], dim[2], dim[3])
	pcall(tip.Show, tip)
end

function ns.QuestCardShown()
	local L = C.L()
	return C.Wanted() and #L.Followed() > 0
end

function ns.QuestCardStart(x, y)
	return x, y
end

function ns.QuestCardMoved()
	C.placed = nil
	if C.frame then
		local L = C.L()
		if L then
			L.Run(C.Place)
		end
	end
end

function ns.QuestCardSync()
	local L = C.L()
	if not L then
		return
	end
	if not C.Wanted() then
		if C.frame then
			C.frame:Hide()
		end
		return
	end
	L.Run(C.Paint)
end

function ns.QuestCardFrame()
	return C.frame
end
