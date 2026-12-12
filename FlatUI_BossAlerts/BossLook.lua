local _, ns = ...

local B = ns.BossAlerts
local KEY = B.KEY
local BARS, WARN = "FlatUIBossBars", "FlatUIBossWarning"
local BOX_W, BOX_H, BOX_X, BOX_Y = 240, 150, 330, 150
local WARN_W, WARN_H, WARN_X, WARN_Y = 420, 64, 0, 240
local GAP, SUB, ICON_GAP, LINE_GAP = 3, 12, 2, 6
local MOST_LINES = 3
local STEP, CHECK, LINGER, LONGEST = 0.05, 0.5, 5, 60
local FONT, BIG = "GameFontHighlightSmall", "GameFontNormalLarge"
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
local PLAIN_BAR = "Interface\\TargetingFrame\\UI-StatusBar"
local DIM = 0.55
local SUB_RGB = { 0.72, 0.72, 0.72 }
local COLOURS = {
	cast = { 0.9, 0.7, 0.2 }, channel = { 0.3, 0.75, 0.35 }, you = { 0.86, 0.16, 0.16 }, breath = { 1, 0.42, 0.08 },
	fireball = { 0.98, 0.78, 0.35 }, nova = { 0.62, 0.4, 1 }, ignite = { 0.4, 0.75, 1 }, threat = { 1, 0.82, 0 },
}
local CYCLE, FROZEN = 12, 1.5
local SAMPLE_TITLE, SAMPLE_WORD = "Boss alerts: samples", "Sample"
local SAMPLE_CASTS = {
	{ key = "fireball", id = 18392, name = "Fireball", caster = "Onyxia", from = 0, to = 3, colour = "fireball", her = true, fireball = true, you = true },
	{ key = "nova", id = 1298428, name = "Blast Nova", caster = "Guard 1", from = 0.5, to = 5.5, colour = "nova", who = "Tank", guard = true },
}
local SAMPLE_WARNS = {
	{ key = "you", text = "Fireball on you", from = 0, to = 3, colour = "you", born = 3, rows = { "aimWarn", "fireball" } },
	{ key = "guard", text = "Guard 1: Blast Nova", from = 0.5, to = 2.5, colour = "nova", born = 2, rows = { "guards" } },
	{ key = "threat", text = "Your threat is over the tank's", from = 1, to = 4, colour = "threat", born = 1, rows = { "threat" } },
}
local IsSecret = ns.IsSecret
local Present = B.Present

local L = { rows = {}, lines = {}, shown = {}, lit = {}, colours = {}, styled = {} }
B.Look = L

local function Own(object)
	ns.Own[object] = true
	return object
end

local function Number(key, default, low, high)
	local value = B.Opt(key)
	if not ns.Finite(value) then
		return default
	end
	return math.max(low, math.min(high, value))
end

local function Rgb(key, dim)
	local rgb = COLOURS[key] or COLOURS.cast
	local f = dim and DIM or 1
	return rgb[1] * f, rgb[2] * f, rgb[3] * f
end

local function ColourObject(key)
	local made = L.colours[key]
	if made == nil then
		local r, g, b = Rgb(key)
		local ok, colour = pcall(CreateColor, r, g, b, 1)
		made = ok and colour or false
		L.colours[key] = made
	end
	return made or nil
end

local function SpellIcon(id)
	local spell = C_Spell
	if id and type(spell) == "table" and not IsSecret(spell) and type(spell.GetSpellTexture) == "function" then
		local icon = B.Ask(spell.GetSpellTexture, id)
		if icon then
			return icon
		end
	end
	return id and B.Ask(GetSpellTexture, id) or nil
end

local function AimShown(entry)
	return B.On("aim") or (entry.her == true and B.On("fireball"))
end

local function Warned(entry)
	return B.On("aimWarn") or (entry.fireball == true and B.On("fireball"))
end

local function Newest(a, b)
	return a.born > b.born
end

local function TimerOptions(channel)
	local enum = type(Enum) == "table" and Enum or nil
	local smooth = enum and type(enum.StatusBarInterpolation) == "table" and enum.StatusBarInterpolation.Immediate or 0
	local ways = enum and type(enum.StatusBarTimerDirection) == "table" and enum.StatusBarTimerDirection or nil
	if channel then
		return smooth, ways and ways.RemainingTime or 1
	end
	return smooth, ways and ways.ElapsedTime or 0
end

local function BigFont(fs, size)
	local object = _G[BIG]
	local get = type(object) == "table" and object.GetFont or nil
	if get then
		local ok, file = pcall(get, object)
		if ok and B.Text(file) and pcall(fs.SetFont, fs, file, size, "OUTLINE") then
			return
		end
	end
	pcall(fs.SetTextHeight, fs, size)
end

local function Style(row)
	local style = L.style
	if not style or row.styleKey == style.key then
		return
	end
	row.styleKey = style.key
	for _, bar in ipairs({ row.bar, row.timed }) do
		pcall(bar.SetStatusBarTexture, bar, style.file)
	end
	for _, fs in ipairs({ row.spell, row.time }) do
		pcall(fs.SetTextHeight, fs, style.text)
	end
	for _, fs in ipairs({ row.caster, row.who }) do
		pcall(fs.SetTextHeight, fs, style.sub)
	end
end

function L.Style()
	local file = ns.BarTexture(B.Opt("barTexture")) or PLAIN_BAR
	local height = Number("barHeight", 18, 10, 40)
	local key = ("%s:%s"):format(tostring(file), height)
	if L.style and L.style.key == key then
		return
	end
	L.style = { key = key, file = file, text = math.max(7, math.min(14, height - 6)), sub = math.max(7, math.min(11, SUB - 2)) }
	for _, row in ipairs(L.rows) do
		Style(row)
	end
end

function B.Restyle()
	L.style, L.styled = nil, {}
	L.barsKey, L.warnKey = nil, nil
	for _, line in ipairs(L.lines) do
		line.size = nil
	end
end

function L.Bars()
	if L.frame then
		return L.frame
	end
	local frame = Own(CreateFrame("Frame", nil, UIParent))
	frame:SetFrameStrata("MEDIUM")
	frame:SetSize(BOX_W, BOX_H)
	frame:Hide()
	local title = ns.OwnText(frame, "OVERLAY", FONT)
	title:SetJustifyH("LEFT")
	title:SetWordWrap(false)
	title:SetTextColor(SUB_RGB[1], SUB_RGB[2], SUB_RGB[3], 1)
	title:SetText(SAMPLE_TITLE)
	title:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, 3)
	title:Hide()
	L.frame, L.title = frame, title
	return frame
end

function L.Row(index)
	local row = L.rows[index]
	if row then
		return row
	end
	local holder = Own(CreateFrame("Frame", nil, L.frame))
	local icon = Own(holder:CreateTexture(nil, "ARTWORK"))
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	icon:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
	local bar = Own(CreateFrame("StatusBar", nil, holder))
	local timed = Own(CreateFrame("StatusBar", nil, holder))
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	timed:SetAllPoints(bar)
	timed:Hide()
	local top = Own(CreateFrame("Frame", nil, holder))
	top:SetAllPoints(bar)
	local ok, level = pcall(bar.GetFrameLevel, bar)
	if ok and ns.Finite(level) then
		pcall(top.SetFrameLevel, top, level + 3)
	end
	local time = ns.OwnText(top, "OVERLAY", FONT)
	time:SetJustifyH("RIGHT")
	time:SetWordWrap(false)
	time:SetPoint("RIGHT", top, "RIGHT", -4, 0)
	local spell = ns.OwnText(top, "OVERLAY", FONT)
	spell:SetJustifyH("LEFT")
	spell:SetWordWrap(false)
	spell:SetPoint("LEFT", top, "LEFT", 4, 0)
	spell:SetPoint("RIGHT", time, "LEFT", -4, 0)
	local who = ns.OwnText(holder, "OVERLAY", FONT)
	who:SetJustifyH("RIGHT")
	who:SetWordWrap(false)
	who:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -1)
	local caster = ns.OwnText(holder, "OVERLAY", FONT)
	caster:SetJustifyH("LEFT")
	caster:SetWordWrap(false)
	caster:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -1)
	caster:SetPoint("RIGHT", who, "LEFT", -4, 0)
	caster:SetTextColor(SUB_RGB[1], SUB_RGB[2], SUB_RGB[3], 1)
	row = { holder = holder, icon = icon, bar = bar, timed = timed, top = top, spell = spell, time = time, caster = caster, who = who }
	row.outline = ns.Outline(holder, bar, true)
	row.iconOutline = ns.Outline(holder, icon, true)
	L.rows[index] = row
	Style(row)
	return row
end

local function Unbind(row)
	if row.binding then
		pcall(row.binding.SetEnabled, row.binding, false)
	end
	row.text, row.said = nil, nil
	pcall(row.time.SetText, row.time, "")
end

local function BindText(row, duration)
	local util, strings = C_DurationUtil, C_StringUtil
	if type(util) ~= "table" or type(util.CreateDurationTextBinding) ~= "function" then
		return false
	end
	return (pcall(function()
		local binding = row.binding
		if not binding then
			binding = util.CreateDurationTextBinding()
			if type(strings) == "table" and type(strings.CreateSecondsFormatter) == "function" then
				binding:SetFormatter(strings.CreateSecondsFormatter())
			end
			binding:SetFontString(row.time)
			row.binding = binding
		end
		binding:SetDuration(duration)
		binding:SetEnabled(true)
	end))
end

local function Poll(row, duration)
	row.time:SetFormattedText("%.1f", duration:GetRemainingDuration())
end

local function Paint(row, entry)
	local key = entry.colour or (entry.channel and "channel" or "cast")
	local r, g, b = Rgb(key, entry.kind == "timer")
	local you = entry.kind == "cast" and Warned(entry)
	for _, bar in ipairs({ row.bar, row.timed }) do
		local painted = false
		if you and entry.aim == true then
			local yr, yg, yb = Rgb("you")
			painted = pcall(bar.SetStatusBarColor, bar, yr, yg, yb, 1)
		elseif you and entry.aimHidden then
			local ok, texture = pcall(bar.GetStatusBarTexture, bar)
			local red, own = ColourObject("you"), ColourObject(key)
			painted = ok and type(texture) == "table" and red ~= nil and own ~= nil
				and pcall(texture.SetVertexColorFromBoolean, texture, entry.aimSecret, red, own)
		end
		if not painted then
			pcall(bar.SetStatusBarColor, bar, r, g, b, 1)
		end
	end
	local light = entry.kind == "timer" and 0.8 or 1
	row.spell:SetTextColor(light, light, light, 1)
	row.time:SetTextColor(light, light, light, 1)
	if entry.kind ~= "cast" then
		row.caster:Hide()
		row.who:Hide()
		return
	end
	row.caster:SetText("")
	if Present(entry.caster) then
		pcall(row.caster.SetText, row.caster, entry.caster)
	end
	row.who:SetText("")
	if AimShown(entry) and Present(entry.who) then
		pcall(row.who.SetFormattedText, row.who, "on %s", entry.who)
	end
	if you and entry.aim == true then
		row.who:SetTextColor(Rgb("you"))
	else
		row.who:SetTextColor(SUB_RGB[1], SUB_RGB[2], SUB_RGB[3], 1)
	end
	row.caster:Show()
	row.who:Show()
end

local function Bind(row, entry)
	if row.entry ~= entry then
		row.entry, row.version = entry, nil
		Unbind(row)
		local icon = entry.icon
		if not Present(icon) then
			icon = SpellIcon(entry.id)
		end
		if not (Present(icon) and pcall(row.icon.SetTexture, row.icon, icon)) then
			row.icon:SetTexture(QUESTION)
		end
		if entry.kind == "timer" then
			row.spell:SetText(entry.label or "")
		elseif not pcall(row.spell.SetText, row.spell, entry.name) then
			row.spell:SetText("")
		end
		row.mode = nil
		if entry.kind == "cast" and Present(entry.duration) and not entry.untimed then
			local smooth, way = TimerOptions(entry.channel)
			if pcall(row.timed.SetTimerDuration, row.timed, entry.duration, smooth, way) then
				row.mode = "timed"
			else
				entry.untimed = true
			end
		end
		row.timed:SetShown(row.mode == "timed")
		row.bar:SetShown(row.mode ~= "timed")
		if entry.kind == "cast" and Present(entry.duration) then
			if BindText(row, entry.duration) then
				row.text = "binding"
			elseif pcall(Poll, row, entry.duration) then
				row.text = "poll"
			end
		end
	end
	local version = ("%s:%s"):format(tostring(entry.v or 0), tostring(L.styled))
	if row.version ~= version then
		row.version = version
		Paint(row, entry)
	end
end

local function Tick(row, entry, now)
	if entry.kind == "timer" then
		local total = math.max(entry.due - entry.starts, 0.1)
		local left = entry.due - now
		row.bar:SetMinMaxValues(0, total)
		row.bar:SetValue(math.max(0, math.min(total, left)))
		local text = left > 0.5 and ("in " .. B.Seconds(left)) or "due"
		if row.said ~= text then
			row.said = text
			row.time:SetText(text)
		end
		return
	end
	if row.mode ~= "timed" then
		if entry.starts and entry.ends then
			local total = entry.ends - entry.starts
			local done = math.max(0, math.min(total, now - entry.starts))
			row.bar:SetMinMaxValues(0, total)
			row.bar:SetValue(entry.channel and total - done or done)
		else
			row.bar:SetMinMaxValues(0, 1)
			row.bar:SetValue(1)
		end
	end
	if row.text == "binding" then
		return
	elseif row.text == "poll" and pcall(Poll, row, entry.duration) then
		return
	elseif entry.ends then
		row.time:SetFormattedText("%.1f", math.max(0, entry.ends - now))
	elseif row.said ~= "" then
		row.said = ""
		row.time:SetText("")
	end
end

local function Release(row)
	if row.entry then
		Unbind(row)
		row.entry, row.version, row.mode = nil, nil, nil
	end
	row.holder:Hide()
end

function L.Moving()
	local mode = ns.TestMode
	return not (type(mode) == "table" and type(mode.Moving) == "function" and mode.Moving() == false)
end

function L.Phase(now)
	if not L.Moving() then
		return FROZEN
	end
	return (now - L.samples.t0) % CYCLE
end

function L.Samples(now)
	local phase = L.Phase(now)
	local made = L.made
	if not made then
		made = { casts = {}, warns = {} }
		local me = B.Text(B.Ask(UnitName, "player")) or "you"
		for _, spec in ipairs(SAMPLE_CASTS) do
			made.casts[spec.key] = { kind = "cast", sample = spec, unit = "sample" .. spec.key, id = spec.id, name = spec.name, caster = spec.caster,
				who = spec.you and me or spec.who, aim = spec.you == true, her = spec.her, fireball = spec.fireball, colour = spec.colour, born = spec.from }
		end
		made.timer = { kind = "timer", mech = "breath", label = "Deep Breath", id = 1297517, colour = "breath", born = 0 }
		for _, spec in ipairs(SAMPLE_WARNS) do
			made.warns[spec.key] = { key = spec.key, text = spec.text, colour = spec.colour, born = spec.born, spec = spec, you = spec.key == "you" or nil }
		end
		L.made = made
	end
	local entries, warns = {}, {}
	for key, entry in pairs(made.casts) do
		local spec = entry.sample
		if phase >= spec.from and phase < spec.to then
			entry.starts = now - (phase - spec.from)
			entry.ends = entry.starts + (spec.to - spec.from)
			if spec.guard then
				entry.colour = B.On("guards") and spec.colour or "cast"
			end
			entries[key] = entry
		end
	end
	made.timer.starts, made.timer.due = now - phase, now - phase + CYCLE
	entries.timer = made.timer
	for key, warn in pairs(made.warns) do
		local spec = warn.spec
		local on = false
		for _, row in ipairs(spec.rows) do
			on = on or B.On(row)
		end
		if on and phase >= spec.from and phase < spec.to then
			warns[key] = warn
		end
	end
	return entries, warns, phase
end

function L.List(now)
	local source, warnSource = B.entries, B.warns
	if L.samples and not B.fight then
		source, warnSource = L.Samples(now)
	end
	local casts, timers, warns = {}, {}, {}
	for _, entry in pairs(source) do
		if entry.kind == "timer" then
			if B.On("timers") then
				timers[#timers + 1] = entry
			end
		elseif entry.kind == "cast" and B.On("casts") then
			casts[#casts + 1] = entry
		end
	end
	table.sort(casts, function(a, b)
		return a.born < b.born
	end)
	table.sort(timers, function(a, b)
		return a.due < b.due
	end)
	local most = Number("most", 5, 1, 10)
	while #casts + #timers > most do
		if #timers > 0 then
			local drop = #timers
			for index = #timers, 1, -1 do
				if timers[index].colour == "cast" then
					drop = index
					break
				end
			end
			table.remove(timers, drop)
		else
			table.remove(casts, 1)
		end
	end
	for _, entry in ipairs(timers) do
		casts[#casts + 1] = entry
	end
	local mine, hid = {}, {}
	for _, warn in pairs(warnSource) do
		if not warn.row or B.On(warn.row) then
			if warn.you and warn.hidden then
				hid[#hid + 1] = warn
			elseif warn.you then
				mine[#mine + 1] = warn
			else
				warns[#warns + 1] = warn
			end
		end
	end
	table.sort(mine, Newest)
	table.sort(hid, Newest)
	table.sort(warns, Newest)
	local lines, slots = {}, 0
	for _, warn in ipairs(mine) do
		if slots < MOST_LINES then
			slots = slots + 1
			warn.slot = slots
			lines[#lines + 1] = warn
		end
	end
	if #hid > 0 and slots < MOST_LINES then
		slots = slots + 1
		for _, warn in ipairs(hid) do
			warn.slot = slots
			lines[#lines + 1] = warn
		end
	end
	for _, warn in ipairs(warns) do
		if slots < MOST_LINES then
			slots = slots + 1
			warn.slot = slots
			lines[#lines + 1] = warn
		end
	end
	return casts, lines, slots
end

function L.PlaceBars()
	local corner = B.Opt("grow") == "up" and "BOTTOMLEFT" or "TOPLEFT"
	local x, y
	if type(ns.MoverSpot) == "function" then
		x, y = ns.MoverSpot(BARS, corner)
	end
	local key = (x and ("%.2f:%.2f"):format(x, y) or "start") .. ":" .. corner
	if L.barsKey == key then
		return
	end
	L.barsKey = key
	local frame = L.frame
	frame:ClearAllPoints()
	if x then
		frame:SetPoint(corner, UIParent, "BOTTOMLEFT", x, y)
	elseif corner == "BOTTOMLEFT" then
		frame:SetPoint(corner, UIParent, "CENTER", BOX_X - BOX_W / 2, BOX_Y - BOX_H / 2)
	else
		frame:SetPoint(corner, UIParent, "CENTER", BOX_X - BOX_W / 2, BOX_Y + BOX_H / 2)
	end
end

function L.PlaceWarning()
	local x, y
	if type(ns.MoverSpot) == "function" then
		x, y = ns.MoverSpot(WARN, "TOP")
	end
	local key = x and ("%.2f:%.2f"):format(x, y) or "start"
	if L.warnKey == key then
		return
	end
	L.warnKey = key
	local frame = L.warn
	frame:ClearAllPoints()
	if x then
		frame:SetPoint("TOP", UIParent, "BOTTOMLEFT", x, y)
	else
		frame:SetPoint("TOP", UIParent, "CENTER", WARN_X, WARN_Y + WARN_H / 2)
	end
end

function B.Place()
	L.barsKey, L.warnKey = nil, nil
	if L.frame then
		L.PlaceBars()
	end
	if L.warn then
		L.PlaceWarning()
	end
end

function L.DrawBars(list, now)
	local n = #list
	local frame = L.frame
	if n == 0 then
		if frame then
			frame:Hide()
			for _, row in ipairs(L.rows) do
				Release(row)
			end
		end
		L.shown = {}
		return
	end
	frame = L.Bars()
	L.Style()
	L.PlaceBars()
	local width, height = Number("barWidth", 220, 100, 500), Number("barHeight", 18, 10, 40)
	local up = B.Opt("grow") == "up"
	local y, shown = 0, {}
	for index, entry in ipairs(list) do
		local row = L.Row(index)
		Bind(row, entry)
		local tall = height + (entry.kind == "cast" and SUB or 0)
		row.icon:SetSize(height, height)
		row.bar:ClearAllPoints()
		row.bar:SetPoint("TOPLEFT", row.holder, "TOPLEFT", height + ICON_GAP, 0)
		row.bar:SetSize(width, height)
		row.holder:ClearAllPoints()
		if up then
			row.holder:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, y)
		else
			row.holder:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -y)
		end
		row.holder:SetSize(height + ICON_GAP + width, tall)
		row.holder:Show()
		y = y + tall + GAP
		shown[index] = row
		Tick(row, entry, now)
	end
	for index = n + 1, #L.rows do
		Release(L.rows[index])
	end
	frame:SetSize(height + ICON_GAP + width, math.max(1, y - GAP))
	L.title:SetShown(L.samples ~= nil and not B.fight)
	frame:Show()
	L.shown = shown
end

function L.Warning()
	if L.warn then
		return L.warn
	end
	local frame = Own(CreateFrame("Frame", nil, UIParent))
	frame:SetFrameStrata("HIGH")
	frame:SetSize(WARN_W, WARN_H)
	frame:Hide()
	local word = ns.OwnText(frame, "OVERLAY", FONT)
	word:SetTextColor(SUB_RGB[1], SUB_RGB[2], SUB_RGB[3], 1)
	word:SetText(SAMPLE_WORD)
	word:Hide()
	L.warn, L.word = frame, word
	return frame
end

local function LinePaint(line, warn, now)
	local fs = line.fs
	fs:SetTextColor(Rgb(warn.colour))
	if warn.suffix then
		if not pcall(fs.SetFormattedText, fs, "%s on you", warn.name) then
			fs:SetText("")
		end
	elseif warn.count then
		local left = math.ceil(warn.count - now)
		if left >= 1 then
			fs:SetFormattedText("%s  %d", warn.text, left)
		else
			fs:SetText(warn.text)
		end
	else
		fs:SetText(warn.text)
	end
	if warn.hidden then
		if not pcall(fs.SetAlphaFromBoolean, fs, warn.bool, 1, 0) then
			fs:SetAlpha(0)
		end
	else
		fs:SetAlpha(1)
	end
end

function L.DrawLines(warns, now, slots)
	if #warns == 0 then
		if L.warn then
			L.warn:Hide()
		end
		L.lit = {}
		return
	end
	local frame = L.Warning()
	L.PlaceWarning()
	local size = Number("warnSize", 28, 12, 64)
	local lit = {}
	for index, warn in ipairs(warns) do
		local line = L.lines[index]
		if not line then
			local fs = ns.OwnText(frame, "OVERLAY", BIG)
			fs:SetJustifyH("CENTER")
			fs:SetWordWrap(false)
			line = { fs = fs }
			L.lines[index] = line
		end
		if line.size ~= size then
			line.size = size
			BigFont(line.fs, size)
		end
		line.fs:ClearAllPoints()
		line.fs:SetPoint("TOP", frame, "TOP", 0, -((warn.slot or index) - 1) * (size + LINE_GAP))
		line.warn = warn
		LinePaint(line, warn, now)
		line.fs:Show()
		lit[index] = line
	end
	for index = #warns + 1, #L.lines do
		L.lines[index].warn = nil
		L.lines[index].fs:Hide()
	end
	local tall = (slots or #warns) * (size + LINE_GAP)
	frame:SetSize(WARN_W, math.max(WARN_H, tall))
	L.word:ClearAllPoints()
	L.word:SetPoint("TOP", frame, "TOP", 0, -tall)
	L.word:SetShown(L.samples ~= nil and not B.fight)
	frame:Show()
	L.lit = lit
end

function L.Expire(now)
	local changed = false
	for key, entry in pairs(B.entries) do
		local gone
		if entry.kind == "timer" then
			gone = now > entry.due + LINGER
		else
			gone = (entry.ends ~= nil and now > entry.ends + 1) or now - entry.born > LONGEST
			if not gone and now >= (entry.checkAt or 0) then
				entry.checkAt = now + CHECK
				gone = B.Ask(UnitExists, entry.unit) ~= true
			end
		end
		if gone then
			B.entries[key] = nil
			if entry.kind == "cast" then
				B.Unwarn(entry.unit)
			end
			changed = true
		end
	end
	for key, warn in pairs(B.warns) do
		if warn.untilT and now > warn.untilT then
			B.warns[key] = nil
			changed = true
		end
	end
	return changed
end

function L.Tick()
	local now = B.Now()
	local changed = L.Expire(now)
	if L.samples and not B.fight then
		local entries, warns = L.Samples(now)
		local keys = {}
		for key in pairs(entries) do
			keys[#keys + 1] = key
		end
		for key in pairs(warns) do
			keys[#keys + 1] = "w" .. key
		end
		table.sort(keys)
		local sig = table.concat(keys, ",")
		if sig ~= L.sig then
			L.sig = sig
			changed = true
			if entries.fireball and (B.On("aimWarn") or B.On("fireball")) then
				B.Sound(true)
			end
		end
	end
	if changed then
		B.Draw()
		return
	end
	for _, row in ipairs(L.shown) do
		if row.entry then
			Tick(row, row.entry, now)
		end
	end
	for _, line in ipairs(L.lit) do
		if line.warn and line.warn.count then
			LinePaint(line, line.warn, now)
		end
	end
end

local function Step(_, elapsed)
	L.acc = L.acc + (ns.Finite(elapsed) and elapsed or 0)
	if L.acc < STEP then
		return
	end
	L.acc = 0
	if not ns.Try(KEY, L.Tick) then
		L.Drive(false)
	end
end

function L.Drive(on)
	if on and not L.driving then
		L.driver = L.driver or Own(CreateFrame("Frame"))
		L.driving, L.acc = true, 0
		L.driver:SetScript("OnUpdate", Step)
	elseif not on and L.driving then
		L.driving = false
		L.driver:SetScript("OnUpdate", nil)
	end
end

function L.Hide()
	if L.frame then
		L.frame:Hide()
		for _, row in ipairs(L.rows) do
			Release(row)
		end
	end
	if L.warn then
		L.warn:Hide()
	end
	L.shown, L.lit = {}, {}
	L.Drive(false)
end

function B.Draw()
	if not ns.Enabled(KEY) then
		L.Hide()
		return
	end
	local now = B.Now()
	local list, warns, slots = L.List(now)
	L.DrawBars(list, now)
	L.DrawLines(warns, now, slots)
	local sampling = L.samples ~= nil and not B.fight
	if sampling then
		L.Drive(L.Moving())
	else
		L.Drive(#list > 0 or #warns > 0)
	end
end

function B.Clear()
	for key in pairs(B.entries) do
		B.entries[key] = nil
	end
	for key in pairs(B.warns) do
		B.warns[key] = nil
	end
end

function B.Unwarn(unit)
	for key, warn in pairs(B.warns) do
		if warn.unit == unit then
			B.warns[key] = nil
		end
	end
end

function B.Aimed(entry)
	entry.v = (entry.v or 0) + 1
	local key = "you:" .. entry.unit
	local row = entry.fireball and B.On("fireball") and "fireball" or "aimWarn"
	if B.On(row) and not entry.tank and (entry.aim == true or entry.aimHidden) then
		local warn = B.warns[key]
		if not warn then
			warn = { key = key, unit = entry.unit, born = B.Now() }
			B.warns[key] = warn
		end
		warn.name, warn.suffix, warn.colour, warn.row, warn.you = entry.name, true, "you", row, true
		warn.hidden, warn.bool = entry.aimHidden, entry.aimSecret
		warn.untilT = entry.ends or B.Now() + LONGEST
	else
		B.warns[key] = nil
	end
	B.Draw()
end

function B.SamplesOn()
	L.samples, L.made, L.sig = { t0 = B.Now() }, nil, nil
	B.Draw()
end

function B.SamplesOff()
	if not L.samples then
		return
	end
	L.samples, L.made, L.sig = nil, nil, nil
	B.Draw()
end
