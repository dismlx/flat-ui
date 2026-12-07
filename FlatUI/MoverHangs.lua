local _, ns = ...

local H = { derived = {}, from = {}, last = {}, rev = 0, inputs = {}, size = -1, count = 0, stamp = 0, marks = {}, entries = {}, moves = {}, ring = 0,
	told = {}, still = 0 }
ns.MoverHangs = H

local KEY = "movers"
local TOLERANCE = 0.5
local EVERY = 0.5
local MIN = 4
local DEPTH = 16
local LIMIT = 4000
local BURST = 6
local WINDOW = 3
local QUIET = 2
local NEAR = 0.05
local UNITS = { PlayerFrame = true, TargetFrame = true, FocusFrame = true, PetFrame = true }
local FIXED = { FlatUIBarBlock = "fixed", FlatUIBarBlock2 = "fixed", FlatUIBarBlock3 = "fixed", FlatUIXpBar = "fixed", PetFrame = "game" }
local POINTS = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true, BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }
local EDGES = { x = { left = 0, centre = 0.5, right = 1 }, y = { bottom = 0, middle = 0.5, top = 1 } }
local SIDES = { above = "x", below = "x", left = "y", right = "y" }
local PAIRS = {
	x = { "left:left", "centre:centre", "right:right", "left:right", "right:left" },
	y = { "top:top", "middle:middle", "bottom:bottom", "top:bottom", "bottom:top" },
}
local NEEDS = { "Saved", "Rect", "BoxSize", "Offsets", "RectAt", "Origin", "Describe" }
local GAME_NEEDS = { "Apply", "Kind", "Held", "Unmovable" }
local SAY = {
	self = "Flat UI: %s cannot hang on itself.",
	loop = "Flat UI: %s already hangs on %s, so they cannot hang on each other.",
	edit = "Flat UI: %s is placed by Edit Mode, so other frames can hang on it but it cannot hang on them.",
	game = "Flat UI: %s is placed by the game, so other frames can hang on it but it cannot hang on them.",
	part = "Flat UI: %s moves with its unit frame, so other frames can hang on it but it cannot hang on them.",
	fixed = "Flat UI: %s cannot hang on another frame, but other frames can hang on it.",
	unread = "Flat UI: %s cannot hang on %s just now: one of them has no size or place yet.",
	none = "Flat UI: %s does not hang on anything.",
	cycle = "Flat UI: %s hang on each other, so they stay where they are.",
	gone = "Flat UI: %s no longer hangs on %s, which is hidden, so it stays where you put it.",
	lost = "Flat UI: %s no longer hangs on %s: one of them has no size or place yet, so it stays where you put it.",
}
local ALIGNS = {}
for side, axis in pairs(SIDES) do
	ALIGNS[side] = {}
	for own, fo in pairs(EDGES[axis]) do
		for their, ft in pairs(EDGES[axis]) do
			ALIGNS[side][own .. ":" .. their] = { fo, ft }
		end
	end
end

local function Kit()
	local kit = ns.MoverKit
	if type(kit) ~= "table" or type(kit.BY_NAME) ~= "table" then
		return nil
	end
	for _, field in ipairs(NEEDS) do
		if type(kit[field]) ~= "function" then
			return nil
		end
	end
	return kit
end

local function Moves(kit)
	for _, field in ipairs(GAME_NEEDS) do
		if type(kit[field]) ~= "function" then
			return false
		end
	end
	return true
end

local function Now()
	if type(GetTime) ~= "function" then
		return nil
	end
	local ok, now = pcall(GetTime)
	if ok and ns.Finite(now) then
		return now
	end
	return nil
end

local function Fighting()
	if type(InCombatLockdown) ~= "function" then
		return false
	end
	local ok, fighting = pcall(InCombatLockdown)
	return not ok or ns.IsSecret(fighting) or fighting == true
end

local function EditOpen()
	return type(ns.EditModeOpen) == "function" and ns.EditModeOpen() == true
end

local function On()
	return type(ns.MoverHoldGates) == "function" and ns.MoverHoldGates() == true
end

local function Active()
	return On() and ns.Get("movers.follow") ~= false
end

local function Ready()
	return Active() and not Fighting() and not EditOpen()
end

local function Number(value)
	return ns.Finite(value) and math.abs(value) <= LIMIT
end

local function Word(value)
	return type(value) == "string" and not ns.IsSecret(value) and value ~= ""
end

local function Tenth(value)
	return math.floor(value * 10 + 0.5) / 10
end

local function Half(value)
	return math.floor(value * 2 + 0.5) / 2
end

local function Usable(entry)
	return type(entry) == "table" and Word(entry.point) and POINTS[entry.point] == true and ns.Finite(entry.x) and ns.Finite(entry.y)
end

local function Say(text)
	if type(print) == "function" then
		print(text)
	end
end

local function Label(kit, name)
	local info = kit and kit.Describe(name)
	local label = type(info) == "table" and info.label or nil
	if Word(label) then
		return label
	end
	return tostring(name)
end

local function Join(labels)
	local count = #labels
	if count < 2 then
		return labels[1] or ""
	end
	return table.concat(labels, ", ", 1, count - 1) .. " and " .. labels[count]
end

local function Later(seconds, fn)
	return type(C_Timer) == "table" and type(C_Timer.After) == "function" and pcall(C_Timer.After, seconds, fn) or false
end

local function CanTick()
	return not H.broken and type(C_Timer) == "table" and type(C_Timer.NewTicker) == "function"
end

function H.Valid(hang)
	if type(hang) ~= "table" or ns.IsSecret(hang) then
		return false
	end
	local side, align = hang.side, hang.align
	return Word(hang.to) and Word(side) and SIDES[side] ~= nil and Word(align) and ALIGNS[side][align] ~= nil and Number(hang.gap) and Number(hang.shift)
end

function H.Copy(hang)
	if not H.Valid(hang) then
		return nil
	end
	return { to = hang.to, side = hang.side, align = hang.align, gap = hang.gap, shift = hang.shift }
end

function H.Same(a, b)
	local first, second = H.Valid(a) and a or nil, H.Valid(b) and b or nil
	if first == nil or second == nil then
		return first == nil and second == nil
	end
	return first.to == second.to and first.side == second.side and first.align == second.align and math.abs(first.gap - second.gap) <= NEAR
		and math.abs(first.shift - second.shift) <= NEAR
end

function H.Text(hang)
	if not H.Valid(hang) then
		return ""
	end
	return ("%s,%s,%s,%.1f,%.1f"):format(hang.to, hang.side, hang.align, Tenth(hang.gap), Tenth(hang.shift))
end

function H.From(text)
	if not Word(text) then
		return nil
	end
	local to, side, align, gap, shift = text:match("^%s*([^,%s]+)%s*,%s*([^,%s]+)%s*,%s*([^,%s]+)%s*,%s*([^,%s]+)%s*,%s*([^,%s]+)%s*$")
	if not to then
		return nil
	end
	return H.Copy({ to = to, side = side, align = align, gap = tonumber(gap), shift = tonumber(shift) })
end

local function Frame(kit, name)
	local frame
	if type(kit.Frame) == "function" then
		frame = kit.Frame(name)
	else
		frame = _G[name]
	end
	if frame == nil or ns.Forbidden(frame) then
		return nil
	end
	return frame
end

local function Ask(call, ...)
	if type(call) ~= "function" then
		return nil
	end
	local ok, l, b, w, h = pcall(call, ...)
	if ok and ns.Finite(l) and ns.Finite(b) and ns.Finite(w) and ns.Finite(h) and w >= 0 and h >= 0 then
		return l, b, w, h
	end
	return nil
end

local function Drawn(name)
	return Ask(ns.UnitFrameDrawn, name)
end

local function Gate(info)
	if not info.gate then
		return true
	end
	local call = ns[info.gate]
	if type(call) ~= "function" then
		return false
	end
	local ok, shown = pcall(call)
	return ok and not ns.IsSecret(shown) and shown ~= nil and shown ~= false
end

local function Seen(name, w, h)
	local seen = H.last[name]
	if seen == nil then
		seen = {}
		H.last[name] = seen
	end
	seen[1], seen[2] = w, h
end

local function Shifted(pass, name, l, b)
	local dx = pass and pass.dx[name]
	if dx then
		return l + dx, b + pass.dy[name]
	end
	return l, b
end

local function Entry(kit, name)
	local saved = kit.Saved()
	local entry = type(saved) == "table" and saved[name] or nil
	return type(entry) == "table" and entry or nil
end

local function Current(name, entry)
	local derived = H.derived[name]
	if derived ~= nil and entry ~= nil and rawequal(H.from[name], entry) then
		return derived
	end
	return entry
end

local function Clear()
	for name in pairs(H.derived) do
		H.derived[name] = nil
	end
	for name in pairs(H.from) do
		H.from[name] = nil
	end
end

local function PlayerScale(kit)
	local entry = Entry(kit, "PlayerFrame")
	local scale = entry and entry.scale
	return ns.Finite(scale) and scale or 1
end

local function Character()
	local char = type(ns.Character) == "function" and ns.Character() or nil
	return type(char) == "table" and not ns.IsSecret(char) and char or nil
end

local function Home()
	local char = Character()
	local home = char and char.petHome
	if type(home) == "table" and Number(home.x) and Number(home.y) and Number(home.w) and Number(home.h) and ns.Finite(home.scale) then
		return home
	end
	return nil
end

local function Remember(x, y, w, h, scale)
	local char = Character()
	if not (char and Number(x) and Number(y) and Number(w) and Number(h)) then
		return
	end
	local home = char.petHome
	if type(home) ~= "table" then
		home = {}
		char.petHome = home
	end
	home.x, home.y, home.w, home.h, home.scale = Tenth(x), Tenth(y), Tenth(w), Tenth(h), scale
end

local function OwnBox(kit, name, info)
	if not Gate(info) then
		return "absent"
	end
	local frame = Frame(kit, name)
	if frame then
		local l, b, w, h = kit.Rect(frame)
		if l and w >= MIN and h >= MIN then
			Seen(name, w, h)
			return "known", l, b, w, h
		end
	end
	if type(ns.MoverSpot) == "function" then
		local l, b = ns.MoverSpot(name, "BOTTOMLEFT")
		local w, h = kit.BoxSize(info)
		if ns.Finite(l) and ns.Finite(b) and ns.Finite(w) and ns.Finite(h) then
			return "known", l, b, w, h
		end
	end
	return "unknown"
end

local function PetBox(kit, pass)
	local player = Frame(kit, "PlayerFrame")
	local pl, pb, pw
	if player then
		pl, pb, pw = kit.Rect(player)
	end
	local scale = PlayerScale(kit)
	local l, b, w, h = Drawn("PetFrame")
	if l then
		if pass and pl then
			Remember(l - (pl + pw / 2), b - pb, w, h, scale)
		end
		l, b = Shifted(pass, "PlayerFrame", l, b)
		return "known", l, b, w, h
	end
	local home = Home()
	if home and pl and math.abs(home.scale - scale) < 0.001 then
		pl, pb = Shifted(pass, "PlayerFrame", pl, pb)
		return "known", pl + pw / 2 + home.x, pb + home.y, home.w, home.h
	end
	return "unknown"
end

local function Measure(kit, name)
	if name == "FlatUIBarBlock" or UNITS[name] then
		local l, b, w, h
		if name == "FlatUIBarBlock" then
			l, b, w, h = Ask(ns.MainBlockRows)
		else
			l, b, w, h = Drawn(name)
		end
		if l then
			return "known", l, b, w, h
		end
		return "unknown"
	end
	local info = kit.BY_NAME[name]
	if info and info.own then
		return OwnBox(kit, name, info)
	elseif info and info.part then
		local parts = ns.MoverParts
		local l, b, w, h = Ask(type(parts) == "table" and parts.Rect or nil, name)
		if l then
			return "known", l, b, w, h
		end
		return "unknown"
	end
	local frame = Frame(kit, name)
	if not frame then
		return "absent"
	end
	local l, b, w, h = kit.Rect(frame)
	if l then
		Seen(name, w, h)
		return "known", l, b, w, h
	end
	local seen = H.last[name]
	local entry = Current(name, Entry(kit, name))
	if seen and Usable(entry) then
		l, b = kit.RectAt(entry.point, entry.x, entry.y, seen[1], seen[2])
		if l then
			return "known", l, b, seen[1], seen[2]
		end
	end
	return "unknown"
end

local function Box(kit, name, pass)
	if name == "PetFrame" then
		return PetBox(kit, pass)
	end
	local state, l, b, w, h = Measure(kit, name)
	if state ~= "known" then
		return state
	end
	l, b = Shifted(pass, name, l, b)
	return "known", l, b, w, h
end

local function Size(kit, name, info)
	local seen = H.last[name]
	if seen then
		return seen[1], seen[2]
	end
	if info and info.own then
		local w, h = kit.BoxSize(info)
		if ns.Finite(w) and ns.Finite(h) then
			return w, h
		end
	end
	return nil
end

local function Place(hang, tl, tb, tw, th, w, h, slot)
	local pair = ALIGNS[hang.side][hang.align]
	local fo, ft = pair[1], pair[2]
	local side, gap, shift = hang.side, hang.gap, hang.shift
	local l, b
	if SIDES[side] == "x" then
		l = tl + tw * ft + shift - w * fo
		if side == "above" then
			b = slot and tb or tb + th + gap
		else
			b = (slot and tb + th or tb - gap) - h
		end
	else
		b = tb + th * ft + shift - h * fo
		if side == "right" then
			l = slot and tl or tl + tw + gap
		else
			l = (slot and tl + tw or tl - gap) - w
		end
	end
	return l, b
end

local function Gaps(side, align, l, b, w, h, tl, tb, tw, th)
	local pair = ALIGNS[side][align]
	local fo, ft = pair[1], pair[2]
	local gap, shift
	if side == "above" then
		gap = b - (tb + th)
	elseif side == "below" then
		gap = tb - (b + h)
	elseif side == "right" then
		gap = l - (tl + tw)
	else
		gap = tl - (l + w)
	end
	if SIDES[side] == "x" then
		shift = (l + w * fo) - (tl + tw * ft)
	else
		shift = (b + h * fo) - (tb + th * ft)
	end
	return gap, shift
end

local WouldBe

local function Anchor(kit, name, pass, depth)
	local state, l, b, w, h = Box(kit, name, pass)
	if state == "known" then
		return l, b, w, h, false
	elseif state == "absent" then
		l, b, w, h = WouldBe(kit, name, pass, depth + 1)
		if l then
			return l, b, w, h, true
		end
	end
	return nil
end

function WouldBe(kit, name, pass, depth)
	if depth > DEPTH then
		return nil
	end
	local info = kit.BY_NAME[name]
	local w, h = Size(kit, name, info)
	if not w then
		return nil
	end
	local entry = Entry(kit, name)
	local hang = entry and entry.hang
	if H.Valid(hang) and hang.to ~= name then
		local tl, tb, tw, th, slot = Anchor(kit, hang.to, pass, depth)
		if not tl then
			return nil
		end
		local l, b = Place(hang, tl, tb, tw, th, w, h, slot)
		return l, b, w, h
	end
	entry = Current(name, entry)
	if info and info.own then
		local ox, oy = kit.Origin(info)
		if not ox then
			return nil
		end
		if Usable(entry) then
			return kit.RectAt(entry.point, entry.x + ox, entry.y + oy, w, h)
		elseif POINTS[info.point] and ns.Finite(info.x) and ns.Finite(info.y) then
			return kit.RectAt(info.point, info.x + ox, info.y + oy, w, h)
		end
		return nil
	end
	if Usable(entry) then
		return kit.RectAt(entry.point, entry.x, entry.y, w, h)
	end
	return nil
end

local function DepBox(kit, name, info, entry)
	if info and info.own then
		local w, h = kit.BoxSize(info)
		local ox, oy = kit.Origin(info)
		if not (ox and ns.Finite(w) and ns.Finite(h)) then
			return nil
		end
		if Usable(entry) then
			return kit.RectAt(entry.point, entry.x + ox, entry.y + oy, w, h)
		end
		if type(ns.MoverSpot) == "function" then
			local l, b = ns.MoverSpot(name, "BOTTOMLEFT")
			if ns.Finite(l) and ns.Finite(b) then
				return l, b, w, h
			end
		end
		return nil
	end
	local frame = Frame(kit, name)
	if not frame then
		return nil
	end
	local fl, fb, fw, fh = kit.Rect(frame)
	if not fl then
		return nil
	end
	if UNITS[name] then
		local dl, db, dw, dh = Drawn(name)
		if not dl then
			return nil
		end
		return dl, db, dw, dh, dl - fl, db - fb, fw, fh
	end
	return fl, fb, fw, fh
end

local function AtEntry(kit, name, info, entry)
	if not Usable(entry) then
		return nil
	end
	if info and info.own then
		return DepBox(kit, name, info, entry)
	end
	local l, b, w, h, il, ib, fw, fh = DepBox(kit, name, info, nil)
	if not l then
		return nil
	end
	if il then
		local x, y = kit.RectAt(entry.point, entry.x, entry.y, fw, fh)
		if not x then
			return nil
		end
		return x + il, y + ib, w, h, il, ib, fw, fh
	end
	local x, y = kit.RectAt(entry.point, entry.x, entry.y, w, h)
	if not x then
		return nil
	end
	return x, y, w, h
end

local function ToSpot(kit, info, point, l, b, w, h, il, ib, fw, fh)
	if il then
		return kit.Offsets(point, l - il, b - ib, fw, fh)
	end
	local x, y = kit.Offsets(point, l, b, w, h)
	if not x then
		return nil
	end
	if info and info.own then
		local ox, oy = kit.Origin(info)
		if not ox then
			return nil
		end
		return x - ox, y - oy
	end
	return x, y
end

local function BaseOf(frame)
	return frame.SetPointBase
end

local function Systemic(info, frame)
	if info and info.system then
		return true
	end
	local ok, base = pcall(BaseOf, frame)
	return ok and base ~= nil
end

local function Claimed(name)
	if type(ns.BarBlockClaims) ~= "function" then
		return false
	end
	local ok, claimed = pcall(ns.BarBlockClaims, name)
	return ok and claimed == true
end

local function Fixed(kit, name, entry)
	if FIXED[name] then
		return FIXED[name]
	end
	local info = kit.BY_NAME[name]
	if info and info.own then
		return not Gate(info) and "off" or nil
	elseif info and info.part then
		return "part"
	elseif (info and info.kind == "window") or (type(entry) == "table" and entry.kind == "window") then
		return "game"
	elseif not Moves(kit) then
		return "game"
	end
	local frame = Frame(kit, name)
	if not frame then
		return "missing"
	end
	if kit.Kind(name, frame) == "layout" or (ns.Get("movers.systems") ~= true and Systemic(info, frame)) then
		return "edit"
	end
	if kit.Held(name) or Claimed(name) then
		return "held"
	end
	if kit.Unmovable(name, frame) then
		return "game"
	end
	return nil
end

local function Reaches(saved, from, name)
	local at = from
	for _ = 1, DEPTH + 1 do
		local entry = saved[at]
		if type(entry) == "table" and H.Valid(entry.hang) then
			at = entry.hang.to
		elseif at == "PetFrame" then
			at = "PlayerFrame"
		else
			return false
		end
		if at == name then
			return true
		end
	end
	return false
end

local function Above(hung, at)
	if hung[at] ~= nil then
		return hung[at]
	elseif at == "PetFrame" and hung.PlayerFrame ~= nil then
		return "PlayerFrame"
	end
	return nil
end

local function Report(kit, hung, loops)
	local names, done = {}, {}
	for name in pairs(loops) do
		names[#names + 1] = name
	end
	table.sort(names)
	for _, name in ipairs(names) do
		if not done[name] then
			local members, at = {}, name
			repeat
				members[#members + 1] = at
				done[at] = true
				at = Above(hung, at)
			until at == nil or done[at]
			table.sort(members)
			local key = table.concat(members, ",")
			if not H.told[key] then
				H.told[key] = true
				local labels = {}
				for index, member in ipairs(members) do
					labels[index] = Label(kit, member)
				end
				Say(SAY.cycle:format(Join(labels)))
			end
		end
	end
end

local function Order(kit, saved)
	local hung, loops, list, depth = {}, {}, {}, {}
	for name, entry in pairs(saved) do
		if type(name) == "string" and type(entry) == "table" and H.Valid(entry.hang) and entry.hang.to ~= name then
			hung[name] = entry.hang.to
		end
	end
	for name in pairs(hung) do
		local at, steps = hung[name], 1
		while at ~= nil and at ~= name and steps <= DEPTH do
			at, steps = Above(hung, at), steps + 1
		end
		if at == name then
			loops[name] = true
		end
	end
	for name in pairs(hung) do
		if not loops[name] then
			local at, steps = hung[name], 1
			while Above(hung, at) ~= nil and not loops[at] and steps <= DEPTH do
				at, steps = Above(hung, at), steps + 1
			end
			if steps <= DEPTH then
				depth[name] = steps
				list[#list + 1] = name
			end
		end
	end
	table.sort(list, function(a, b)
		if depth[a] ~= depth[b] then
			return depth[a] < depth[b]
		end
		return a < b
	end)
	Report(kit, hung, loops)
	return list
end

local function Mark(kit, name, jobs, checked)
	local info = kit.BY_NAME[name]
	if info and info.own then
		local hook = info.changed
		if hook and not jobs.seen[hook] and Gate(info) then
			jobs.seen[hook] = true
			jobs.hooks[#jobs.hooks + 1] = hook
		end
	elseif On() and Moves(kit) and (checked or not Fixed(kit, name, Entry(kit, name))) then
		jobs.applies[#jobs.applies + 1] = name
	end
	jobs.shown[#jobs.shown + 1] = name
end

local function Jobs()
	return { hooks = {}, seen = {}, applies = {}, shown = {} }
end

local function Flush(kit, jobs)
	for _, hook in ipairs(jobs.hooks) do
		local call = ns[hook]
		if type(call) == "function" then
			ns.Try(KEY, call)
		end
	end
	for _, name in ipairs(jobs.applies) do
		kit.Apply(name)
	end
	if #jobs.shown > 0 and type(kit.IsOpen) == "function" and kit.IsOpen() == true and type(kit.ShowHandle) == "function" then
		for _, name in ipairs(jobs.shown) do
			kit.ShowHandle(name)
		end
	end
end

local function Settle(kit)
	if next(H.derived) == nil then
		return
	end
	local hooks, seen = {}, {}
	for name in pairs(H.derived) do
		local info = kit and kit.BY_NAME[name]
		local hook = info and info.own and info.changed
		if hook and not seen[hook] and Gate(info) then
			seen[hook] = true
			hooks[#hooks + 1] = hook
		end
	end
	Clear()
	for _, hook in ipairs(hooks) do
		local call = ns[hook]
		if type(call) == "function" then
			ns.Try(KEY, call)
		end
	end
end

local function Count()
	local now = Now()
	if not now then
		return
	end
	H.ring = H.ring % BURST + 1
	H.moves[H.ring] = now
	local oldest = H.moves[H.ring % BURST + 1]
	if oldest and now - oldest <= WINDOW then
		H.calm, H.still = true, now
		for index = 1, BURST do
			H.moves[index] = nil
		end
	end
end

local function Calm()
	if not H.calm then
		return false
	end
	local now = Now()
	if now == nil or now - H.still >= QUIET then
		H.calm = false
		return false
	end
	return true
end

local Solve

local function Run()
	H.queued = false
	if H.solving then
		H.dirty = true
		return
	end
	H.solving = true
	ns.Try(KEY, Solve)
	H.solving = false
end

local function Queue()
	if H.queued then
		return
	end
	H.queued = true
	if not Later(0, Run) then
		Run()
	end
end

local function Retried()
	H.retry = false
	Queue()
end

local function Retry()
	if H.ticker == nil and not H.retry then
		H.retry = Later(QUIET, Retried) and true or false
	end
end

local function Step(kit, saved, name, pass)
	local entry = saved[name]
	if Fixed(kit, name, entry) then
		pass.quiet[name] = true
		return
	end
	pass.kept[name] = true
	local current = Current(name, entry)
	if not Usable(current) then
		return
	end
	local info = kit.BY_NAME[name]
	local l, b, w, h, il, ib, fw, fh = DepBox(kit, name, info, current)
	if not l then
		return
	end
	local hang = entry.hang
	local tl, tb, tw, th, slot = Anchor(kit, hang.to, pass, 0)
	if not tl then
		return
	end
	local nl, nb = Place(hang, tl, tb, tw, th, w, h, slot)
	local x, y = ToSpot(kit, info, current.point, nl, nb, w, h, il, ib, fw, fh)
	if not (ns.Finite(x) and ns.Finite(y)) then
		return
	end
	if math.abs(x - current.x) <= TOLERANCE and math.abs(y - current.y) <= TOLERANCE then
		return
	end
	pass.dx[name], pass.dy[name] = nl - l, nb - b
	pass.new[name] = { point = current.point, x = x, y = y, scale = entry.scale, kind = entry.kind, label = entry.label, rel = entry.rel, hang = H.Copy(hang) }
	pass.order[#pass.order + 1] = name
end

local function Publish(kit, saved, pass)
	local jobs = Jobs()
	local dropped = {}
	for name in pairs(H.derived) do
		if not pass.kept[name] then
			dropped[#dropped + 1] = name
		end
	end
	table.sort(dropped)
	for _, name in ipairs(dropped) do
		H.derived[name], H.from[name] = nil, nil
		if pass.quiet[name] then
			jobs.shown[#jobs.shown + 1] = name
		else
			Mark(kit, name, jobs, false)
		end
	end
	for _, name in ipairs(pass.order) do
		H.derived[name], H.from[name] = pass.new[name], saved[name]
	end
	for _, name in ipairs(pass.order) do
		Mark(kit, name, jobs, true)
	end
	Flush(kit, jobs)
	if #pass.order > 0 then
		Count()
	end
end

function Solve()
	local kit = Kit()
	local saved = kit and kit.Saved()
	if type(saved) ~= "table" then
		return
	end
	if not rawequal(saved, H.table) then
		H.table = saved
		Clear()
	end
	if not Ready() then
		H.dirty = true
		return
	end
	if Calm() then
		H.dirty = true
		Retry()
		return
	end
	H.dirty = false
	local pass = { dx = {}, dy = {}, new = {}, order = {}, kept = {}, quiet = {} }
	for _, name in ipairs(Order(kit, saved)) do
		Step(kit, saved, name, pass)
	end
	Publish(kit, saved, pass)
end

local function Put(value)
	local count = H.count + 1
	H.count = count
	if H.inputs[count] ~= value then
		H.inputs[count] = value
		H.changed = true
	end
end

local function Sample(kit, name)
	if H.marks[name] == H.stamp then
		return
	end
	H.marks[name] = H.stamp
	local state, l, b, w, h = Box(kit, name, nil)
	if state == "known" then
		Put(1)
		Put(Half(l))
		Put(Half(b))
		Put(Half(w))
		Put(Half(h))
	else
		Put(state == "absent" and 2 or 3)
	end
end

local function Fill(kit, saved)
	H.count, H.changed, H.stamp = 0, false, H.stamp + 1
	if not rawequal(H.seen, saved) then
		H.seen, H.changed = saved, true
	end
	Put(H.rev)
	Put(EditOpen() and 1 or 0)
	for name, entry in pairs(saved) do
		if type(name) == "string" and type(entry) == "table" and H.Valid(entry.hang) and entry.hang.to ~= name then
			if not rawequal(H.entries[name], entry) then
				H.entries[name], H.changed = entry, true
			end
			Sample(kit, name)
			Sample(kit, entry.hang.to)
		end
	end
	if H.count ~= H.size then
		H.size, H.changed = H.count, true
	end
	return H.changed
end

local function Hung(saved)
	for name, entry in pairs(saved) do
		if type(entry) == "table" and H.Valid(entry.hang) and entry.hang.to ~= name then
			return true
		end
	end
	return false
end

local function Stop()
	local handle = H.ticker
	H.ticker, H.token = nil, nil
	if type(handle) == "table" and type(handle.Cancel) == "function" then
		pcall(handle.Cancel, handle)
	end
end

local function Tick()
	local kit = Kit()
	if not (kit and Active()) then
		Stop()
		Settle(kit)
		return
	end
	local saved = kit.Saved()
	if type(saved) ~= "table" or not Hung(saved) then
		Stop()
		if next(H.derived) ~= nil then
			Run()
		end
		return
	end
	if Fill(kit, saved) then
		H.still, H.dirty = Now() or H.still, true
	end
	if H.dirty and Ready() and not Calm() then
		Run()
	end
end

local function Start()
	if H.ticker ~= nil or not CanTick() then
		return
	end
	local token = {}
	local ok, handle = pcall(C_Timer.NewTicker, EVERY, function()
		if H.token == token and not ns.Try(KEY, Tick) then
			Stop()
		end
	end)
	if ok and handle ~= nil and not ns.IsSecret(handle) then
		H.ticker, H.token, H.size = handle, token, -1
	else
		H.broken = true
	end
end

local function Watch()
	local kit = Kit()
	local saved = kit and kit.Saved()
	if Active() and type(saved) == "table" and Hung(saved) then
		Start()
		return
	end
	Stop()
	if not Active() then
		Settle(kit)
	end
end

function H.Derived(name, entry)
	if entry == nil or not Active() then
		return nil
	end
	if H.ticker == nil and CanTick() then
		Watch()
	end
	local derived = H.derived[name]
	if derived ~= nil and rawequal(H.from[name], entry) then
		return derived
	end
	return nil
end

function H.Forget(name)
	if name ~= nil then
		H.derived[name], H.from[name] = nil, nil
	end
end

function H.Again()
	H.rev = H.rev + 1
	H.still = Now() or H.still
	H.dirty = true
	Watch()
	local kit = Kit()
	local saved = kit and kit.Saved()
	if next(H.derived) ~= nil or (type(saved) == "table" and Hung(saved)) then
		Queue()
	end
end

local function Lost(kit, name, to, why)
	Say(SAY[why]:format(Label(kit, name), Label(kit, to)))
	return nil
end

function H.Fit(name, entry)
	local kit = Kit()
	if not (kit and Word(name) and type(entry) == "table" and H.Valid(entry.hang)) or entry.hang.to == name then
		return nil
	end
	local hang = entry.hang
	local l, b, w, h = AtEntry(kit, name, kit.BY_NAME[name], entry)
	if not l then
		return Lost(kit, name, hang.to, "lost")
	end
	local state, tl, tb, tw, th = Box(kit, hang.to, nil)
	if state == "absent" then
		tl, tb, tw, th = WouldBe(kit, hang.to, nil, 1)
		if not tl then
			return Lost(kit, name, hang.to, "gone")
		end
		local _, shift = Gaps(hang.side, hang.align, l, b, w, h, tl, tb, tw, th)
		local kept = H.Copy({ to = hang.to, side = hang.side, align = hang.align, gap = hang.gap, shift = Tenth(shift) })
		local pl, pb
		if kept then
			pl, pb = Place(kept, tl, tb, tw, th, w, h, true)
		end
		if not (pl and math.abs(pl - l) <= TOLERANCE and math.abs(pb - b) <= TOLERANCE) then
			return Lost(kit, name, hang.to, "gone")
		end
		return kept
	elseif state ~= "known" then
		return Lost(kit, name, hang.to, "lost")
	end
	local gap, shift = Gaps(hang.side, hang.align, l, b, w, h, tl, tb, tw, th)
	return H.Copy({ to = hang.to, side = hang.side, align = hang.align, gap = Tenth(gap), shift = Tenth(shift) })
end

function H.Follows(name)
	local kit = Kit()
	if not (kit and Word(name)) then
		return false
	end
	local why = Fixed(kit, name, Entry(kit, name))
	return why == nil or why == "off"
end

local function Side(l, b, w, h, tl, tb, tw, th)
	local above, below = b - (tb + th), tb - (b + h)
	local right, left = l - (tl + tw), tl - (l + w)
	if math.max(above, below) >= math.max(right, left) then
		return above >= below and "above" or "below"
	end
	return right >= left and "right" or "left"
end

local function Third(kit, l, b, w, h)
	local sw, sh
	if type(kit.ScreenSize) == "function" then
		sw, sh = kit.ScreenSize()
	end
	if not (ns.Finite(sw) and ns.Finite(sh)) then
		return "CENTER"
	end
	local x, y = l + w / 2, b + h / 2
	local column = x < sw / 3 and "LEFT" or x > sw * 2 / 3 and "RIGHT" or ""
	local row = y < sh / 3 and "BOTTOM" or y > sh * 2 / 3 and "TOP" or ""
	if column == "" and row == "" then
		return "CENTER"
	end
	return row .. column
end

local function Refused(kit, name, to, why)
	if why == "missing" then
		return SAY.unread:format(Label(kit, name), Label(kit, to))
	end
	return (SAY[why] or SAY.edit):format(Label(kit, name))
end

function H.Attach(name, to)
	local kit = Kit()
	local saved = kit and kit.Saved()
	if type(saved) ~= "table" or not (Word(name) and Word(to)) then
		return false, nil
	end
	if name == to then
		return false, SAY.self:format(Label(kit, name))
	end
	local entry = type(saved[name]) == "table" and saved[name] or nil
	local why = Fixed(kit, name, entry)
	if why and why ~= "off" then
		return false, Refused(kit, name, to, why)
	end
	if Reaches(saved, to, name) then
		return false, SAY.loop:format(Label(kit, to), Label(kit, name))
	end
	local info = kit.BY_NAME[name]
	local current = Current(name, entry)
	local l, b, w, h, il, ib, fw, fh = DepBox(kit, name, info, current)
	local tl, tb, tw, th
	if l then
		tl, tb, tw, th = Anchor(kit, to, nil, 0)
	end
	if not tl then
		return false, SAY.unread:format(Label(kit, name), Label(kit, to))
	end
	local side = Side(l, b, w, h, tl, tb, tw, th)
	local align, best
	for _, pair in ipairs(PAIRS[SIDES[side]]) do
		local _, shift = Gaps(side, pair, l, b, w, h, tl, tb, tw, th)
		if best == nil or math.abs(shift) < best then
			align, best = pair, math.abs(shift)
		end
	end
	local gap, shift = Gaps(side, align, l, b, w, h, tl, tb, tw, th)
	local hang = H.Copy({ to = to, side = side, align = align, gap = Tenth(gap), shift = Tenth(shift) })
	local point, x, y
	if Usable(current) then
		point, x, y = current.point, current.x, current.y
	elseif info and info.own then
		point = POINTS[info.point] and info.point or "CENTER"
		x, y = ToSpot(kit, info, point, l, b, w, h)
	elseif il then
		point = Third(kit, l - il, b - ib, fw, fh)
		x, y = ToSpot(kit, info, point, l, b, w, h, il, ib, fw, fh)
	else
		point = Third(kit, l, b, w, h)
		x, y = ToSpot(kit, info, point, l, b, w, h)
	end
	if not (hang and ns.Finite(x) and ns.Finite(y)) then
		return false, SAY.unread:format(Label(kit, name), Label(kit, to))
	end
	kit.Restore(name, { point = point, x = x, y = y, scale = entry and entry.scale, kind = entry and entry.kind or info and info.kind or "hud",
		label = entry and entry.label, rel = entry and entry.rel, hang = hang })
	return true
end

function H.LetGo(name)
	local kit = Kit()
	local saved = kit and kit.Saved()
	if type(saved) ~= "table" or not Word(name) then
		return false, nil
	end
	local entry = saved[name]
	if type(entry) ~= "table" or not H.Valid(entry.hang) then
		return false, SAY.none:format(Label(kit, name))
	end
	local current = Current(name, entry)
	local copy = { point = entry.point, x = entry.x, y = entry.y, scale = entry.scale, kind = entry.kind, label = entry.label, rel = entry.rel }
	if current ~= entry and Usable(current) then
		copy.x, copy.y = current.x, current.y
	end
	H.Forget(name)
	kit.Restore(name, copy)
	return true
end

local function Slot(kit, saved, name, other, side, nl, nb, nw, nh)
	local entry = saved[other]
	local why = Fixed(kit, other, entry)
	if (why and why ~= "off") or Reaches(saved, name, other) then
		return false
	end
	local info = kit.BY_NAME[other]
	local l, b, w, h, il, ib, fw, fh = DepBox(kit, other, info, Current(other, entry))
	if not l then
		return false
	end
	if SIDES[side] == "x" then
		if l > nl + nw or nl > l + w then
			return false
		end
	elseif b > nb + nh or nb > b + h then
		return false
	end
	local old = entry.hang
	local _, shift = Gaps(side, old.align, l, b, w, h, nl, nb, nw, nh)
	local hang = H.Copy({ to = name, side = side, align = old.align, gap = old.gap, shift = Tenth(shift) })
	if not hang then
		return false
	end
	local copy = { point = entry.point, x = entry.x, y = entry.y, scale = entry.scale, kind = entry.kind, label = entry.label, rel = entry.rel, hang = hang }
	if Usable(entry) then
		local pl, pb = Place(hang, nl, nb, nw, nh, w, h, false)
		local x, y = ToSpot(kit, info, entry.point, pl, pb, w, h, il, ib, fw, fh)
		if ns.Finite(x) and ns.Finite(y) then
			copy.x, copy.y = x, y
		end
	end
	kit.Restore(other, copy)
	return true
end

function H.Insert(name, to, side)
	local kit = Kit()
	local saved = kit and kit.Saved()
	if type(saved) ~= "table" or not (Word(name) and Word(to)) or name == to then
		return 0
	end
	local own = saved[name]
	if side == nil and type(own) == "table" and H.Valid(own.hang) then
		side = own.hang.side
	end
	if not (Word(side) and SIDES[side]) then
		return 0
	end
	local state, nl, nb, nw, nh = Box(kit, name, nil)
	if state ~= "known" then
		return 0
	end
	local list = {}
	for other, entry in pairs(saved) do
		if type(other) == "string" and other ~= name and type(entry) == "table" and H.Valid(entry.hang) and entry.hang.to == to and entry.hang.side == side then
			list[#list + 1] = other
		end
	end
	table.sort(list)
	local moved = 0
	for _, other in ipairs(list) do
		if Slot(kit, saved, name, other, side, nl, nb, nw, nh) then
			moved = moved + 1
		end
	end
	return moved
end

function ns.MoverHangsChanged()
	local kit = Kit()
	if not kit then
		Clear()
		return
	end
	local names, list = {}, {}
	for name in pairs(H.derived) do
		names[name] = true
	end
	local saved = kit.Saved()
	if type(saved) == "table" then
		for name, entry in pairs(saved) do
			if type(name) == "string" and type(entry) == "table" and H.Valid(entry.hang) then
				names[name] = true
			end
		end
	end
	Clear()
	for name in pairs(names) do
		list[#list + 1] = name
	end
	table.sort(list)
	local jobs = Jobs()
	for _, name in ipairs(list) do
		Mark(kit, name, jobs, false)
	end
	Flush(kit, jobs)
	H.Again()
end

local function Wake()
	H.Again()
end

local function Woken()
	ns.Try(KEY, H.Again)
end

ns.AddEvent(KEY, "PLAYER_ENTERING_WORLD", function()
	if not Later(1, Woken) then
		H.Again()
	end
end)
ns.AddEvent(KEY, "PLAYER_REGEN_ENABLED", Wake)
ns.AddEvent(KEY, "UI_SCALE_CHANGED", Wake)
ns.AddEvent(KEY, "DISPLAY_SIZE_CHANGED", Wake)
