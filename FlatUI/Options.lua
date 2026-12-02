local _, ns = ...

local root

local function RegisterCanvas()
	local frame = CreateFrame("Frame")
	ns.Own[frame] = true
	local text = ns.OwnText(frame, "ARTWORK", "GameFontHighlight")
	if text then
		text:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -16)
		text:SetText("The settings are in Flat UI's own window. /flatui opens it.")
	end
	local button = CreateFrame("Frame", nil, frame)
	ns.Own[button] = true
	button:SetSize(160, 24)
	button:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -42)
	button:EnableMouse(true)
	local outline = ns.Outline(button, button, true)
	ns.KeepOutline(outline)
	ns.SetOutlineFill(outline, 0.18, 0.18, 0.18, 1)
	local label = ns.OwnText(button, "OVERLAY", "GameFontHighlight")
	if label then
		label:SetPoint("CENTER", button, "CENTER", 0, 0)
		label:SetText("Open Flat UI")
	end
	local down = false
	button:SetScript("OnEnter", function()
		ns.SetOutlineFill(outline, 0.26, 0.26, 0.26, 1)
	end)
	button:SetScript("OnLeave", function()
		ns.SetOutlineFill(outline, 0.18, 0.18, 0.18, 1)
	end)
	button:SetScript("OnMouseDown", function(_, mouseButton)
		down = mouseButton == "LeftButton"
	end)
	button:SetScript("OnMouseUp", function(self, mouseButton)
		local wanted = down and mouseButton == "LeftButton"
		down = false
		local ok, over = pcall(self.IsMouseOver, self)
		if wanted and (not ok or ns.IsSecret(over) or over ~= false) and type(ns.OpenPanel) == "function" then
			local opened, err = pcall(ns.OpenPanel)
			if not opened then
				geterrorhandler()(err)
			end
		end
	end)
	root = Settings.RegisterCanvasLayoutCategory(frame, "Flat UI")
	Settings.RegisterAddOnCategory(root)
end

function ns.RegisterOptions()
	if root then
		return
	end
	if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
		RegisterCanvas()
	end
end

function ns.OptionsPage()
	return root ~= nil
end
