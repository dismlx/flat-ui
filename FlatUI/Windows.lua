local _, ns = ...

local KEY = "windows"

local MAX_DEPTH = 10
local MAX_FRAMES = 1500

local PIECES = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge" }
local OWN_PIECES = { "TopBorder", "BotLeftCorner", "BotRightCorner", "BottomBorder", "LeftBorder", "RightBorder", "Center",
	"InsetBorderTopLeft", "InsetBorderTopRight", "InsetBorderBottomLeft", "InsetBorderBottomRight", "InsetBorderTop", "InsetBorderBottom",
	"InsetBorderLeft", "InsetBorderRight" }
local FLAT_BG = { "BottomLeft", "BottomRight", "BottomEdge", "TopSection" }
local STATES = { "Normal", "Pushed", "Disabled", "Highlight" }
local TAB_SQUARES = { "SquareBackground", "SquareBackgroundActive", "SquareBackgroundActiveGlow" }
local SCROLL_PARTS = { "Begin", "Middle", "End" }
local EDIT_CAPS = { "Left", "Middle", "Right" }
local MULTI_LINE_CAPS = { "TopLeftTex", "TopRightTex", "TopTex", "BottomLeftTex", "BottomRightTex", "BottomTex", "LeftTex", "RightTex", "MiddleTex" }
local RACE_ART = { "BackgroundTopLeft", "BackgroundTopRight", "BackgroundBotLeft", "BackgroundBotRight", "BackgroundOverlay" }
local PAGE_BUTTONS = { "MerchantPrevPageButton", "MerchantNextPageButton" }
local MERCHANT_BUTTONS = { "MerchantSellAllJunkButton", "MerchantRepairAllButton", "MerchantRepairItemButton", "MerchantGuildBankRepairButton" }
local STAT_TAB_RING = "UI-Character-Info-StatTab"
local AMMO_SLOT = "CharacterAmmoSlot"
local AMMO_RING = "UI-Character-Info-GearSlotSmall"
local BAR_BACKGROUND = "common-stat-bar-BG"
local CATEGORY_UPDATE = "LFGListingCategorySelection_UpdateCategoryButtons"
local FLYOUT_UPDATE = "EquipmentFlyout_UpdateItems"
local EYE_FRAMES = { "EyeInitial", "EyeSearchingLoop", "EyeMouseOver", "EyePokeInitial", "EyePokeLoop", "EyePokeEnd" }
local MENU_BACKGROUNDS = { { "common-dropdown-bg", 7 }, { "common-dropdown-c-bg", 0 } }
local MENU_EVENT = "MenuProxy.OnShow"
local PUSHED_OUT_EVENT = "UIParentPanelManager.ForcePanelHide"

local ROLES = {
	white = { 1, 1, 1 },
	black = { 0, 0, 0 },
	trough = { 0.027, 0.024, 0.039 },
}
local BROKEN = { 0.9, 0, 0 }
local CHECK_ON = { 1, 0.82, 0, 0.8 }
local CHECK_OFF = { 0.6, 0.6, 0.6, 0.8 }
local HOVER = { 1, 1, 1, 0.3 }
local SLOT_PRESSED = { 0.9, 0.8, 0.1, 0.3 }

local styled = setmetatable({}, { __mode = "k" })
local faded = setmetatable({}, { __mode = "k" })
local texcoords = setmetatable({}, { __mode = "k" })
local roots = setmetatable({}, { __mode = "k" })
local slots = setmetatable({}, { __mode = "k" })
local hooked = setmetatable({}, { __mode = "k" })
local hookedGlobals = {}
local released = {}
local dry = false

local KINDS = {}

local function Opt(key)
	return ns.Get(KEY .. "." .. key)
end

local function Usable(value)
	return value ~= nil and not ns.IsSecret(value) and type(value) == "table"
end

local function Field(frame, key)
	local value = frame[key]
	if ns.IsSecret(value) then
		return nil
	end
	return value
end

local function Part(frame, key)
	if not Usable(frame) then
		return nil
	end
	local value = frame[key]
	if Usable(value) then
		return value
	end
	return nil
end

local function IsTexture(region)
	return Usable(region) and type(region.AddMaskTexture) == "function"
end

local function NameOf(frame)
	local ok, name = pcall(frame.GetName, frame)
	if ok and not ns.IsSecret(name) and type(name) == "string" then
		return name
	end
	return nil
end

local function ParentOf(frame)
	local ok, parent = pcall(frame.GetParent, frame)
	if ok and Usable(parent) then
		return parent
	end
	return nil
end

local function Shown(region)
	if not Usable(region) then
		return false
	end
	local ok, shown = pcall(region.IsShown, region)
	return ok and not ns.IsSecret(shown) and shown == true
end

local function Protected(frame)
	local ok, protected = pcall(frame.IsProtected, frame)
	return not ok or ns.IsSecret(protected) or protected == true
end

local function VertexColour(region)
	if not Usable(region) then
		return nil
	end
	local ok, r, g, b = pcall(region.GetVertexColor, region)
	if ok and not ns.IsSecret(r) and not ns.IsSecret(g) and not ns.IsSecret(b)
		and type(r) == "number" and type(g) == "number" and type(b) == "number" then
		return r, g, b
	end
	return nil
end

local function Children(frame)
	if type(frame.GetChildren) ~= "function" then
		return {}
	end
	local ok, list = pcall(function()
		return { frame:GetChildren() }
	end)
	return ok and list or {}
end

local function State(button, which)
	local getter = button["Get" .. which .. "Texture"]
	if type(getter) ~= "function" then
		return nil
	end
	local ok, texture = pcall(getter, button)
	if ok and Usable(texture) then
		return texture
	end
	return nil
end

local function Path(text)
	local found
	local ok = pcall(function()
		for key in text:gmatch("[^%.]+") do
			if found == nil then
				found = _G[key]
			else
				found = found[key]
			end
			if not Usable(found) or ns.Forbidden(found) then
				found = nil
				return
			end
		end
	end)
	return ok and found or nil
end

local function Held(frame, key)
	if ns.Forbidden(frame) then
		return nil
	end
	return Part(frame, key)
end

local function Pieces(...)
	local list = {}
	for index = 1, select("#", ...) do
		local piece = select(index, ...)
		if Usable(piece) then
			list[#list + 1] = piece
		end
	end
	return list
end

local function Keyed(frame, keys)
	local list = {}
	for _, key in ipairs(keys) do
		list[#list + 1] = Held(frame, key)
	end
	return list
end

local function RegionAt(frame, layer, sublevel)
	if ns.Forbidden(frame) or type(frame.GetRegions) ~= "function" then
		return nil
	end
	for _, region in ipairs({ frame:GetRegions() }) do
		if IsTexture(region) and not ns.Own[region] then
			local ok, found, level = pcall(region.GetDrawLayer, region)
			if ok and not ns.IsSecret(found) and not ns.IsSecret(level) and found == layer and level == sublevel then
				return region
			end
		end
	end
	return nil
end

local function EditCap(frame, key)
	local cap = Part(frame, key)
	if cap then
		return cap
	end
	local name = NameOf(frame)
	cap = name and Part(_G, name .. key)
	return IsTexture(cap) and cap or nil
end

local function Fade(region, on, frames)
	if not IsTexture(region) and not (frames and Usable(region) and type(region.GetAlpha) == "function" and type(region.SetAlpha) == "function") then
		return
	end
	local had = faded[region]
	if on then
		if had == nil then
			local ok, alpha = pcall(region.GetAlpha, region)
			if not ok or ns.IsSecret(alpha) or type(alpha) ~= "number" then
				return
			end
			faded[region] = alpha
		end
		pcall(region.SetAlpha, region, 0)
	elseif had ~= nil then
		faded[region] = nil
		pcall(region.SetAlpha, region, had)
	end
end

local function FadeArray(frame, key, on)
	local list = Part(frame, key)
	if list then
		for _, region in ipairs(list) do
			Fade(region, on)
		end
	end
end

local inked = setmetatable({}, { __mode = "k" })
local function Ink(text, colour)
	if not (Usable(text) and type(text.GetTextColor) == "function" and type(text.SetTextColor) == "function") then
		return
	end
	local had = inked[text]
	if colour then
		if had == nil then
			local ok, r, g, b, a = pcall(text.GetTextColor, text)
			if not (ok and ns.Finite(r) and ns.Finite(g) and ns.Finite(b) and ns.Finite(a)) then
				return
			end
			had = { r, g, b, a }
			inked[text] = had
		end
		pcall(text.SetTextColor, text, colour[1], colour[2], colour[3], had[4])
	elseif had ~= nil then
		inked[text] = nil
		pcall(text.SetTextColor, text, had[1], had[2], had[3], had[4])
	end
end

local function Strip(frame, depth, on, keep)
	if ns.Forbidden(frame) or type(frame.GetRegions) ~= "function" then
		return
	end
	for _, region in ipairs({ frame:GetRegions() }) do
		if Usable(region) and region ~= keep and not ns.Own[region] then
			Fade(region, on)
		end
	end
	if depth > 0 then
		for _, child in ipairs(Children(frame)) do
			if Usable(child) and not ns.Own[child] then
				Strip(child, depth - 1, on, keep)
			end
		end
	end
end

local function Crop(icon, fraction)
	if not IsTexture(icon) then
		return
	end
	if texcoords[icon] == nil then
		local ok, ulx, uly, llx, lly, urx = pcall(icon.GetTexCoord, icon)
		if ok and not ns.IsSecret(ulx) and not ns.IsSecret(uly) and not ns.IsSecret(lly) and not ns.IsSecret(urx)
			and type(ulx) == "number" and type(uly) == "number" and type(lly) == "number" and type(urx) == "number" then
			texcoords[icon] = { ulx, urx, uly, lly }
		else
			texcoords[icon] = { 0, 1, 0, 1 }
		end
	end
	local had = texcoords[icon]
	local across, down = (had[2] - had[1]) * fraction, (had[4] - had[3]) * fraction
	pcall(icon.SetTexCoord, icon, had[1] + across, had[2] - across, had[3] + down, had[4] - down)
end

local function Unmask(own, key, texture, mask, off)
	if not mask or not IsTexture(texture) then
		return
	end
	if off and not own[key] then
		own[key] = pcall(texture.RemoveMaskTexture, texture, mask)
	elseif not off and own[key] then
		own[key] = not pcall(texture.AddMaskTexture, texture, mask)
	end
end

local function Uncrop(icon)
	local had = texcoords[icon]
	if had then
		texcoords[icon] = nil
		pcall(icon.SetTexCoord, icon, had[1], had[2], had[3], had[4])
	end
end

local function Retint(texture, target, colour, inset)
	if dry or not Usable(texture) then
		return
	end
	texture:SetColorTexture(colour[1], colour[2], colour[3], colour[4])
	texture:ClearAllPoints()
	if inset then
		texture:SetPoint("TOPLEFT", target, "TOPLEFT", inset, -inset)
		texture:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -inset, inset)
	else
		texture:SetAllPoints(target)
	end
end

local function Mine(object)
	ns.Own[object] = true
	return object
end

local function Box(owner, target, left, right, top, bottom, height)
	if dry then
		return nil
	end
	local box = Mine(owner:CreateTexture(nil, "BACKGROUND", nil, -8))
	box:SetColorTexture(0, 0, 0, 0)
	if height then
		box:SetPoint("LEFT", target, "LEFT", left, 0)
		box:SetPoint("RIGHT", target, "RIGHT", -right, 0)
		box:SetHeight(height)
	else
		box:SetPoint("TOPLEFT", target, "TOPLEFT", left, -top)
		box:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -right, bottom)
	end
	return box
end

local function RoleColour(role)
	if role == "accent" then
		return ns.WindowColour(KEY .. ".accent")
	end
	local colour = ROLES[role]
	return colour[1], colour[2], colour[3]
end

local function Show(paint, shown)
	shown = shown and (paint.only == nil or (paint.only == "dark") == ns.ThemeDark())
	local r, g, b = RoleColour(paint.role)
	if paint.r ~= r or paint.g ~= g or paint.b ~= b then
		paint.r, paint.g, paint.b = r, g, b
		paint.texture:SetColorTexture(r, g, b, paint.alpha)
	end
	if paint.shown ~= shown then
		paint.shown = shown
		paint.texture:SetShown(shown)
	end
end

local function Tint(own, owner, target, layer, role, alpha, blend, manual)
	if dry then
		return nil
	end
	local texture = Mine(owner:CreateTexture(nil, layer, nil, 1))
	if blend then
		texture:SetBlendMode(blend)
	end
	texture:SetAllPoints(target)
	local paint = { texture = texture, role = role, alpha = alpha, manual = manual }
	own.paints[#own.paints + 1] = paint
	return paint
end

local function HookScript(frame, script, fn)
	if type(frame) ~= "table" or ns.IsSecret(frame) or ns.Forbidden(frame) then
		return false
	end
	local done = hooked[frame] or {}
	hooked[frame] = done
	local list = done[script] or {}
	done[script] = list
	if list[fn] == nil then
		list[fn] = type(frame.HookScript) == "function" and pcall(frame.HookScript, frame, script, fn) or false
	end
	return list[fn]
end

local Soon
do
	local queued, flushing = {}, false

	local function Flush()
		flushing = false
		local work = queued
		queued = {}
		if not ns.Enabled(KEY) then
			return
		end
		for fn, set in pairs(work) do
			for _, item in pairs(set) do
				ns.EachPart(KEY, item.part, fn, item.a, item.b)
			end
		end
	end

	function Soon(part, fn, a, b)
		local set = queued[fn]
		if set == nil then
			set = {}
			queued[fn] = set
		end
		set[a == nil and true or a] = { part = part, a = a, b = b }
		if not flushing then
			flushing = true
			if C_Timer and C_Timer.After then
				C_Timer.After(0, Flush)
			else
				Flush()
			end
		end
	end
end

local Watch = {}

local SHAPES = {
	x = { { -1, 1, 1, -1 }, { -1, -1, 1, 1 } },
	up = { { -1, -0.5, 0, 0.5 }, { 0, 0.5, 1, -0.5 } },
	down = { { -1, 0.5, 0, -0.5 }, { 0, -0.5, 1, 0.5 } },
	left = { { 0.5, 1, -0.5, 0 }, { -0.5, 0, 0.5, -1 } },
	right = { { -0.5, 1, 0.5, 0 }, { 0.5, 0, -0.5, -1 } },
}

local function Place(glyph, shape)
	local half = glyph.size / 2
	for index, segment in ipairs(SHAPES[shape]) do
		local line = glyph.lines[index]
		line:SetStartPoint(glyph.point, glyph.target, glyph.x + segment[1] * half, glyph.y + segment[2] * half)
		line:SetEndPoint(glyph.point, glyph.target, glyph.x + segment[3] * half, glyph.y + segment[4] * half)
	end
	glyph.shape = shape
end

local function Glyph(own, owner, target, spec)
	if dry then
		return nil
	end
	local glyph = { target = target, size = spec.size, point = spec.point or "CENTER", x = spec.x or 0, y = spec.y or 0, lines = {} }
	for index = 1, 2 do
		local line = Mine(owner:CreateLine(nil, spec.layer, nil, 2))
		line:SetThickness(1.5)
		glyph.lines[index] = line
		own.paints[#own.paints + 1] = { texture = line, role = spec.role, alpha = spec.alpha }
	end
	Place(glyph, spec.shape)
	return glyph
end

local function Outlined(own, owner, target, fill, glow, only)
	if dry then
		return nil
	end
	local outline = ns.Outline(owner, target)
	if not outline then
		error("no outline", 0)
	end
	ns.ThemeOutline(outline, glow)
	own.outlines[#own.outlines + 1] = { outline = outline, fill = fill, only = only }
	return outline
end

local function Fill(outline, fill)
	if fill == "window" then
		local r, g, b = ns.WindowColour("general.backdrop")
		ns.SetOutlineFill(outline, r, g, b, ns.WindowOpacity(Opt("opacity") / 100))
	elseif fill == "solid" then
		local r, g, b = ns.WindowColour("general.backdrop")
		ns.SetOutlineFill(outline, r, g, b, ns.WindowOpacity(0.95))
	else
		local r, g, b = ns.WindowColour(KEY .. ".panel")
		ns.SetOutlineFill(outline, r, g, b, 1)
	end
end

local function Reveal(own, on)
	for _, entry in ipairs(own.outlines) do
		local shown = on and (entry.only == nil or (entry.only == "dark") == ns.ThemeDark())
		Fill(entry.outline, entry.fill)
		ns.SetOutline(entry.outline, shown, shown)
	end
	for _, paint in ipairs(own.paints) do
		if not paint.manual then
			Show(paint, on)
		end
	end
end

local function Kind(name, label, option, make, apply, host)
	KINDS[name] = { label = label, option = option, make = make, apply = apply, host = host }
end

local function IsOn(kind, group)
	local option = KINDS[kind].option
	return ns.Enabled(KEY) and ns.Get(KEY .. "." .. group) == true and (option == nil or Opt(option) == true)
end

local function Build(frame, def, own, flag, on)
	def.make(frame, own, flag)
	def.apply(frame, own, on)
end

local function Release(kind)
	if released[kind] then
		return
	end
	released[kind] = true
	local def = KINDS[kind]
	for frame, entries in pairs(styled) do
		local own = entries[kind]
		if own and not own.broken then
			own.broken = true
			pcall(def.apply, frame, own, false)
		end
	end
end

local function Apply(kind, frame, own, on)
	local def = KINDS[kind]
	if not ns.EachPart(KEY, def.label, def.apply, frame, own, on) and ns.PartStopped(KEY, def.label) then
		Release(kind)
	end
end

local function Style(kind, frame, group, flag)
	if ns.Forbidden(frame) then
		return
	end
	local def = KINDS[kind]
	if ns.PartStopped(KEY, def.label) then
		return
	end
	local had = styled[frame] and styled[frame][kind]
	if had then
		if not had.broken then
			Apply(kind, frame, had, IsOn(kind, group))
		end
		return
	end
	if not IsOn(kind, group) then
		return
	end
	local own = { kind = kind, group = group, paints = {}, outlines = {} }
	local function Make()
		if styled[frame] and styled[frame][kind] then
			return
		end
		if not IsOn(kind, group) then
			pcall(def.apply, frame, own, false)
			return
		end
		local entries = styled[frame]
		if not entries then
			entries = {}
			styled[frame] = entries
		end
		entries[kind] = own
		if ns.EachPart(KEY, def.label, Build, frame, def, own, flag, true) then
			ns.Count(KEY)
		else
			own.broken = true
			pcall(def.apply, frame, own, false)
			if ns.PartStopped(KEY, def.label) then
				Release(kind)
			end
		end
	end
	local host = def.host and def.host(frame, flag) or frame
	if InCombatLockdown() and (Protected(frame) or Protected(host)) then
		dry = true
		ns.EachPart(KEY, def.label, Build, frame, def, own, flag, true)
		dry = false
		ns.OutOfCombat(Make)
	else
		Make()
	end
end

local function Again(frame, kind)
	local entry = styled[frame] and styled[frame][kind]
	if entry and not entry.broken then
		Apply(kind, frame, entry, IsOn(kind, entry.group))
	end
end

local function MapWindow(frame)
	local parent = ParentOf(frame)
	if parent and Part(parent, "ScrollContainer") then
		return parent
	end
	return nil
end

Kind("window", "window frames", nil,
	function(frame, own, flag)
		if flag == "parchment" then
			own.parchment = true
			own.rock = RegionAt(frame, "BACKGROUND", -6)
		end
		if flag ~= true then
			ns.ThemeCalm(Outlined(own, MapWindow(frame) or frame, frame, flag == "solid" and "solid" or "window", true), "window")
		end
	end,
	function(frame, own, on)
		local nine = Part(frame, "NineSlice")
		if nine then
			for _, name in ipairs(PIECES) do
				Fade(Part(nine, name), on)
			end
		end
		local background = Part(frame, "Bg")
		if own.parchment then
			Fade(own.rock, on)
		elseif IsTexture(background) then
			Fade(background, on)
		elseif background then
			for _, name in ipairs(FLAT_BG) do
				Fade(Part(background, name), on)
			end
		end
		Fade(Part(nine, "Center"), on)
		for _, name in ipairs(PIECES) do
			Fade(Part(frame, name), on)
		end
		for _, name in ipairs(OWN_PIECES) do
			Fade(Part(frame, name), on)
		end
		Fade(Part(frame, "TopTileStreaks"), on)
		Fade(Part(frame, "TitleBg"), on)
		local portrait = Part(frame, "PortraitContainer")
		Fade(portrait and Part(portrait, "portrait"), on and not Opt("portrait"))
		local border = Part(frame, "Border")
		if border then
			for _, name in ipairs(PIECES) do
				Fade(Part(border, name), on)
			end
			Fade(Part(border, "Bg"), on)
		end
		ns.Items.Title(frame, on)
		if own.outlines[1] then
			ns.SetOutlineThickness(own.outlines[1].outline, on and ns.ThemeDark() and 1 or nil)
		end
		Reveal(own, on)
	end,
	function(frame, flag)
		return flag ~= true and MapWindow(frame) or nil
	end)

Kind("art", "window backgrounds", nil,
	function(frame, own, flag)
		own.depth = flag and flag.depth or 0
		own.keep = flag and flag.keep
	end,
	function(frame, own, on)
		Strip(frame, own.depth, on, own.keep)
	end)

Kind("fades", "window pictures", nil,
	function(frame, own, flag)
		own.list = flag.list
		own.unless = flag.unless
	end,
	function(frame, own, on)
		local fade = on and not (own.unless and Opt(own.unless))
		for _, region in ipairs(own.list) do
			Fade(region, fade)
		end
	end)

Kind("ink", "page text", nil,
	function(frame, own, flag)
		own.list = flag.list
		own.unless = flag.unless
	end,
	function(frame, own, on)
		local light = on and not (own.unless and Opt(own.unless))
		for _, entry in ipairs(own.list) do
			local colour = entry[2]
			if type(colour) == "function" then
				colour = colour()
			end
			Ink(entry[1], light and colour or nil)
		end
	end)

Kind("eye", "looking for group eye", nil,
	function(frame, own)
		own.pieces = Pieces(Held(frame, "texture"))
		own.frames = Pieces(frame)
		for _, key in ipairs(EYE_FRAMES) do
			own.frames[#own.frames + 1] = Held(frame, key)
		end
	end,
	function(frame, own, on)
		local fade = on and not Opt("eye")
		for _, region in ipairs(own.pieces) do
			Fade(region, fade)
		end
		for _, part in ipairs(own.frames) do
			Fade(part, fade, true)
		end
		if type(frame.EnableMouse) == "function" and not (InCombatLockdown() and Protected(frame)) then
			if fade and own.mouse == nil and type(frame.IsMouseEnabled) == "function" then
				local ok, taking = pcall(frame.IsMouseEnabled, frame)
				own.mouse = ok and not ns.IsSecret(taking) and taking ~= false
			end
			if fade then
				if own.mouse ~= nil then
					pcall(frame.EnableMouse, frame, false)
				end
			elseif own.mouse ~= nil then
				pcall(frame.EnableMouse, frame, own.mouse)
				own.mouse = nil
			end
		end
	end)

Kind("inset", "insets", nil,
	function() end,
	function(frame, own, on)
		Fade(Part(frame, "Background"), on)
		Fade(Part(frame, "Bg"), on)
		local nine = Part(frame, "NineSlice")
		if nine then
			for _, name in ipairs(PIECES) do
				Fade(Part(nine, name), on)
			end
		end
	end)

Kind("close", "close buttons", "buttons",
	function(frame, own, pane)
		own.pane = pane
		local shape = pane and "left" or "x"
		own.glyph = Glyph(own, frame, frame, { layer = "OVERLAY", shape = shape, role = "white", alpha = 0.6, size = 10 })
		own.hover = Glyph(own, frame, frame, { layer = "HIGHLIGHT", shape = shape, role = "accent", alpha = 1, size = 10 })
	end,
	function(frame, own, on)
		for _, which in ipairs(STATES) do
			Fade(State(frame, which), on)
		end
		Fade(Part(frame, "Border"), on)
		if on and ns.ThemeDark() and own.edge == nil and not dry and not (InCombatLockdown() and Protected(frame)) then
			own.edge = Outlined(own, frame, Box(frame, frame, 4, 4, 4, 4), "panel", false, "dark") or false
		end
		if own.glyph and own.pane and not ns.Forbidden(own.pane) then
			local shape = Shown(own.pane) and "left" or "right"
			if own.glyph.shape ~= shape then
				Place(own.glyph, shape)
				Place(own.hover, shape)
			end
		end
		Reveal(own, on)
	end)

Kind("button", "buttons", "buttons",
	function(frame, own, flag)
		own.plain = flag == "plain"
		Outlined(own, frame, frame, "panel")
		Tint(own, frame, frame, "HIGHLIGHT", "accent", 0.25)
	end,
	function(frame, own, on)
		for _, key in ipairs({ "Left", "Middle", "Center", "Right" }) do
			Fade(Part(frame, key), on)
		end
		Fade(State(frame, "Highlight"), on)
		if own.plain then
			for _, which in ipairs(STATES) do
				Fade(State(frame, which), on)
			end
		end
		Reveal(own, on)
	end)

Kind("tab", "tabs", "tabs",
	function(frame, own)
		local top, bottom = 1, 3
		if Field(frame, "isTabOnTop") == true or Field(frame, "isTopTab") == true then
			top, bottom = bottom, top
		end
		local box = Box(frame, frame, 3, 3, top, bottom)
		Outlined(own, frame, box, "panel")
		Tint(own, frame, box, "HIGHLIGHT", "accent", 0.25)
		own.chosen = Tint(own, frame, box, "BORDER", "accent", 0.35, nil, true)
	end,
	function(frame, own, on)
		FadeArray(frame, "TabTextures", on)
		FadeArray(frame, "RotatedTextures", on)
		for _, key in ipairs(TAB_SQUARES) do
			Fade(Part(frame, key), on)
		end
		Reveal(own, on)
		if own.chosen then
			Show(own.chosen, on and ns.ThemeDark() and Watch.Chosen(frame))
		end
	end)

function Watch.Chosen(frame)
	if Shown(Part(frame, "LeftActive")) or Shown(Part(frame, "LeftDisabled")) then
		return true
	end
	local name = NameOf(frame)
	return name ~= nil and Shown(rawget(_G, name .. "LeftDisabled"))
end

function Watch.TabChosen(tab)
	if ns.Enabled(KEY) and ns.ThemeDark() and Usable(tab) and styled[tab] and styled[tab].tab then
		Soon(KINDS.tab.label, Again, tab, "tab")
	end
end

local TAB_ICONS = { large = 42, medium = 36, small = 30 }
local TAB_PADDING = 5

local function SizeOf(region)
	if not Usable(region) then
		return nil
	end
	local ok, width, height = pcall(region.GetSize, region)
	if ok and not ns.IsSecret(width) and not ns.IsSecret(height) and type(width) == "number" and type(height) == "number"
		and width > 0 and height > 0 then
		return width, height
	end
	return nil
end

local function FitSquare(own, key, region, side)
	local fit = own[key]
	if not fit then
		fit = {}
		own[key] = fit
	end
	local width, height = SizeOf(region)
	if width and not (fit.set and width == fit.set and height == fit.set) then
		fit.gameWidth, fit.gameHeight = width, height
	end
	if side then
		if fit.gameWidth then
			if width ~= side or height ~= side then
				pcall(region.SetSize, region, side, side)
			end
			fit.set = side
		end
	elseif fit.set and width then
		if width == fit.set and height == fit.set then
			pcall(region.SetSize, region, fit.gameWidth, fit.gameHeight)
		end
		fit.set = nil
	end
end

local ICON_EXTENT = 50

local function Holds(fit)
	return fit ~= nil and fit.set ~= nil
end

local function FitMask(frame, own, side)
	local mask, icon = own.mask, own.icon
	local fit = own.maskFit
	if not fit then
		if not side then
			return
		end
		local width, height = SizeOf(mask)
		local ok, point, anchor, relative, x, y = pcall(icon.GetPoint, icon, 1)
		if not width or not ok or ns.IsSecret(point) or ns.IsSecret(anchor) or ns.IsSecret(relative) or ns.IsSecret(x) or ns.IsSecret(y) then
			return
		end
		if point ~= "CENTER" or relative ~= "CENTER" or anchor ~= frame or type(x) ~= "number" or type(y) ~= "number" then
			return
		end
		fit = { width = width, height = height, x = x, y = y }
		own.maskFit = fit
	end
	if side and fit.set ~= side then
		local ratio = side / ICON_EXTENT
		pcall(mask.SetSize, mask, fit.width * ratio, fit.height * ratio)
		pcall(mask.SetPoint, mask, "CENTER", frame, "CENTER", fit.x * (1 - ratio), fit.y * (1 - ratio))
		fit.set = side
	elseif not side and fit.set then
		pcall(mask.SetSize, mask, fit.width, fit.height)
		pcall(mask.SetPoint, mask, "CENTER", frame, "CENTER", 0, 0)
		fit.set = nil
	end
end

local function SizeSideTab(frame, own, on)
	local side = on and Field(frame, "fillToInterior") == true and TAB_ICONS[Opt("sideTabSize")] or nil
	if not side and not (Holds(own.tabFit) or Holds(own.iconFit) or Holds(own.maskFit)) then
		return
	end
	if InCombatLockdown() and Protected(frame) then
		if not own.sizeWaits then
			own.sizeWaits = true
			ns.OutOfCombat(function()
				own.sizeWaits = nil
				if own.broken then
					SizeSideTab(frame, own, false)
				else
					Again(frame, "sideTab")
				end
			end)
		end
		return
	end
	FitSquare(own, "tabFit", frame, side and side + TAB_PADDING)
	FitSquare(own, "iconFit", own.icon, side)
	FitMask(frame, own, side and own.mask and not Opt("squareTabs") and side or nil)
end

function Watch.ReadSideTab(frame, entry)
	do
		if type(frame.GetChecked) == "function" then
			local ok, checked = pcall(frame.GetChecked, frame)
			if ok and not ns.IsSecret(checked) and type(checked) == "boolean" then
				entry.checked = checked
			end
		else
			entry.checked = Shown(Part(frame, "SelectedTexture"))
		end
	end
end

function Watch.ResetSideTab(frame)
	local entry = styled[frame] and styled[frame].sideTab
	if entry then
		Watch.ReadSideTab(frame, entry)
		Again(frame, "sideTab")
	end
end

function Watch.RefreshSideTabs()
	for frame, entries in pairs(styled) do
		if entries.sideTab then
			Soon("side tabs", Watch.ResetSideTab, frame)
		end
	end
	ns.Items.Retitle()
end

Watch.SideTabChanged = Watch.RefreshSideTabs

Kind("sideTab", "side tabs", "sideTabs",
	function(frame, own, flag)
		own.sidebar = flag == "sidebar"
		own.icon = Part(frame, "Icon")
		if not own.icon then
			error("no icon", 0)
		end
		Outlined(own, frame, own.icon, "panel")
		Tint(own, frame, own.icon, "HIGHLIGHT", "white", HOVER[4], "ADD")
		if own.sidebar then
			own.checkedTex = State(frame, "Checked")
			Retint(own.checkedTex, own.icon, HOVER)
			return
		end
		own.mask = Part(frame, "Mask")
		own.selected = Tint(own, frame, own.icon, "OVERLAY", "white", HOVER[4], "ADD", true)
		own.checked = Shown(Part(frame, "SelectedTexture"))
		HookScript(frame, "OnMouseUp", Watch.SideTabChanged)
		HookScript(frame, "OnShow", Watch.SideTabChanged)
	end,
	function(frame, own, on)
		if own.sidebar then
			if own.ring == nil then
				own.ring = ns.RegionWithAtlas(frame, STAT_TAB_RING) or false
				if not own.ring then
					ns.Note(KEY, "Windows: the default border of a sidebar tab was not found and is still shown.")
				end
			end
			Fade(own.ring or nil, on)
		else
			Fade(Part(frame, "Background"), on)
			Fade(Part(frame, "SelectedTexture"), on)
			Fade(Part(frame, "HighlightTexture"), on)
		end
		local square = on and Opt("squareTabs")
		if own.mask and IsTexture(own.icon) then
			if square and not own.unmasked then
				own.unmasked = pcall(own.icon.RemoveMaskTexture, own.icon, own.mask)
			elseif not square and own.unmasked then
				own.unmasked = not pcall(own.icon.AddMaskTexture, own.icon, own.mask)
			end
		end
		if square then
			Crop(own.icon, Opt("crop") / 100)
		else
			Uncrop(own.icon)
		end
		SizeSideTab(frame, own, on)
		Reveal(own, on)
		Watch.LitTab(frame, own, on)
	end)

function Watch.LitTab(frame, own, on)
	local dark = on and ns.ThemeDark()
	local ar, ag, ab = ns.WindowColour(KEY .. ".accent")
	local lit = dark and own.checked == true
	if own.sidebar and type(frame.GetChecked) == "function" then
		local ok, checked = pcall(frame.GetChecked, frame)
		lit = dark and ok and not ns.IsSecret(checked) and checked == true
	end
	if own.outlines[1] then
		ns.SetOutlineColour(own.outlines[1].outline, lit and ar or nil, lit and ag or nil, lit and ab or nil)
	end
	if own.checkedTex and not dry then
		pcall(own.checkedTex.SetColorTexture, own.checkedTex, dark and ar or HOVER[1], dark and ag or HOVER[2], dark and ab or HOVER[3], HOVER[4])
	end
	if own.selected then
		local role = dark and "accent" or "white"
		if own.selected.role ~= role then
			own.selected.role, own.selected.r = role, nil
			pcall(own.selected.texture.SetBlendMode, own.selected.texture, dark and "BLEND" or "ADD")
		end
		Show(own.selected, on and own.checked == true)
	end
end

function Watch.Empty(frame, own)
	if own.empty ~= nil then
		return own.empty
	end
	local look = ns.CharacterLook
	if look ~= nil and look.Gear(frame, own) then
		local empty = look.Empty(frame)
		if empty ~= nil then
			return empty
		end
	end
	local icon = own.icon
	if not Shown(icon) then
		return true
	end
	local ok, file = pcall(icon.GetTexture, icon)
	if not ok or ns.IsSecret(file) then
		return false
	end
	local blank = Field(frame, "backgroundTextureName")
	return file == nil or (blank ~= nil and file == blank)
end

local function SlotOf(button)
	if button == nil or ns.IsSecret(button) or type(button) ~= "table" then
		return nil
	end
	local own = slots[button]
	if own and not own.broken then
		return own
	end
	return nil
end

local function ItemIcon(button)
	local icon = Part(button, "Icon") or Part(button, "icon")
	if icon then
		return icon
	end
	local name = NameOf(button)
	return name and Part(_G, name .. "IconTexture") or nil
end

local function IsRed(r, g, b)
	return type(r) == "number" and r > 0 and g == 0 and b == 0
end

Kind("slot", "item slots", "slots",
	function(frame, own, flag)
		own.icon = ItemIcon(frame)
		own.mask = Part(frame, "Mask")
		own.still = flag == "still"
		own.ammo = NameOf(frame) == AMMO_SLOT
		Outlined(own, frame, frame, "panel")
		local border = Part(frame, "IconBorder")
		if Shown(border) then
			local r, g, b = VertexColour(border)
			own.quality = r and { r, g, b } or nil
		end
		local r, g, b = VertexColour(State(frame, "Normal"))
		own.worn = r ~= nil and IsRed(r, g, b)
		slots[frame] = own
	end,
	function(frame, own, on)
		Fade(State(frame, "Normal"), on)
		Fade(Part(frame, "IconBorder"), on)
		local plate = Part(frame, "BorderFrame")
		if plate then
			Strip(plate, 0, on)
		end
		if own.ammo then
			if own.ring == nil then
				own.ring = ns.RegionWithAtlas(frame, AMMO_RING) or false
			end
			Fade(own.ring or nil, on)
		end
		Unmask(own, "unmasked", own.icon, own.mask, on)
		if on and Opt("crop") > 0 and not own.still then
			Crop(own.icon, Opt("crop") / 100)
		else
			Uncrop(own.icon)
		end
		local r, g, b
		if on then
			if own.worn then
				r, g, b = BROKEN[1], BROKEN[2], BROKEN[3]
			elseif own.quality and Opt("quality") and not own.ammo and ns.Items.Passes(own.quality) then
				r, g, b = own.quality[1], own.quality[2], own.quality[3]
			end
		end
		if own.outlines[1] then
			ns.SetOutlineColour(own.outlines[1].outline, r, g, b)
			ns.SetOutlineAlpha(own.outlines[1].outline, on and ns.ThemeDark() and Watch.Empty(frame, own) and 0.55 or nil, nil)
		end
		if on and not dry and Opt("slotTints") and not own.tinted then
			own.tinted = true
			local function Tinted()
				Retint(State(frame, "Highlight"), frame, HOVER)
				Retint(State(frame, "Pushed"), frame, SLOT_PRESSED)
			end
			if InCombatLockdown() and Protected(frame) then
				ns.OutOfCombat(Tinted)
			else
				Tinted()
			end
		end
		Unmask(own, "pushedUnmasked", State(frame, "Pushed"), own.mask, on and Opt("slotTints") == true and own.tinted == true)
		ns.Items.Slot(frame)
		Reveal(own, on)
	end)

Kind("scroll", "scroll bars", "scroll",
	function(frame, own)
		local track = Part(frame, "Track")
		local thumb = Part(track, "Thumb")
		own.track, own.knob = track, thumb
		for _, paint in ipairs({ Tint(own, track, track, "BACKGROUND", "black", 0.3), Tint(own, thumb, thumb, "ARTWORK", "accent", 0.25),
			Tint(own, thumb, thumb, "HIGHLIGHT", "accent", 0.5) }) do
			paint.only = "flat"
		end
		for key, shape in pairs({ Back = "up", Forward = "down" }) do
			local arrow = Part(frame, key)
			Glyph(own, arrow, arrow, { layer = "OVERLAY", shape = shape, role = "white", alpha = 0.6, size = 6 })
			Glyph(own, arrow, arrow, { layer = "HIGHLIGHT", shape = shape, role = "accent", alpha = 1, size = 6 })
		end
	end,
	function(frame, own, on)
		local track = Part(frame, "Track")
		local thumb = Part(track, "Thumb")
		for _, key in ipairs(SCROLL_PARTS) do
			Fade(Part(track, key), on)
			Fade(Part(thumb, key), on)
		end
		Fade(Part(Part(frame, "Back"), "Texture"), on)
		Fade(Part(Part(frame, "Forward"), "Texture"), on)
		if on and ns.ThemeDark() and own.rail == nil and not dry and not (InCombatLockdown() and Protected(frame)) then
			own.rail = Watch.Thin(own, own.track, "BORDER", "trough", 2) or false
			own.thin = Watch.Thin(own, own.knob, "OVERLAY", "accent", 4) or false
		end
		Reveal(own, on)
	end)

function Watch.Thin(own, target, layer, role, width)
	if not Usable(target) or ns.Forbidden(target) then
		return nil
	end
	local paint = Tint(own, target, target, layer, role, 1)
	paint.only = "dark"
	paint.texture:ClearAllPoints()
	paint.texture:SetPoint("TOP", target, "TOP", 0, 0)
	paint.texture:SetPoint("BOTTOM", target, "BOTTOM", 0, 0)
	paint.texture:SetWidth(width)
	return paint
end

Kind("check", "check boxes", "checks",
	function(frame, own)
		local box = Box(frame, frame, 4, 4, 4, 4)
		Outlined(own, frame, box, "panel")
		Retint(State(frame, "Checked"), frame, CHECK_ON, 6)
		Retint(State(frame, "DisabledChecked"), frame, CHECK_OFF, 6)
		Retint(State(frame, "Highlight"), box, HOVER)
	end,
	function(frame, own, on)
		Fade(State(frame, "Normal"), on)
		Fade(State(frame, "Pushed"), on)
		if on and not dry then
			local r, g, b = ns.WindowCheckRGB(CHECK_ON[1], CHECK_ON[2], CHECK_ON[3])
			if own.checkR ~= r or own.checkG ~= g or own.checkB ~= b then
				local checked = State(frame, "Checked")
				if checked then
					checked:SetColorTexture(r, g, b, CHECK_ON[4])
				end
				own.checkR, own.checkG, own.checkB = r, g, b
			end
		end
		Reveal(own, on)
	end)

Kind("edit", "text boxes", "inputs",
	function(frame, own, flag)
		own.multi = flag == "multi"
		if own.multi then
			Outlined(own, frame, frame, "panel")
			return
		end
		local parent = ParentOf(frame)
		if not parent or ns.Forbidden(parent) then
			error("no parent", 0)
		end
		Outlined(own, parent, Box(parent, frame, -5, 0, 0, 0), "panel")
	end,
	function(frame, own, on)
		for _, key in ipairs(own.multi and MULTI_LINE_CAPS or EDIT_CAPS) do
			Fade(EditCap(frame, key), on)
		end
		Reveal(own, on)
	end,
	function(frame, flag)
		return flag ~= "multi" and ParentOf(frame) or nil
	end)

Kind("dropdown", "dropdowns", "inputs",
	function(frame, own)
		Outlined(own, frame, frame, "panel")
		Tint(own, frame, frame, "HIGHLIGHT", "accent", 0.25)
		Glyph(own, frame, frame, { layer = "OVERLAY", shape = "down", role = "white", alpha = 0.8, size = 8, point = "RIGHT", x = -12 })
	end,
	function(frame, own, on)
		Fade(Part(frame, "Background"), on)
		Fade(Part(frame, "Arrow"), on)
		Reveal(own, on)
	end)

Kind("bar", "progress bars", "bars",
	function(frame, own)
		Outlined(own, frame, Box(frame, Part(frame, "FillArea") or frame, 0, 0, 0, 0, 15), "window")
		own.fill = Part(frame, "Fill")
		own.mask = Part(frame, "Mask")
		own.back = ns.RegionWithAtlas(frame, BAR_BACKGROUND)
		if not own.back then
			ns.Note(KEY, "Windows: the default background of a progress bar was not found and is still shown.")
		end
	end,
	function(frame, own, on)
		Fade(own.back, on)
		if IsTexture(own.fill) and own.mask then
			if on and not own.unmasked then
				own.unmasked = pcall(own.fill.RemoveMaskTexture, own.fill, own.mask)
			elseif not on and own.unmasked then
				own.unmasked = not pcall(own.fill.AddMaskTexture, own.fill, own.mask)
			end
		end
		Reveal(own, on)
	end)

Kind("divider", "dividers", nil,
	function(frame, own)
		if dry then
			return
		end
		own.line = Mine(frame:CreateTexture(nil, "OVERLAY", nil, 7))
		own.line:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -1)
		own.line:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
	end,
	function(frame, own, on)
		if not own.line then
			return
		end
		local r, g, b = ns.WindowColour("general.border")
		own.line:SetWidth(ns.Pixels(frame, ns.Get("general.thickness")))
		own.line:SetColorTexture(r, g, b, 1)
		own.line:SetShown(on and not ns.Borderless())
	end)

Kind("category", "category buttons", "buttons",
	function(frame, own)
		local icon = Part(frame, "Icon")
		if not icon then
			error("no icon", 0)
		end
		Outlined(own, frame, icon, "panel")
		Tint(own, frame, icon, "HIGHLIGHT", "white", 0.1, "ADD")
	end,
	function(frame, own, on)
		Fade(Part(frame, "Cover"), on)
		Fade(State(frame, "Pushed"), on)
		Fade(State(frame, "Highlight"), on)
		Reveal(own, on)
	end)

Kind("iconButton", "vendor buttons", "buttons",
	function(frame, own)
		own.icon = Part(frame, "Icon")
		Outlined(own, frame, frame, "panel")
		Tint(own, frame, frame, "HIGHLIGHT", "white", 0.3, "ADD")
	end,
	function(frame, own, on)
		Strip(frame, 0, on, own.icon)
		Reveal(own, on)
	end)

Kind("plate", "stat headers", "buttons",
	function(frame, own)
		Outlined(own, frame, Box(frame, frame, 0, 0, 0, 0, 22), "panel")
	end,
	function(frame, own, on)
		Fade(Part(frame, "Background"), on)
		Reveal(own, on and not ns.ThemeDark())
		if ns.CharacterLook then
			ns.CharacterLook.Header(frame, on and ns.ThemeDark())
		end
	end)

Kind("header", "list headers", "rows",
	function(frame, own)
		Outlined(own, frame, frame, "panel")
		Tint(own, frame, frame, "HIGHLIGHT", "accent", 0.25)
	end,
	function(frame, own, on)
		Fade(State(frame, "Normal"), on)
		Fade(State(frame, "Highlight"), on)
		for _, key in ipairs(EDIT_CAPS) do
			Fade(Part(frame, key), on)
		end
		FadeArray(frame, "HighlightTextureRegions", on)
		Reveal(own, on)
	end)

Kind("line", "list lines", "rows",
	function(frame, own)
		own.selected = Part(frame, "SelectedHighlight") or Part(frame, "SelectedTexture")
		Tint(own, frame, frame, "HIGHLIGHT", "accent", 0.25)
	end,
	function(frame, own, on)
		Fade(Part(frame, "NormalTexture"), on)
		Fade(State(frame, "Normal"), on)
		Fade(Part(frame, "HighlightTexture"), on)
		Fade(State(frame, "Highlight"), on)
		if on and not dry and not own.tinted then
			own.tinted = true
			Retint(own.selected, frame, HOVER)
		end
		Reveal(own, on)
	end)

Kind("menu", "menus", nil,
	function(frame, own)
		if dry then
			return
		end
		own.box = Mine(CreateFrame("Frame", nil, frame))
		own.box:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
		own.box:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
		own.gap = 0
		Outlined(own, own.box, own.box, "solid")
	end,
	function(frame, own, on)
		for _, style in ipairs(MENU_BACKGROUNDS) do
			local background = own.box and ns.RegionWithAtlas(frame, style[1])
			if background then
				Fade(background, on)
				if own.gap ~= style[2] and not (InCombatLockdown() and Protected(frame)) then
					own.box:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, style[2])
					own.gap = style[2]
				end
			end
		end
		Reveal(own, on)
	end)

local function IsClose(frame)
	if type(frame.GetNormalTexture) ~= "function" then
		return false
	end
	if Part(frame, "Left") and Part(frame, "Right") then
		return false
	end
	local name = NameOf(frame)
	if name and name:find("CloseButton$") then
		return true
	end
	local parent = ParentOf(frame)
	if parent and Part(parent, "CloseButton") == frame then
		return true
	end
	local normal = State(frame, "Normal")
	if normal then
		local ok, atlas = pcall(normal.GetAtlas, normal)
		return ok and not ns.IsSecret(atlas) and type(atlas) == "string" and atlas:lower():find("^redbutton%-exit") ~= nil
	end
	return false
end

local function IsCheck(frame)
	if type(frame.GetCheckedTexture) ~= "function" or Part(frame, "Icon") or Part(frame, "icon") or Part(frame, "Name") then
		return false
	end
	local ok, width, height = pcall(frame.GetSize, frame)
	if not ok or ns.IsSecret(width) or ns.IsSecret(height) or type(width) ~= "number" or type(height) ~= "number" then
		return false
	end
	return width >= 20 and width <= 32 and height >= 20 and height <= 32 and math.abs(width - height) <= 2 and State(frame, "Checked") ~= nil
end

local function IsWindow(frame)
	local nine = Part(frame, "NineSlice")
	if not nine then
		return false
	end
	for _, name in ipairs(PIECES) do
		if not Part(nine, name) then
			return false
		end
	end
	return Part(frame, "TitleContainer") ~= nil or Part(frame, "CloseButton") ~= nil or Part(frame, "PortraitContainer") ~= nil
end

local function Classify(frame)
	local track = Part(frame, "Track")
	if track and Part(track, "Thumb") and Part(frame, "Back") and Part(frame, "Forward") then
		return "scroll"
	end
	if Part(frame, "Background") and Part(frame, "Icon") and Part(frame, "Mask") and Part(frame, "SelectedTexture") and Part(frame, "TabGlow") then
		return "sideTab"
	end
	if Part(frame, "Left") and Part(frame, "LeftActive") and (Part(frame, "TabTextures") or Part(frame, "RotatedTextures")) then
		return "tab"
	end
	if Part(frame, "IconBorder") and (Part(frame, "icon") or Part(frame, "Icon")) and Part(frame, "NormalTexture") then
		return "slot", (type(Field(frame, "emptyBackgroundAtlas")) == "string" or Part(frame, "EmptyBagIcon") ~= nil) and "still" or nil
	end
	if IsClose(frame) then
		return "close"
	end
	if Part(frame, "Background") and Part(frame, "Text") and (Part(frame, "Arrow") or Part(frame, "ResetButton")) and type(frame.SetupMenu) == "function" then
		return "dropdown"
	end
	if IsCheck(frame) then
		return "check"
	end
	if type(frame.HighlightText) == "function" and EditCap(frame, "Left") and EditCap(frame, "Middle") and EditCap(frame, "Right") then
		return "edit"
	end
	if Part(frame, "TopLeftTex") and Part(frame, "MiddleTex") then
		return "edit", "multi"
	end
	if Part(frame, "Left") and Part(frame, "Right") and not Part(frame, "LeftActive") then
		if Part(frame, "Middle") and Part(frame, "Text") and not Part(frame, "Center") then
			return "button"
		elseif Part(frame, "Center") and type(Field(frame, "atlasName")) == "string" then
			return "button"
		end
	end
	if Part(frame, "Flash") and Part(frame, "Text") and type(Field(frame, "baseWidth")) == "number" and State(frame, "Normal") then
		return "button", "plain"
	end
	if Part(frame, "Fill") and Part(frame, "Mask") and Part(frame, "Text") and type(frame.SetFillPercent) == "function" then
		return "bar"
	end
	if Part(frame, "NineSlice") and Part(frame, "Bg") and Field(frame, "layoutType") == "InsetFrameTemplate" then
		return "inset"
	end
	if Part(frame, "NineSlice") and Part(frame, "Background") and "InsetFrameTemplate" == Field(frame, "layoutType") then
		return "inset"
	end
	if IsWindow(frame) then
		return "window"
	end
	return nil
end

local function RowKind(frame)
	if Part(frame, "HighlightTexture") and (Part(frame, "SelectedHighlight") or Part(frame, "SelectedTexture")) then
		return "line"
	end
	local folds = Part(frame, "CollapseButton") ~= nil and State(frame, "Normal") ~= nil
	local sliced = Part(frame, "Left") and Part(frame, "Middle") and Part(frame, "Right") and Part(frame, "HighlightMiddle")
	if folds or sliced then
		return "header"
	end
	return nil
end

local HOLDS = { inset = true, window = true }

local Rows

local function Visit(child, group, state)
	state.descend = false
	if ns.Forbidden(child) or ns.Own[child] or state.skip[child] then
		return
	end
	if type(child.SetCooldown) == "function" or type(child.CreateActor) == "function" or type(child.SetDisplayInfo) == "function" then
		return
	end
	if state.pages[child] then
		state.descend = true
		return
	end
	local kind, flag = Classify(child)
	if not kind and state.rows then
		kind = RowKind(child)
	end
	if kind then
		Style(kind, child, group, flag)
		state.descend = HOLDS[kind] == true or flag == "multi"
	else
		if Part(child, "ScrollTarget") then
			Rows(child, group)
		end
		state.descend = type(child.HighlightText) ~= "function" and Part(child, "ScrollTarget") == nil
	end
end

local function HoldsFrames(frame)
	for _, child in ipairs(Children(frame)) do
		if not ns.Forbidden(child) and not ns.Own[child] then
			return true
		end
	end
	return false
end

local function TooLarge(state)
	ns.Note(KEY, ("Windows: part of the %s window is too large and keeps Blizzard's look."):format(state.title))
end

local function Walk(frame, group, state, depth)
	if depth > MAX_DEPTH then
		if HoldsFrames(frame) then
			TooLarge(state)
		end
		return
	end
	for _, child in ipairs(Children(frame)) do
		if state.count >= MAX_FRAMES then
			TooLarge(state)
			return
		end
		state.count = state.count + 1
		if ns.EachPart(KEY, "search for controls", Visit, child, group, state) and state.descend then
			Walk(child, group, state, depth + 1)
		end
	end
end

local function StyleNew(frame, group, skip)
	local state = { count = 0, title = "", pages = {}, skip = skip or {} }
	for _, child in ipairs(Children(frame)) do
		if not styled[child] then
			ns.EachPart(KEY, "search for controls", Visit, child, group, state)
		end
	end
end

local looked = setmetatable({}, { __mode = "k" })

local function StyleRows(box, group)
	if not IsOn("line", group) then
		return
	end
	local target = Held(box, "ScrollTarget")
	for _, row in ipairs(target and Children(target) or {}) do
		if Usable(row) and not looked[row] then
			looked[row] = true
			local state = { count = 0, title = "list", pages = {}, skip = {}, rows = true }
			Visit(row, group, state)
			if state.descend then
				Walk(row, group, state, MAX_DEPTH - 2)
			end
		end
	end
end

do
	local watchedBoxes = setmetatable({}, { __mode = "k" })
	local boxOwners = setmetatable({}, { __mode = "k" })

	function Watch.Box(box, part, fn, group)
		local parts = watchedBoxes[box] or {}
		watchedBoxes[box] = parts
		if parts[part] then
			return
		end
		parts[part] = true
		local function Queue()
			Soon(part, fn, box, group)
		end
		HookScript(box, "OnShow", Queue)
		if type(box.RegisterCallback) == "function" then
			local owner = boxOwners[box] or {}
			boxOwners[box] = owner
			pcall(box.RegisterCallback, box, "OnUpdate", Queue, owner)
		end
	end
end

function Rows(box, group)
	Watch.Box(box, "list rows", StyleRows, group)
	ns.EachPart(KEY, "list rows", StyleRows, box, group)
end

Watch.toggles = setmetatable({}, { __mode = "k" })

function Watch.PaneChanged()
	Watch.RefreshSideTabs()
	for toggle in pairs(Watch.toggles) do
		Soon("close buttons", Again, toggle, "close")
	end
end

Watch.portraitTabs = setmetatable({}, { __mode = "k" })

function Watch.PortraitChanged()
	for tab in pairs(Watch.portraitTabs) do
		Soon("side tabs", Watch.ResetSideTab, tab)
	end
end

local function StyleHeaders(box, group)
	local target = Held(box, "ScrollTarget")
	for _, child in ipairs(target and Children(target) or {}) do
		if Usable(child) and not ns.Forbidden(child) and Part(child, "Background") then
			if Part(child, "Title") then
				Style("plate", child, group)
			elseif KINDS.statRow and Part(child, "Label") and Part(child, "Value") then
				Style("statRow", child, group)
			end
		end
	end
end

local STAT_LISTS = { "CharacterStatsPaneScrollBox", "CharacterStatsPanePetScrollBox" }

local function CharacterExtras(root, group)
	for index = 1, 4 do
		local tab = _G["PaperDollSidebarTab" .. index]
		if Usable(tab) then
			Style("sideTab", tab, group, "sidebar")
		end
	end
	local pane = Part(root, "RightPaneHost")
	local toggle = Part(root, "RightPaneToggleButton")
	if toggle and pane then
		Style("close", toggle, group, pane)
		Watch.toggles[toggle] = true
		HookScript(toggle, "OnClick", Watch.PaneChanged)
		HookScript(pane, "OnShow", Watch.PaneChanged)
		HookScript(pane, "OnHide", Watch.PaneChanged)
		HookScript(root, "OnShow", Watch.PaneChanged)
	end
	local portraitTab = Held(Held(root, "ModeTabs"), "CharacterTab")
	if portraitTab then
		Watch.portraitTabs[portraitTab] = true
		HookScript(root, "OnShow", Watch.PortraitChanged)
	end
	local scene = _G.CharacterModelScene
	if Usable(scene) and not ns.Forbidden(scene) then
		local list = {}
		for _, name in ipairs(RACE_ART) do
			list[#list + 1] = Part(scene, name)
		end
		Style("fades", scene, group, { list = list, unless = "raceArt" })
	end
	if pane then
		Style("divider", pane, group)
	end
	local petBar = _G.PetPaperDollFrameExpBar
	if Usable(petBar) then
		Style("bar", petBar, group)
	end
	local ammo = _G[AMMO_SLOT]
	if Usable(ammo) then
		Style("slot", ammo, group)
	end
	for _, name in ipairs(STAT_LISTS) do
		local box = Held(_G[name], "ScrollBox")
		if box then
			StyleHeaders(box, group)
			Watch.Box(box, "window details", StyleHeaders, group)
		end
	end
	if ns.CharacterLook then
		ns.CharacterLook.Extras(root, group)
	end
end

local function StyleCategories(view)
	if not Usable(view) or ns.Forbidden(view) then
		return
	end
	for _, button in ipairs(Part(view, "CategoryButtons") or {}) do
		Style("category", button, "groupfinder")
	end
end

local function GroupFinderExtras(root, group)
	local listing = _G.LFGListingFrame
	if not Usable(listing) or ns.Forbidden(listing) then
		return
	end
	StyleCategories(Part(listing, "CategoryView"))
	local roles = {}
	local solo = Held(listing, "SoloRoleButtons")
	for _, button in ipairs(Held(solo, "RoleButtons") or {}) do
		roles[#roles + 1] = button
	end
	local icon = Held(Held(listing, "GroupRoleButtons"), "RoleIcon")
	if icon then
		roles[#roles + 1] = icon
	end
	for _, button in ipairs(roles) do
		Style("fades", button, group, { list = Pieces(Held(button, "Background")), unless = "roleArt" })
	end
	local eye = _G.LFGParentFramePortrait
	if Usable(eye) then
		Style("eye", eye, group)
	end
end

local function FriendsExtras(root, group)
	Style("fades", root, group, { list = Pieces(_G.FriendsFrameIcon), unless = "portrait" })
end

local function QuestLogExtras(root, group)
	Style("fades", root, group, { list = Pieces(RegionAt(root, "OVERLAY", -1)), unless = "portrait" })
end

local NOT_TRADED = { "TradePlayerItem7", "TradeRecipientItem7" }

local function TradeExtras(root, group)
	local overlay = Held(root, "RecipientOverlay")
	Style("fades", overlay, group, { list = Pieces(Held(overlay, "portrait"), Held(overlay, "portraitFrame")), unless = "portrait" })
	Style("fades", root, group, { list = Pieces(_G.TradeRecipientBotLeftCorner, _G.TradeRecipientLeftBorder) })
	for _, name in ipairs(NOT_TRADED) do
		local cell = _G[name]
		Style("art", cell, group, { depth = 0, keep = RegionAt(cell, "ARTWORK", 0) })
	end
end

local function MerchantExtras(root, group)
	local list = Pieces(_G.MerchantFrameBottomLeftBorder)
	for _, name in ipairs(PAGE_BUTTONS) do
		list[#list + 1] = RegionAt(_G[name], "BACKGROUND", 0)
	end
	Style("fades", root, group, { list = list })
	for _, name in ipairs(MERCHANT_BUTTONS) do
		local button = _G[name]
		if Usable(button) then
			Style("iconButton", button, group)
		end
	end
end

local MERCHANT = { name = "MerchantFrame", title = "Vendor", group = "npc", special = MerchantExtras, strip = {} }
for index = 1, 12 do
	MERCHANT.strip[index] = "MerchantItem" .. index
end
MERCHANT.strip[13] = "MerchantBuyBackItem"
MERCHANT.strip[14] = "MerchantMoneyBg"
MERCHANT.strip[15] = "MerchantExtraCurrencyBg"

local TRADE = { name = "TradeFrame", title = "Trade", group = "npc", special = TradeExtras, strip = {} }
for index = 1, 6 do
	TRADE.strip[#TRADE.strip + 1] = "TradePlayerItem" .. index
	TRADE.strip[#TRADE.strip + 1] = "TradeRecipientItem" .. index
end
TRADE.strip[#TRADE.strip + 1] = "TradeRecipientMoneyBg"

local GUILD_BANK = { name = "GuildBankFrame", title = "Guild bank", group = "guild", addon = "Blizzard_GuildBankUI", strip = { "GuildBankFrame" } }
for index = 1, 7 do
	GUILD_BANK.strip[#GUILD_BANK.strip + 1] = "GuildBankFrame.Column" .. index
end

Watch.bags = setmetatable({}, { __mode = "k" })

function Watch.Parked(root)
	local call = ns.BagsParked
	if type(call) ~= "function" then
		return false
	end
	local ok, parked = pcall(call, root)
	return ok and parked == true
end

function Watch.BagChanged(root)
	local group = Watch.bags[root]
	if group and not Watch.Parked(root) then
		Soon("window details", StyleNew, root, group)
		Soon("item details", ns.Items.Bag, root)
		Soon(KINDS.window.label, Again, root, "window")
	end
end

function Watch.BagGenerated(frame)
	if type(frame) == "table" and not ns.IsSecret(frame) then
		Watch.BagChanged(frame)
	end
end

function Watch.BagsUpdated()
	for root in pairs(Watch.bags) do
		Watch.BagChanged(root)
	end
end

local function BagExtras(root, group)
	local border = Held(Held(root, "MoneyFrame"), "Border")
	Style("fades", border, group, { list = Keyed(border, EDIT_CAPS) })
	Watch.bags[root] = group
	HookScript(root, "OnShow", Watch.BagChanged)
end

Watch.banks = setmetatable({}, { __mode = "k" })

function Watch.BankChanged(root)
	local entry = Watch.banks[root]
	if entry then
		if entry.panel then
			Soon("window details", StyleNew, entry.panel, entry.group)
		end
		Soon("window details", StyleNew, root, entry.group)
		Watch.RefreshSideTabs()
	end
end

function Watch.BanksChanged()
	for root in pairs(Watch.banks) do
		Watch.BankChanged(root)
	end
end

local function BankExtras(root, group)
	local panel = Held(root, "BankPanel")
	if panel then
		Style("inset", panel, group)
		Style("art", Held(panel, "EdgeShadows"), group)
	end
	Watch.banks[root] = { panel = panel, group = group }
	HookScript(root, "OnShow", Watch.BankChanged)
end

local function DialogExtras(root, group)
	Style("art", Held(root, "Header"), group)
end

local function PopupExtras(root, group)
	Style("art", Held(root, "BG"), group)
end

local function AuctionExtras(root, group)
	Style("window", Held(root, "BuyDialog"), group)
end

local COMMUNITIES_PICTURES = { "Portrait", "TabardBackground", "TabardEmblem", "TabardBorder" }

local function CommunitiesExtras(root, group)
	local overlay = Held(root, "PortraitOverlay")
	local list = {}
	for _, key in ipairs(COMMUNITIES_PICTURES) do
		list[#list + 1] = Held(overlay, key)
	end
	Style("fades", overlay, group, { list = list, unless = "portrait" })
end

local INSPECT_BORDER = { "TopLeft", "TopRight", "BottomLeft", "BottomRight", "Left", "Right", "Top", "Bottom", "Bottom2" }

local function InspectExtras(root, group)
	local list = {}
	for _, part in ipairs(INSPECT_BORDER) do
		local piece = _G["InspectModelFrameBorder" .. part]
		if Usable(piece) then
			list[#list + 1] = piece
		end
	end
	Style("fades", root, group, { list = list })
	local model = _G.InspectModelFrame
	if Usable(model) and not ns.Forbidden(model) then
		local art = {}
		for _, name in ipairs(RACE_ART) do
			art[#art + 1] = Part(model, name)
		end
		Style("fades", model, group, { unless = "raceArt", list = art })
	end
end

function Watch.RaceBackground(model)
	if model == nil or ns.IsSecret(model) or type(model) ~= "table" or ns.Forbidden(model) or not ns.Enabled(KEY) then
		return
	end
	local overlay = Part(model, "BackgroundOverlay")
	if overlay and faded[overlay] ~= nil then
		local ok, alpha = pcall(overlay.GetAlpha, overlay)
		if ok and not ns.IsSecret(alpha) and type(alpha) == "number" then
			faded[overlay] = alpha
		end
	end
	Again(model, "fades")
end

local function DressUpExtras(root, group)
	Style("fades", root, group, { unless = "raceArt", list = Pieces(Held(root, "ModelBackground")) })
end

local function MacroExtras(root, group)
	local portrait = _G.MacroFramePortrait
	Style("fades", root, group, { list = Pieces(portrait), unless = "portrait" })
	Style("art", root, group, { depth = 0, keep = Usable(portrait) and portrait or nil })
	Style("window", _G.MacroFrameTextBackground, group, "solid")
end

local function ToastExtras(root, group)
	Style("window", Held(root, "TooltipFrame"), group, "solid")
end

local TALENT_ART = { "Background", "BackgroundBorder", "ClassBackground" }
local SPELL_BOOK = { art = { "BookBGLeft", "BookBGRight", "BookBGHalved", "TopBar", "Bookmark", "BookCornerFlipbook" }, header = { "Backplate", "Border" },
	texts = { { "Name", { 1, 1, 1 } }, { "SubName", { 0.75, 0.75, 0.75 } }, { "RequiredLevel", { 0.75, 0.75, 0.75 } }, { "Text", { 1, 0.82, 0 }, "header" } },
	page = { 1, 0.82, 0 } }

Watch.book = {}

function Watch.BookInk(gold, role)
	return function()
		local r, g, b
		if role == "header" then
			r, g, b = ns.ThemeHeaderRGB()
		else
			r, g, b = ns.ThemeQuietRGB()
		end
		if ns.Finite(r) and ns.Finite(g) and ns.Finite(b) then
			return { r, g, b }
		end
		return gold
	end
end

function Watch.Page(book, group)
	local paged = Held(book, "PagedSpellsFrame")
	local list = paged and Field(paged, "frames")
	if type(list) ~= "table" or rawequal(list, Watch.book.last) then
		return
	end
	Watch.book.last = list
	for _, frame in ipairs(list) do
		if Usable(frame) and not ns.Forbidden(frame) then
			local texts = {}
			for _, entry in ipairs(SPELL_BOOK.texts) do
				local text = Part(frame, entry[1])
				if text then
					texts[#texts + 1] = { text, entry[3] and Watch.BookInk(entry[2], entry[3]) or entry[2] }
				end
			end
			Style("ink", frame, group, { list = texts, unless = "bookPages" })
			if Part(frame, "Text") and not Part(frame, "Name") then
				Style("fades", frame, group, { list = Keyed(frame, SPELL_BOOK.header), unless = "bookPages" })
			elseif ns.WindowArtSpell then
				ns.EachPart(KEY, "window art", ns.WindowArtSpell, frame, group)
			end
		end
	end
end

function Watch.BookShown()
	local watch = Watch.book
	if watch.frame then
		watch.frame:SetScript("OnUpdate", watch.step)
	end
end

function Watch.BookHidden()
	local watch = Watch.book
	if watch.frame then
		watch.frame:SetScript("OnUpdate", nil)
	end
end

function Watch.Book(book, group)
	local watch = Watch.book
	watch.target, watch.group, watch.last = book, group, nil
	Style("fades", book, group, { list = Keyed(book, SPELL_BOOK.art), unless = "bookPages" })
	local controls = Held(Held(book, "PagedSpellsFrame"), "PagingControls")
	Style("ink", controls, group, { list = { { Held(controls, "PageText"), Watch.BookInk(SPELL_BOOK.page, "quiet") } }, unless = "bookPages" })
	Watch.Page(book, group)
	if not watch.frame then
		watch.frame = Mine(CreateFrame("Frame"))
		watch.step = function()
			if ns.Enabled(KEY) then
				ns.EachPart(KEY, "window details", Watch.Page, watch.target, watch.group)
			end
		end
	end
	HookScript(book, "OnShow", Watch.BookShown)
	HookScript(book, "OnHide", Watch.BookHidden)
	local ok, visible = pcall(book.IsVisible, book)
	if ok and not ns.IsSecret(visible) and visible == true then
		Watch.BookShown()
	end
end

local function SpellsExtras(root, group)
	local talents = Held(root, "TalentsFrame")
	Style("fades", talents, group, { list = Keyed(talents, TALENT_ART), unless = "bookArt" })
	local book = Held(root, "SpellBookFrame")
	if book then
		Watch.Book(book, group)
	end
end

local LEGACY_PAGES = { "RewardTrackPage", "ChallengesPage", "TreePage" }

local function LegacyExtras(root, group)
	local list = {}
	for _, key in ipairs(LEGACY_PAGES) do
		list[#list + 1] = Held(Held(root, key), "Background")
	end
	Style("fades", root, group, { list = list, unless = "bookArt" })
end

local function StackSplitExtras(root, group)
	Style("fades", root, group, { list = Keyed(root, { "SingleItemSplitBackground", "MultiItemSplitBackground" }) })
end

local WINDOWS = {
	{ name = "CharacterFrame", title = "Character", group = "character", special = CharacterExtras,
		strip = { "CharacterFrame.LeftPaneHost", { "CharacterFrame.RightPaneHost", 1 }, "PaperDollFrame.TopBackgroundStripHost", "PaperDollLevelInfo",
			"CharacterStatsPaneScrollBox", "CharacterStatsPanePetScrollBox" } },
	{ name = "LFGParentFrame", title = "Looking For Group", group = "groupfinder", addon = "Blizzard_GroupFinder_VanillaStyle", special = GroupFinderExtras,
		pages = { "LFGListingFrame", "LFGBrowseFrame", "LFGWhoListFrame" },
		strip = { "LFGListingFrame.RolesSection", "LFGListingFrame.Inset", "LFGListingFrame.DividerFrame", "LFGListingFrame.ActivityView", "LFGBrowseFrame.Inset" },
		skip = { "LFGParentFramePortrait" } },
	{ name = "FriendsFrame", title = "Friends", group = "social", special = FriendsExtras },
	{ name = "SocialUIFrame", title = "Social", group = "social" },
	{ name = "ChannelFrame", title = "Channels", group = "social" },
	{ name = "RaidParentFrame", title = "Raid", group = "social" },
	MERCHANT,
	{ name = "MailFrame", title = "Mail", group = "npc", strip = { "SendMailMoneyBg" } },
	{ name = "OpenMailFrame", title = "Open Mail", group = "npc" },
	{ name = "GossipFrame", title = "Gossip", group = "npc" },
	{ name = "QuestFrame", title = "Quest", group = "npc" },
	{ name = "QuestLogPopupDetailFrame", title = "Quest Log", group = "npc", special = QuestLogExtras, parchment = true },
	{ name = "ItemTextFrame", title = "Book", group = "npc" },
	TRADE,
	{ name = "ClassTrainerFrame", title = "Trainer", group = "npc", addon = "Blizzard_TrainerUI" },
	{ name = "ContainerFrameCombinedBags", title = "Bags", group = "bags", special = BagExtras },
	{ name = "BankFrame", title = "Bank", group = "bags", special = BankExtras, strip = { "BankFrame" } },
	{ name = "PlayerSpellsFrame", title = "Spellbook and talents", group = "spells", addon = "Blizzard_PlayerSpells", special = SpellsExtras },
	{ name = "ProfessionsFrame", title = "Professions", group = "spells", addon = "Blizzard_Professions" },
	{ name = "LegacySystemFrame", title = "Legacy", group = "spells", addon = "Blizzard_LegacySystem", special = LegacyExtras },
	{ name = "GameMenuFrame", title = "Game menu", group = "menus", special = DialogExtras },
	{ name = "SettingsPanel", title = "Options", group = "menus", strip = { "SettingsPanel" } },
	{ name = "AddonList", title = "Addons", group = "menus" },
	{ name = "ColorPickerFrame", title = "Colour picker", group = "menus", special = DialogExtras },
	{ name = "AuctionHouseFrame", title = "Auction house", group = "auction", addon = "Blizzard_AuctionHouseUI", special = AuctionExtras,
		strip = { "AuctionHouseFrame.MoneyFrameBorder" } },
	{ name = "CommunitiesFrame", title = "Guild", group = "guild", special = CommunitiesExtras },
	{ name = "GuildRegistrarFrame", title = "Guild registrar", group = "guild" },
	{ name = "PetitionFrame", title = "Petition", group = "guild" },
	{ name = "TabardFrame", title = "Tabard", group = "guild" },
	GUILD_BANK,
	{ name = "InspectFrame", title = "Inspect", group = "inspect", addon = "Blizzard_InspectUI", special = InspectExtras },
	{ name = "DressUpFrame", title = "Dressing room", group = "inspect", special = DressUpExtras },
	{ name = "MacroFrame", title = "Macros", group = "macros", addon = "Blizzard_MacroUI", special = MacroExtras },
	{ name = "MacroPopupFrame", title = "Macro icons", group = "macros", addon = "Blizzard_MacroUI" },
	{ name = "HelpFrame", title = "Help", group = "macros" },
	{ name = "WorldMapFrame", title = "Map & Quest Log", group = "maps", bare = true, skip = { "WorldMapFrame.ScrollContainer" } },
	{ name = "FlightMapFrame", title = "Flight map", group = "maps", addon = "Blizzard_FlightMap", bare = true, skip = { "FlightMapFrame.ScrollContainer" } },
	{ name = "TaxiFrame", title = "Flight paths", group = "maps" },
	{ name = "CollectionsJournal", title = "Collections", group = "more", addon = "Blizzard_Collections" },
	{ name = "PetStableFrame", title = "Stable", group = "more", strip = { "PetStableFrame", "PetStableFrame.TopDividerFrame", "PetStableFrame.BottomDividerFrame" } },
	{ name = "ItemSocketingFrame", title = "Sockets", group = "more", addon = "Blizzard_ItemSocketingUI" },
	{ name = "ClickBindingFrame", title = "Click casting", group = "more", addon = "Blizzard_ClickBindingUI" },
	{ name = "TimeManagerFrame", title = "Clock", group = "more", addon = "Blizzard_TimeManager" },
	{ name = "CooldownViewerSettings", title = "Cooldown manager", group = "more" },
	{ name = "AutoCompleteBox", title = "Name completion", group = "nameList", solid = true },
	{ name = "BNToastFrame", title = "Battle.net toast", group = "toasts", solid = true, special = ToastExtras },
	{ name = "TimeAlertFrame", title = "Time alert", group = "toasts", solid = true },
	{ name = "StackSplitFrame", title = "Stack splitting", group = "bags", solid = true, special = StackSplitExtras },
	{ name = "EquipmentFlyoutFrame", title = "Equipment flyout", group = "character", bare = true,
		strip = { "EquipmentFlyoutFrame.buttonFrame", "EquipmentFlyoutFrame.NavigationFrame" } },
	{ name = "ReadyCheckListenerFrame", title = "Ready check", group = "groupfinder" },
	{ name = "RolePollPopup", title = "Role check", group = "groupfinder" },
	{ name = "LFGInvitePopup", title = "Group invite", group = "groupfinder" },
	{ name = "AchievementFrame", title = "Achievements", group = "more", addon = "Blizzard_AchievementUI", solid = true },
	{ name = "CalendarFrame", title = "Calendar", group = "more", addon = "Blizzard_Calendar", solid = true, strip = { "CalendarFrame" } },
	{ name = "ChatConfigFrame", title = "Chat settings", group = "menus", special = DialogExtras },
	{ name = "PVPMatchScoreboard", title = "Scoreboard", group = "more", solid = true, strip = { "PVPMatchScoreboard.Content", "PVPMatchScoreboard.Content.ScrollCategories" } },
	{ name = "PVPMatchResults", title = "Match results", group = "more", solid = true, strip = { "PVPMatchResults.content", "PVPMatchResults.content.scrollCategories" } },
	{ name = "CompactRaidFrameManager", title = "Raid manager", group = "social", solid = true, strip = { "CompactRaidFrameManager" } },
}
for index = 1, 7 do
	WINDOWS[#WINDOWS + 1] = { name = "ContainerFrame" .. index, title = "Bags", group = "bags", special = BagExtras }
end
local POPUPS = 4
for index = 1, POPUPS do
	WINDOWS[#WINDOWS + 1] = { name = "StaticPopup" .. index, title = "Pop-up", group = "menus", special = PopupExtras }
end

local BY_NAME = {}
for _, def in ipairs(WINDOWS) do
	BY_NAME[def.name] = def
end

local function PathSet(paths)
	local set = {}
	for _, text in ipairs(paths or {}) do
		local frame = Path(text)
		if frame then
			set[frame] = true
		end
	end
	return set
end

local function SweepWindow(def)
	local root = Path(def.name)
	if not root or ns.Forbidden(root) then
		return
	end
	roots[root] = def
	local group = def.group
	if def.bare or def.solid then
		Style("window", root, group, def.bare or "solid")
	else
		Style("window", root, group, def.parchment and "parchment" or nil)
	end
	for _, text in ipairs(def.pages or {}) do
		local page = Path(text)
		if page then
			Style("window", page, group, true)
			Style("art", page, group)
		end
	end
	for _, entry in ipairs(def.strip or {}) do
		local text, depth = entry, 0
		if type(entry) == "table" then
			text, depth = entry[1], entry[2]
		end
		local frame = Path(text)
		if frame then
			Style("art", frame, group, { depth = depth })
		end
	end
	Walk(root, group, { count = 0, title = def.title, pages = PathSet(def.pages), skip = PathSet(def.skip) }, 1)
	if def.special then
		ns.EachPart(KEY, "window details", def.special, root, group)
	end
	if ns.WindowArtSweep then
		ns.EachPart(KEY, "window art", ns.WindowArtSweep, root, def)
	end
end

local function SweepAll()
	for _, def in ipairs(WINDOWS) do
		ns.Each(KEY, SweepWindow, def)
	end
end

local opened = setmetatable({}, { __mode = "k" })

local function OnShowUIPanel(frame)
	if frame == nil or ns.IsSecret(frame) or type(frame) ~= "table" then
		return
	end
	local def = roots[frame]
	if not def and not ns.Forbidden(frame) then
		def = BY_NAME[NameOf(frame)]
	end
	if not def or not ns.Enabled(KEY) then
		return
	end
	if opened[frame] then
		ns.EachPart(KEY, "window details", StyleNew, frame, def.group, PathSet(def.skip))
		return
	end
	opened[frame] = Shown(frame) or nil
	ns.Each(KEY, SweepWindow, def)
	if C_Timer and C_Timer.After then
		C_Timer.After(0, function()
			if ns.Enabled(KEY) then
				ns.Each(KEY, SweepWindow, def)
			end
		end)
	end
end

local function OnHideUIPanel(frame)
	if frame ~= nil and not ns.IsSecret(frame) and type(frame) == "table" then
		opened[frame] = nil
	end
end

local function OnPopup()
	if ns.Enabled(KEY) then
		for index = 1, POPUPS do
			local popup = _G["StaticPopup" .. index]
			local def = Usable(popup) and roots[popup]
			if def and Shown(popup) then
				ns.Each(KEY, SweepWindow, def)
			end
		end
	end
end

local function OnItemBorder(button, asset)
	local own = SlotOf(button)
	if own and own.quality ~= nil and not ns.IsSecret(asset) and asset == nil then
		own.quality = nil
		Again(button, "slot")
	end
end

local function OnItemBorderColour(button, r, g, b)
	local own = SlotOf(button)
	if not own then
		return
	end
	local quality = own.quality
	if ns.IsSecret(r) or ns.IsSecret(g) or ns.IsSecret(b) or type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
		if quality == nil then
			return
		end
		own.quality = nil
	elseif quality == nil then
		own.quality = { r, g, b }
	elseif quality[1] == r and quality[2] == g and quality[3] == b then
		return
	else
		quality[1], quality[2], quality[3] = r, g, b
	end
	Again(button, "slot")
end

local function OnItemTexture(button, texture)
	local own = SlotOf(button)
	if own and not own.still and IsOn("slot", own.group) and Opt("crop") > 0 then
		Crop(own.icon, Opt("crop") / 100)
	end
	if own and not ns.IsSecret(texture) then
		local blank = Field(button, "backgroundTextureName")
		local empty = texture == nil or (blank ~= nil and texture == blank)
		if own.empty ~= empty then
			own.empty = empty
			if ns.ThemeDark() then
				Again(button, "slot")
			end
		end
	end
end

local function OnItemNormalColour(button, r, g, b)
	local own = SlotOf(button)
	if own and not ns.IsSecret(r) and not ns.IsSecret(g) and not ns.IsSecret(b) then
		own.worn = IsRed(r, g, b)
		Again(button, "slot")
	end
end

local function OnCellColour(cell)
	if cell ~= nil and not ns.IsSecret(cell) and type(cell) == "table" then
		Again(cell, "art")
	end
end

local function OnCategories(view)
	if ns.Enabled(KEY) then
		ns.EachPart(KEY, "window details", StyleCategories, view)
	end
end

local function OnFlyout()
	local def = BY_NAME.EquipmentFlyoutFrame
	local panel = Held(_G.EquipmentFlyoutFrame, "buttonFrame")
	if def and panel and ns.Enabled(KEY) then
		ns.EachPart(KEY, "window details", Again, panel, "art")
		ns.EachPart(KEY, "window details", StyleNew, panel, def.group)
	end
end

local function HookGlobal(name, fn)
	if hookedGlobals[name] or type(_G[name]) ~= "function" then
		return
	end
	if ns.FollowGlobal(name, fn) then
		hookedGlobals[name] = true
	end
end

local function StyleMenu(menu)
	Style("menu", menu, "popupMenus")
end

local function OnMenuShown(_, menu)
	if ns.Enabled(KEY) and Usable(menu) then
		ns.EachPart(KEY, "menus", StyleMenu, menu)
	end
end

local menuOwner = {}
local menusWatched = false

local function WatchMenus()
	if menusWatched or type(EventRegistry) ~= "table" or ns.IsSecret(EventRegistry) or type(EventRegistry.RegisterCallback) ~= "function" then
		return
	end
	menusWatched = pcall(EventRegistry.RegisterCallback, EventRegistry, MENU_EVENT, OnMenuShown, menuOwner)
end

local function OnPushedOut(_, frame)
	OnHideUIPanel(frame)
end

local pushedOwner = {}
local pushedWatched = false

local function WatchPushedOut()
	if pushedWatched or type(EventRegistry) ~= "table" or ns.IsSecret(EventRegistry) or type(EventRegistry.RegisterCallback) ~= "function" then
		return
	end
	pushedWatched = pcall(EventRegistry.RegisterCallback, EventRegistry, PUSHED_OUT_EVENT, OnPushedOut, pushedOwner)
end

Watch.bankOwner = {}

function Watch.Bank()
	if Watch.bankWatched or type(EventRegistry) ~= "table" or ns.IsSecret(EventRegistry) or type(EventRegistry.RegisterCallback) ~= "function" then
		return
	end
	Watch.bankWatched = pcall(EventRegistry.RegisterCallback, EventRegistry, "BankPanelMixin.PageInfoChanged", Watch.BanksChanged, Watch.bankOwner)
end

local function InstallHooks()
	WatchMenus()
	WatchPushedOut()
	Watch.Bank()
	if ns.WindowArtHooks then
		ns.WindowArtHooks()
	end
	HookGlobal("ShowUIPanel", OnShowUIPanel)
	HookGlobal("HideUIPanel", OnHideUIPanel)
	HookGlobal("StaticPopup_Show", OnPopup)
	HookGlobal("SetItemButtonBorder", OnItemBorder)
	HookGlobal("SetItemButtonBorderVertexColor", OnItemBorderColour)
	HookGlobal("SetItemButtonTexture", OnItemTexture)
	HookGlobal("SetItemButtonNormalTextureVertexColor", OnItemNormalColour)
	HookGlobal("SetItemButtonSlotVertexColor", OnCellColour)
	HookGlobal("SetItemButtonNameFrameVertexColor", OnCellColour)
	HookGlobal(CATEGORY_UPDATE, OnCategories)
	HookGlobal(FLYOUT_UPDATE, OnFlyout)
	HookGlobal("ContainerFrame_GenerateFrame", Watch.BagGenerated)
	HookGlobal("ContainerFrame_UpdateAll", Watch.BagsUpdated)
	HookGlobal("PaperDollFrame_UpdateSidebarTabs", Watch.RefreshSideTabs)
	HookGlobal("CollectionsJournal_SetTab_Internal", Watch.RefreshSideTabs)
	HookGlobal("ToggleCharacter", Watch.RefreshSideTabs)
	HookGlobal("SetPaperDollBackground", Watch.RaceBackground)
	HookGlobal("PanelTemplates_SelectTab", Watch.TabChosen)
	HookGlobal("PanelTemplates_DeselectTab", Watch.TabChosen)
end

do
	local CVAR = "questTextContrast"
	local DARK = "4"
	local queued, result = false, nil

	local function Calls()
		local cvar = _G.C_CVar
		if type(cvar) == "table" and not ns.IsSecret(cvar) then
			return cvar
		end
		return nil
	end

	local function Text()
		local cvar = Calls()
		if not cvar or type(cvar.GetCVar) ~= "function" then
			return nil
		end
		local ok, value = pcall(cvar.GetCVar, CVAR)
		if ok and not ns.IsSecret(value) and type(value) == "string" then
			return value
		end
		return nil
	end

	local function Write(text)
		local cvar = Calls()
		if not cvar or type(cvar.SetCVar) ~= "function" then
			return false
		end
		pcall(cvar.SetCVar, CVAR, text)
		return Text() == text
	end

	local function Wanted()
		return ns.Enabled(KEY) and Opt("npc") == true and Opt("questPages") == true and not (ns.GivenBack ~= nil and ns.GivenBack())
	end

	local function Apply()
		queued = false
		local now, db = Text(), ns.Account()
		if now == nil or type(db) ~= "table" then
			return
		end
		if Wanted() then
			if now == DARK then
				result = "ok"
				return
			end
			if db.questContrastGame == nil then
				db.questContrastGame = now
			end
			if Write(DARK) then
				result = "ok"
				return
			end
			db.questContrastGame = nil
			result = "refused"
			return
		end
		result = nil
		local game = db.questContrastGame
		if type(game) ~= "string" then
			return
		end
		db.questContrastGame = nil
		if now == DARK and game ~= DARK then
			Write(game)
		end
	end

	if ns.GiveBackPart then
		ns.GiveBackPart(30, "quest page contrast", function()
			local db = ns.Account()
			return type(db) == "table" and type(db.questContrastGame) == "string"
		end, function()
			local db = ns.Account()
			local game = type(db) == "table" and db.questContrastGame
			Apply()
			return type(game) == "string" and ((game == DARK or Text() ~= DARK) and "back" or "kept") or nil
		end)
	end

	function ns.QuestPagesSync()
		if queued then
			return
		end
		queued = true
		ns.OutOfCombat(Apply)
	end

	function Watch.QuestPagesStatus()
		if not Wanted() or Text() == nil then
			return {}
		end
		if queued then
			return { "Quest pages: dark. Waiting for combat to end." }
		elseif result == "refused" then
			return { "Quest pages: the game kept its own Quest Text Contrast, so they keep their parchment." }
		end
		return { "Quest pages: dark, the game's Quest Text Contrast at Dark." }
	end
end

local SWITCHES = { "enabled", "character", "groupfinder", "social", "npc", "bags", "spells", "menus", "buttons", "tabs", "sideTabs", "scroll", "checks", "inputs", "bars", "slots" }
for _, key in ipairs({ "auction", "guild", "inspect", "macros", "maps", "more", "nameList", "toasts", "rows" }) do
	SWITCHES[#SWITCHES + 1] = key
end
local seen = {}

local function SwitchedOn()
	local went = false
	for _, key in ipairs(SWITCHES) do
		local on = Opt(key) == true
		if on and not seen[key] then
			went = true
		end
		seen[key] = on
	end
	return went
end

local function Refresh()
	InstallHooks()
	ns.Items.Apply()
	local switched = SwitchedOn()
	local all = {}
	for frame, entries in pairs(styled) do
		if entries.sideTab and not entries.sideTab.sidebar and not entries.sideTab.broken then
			Watch.ReadSideTab(frame, entries.sideTab)
		end
		for kind, own in pairs(entries) do
			all[#all + 1] = { kind, frame, own }
		end
	end
	for _, item in ipairs(all) do
		if not item[3].broken then
			Style(item[1], item[2], item[3].group)
		end
	end
	ns.BagSort.Apply()
	ns.BagKey.Apply()
	ns.CharacterDurability.Apply()
	ns.CharacterThorns.Apply()
	ns.QuestPagesSync()
	if ns.WindowArtRefresh then
		ns.WindowArtRefresh()
	end
	if ns.SocialTintSync then
		ns.SocialTintSync()
	end
	if ns.CharacterLookSweep then
		ns.CharacterLookSweep()
	end
	ns.GuideSkinRefresh()
	ns.PolestarSkinRefresh()
	if ns.Enabled(KEY) and switched then
		SweepAll()
	end
end

local function Resized()
	for frame, entries in pairs(styled) do
		local own = entries.divider
		if own and not own.broken then
			Style("divider", frame, own.group)
		end
	end
end

local LOAD_ON_DEMAND = {}
for _, def in ipairs(WINDOWS) do
	if def.addon then
		LOAD_ON_DEMAND[def.addon] = true
	end
end

local function IsLoaded(addon)
	if type(C_AddOns) ~= "table" or type(C_AddOns.IsAddOnLoaded) ~= "function" then
		return false
	end
	local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, addon)
	return ok and not ns.IsSecret(loaded) and loaded == true
end

local function WindowState(def)
	if ns.IsStopped(KEY) or ns.PartStopped(KEY, KINDS.window.label) then
		return "stopped"
	end
	if not IsOn("window", def.group) then
		return "off"
	end
	local root = _G[def.name]
	if not Usable(root) then
		return def.addon and not IsLoaded(def.addon) and "loads later" or "not found"
	end
	if ns.Forbidden(root) then
		return "forbidden"
	end
	local own = styled[root] and styled[root].window
	if own and not own.broken then
		return "styled"
	end
	return "not open yet"
end

local function PrintWindows(rest)
	if rest == "art" and ns.WindowArtProbe then
		return ns.WindowArtProbe()
	end
	for _, def in ipairs(WINDOWS) do
		print(("%s: %s"):format(def.name, WindowState(def)))
	end
end

ns.WindowKit = { Kind = Kind, Style = Style, Again = Again, IsOn = IsOn, Part = Part, Held = Held, Field = Field, Usable = Usable, NameOf = NameOf,
	ParentOf = ParentOf, Shown = Shown, Children = Children, Fade = Fade, Ink = Ink, RegionAt = RegionAt, Outlined = Outlined, Tint = Tint, Box = Box,
	Show = Show, Reveal = Reveal, Glyph = Glyph, Retint = Retint, Crop = Crop, Uncrop = Uncrop, Unmask = Unmask, HookScript = HookScript, Soon = Soon,
	State = State, Classify = Classify, Watch = Watch, styled = styled, faded = faded, roots = roots, KINDS = KINDS, IsTexture = IsTexture,
	Protected = Protected, Dry = function() return dry end, Mine = Mine, Strip = Strip, SizeOf = SizeOf, Path = Path, Opt = Opt, BY_NAME = BY_NAME }

ns.Register(KEY, {
	label = "Windows",
	Start = Refresh,
	Refresh = Refresh,
	Resized = Resized,
	Status = function()
		return ns.BagKey.Status()
	end,
	filters = {
		ADDON_LOADED = function(name)
			return not ns.IsSecret(name) and LOAD_ON_DEMAND[name] == true
		end,
	},
	events = {
		ADDON_LOADED = function(name)
			InstallHooks()
			for _, def in ipairs(WINDOWS) do
				if def.addon == name then
					ns.Each(KEY, SweepWindow, def)
				end
			end
		end,
		PLAYER_LOGOUT = ns.BagSort.Logout,
		UNIT_PORTRAIT_UPDATE = function(unit)
			if unit == "player" then
				Watch.PortraitChanged()
			end
		end,
		PORTRAITS_UPDATED = Watch.PortraitChanged,
		PLAYER_TALENT_UPDATE = Watch.PortraitChanged,
		ACTIVE_TALENT_GROUP_CHANGED = Watch.PortraitChanged,
		BANK_TABS_CHANGED = Watch.BanksChanged,
		BAG_UPDATE_DELAYED = Watch.BagsUpdated,
		BAG_NEW_ITEMS_UPDATED = Watch.BagsUpdated,
		UNIT_NAME_UPDATE = function(unit)
			if unit == "player" then
				ns.Items.Retitle()
			end
		end,
		PLAYER_PVP_RANK_CHANGED = function()
			ns.Items.Retitle()
		end,
	},
	slash = { windows = PrintWindows, sort = ns.BagSort.Command },
	help = { "/flatui windows - each window and whether it is styled", ns.BagSort.help[1], ns.BagSort.help[2] },
})

ns.AddStatus(KEY, Watch.QuestPagesStatus)
