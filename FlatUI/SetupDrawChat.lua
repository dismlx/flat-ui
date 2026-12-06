local _, ns = ...

ns.SetupDrawings = ns.SetupDrawings or {}

local U = {}

U.CLASS = { HUNTER = { 0.67, 0.83, 0.45 }, PRIEST = { 1, 1, 1 }, ROGUE = { 1, 0.96, 0.41 }, MAGE = { 0.41, 0.8, 0.94 }, WARRIOR = { 0.78, 0.61, 0.43 } }
U.RED, U.GREEN, U.WHITE = { 0.8, 0.3, 0.22 }, { 0, 0.6, 0.1 }, { 1, 1, 1 }
U.FRIZ, U.GAME_FLAGS = "Fonts\\FRIZQT__.TTF", ""

function U.frame(parent, w, h)
	local f = CreateFrame("Frame", nil, parent)
	ns.Own[f] = true
	if w then
		f:SetSize(w, h)
	end
	return f
end

function U.tex(parent, layer, sub)
	local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
	ns.Own[t] = true
	return t
end

function U.text(parent)
	local t = ns.OwnText(parent, "OVERLAY", "GameFontHighlightSmall")
	if t then
		t:SetJustifyH("LEFT")
		t:SetWordWrap(false)
	end
	return t
end

function U.at(region, point, relative, relativePoint, x, y)
	region:ClearAllPoints()
	region:SetPoint(point, relative, relativePoint or point, x or 0, y or 0)
end

function U.font(fs, file, size, flags, shadow, colour)
	local ok, done = pcall(fs.SetFont, fs, file, size, flags or "")
	if not ok or done == false then
		pcall(fs.SetFont, fs, U.FRIZ, size, flags or "")
	end
	if fs.SetShadowOffset then
		pcall(fs.SetShadowOffset, fs, shadow and 1 or 0, shadow and -1 or 0)
	end
	if fs.SetShadowColor then
		pcall(fs.SetShadowColor, fs, 0, 0, 0, shadow and 1 or 0)
	end
	if colour then
		fs:SetTextColor(colour[1], colour[2], colour[3])
	end
end

function U.art(frame)
	local a = { fill = U.tex(frame, "BACKGROUND", -7), edges = {} }
	a.fill:SetAllPoints(frame)
	for i = 1, 4 do
		local e = U.tex(frame, "BORDER", 0)
		a.edges[i] = e
		if i == 1 then
			e:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
			e:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
			e:SetHeight(1)
		elseif i == 2 then
			e:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
			e:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
			e:SetHeight(1)
		elseif i == 3 then
			e:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
			e:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
			e:SetWidth(1)
		else
			e:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
			e:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
			e:SetWidth(1)
		end
	end
	return a
end

function U.artShow(a, shown, fill, edge)
	a.fill:SetColorTexture(fill[1], fill[2], fill[3], fill[4])
	a.fill:SetShown(shown)
	for _, e in ipairs(a.edges) do
		e:SetColorTexture(edge[1], edge[2], edge[3], 1)
		e:SetShown(shown)
	end
end

function U.gameLook(parent, point, relative, relativePoint, x, y)
	local t = U.text(parent)
	t:SetText("Game look")
	U.at(t, point, relative, relativePoint, x, y)
	return t
end

function U.gameLookShow(label, shown)
	label:SetShown(shown)
	U.font(label, U.FRIZ, 10, "", true, { 0.6, 0.6, 0.6 })
end

function U.outlined(frame, area, prefix)
	local o = ns.Outline(frame, frame, nil, prefix)
	return ns.SetOutlineArea(o, area)
end

function U.repaint(o)
	ns.SetOutlineBare(o, true)
	ns.SetOutlineBare(o, false)
end

function U.player()
	local name, class = "Priestly", "Mage"
	if type(UnitName) == "function" then
		local ok, value = pcall(UnitName, "player")
		if ok and not ns.IsSecret(value) and type(value) == "string" and value ~= "" then
			name = value
		end
	end
	if type(UnitClass) == "function" then
		local ok, value = pcall(UnitClass, "player")
		if ok and not ns.IsSecret(value) and type(value) == "string" and value ~= "" then
			class = value
		end
	end
	local r, g, b = ns.ClassColour()
	if not r then
		r, g, b = U.CLASS.MAGE[1], U.CLASS.MAGE[2], U.CLASS.MAGE[3]
	end
	return name, class, { r, g, b }
end

function U.classColour(token)
	if type(ns.ThemeClassTextRGB) == "function" then
		local r, g, b = ns.ThemeClassTextRGB(token)
		if r then
			return { r, g, b }
		end
	end
	return U.CLASS[token] or U.WHITE
end

function U.coloured(colour, text)
	return ("|cff%02x%02x%02x%s|r"):format(math.floor(colour[1] * 255 + 0.5), math.floor(colour[2] * 255 + 0.5), math.floor(colour[3] * 255 + 0.5), text)
end

do
	local instances = setmetatable({}, { __mode = "k" })
	local GAME_FACE, SIZE = "Fonts\\ARIALN.TTF", 14
	local WIDTH, HEIGHT, TAB, BOX, GAP, LEFT = 360, 112, 22, 26, 2, 40
	local STAMP = { none = "", hhmm = "03:27 ", hhmmss = "03:27:32 ", hhmmAm = "03:27 PM ", hhmmssAm = "03:27:32 PM ", hhmm24 = "15:27 ", hhmmss24 = "15:27:32 " }
	local PARTY, GUILD, GENERAL = { 0.67, 0.67, 1 }, { 0.25, 1, 0.25 }, { 1, 0.75, 0.75 }
	local LINES = {
		{ label = "[1. General]", colour = GENERAL, who = "Hunterly", class = "HUNTER", text = "any healer for Deadmines?", legacy = false },
		{ label = "[Party]", colour = PARTY, who = false, class = false, text = "on my way", legacy = true },
		{ label = "[Guild]", colour = GUILD, who = "Rogueish", class = "ROGUE", text = "pulling in two minutes", legacy = true },
		{ colour = { 1, 1, 0 }, text = "You receive loot: Linen Cloth." },
	}
	local TABS = { { "General", 76, true }, { "Combat Log", 88, false, nil, "COMBAT_LOG" }, { "Priestly", 68, false, { 1, 0.5, 1 }, "WHISPER" } }
	local KIN_STRIP, KIN_TINT = { 1, 0.7 }, { 0.22, 0.1 }

	local function Build(stage)
		local S = {}
		instances[stage] = S
		S.root = U.frame(stage, 640, 204)
		S.root:SetPoint("CENTER", stage, "CENTER", 0, 0)
		S.window = U.frame(S.root, WIDTH, HEIGHT)
		S.windowOutline = U.outlined(S.window, "chat")
		S.windowArt = U.art(S.window)
		S.lines = {}
		for i = 1, #LINES do
			S.lines[i] = U.text(S.window)
		end
		S.tabs = {}
		for i, def in ipairs(TABS) do
			local tab = { frame = U.frame(S.root, def[2], TAB), selected = def[3] == true, own = def[4], kin = def[5] }
			tab.outline = U.outlined(tab.frame, "chat")
			tab.tint = U.tex(tab.frame, "BACKGROUND", -6)
			tab.tint:SetAllPoints(tab.frame)
			tab.strip = U.tex(tab.frame, "ARTWORK", 7)
			tab.strip:SetPoint("BOTTOMLEFT", tab.frame, "BOTTOMLEFT", 0, 0)
			tab.strip:SetPoint("BOTTOMRIGHT", tab.frame, "BOTTOMRIGHT", 0, 0)
			tab.strip:SetHeight(3)
			tab.art = U.art(tab.frame)
			tab.label = U.text(tab.frame)
			tab.label:SetPoint("CENTER", tab.frame, "CENTER", 0, 0)
			tab.label:SetText(def[1])
			S.tabs[i] = tab
		end
		S.buttons = U.frame(S.root, 26, 74)
		S.buttonsArt = U.art(S.buttons)
		for i = 1, 3 do
			local square = U.tex(S.buttons, "ARTWORK", 1)
			square:SetSize(14, 14)
			square:SetPoint("TOP", S.buttons, "TOP", 0, -6 - (i - 1) * 22)
			square:SetColorTexture(0.7, 0.7, 0.7, 1)
		end
		S.box = { frame = U.frame(S.root, WIDTH, BOX) }
		S.box.outline = U.outlined(S.box.frame, "chat")
		S.box.art = U.art(S.box.frame)
		S.box.text = U.text(S.box.frame)
		S.box.text:SetPoint("LEFT", S.box.frame, "LEFT", 8, 0)
		S.typing = { frame = U.frame(S.root, 220, BOX) }
		S.typing.outline = U.outlined(S.typing.frame, "chat")
		S.typing.art = U.art(S.typing.frame)
		S.typing.text = U.text(S.typing.frame)
		S.typing.text:SetPoint("LEFT", S.typing.frame, "LEFT", 8, 0)
		S.gameLook = U.gameLook(S.root, "BOTTOMLEFT", S.root, "BOTTOMLEFT", LEFT, 4)
		return S
	end

	local function Draw(stage)
		local S = instances[stage]
		if not S then
			return
		end
		local on = ns.Get("chat.enabled") == true
		local frames, tabsOn, buttonsOn, boxOn = on and ns.Get("chat.frames") == true, on and ns.Get("chat.tabs") == true,
			on and ns.Get("chat.buttons") == true, on and ns.Get("chat.editbox") == true
		local place = on and ns.Get("chat.inputPlace") or "below"
		local y0 = 20
		local windowY, tabsY, boxY = y0 + BOX + GAP, y0 + BOX + GAP + HEIGHT + GAP, y0
		if place == "above" then
			windowY, tabsY, boxY = y0, y0 + HEIGHT + GAP, y0 + HEIGHT + GAP + TAB + GAP
		end
		U.at(S.window, "BOTTOMLEFT", S.root, "BOTTOMLEFT", LEFT, windowY)
		U.at(S.buttons, "BOTTOMLEFT", S.root, "BOTTOMLEFT", 8, windowY + HEIGHT - 74)
		U.at(S.box.frame, "BOTTOMLEFT", S.root, "BOTTOMLEFT", LEFT, boxY)
		U.at(S.typing.frame, "BOTTOMLEFT", S.root, "BOTTOMLEFT", LEFT + WIDTH + 24, y0 + 60)
		local alpha = ns.Get("chat.opacity") / 100
		local r, g, b = ns.Colour("general.backdrop")
		ns.SetOutlineFill(S.windowOutline, r, g, b, alpha)
		ns.SetOutlineEdges(S.windowOutline, ns.Get("chat.frameBorder") ~= false)
		ns.SetOutline(S.windowOutline, frames and alpha > 0, frames and alpha > 0)
		U.artShow(S.windowArt, not frames, { 0, 0, 0, 0.4 }, { 0.45, 0.45, 0.45 })
		U.repaint(S.windowOutline)
		local x = LEFT
		local kinOn = tabsOn and ns.Get("chat.tabByWindow") == true
		for _, tab in ipairs(S.tabs) do
			U.at(tab.frame, "BOTTOMLEFT", S.root, "BOTTOMLEFT", x, tabsY)
			x = x + tab.frame:GetWidth() + GAP
			ns.SetOutline(tab.outline, tabsOn, tabsOn)
			local sr, sg, sb
			if tabsOn and tab.selected then
				sr, sg, sb = ns.Colour("windows.accent")
				if tab.own then
					sr, sg, sb = tab.own[1], tab.own[2], tab.own[3]
				end
			end
			ns.SetOutlineColour(tab.outline, sr, sg, sb)
			U.artShow(tab.art, not tabsOn, { 0.2, 0.2, 0.2, tab.selected and 0.85 or 0.5 }, { 0.2, 0.2, 0.2 })
			local kr, kg, kb
			if kinOn and tab.kin and type(ns.ChatTabKin) == "function" then
				kr, kg, kb = ns.ChatTabKin(tab.kin)
				if not kr and tab.own then
					kr, kg, kb = tab.own[1], tab.own[2], tab.own[3]
				end
			end
			local which = tab.selected and 1 or 2
			if kr then
				tab.tint:SetColorTexture(kr, kg, kb, KIN_TINT[which])
				tab.strip:SetColorTexture(kr, kg, kb, KIN_STRIP[which])
			end
			tab.tint:SetShown(kr ~= nil)
			tab.strip:SetShown(kr ~= nil)
			local plain = tab.selected and U.WHITE or { 0.78, 0.78, 0.78 }
			U.font(tab.label, U.FRIZ, 12, "", true, (not kinOn and tab.own) or plain)
			U.repaint(tab.outline)
		end
		U.artShow(S.buttonsArt, not buttonsOn, { 0.2, 0.2, 0.2, 0.85 }, { 0.45, 0.45, 0.45 })
		S.box.frame:SetAlpha((on and ns.Get("chat.inputIdle") or 35) / 100)
		ns.SetOutline(S.box.outline, boxOn, boxOn)
		ns.SetOutlineColour(S.box.outline, nil, nil, nil)
		U.artShow(S.box.art, not boxOn, { 0.1, 0.1, 0.1, 0.9 }, { 0.45, 0.45, 0.45 })
		U.repaint(S.box.outline)
		local mode = ns.Get("chat.inputFocus")
		local fr, fg, fb
		if boxOn and mode == "accent" then
			fr, fg, fb = ns.Colour("windows.accent")
		elseif boxOn and mode ~= "plain" then
			fr, fg, fb = PARTY[1], PARTY[2], PARTY[3]
		end
		ns.SetOutline(S.typing.outline, boxOn, boxOn)
		ns.SetOutlineColour(S.typing.outline, fr, fg, fb)
		U.artShow(S.typing.art, not boxOn, { 0.1, 0.1, 0.1, 0.9 }, PARTY)
		U.repaint(S.typing.outline)
		U.gameLookShow(S.gameLook, not frames or not tabsOn or not buttonsOn or not boxOn)
		local file, flags, shadow = GAME_FACE, U.GAME_FLAGS, true
		if on then
			file = ns.FontFile(ns.Get("chat.font")) or GAME_FACE
			flags = ns.OutlineFlags(ns.Get("chat.outline")) or U.GAME_FLAGS
			shadow = ns.Get("chat.shadow") ~= false
		end
		local stamp = STAMP[ns.Get("chat.timestamps")] or ""
		local colourMode = ns.Get("chat.classColour")
		local name, _, mine = U.player()
		for i, line in ipairs(LINES) do
			local fs = S.lines[i]
			local text = line.text
			if line.label then
				local who = line.who or name
				local byClass = colourMode == "always" or (colourMode == "channel" and line.legacy)
				if byClass then
					who = U.coloured(line.who and U.classColour(line.class) or mine, who)
				end
				text = line.label .. " " .. who .. ": " .. text
			end
			fs:SetText(stamp .. text)
			U.font(fs, file, SIZE, flags, shadow, line.colour)
			U.at(fs, "TOPLEFT", S.window, "TOPLEFT", 8, -8 - (i - 1) * (SIZE + 4))
			fs:SetWidth(WIDTH - 16)
		end
		S.box.text:SetText("Say:")
		U.font(S.box.text, file, SIZE, flags, shadow, U.WHITE)
		S.typing.text:SetText("Party: ready")
		U.font(S.typing.text, file, SIZE, flags, shadow, PARTY)
	end

	local drawing = { draw = Draw, parts = {} }
	local partsOf = setmetatable({}, { __mode = "k" })
	function drawing.partsOf(stage)
		return partsOf[stage]
	end
	drawing.build = function(stage)
		local S = Build(stage)
		local p = {}
		partsOf[stage], drawing.parts = p, p
		p.window, p.tabs, p.buttons, p.lines, p.input, p.typing = S.window, S.tabs[1].frame, S.buttons, S.lines[1], S.box.frame, S.typing.frame
		p["chat.frames"], p["chat.opacity"], p["chat.frameBorder"] = S.window, S.window, S.window
		p["chat.lookOwn"], p["chat.lookBorder"], p["chat.lookBack"], p["chat.lookBackAlpha"] = S.window, S.window, S.tabs[1].frame, S.tabs[1].frame
		p["chat.tabs"], p["chat.buttons"] = S.tabs[1].frame, S.buttons
		p["chat.tabByWindow"] = S.tabs[2].frame
		p["chat.editbox"], p["chat.inputPlace"], p["chat.inputIdle"] = S.box.frame, S.box.frame, S.box.frame
		p["chat.inputFocus"] = S.typing.frame
		p["chat.timestamps"], p["chat.classColour"], p["chat.font"], p["chat.outline"], p["chat.shadow"] = S.lines[1], S.lines[1], S.lines[1], S.lines[1], S.lines[1]
		p["chat.enabled"] = S.root
		return S
	end
	ns.SetupDrawings["mock-chat"] = drawing
end

do
	local instances = setmetatable({}, { __mode = "k" })
	local TITLE, TEXT = 14, 12
	local LABEL = 16
	local WIDTH, PAD, GAP, BAR_FILE = 190, 8, 14, "Interface\\TargetingFrame\\UI-TargetingFrame-BarFill"
	local EPIC = { 0.64, 0.21, 0.93 }
	local GREY, YELLOW = { 0.8, 0.8, 0.8 }, { 1, 0.82, 0 }
	local GAME_GREEN = { 0, 1, 0 }
	local DEFS

	local function Build(stage)
		local S = { tips = {} }
		instances[stage] = S
		S.root = U.frame(stage, 602, 146)
		S.root:SetPoint("CENTER", stage, "CENTER", 0, 0)
		local name, class, mine = U.player()
		DEFS = {
			{ id = "item", title = "Staff of Jordan", colour = EPIC, lines = { { "Binds when equipped", U.WHITE }, { "Two-Hand Staff", U.WHITE }, { "+12 Intellect", { 0, 1, 0 } } } },
			{ id = "mob", title = "Defias Pillager", colour = U.RED, unit = "mob", health = U.RED, lines = { { "Level 18 Humanoid", YELLOW } } },
			{ id = "player", title = name, colour = U.WHITE, unit = "player", health = U.GREEN, mine = mine, lines = { { "Level 12 " .. class, YELLOW } } },
		}
		for i, def in ipairs(DEFS) do
			local tip = { def = def, frame = U.frame(S.root, WIDTH, 80) }
			tip.outline = ns.ThemeOutline(U.outlined(tip.frame, "chat", "tip"))
			tip.art = U.art(tip.frame)
			tip.title = U.text(tip.frame)
			tip.lines = {}
			for n = 1, 5 do
				tip.lines[n] = U.text(tip.frame)
			end
			if def.unit then
				local bar = CreateFrame("StatusBar", nil, tip.frame)
				ns.Own[bar] = true
				bar:SetStatusBarTexture(BAR_FILE)
				bar:SetMinMaxValues(0, 10000)
				bar:SetValue(7000)
				tip.bar = bar
				tip.barOutline = ns.ThemeOutline(ns.ThemeCalm(U.outlined(bar, "chat"), "trough"))
			end
			tip.label = U.gameLook(tip.frame, "TOPLEFT", tip.frame, "BOTTOMLEFT", 0, -2)
			S.tips[i] = tip
		end
		return S
	end

	local function Lines(def)
		local list = {}
		for _, line in ipairs(def.lines) do
			list[#list + 1] = line
		end
		if def.unit == "mob" and ns.Get("chat.enabled") == true and ns.Get("chat.tooltips") == true and ns.Get("chat.kindWord") then
			list[#list + 1] = { ns.KINDS.rareelite.word, ns.KINDS.rareelite.colour }
		end
		if def.id == "item" and ns.Get("chat.enabled") == true then
			if ns.Get("chat.ids") then
				list[#list + 1] = { "Item ID: 873", GREY }
			end
			if ns.Get("chat.count") then
				list[#list + 1] = { "Count: 3 in bags", GREY }
			end
		end
		return list
	end

	local function Border(def)
		if def.id == "item" then
			return ns.Get("chat.quality") and def.colour or nil
		end
		local mode = ns.Get("chat.unitBorder")
		if def.unit == "mob" then
			if mode ~= "plain" then
				return def.colour
			end
			return ns.Get("chat.kindBorder") and ns.KINDS.rareelite.colour or nil
		end
		if mode == "class" then
			return def.mine
		elseif mode == "reaction" then
			return U.WHITE
		end
		return nil
	end

	local function Draw(stage)
		local S = instances[stage]
		if not S or type(ns.TipFill) ~= "function" then
			return
		end
		local mod = ns.Get("chat.enabled") == true
		local on = mod and ns.Get("chat.tooltips") == true
		local share = mod and ns.Get("chat.tipScale") / 100 or 1
		local titleSize = TITLE * (mod and ns.Get("chat.tipTitleSize") / 100 or 1) * share
		local textSize = TEXT * (mod and ns.Get("chat.tipTextSize") / 100 or 1) * share
		local width = WIDTH * share * math.max(1, mod and ns.Get("chat.tipTitleSize") / 100 or 1, mod and ns.Get("chat.tipTextSize") / 100 or 1)
		local pad = PAD * share
		local fr, fg, fb, fa, top, bottom = ns.TipFill()
		local dark = type(ns.ThemeDark) == "function" and ns.ThemeDark() == true
		local x, high = 0, 0
		for _, tip in ipairs(S.tips) do
			local def = tip.def
			local list = Lines(def)
			local bar = tip.bar
			local barOn = bar and not (mod and ns.Get("chat.barHide") == true)
			local barHeight = (mod and ns.Get("chat.barHeight") or 8) * share
			local height = pad * 2 + titleSize + 4 * share + #list * (textSize + 3 * share) + (barOn and (barHeight + 6 * share) or 0)
			tip.frame:SetSize(width, height)
			U.at(tip.frame, "BOTTOMLEFT", S.root, "BOTTOMLEFT", x, LABEL)
			x = x + width + GAP
			high = math.max(high, height)
			ns.SetOutlineFill(tip.outline, fr, fg, fb, fa)
			ns.SetOutlineShade(tip.outline, top, bottom)
			if dark and tip.outline and tip.outline.glow == nil then
				ns.ThemeOutline(tip.outline, true)
			end
			local r, g, b
			if on then
				local border = Border(def)
				if border then
					r, g, b = border[1], border[2], border[3]
				end
			end
			if r == nil and dark and ns.Get("chat.tipOwn") == true then
				r, g, b = ns.Colour("chat.tipBorder")
			end
			ns.SetOutlineColour(tip.outline, r, g, b)
			ns.SetOutline(tip.outline, on, on)
			U.artShow(tip.art, not on, { 0.06, 0.06, 0.12, 0.9 }, { 0.5, 0.5, 0.6 })
			U.repaint(tip.outline)
			U.gameLookShow(tip.label, not on)
			local name = def.colour
			if def.unit == "player" then
				local tr, tg, tb = ns.ClassTextColour()
				name = (mod and ns.Get("chat.nameClass") == true) and (tr and { tr, tg, tb } or def.mine) or U.WHITE
			end
			tip.title:SetText(def.title)
			U.font(tip.title, U.FRIZ, titleSize, "", true, name)
			U.at(tip.title, "TOPLEFT", tip.frame, "TOPLEFT", pad, -pad)
			for n, fs in ipairs(tip.lines) do
				local line = list[n]
				fs:SetShown(line ~= nil)
				if line then
					fs:SetText(line[1])
					U.font(fs, U.FRIZ, textSize, "", true, line[2])
					U.at(fs, "TOPLEFT", tip.frame, "TOPLEFT", pad, -(pad + titleSize + 4 * share + (n - 1) * (textSize + 3 * share)))
				end
			end
			if bar then
				bar:SetShown(barOn)
				bar:SetSize(width - pad * 2, barHeight)
				U.at(bar, "BOTTOMLEFT", tip.frame, "BOTTOMLEFT", pad, pad)
				local health = mod and ns.Get("chat.health") == true
				if health then
					local id, file = ns.Get("chat.barTexture"), nil
					if id ~= "default" then
						file = ns.BarTexture(id) or false
					end
					ns.FlatFill(bar, 1, 1, 1, BAR_FILE, true, file)
				else
					ns.RestoreFill(bar)
				end
				local tint = mod and ns.Get("chat.barColour") == "class" and (def.mine or def.health) or GAME_GREEN
				bar:SetStatusBarColor(tint[1], tint[2], tint[3])
				ns.SetOutline(tip.barOutline, health and barOn, health and barOn)
				U.repaint(tip.barOutline)
				if dark and tip.band == nil then
					tip.band = ns.BandMake(bar, bar:GetStatusBarTexture()) or false
				end
				if tip.band then
					local pal
					if dark and health and barOn and def.unit == "mob" then
						pal = ns.BandNamed("hostile")
					elseif dark and health and barOn then
						local cr, cg, cb = ns.ClassColour()
						if not cr then
							cr, cg, cb = def.mine[1], def.mine[2], def.mine[3]
						end
						pal = ns.BandFrom(cr, cg, cb)
					end
					ns.BandPaint(tip.band, pal)
				end
			end
		end
		S.root:SetSize(math.max(x - GAP, 1), math.max(high + LABEL, 1))
	end

	local drawing = { draw = Draw, parts = {} }
	drawing.build = function(stage)
		local S = Build(stage)
		local p = drawing.parts
		local item, mob, player = S.tips[1], S.tips[2], S.tips[3]
		p.item, p.unit, p.player = item.frame, mob.frame, player.frame
		for _, key in ipairs({ "enabled", "tooltips", "tipBackground", "tipOpacity", "tipShading", "tipOwn", "tipBorder", "tipScale" }) do
			p["chat." .. key] = key == "tipScale" and S.root or item.frame
		end
		p["chat.quality"] = item.frame
		p["chat.kindWord"], p["chat.kindBorder"], p["chat.unitBorder"] = mob.frame, mob.frame, mob.frame
		p["chat.nameClass"] = player.title
		p["chat.tipTitleSize"], p["chat.tipTextSize"] = item.title, item.lines[1]
		p["chat.health"], p["chat.barHide"], p["chat.barHeight"], p["chat.barTexture"] = mob.bar, mob.bar, mob.bar, mob.bar
		p["chat.barColour"] = player.bar
		p["chat.ids"], p["chat.count"] = item.lines[4], item.lines[5]
		return S
	end
	ns.SetupDrawings["mock-tooltip"] = drawing
end

do
	local instances = setmetatable({}, { __mode = "k" })
	local SHAPE
	local WIDE, HIGH, PLATE_X, PLATE_Y, OWN_X = 650, 204, 150, 44, 430
	local BURST_AGE = 0.03
	local ENEMY = {
		{ text = "412", school = 1, age = 1.3 },
		{ text = "412", flag = "GLANCING", school = 1, age = 1.05 },
		{ text = "215", heal = true, age = 0.8 },
		{ text = "510", school = 4, age = 0.6, name = "Fireball" },
		{ text = "Dodge", word = true, age = 0.4 },
		{ text = "824", flag = "CRITICAL", school = 1, crit = true, age = 0.12 },
	}
	local OWN = {
		{ text = "-412", level = "take", colour = { 1, 0.1, 0.1 }, side = true, damage = true },
		{ text = "-824", level = "take", colour = { 1, 0.1, 0.1 }, crit = true, damage = true },
		{ text = "+300", level = "take", colour = { 0.1, 1, 0.1 }, heal = true },
		{ text = "Dodge", level = "more", colour = { 1, 1, 1 }, side = true, word = true },
		{ text = "+20", level = "more", colour = { 0.41, 0.8, 0.94 } },
		{ text = "-510", level = "take", colour = { 0.79, 0.3, 0.85 }, school = 16 },
	}
	local OWN_TOP, OWN_LENGTH = 150, 120
	local FRIEND = {
		{ text = "350", kind = "damage", age = 1, school = 1 },
		{ text = "520", kind = "heal", age = 0.7 },
		{ text = "60", kind = "damage", pet = true, age = 0.45, school = 4 },
		{ text = "Miss", kind = "word", age = 0.25 },
	}
	local FRIEND_X, FRIEND_FRAME_Y, FRIEND_PLATE_Y = 330, 150, 44
	local OUT = {
		{ text = "412", school = 1, icon = "swing" },
		{ text = "824", school = 4, crit = true, icon = "spell", name = "Fireball" },
		{ text = "Dodge", word = true },
	}
	local OUT_X, OUT_LOW, OUT_LENGTH, OUT_GAP = 545, 18, 168, 0.85
	local SWING_ICON, SPELL_ICON = "Interface\\Icons\\INV_Sword_04", "Interface\\Icons\\Spell_Fire_FlameBolt"
	local INLINE = "|T%s:0:0:0:0:64:64:5:59:5:59|t "

	local function Build(stage)
		SHAPE = ns.CombatShape
		local S = { enemy = {}, own = {}, out = {} }
		instances[stage] = S
		S.root = U.frame(stage, WIDE, HIGH)
		S.root:SetPoint("CENTER", stage, "CENTER", 0, 0)
		S.root:SetClipsChildren(true)
		S.plate = U.frame(S.root, 120, 30)
		S.plate:SetPoint("CENTER", S.root, "BOTTOMLEFT", PLATE_X, PLATE_Y)
		S.plateName = U.text(S.plate)
		S.plateName:SetPoint("TOP", S.plate, "TOP", 0, 0)
		S.plateName:SetText("Defias Pillager")
		U.font(S.plateName, U.FRIZ, 10, "", true, U.WHITE)
		S.bar = U.frame(S.plate, 120, 10)
		S.bar:SetPoint("BOTTOM", S.plate, "BOTTOM", 0, 0)
		S.barOutline = U.outlined(S.bar, ns.Installed("nameplates") and "nameplates" or nil)
		S.barBack = U.tex(S.bar, "BACKGROUND", -6)
		S.barBack:SetAllPoints(S.bar)
		S.barBack:SetColorTexture(0.06, 0.06, 0.06, 1)
		S.barFill = U.tex(S.bar, "ARTWORK", 0)
		S.barFill:SetPoint("TOPLEFT", S.bar, "TOPLEFT", 0, 0)
		S.barFill:SetPoint("BOTTOMLEFT", S.bar, "BOTTOMLEFT", 0, 0)
		S.barFill:SetWidth(84)
		S.barFill:SetColorTexture(0.8, 0.18, 0.18, 1)
		S.front = U.frame(S.root, 1, 1)
		S.front:SetPoint("BOTTOMLEFT", S.root, "BOTTOMLEFT", 0, 0)
		for i = 1, #ENEMY do
			S.enemy[i] = U.text(S.front)
			S.enemy[i]:SetWordWrap(false)
		end
		for i = 1, #OWN do
			S.own[i] = U.text(S.front)
			S.own[i]:SetWordWrap(false)
		end
		for i = 1, #OUT do
			S.out[i] = U.text(S.front)
			S.out[i]:SetWordWrap(false)
		end
		S.friends = {}
		for index, spec in ipairs({ { "frames", FRIEND_FRAME_Y, 100, 30 }, { "plates", FRIEND_PLATE_Y, 100, 12 } }) do
			local unit = { where = spec[1], frame = U.frame(S.root, spec[3], spec[4]), numbers = {} }
			unit.frame:SetPoint("CENTER", S.root, "BOTTOMLEFT", FRIEND_X, spec[2])
			unit.art = U.art(unit.frame)
			U.artShow(unit.art, true, { 0.06, 0.06, 0.06, 1 }, { 0.3, 0.3, 0.3 })
			for i = 1, #FRIEND do
				unit.numbers[i] = U.text(S.front)
				unit.numbers[i]:SetWordWrap(false)
			end
			S.friends[index] = unit
		end
		return S
	end

	local function Height(base, crit, age, pops, burst)
		local settle = base * (crit and SHAPE.pop.crit or 1)
		if burst and crit then
			return (ns.CombatBurstHeight(settle, age))
		end
		if not pops then
			return settle
		end
		return (ns.CombatPopHeight(settle, base * (crit and SHAPE.pop.critPeak or SHAPE.pop.peak), age))
	end

	local function Alpha(age, fade, life)
		if age <= fade then
			return 1
		end
		return math.max(0, 1 - (age - fade) / (life - fade))
	end

	local function SwingIcon()
		if type(C_Spell) == "table" and type(C_Spell.GetSpellTexture) == "function" then
			local ok, file = pcall(C_Spell.GetSpellTexture, 6603)
			if ok and not ns.IsSecret(file) and type(file) == "number" then
				return file
			end
		end
		return SWING_ICON
	end

	local function Width(fs, guess)
		local ok, w = pcall(fs.GetStringWidth, fs)
		if ok and not ns.IsSecret(w) and type(w) == "number" and w == w and w > 0 then
			return w
		end
		return guess
	end

	local function DrawOut(S, look)
		local shown = ns.Get("combattext.enabled") ~= false and ns.Get("combattext.where") ~= "over"
		local scroll, style = SHAPE.scroll, ns.Get("combattext.outStyle")
		local dir = ns.Get("combattext.outDir") == "down" and -1 or 1
		local start0 = dir == 1 and OUT_LOW or OUT_LOW + OUT_LENGTH
		local life = style == "static" and scroll.still or scroll.life[ns.Get("combattext.speed")] or scroll.life.normal
		local hold = style == "static" and scroll.stillHold or scroll.hold
		local base = SHAPE.text * (ns.ScrollSize and ns.ScrollSize("out") or ns.Get("combattext.size")) / 100
		local path = style == "straight" or style == "arc"
		local icons = ns.Get("combattext.whose") == "one" and ns.Get("combattext.icons") or "off"
		local named = ns.Get("combattext.whose") == "one" and ns.Get("combattext.abilityName") == "every"
		local snapshot = OUT_GAP * (#OUT - 1) + 0.1
		local newest, spots, over = {}, {}, 0
		local words = ns.CombatWordSize()
		for i, sample in ipairs(OUT) do
			local fs = S.out[i]
			fs:SetShown(shown)
			if shown then
				local size = base * (sample.word and words or 1)
				local height = size * (sample.crit and scroll.crit or 1)
				local text, r, g, b = sample.text, 1, 1, 1
				if sample.word then
					text = ns.CombatParen(text)
				else
					r, g, b = ns.CombatColour(sample.school, look.bySchool, look.palette)
					local icon = (sample.icon == "swing" and icons == "all" and SwingIcon()) or (sample.icon == "spell" and (icons == "all" or icons == "spells") and SPELL_ICON)
					if icon then
						text = INLINE:format(tostring(icon)) .. text
					end
					if named and sample.name then
						text = text .. " " .. sample.name
					end
				end
				fs:SetText(text)
				U.font(fs, look.file, height, look.flags, look.shadow, { r, g, b })
				local start, rx, ry = OUT_GAP * (i - 1), 0, dir * (i - 1) * height * scroll.line
				if path then
					local half = Width(fs, height * #sample.text * 0.5) / 2
					local unit = math.min(ns.ScrollPitch(base, half), (WIDE - OUT_X - 8) / 2)
					local lane
					lane, start = ns.ScrollLane(newest, height, start, (named and sample.name) and 2 or nil, unit, half)
					rx, ry = scroll.lanes[lane] * unit, 0
					newest[lane] = { start = start, height = height, life = life, length = OUT_LENGTH, serial = i, on = true, rx = rx, half = half }
				end
				local age = snapshot - start
				local u = math.max(0, age / life)
				local dx, dy = ns.ScrollPath(style, u, OUT_LENGTH, dir, 1, scroll.arcs[ns.Get("combattext.arcWidth")])
				local h = Height(size, sample.crit, math.max(0, age), look.pops)
				U.font(fs, look.file, h, look.flags, look.shadow, { r, g, b })
				local seen = not (age < 0 or u >= 1)
				fs:SetAlpha(seen and ns.ScrollAlpha(u, hold) or 0)
				local w = Width(fs, 0)
				local x = OUT_X + rx + dx
				spots[i] = { x = x, y = start0 + ry + dy, h = h }
				if seen then
					over = math.max(over, x + w / 2 - (WIDE - 6))
				end
			end
		end
		for i, spot in pairs(spots) do
			local half = spot.h / 2 + 2
			U.at(S.out[i], "CENTER", S.root, "BOTTOMLEFT", spot.x - over, math.max(half, math.min(HIGH - half, spot.y)))
		end
	end

	local function Draw(stage)
		SHAPE = ns.CombatShape
		local S = instances[stage]
		if not S then
			return
		end
		local font, outline, shadow = ns.Get("combattext.font"), ns.Get("combattext.outline"), ns.Get("combattext.shadow") == true
		local file, flags = ns.CombatFont(font, outline)
		local pops = ns.Get("combattext.pop") == "pop"
		local rise, size = ns.Get("combattext.height") - SHAPE.heightGame, ns.Get("combattext.size") / 100
		local movement, loose, higher = ns.Get("combattext.movement"), ns.Get("combattext.spread") == "loose", ns.Get("combattext.crit") == "higher"
		local word, bySchool = ns.Get("combattext.partial") == "word", ns.Get("combattext.school") == true
		local kinds = ns.Get("combattext.partial") == "smaller"
		local words = ns.CombatWordSize()
		local game = ns.Get("combattext.source") == "game"
		local enemyFile, enemyFlags, enemyShadow = file, flags, shadow
		if game then
			enemyFile, enemyFlags = ns.CombatFont("friz", "none")
			enemyShadow, word, bySchool, kinds = true, false, false, false
		end
		local chosen = ns.Get("combattext.style") == "classic"
		local classic = chosen and not game
		local cls = SHAPE.classic
		local signs = ns.Get("combattext.classicSigns") == true
		local palette = classic and ns.Get("combattext.classicColour") or nil
		local life = cls.life * (ns.Get("combattext.classicTime") or 100) / 100
		local fade = life * cls.fadeFrom
		local risen = ns.Get("combattext.classicRise") or 100
		S.front:SetFrameLevel(S.plate:GetFrameLevel() + (game and -1 or 3))
		ns.SetOutline(S.barOutline, true, true)
		U.repaint(S.barOutline)
		local grow = ns.CombatGrow(SHAPE.text * size)
		local lanes = ns.CombatLanes(loose and ns.Get("combattext.spreadWidth") or 0, grow)
		local apart, rows = ns.Get("combattext.overlap") == "apart", ns.Get("combattext.rows")
		local placed = {}
		local named = not game and ns.Get("combattext.whose") == "one" and ns.Get("combattext.abilityName") == "every"
		for i, sample in ipairs(ENEMY) do
			local fs = S.enemy[i]
			local after = (named and sample.name) and (" " .. sample.name) or ""
			local move = ns.CombatMove(movement, sample.crit and not game and not classic and pops)
			local age = move == "burst" and BURST_AGE or sample.age
			local settle = Height(SHAPE.text * size * ((sample.word and not game) and words or 1), sample.crit, age, false)
			local turn = (i - 1) % #lanes + 1
			local wide = 3 * settle
			local lane, up = lanes[turn], 0
			local item = { lane = lane, drift = ns.CombatDrift(lane, grow), grow = grow, movement = move }
			if apart and not classic then
				fs:SetText(sample.text .. after)
				U.font(fs, enemyFile, settle, enemyFlags, enemyShadow, { 1, 1, 1 })
				local ok, measured = pcall(fs.GetStringWidth, fs)
				wide = ok and type(measured) == "number" and measured > 0 and measured or wide
				local olds = {}
				for j, before in ipairs(placed) do
					olds[j] = { x = before.x, y = before.y, w = before.w, h = before.h, age = ENEMY[j].age - age, lane = before.lane,
						drift = before.drift, grow = grow, movement = ns.CombatMove(movement, ENEMY[j].crit and not game and not classic and pops) }
				end
				lane, up = ns.CombatChoose(olds, { lanes = lanes, turn = turn, w = wide, h = settle, rows = rows, y0 = rise, grow = grow, movement = move })
				item.lane, item.drift = lane, ns.CombatDrift(lane, grow)
			end
			placed[i] = { x = lane, y = rise + up, w = wide, h = settle, lane = item.lane, drift = item.drift }
			local dx, dy = ns.CombatOffsets(item, age)
			local text = sample.text
			if sample.word and not game then
				text = ns.CombatParen(text)
			end
			if word and sample.flag == "GLANCING" then
				text = text .. " (Glancing)"
			end
			if classic and signs and not sample.word then
				text = (sample.heal and "+" or "-") .. text
			end
			text = text .. after
			local r, g, b = 1, 1, 1
			if sample.heal then
				r, g, b = 0, 1, 0
				if palette == "game" then
					r, g, b = cls.game.heal[1], cls.game.heal[2], cls.game.heal[3]
				end
			elseif sample.school then
				r, g, b = ns.CombatColour(sample.school, bySchool, palette)
			end
			local base = SHAPE.text * size * ((kinds and sample.flag == "GLANCING") and cls.kinds.glancing or 1) * ((sample.word and not game) and words or 1)
			fs:SetText(text)
			U.font(fs, enemyFile, Height(base, sample.crit, age, classic and sample.crit == true or (not classic and pops and not game), move == "burst"), enemyFlags, enemyShadow, { r, g, b })
			if classic then
				fs:SetAlpha(Alpha(sample.age, fade, life))
				placed[i] = { base = base, settle = base * (sample.crit and SHAPE.pop.crit or 1) }
			else
				fs:SetAlpha(Alpha(age, SHAPE.fade, SHAPE.life))
				U.at(fs, "CENTER", S.plate, "CENTER", lane + dx, math.min(rise + up + ((sample.crit and higher) and SHAPE.critLift or 0) + dy, HIGH - PLATE_Y - settle / 2))
			end
		end
		if classic then
			local lines, holds = ns.Get("combattext.rows") or 4, ns.Get("combattext.classicCrit") == true
			local down, wide = ns.Get("combattext.classicStack") == "down", (ns.Get("combattext.spreadWidth") or 160) / 100
			local mates = {}
			for i, sample in ipairs(ENEMY) do
				local entry = placed[i]
				local spot = rise + ((sample.crit and higher) and SHAPE.critLift or 0)
				local column, y = ns.CombatClassicStart(mates, { spot = spot, settle = entry.settle, base = entry.base, lines = lines, tight = not loose, down = down,
					crit = sample.crit, now = -sample.age })
				mates[#mates + 1] = { movement = (sample.crit and holds) and "hold" or "classic", classic = column, y = y, settle = entry.settle, start = -sample.age,
					life = life, rise = risen * ns.CombatGrow(entry.base), x = column * cls.side * entry.base / SHAPE.text * wide, text = S.enemy[i] }
			end
			for _, mate in ipairs(mates) do
				local _, dy = ns.CombatOffsets(mate, -mate.start)
				U.at(mate.text, "CENTER", S.plate, "CENTER", mate.x, mate.y + dy)
			end
		end
		local where, units = ns.Get("combattext.friend"), ns.Get("combattext.friendUnits")
		local healing, signs, pets, friendWords = ns.Get("combattext.friendHeal"), ns.Get("combattext.friendSigns") == true, ns.Get("combattext.friendPet") == true, ns.Get("combattext.friendWords") == true
		local fsize, lift = ns.Get("combattext.friendSize") / 100, ns.Get("combattext.friendHeight")
		for _, unit in ipairs(S.friends) do
			local unitShown = (where == unit.where or where == "both") and (units == "all" or unit.where == "plates")
			unit.frame:SetShown(true)
			for i, sample in ipairs(FRIEND) do
				local fs = unit.numbers[i]
				local shown = unitShown
				if sample.kind == "damage" then
					shown = shown and ns.Get("combattext.friendDamage") == true and (pets or not sample.pet)
				elseif sample.kind == "heal" then
					shown = shown and healing ~= "off" and (healing == "taken" or unit.where == "plates")
				else
					shown = shown and friendWords
				end
				fs:SetShown(shown)
				if shown then
					local text = sample.kind == "word" and ns.CombatParen(sample.text) or sample.text
					local r, g, b = 1, 1, 1
					if sample.kind == "damage" then
						text = (signs and "-" or "") .. text
						if bySchool then
							r, g, b = ns.CombatColour(sample.school, true)
						else
							r, g, b = ns.Colour("combattext.friendDamageColour")
						end
					elseif sample.kind == "heal" then
						text = (signs and "+" or "") .. (healing == "done" and "280" or text)
						r, g, b = ns.Colour("combattext.friendHealColour")
					end
					fs:SetText(text)
					local dx, dy = ns.CombatOffsets({ lane = 0, movement = ns.CombatMove(movement, false) }, sample.age)
					if chosen then
						dx, dy = ns.CombatOffsets({ movement = "classic", rise = risen * math.max(1, SHAPE.text * fsize / cls.ref), life = life }, sample.age)
					end
					U.font(fs, file, Height(SHAPE.text * fsize * (sample.kind == "word" and words or 1), false, sample.age, pops and not chosen), flags, shadow, { r, g, b })
					fs:SetAlpha(chosen and Alpha(sample.age, fade, life) or Alpha(sample.age, SHAPE.fade, SHAPE.life))
					U.at(fs, "CENTER", unit.frame, "CENTER", dx + (i - 2.5) * 14, dy + (unit.where == "frames" and lift or 0))
				end
			end
		end
		local level, style, scroll = ns.Get("combattext.own"), ns.Get("combattext.inStyle"), SHAPE.scroll
		local dir = ns.Get("combattext.inDir") == "up" and 1 or -1
		local top = dir == 1 and OWN_TOP - OWN_LENGTH or OWN_TOP
		local ownSize = (ns.ScrollSize and ns.ScrollSize("inc") or ns.Get("combattext.ownSize")) / 100
		local life = style == "static" and scroll.still or scroll.life[ns.Get("combattext.speed")] or scroll.life.normal
		local hold = style == "static" and scroll.stillHold or scroll.hold
		local base = SHAPE.text * ownSize
		local path = style == "straight" or style == "arc"
		local snapshot = 0.25 * (#OWN - 1) + 0.1
		local newest = {}
		local ownSchool = ns.Get("combattext.school") == true
		local ownHeal = ns.Get("combattext.ownHeal") == true
		for i, sample in ipairs(OWN) do
			local fs = S.own[i]
			local shown = (level == "more" or (level == "take" and sample.level == "take")) and not (sample.heal and not ownHeal)
			fs:SetShown(shown)
			local size = base * (sample.word and words or 1)
			local height = size * (sample.crit and scroll.crit or 1)
			local start, rx, ry = 0.25 * (i - 1), 0, dir * (i - 1) * height * scroll.line
			if shown then
				fs:SetText(sample.word and ns.CombatParen(sample.text) or sample.text)
				U.font(fs, file, height, flags, shadow, sample.colour)
			end
			if shown and path then
				local half = Width(fs, height * #sample.text * 0.5) / 2
				local unit = -ns.ScrollPitch(base, half)
				local lane
				lane, start = ns.ScrollLane(newest, height, start, nil, unit, half)
				rx, ry = scroll.lanes[lane] * unit, 0
				newest[lane] = { start = start, height = height, life = life, length = OWN_LENGTH, serial = i, on = true, rx = rx, half = half }
			end
			if shown then
				local age = snapshot - start
				local u = math.max(0, age / life)
				local dx, dy = ns.ScrollPath(style, u, OWN_LENGTH, dir, -1, scroll.arcs[ns.Get("combattext.arcWidth")])
				local colour = sample.colour
				if sample.school and ownSchool then
					colour = { ns.CombatColour(sample.school, true) }
				elseif sample.damage then
					colour = { ns.Colour("combattext.ownDamageColour") }
				elseif sample.heal then
					colour = { ns.Colour("combattext.ownHealColour") }
				end
				U.font(fs, file, Height(size, sample.crit, math.max(0, age), pops), flags, shadow, colour)
				fs:SetAlpha(age < 0 and 0 or ns.ScrollAlpha(u, hold))
				U.at(fs, "CENTER", S.root, "BOTTOMLEFT", OWN_X + rx + dx, top + ry + dy)
			end
		end
		DrawOut(S, { file = file, flags = flags, shadow = shadow, pops = pops, palette = chosen and ns.Get("combattext.classicColour") or nil,
			bySchool = ns.Get("combattext.school") == true })
	end

	local drawing = { draw = Draw }
	function drawing.partsOf(stage)
		local S = instances[stage]
		return S and S.parts
	end
	drawing.build = function(stage)
		local S = Build(stage)
		local p = {}
		S.parts = p
		drawing.parts = drawing.parts or p
		p.enemy, p.own, p.plate = S.enemy[1], S.own[1], S.plate
		for _, key in ipairs({ "font", "outline", "shadow", "pop", "size", "spread", "movement", "partial", "school", "style", "classicColour", "classicSigns",
			"classicRise", "classicTime", "classicStack" }) do
			p["combattext." .. key] = S.enemy[1]
		end
		p["combattext.height"], p["combattext.crit"], p["combattext.classicCrit"] = S.enemy[6], S.enemy[6], S.enemy[6]
		p["combattext.inStyle"], p["combattext.ownSize"], p["combattext.arcWidth"] = S.own[1], S.own[1], S.own[1]
		p["combattext.inDir"], p["combattext.inSize"] = S.own[1], S.own[1]
		p["combattext.ownDamageColour"], p["combattext.ownHeal"], p["combattext.ownHealColour"] = S.own[1], S.own[3], S.own[3]
		for _, key in ipairs({ "where", "outStyle", "outSize", "outDir", "icons", "speed" }) do
			p["combattext." .. key] = S.out[1]
		end
		p["combattext.missWords"], p["combattext.missSize"] = S.enemy[5], S.enemy[5]
		p["combattext.abilityName"] = S.enemy[4]
		for _, key in ipairs({ "friend", "friendUnits", "friendDamage", "friendHeal", "friendPet", "friendWords", "friendSigns", "friendDamageColour", "friendHealColour", "friendSize", "friendHeight" }) do
			p["combattext." .. key] = S.friends[key == "friendHeight" and 1 or 2].frame
		end
		return S
	end
	ns.SetupDrawings["mock-combat-text"] = drawing
end

do
	local instances = setmetatable({}, { __mode = "k" })
	local WIDE, HIGH, EDGE, GAP, SIDE, HEIGHT = 620, 190, 8, 2, 30, 25
	local COL_W, CAPTION = 140, 14
	local ON_YOU = { { text = "-412", kind = "damage" }, { text = "+300", kind = "heal" }, { text = "Dodge", kind = "word" }, { text = "+20", kind = "gain" } }
	local GAIN, CAPTION_GREY = { 0.41, 0.8, 0.94 }, { 0.72, 0.72, 0.72 }
	local KINDS = { "enter", "leave", "warn", "health", "mana", "petMissing", "petLow" }
	local FALLBACK = { enter = "+Combat", leave = "-Combat", health = "Low health", mana = "Low mana", petMissing = "Pet missing", petLow = "Pet 23%" }
	local COLOUR = { enter = "combatEnterColour", leave = "combatLeaveColour", warn = "noTargetColour", health = "lowColour", mana = "lowManaColour",
		petMissing = "petMissingColour", petLow = "petLowColour" }
	local PET_ICON, ICON_GAP = { HUNTER = "Interface\\Icons\\Ability_Hunter_BeastCall", WARLOCK = "Interface\\Icons\\Spell_Shadow_SummonImp" }, 4
	local GLOW_DEEP, GLOW_ALPHA = 14, 0.45
	local GLOW_SIDES = { { "TOP", "VERTICAL", false }, { "BOTTOM", "VERTICAL", true }, { "LEFT", "HORIZONTAL", true }, { "RIGHT", "HORIZONTAL", false } }

	local function AlertFile()
		local ok, file = pcall(function()
			local font = _G.CombatTextFont or _G.NumberFontNormalHuge
			return font and font:GetFont()
		end)
		if ok and not ns.IsSecret(file) and type(file) == "string" and file ~= "" then
			return file
		end
		return U.FRIZ
	end

	local function WarnWords()
		local text = "No target"
		if ns.Get("combattext.noTargetKey") ~= true then
			return text
		end
		local ok, key = pcall(GetBindingKey, "TARGETNEARESTENEMY")
		if not ok or ns.IsSecret(key) or type(key) ~= "string" or key == "" then
			return text
		end
		local done, words = pcall(GetBindingText, key)
		words = done and not ns.IsSecret(words) and type(words) == "string" and words ~= "" and words or key
		return text .. "  (" .. words .. ")"
	end

	local function Words(kind)
		if kind == "warn" then
			return WarnWords()
		end
		local words = type(ns.CombatCueWords) == "function" and ns.CombatCueWords(kind) or nil
		return type(words) == "string" and words or FALLBACK[kind]
	end

	local function Build(stage)
		local S = { lines = {}, parts = {} }
		instances[stage] = S
		S.root = U.frame(stage, WIDE, HIGH)
		S.root:SetPoint("CENTER", stage, "CENTER", 0, 0)
		S.root:SetClipsChildren(true)
		for _, kind in ipairs(KINDS) do
			local fs = U.text(S.root)
			fs:SetJustifyH("CENTER")
			S.lines[kind] = fs
		end
		S.you = {}
		for i = 1, #ON_YOU do
			local fs = U.text(S.root)
			fs:SetJustifyH("CENTER")
			S.you[i] = fs
		end
		S.caption = U.text(S.root)
		S.caption:SetJustifyH("CENTER")
		S.caption:SetText("On you")
		S.petIcon = U.tex(S.root, "ARTWORK", 0)
		pcall(S.petIcon.SetTexCoord, S.petIcon, 0.08, 0.92, 0.08, 0.92)
		S.petIcon:Hide()
		S.glow = {}
		for index, spec in ipairs(GLOW_SIDES) do
			local side, point = U.tex(S.root, "BACKGROUND", 1), spec[1]
			side:SetColorTexture(1, 1, 1, 1)
			if spec[2] == "VERTICAL" then
				side:SetPoint(point .. "LEFT", S.root, point .. "LEFT", 0, 0)
				side:SetPoint(point .. "RIGHT", S.root, point .. "RIGHT", 0, 0)
				side:SetHeight(GLOW_DEEP)
			else
				side:SetPoint("TOP" .. point, S.root, "TOP" .. point, 0, 0)
				side:SetPoint("BOTTOM" .. point, S.root, "BOTTOM" .. point, 0, 0)
				side:SetWidth(GLOW_DEEP)
			end
			side:Hide()
			S.glow[index] = side
		end
		return S
	end

	local function PaintGlow(S, shown)
		local r, g, b = ns.Colour("combattext.lowColour")
		local tinted = shown and ns.Finite(r) and ns.Finite(g) and ns.Finite(b) and type(CreateColor) == "function"
		local solid = tinted and CreateColor(r, g, b, GLOW_ALPHA)
		local clear = tinted and CreateColor(r, g, b, 0)
		for index, spec in ipairs(GLOW_SIDES) do
			local side = S.glow[index]
			local ok = tinted and pcall(side.SetGradient, side, spec[2], spec[3] and solid or clear, spec[3] and clear or solid)
			side:SetShown(ok and true or false)
		end
	end

	local function HasMana()
		local ok, _, class = pcall(UnitClass, "player")
		if not ok or ns.IsSecret(class) or type(class) ~= "string" then
			return true
		end
		return class ~= "WARRIOR" and class ~= "ROGUE"
	end

	local function PetIcon()
		local ok, _, class = pcall(UnitClass, "player")
		if not ok or ns.IsSecret(class) or PET_ICON[class] == nil then
			return nil
		end
		local file = type(ns.PetCuesIcon) == "function" and ns.PetCuesIcon() or nil
		return file or PET_ICON[class]
	end

	local function DrawYou(S, on)
		local level = on and ns.Get("combattext.own") or "off"
		local heal = ns.Get("combattext.ownHeal") == true
		local shape = ns.CombatShape
		local base = (shape and shape.text or 18) * ((ns.ScrollSize and ns.ScrollSize("inc")) or ns.Get("combattext.ownSize") or 100) / 100
		local words = type(ns.CombatWordSize) == "function" and ns.CombatWordSize() or 1
		local file, flags = U.FRIZ, "OUTLINE"
		if type(ns.CombatFont) == "function" then
			file, flags = ns.CombatFont(ns.Get("combattext.font"), ns.Get("combattext.outline"))
		end
		local shadow = ns.Get("combattext.shadow") == true
		local shown, widest, count = {}, 0, 0
		for i, sample in ipairs(ON_YOU) do
			local kind = sample.kind
			local show = level == "more" or (level == "take" and (kind == "damage" or kind == "heal"))
			if kind == "heal" and not heal then
				show = false
			end
			shown[i] = show
			if show then
				count = count + 1
			end
		end
		local any = count > 0
		S.caption:SetShown(any)
		if not any then
			for _, fs in ipairs(S.you) do
				fs:Hide()
			end
			return false
		end
		U.font(S.caption, U.FRIZ, 10, "", true, CAPTION_GREY)
		U.at(S.caption, "TOP", S.root, "BOTTOMLEFT", EDGE + COL_W / 2, HIGH - EDGE)
		local colours = { damage = { ns.Colour("combattext.ownDamageColour") }, heal = { ns.Colour("combattext.ownHealColour") }, word = U.WHITE, gain = GAIN }
		local function Set(fs, sample, size)
			fs:SetText(sample.kind == "word" and type(ns.CombatParen) == "function" and ns.CombatParen(sample.text) or sample.text)
			size = size * (sample.kind == "word" and words or 1)
			U.font(fs, file, size, flags, shadow, colours[sample.kind])
			local ok, w = pcall(fs.GetStringWidth, fs)
			return (ok and not ns.IsSecret(w) and type(w) == "number" and w == w and w > 0) and w or size * #sample.text * 0.5
		end
		for i, sample in ipairs(ON_YOU) do
			if shown[i] then
				widest = math.max(widest, Set(S.you[i], sample, base))
			end
		end
		local line = base + 2 * GAP
		local k = math.min(1, (HIGH - 2 * EDGE - CAPTION) / math.max(1, count * line), (COL_W - 2 * EDGE) / math.max(1, widest))
		local y = HIGH - EDGE - CAPTION
		for i, sample in ipairs(ON_YOU) do
			local fs = S.you[i]
			fs:SetShown(shown[i])
			if shown[i] then
				if k < 1 then
					Set(fs, sample, base * k)
				end
				U.at(fs, "TOP", S.root, "BOTTOMLEFT", EDGE + COL_W / 2, y)
				y = y - line * k
			end
		end
		return true
	end

	local function Set(fs, text, file, size, kind)
		fs:SetText(text)
		U.font(fs, file, size, "OUTLINE", false, { ns.Colour("combattext." .. COLOUR[kind]) })
		local ok, w = pcall(fs.GetStringWidth, fs)
		return (ok and not ns.IsSecret(w) and type(w) == "number" and w == w and w > 0) and w or size * #text * 0.5
	end

	local function Draw(stage)
		local S = instances[stage]
		if not S then
			return
		end
		local on = ns.Get("combattext.enabled") ~= false
		local flash, warn, low = on and ns.Get("combattext.combatState") == true, on and ns.Get("combattext.noTarget") == true, on and ns.Get("combattext.lowHealth") == true
		local file = AlertFile()
		local hFlash = HEIGHT * (ns.Get("combattext.combatStateSize") or 100) / 100
		local hWarn = HEIGHT * (ns.Get("combattext.noTargetSize") or 100) / 100
		local step = hWarn + GAP
		local mana = low and HasMana()
		local icon = on and PetIcon() or nil
		local petMissing, petLow = icon ~= nil and ns.Get("combattext.petMissing") == true, icon ~= nil and ns.Get("combattext.petLow") == true
		local hPet = HEIGHT * (ns.Get("combattext.petMissingSize") or 100) / 100
		local petSlot = low and 3 or (warn and 1 or 0)
		local lowSlot = petSlot + (petMissing and 1 or 0)
		local shown = { enter = flash, leave = flash, warn = warn, health = low, mana = mana, petMissing = petMissing, petLow = petLow }
		local heights = { enter = hFlash, leave = hFlash, warn = hWarn, health = hWarn, mana = hWarn, petMissing = hPet, petLow = hPet }
		local left = DrawYou(S, on) and COL_W or 0
		local share = ns.Get("combattext.lowShare") == true
		local texts = {
			enter = Words("enter"), warn = Words("warn"), health = share and Words("health") .. "  15%" or Words("health"),
			mana = share and Words("mana") .. "  12%" or Words("mana"),
			leave = ns.Get("combattext.combatLength") == true and Words("leave") .. "  1:24" or Words("leave"),
			petMissing = FALLBACK.petMissing, petLow = FALLBACK.petLow,
		}
		local widths = {}
		for _, kind in ipairs(KINDS) do
			widths[kind] = Set(S.lines[kind], texts[kind], file, heights[kind], kind)
		end
		widths.petMissing = widths.petMissing + hPet + ICON_GAP
		local above = flash and (GAP + hFlash) or 0
		local below = (low and (GAP + (mana and 2 or 1) * step + hWarn)) or (warn and (GAP + hWarn)) or 0
		if petMissing or petLow then
			below = math.max(below, GAP + (petLow and lowSlot or petSlot) * step + hPet)
		end
		local half = 0
		for _, kind in ipairs({ "enter", "warn", "health", "mana", "petMissing", "petLow" }) do
			if shown[kind] then
				half = math.max(half, widths[kind] / 2)
			end
		end
		local right = flash and (widths.enter / 2 + SIDE + widths.leave) or half
		local room, tall = WIDE - 2 * EDGE - left, HIGH - 2 * EDGE
		local span = half + math.max(half, right)
		local k = math.min(1, tall / math.max(1, above + below), room / math.max(1, span))
		local cx = EDGE + left + half * k + (room - span * k) / 2
		local cy = EDGE + below * k + (tall - (above + below) * k) / 2
		for _, kind in ipairs(KINDS) do
			local fs = S.lines[kind]
			fs:SetShown(shown[kind])
			if shown[kind] and k < 1 then
				Set(fs, texts[kind], file, heights[kind] * k, kind)
			end
		end
		local lines = S.lines
		U.at(lines.enter, "BOTTOM", S.root, "BOTTOMLEFT", cx, cy + GAP * k)
		U.at(lines.leave, "BOTTOMLEFT", S.root, "BOTTOMLEFT", cx + (widths.enter / 2 + SIDE) * k, cy + GAP * k)
		U.at(lines.warn, "TOP", S.root, "BOTTOMLEFT", cx, cy - GAP * k)
		U.at(lines.health, "TOP", S.root, "BOTTOMLEFT", cx, cy - (GAP + step) * k)
		U.at(lines.mana, "TOP", S.root, "BOTTOMLEFT", cx, cy - (GAP + 2 * step) * k)
		U.at(lines.petMissing, "TOP", S.root, "BOTTOMLEFT", cx + (hPet + ICON_GAP) / 2 * k, cy - (GAP + petSlot * step) * k)
		U.at(lines.petLow, "TOP", S.root, "BOTTOMLEFT", cx, cy - (GAP + lowSlot * step) * k)
		S.petIcon:SetShown(petMissing)
		if petMissing then
			S.petIcon:SetTexture(icon)
			S.petIcon:SetSize(hPet * k, hPet * k)
			U.at(S.petIcon, "RIGHT", lines.petMissing, "LEFT", -ICON_GAP * k, 0)
		end
		PaintGlow(S, low and ns.Get("combattext.lowEdge") == true)
	end

	local drawing = { draw = Draw }
	function drawing.partsOf(stage)
		local S = instances[stage]
		return S and S.parts
	end
	drawing.build = function(stage)
		local S = Build(stage)
		local p, lines = S.parts, S.lines
		drawing.parts = drawing.parts or p
		for _, key in ipairs({ "noTarget", "noTargetKey", "noTargetColour", "noTargetSize" }) do
			p["combattext." .. key] = lines.warn
		end
		p["combattext.lowHealth"], p["combattext.lowColour"], p["combattext.lowManaColour"] = lines.health, lines.health, lines.mana
		p["combattext.lowShare"] = lines.health
		p["combattext.lowEdge"] = S.glow[1]
		p["combattext.petMissing"], p["combattext.petMissingColour"], p["combattext.petMissingSize"] = lines.petMissing, lines.petMissing, lines.petMissing
		p["combattext.petLow"], p["combattext.petLowColour"] = lines.petLow, lines.petLow
		p["combattext.combatState"], p["combattext.combatEnterColour"], p["combattext.combatStateSize"] = lines.enter, lines.enter, lines.enter
		p["combattext.combatLeaveColour"], p["combattext.combatLength"] = lines.leave, lines.leave
		local you = S.you
		p["combattext.own"], p["combattext.ownSize"], p["combattext.ownDamageColour"] = you[1], you[1], you[1]
		p["combattext.ownHeal"], p["combattext.ownHealColour"], p["combattext.gainSize"] = you[2], you[2], you[4]
		return S
	end
	ns.SetupDrawings["mock-combat-alerts"] = drawing
end
