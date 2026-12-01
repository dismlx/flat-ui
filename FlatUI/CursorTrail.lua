local ADDON_NAME, ns = ...

local T = { FILE = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\RingFine.tga", COUNT = 6, LIFE = 0.22, STEP = 3, START = 0.5, END_SIZE = 0.7 }
local frame
local ghosts, last = {}, {}
local broken

local function Clear()
	for _, ghost in ipairs(ghosts) do
		ghost.born = nil
		ghost.art:Hide()
	end
	last.x, last.y = nil, nil
	if frame then
		frame:SetScript("OnUpdate", nil)
	end
end

local function Fail(err)
	if broken then
		return
	end
	broken = tostring(err)
	pcall(Clear)
	geterrorhandler()(err)
end

local function Age(now)
	local live = false
	for _, ghost in ipairs(ghosts) do
		if ghost.born then
			local t = (now - ghost.born) / T.LIFE
			if not ns.Finite(t) or t >= 1 or t < 0 then
				ghost.born = nil
				ghost.art:Hide()
			else
				local left = 1 - t
				ghost.art:SetAlpha(ghost.from * left * left)
				local size = ghost.size * (1 - (1 - T.END_SIZE) * t)
				ghost.art:SetSize(size, size)
				live = true
			end
		end
	end
	return live
end

local function Tick()
	local now = GetTime()
	if not ns.Finite(now) or not Age(now) then
		Clear()
	end
end

local function Step()
	local ok, err = pcall(Tick)
	if not ok then
		Fail(err)
	end
end

local function Make()
	if frame then
		return frame
	end
	frame = CreateFrame("Frame", nil, UIParent)
	ns.Own[frame] = true
	frame:SetFrameStrata("TOOLTIP")
	frame:EnableMouse(false)
	frame:SetAllPoints(UIParent)
	for index = 1, T.COUNT do
		local art = frame:CreateTexture(nil, "OVERLAY", nil, 0)
		ns.Own[art] = true
		art:SetTexture(T.FILE)
		pcall(art.SetSnapToPixelGrid, art, false)
		pcall(art.SetTexelSnappingBias, art, 0)
		art:Hide()
		ghosts[index] = { art = art }
	end
	return frame
end

local function Oldest()
	local pick
	for _, ghost in ipairs(ghosts) do
		if not ghost.born then
			return ghost
		end
		if pick == nil or ghost.born < pick.born then
			pick = ghost
		end
	end
	return pick
end

local function Drop(x, y, size, alpha, r, g, b, level)
	if broken or not (ns.Finite(x) and ns.Finite(y) and ns.Finite(size) and ns.Finite(alpha)) or alpha <= 0 or size <= 0 then
		return
	end
	if last.x == nil then
		last.x, last.y = x, y
		return
	end
	local dx, dy = x - last.x, y - last.y
	if dx * dx + dy * dy < T.STEP * T.STEP then
		return
	end
	local now = GetTime()
	if not ns.Finite(now) then
		return
	end
	last.x, last.y = x, y
	local owner = Make()
	if ns.Finite(level) and level > 0 and level ~= last.level then
		owner:SetFrameLevel(level - 1)
		last.level = level
	end
	local ghost = Oldest()
	local art = ghost.art
	ghost.born, ghost.from, ghost.size = now, alpha * T.START, size
	art:ClearAllPoints()
	art:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
	art:SetSize(size, size)
	art:SetVertexColor(r or 1, g or 1, b or 1, 1)
	art:SetAlpha(ghost.from)
	art:Show()
	owner:Show()
	owner:SetScript("OnUpdate", Step)
end

function ns.CursorTrailDrop(...)
	local ok, err = pcall(Drop, ...)
	if not ok then
		Fail(err)
	end
end

function ns.CursorTrailClear()
	local ok, err = pcall(Clear)
	if not ok then
		Fail(err)
	end
end
