local _, ns = ...

local P = {}
ns.MoverParts = P

local KEY = "movers"
local NEAR = 0.05
local MIN = 16
local DEPTH = 8
local FRACTION = {
	TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 },
	LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 }, RIGHT = { 1, 0.5 },
	BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 },
}
local AURAS = { "TargetFrameContent", "TargetFrameContentContextual", "Auras" }
local ART = { "TargetFrameContainer", "FrameTexture" }
local SAY = {
	wait = "%s: the move waits for the fight to end.",
	refused = "%s: the game refused the move, so the game's spot is kept.",
	loose = "%s: the game's own placement could not be followed, so the game's spot can come back until /reload.",
}
local SPECS = {
	{ name = "TargetFrameSpellBar", kind = "cast", owner = "TargetFrame", global = "TargetFrameSpellBar", avoid = "TargetFrameAuras", size = { 150, 10 } },
	{ name = "TargetFrameAuras", kind = "auras", owner = "TargetFrame", cast = "TargetFrameSpellBar", grows = true, size = { 122, 45 } },
	{ name = "TargetFrameToT", kind = "tot", owner = "TargetFrame", global = "TargetFrameToT", size = { 120, 49 } },
	{ name = "FocusFrameSpellBar", kind = "cast", owner = "FocusFrame", global = "FocusFrameSpellBar", avoid = "FocusFrameAuras", focus = true, size = { 150, 10 } },
	{ name = "FocusFrameAuras", kind = "auras", owner = "FocusFrame", cast = "FocusFrameSpellBar", focus = true, grows = true, size = { 122, 45 } },
	{ name = "FocusFrameToT", kind = "tot", owner = "FocusFrame", global = "FocusFrameToT", focus = true, size = { 120, 49 } },
	{ name = "BossTargetFrameSpellBar", kind = "boss", hold = "BossTargetFrameContainer", count = 5, size = { 120, 10 } },
	{ name = "PartyFrameAuras", kind = "party", hold = "PartyFrame", count = 4, grows = true, size = { 66, 15 } },
}
local BY = {}
for _, spec in ipairs(SPECS) do
	spec.hold = spec.hold or spec.owner
	BY[spec.name] = spec
end

local S = { game = setmetatable({}, { __mode = "k" }), ours = setmetatable({}, { __mode = "k" }), last = setmetatable({}, { __mode = "k" }), touched = {},
	hooked = {}, loose = {}, waiting = {}, refused = {}, counted = {}, queued = false }

local function Usable(object)
	return object ~= nil and not ns.Forbidden(object)
end

local function Field(object, key)
	local ok, value = pcall(function()
		return object[key]
	end)
	if ok and value ~= nil and not ns.IsSecret(value) then
		return value
	end
	return nil
end

local function Global(name)
	local value = type(name) == "string" and _G[name] or nil
	if Usable(value) then
		return value
	end
	return nil
end

local function Path(root, keys)
	local value = root
	for _, key in ipairs(keys) do
		if not Usable(value) then
			return nil
		end
		value = Field(value, key)
	end
	if Usable(value) then
		return value
	end
	return nil
end

local function Flag(object, key)
	return Usable(object) and Field(object, key) == true
end

local function Under(region, owner)
	local node = region
	for _ = 1, DEPTH do
		local ok, parent = pcall(node.GetParent, node)
		if not ok or parent == nil or ns.IsSecret(parent) then
			return false
		end
		if rawequal(parent, owner) then
			return true
		end
		node = parent
	end
	return false
end

local function Pair(list, owner, region)
	if Usable(owner) and Usable(region) and Under(region, owner) then
		list[#list + 1] = { owner = owner, region = region }
	end
end

function P.Pairs(spec)
	local list = {}
	if spec.kind == "boss" then
		for index = 1, spec.count do
			Pair(list, Global("Boss" .. index .. "TargetFrame"), Global("Boss" .. index .. "TargetFrameSpellBar"))
		end
	elseif spec.kind == "party" then
		local party = Global("PartyFrame")
		for index = 1, spec.count do
			local member = party and Field(party, "MemberFrame" .. index) or nil
			Pair(list, member, Usable(member) and Field(member, "AuraFrameContainer") or nil)
		end
	else
		local owner = Global(spec.owner)
		local region
		if spec.global then
			region = Global(spec.global)
		elseif owner then
			region = Path(owner, AURAS)
		end
		Pair(list, owner, region)
	end
	return list
end

local function Ratio(region)
	local ok, scale = pcall(region.GetEffectiveScale, region)
	local okBase, base = pcall(UIParent.GetEffectiveScale, UIParent)
	if ok and okBase and ns.Finite(scale) and ns.Finite(base) and scale > 0 and base > 0 then
		return scale / base
	end
	return nil
end

local function Rect(region)
	local k = Ratio(region)
	local ok, left, bottom, width, height = pcall(region.GetRect, region)
	if k and ok and ns.Finite(left) and ns.Finite(bottom) and ns.Finite(width) and ns.Finite(height) then
		return left * k, bottom * k, width * k, height * k
	end
	return nil
end

local function At(point, left, bottom, width, height)
	local f = FRACTION[point]
	return left + width * f[1], bottom + height * f[2]
end

local function Size(spec, region)
	if not spec.grows then
		local ok, width, height = pcall(region.GetSize, region)
		if ok and ns.Finite(width) and ns.Finite(height) and width > 0 and height > 0 then
			return width, height
		end
	end
	return spec.size[1], spec.size[2]
end

local function Points(region)
	local ok, count = pcall(region.GetNumPoints, region)
	if not ok or not ns.Finite(count) or count < 1 then
		return nil
	end
	local list = {}
	for index = 1, count do
		local got, point, relative, relativePoint, x, y = pcall(region.GetPoint, region, index)
		if not got or ns.IsSecret(point) or ns.IsSecret(relative) or ns.IsSecret(relativePoint) or type(point) ~= "string" or type(relativePoint) ~= "string"
			or FRACTION[point] == nil or FRACTION[relativePoint] == nil or not ns.Finite(x) or not ns.Finite(y) then
			return nil
		end
		list[#list + 1] = { point, relative, relativePoint, x, y }
	end
	return list
end

local function Matches(p, want)
	return p[1] == want[1] and rawequal(p[2], want[2]) and p[3] == want[3] and math.abs(p[4] - want[4]) < NEAR and math.abs(p[5] - want[5]) < NEAR
end

local function Same(region, want)
	local have = Points(region)
	return have ~= nil and #have == 1 and Matches(have[1], want)
end

local function Sure(done)
	if not done then
		error("refused", 0)
	end
end

local function Anchor(region, list)
	local ok, protected = pcall(region.IsProtected, region)
	if ok and not ns.IsSecret(protected) and protected == true then
		Sure(ns.SecureClear(region))
		for _, p in ipairs(list) do
			Sure(ns.SecurePoint(region, p[1], p[2] or region:GetParent(), p[3], p[4], p[5]))
		end
		return
	end
	region:ClearAllPoints()
	for _, p in ipairs(list) do
		region:SetPoint(p[1], p[2], p[3], p[4], p[5])
	end
end

local function Home(spec, pair)
	local owner, region = pair.owner, pair.region
	local small = Flag(owner, "smallSize")
	if spec.kind == "cast" then
		local y = small and 3 or 5
		if Flag(owner, "haveToT") then
			y = small and -48 or -46
		end
		return { { "TOPLEFT", owner, "BOTTOMLEFT", small and 38 or 43, y } }
	elseif spec.kind == "auras" then
		local art = Path(owner, ART) or owner
		if Flag(owner, "buffsOnTop") then
			return { { "BOTTOMLEFT", art, "TOPLEFT", 5, -6 } }
		end
		return { { "TOPLEFT", art, "BOTTOMLEFT", 5, 9 } }
	elseif spec.kind == "tot" then
		return { { "TOPRIGHT", owner, "BOTTOMRIGHT", small and 20 or 12, small and 8 or 10 } }
	elseif spec.kind == "boss" then
		if Flag(region, "castBarOnSide") then
			return { { "TOPRIGHT", owner, "TOPLEFT", 45, -34 } }
		end
		return { { "TOPRIGHT", owner, "BOTTOMRIGHT", -100, 17 } }
	end
	return { { "TOPLEFT", owner, "TOPLEFT", 48, -43 } }
end

local function Scales(pair)
	local kOwner = Ratio(pair.owner)
	return kOwner, Ratio(pair.region) or kOwner
end

local function Spot(k, list)
	local p = list and list[1]
	if not (p and k and Usable(p[2])) then
		return nil
	end
	local left, bottom, width, height = Rect(p[2])
	if not left then
		return nil
	end
	local x, y = At(p[3], left, bottom, width, height)
	return p[1], x + p[4] * k, y + p[5] * k
end

local function Saved()
	if type(ns.Spots) == "function" then
		return ns.Spots()
	end
	return nil
end

function P.Entry(name)
	local saved = Saved()
	local entry = type(saved) == "table" and saved[name] or nil
	if type(entry) ~= "table" or FRACTION[entry.point] == nil or FRACTION[entry.rel] == nil or not ns.Finite(entry.x) or not ns.Finite(entry.y) then
		return nil
	end
	return entry
end

local function Active()
	if type(ns.MoverHoldGates) ~= "function" then
		return false
	end
	local on, systems = ns.MoverHoldGates()
	return on == true and systems == true
end

local function Off(spec)
	local off = ns.MoverHandsOff
	if type(off) ~= "function" then
		return false
	end
	if off(spec.hold) == true or off(spec.global or spec.name) == true then
		return true
	end
	for index = 1, spec.kind == "boss" and spec.count or 0 do
		if off("Boss" .. index .. "TargetFrameSpellBar") == true then
			return true
		end
	end
	return false
end

local function Held(spec)
	return spec ~= nil and Active() and not Off(spec) and P.Entry(spec.name) ~= nil
end

local function Blocked(region)
	return InCombatLockdown() and (type(ns.MaybeProtected) ~= "function" or ns.MaybeProtected(region))
end

local function Wait(spec)
	S.waiting[spec.name] = true
	if S.queued then
		return
	end
	S.queued = true
	ns.OutOfCombat(function()
		S.queued = false
		S.waiting = {}
		ns.Try(KEY, P.Apply)
	end)
end

local function Restricted(region)
	local ok, restricted = pcall(region.IsAnchoringRestricted, region)
	return ok and not ns.IsSecret(restricted) and restricted == true
end

local function Capture(region, list)
	local last = S.last[region]
	if list and last then
		local kept = {}
		for _, p in ipairs(list) do
			if not Matches(p, last) then
				kept[#kept + 1] = p
			end
		end
		list = #kept > 0 and kept or nil
	end
	if list then
		S.game[region] = list
	end
end

local function Put(spec, pair, want)
	local region = pair.region
	S.touched[spec.name] = true
	if Same(region, want) then
		S.ours[region], S.last[region] = want, want
		return true
	end
	if Blocked(region) then
		Wait(spec)
		return false
	end
	if Restricted(region) then
		S.refused[spec.name] = true
		return false
	end
	local before = Points(region)
	if S.ours[region] == nil then
		Capture(region, before)
	end
	if pcall(Anchor, region, { want }) then
		S.ours[region], S.last[region] = want, want
		S.refused[spec.name] = nil
		return true
	end
	pcall(Anchor, region, before or S.game[region] or Home(spec, pair))
	S.refused[spec.name] = true
	return false
end

local function Release(spec, pair)
	local region = pair.region
	local ours = S.ours[region]
	if ours == nil then
		return false
	end
	local have = Points(region)
	if have ~= nil and not (#have == 1 and Matches(have[1], ours)) then
		S.ours[region], S.last[region] = nil, nil
		return false
	end
	if Blocked(region) then
		Wait(spec)
		return false
	end
	local list = S.game[region] or Home(spec, pair)
	S.ours[region], S.last[region] = nil, nil
	pcall(Anchor, region, list)
	return true
end

local function Want(pair, entry)
	local kOwner, kRegion = Scales(pair)
	if not (kOwner and kRegion) then
		return nil
	end
	return { entry.point, pair.owner, entry.rel, entry.x * kOwner / kRegion, entry.y * kOwner / kRegion }
end

local function Hangs(pair)
	local container = Path(pair.owner, AURAS)
	if not container then
		return false
	end
	local points = Points(pair.region)
	return points == nil or rawequal(points[1][2], container)
end

local function Count(spec, held)
	if held and not S.counted[spec.name] then
		S.counted[spec.name] = true
		ns.Count(KEY)
	elseif not held and S.counted[spec.name] then
		S.counted[spec.name] = nil
		ns.Count(KEY, -1)
	end
end

local function Again(name)
	if type(ns.UnitFrameSpotsAgain) == "function" then
		pcall(ns.UnitFrameSpotsAgain, name)
	end
end

local function Follow(object, method, fn)
	return Usable(object) and ns.Follow(object, method, fn) == true
end

function P.One(spec)
	local entry = Held(spec) and P.Entry(spec.name) or nil
	local avoid = entry == nil and spec.avoid ~= nil and not Off(spec) and Held(BY[spec.avoid])
	if not (entry or avoid or S.touched[spec.name]) then
		Count(spec, false)
		return
	end
	if entry or avoid then
		P.Hook(spec)
	end
	local again = false
	for _, pair in ipairs(P.Pairs(spec)) do
		local want = entry and Want(pair, entry) or nil
		if want then
			again = Put(spec, pair, want) or again
		elseif avoid then
			if Hangs(pair) then
				again = Put(spec, pair, Home(spec, pair)[1]) or again
			end
		elseif not entry and Release(spec, pair) then
			again = true
		end
	end
	Count(spec, entry ~= nil)
	if again then
		Again(spec.name)
	end
end

function P.Game(spec, region)
	if region ~= nil and not ns.IsSecret(region) then
		Capture(region, Points(region))
		S.ours[region] = nil
	end
	ns.Each(KEY, P.One, spec)
end

function P.Small()
	for _, spec in ipairs(SPECS) do
		if spec.focus and spec.kind == "tot" then
			P.Game(spec, Global(spec.global))
		elseif spec.focus then
			ns.Each(KEY, P.One, spec)
		end
	end
end

function P.Hook(spec)
	if S.hooked[spec.name] then
		return
	end
	S.hooked[spec.name] = true
	local ok = true
	if spec.kind == "cast" then
		ok = Follow(Global(spec.global), "AdjustPosition", function(bar)
			P.Game(spec, bar)
		end)
	elseif spec.kind == "auras" then
		ok = Follow(Global(spec.owner), "AnchorAuraContainer", function(frame)
			P.Game(spec, Usable(frame) and Path(frame, AURAS) or nil)
		end)
		P.Hook(BY[spec.cast])
	elseif spec.kind == "boss" then
		for index = 1, spec.count do
			ok = Follow(Global("Boss" .. index .. "TargetFrameSpellBar"), "AdjustPosition", function(bar)
				P.Game(spec, bar)
			end) and ok
		end
	elseif spec.kind == "party" then
		ok = Follow(Global("PartyFrame"), "InitializePartyMemberFrames", function()
			ns.Each(KEY, P.One, spec)
		end)
	end
	if spec.focus then
		ok = Follow(Global("FocusFrame"), "SetSmallSize", P.Small) and ok
	end
	S.loose[spec.name] = not ok or nil
end

function P.Drop()
	local saved = Saved()
	if type(saved) ~= "table" then
		return
	end
	for _, spec in ipairs(SPECS) do
		if saved[spec.name] ~= nil and P.Entry(spec.name) == nil then
			saved[spec.name] = nil
		end
	end
end

function P.Apply()
	P.Drop()
	for _, spec in ipairs(SPECS) do
		ns.Each(KEY, P.One, spec)
	end
end

function P.Changed()
	P.Apply()
	local test = ns.TestMode
	if type(test) == "table" and type(test.Repaint) == "function" then
		pcall(test.Repaint)
	end
end
ns.MoverPartsMoved = P.Changed

function P.Box(spec, pair, entry)
	local region, owner = pair.region, pair.owner
	local kOwner, k = Scales(pair)
	if not k then
		return nil
	end
	local width, height = Size(spec, region)
	width, height = width * k, height * k
	local point, x, y
	if entry then
		local left, bottom, w, h = Rect(owner)
		if not left then
			return nil
		end
		local rx, ry = At(entry.rel, left, bottom, w, h)
		point, x, y = entry.point, rx + entry.x * kOwner, ry + entry.y * kOwner
	else
		if not spec.grows then
			local left, bottom, w, h = Rect(region)
			if left and w > 0 and h > 0 then
				return left, bottom, w, h
			end
		end
		point, x, y = Spot(k, Points(region))
		if not point then
			point, x, y = Spot(k, Home(spec, pair))
		end
	end
	if not point then
		return nil
	end
	local f = FRACTION[point]
	return x - width * f[1], y - height * f[2], width, height
end

function P.Rect(name)
	local spec = BY[name]
	if not spec or not Active() or Off(spec) then
		return nil
	end
	local pair = P.Pairs(spec)[1]
	if not pair then
		return nil
	end
	local left, bottom, width, height = P.Box(spec, pair, P.Entry(name))
	if not left then
		return nil
	end
	if width < MIN then
		left, width = left - (MIN - width) / 2, MIN
	end
	if height < MIN then
		bottom, height = bottom - (MIN - height) / 2, MIN
	end
	return left, bottom, width, height
end

local function Side(c, low, size, before, after)
	if c < low then
		return before, after
	elseif c > low + size then
		return after, before
	elseif c < low + size / 3 then
		return before, before
	elseif c > low + size * 2 / 3 then
		return after, after
	end
	return "", ""
end

function P.Sides(spec, x, y, left, bottom, width, height)
	local column, columnPart = Side(x, left, width, "LEFT", "RIGHT")
	local row, rowPart = Side(y, bottom, height, "BOTTOM", "TOP")
	if spec.grows then
		columnPart, rowPart = "LEFT", y > bottom + height and "BOTTOM" or "TOP"
	end
	local point, rel = rowPart .. columnPart, row .. column
	return point ~= "" and point or "CENTER", rel ~= "" and rel or "CENTER"
end

function P.Commit(name, left, bottom, width, height)
	local spec, saved = BY[name], Saved()
	if not (spec and type(saved) == "table" and Active() and not Off(spec)) then
		return false
	end
	local pair = P.Pairs(spec)[1]
	if not (pair and ns.Finite(left) and ns.Finite(bottom) and ns.Finite(width) and ns.Finite(height)) then
		return false
	end
	local kOwner, k = Scales(pair)
	local oLeft, oBottom, oWidth, oHeight = Rect(pair.owner)
	if not (k and kOwner and oLeft and oWidth > 0 and oHeight > 0) then
		return false
	end
	local w, h = Size(spec, pair.region)
	w, h = w * k, h * k
	left, bottom = left + (width - w) / 2, bottom + (height - h) / 2
	local point, rel = P.Sides(spec, left + w / 2, bottom + h / 2, oLeft, oBottom, oWidth, oHeight)
	local px, py = At(point, left, bottom, w, h)
	local rx, ry = At(rel, oLeft, oBottom, oWidth, oHeight)
	local entry = ns.CleanSpot({ point = point, rel = rel, x = (px - rx) / kOwner, y = (py - ry) / kOwner, kind = "hud" })
	if not entry then
		return false
	end
	saved[name] = entry
	return true
end

function P.Status()
	local lines = {}
	for _, spec in ipairs(SPECS) do
		local label = type(ns.MoverLabel) == "function" and ns.MoverLabel(spec.name) or spec.name
		if S.waiting[spec.name] then
			lines[#lines + 1] = SAY.wait:format(label)
		end
		if S.refused[spec.name] and Held(spec) then
			lines[#lines + 1] = SAY.refused:format(label)
		end
		if S.loose[spec.name] and Held(spec) then
			lines[#lines + 1] = SAY.loose:format(label)
		end
	end
	return lines
end

function ns.MoverPartHeld(name)
	return Held(BY[name])
end

function ns.MoverPartSpot(name)
	local spec = BY[name]
	if not Held(spec) then
		return nil
	end
	local entry = P.Entry(name)
	return entry.point, entry.rel, entry.x, entry.y, spec.kind == "auras" and Flag(Global(spec.owner), "buffsOnTop")
end
