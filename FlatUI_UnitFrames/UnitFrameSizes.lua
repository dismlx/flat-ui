local _, ns = ...

local X = ns.UnitFrameExtra
local KEY = "unitframes"
local PART = "Frame sizes"
local NEAR = 0.05
local SHAPE = { player = { box = "textBox" }, party = { box = "textBox" }, pet = { top = true }, tot = { top = true }, target = { pin = true }, focus = { pin = true },
	boss = { pin = true } }
local ORDER = { "player", "target", "focus", "pet", "tot", "party", "boss" }
local LIMIT = { w = { 30, 400 }, h = { 4, 80 }, pw = { 20, 400 }, ph = { 2, 60 }, row = { 8, 40 } }
local KEEP = { box = { "h" }, health = { "points", "w" }, power = { "h" } }
local ART = { "ToPlayerArt", "ToCharacterStyleArt", "ToVehicleArt" }
local LABEL = { player = "Player frame", target = "Target frame", focus = "Focus frame", pet = "Pet frame", tot = "Target of target frame", party = "Party frames",
	boss = "Boss frames" }
local TELL = "Flat UI: unit frame sizes change when the fight ends."
local NOTE = { refused = "Unit frames: the game refused a size on one frame, which keeps the game's sizes.",
	unread = "Unit frames: the layout of one frame could not be read, so it keeps the game's sizes." }

local Fit

local function Under(rec, from, on)
	if from == "player" and on ~= true and type(X.playerGap) == "function" then
		local gap = X.playerGap(rec.frame)
		if ns.Finite(gap) then
			return gap
		end
	end
	return X.drop(rec)
end

local function Wanted(rec)
	local kind = rec.kind
	if SHAPE[kind] == nil or not rec.made or not X.active(rec) or ns.PartStopped(KEY, PART) then
		return nil
	end
	local got, from, on = X.sizes(kind)
	if got == nil then
		return nil
	end
	local spec = {}
	for field, limit in pairs(LIMIT) do
		if not ns.Finite(got[field]) then
			return nil
		end
		spec[field] = math.min(limit[2], math.max(limit[1], got[field]))
	end
	spec.d = Under(rec, from, on)
	if not ns.Finite(spec.d) then
		return nil
	end
	return spec
end

function X.sizesOn(rec)
	return SHAPE[rec.kind] ~= nil and (rec.sized ~= nil or Wanted(rec) ~= nil)
end

local function Points(region)
	local ok, count = pcall(region.GetNumPoints, region)
	if not ok or not ns.Finite(count) or count < 1 then
		return nil
	end
	local list = {}
	for index = 1, count do
		local got, point, relative, relativePoint, x, y = pcall(region.GetPoint, region, index)
		if not got or ns.IsSecret(point) or ns.IsSecret(relative) or ns.IsSecret(relativePoint) or type(point) ~= "string"
			or type(relativePoint) ~= "string" or not ns.Finite(x) or not ns.Finite(y) then
			return nil
		end
		list[#list + 1] = { point, relative, relativePoint, x, y }
	end
	return list
end

local function Size(region)
	local ok, w, h = pcall(region.GetSize, region)
	if ok and ns.Finite(w) and ns.Finite(h) then
		return w, h
	end
	return nil
end

local function Edges(region)
	local ok, left, bottom, width, height = pcall(region.GetRect, region)
	local fine, scale = pcall(region.GetEffectiveScale, region)
	if not (ok and fine and ns.Finite(left) and ns.Finite(bottom) and ns.Finite(width) and ns.Finite(height) and ns.Finite(scale) and scale > 0) then
		return nil
	end
	return left * scale, bottom * scale, (left + width) * scale, (bottom + height) * scale
end

local function Insets(frame)
	local ok, left, right, top, bottom = pcall(frame.GetHitRectInsets, frame)
	if ok and ns.Finite(left) and ns.Finite(right) and ns.Finite(top) and ns.Finite(bottom) then
		return { left, right, top, bottom }
	end
	return nil
end

local function Parts(rec)
	local parts, shape = rec.parts, SHAPE[rec.kind]
	local box = nil
	if shape.pin then
		box = parts.healthBox
	elseif shape.box ~= nil then
		box = parts[shape.box]
	end
	return box, parts.health, parts.power
end

local function Home(region)
	if region == nil or ns.Forbidden(region) then
		return nil
	end
	local points = Points(region)
	local w, h = Size(region)
	if points == nil or w == nil or w <= 0 or h <= 0 then
		return nil
	end
	return { points = points, w = w, h = h }
end

local function Capture(rec)
	local box, health, power = Parts(rec)
	local home = { health = Home(health), power = Home(power), box = false, hit = Insets(rec.frame) or false }
	if home.health == nil or home.power == nil then
		return nil
	end
	if box ~= nil then
		home.box = Home(box)
		if home.box == nil then
			return nil
		end
	elseif SHAPE[rec.kind].pin then
		return nil
	end
	return home
end

local function Corner(box)
	for _, p in ipairs(Points(box) or {}) do
		if p[1] == "BOTTOMRIGHT" then
			return p
		end
	end
	return nil
end

local function TopLeft(point, w, h)
	local across = point:find("LEFT") and 0 or point:find("RIGHT") and 1 or 0.5
	local down = point:find("TOP") and 0 or point:find("BOTTOM") and 1 or 0.5
	return -across * w, down * h
end

local function Plan(rec, home, spec)
	local box, health, power = Parts(rec)
	local shape = SHAPE[rec.kind]
	local list, slot = {}, health
	if shape.pin then
		local corner = Corner(box)
		if corner == nil then
			return nil
		end
		list[1] = { region = box, add = { "TOPLEFT", corner[2], corner[3], corner[4] - spec.w, corner[5] + spec.h } }
		list[2] = { region = health, w = spec.w + home.health.w - home.box.w, h = spec.h + home.health.h - home.box.h }
		slot = box
	else
		if box ~= nil then
			list[#list + 1] = { region = box, w = spec.w + home.box.w - home.health.w, h = spec.h + home.box.h - home.health.h }
		end
		local entry = { region = health, w = spec.w, h = spec.h }
		if shape.top then
			local p = #home.health.points == 1 and home.health.points[1] or nil
			if p == nil then
				return nil
			end
			local dx, dy = TopLeft(p[1], home.health.w, home.health.h)
			entry.set = { "TOPLEFT", p[2], p[3], p[4] + dx, p[5] + dy }
		end
		list[#list + 1] = entry
	end
	list[#list + 1] = { region = power, set = { shape.pin and "TOPRIGHT" or "TOPLEFT", slot, shape.pin and "BOTTOMRIGHT" or "BOTTOMLEFT", 0, -spec.d }, w = spec.pw, h = spec.ph }
	for _, entry in ipairs(list) do
		if entry.w ~= nil then
			entry.w, entry.h = math.max(1, entry.w), math.max(1, entry.h)
		end
	end
	return list
end

local function Holds(entry)
	if entry.w ~= nil then
		local w, h = Size(entry.region)
		if w == nil or math.abs(w - entry.w) > NEAR or math.abs(h - entry.h) > NEAR then
			return false
		end
	end
	local want = entry.add or entry.set
	if want == nil then
		return true
	end
	local have = Points(entry.region)
	if have == nil or (entry.set ~= nil and #have ~= 1) then
		return false
	end
	for _, p in ipairs(have) do
		if p[1] == want[1] and rawequal(p[2], want[2]) and p[3] == want[3] and math.abs(p[4] - want[4]) < NEAR and math.abs(p[5] - want[5]) < NEAR then
			return true
		end
	end
	return false
end

local function Sure(done)
	if not done then
		error("refused", 0)
	end
end

local function Place(region, set)
	Sure(ns.SecurePoint(region, set[1], set[2] or region:GetParent(), set[3], set[4], set[5]))
end

local function Put(list)
	for _, entry in ipairs(list) do
		local region, set = entry.region, entry.set or entry.add
		if entry.set ~= nil then
			Sure(ns.SecureClear(region))
		end
		if set ~= nil then
			Place(region, set)
		end
		if entry.w ~= nil then
			Sure(ns.SecureSize(region, entry.w, entry.h))
		end
	end
end

local function Reach(rec)
	local home, frame = rec.sizeHome, rec.frame
	if home == nil or not home.hit then
		return
	end
	local frameLeft, frameBottom, frameRight, frameTop = Edges(frame)
	local ok, scale = pcall(frame.GetEffectiveScale, frame)
	if frameLeft == nil or not ok or not ns.Finite(scale) or scale <= 0 then
		return
	end
	local box, health, power = Parts(rec)
	local left, bottom, right, top
	for _, region in ipairs({ box or false, not SHAPE[rec.kind].pin and health or false, power or false }) do
		if region then
			local l, b, r, t = Edges(region)
			if l ~= nil then
				left, bottom, right, top = math.min(left or l, l), math.min(bottom or b, b), math.max(right or r, r), math.max(top or t, t)
			end
		end
	end
	if left == nil then
		return
	end
	local hit = home.hit
	local want = { math.min(hit[1], (left - frameLeft) / scale), math.min(hit[2], (frameRight - right) / scale), math.min(hit[3], (frameTop - top) / scale),
		math.min(hit[4], (bottom - frameBottom) / scale) }
	local now, same = Insets(frame), true
	for index = 1, 4 do
		same = same and now ~= nil and math.abs(now[index] - want[index]) < NEAR
	end
	if not same then
		frame:SetHitRectInsets(want[1], want[2], want[3], want[4])
	end
end

local function Back(region, was, moved)
	if region == nil or not was then
		return
	end
	if moved then
		Sure(ns.SecureClear(region))
		for _, p in ipairs(was.points) do
			Place(region, p)
		end
	end
	Sure(ns.SecureSize(region, was.w, was.h))
end

local function Restore(rec)
	local home = rec.sizeHome
	rec.sizeHome, rec.sized = nil, nil
	if home == nil then
		return
	end
	local box, health, power = Parts(rec)
	local shape = SHAPE[rec.kind]
	Back(box, home.box, shape.pin)
	Back(health, home.health, shape.top)
	Back(power, home.power, true)
	if home.hit then
		rec.frame:SetHitRectInsets(home.hit[1], home.hit[2], home.hit[3], home.hit[4])
	end
end

local function Say(rec, text)
	if rec.sizeNote == text then
		return
	end
	rec.sizeNote = text
	for _, line in pairs(NOTE) do
		local any = false
		for _, other in pairs(X.records) do
			any = any or other.sizeNote == line
		end
		if any then
			ns.Note(KEY, line)
		else
			ns.ClearNote(KEY, line)
		end
	end
end

local function Queue(rec)
	if rec.sizeQueued then
		return
	end
	rec.sizeQueued = true
	ns.OutOfCombat(function()
		rec.sizeQueued = nil
		X.run(X.labels[rec.kind], X.apply, rec)
	end)
end

local function Key(spec)
	return ("%.2f:%.2f:%.2f:%.2f:%.2f:%.3f"):format(spec.w, spec.h, spec.pw, spec.ph, spec.row, spec.d)
end

local function Rehome(old, now)
	for part, fields in pairs(KEEP) do
		if type(old[part]) == "table" and type(now[part]) == "table" then
			for _, field in ipairs(fields) do
				now[part][field] = old[part][field]
			end
		end
	end
	now.hit = old.hit
	return now
end

local function Rearted(frame)
	local rec = X.known(frame)
	if rec == nil or rec.sized == nil then
		return
	end
	local old, now = rec.sizeHome, Capture(rec)
	if old ~= nil and now ~= nil then
		rec.sizeHome = Rehome(old, now)
	end
	if InCombatLockdown() then
		Queue(rec)
	else
		X.run(PART, Fit, rec)
	end
end

local function Follow(rec)
	if rec.kind ~= "party" or rec.sizeFollowed then
		return
	end
	rec.sizeFollowed = true
	for _, method in ipairs(ART) do
		ns.Follow(rec.frame, method, Rearted)
	end
end

local function Drop(rec)
	if rec.sizeHome == nil then
		rec.sized = nil
		return
	end
	if InCombatLockdown() then
		Queue(rec)
		return
	end
	if not pcall(Restore, rec) then
		rec.sizeHome, rec.sized = nil, nil
		Say(rec, NOTE.refused)
		return
	end
	Say(rec, nil)
end

function Fit(rec)
	if SHAPE[rec.kind] == nil then
		return
	end
	local spec = Wanted(rec)
	if spec == nil then
		Drop(rec)
		return
	end
	if InCombatLockdown() then
		Queue(rec)
		return
	end
	spec.key = Key(spec)
	if rec.sizeHome == nil then
		if rec.kind == "party" and rec.home ~= nil and type(X.partyUndo) == "function" then
			X.partyUndo(rec)
		end
		rec.sizeHome = Capture(rec)
		if rec.sizeHome == nil then
			rec.sized = nil
			Say(rec, NOTE.unread)
			return
		end
	end
	local list = Plan(rec, rec.sizeHome, spec)
	if list == nil then
		pcall(Restore, rec)
		Say(rec, NOTE.unread)
		return
	end
	local holds = true
	for _, entry in ipairs(list) do
		holds = holds and Holds(entry)
	end
	if not holds and not pcall(Put, list) then
		if not pcall(Restore, rec) then
			rec.sizeHome, rec.sized = nil, nil
		end
		Say(rec, NOTE.refused)
		return
	end
	if rec.sized == nil or rec.sized.key ~= spec.key then
		rec.sized = spec
	end
	pcall(Reach, rec)
	Say(rec, nil)
	Follow(rec)
end

local function Check(rec)
	if SHAPE[rec.kind] == nil or not rec.made or not InCombatLockdown() then
		return
	end
	local spec = Wanted(rec)
	if spec == nil then
		if rec.sizeHome ~= nil then
			X.tell(TELL)
			Queue(rec)
		end
		return
	end
	if rec.sized == nil and rec.sizeNote ~= nil then
		return
	end
	if rec.sized == nil or rec.sized.key ~= Key(spec) then
		X.tell(TELL)
		Queue(rec)
		return
	end
	local list = rec.sizeHome and Plan(rec, rec.sizeHome, spec)
	for _, entry in ipairs(list or {}) do
		if not Holds(entry) then
			Queue(rec)
			return
		end
	end
end

local function First(kind)
	local found
	for _, rec in pairs(X.records) do
		if rec.kind == kind and rec.made and (found == nil or (found.sized == nil and rec.sized ~= nil)) then
			found = rec
		end
	end
	return found
end

local function Number(value)
	return ("%g"):format(math.floor(value * 10 + 0.5) / 10)
end

ns.AddStatus(KEY, function()
	if not ns.Enabled(KEY) or ns.IsStopped(KEY) then
		return {}
	end
	local lines = {}
	for _, kind in ipairs(ORDER) do
		local from = X.follows(kind)
		if from ~= kind and X.opt(kind) == true then
			lines[#lines + 1] = ("%s: follows the %s"):format(LABEL[kind], LABEL[from]:lower())
		end
		local rec = First(kind)
		local spec = rec ~= nil and Wanted(rec) or nil
		if rec ~= nil and spec ~= nil then
			local sized = rec.sized
			if rec.sizeQueued then
				lines[#lines + 1] = ("%s sizes: wait for the end of the fight"):format(LABEL[kind])
			elseif sized == nil then
				lines[#lines + 1] = ("%s sizes: the game's, as the frame could not take its own"):format(LABEL[kind])
			else
				local text = ("%s sizes: health bar %s x %s, power bar %s x %s"):format(LABEL[kind], Number(sized.w), Number(sized.h), Number(sized.pw), Number(sized.ph))
				if X.rowOn(rec) then
					text = text .. (", name row %s"):format(Number(sized.row))
				end
				lines[#lines + 1] = text
			end
		end
	end
	return lines
end)

table.insert(X.before.layout, 1, { part = PART, fn = Fit })
table.insert(X.after.apply, { part = PART, fn = Check })
