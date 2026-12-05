local _, ns = ...

local NAME = "FlatUIConfirm"
local WIDTH, PAD, GAP, BUTTON_W, BUTTON_H, LOWEST = 360, 16, 14, 120, 24, 84

local ui = {}

local function Shade(delta)
	local r, g, b = ns.Colour("general.backdrop")
	return math.min(1, math.max(0, r + delta)), math.min(1, math.max(0, g + delta)), math.min(1, math.max(0, b + delta))
end

local function Over(frame)
	local ok, over = pcall(frame.IsMouseOver, frame)
	return not ok or ns.IsSecret(over) or over ~= false
end

local function Keys(allowed)
	local box = ui.box
	if not box then
		return
	end
	local on = allowed ~= false and ui.asked ~= nil and not InCombatLockdown()
	if on then
		pcall(box.SetPropagateKeyboardInput, box, true)
	end
	pcall(box.EnableKeyboard, box, on)
end

local function Answer(yes)
	local ask = ui.asked
	ui.asked = nil
	if ui.box then
		ui.box:Hide()
	end
	Keys()
	if yes and ask and type(ask.accept) == "function" then
		local ok, err = pcall(ask.accept, ask.data)
		if not ok then
			geterrorhandler()(err)
		end
	end
end

local function Button(parent, yes)
	local button = CreateFrame("Frame", nil, parent)
	ns.Own[button] = true
	button:SetSize(BUTTON_W, BUTTON_H)
	local outline = ns.Outline(button, button, true)
	local label = ns.OwnText(button, "OVERLAY", "GameFontHighlight")
	if label then
		label:SetPoint("CENTER", button, "CENTER", 0, 0)
		label:SetWidth(BUTTON_W - 12)
		label:SetWordWrap(false)
	end
	local down, hover = false, false
	local function Paint()
		local r, g, b = Shade(hover and not down and 0.17 or 0.09)
		if outline then
			ns.SetOutlineFill(outline, r, g, b, 1)
		end
		if label then
			label:SetPoint("CENTER", button, "CENTER", 0, down and -1 or 0)
		end
	end
	button:EnableMouse(true)
	button:SetScript("OnEnter", function()
		hover = true
		Paint()
	end)
	button:SetScript("OnLeave", function()
		hover, down = false, false
		Paint()
	end)
	button:SetScript("OnHide", function()
		hover, down = false, false
		Paint()
	end)
	button:SetScript("OnMouseDown", function(_, which)
		down = which == "LeftButton"
		Paint()
	end)
	button:SetScript("OnMouseUp", function(self, which)
		local wanted = down and which == "LeftButton" and Over(self)
		down = false
		Paint()
		if wanted then
			Answer(yes)
		end
	end)
	Paint()
	return button, label, Paint
end

local function Build()
	local box = CreateFrame("Frame", NAME, UIParent)
	ns.Own[box] = true
	box:SetFrameStrata("DIALOG")
	box:SetSize(WIDTH, LOWEST)
	box:EnableMouse(true)
	pcall(box.SetClampedToScreen, box, true)
	local outline = ns.Outline(box, box, true)
	local text = ns.OwnText(box, "OVERLAY", "GameFontHighlight")
	if text then
		text:SetPoint("TOP", box, "TOP", 0, -PAD)
		text:SetWidth(WIDTH - 2 * PAD)
		text:SetJustifyH("CENTER")
		text:SetWordWrap(true)
	end
	local yes, yesLabel, paintYes = Button(box, true)
	local no, noLabel, paintNo = Button(box, false)
	yes:SetPoint("BOTTOMRIGHT", box, "BOTTOM", -GAP / 2, PAD)
	no:SetPoint("BOTTOMLEFT", box, "BOTTOM", GAP / 2, PAD)
	pcall(box.EnableKeyboard, box, false)
	local watch = CreateFrame("Frame")
	ns.Own[watch] = true
	pcall(watch.RegisterEvent, watch, "PLAYER_REGEN_DISABLED")
	pcall(watch.RegisterEvent, watch, "PLAYER_REGEN_ENABLED")
	watch:SetScript("OnEvent", function(_, event)
		Keys(event ~= "PLAYER_REGEN_DISABLED")
	end)
	box:SetScript("OnKeyDown", function(self, key)
		local escape = key == "ESCAPE"
		if not InCombatLockdown() then
			pcall(self.SetPropagateKeyboardInput, self, not escape)
		end
		if escape then
			Answer(false)
		end
	end)
	box:Hide()
	ui.box, ui.text, ui.yesLabel, ui.noLabel = box, text, yesLabel, noLabel
	function ui.Paint()
		local r, g, b = Shade(0.06)
		if outline then
			ns.SetOutlineFill(outline, r, g, b, 1)
		end
		paintYes()
		paintNo()
	end
end

local function Fit()
	local height = LOWEST
	if ui.text then
		local ok, tall = pcall(ui.text.GetStringHeight, ui.text)
		if ok and ns.Finite(tall) and tall > 0 then
			height = math.max(LOWEST, math.ceil(PAD + tall + GAP + BUTTON_H + PAD))
		end
	end
	ui.box:SetHeight(height)
end

local function Place()
	local box = ui.box
	if not box then
		return
	end
	local x, y
	if type(ns.MoverSpot) == "function" then
		x, y = ns.MoverSpot(NAME, "TOP")
	end
	box:ClearAllPoints()
	if ns.Finite(x) and ns.Finite(y) then
		box:SetPoint("TOP", UIParent, "BOTTOMLEFT", x, y)
	else
		box:SetPoint("TOP", UIParent, "TOP", 0, -135)
	end
end

local function Barred(ask)
	if type(InCinematic) == "function" then
		local ok, playing = pcall(InCinematic)
		if ok and not ns.IsSecret(playing) and playing == true then
			return true
		end
	end
	if not ask.whileDead and type(UnitIsDeadOrGhost) == "function" then
		local ok, dead = pcall(UnitIsDeadOrGhost, "player")
		if ok and not ns.IsSecret(dead) and dead == true then
			return true
		end
	end
	return false
end

function ns.Confirm(ask)
	if type(ask) ~= "table" or type(ask.text) ~= "string" or Barred(ask) then
		return false
	end
	if not ui.box then
		local ok, err = pcall(Build)
		if not ok then
			geterrorhandler()(err)
			return false
		end
	end
	ui.asked = ask
	if ui.text then
		ui.text:SetText(ask.text)
	end
	if ui.yesLabel then
		ui.yesLabel:SetText(ask.yes or "Yes")
	end
	if ui.noLabel then
		ui.noLabel:SetText(ask.no or "No")
	end
	Fit()
	Place()
	ui.Paint()
	ui.box:Show()
	Keys()
	return true
end

function ns.ConfirmShown(key)
	return ui.asked ~= nil and ui.box ~= nil and ui.box:IsShown() == true and (key == nil or ui.asked.key == key)
end

function ns.ConfirmHide(key)
	if not ns.ConfirmShown(key) then
		return false
	end
	ui.asked = nil
	ui.box:Hide()
	Keys()
	return true
end

function ns.ConfirmBoxShown()
	return ns.ConfirmShown() or (ns.Enabled("hud") and ns.Get("hud.meterClear") == "ask") or (ns.Enabled("errands") and ns.Get("errands.bulkBuy") == true)
end

function ns.ConfirmBoxHeight()
	if ui.box then
		local ok, height = pcall(ui.box.GetHeight, ui.box)
		if ok and ns.Finite(height) and height > 0 then
			return height
		end
	end
end

function ns.ConfirmBoxMoved()
	Place()
end
