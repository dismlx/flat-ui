local _, ns = ...

local WL = ns.Warlock
local M = { bands = {}, plates = {}, skulls = {}, waiting = false }
WL.Marker = M

local K = {
	WHITE = "Interface\\Buttons\\WHITE8X8", SKULL = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8", SKULL_BAR = 10000,
	FRAME_SKULL = 24, PLATE_SKULL = 14, SEGMENTS = 4, PLATE_SEGMENTS = 4, FILL_ALPHA = 0.45, FLASH = 0.35, PLATES = 40,
	SCHOOLS = { [32] = { 0.62, 0.32, 1 }, [4] = { 1, 0.5, 0.1 } }, OTHER = { 0.9, 0.2, 0.2 }, OUTLINE = { 1, 1, 1, 0.6 },
	DARK = { 0.627, 0.431, 1, 0.55 }, SKULL_RIM = 1,
	TARGET_PATH = { "TargetFrameContent", "TargetFrameContentMain", "HealthBarsContainer", "HealthBar" },
	FOCUS_PATH = { "TargetFrameContent", "TargetFrameContentMain", "HealthBarsContainer", "HealthBar" },
}
M.K = K

local function Own(object)
	ns.Own[object] = true
	return object
end

local function Field(object, key)
	if object == nil or ns.IsSecret(object) or type(object) ~= "table" or ns.Forbidden(object) then
		return nil
	end
	local ok, value = pcall(function()
		return object[key]
	end)
	if not ok or ns.IsSecret(value) then
		return nil
	end
	return value
end

local function Path(root, list)
	local at = root
	for _, key in ipairs(list) do
		at = Field(at, key)
		if at == nil then
			return nil
		end
	end
	return at
end

local function Glide(bar, value)
	local list = type(Enum) == "table" and not ns.IsSecret(Enum) and Enum.StatusBarInterpolation or nil
	local how = type(list) == "table" and list.ExponentialEaseOut or nil
	if how ~= nil and pcall(bar.SetValue, bar, value, how) then
		return true
	end
	return pcall(bar.SetValue, bar, value)
end

function M.Wanted()
	return WL.On() and WL.Opt("marker") == true
end

function M.UnitBar(kind)
	local frame = kind == "target" and _G.TargetFrame or _G.FocusFrame
	if frame == nil or ns.Forbidden(frame) then
		return nil
	end
	local extra = ns.UnitFrameExtra
	local rec = type(extra) == "table" and type(extra.records) == "table" and extra.records[frame] or nil
	local entry = rec and rec.byRole and rec.byRole.health
	local bar = entry and entry.bar
	if bar == nil then
		bar = Path(frame, kind == "target" and K.TARGET_PATH or K.FOCUS_PATH)
	end
	if bar == nil or ns.Forbidden(bar) then
		return nil
	end
	return bar
end

function M.Dark()
	return type(ns.ThemeDark) == "function" and ns.ThemeDark() == true
end

function M.PaintSkull(rec)
	local dark = M.Dark()
	if rec.dark == dark then
		return
	end
	rec.dark = dark
	local rim = dark and K.SKULL_RIM or 0
	rec.skull:ClearAllPoints()
	rec.skull:SetSize(rec.size - rim * 2, rec.size - rim * 2)
	rec.skull:SetPoint("RIGHT", rec.anchor, "RIGHT", -rim, 0)
	pcall(rec.skull.SetDesaturated, rec.skull, dark)
	rec.skull:SetVertexColor(1, 1, 1, 1)
	rec.shade:SetAlpha(dark and 1 or 0)
end

function M.MakeSkull(parent, size, unit)
	local window = Own(CreateFrame("Frame", nil, parent))
	window:SetSize(size, size)
	pcall(window.SetClipsChildren, window, true)
	local bar = Own(CreateFrame("StatusBar", nil, window))
	bar:SetPoint("RIGHT", window, "RIGHT", 0, 0)
	bar:SetSize(K.SKULL_BAR, size)
	bar:SetStatusBarTexture(K.WHITE)
	bar:SetStatusBarColor(0, 0, 0, 0)
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	local shade = Own(bar:CreateTexture(nil, "ARTWORK"))
	shade:SetTexture(K.SKULL)
	shade:SetSize(size, size)
	shade:SetVertexColor(0, 0, 0, 1)
	local skull = Own(bar:CreateTexture(nil, "OVERLAY"))
	skull:SetTexture(K.SKULL)
	local anchor = ns.FillRegion(bar) or bar
	shade:SetPoint("RIGHT", anchor, "RIGHT", 0, 0)
	local rec = { window = window, bar = bar, skull = skull, shade = shade, anchor = anchor, size = size, unit = unit, on = true }
	M.PaintSkull(rec)
	M.skulls[#M.skulls + 1] = rec
	return rec
end

function M.SkullShown(rec, on)
	rec.on = on and true or false
	rec.window:SetAlpha(rec.on and 1 or 0)
	M.FeedSkull(rec)
end

function M.Vis(rec, on)
	rec.on = on and true or false
	rec.holder:SetAlpha(rec.on and 1 or 0)
end

function M.FeedSkull(rec, total)
	M.PaintSkull(rec)
	if not rec.on then
		return
	end
	if total == nil then
		local _, sum = WL.Track.ForUnit(rec.unit)
		total = sum
	end
	if WL.sampling and rec.panel ~= false then
		pcall(rec.bar.SetMinMaxValues, rec.bar, 0, 1)
		pcall(rec.bar.SetValue, rec.bar, 1)
		return
	end
	local exists = WL.Ask(UnitExists, rec.unit)
	if exists ~= true or not (ns.Finite(total) and total > 0) then
		pcall(rec.bar.SetMinMaxValues, rec.bar, 0, 1)
		pcall(rec.bar.SetValue, rec.bar, 0)
		return
	end
	local okHealth, health = pcall(UnitHealth, rec.unit)
	if not okHealth or health == nil then
		return
	end
	pcall(rec.bar.SetMinMaxValues, rec.bar, 0, health)
	pcall(rec.bar.SetValue, rec.bar, M.Within(total, health))
end

function M.Within(value, most)
	if ns.Finite(most) then
		return math.max(0, math.min(value, most))
	end
	return value
end

function M.Colour(school)
	return K.SCHOOLS[school] or K.OTHER
end

function M.MakeBand(bar, segments, skullSize, unit)
	local holder = Own(CreateFrame("Frame", nil, bar))
	holder:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
	holder:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
	pcall(holder.SetFrameLevel, holder, (bar:GetFrameLevel() or 0) + 3)
	local rec = { holder = holder, bar = bar, segs = {}, unit = unit, flash = 0 }
	for index = 1, segments do
		local seg = Own(CreateFrame("StatusBar", nil, holder))
		seg:SetAllPoints(holder)
		seg:SetStatusBarTexture(K.WHITE)
		seg:SetMinMaxValues(0, 1)
		seg:SetValue(0)
		pcall(seg.SetFrameLevel, seg, (holder:GetFrameLevel() or 0) + segments - index + 1)
		rec.segs[index] = seg
	end
	local top = rec.segs[segments]
	local fill = ns.FillRegion(top)
	rec.outline = {}
	if fill then
		for side = 1, 4 do
			local line = Own(top:CreateTexture(nil, "OVERLAY"))
			line:SetColorTexture(K.OUTLINE[1], K.OUTLINE[2], K.OUTLINE[3], K.OUTLINE[4])
			rec.outline[side] = line
		end
		local o = rec.outline
		o[1]:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, 0)
		o[1]:SetPoint("TOPRIGHT", fill, "TOPRIGHT", 0, 0)
		o[1]:SetHeight(1)
		o[2]:SetPoint("BOTTOMLEFT", fill, "BOTTOMLEFT", 0, 0)
		o[2]:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
		o[2]:SetHeight(1)
		o[3]:SetPoint("TOPRIGHT", fill, "TOPRIGHT", 0, 0)
		o[3]:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
		o[3]:SetWidth(1)
		o[4]:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, 0)
		o[4]:SetPoint("BOTTOMLEFT", fill, "BOTTOMLEFT", 0, 0)
		o[4]:SetWidth(1)
	end
	rec.flashTex = Own(holder:CreateTexture(nil, "OVERLAY"))
	rec.flashTex:SetAllPoints(fill or holder)
	rec.flashTex:SetColorTexture(1, 1, 1, 1)
	rec.flashTex:SetAlpha(0)
	if skullSize then
		local skull = M.MakeSkull(holder, skullSize, unit)
		skull.window:SetPoint("LEFT", bar, "RIGHT", 4, 0)
		skull.panel = false
		rec.skull = skull
	end
	holder:SetAlpha(0)
	rec.on = false
	return rec
end

function M.Feed(rec, unit)
	local list, total = WL.Track.ForUnit(unit)
	if #list == 0 or not (ns.Finite(total) and total > 0) then
		M.Vis(rec, false)
		if rec.skull then
			M.FeedSkull(rec.skull, 0)
		end
		return
	end
	local okMost, most = pcall(UnitHealthMax, unit)
	if not okMost or most == nil then
		M.Vis(rec, false)
		return
	end
	local running = 0
	local count = #rec.segs
	local dark = M.Dark()
	local last = math.min(#list, count)
	for index = 1, count do
		local seg, row = rec.segs[index], list[index]
		if index == count and #list > count then
			running = total
		elseif row then
			running = running + row.damage
		end
		if row or (index == count and #list > count) then
			local c = dark and K.DARK or M.Colour(row and row.school)
			seg:SetStatusBarColor(c[1], c[2], c[3], dark and (index == last and c[4] or 0) or K.FILL_ALPHA)
			pcall(seg.SetMinMaxValues, seg, 0, most)
			Glide(seg, M.Within(running, most))
		else
			pcall(seg.SetMinMaxValues, seg, 0, most)
			pcall(seg.SetValue, seg, M.Within(running, most))
			seg:SetStatusBarColor(0, 0, 0, 0)
		end
	end
	M.Vis(rec, true)
	if rec.skull then
		rec.skull.on = WL.Opt("skull") == true
		rec.skull.window:SetAlpha(rec.skull.on and 1 or 0)
		M.FeedSkull(rec.skull, total)
	end
end

function M.Build(kind)
	if M.bands[kind] or WL.Fighting() then
		return M.bands[kind]
	end
	local bar = M.UnitBar(kind)
	if not bar then
		return nil
	end
	local ok, rec = pcall(M.MakeBand, bar, K.SEGMENTS, kind == "target" and K.FRAME_SKULL or K.PLATE_SKULL + 4, kind)
	if ok and rec then
		M.bands[kind] = rec
		return rec
	end
	return nil
end

function M.PlateBar(unit)
	if type(ns.PlateUnitFrame) ~= "function" then
		return nil, nil
	end
	local ok, frame = pcall(ns.PlateUnitFrame, unit)
	if not ok or frame == nil or ns.IsSecret(frame) or ns.Forbidden(frame) then
		return nil, nil
	end
	local bar = Path(frame, { "HealthBarsContainer", "healthBar" })
	if bar == nil or ns.Forbidden(bar) then
		return nil, nil
	end
	return frame, bar
end

function M.Plate(unit)
	local frame, bar = M.PlateBar(unit)
	if not frame then
		return nil
	end
	local rec = M.plates[frame]
	if rec or WL.Fighting() then
		return rec
	end
	local ok, made = pcall(M.MakeBand, bar, K.PLATE_SEGMENTS, nil, unit)
	if not ok or not made then
		return nil
	end
	made.skull = M.MakeSkull(made.holder, K.PLATE_SKULL, unit)
	made.skull.window:SetPoint("RIGHT", bar, "LEFT", -2, 0)
	made.skull.panel = false
	M.plates[frame] = made
	return made
end

function M.Refresh()
	if not WL.Track then
		return
	end
	local on = M.Wanted()
	for kind, unit in pairs({ target = "target", focus = "focus" }) do
		local rec = on and M.Build(kind) or M.bands[kind]
		if rec then
			if on and WL.Ask(UnitExists, unit) == true then
				pcall(M.Feed, rec, unit)
			else
				M.Vis(rec, false)
			end
		end
	end
	local plates = on and WL.Opt("plates") == true and next(WL.Track.dots) ~= nil
	local seen = {}
	if plates then
		for i = 1, K.PLATES do
			local unit = "nameplate" .. i
			if WL.Ask(UnitExists, unit) == true then
				local key = WL.Track.UnitKey(unit)
				if key and WL.Track.dots[key] then
					local rec = M.Plate(unit)
					if rec then
						rec.unit = unit
						rec.skull.unit = unit
						seen[rec] = true
						pcall(M.Feed, rec, unit)
					end
				end
			end
		end
	end
	for _, rec in pairs(M.plates) do
		if not seen[rec] then
			M.Vis(rec, false)
		end
	end
	for _, skull in ipairs(M.skulls) do
		if skull.panel ~= false then
			M.FeedSkull(skull)
		end
	end
end

function M.Flash(rec)
	rec.flash = K.FLASH
	rec.holder:SetScript("OnUpdate", function(_, elapsed)
		rec.flash = math.max(0, rec.flash - (ns.Finite(elapsed) and elapsed or 0))
		rec.flashTex:SetAlpha(rec.flash / K.FLASH * 0.6)
		if rec.flash <= 0 then
			rec.holder:SetScript("OnUpdate", nil)
		end
	end)
end

function M.Landed(key)
	if key == WL.Track.UnitKey("target") and M.bands.target then
		M.Flash(M.bands.target)
	end
	M.Refresh()
end

function M.Sync()
	M.Refresh()
end

function M.Health(unit)
	if unit ~= "player" then
		M.Refresh()
	end
end

function M.Target()
	M.Refresh()
end

function M.Focus()
	M.Refresh()
end

function M.Fight(on)
	if not on then
		M.Refresh()
	end
end

function M.PlateRemoved(unit)
	if not WL.Text(unit) then
		return
	end
	for _, rec in pairs(M.plates) do
		if rec.unit == unit then
			M.Vis(rec, false)
		end
	end
end

function M.Sample(on)
	for _, skull in ipairs(M.skulls) do
		if skull.panel ~= false then
			M.FeedSkull(skull)
		end
	end
	if not on then
		M.Refresh()
	end
end

function M.Count()
	local n = 0
	for _, rec in pairs(M.plates) do
		if rec.on then
			n = n + 1
		end
	end
	return n
end
