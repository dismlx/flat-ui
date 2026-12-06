local _, ns = ...

local KEY = "windows"
local PART = "character look"
local K = ns.WindowKit
local C = { LIFT = 0.04, VIGNETTE = 0.55, DEPTH = 64, EMPTY_ICON = 0.3, LEVEL = 85, GREEN = "|cff8fd18a", INSET = 7, HOVER = 0.25,
	GREENS = { ff19ff19 = true, ff20ff20 = true }, LEVELS = { "CharacterLevelText", "PetCharacterLevelText" },
	STATES = { "Normal", "Pushed", "Highlight" }, SIDES = { "top", "bottom", "left", "right" },
	HOOKS = { "SetItemButtonTexture", "PaperDollFrame_SetLevel", "PaperDollFrame_SetPetLevel" },
	dimmed = setmetatable({}, { __mode = "k" }), vignettes = setmetatable({}, { __mode = "k" }), hooked = {} }
ns.CharacterLook = C

function C.Live()
	return ns.Enabled(KEY) and ns.Get(KEY .. ".character") == true
end

function C.Greens()
	local set = {}
	for hex in pairs(C.GREENS) do
		set[hex] = true
	end
	local code = _G.GREEN_FONT_COLOR_CODE
	if type(code) == "string" and not ns.IsSecret(code) then
		local hex = code:match("^|c(%x%x%x%x%x%x%x%x)")
		if hex then
			set[hex:lower()] = true
		end
	end
	local colour = _G.GREEN_FONT_COLOR
	if type(colour) == "table" and not ns.IsSecret(colour) and type(colour.GenerateHexColor) == "function" then
		local ok, hex = pcall(colour.GenerateHexColor, colour)
		if ok and not ns.IsSecret(hex) and type(hex) == "string" and #hex == 8 then
			set[hex:lower()] = true
		end
	end
	return set
end

function C.Green(text)
	if ns.IsSecret(text) or type(text) ~= "string" or not text:find("|c", 1, true) then
		return text
	end
	C.greenSet = C.greenSet or C.Greens()
	local greens = C.greenSet
	return (text:gsub("|c(%x%x%x%x%x%x%x%x)", function(hex)
		if greens[hex:lower()] then
			return C.GREEN
		end
	end))
end

function C.Header(frame, on)
	local title = K.Part(frame, "Title")
	if not title then
		return
	end
	local r, g, b = ns.ThemeHeaderRGB()
	local dark = on and ns.Finite(r) and ns.Finite(g) and ns.Finite(b)
	ns.ThemeWords(title, dark, ns.ThemeUpper)
	K.Ink(title, dark and { r, g, b } or nil)
end

function C.Level(on)
	local r, g, b = ns.ThemeQuietRGB()
	local dark = on and ns.Finite(r) and ns.Finite(g) and ns.Finite(b)
	for _, name in ipairs(C.LEVELS) do
		local text = _G[name]
		if K.Usable(text) and not ns.Forbidden(text) then
			ns.ThemeWords(text, dark, ns.ThemePlain)
			ns.TextStyle(text, dark and { percent = C.LEVEL, r = r, g = g, b = b, a = 1 } or {})
		end
	end
end

function C.LevelNow()
	ns.EachPart(KEY, PART, C.Level, C.Live() and ns.ThemeDark())
end

function C.Shade(texture, side)
	local horizontal = side == "left" or side == "right"
	local edgeFirst = side == "left" or side == "bottom"
	local ok = pcall(function()
		local strong, none = CreateColor(0, 0, 0, C.VIGNETTE), CreateColor(0, 0, 0, 0)
		texture:SetColorTexture(1, 1, 1, 1)
		if edgeFirst then
			texture:SetGradient(horizontal and "HORIZONTAL" or "VERTICAL", strong, none)
		else
			texture:SetGradient(horizontal and "HORIZONTAL" or "VERTICAL", none, strong)
		end
	end)
	if not ok then
		texture:SetColorTexture(0, 0, 0, C.VIGNETTE / 4)
	end
end

function C.Edge(texture, side, scene)
	if side == "top" or side == "bottom" then
		local point = side == "top" and "TOP" or "BOTTOM"
		texture:SetPoint(point .. "LEFT", scene, point .. "LEFT", 0, 0)
		texture:SetPoint(point .. "RIGHT", scene, point .. "RIGHT", 0, 0)
		texture:SetHeight(C.DEPTH)
	else
		local point = side == "left" and "LEFT" or "RIGHT"
		texture:SetPoint("TOP" .. point, scene, "TOP" .. point, 0, 0)
		texture:SetPoint("BOTTOM" .. point, scene, "BOTTOM" .. point, 0, 0)
		texture:SetWidth(C.DEPTH)
	end
end

function C.Vignette(on)
	local scene = _G.CharacterModelScene
	if not K.Usable(scene) or ns.Forbidden(scene) or type(scene.CreateTexture) ~= "function" then
		return
	end
	local list = C.vignettes[scene]
	if list == nil then
		if not on or K.Dry() then
			return
		end
		list = {}
		for _, side in ipairs(C.SIDES) do
			local texture = K.Mine(scene:CreateTexture(nil, "BACKGROUND", nil, 2))
			C.Edge(texture, side, scene)
			C.Shade(texture, side)
			list[#list + 1] = texture
		end
		C.vignettes[scene] = list
	end
	for _, texture in ipairs(list) do
		texture:SetShown(on == true)
	end
end

function C.Gear(frame, own)
	if own.gear == nil then
		local name = K.NameOf(frame) or ""
		own.gear = name:find("^Character%w+Slot$") ~= nil and not name:find("Bag", 1, true)
	end
	return own.gear
end

function C.Dim(icon, empty)
	if not K.IsTexture(icon) then
		return
	end
	local had = C.dimmed[icon]
	if empty then
		if had == nil then
			local ok, alpha = pcall(icon.GetAlpha, icon)
			if not ok or not ns.Finite(alpha) then
				return
			end
			C.dimmed[icon] = alpha
		end
		pcall(icon.SetAlpha, icon, C.EMPTY_ICON)
	elseif had ~= nil then
		C.dimmed[icon] = nil
		pcall(icon.SetAlpha, icon, had)
	end
end

function C.Empty(button)
	local ok, id = pcall(button.GetID, button)
	if not ok or not ns.Finite(id) or type(GetInventoryItemLink) ~= "function" then
		return nil
	end
	local fine, link = pcall(GetInventoryItemLink, "player", id)
	if not fine or ns.IsSecret(link) then
		return nil
	end
	return link == nil
end

function C.Slot(button, allow)
	local entries = K.styled[button]
	local own = entries and entries.slot
	if not own or not C.Gear(button, own) then
		return
	end
	local dark = allow ~= false and not own.broken and K.IsOn("slot", own.group) and ns.ThemeDark()
	if own.outlines[1] then
		ns.SetOutlineThickness(own.outlines[1].outline, dark and 1 or nil)
	end
	local empty = false
	if dark then
		empty = C.Empty(button)
		if empty == nil then
			empty = K.Watch.Empty(button, own) == true
		end
	end
	C.Dim(own.icon, empty)
end

function C.Slots(allow)
	for frame, entries in pairs(K.styled) do
		if entries.slot then
			C.Slot(frame, allow)
		end
	end
end

function C.SlotUpdated(button)
	if button == nil or ns.IsSecret(button) or type(button) ~= "table" then
		return
	end
	local entries = K.styled[button]
	local own = entries and entries.slot
	if own and C.Gear(button, own) then
		ns.EachPart(KEY, PART, C.Slot, button, true)
	end
end

function C.Start()
	local calls = { C.SlotUpdated, C.LevelNow, C.LevelNow }
	for index, name in ipairs(C.HOOKS) do
		if not C.hooked[name] then
			C.hooked[name] = ns.FollowGlobal(name, calls[index]) == true
		end
	end
end

function C.Extras(root, group)
	local scene = _G.CharacterModelScene
	local control = K.Usable(scene) and not ns.Forbidden(scene) and K.Part(scene, "ControlFrame") or nil
	if control and not ns.Forbidden(control) then
		for _, button in ipairs(K.Children(control)) do
			if K.Usable(button) and not ns.Forbidden(button) and K.State(button, "Normal") then
				K.Style("sceneButton", button, group)
			end
		end
	end
	K.Style("charLook", root, group)
end

function ns.CharacterLookSweep()
	ns.EachPart(KEY, PART, C.Slots, true)
end

K.Kind("statRow", "stat lines", "rows",
	function() end,
	function(frame, own, on)
		local dark = on and ns.ThemeDark()
		local background = K.Part(frame, "Background")
		K.Fade(background, dark)
		local r, g, b = ns.ThemeLabelRGB()
		K.Ink(K.Part(frame, "Label"), dark and ns.Finite(r) and { r, g, b } or nil)
		ns.ThemeWords(K.Part(frame, "Value"), dark, C.Green)
		if dark and own.lift == nil and not K.Dry() then
			own.lift = K.Tint(own, frame, frame, "BACKGROUND", "white", C.LIFT, nil, true)
		end
		if own.lift then
			K.Show(own.lift, dark and K.Shown(background))
		end
	end)

K.Kind("sceneButton", "model buttons", "buttons",
	function(frame, own)
		own.icon = K.Part(frame, "Icon")
	end,
	function(frame, own, on)
		local dark = on and ns.ThemeDark()
		if dark and own.box == nil and not K.Dry() then
			own.box = K.Box(frame, frame, C.INSET, C.INSET, C.INSET, C.INSET)
			K.Outlined(own, frame, own.box, "panel")
			K.Tint(own, frame, own.box, "HIGHLIGHT", "accent", C.HOVER)
		end
		for _, which in ipairs(C.STATES) do
			K.Fade(K.State(frame, which), dark)
		end
		if K.IsTexture(own.icon) and (dark or own.grey) then
			own.grey = dark == true
			pcall(own.icon.SetDesaturated, own.icon, dark == true)
		end
		K.Reveal(own, dark)
	end)

K.Kind("charLook", PART, nil,
	function()
		C.Start()
	end,
	function(_, _, on)
		local dark = on and ns.ThemeDark()
		C.Level(dark)
		C.Vignette(dark and not K.Opt("raceArt"))
		C.Slots(dark == true)
		ns.Items.OwnSoon()
	end)
