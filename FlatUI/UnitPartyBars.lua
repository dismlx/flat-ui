local ADDON_NAME, ns = ...

local X = ns.UnitFrameExtra
local KEY = "unitframes"
local PART = "Party bars"
local PAD, NAME_SHARE, NAME_H = 4, 0.6, 12
local NEEDED = { "boxX", "boxY", "boxW", "boxH", "barX", "barY", "barW", "barH", "manaX", "manaY", "manaW", "manaH", "nameX", "nameY", "nameW", "nameH", "nameParent" }
local KEEP = { "boxH", "barX", "barY", "barW", "barH", "manaH", "nameParent" }
local METHODS = { "ToPlayerArt", "ToCharacterStyleArt", "ToVehicleArt" }
local NOTE = "Unit frames: the layout of a party frame could not be read, so its health bar keeps the game's size."
local FOLLOW = {}
local FAILED = setmetatable({}, { __mode = "k" })

local function Opt(key)
	return ns.Get(KEY .. "." .. key)
end

local function Point(region, relative)
	local ok, count = pcall(region.GetNumPoints, region)
	if not ok or not ns.Finite(count) or count ~= 1 then
		return nil
	end
	local got, point, to, toPoint, x, y = pcall(region.GetPoint, region, 1)
	if not got or not X.plain(point) or point ~= "TOPLEFT" or not X.plain(toPoint) or toPoint ~= "TOPLEFT" then
		return nil
	end
	if type(to) ~= "table" or ns.IsSecret(to) or not ns.Finite(x) or not ns.Finite(y) or (relative ~= nil and not rawequal(to, relative)) then
		return nil
	end
	return to, x, y
end

local function Size(region)
	local ok, w, h = pcall(region.GetSize, region)
	if ok and ns.Finite(w) and ns.Finite(h) and w > 0 and h > 0 then
		return w, h
	end
	return nil
end

local function NameSize(name)
	local ok, w, h = pcall(name.GetSize, name)
	if not ok or not ns.Finite(w) or w <= 0 then
		return nil
	end
	if not ns.Finite(h) or h <= 0 then
		h = NAME_H
	end
	return w, h
end

local function MaskHome(mask, relative)
	if mask == nil then
		return false
	end
	local to, x, y = Point(mask, relative)
	local w, h = Size(mask)
	if to == nil or w == nil then
		return false
	end
	return { to = to, x = x, y = y, w = w, h = h }
end

local function Capture(rec, old)
	local frame, parts = rec.frame, rec.parts
	local box, bar, mana, name = parts.textBox, parts.health, parts.power, parts.nameText
	if box == nil or bar == nil or mana == nil or name == nil then
		return nil
	end
	local h, _ = {}, nil
	_, h.boxX, h.boxY = Point(box, frame)
	h.boxW, h.boxH = Size(box)
	_, h.barX, h.barY = Point(bar, box)
	h.barW, h.barH = Size(bar)
	_, h.manaX, h.manaY = Point(mana, frame)
	h.manaW, h.manaH = Size(mana)
	_, h.nameX, h.nameY = Point(name, frame)
	h.nameW, h.nameH = NameSize(name)
	local ok, parent = pcall(name.GetParent, name)
	h.nameParent = ok and type(parent) == "table" and not ns.IsSecret(parent) and parent or nil
	for _, key in ipairs(old and KEEP or {}) do
		h[key] = old[key]
	end
	for _, key in ipairs(NEEDED) do
		if h[key] == nil then
			return nil
		end
	end
	h.mask = MaskHome(parts.healthMask)
	h.manaMask = MaskHome(parts.powerMask, frame)
	return h
end

local function Inset(rec)
	local t = ns.Pixels(rec.frame, ns.Get("general.thickness"))
	if X.wantJoined(rec) then
		return t + X.gap(rec)
	end
	return t
end

local function OwnText(rec)
	local entry = rec.byRole and rec.byRole.health
	return entry ~= nil and X.textMode ~= nil and X.textMode(rec, entry, true) ~= "game"
end

local function Wanted(rec)
	if rec.kind ~= "party" or not rec.made or rec.parts.textBox == nil or ns.PartStopped(KEY, PART) or not X.active(rec)
		or (X.sizesOn ~= nil and X.sizesOn(rec) == true) then
		return nil
	end
	local down = X.powerHidden ~= nil and X.powerHidden(rec) == true
	local _, none = X.pictureMode(rec)
	local left = none == true and rec.pic ~= nil and Opt("squarePortrait") == true
	if not down and not left then
		return nil
	end
	return { down = down, left = left, up = down and not X.rowOn(rec) and OwnText(rec), inset = left and Inset(rec) or 0 }
end

local function Key(mode)
	if mode == nil then
		return "none"
	end
	return ("%s:%s:%s:%.3f"):format(tostring(mode.down), tostring(mode.left), tostring(mode.up), mode.inset)
end

function X.barsKey(rec)
	if rec.kind ~= "party" then
		return "none"
	end
	return Key(Wanted(rec))
end

local function Shape(home, mode)
	local left = mode.left and mode.inset or home.boxX
	local top = mode.up and home.nameY or home.boxY
	local bottom = home.boxY - home.barH
	if mode.down then
		bottom = math.min(bottom, home.manaY - home.manaH)
	end
	return left, top, math.max(1, home.boxX + home.boxW - left), math.max(1, top - bottom)
end

local function Scale(region, home, x, y, sx, sy)
	if region == nil or not home then
		return
	end
	region:SetPoint("TOPLEFT", home.to, "TOPLEFT", x, y)
	region:SetSize(home.w * sx, home.h * sy)
end

local function ManaAt(rec, home, left)
	local mana, mask = rec.parts.power, home.manaMask
	local width = home.manaX + home.manaW - left
	mana:SetPoint("TOPLEFT", rec.frame, "TOPLEFT", left, home.manaY)
	mana:SetSize(math.max(1, width), home.manaH)
	if mask then
		local sx = math.max(1, width) / home.manaW
		Scale(rec.parts.powerMask, mask, left + (mask.x - home.manaX) * sx, mask.y, sx, 1)
	end
end

local function Holder(rec)
	local holder = rec.nameHolder
	if holder == nil then
		local level = X.ask(rec.parts.health, "GetFrameLevel")
		holder = X.frame(rec.frame, X.number(level) and level + 2 or nil)
		holder:SetAllPoints(rec.frame)
		rec.nameHolder = holder
	end
	return holder
end

local function NameAt(rec, parent, x, y, width)
	local name = rec.parts.nameText
	local ok, now = pcall(name.GetParent, name)
	if parent ~= nil and not (ok and rawequal(now, parent)) then
		pcall(name.SetParent, name, parent)
	end
	name:SetPoint("TOPLEFT", rec.frame, "TOPLEFT", x, y)
	name:SetWidth(math.max(1, width))
end

local function Name(rec, home, mode, left, top, w, h)
	if mode.up then
		NameAt(rec, Holder(rec), left + PAD, top - (h - home.nameH) / 2, (w - 2 * PAD) * NAME_SHARE)
		rec.nameInBar = true
		return
	end
	rec.nameInBar = nil
	local shift = mode.left and home.boxX - left or 0
	NameAt(rec, home.nameParent, home.nameX - shift, home.nameY, home.nameW + shift)
end

local function BarAt(rec, home, w, h, fill)
	local bar, box = rec.parts.health, rec.parts.textBox
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", box, "TOPLEFT", home.barX, home.barY)
	if fill then
		bar:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", home.barX, home.barY)
	end
	bar:SetSize(w, h)
end

local function Stretch(rec, home, mode)
	local frame, parts = rec.frame, rec.parts
	local left, top, w, h = Shape(home, mode)
	parts.textBox:SetPoint("TOPLEFT", frame, "TOPLEFT", left, top)
	parts.textBox:SetSize(w, h)
	BarAt(rec, home, w, h, true)
	local mask = home.mask
	if mask then
		local sx, sy = w / home.boxW, h / home.barH
		Scale(parts.healthMask, mask, mask.x * sx, mask.y * sy, sx, sy)
	end
	ManaAt(rec, home, mode.left and not mode.down and left or home.manaX)
	Name(rec, home, mode, left, top, w, h)
end

local function Undo(rec)
	local home = rec.home
	rec.nameInBar = nil
	if home == nil then
		return
	end
	local frame, parts = rec.frame, rec.parts
	parts.textBox:SetPoint("TOPLEFT", frame, "TOPLEFT", home.boxX, home.boxY)
	parts.textBox:SetSize(home.boxW, home.boxH)
	BarAt(rec, home, home.barW, home.barH, false)
	if home.mask then
		Scale(parts.healthMask, home.mask, home.mask.x, home.mask.y, 1, 1)
	end
	ManaAt(rec, home, home.manaX)
	NameAt(rec, home.nameParent, home.nameX, home.nameY, home.nameW)
	rec.home = nil
end

local function Follow(rec)
	if rec.barsFollowed then
		return
	end
	rec.barsFollowed = true
	for method, fn in pairs(FOLLOW) do
		ns.Follow(rec.frame, method, fn)
	end
end

local function Failed(rec, failed)
	FAILED[rec] = failed or nil
	if failed then
		ns.Note(KEY, NOTE)
	elseif next(FAILED) == nil then
		ns.ClearNote(KEY, NOTE)
	end
end

function X.partyUndo(rec)
	Undo(rec)
	rec.barsAt = nil
	Failed(rec, false)
end

local Fit

local function Queue(rec)
	if rec.barsQueued then
		return
	end
	rec.barsQueued = true
	ns.OutOfCombat(function()
		rec.barsQueued = nil
		X.run(PART, Fit, rec)
	end)
end

function Fit(rec)
	if rec.kind ~= "party" then
		return
	end
	local mode = Wanted(rec)
	local key = Key(mode)
	if key == (rec.barsAt or "none") and (mode ~= nil or rec.home == nil) and not FAILED[rec] then
		return
	end
	if InCombatLockdown() then
		Queue(rec)
		return
	end
	if mode == nil then
		Undo(rec)
		rec.barsAt = nil
		Failed(rec, false)
		return
	end
	rec.home = rec.home or Capture(rec)
	if rec.home == nil then
		Undo(rec)
		rec.barsAt = nil
		Failed(rec, true)
		return
	end
	Failed(rec, false)
	Follow(rec)
	Stretch(rec, rec.home, mode)
	rec.barsAt = key
end

local function Rehome(rec)
	local old = rec.home
	if old == nil then
		return
	end
	rec.home = Capture(rec, old) or old
	rec.barsAt = "again"
	if InCombatLockdown() then
		Queue(rec)
	else
		Fit(rec)
	end
end

for _, method in ipairs(METHODS) do
	FOLLOW[method] = function(frame)
		local rec = X.known(frame)
		if rec ~= nil and rec.kind == "party" then
			X.run(PART, Rehome, rec)
		end
	end
end

table.insert(X.before.layout, { part = PART, fn = Fit })
