local ADDON_NAME, ns = ...

local A = { pieces = {}, list = {}, angle = 0, token = 0, restUntil = 0 }
ns.KillFlourishArt = A

local MEDIA = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\"
local K = {
	GLOW = MEDIA .. "Glow.tga", STAR = MEDIA .. "Star.tga", RING = MEDIA .. "Ring.tga", SHADOW = MEDIA .. "Shadow.tga", SOFT = MEDIA .. "Soft.tga",
	BURST = MEDIA .. "LightningBurst.tga", SPENT = MEDIA .. "LightningSpent.tga", WISP = MEDIA .. "SoulWisp.tga",
	SKULL = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8", FONT = "NumberFontNormalLarge",
	LAUNCH = 0.42, LAND = 1.12, END = 1.40, BIND_END = 1.55, LATE = 1.20, REST = 0.25, MIN = 0.01, SPARE = 0.05,
	SMALL_SHIFT = 0.06, SMALL_PACE = 0.75, CRACKLE_SMALL = 0.7, FLAT_GLOW = 0.8, FLAT_PLAIN = 0.6,
	ANGLES = { -24, 9, -8, 22 }, STRATA = "MEDIUM", LEVEL = 40, PLUS = "+1", PLUS_SIZE = 15, PLUS_GAP = 2, PLUS_RISE = 6,
	TIP_WHITE = 0.45, DEEP = 0.75, LEG = 0.3 / 0.7,
}
A.K = K

local HEX = { shadow = "07060A", sever = "FF3348", skull = "E8DDFF", main = "A66CFF", rend = "B8202F", crimson = "FF3348", tip = "C79BFF",
	spark = "F3E6FF", deep = "8758D2", bind = "C8102E" }
local VIOLET = { main = true, tip = true, deep = true }

local function Step(kind, from, to, t0, t1, phase, smooth, extra)
	local step = { kind = kind, from = from, to = to, t0 = t0, t1 = t1, phase = phase, smooth = smooth }
	for key, value in pairs(extra or {}) do
		step[key] = value
	end
	return step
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
	{ id = "hush", file = K.SHADOW, layer = "BACKGROUND", sub = 0, blend = "BLEND", role = "shadow", width = 2.4, height = 1.6, unit = "p", at = "face",
		only = "target", dark = true, groups = { { set = "start", steps = {
			Step("alpha", 0, 0.55, 0, 0.12, 1, "OUT"), Step("alpha", 0.55, 0, 0.70, 1.00, 2, "IN") } } } },
	{ id = "sever", file = K.SOFT, layer = "BORDER", sub = 0, blend = "ADD", role = "sever", height = 0.12, unit = "bar", at = "bar", only = "target",
		plain = true, groups = { { set = "start", steps = {
			Step("alpha", 0, 0.9, 0, 0.04, 1), Step("scalex", 1, 0.05, 0.04, 0.30, 1, "IN"), Step("alpha", 0.9, 0, 0.30, 0.36, 2) } } } },
	{ id = "bloom", file = K.GLOW, layer = "ARTWORK", sub = 0, blend = "ADD", role = "main", size = 1.6, unit = "p", at = "face", glow = true,
		groups = { { set = "start", steps = {
			Step("alpha", 0, 0.85, 0.08, 0.18, 1, "OUT"), Step("scale", 0.6, 1.15, 0.08, 0.38, 1, "OUT"), Step("alpha", 0.85, 0, 0.40, 0.75, 2) } } } },
	{ id = "rend", file = K.RING, layer = "ARTWORK", sub = 1, blend = "ADD", role = "rend", size = 1.0, unit = "p", at = "face", glow = true, plain = true,
		groups = { { set = "start", steps = { Step("scale", 0.5, 1.8, 0.12, 0.62, 1, "OUT"), Step("alpha", 0.9, 0, 0.12, 0.62, 1, "IN") } } } },
	{ id = "rend2", file = K.RING, layer = "ARTWORK", sub = 1, blend = "ADD", role = "crimson", size = 1.0, unit = "p", at = "face", glow = true, plain = true,
		only = "target", elite = true, groups = { { set = "start", steps = {
			Step("scale", 0.5, 2.0, 0.22, 0.72, 1, "OUT"), Step("alpha", 0.9, 0, 0.22, 0.72, 1, "IN") } } } },
	{ id = "crackle", file = K.BURST, layer = "ARTWORK", sub = 2, blend = "ADD", role = "tip", size = 1.3, unit = "p", at = "face", dark = true, crackle = true,
		groups = { { set = "start", steps = {
			Step("alpha", 0, 1, 0.14, 0.18, 1), Step("scale", 0.9, 1.1, 0.14, 0.18, 1), Step("alpha", 1, 0.2, 0.18, 0.23, 2),
			Step("alpha", 0.2, 0.8, 0.23, 0.27, 3), Step("alpha", 0.8, 0, 0.27, 0.37, 4) } } } },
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
	{ id = "wisp", file = K.WISP, layer = "OVERLAY", sub = 1, blend = "ADD", role = "spark", size = 0.7, unit = "p", at = "face",
		groups = {
			{ set = "start", steps = { Step("alpha", 0, 1, 0.30, K.LAUNCH, 1), Step("scale", 0.4, 1, 0.30, K.LAUNCH, 1, "OUT") } },
			{ set = "start", steps = { Step("turn", -200, -200, 0.30, K.LAND, 1, "NONE") } },
			{ set = "launch", steps = {
				Step("alpha", 1, 1, K.LAUNCH, K.LAND, 1),
				Step("fly", 0, 0, K.LAUNCH, K.LAND, 1, "IN_OUT"),
				Step("alpha", 1, 0, K.LAND, K.LAND + 0.06, 2) } },
		} },
	{ id = "mark", file = K.SKULL, layer = "OVERLAY", sub = 3, blend = "BLEND", role = "skull", size = 0.55, unit = "p", at = "face", only = "target", dark = true,
		groups = { { set = "start", steps = {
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
	{ id = "bindRing", file = K.RING, layer = "ARTWORK", sub = 1, blend = "ADD", role = "bind", size = 1.0, unit = "p2", at = "bind", glow = true,
		groups = { { set = "bind", steps = { Step("scale", 0.5, 1.4, K.LAND, 1.42, 1, "OUT"), Step("alpha", 0.9, 0, K.LAND, 1.42, 1) } } } },
	{ id = "bindGlow", file = K.GLOW, layer = "ARTWORK", sub = 0, blend = "ADD", role = "tip", size = 1.2, unit = "p2", at = "bind", glow = true,
		groups = { { set = "bind", steps = { Step("alpha", 0, 0.8, K.LAND, 1.20, 1), Step("alpha", 0.8, 0, 1.20, 1.52, 2) } } } },
	{ id = "bindStar", file = K.STAR, layer = "OVERLAY", sub = 2, blend = "ADD", role = "spark", size = 0.6, unit = "p2", at = "bind",
		groups = { { set = "bind", steps = { Step("turn", 45, 45, K.LAND, 1.48, 1), Step("alpha", 1, 0, K.LAND, 1.48, 1) } } } },
	{ id = "plus", text = true, role = "spark", at = "plus",
		groups = {
			{ set = "bind", steps = { Step("alpha", 0, 1, K.LAND, 1.20, 1), Step("alpha", 1, 0, 1.35, K.BIND_END, 2) } },
			{ set = "bind", steps = { Step("move", 0, K.PLUS_RISE, K.LAND, K.BIND_END, 1, "OUT") } },
		} },
}

local function Now()
	local ok, now = pcall(GetTime)
	return ok and ns.Finite(now) and now or 0
end

local function Rgb(hex)
	return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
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
	return { { anim = first, step = Step("leg1", 0, 0, step.t0, mid, step.phase, "IN") }, { anim = second, step = Step("leg2", 0, 0, mid, step.t1, step.phase + 0.5, "OUT") } }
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
	if step.kind == "fly" then
		return Fly(group, step)
	end
	local anim
	if step.kind == "alpha" then
		anim = group:CreateAnimation("Alpha")
	elseif step.kind == "scale" or step.kind == "scalex" then
		anim = group:CreateAnimation("Scale")
		if step.kind == "scale" then
			anim:SetScaleFrom(step.from, step.from)
			anim:SetScaleTo(step.to, step.to)
		else
			anim:SetScaleFrom(step.from, 1)
			anim:SetScaleTo(step.to, 1)
		end
	elseif step.kind == "turn" then
		anim = group:CreateAnimation("Rotation")
		anim:SetDegrees(step.from)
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
	local piece = { def = def, region = region, groups = {} }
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

function A.Built()
	return A.F ~= nil
end

function A.Build()
	if A.F then
		return true
	end
	if InCombatLockdown() then
		return false
	end
	local frame = CreateFrame("Frame", nil, UIParent)
	ns.Own[frame] = true
	frame:SetAllPoints(UIParent)
	frame:SetFrameStrata(K.STRATA)
	frame:SetFrameLevel(K.LEVEL)
	frame:EnableMouse(false)
	frame:Hide()
	A.path = PathWorks(frame)
	for _, def in ipairs(PIECES) do
		local piece = Piece(frame, def)
		if piece then
			A.pieces[def.id] = piece
			A.list[#A.list + 1] = piece
		end
	end
	A.F = frame
	return true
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

function A.Palette(dark, warlock)
	local colours = {}
	for role, hex in pairs(HEX) do
		colours[role] = { Rgb(hex) }
	end
	if dark and warlock then
		return colours
	end
	local r, g, b = ns.ClassColour()
	if not (ns.Finite(r) and ns.Finite(g) and ns.Finite(b)) then
		return colours
	end
	colours.main = { r, g, b }
	colours.tip = { r + (1 - r) * K.TIP_WHITE, g + (1 - g) * K.TIP_WHITE, b + (1 - b) * K.TIP_WHITE }
	colours.deep = { r * K.DEEP, g * K.DEEP, b * K.DEEP }
	return colours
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

local function Place(piece, ctx, spot)
	local def, region = piece.def, piece.region
	region:ClearAllPoints()
	if def.text then
		region:SetPoint("BOTTOM", A.F, "BOTTOMLEFT", spot.x, spot.top + K.PLUS_GAP)
		return
	end
	region:SetPoint("CENTER", A.F, "BOTTOMLEFT", spot.x, spot.y)
	if def.unit == "bar" then
		region:SetSize(spot.w, ctx.P * def.height)
		return
	end
	local unit = Unit(ctx, def.unit)
	region:SetSize(unit * (def.width or def.size), unit * (def.height or def.size))
end

local function Values(entry, ctx, mul)
	local step, anim = entry.step, entry.anim
	if step.kind == "alpha" then
		local from, to = step.from, step.to
		if ctx.shard and step.shardFrom then
			from, to = step.shardFrom, step.shardTo
		end
		anim:SetFromAlpha(from * mul)
		anim:SetToAlpha(to * mul)
	elseif step.kind == "scalex" then
		pcall(anim.SetOrigin, anim, ctx.bar and ctx.bar.side or "CENTER", 0, 0)
	elseif step.kind == "move" then
		local unit = step.unit == "p" and ctx.P or 1
		anim:SetOffset(step.from * unit, step.to * unit)
	elseif step.kind == "fly" and entry.points then
		local route = ctx.route
		for index, point in ipairs(entry.points) do
			point:SetOffset(route.points[index][1], route.points[index][2])
		end
	elseif step.kind == "leg1" then
		anim:SetOffset(ctx.route.leg1[1], ctx.route.leg1[2])
	elseif step.kind == "leg2" then
		anim:SetOffset(ctx.route.leg2[1], ctx.route.leg2[2])
	end
end

local function Arm(made, ctx, origin, mul)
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
			Values(entry, ctx, mul)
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
	for _, piece in ipairs(A.list) do
		for _, made in ipairs(piece.groups) do
			made.group:Stop()
		end
		piece.region:SetAlpha(0)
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
			Arm(made, ctx, origin, Alpha(piece, ctx))
			made.group:Play()
		end
	end)
end

function A.Play(ctx)
	if not A.F then
		return false
	end
	A.Stop()
	A.angle = A.angle % #K.ANGLES + 1
	ctx.map = A.Map(ctx.small)
	ctx.started = Now()
	A.ctx = ctx
	for _, piece in ipairs(A.list) do
		local at = piece.def.at
		if at == "face" then
			Place(piece, ctx, ctx.face)
		elseif at == "bar" and ctx.bar then
			Place(piece, ctx, ctx.bar)
		end
	end
	local crackle = A.pieces.crackle
	if crackle then
		pcall(crackle.region.SetRotation, crackle.region, math.rad(K.ANGLES[A.angle]))
	end
	A.F:Show()
	PlaySet("start", ctx, 0)
	Ending(ctx, ctx.started + ctx.map(K.END))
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
	ctx.route = Route(ctx, ctx.face, dest)
	PlaySet("launch", ctx, K.LAUNCH)
	if ctx.shard then
		PlaySet("bind", ctx, K.LAUNCH, ctx.counter)
		Ending(ctx, ctx.started + ctx.map(K.BIND_END))
	elseif dest then
		PlaySet("feed", ctx, K.LAUNCH, dest)
	end
end

function A.Confirm()
	local ctx = A.ctx
	if not ctx or ctx.confirmed or not ctx.counter then
		return false
	end
	ctx.confirmed = true
	if not ctx.launched then
		return true
	end
	if Now() - ctx.started > ctx.map(K.LATE) then
		return false
	end
	local brand = { map = ctx.map, P = ctx.P, P2 = ctx.P2, flat = ctx.flat, palette = ctx.palette, font = ctx.font, small = ctx.small }
	PlaySet("bind", brand, K.LAND, ctx.counter)
	Ending(ctx, Now() + ctx.map(K.BIND_END) - ctx.map(K.LAND))
	return true
end

function A.Reset()
	A.Stop()
	A.restUntil = 0
end
