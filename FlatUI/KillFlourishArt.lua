local ADDON_NAME, ns = ...

local A = { pieces = {}, list = {}, sets = {}, CHOREO = {}, angle = 0, token = 0, restUntil = 0 }
ns.KillFlourishArt = A

local MEDIA = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\"
local K = {
	GLOW = MEDIA .. "Glow.tga", STAR = MEDIA .. "Star.tga", RING = MEDIA .. "Ring.tga", SHADOW = MEDIA .. "Shadow.tga", SOFT = MEDIA .. "Soft.tga",
	BURST = MEDIA .. "LightningBurst.tga", SPENT = MEDIA .. "LightningSpent.tga", WISP = MEDIA .. "SoulWisp.tga",
	SLASH = MEDIA .. "Slash.tga", SHARD = MEDIA .. "Shard.tga", BOLT = MEDIA .. "Bolt.tga", ARROW = MEDIA .. "Arrow.tga",
	RINGFINE = MEDIA .. "RingFine.tga", ARCS = MEDIA .. "LightningArcs.tga", WHITE = "Interface\\Buttons\\WHITE8X8",
	SKULL = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8", FONT = "NumberFontNormalLarge",
	LAUNCH = 0.42, LAND = 1.12, END = 1.40, BIND_END = 1.55, LATE = 1.20, REST = 0.25, MIN = 0.01, SPARE = 0.05,
	SMALL_SHIFT = 0.06, SMALL_PACE = 0.75, CRACKLE_SMALL = 0.7, FLAT_GLOW = 0.8, FLAT_PLAIN = 0.6,
	ANGLES = { -24, 9, -8, 22 }, TILTS = { -10, 6, -4, 10 }, STRATA = "MEDIUM", LEVEL = 40, PLUS = "+1", PLUS_SIZE = 15, PLUS_GAP = 2, PLUS_RISE = 6,
	TIP_WHITE = 0.45, GLOW_WHITE = 0.30, SPARK_WHITE = 0.85, BASE = 0.70, EDGE_KEEP = 0.4, EDGE_GREY = 0.372, DEEP = 0.75, LEG = 0.3 / 0.7,
	STILL = 0.6, CALM = 0.5, SHADE = "07060A", PALE = 0.9,
}
A.K = K

local function Step(kind, from, to, t0, t1, phase, smooth, extra)
	local step = { kind = kind, from = from, to = to, t0 = t0, t1 = t1, phase = phase, smooth = smooth }
	for key, value in pairs(extra or {}) do
		step[key] = value
	end
	return step
end
A.Step = Step

function A.Hush(fadeFrom, fadeTo)
	return { id = "hush", file = K.SHADOW, layer = "BACKGROUND", sub = 0, blend = "BLEND", role = "shadow", width = 2.4, height = 1.6, unit = "p", at = "face",
		only = "target", dark = true, still = { 0.55 }, groups = { { set = "start", steps = {
			Step("alpha", 0, 0.55, 0, 0.12, 1, "OUT"), Step("alpha", 0.55, 0, fadeFrom, fadeTo, 2, "IN") } } } }
end

local function Echo(id, size, alpha, delay, only)
	return { id = id, file = K.GLOW, layer = "ARTWORK", sub = 3, blend = "ADD", role = "deep", size = size, unit = "p", at = "face", glow = true, only = only,
		groups = { { set = "launch", steps = {
			Step("alpha", 0, alpha, K.LAUNCH + delay, K.LAUNCH + 0.06 + delay, 1),
			Step("fly", 0, 0, K.LAUNCH + delay, K.LAND + delay, 1, "IN_OUT"),
			Step("alpha", alpha, 0, K.LAND + delay, K.LAND + 0.06 + delay, 2),
		} } } }
end

local function Spark(id, side)
	return { id = id, file = K.STAR, layer = "OVERLAY", sub = 2, blend = "ADD", role = "spark", size = 0.3, unit = "p", at = "feed",
		groups = { { set = "feed", steps = {
			Step("move", side * 0.15, 0.4, K.LAND, K.END, 1, "OUT", { unit = "p" }),
			Step("alpha", 1, 0, K.LAND, K.END, 1),
			Step("turn", 45, 45, K.LAND, K.END, 1),
		} } } }
end

local PIECES = {
	A.Hush(0.70, 1.00),
	{ id = "sever", file = K.SOFT, layer = "BORDER", sub = 0, blend = "ADD", role = "sever", height = 0.12, unit = "bar", at = "bar", only = "target",
		plain = true, groups = { { set = "start", steps = {
			Step("alpha", 0, 0.9, 0, 0.04, 1), Step("scalex", 1, 0.05, 0.04, 0.30, 1, "IN", { origin = "SIDE" }), Step("alpha", 0.9, 0, 0.30, 0.36, 2) } } } },
	{ id = "bloom", file = K.GLOW, layer = "ARTWORK", sub = 0, blend = "ADD", role = "main", size = 1.6, unit = "p", at = "face", glow = true, still = { 0.6 },
		groups = { { set = "start", steps = {
			Step("alpha", 0, 0.85, 0.08, 0.18, 1, "OUT"), Step("scale", 0.6, 1.15, 0.08, 0.38, 1, "OUT"), Step("alpha", 0.85, 0, 0.40, 0.75, 2) } } } },
	{ id = "rend", file = K.RING, layer = "ARTWORK", sub = 1, blend = "ADD", role = "rend", size = 1.0, unit = "p", at = "face", glow = true, plain = true,
		groups = { { set = "start", steps = { Step("scale", 0.5, 1.8, 0.12, 0.62, 1, "OUT"), Step("alpha", 0.9, 0, 0.12, 0.62, 1, "IN") } } } },
	{ id = "rend2", file = K.RING, layer = "ARTWORK", sub = 1, blend = "ADD", role = "crimson", size = 1.0, unit = "p", at = "face", glow = true, plain = true,
		only = "target", elite = true, groups = { { set = "start", steps = {
			Step("scale", 0.5, 2.0, 0.22, 0.72, 1, "OUT"), Step("alpha", 0.9, 0, 0.22, 0.72, 1, "IN") } } } },
	{ id = "crackle", file = K.BURST, layer = "ARTWORK", sub = 2, blend = "ADD", role = "tip", size = 1.3, unit = "p", at = "face", dark = true, crackle = true, spin = true,
		groups = { { set = "start", steps = {
			Step("alpha", 0, 1, 0.14, 0.18, 1), Step("scale", 0.9, 1.1, 0.14, 0.18, 1), Step("alpha", 1, 0.2, 0.18, 0.23, 2, nil, { calm = { 1, 0.9 } }),
			Step("alpha", 0.2, 0.8, 0.23, 0.27, 3, nil, { calm = { 0.9, 0.8 } }), Step("alpha", 0.8, 0, 0.27, 0.37, 4, nil, { calm = { 0.8, 0 } }) } } } },
	Echo("echo3", 0.30, 0.18, 0.15, "target"),
	Echo("echo2", 0.42, 0.35, 0.10, "target"),
	Echo("echo1", 0.55, 0.55, 0.05),
	{ id = "wglow", file = K.GLOW, layer = "OVERLAY", sub = 0, blend = "ADD", role = "tip", size = 0.9, unit = "p", at = "face", glow = true,
		groups = {
			{ set = "start", launch = true, steps = { Step("alpha", 0, 1, 0.30, K.LAUNCH, 1), Step("scale", 0.4, 1, 0.30, K.LAUNCH, 1, "OUT") } },
			{ set = "launch", steps = {
				Step("alpha", 1, 1, K.LAUNCH, 0.80, 1, nil, { shardFrom = 1, shardTo = 0 }),
				Step("fly", 0, 0, K.LAUNCH, K.LAND, 1, "IN_OUT"),
				Step("alpha", 1, 0, K.LAND, K.LAND + 0.06, 2, nil, { shardFrom = 0, shardTo = 0 }) } },
		} },
	{ id = "wred", file = K.GLOW, layer = "OVERLAY", sub = 0, blend = "ADD", role = "crimson", size = 0.9, unit = "p", at = "face", glow = true, shard = true,
		groups = { { set = "launch", steps = {
			Step("alpha", 0, 1, K.LAUNCH, 0.80, 1),
			Step("fly", 0, 0, K.LAUNCH, K.LAND, 1, "IN_OUT"),
			Step("alpha", 1, 0, K.LAND, K.LAND + 0.06, 2) } } } },
	{ id = "wisp", file = K.WISP, layer = "OVERLAY", sub = 1, blend = "ADD", role = "spark", size = 0.7, unit = "p", at = "face", still = { 1 },
		groups = {
			{ set = "start", steps = { Step("alpha", 0, 1, 0.30, K.LAUNCH, 1), Step("scale", 0.4, 1, 0.30, K.LAUNCH, 1, "OUT") } },
			{ set = "start", steps = { Step("turn", -200, -200, 0.30, K.LAND, 1, "NONE") } },
			{ set = "launch", steps = {
				Step("alpha", 1, 1, K.LAUNCH, K.LAND, 1),
				Step("fly", 0, 0, K.LAUNCH, K.LAND, 1, "IN_OUT"),
				Step("alpha", 1, 0, K.LAND, K.LAND + 0.06, 2) } },
		} },
	{ id = "mark", file = K.SKULL, layer = "OVERLAY", sub = 3, blend = "BLEND", role = "skull", size = 0.55, unit = "p", at = "face", only = "target", dark = true,
		still = { 0.6 }, groups = { { set = "start", steps = {
			Step("scale", 1.35, 1, 0.10, 0.28, 1, "OUT"), Step("alpha", 0, 0.6, 0.10, 0.22, 1), Step("alpha", 0.6, 0, 0.70, 1.00, 2) } } } },
	{ id = "feedGlow", file = K.GLOW, layer = "ARTWORK", sub = 0, blend = "ADD", role = "main", size = 1.4, unit = "p", at = "feed", glow = true,
		groups = {
			{ set = "feed", steps = { Step("alpha", 0, 0.8, K.LAND, 1.20, 1), Step("alpha", 0.8, 0, 1.20, K.END, 2) } },
			{ set = "feed", steps = { Step("scale", 0.7, 1.2, K.LAND, K.END, 1) } },
		} },
	{ id = "feedSpent", file = K.SPENT, layer = "ARTWORK", sub = 1, blend = "ADD", role = "deep", size = 1.2, unit = "p", at = "feed",
		groups = { { set = "feed", steps = { Step("alpha", 0.7, 0, K.LAND, K.END, 1), Step("scale", 1, 1.3, K.LAND, K.END, 1) } } } },
	Spark("spark1", -1),
	Spark("spark2", 1),
	{ id = "bindRing", file = K.RING, layer = "ARTWORK", sub = 1, blend = "ADD", role = "bind", size = 1.0, unit = "p2", at = "bind", glow = true, still = { 0.6 },
		groups = { { set = "bind", steps = { Step("scale", 0.5, 1.4, K.LAND, 1.42, 1, "OUT"), Step("alpha", 0.9, 0, K.LAND, 1.42, 1) } } } },
	{ id = "bindGlow", file = K.GLOW, layer = "ARTWORK", sub = 0, blend = "ADD", role = "tip", size = 1.2, unit = "p2", at = "bind", glow = true, still = { 0.8 },
		groups = { { set = "bind", steps = { Step("alpha", 0, 0.8, K.LAND, 1.20, 1), Step("alpha", 0.8, 0, 1.20, 1.52, 2) } } } },
	{ id = "bindStar", file = K.STAR, layer = "OVERLAY", sub = 2, blend = "ADD", role = "spark", size = 0.6, unit = "p2", at = "bind", still = { 0.8 },
		groups = { { set = "bind", steps = { Step("turn", 45, 45, K.LAND, 1.48, 1), Step("alpha", 1, 0, K.LAND, 1.48, 1) } } } },
	{ id = "plus", text = true, role = "spark", at = "plus", still = { 1 },
		groups = {
			{ set = "bind", steps = { Step("alpha", 0, 1, K.LAND, 1.20, 1), Step("alpha", 1, 0, 1.35, K.BIND_END, 2) } },
			{ set = "bind", steps = { Step("move", 0, K.PLUS_RISE, K.LAND, K.BIND_END, 1, "OUT") } },
		} },
}

A.CHOREO.WARLOCK = { name = "soul harvest", hit = 0.12, ends = K.END, pieces = PIECES }

local function Now()
	local ok, now = pcall(GetTime)
	return ok and ns.Finite(now) and now or 0
end

local function Rgb(hex)
	return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

local function Amount()
	local motion = ns.Motion
	local calm = type(motion) == "table" and type(motion.CALM) == "table" and motion.CALM.amount or nil
	return ns.Finite(calm) and calm or K.CALM
end

local function Fly(group, step)
	if A.path then
		local path = group:CreateAnimation("Path")
		pcall(path.SetCurveType, path, "SMOOTH")
		local points = {}
		for index = 1, 4 do
			local point = path:CreateControlPoint()
			pcall(point.SetOrder, point, index)
			points[index] = point
		end
		return { { anim = path, step = step, points = points } }
	end
	local mid = step.t0 + (step.t1 - step.t0) * K.LEG
	local first, second = group:CreateAnimation("Translation"), group:CreateAnimation("Translation")
	return { { anim = first, step = Step("leg1", 0, 0, step.t0, mid, step.phase, "IN") }, { anim = second, step = Step("leg2", 0, 0, mid, step.t1, step.phase, "OUT") } }
end

local function Curve(group, step)
	if A.path then
		local path = group:CreateAnimation("Path")
		pcall(path.SetCurveType, path, "SMOOTH")
		local points = {}
		for index = 1, #step.points do
			local point = path:CreateControlPoint()
			pcall(point.SetOrder, point, index)
			points[index] = point
		end
		return { { anim = path, step = step, points = points } }
	end
	return { { anim = group:CreateAnimation("Translation"), step = step } }
end

local function PathWorks(frame)
	local ok, works = pcall(function()
		local probe = frame:CreateAnimationGroup()
		local path = probe:CreateAnimation("Path")
		local point = path:CreateControlPoint()
		return type(point) == "table" and type(point.SetOffset) == "function" and type(path.SetCurveType) == "function"
	end)
	return ok and works == true
end

local function Animation(group, step)
	local kind = step.kind
	if kind == "fly" then
		return Fly(group, step)
	elseif kind == "curve" then
		return Curve(group, step)
	end
	local anim
	if kind == "alpha" then
		anim = group:CreateAnimation("Alpha")
	elseif kind == "scale" or kind == "scalex" or kind == "scaley" then
		anim = group:CreateAnimation("Scale")
	elseif kind == "turn" then
		anim = group:CreateAnimation("Rotation")
	else
		anim = group:CreateAnimation("Translation")
	end
	return { { anim = anim, step = step } }
end

local function Group(region, def)
	local group = region:CreateAnimationGroup()
	local entries, phases, seen = {}, {}, {}
	for _, step in ipairs(def.steps) do
		for _, entry in ipairs(Animation(group, step)) do
			entries[#entries + 1] = entry
			if not seen[entry.step.phase] then
				seen[entry.step.phase] = true
				phases[#phases + 1] = entry.step.phase
			end
		end
	end
	table.sort(phases)
	local orders = {}
	for index, phase in ipairs(phases) do
		orders[phase] = index
	end
	for _, entry in ipairs(entries) do
		entry.order = orders[entry.step.phase]
		entry.anim:SetOrder(entry.order)
		if entry.step.smooth then
			pcall(entry.anim.SetSmoothing, entry.anim, entry.step.smooth)
		end
	end
	return { group = group, set = def.set, launch = def.launch, entries = entries, orders = #phases }
end

local function Arrive(def)
	local x, y = 0, 0
	for _, groupDef in ipairs(def.groups) do
		for _, step in ipairs(groupDef.steps) do
			if step.kind == "move" and step.arrive then
				x, y = x + step.from, y + step.to
			end
		end
	end
	return { x, y }
end

local function Piece(frame, def)
	local region
	if def.text then
		region = ns.OwnText(frame, "OVERLAY", K.FONT)
		if not region then
			return nil
		end
		region:SetText(K.PLUS)
	else
		region = frame:CreateTexture(nil, def.layer, nil, def.sub)
		ns.Own[region] = true
		local ok, set = pcall(region.SetTexture, region, def.file)
		if not ok or set == false then
			region:SetTexture(K.STAR)
		end
		region:SetBlendMode(def.blend)
	end
	region:SetAlpha(0)
	local piece = { def = def, region = region, groups = {}, arrive = Arrive(def) }
	for _, groupDef in ipairs(def.groups) do
		local made = Group(region, groupDef)
		if made.launch then
			made.group:SetScript("OnFinished", function()
				local ok, err = pcall(A.Launch)
				if not ok then
					geterrorhandler()(err)
				end
			end)
		end
		piece.groups[#piece.groups + 1] = made
	end
	return piece
end

local function Frame()
	if A.F then
		return A.F
	end
	local frame = CreateFrame("Frame", nil, UIParent)
	ns.Own[frame] = true
	frame:SetAllPoints(UIParent)
	frame:SetFrameStrata(K.STRATA)
	frame:SetFrameLevel(K.LEVEL)
	frame:EnableMouse(false)
	frame:Hide()
	A.path = PathWorks(frame)
	A.F = frame
	return frame
end

function A.Has(token)
	return type(token) == "string" and A.CHOREO[token] ~= nil
end

function A.Name(token)
	local choreo = A.Has(token) and A.CHOREO[token] or nil
	return choreo and choreo.name or nil
end

function A.Hit(ctx)
	if type(ctx) ~= "table" or ctx.still then
		return 0
	end
	local choreo = A.Has(ctx.token) and A.CHOREO[ctx.token] or nil
	return choreo and choreo.hit or 0
end

function A.Built(token)
	return A.F ~= nil and type(token) == "string" and A.sets[token] ~= nil
end

function A.Build(token)
	if not A.Has(token) then
		return false
	end
	if A.Built(token) then
		return true
	end
	if InCombatLockdown() then
		return false
	end
	local frame = Frame()
	local set = { list = {}, pieces = {} }
	for _, def in ipairs(A.CHOREO[token].pieces) do
		local piece = Piece(frame, def)
		if piece then
			set.pieces[def.id] = piece
			set.list[#set.list + 1] = piece
		end
	end
	A.sets[token] = set
	return true
end

local function Use(token)
	local set = A.sets[token]
	if set then
		A.list, A.pieces = set.list, set.pieces
	end
	return set
end

function A.Map(small)
	if not small then
		return function(t)
			return t
		end
	end
	return function(t)
		return math.max(0, t - K.SMALL_SHIFT) * K.SMALL_PACE
	end
end

local function Whiter(colour, by)
	return { colour[1] + (1 - colour[1]) * by, colour[2] + (1 - colour[2]) * by, colour[3] + (1 - colour[3]) * by }
end

local function Times(colour, by)
	return { colour[1] * by, colour[2] * by, colour[3] * by }
end

local function Copy(colour)
	return { colour[1], colour[2], colour[3] }
end

local function Fine(colour)
	return type(colour) == "table" and ns.Finite(colour[1]) and ns.Finite(colour[2]) and ns.Finite(colour[3])
end

local function GameColour(token)
	if type(ns.GameClassRGB) ~= "function" then
		return nil
	end
	local colour = { ns.GameClassRGB(token) }
	return Fine(colour) and colour or nil
end

local function WarlockPalette(dark)
	local colours = {}
	for role, hex in pairs(ns.ThemeFlourish(dark == true)) do
		colours[role] = { Rgb(hex) }
	end
	if dark then
		return colours
	end
	local colour = GameColour("WARLOCK") or { ns.ClassColour() }
	if not Fine(colour) then
		return colours
	end
	colours.main = colour
	colours.tip = Whiter(colour, K.TIP_WHITE)
	colours.deep = Times(colour, K.DEEP)
	return colours
end

local function ClassPalette(dark, token)
	local p = type(ns.ThemeClassPalette) == "function" and ns.ThemeClassPalette(token) or nil
	local tool = p and type(p.tool) == "table" and p.tool or nil
	if dark and tool and Fine(p.accent) and Fine(p.rim) and Fine(tool.glow) and Fine(tool.ringBase) and Fine(tool.edge) then
		local shadow = type(p.flourish) == "table" and type(p.flourish.shadow) == "string" and p.flourish.shadow or K.SHADE
		return { main = Copy(p.accent), tip = Whiter(p.accent, K.TIP_WHITE), glow = Copy(tool.glow), spark = Copy(p.rim), deep = Copy(tool.ringBase),
			smoke = Copy(tool.edge), shadow = { Rgb(shadow) } }
	end
	local colour = GameColour(token)
	if (not colour or math.min(colour[1], colour[2], colour[3]) > K.PALE) and p and Fine(p.accent) then
		colour = Copy(p.accent)
	end
	colour = colour or { 1, 1, 1 }
	local keep, grey = K.EDGE_KEEP, K.EDGE_GREY
	return { main = colour, tip = Whiter(colour, K.TIP_WHITE), glow = Whiter(colour, K.GLOW_WHITE), spark = Whiter(colour, K.SPARK_WHITE), deep = Times(colour, K.BASE),
		smoke = { colour[1] * keep + grey, colour[2] * keep + grey, colour[3] * keep + grey }, shadow = { Rgb(K.SHADE) } }
end

function A.Palette(dark, token)
	if token ~= "WARLOCK" and A.Has(token) then
		return ClassPalette(dark, token)
	end
	return WarlockPalette(dark)
end

local function Wanted(piece, ctx)
	local def = piece.def
	if def.only and ctx.small then
		return false
	end
	if def.dark and ctx.flat then
		return false
	end
	if def.elite and not ctx.elite then
		return false
	end
	if def.at == "bar" and not ctx.bar then
		return false
	end
	if def.shard and not ctx.shard then
		return false
	end
	return true
end

local function Alpha(piece, ctx)
	local def, mul = piece.def, 1
	if ctx.flat and def.glow then
		mul = mul * K.FLAT_GLOW
	end
	if ctx.flat and def.plain then
		mul = mul * K.FLAT_PLAIN
	end
	if def.crackle and ctx.small then
		mul = mul * K.CRACKLE_SMALL
	end
	return mul
end

local function Paint(piece, ctx)
	local def, region = piece.def, piece.region
	local colour = ctx.palette[def.role] or ctx.palette.spark
	if ctx.flat and def.plain then
		colour = { 1, 1, 1 }
	end
	if def.text then
		region:SetTextColor(colour[1], colour[2], colour[3])
		local file = ctx.font
		if type(file) == "string" then
			pcall(region.SetFont, region, file, K.PLUS_SIZE, "OUTLINE")
		end
		return
	end
	region:SetVertexColor(colour[1], colour[2], colour[3])
	region:SetBlendMode((ctx.flat and def.glow) and "BLEND" or def.blend)
end

local function Unit(ctx, unit)
	if unit == "p2" then
		return ctx.P2 or ctx.P
	end
	return ctx.P
end

local function Pose(def, ctx)
	local flip = def.lean == true and ctx.lean == -1
	local even = A.angle % 2 == 0
	if (def.mirror == "even" and even) or (def.mirror == "odd" and not even) then
		flip = not flip
	end
	return { tilt = def.tilt and K.TILTS[A.angle] or 0, flip = flip, calm = ctx.calm and Amount() or nil }
end

local function Turned(x, y, pose)
	if pose.tilt ~= 0 then
		local r = math.rad(pose.tilt)
		local c, s = math.cos(r), math.sin(r)
		x, y = x * c - y * s, x * s + y * c
	end
	if pose.flip then
		x = -x
	end
	return x, y
end

local function Angle(def, pose, still)
	local angle
	if still and ns.Finite(still[3]) then
		angle = still[3]
	else
		angle = (def.angle or 0) + (def.spin and K.ANGLES[A.angle] or 0)
	end
	angle = angle + pose.tilt
	if pose.flip then
		angle = -angle
	end
	return angle
end

local function Place(piece, ctx, spot)
	local def, region = piece.def, piece.region
	region:ClearAllPoints()
	if def.text then
		region:SetPoint("BOTTOM", A.F, "BOTTOMLEFT", spot.x, spot.top + K.PLUS_GAP)
		return
	end
	if def.unit == "bar" then
		region:SetPoint("CENTER", A.F, "BOTTOMLEFT", spot.x, spot.y)
		region:SetSize(spot.w, ctx.P * def.height)
		return
	end
	local pose = Pose(def, ctx)
	local still = ctx.still and def.still or nil
	local unit = Unit(ctx, def.unit)
	local grow = still and ns.Finite(still[2]) and still[2] or 1
	local share = ctx.still and 1 or pose.calm and (1 - pose.calm) or 0
	local off = def.off
	local x, y = (off and off[1] or 0) + piece.arrive[1] * share, (off and off[2] or 0) + piece.arrive[2] * share
	x, y = Turned(x, y, pose)
	region:SetPoint("CENTER", A.F, "BOTTOMLEFT", spot.x + x * unit, spot.y + y * unit)
	region:SetSize(unit * (def.width or def.size) * grow, unit * (def.height or def.size) * grow)
	if def.angle or def.spin then
		pcall(region.SetRotation, region, math.rad(Angle(def, pose, still)))
	elseif pose.flip then
		region:SetTexCoord(1, 0, 0, 1)
	else
		region:SetTexCoord(0, 1, 0, 1)
	end
end

local function Origin(name, ctx, pose)
	if name == "SIDE" then
		return ctx.bar and ctx.bar.side or "CENTER"
	elseif pose.flip and name == "LEFT" then
		return "RIGHT"
	elseif pose.flip and name == "RIGHT" then
		return "LEFT"
	end
	return name
end

local function Offset(x, y, pose, unit)
	x, y = Turned(x, y, pose)
	if pose.calm then
		x, y = x * pose.calm, y * pose.calm
	end
	return x * unit, y * unit
end

local function Values(entry, ctx, mul, pose)
	local step, anim = entry.step, entry.anim
	local kind = step.kind
	if kind == "alpha" then
		local from, to = step.from, step.to
		if ctx.shard and step.shardFrom then
			from, to = step.shardFrom, step.shardTo
		end
		if pose.calm and step.calm then
			from, to = step.calm[1], step.calm[2]
		end
		anim:SetFromAlpha(from * mul)
		anim:SetToAlpha(to * mul)
	elseif kind == "scale" or kind == "scalex" or kind == "scaley" then
		local from, to = step.from, step.to
		if pose.calm then
			from, to = 1 + (from - 1) * pose.calm, 1 + (to - 1) * pose.calm
		end
		if kind == "scale" then
			anim:SetScaleFrom(from, from)
			anim:SetScaleTo(to, to)
		elseif kind == "scalex" then
			anim:SetScaleFrom(from, 1)
			anim:SetScaleTo(to, 1)
		else
			anim:SetScaleFrom(1, from)
			anim:SetScaleTo(1, to)
		end
		if step.origin then
			pcall(anim.SetOrigin, anim, Origin(step.origin, ctx, pose), 0, 0)
		end
	elseif kind == "turn" then
		local degrees = pose.flip and -step.from or step.from
		anim:SetDegrees(pose.calm and degrees * pose.calm or degrees)
	elseif kind == "move" then
		anim:SetOffset(Offset(step.from, step.to, pose, step.unit == "p" and ctx.P or 1))
	elseif kind == "curve" then
		local points = step.points
		if entry.points then
			for index, point in ipairs(entry.points) do
				point:SetOffset(Offset(points[index][1], points[index][2], pose, ctx.P))
			end
		else
			anim:SetOffset(Offset(points[#points][1], points[#points][2], pose, ctx.P))
		end
	elseif kind == "fly" and entry.points then
		local route = ctx.route
		for index, point in ipairs(entry.points) do
			point:SetOffset(route.points[index][1], route.points[index][2])
		end
	elseif kind == "leg1" then
		anim:SetOffset(ctx.route.leg1[1], ctx.route.leg1[2])
	elseif kind == "leg2" then
		anim:SetOffset(ctx.route.leg2[1], ctx.route.leg2[2])
	end
end

local function Arm(made, ctx, origin, mul, pose)
	local map = ctx.map
	local start = map(origin)
	local byOrder = {}
	for _, entry in ipairs(made.entries) do
		byOrder[entry.order] = byOrder[entry.order] or {}
		table.insert(byOrder[entry.order], entry)
	end
	for order = 1, made.orders do
		local finish = start
		for _, entry in ipairs(byOrder[order] or {}) do
			local t0, t1 = map(entry.step.t0), map(entry.step.t1)
			if t1 - t0 < K.MIN then
				t1 = t0 + K.MIN
			end
			entry.anim:SetStartDelay(math.max(0, t0 - start))
			entry.anim:SetDuration(t1 - t0)
			Values(entry, ctx, mul, pose)
			finish = math.max(finish, math.max(t0, start) + (t1 - t0))
		end
		start = finish
	end
end

local function Each(set, fn)
	for _, piece in ipairs(A.list) do
		for _, made in ipairs(piece.groups) do
			if made.set == set then
				fn(piece, made)
			end
		end
	end
end

local function StopAll()
	for _, built in pairs(A.sets) do
		for _, piece in ipairs(built.list) do
			for _, made in ipairs(piece.groups) do
				made.group:Stop()
			end
			piece.region:SetAlpha(0)
		end
	end
end

local function Later(delay, fn)
	if type(C_Timer) ~= "table" or type(C_Timer.After) ~= "function" then
		return false
	end
	C_Timer.After(math.max(0, delay), function()
		local ok, err = pcall(fn)
		if not ok then
			geterrorhandler()(err)
		end
	end)
	return true
end

local function Finish(token)
	if token ~= A.token or not A.ctx then
		return
	end
	local now = Now()
	if A.ctx.endAt and now + K.MIN < A.ctx.endAt then
		Later(A.ctx.endAt - now, function()
			Finish(token)
		end)
		return
	end
	A.Stop()
	A.restUntil = Now() + K.REST
end

local function Ending(ctx, at)
	local now = Now()
	if not ctx.endAt or at > ctx.endAt then
		ctx.endAt = at
	end
	local token = A.token
	if not Later(ctx.endAt - now + K.SPARE, function()
		Finish(token)
	end) then
		ctx.endAt = nil
	end
end

function A.Busy()
	return A.ctx ~= nil or Now() < A.restUntil
end

function A.Playing()
	return A.ctx
end

function A.Stop()
	A.token = A.token + 1
	A.ctx = nil
	if A.F then
		StopAll()
		A.F:Hide()
	end
end

local function PlaySet(set, ctx, origin, at)
	Each(set, function(piece, made)
		if Wanted(piece, ctx) then
			if at then
				Place(piece, ctx, at)
			end
			Paint(piece, ctx)
			Arm(made, ctx, origin, Alpha(piece, ctx), Pose(piece.def, ctx))
			made.group:Play()
		end
	end)
end

local function Show(piece, ctx)
	Paint(piece, ctx)
	piece.region:SetAlpha(piece.def.still[1] * Alpha(piece, ctx))
end

function A.Still(ctx)
	local shown = {}
	for _, piece in ipairs(A.list) do
		local def = piece.def
		if def.still and (def.at == "face" or def.at == "bar") and Wanted(piece, ctx) then
			Show(piece, ctx)
			shown[#shown + 1] = piece
		end
	end
	local token = A.token
	Later(K.STILL, function()
		if token == A.token then
			for _, piece in ipairs(shown) do
				piece.region:SetAlpha(0)
			end
		end
	end)
	return #shown
end

function A.Play(ctx)
	local choreo = type(ctx) == "table" and A.Has(ctx.token) and A.CHOREO[ctx.token] or nil
	if not (A.F and choreo and A.sets[ctx.token]) then
		return false
	end
	A.Stop()
	Use(ctx.token)
	A.angle = A.angle % #K.ANGLES + 1
	ctx.map = A.Map(ctx.small)
	ctx.started = Now()
	ctx.lean = (ctx.feed and ctx.face and ctx.feed.x > ctx.face.x) and -1 or 1
	A.ctx = ctx
	for _, piece in ipairs(A.list) do
		local at = piece.def.at
		if at == "face" then
			Place(piece, ctx, ctx.face)
		elseif at == "bar" and ctx.bar then
			Place(piece, ctx, ctx.bar)
		end
	end
	A.F:Show()
	if ctx.still then
		A.Still(ctx)
		Ending(ctx, ctx.started + (ctx.counter and ctx.map(K.LATE) or K.STILL))
	else
		PlaySet("start", ctx, 0)
		Ending(ctx, ctx.started + ctx.map(choreo.ends))
	end
	return true
end

local function Route(ctx, from, to)
	local dx, dy = to.x - from.x, to.y - from.y
	local crest = ctx.crest or math.max(from.y, to.y)
	local up, down = crest - from.y, crest - to.y
	return {
		points = { { 0.12 * dx, 0.85 * up }, { 0.5 * dx, up }, { 0.88 * dx, dy + 0.85 * down }, { dx, dy } },
		leg1 = { 0.5 * dx, up }, leg2 = { 0.5 * dx, to.y - crest },
	}
end

function A.Launch()
	local ctx = A.ctx
	if not ctx or ctx.launched then
		return
	end
	ctx.launched = Now()
	local dest = ctx.feed
	if ctx.confirmed and ctx.counter then
		ctx.shard, dest = true, ctx.counter
	end
	ctx.crest = ctx.crestFor and ctx.crestFor(dest) or nil
	if ctx.crest and ctx.calm then
		local high = math.max(ctx.face.y, dest.y)
		ctx.crest = high + (ctx.crest - high) * Amount()
	end
	ctx.route = Route(ctx, ctx.face, dest)
	PlaySet("launch", ctx, K.LAUNCH)
	if ctx.shard then
		PlaySet("bind", ctx, K.LAUNCH, ctx.counter)
		Ending(ctx, ctx.started + ctx.map(K.BIND_END))
	elseif dest then
		PlaySet("feed", ctx, K.LAUNCH, dest)
	end
end

local function Brand(ctx)
	return { map = ctx.map, P = ctx.P, P2 = ctx.P2, flat = ctx.flat, palette = ctx.palette, font = ctx.font, small = ctx.small, calm = ctx.calm, still = ctx.still }
end

local function StillBrand(ctx)
	local brand = Brand(ctx)
	for _, piece in ipairs(A.list) do
		local def = piece.def
		if def.still and (def.at == "bind" or def.at == "plus") and Wanted(piece, brand) then
			Place(piece, brand, ctx.counter)
			Show(piece, brand)
		end
	end
	ctx.endAt = nil
	Ending(ctx, Now() + K.STILL)
end

function A.Confirm()
	local ctx = A.ctx
	if not ctx or ctx.confirmed or not ctx.counter then
		return false
	end
	ctx.confirmed = true
	if ctx.still then
		if Now() - ctx.started > ctx.map(K.LATE) then
			return false
		end
		StillBrand(ctx)
		return true
	end
	if not ctx.launched then
		return true
	end
	if Now() - ctx.started > ctx.map(K.LATE) then
		return false
	end
	PlaySet("bind", Brand(ctx), K.LAND, ctx.counter)
	Ending(ctx, Now() + ctx.map(K.BIND_END) - ctx.map(K.LAND))
	return true
end

function A.Reset()
	A.Stop()
	A.restUntil = 0
end
