local _, ns = ...

local KEY, MOVER = "hud", "FlatUIXpBar"
local FULL = 1192
local FILE = "Interface\\Buttons\\WHITE8X8"
local QUEST_ALPHA = 0.6
local EASE_FILL, EASE_GLOW, GLOW_ALPHA, EASE_LEAST = 0.4, 0.8, 0.5, 0.0005
local EASE_FLASH, FLASH_ALPHA, FLASH_GOLD = 1.0, 0.6, { 1, 0.82, 0 }
local FLOAT_TIME, FLOAT_RISE, FLOAT_EDGE, FLOAT_WORD, LOSS = 1.2, 10, 16, 1.5, { 1, 0.3, 0.3 }
local HOVER_LIGHT = 0.07
local SPARK_FILE = "Interface\\CastingBar\\UI-CastingBar-Spark"
local REST = { low = 0.45, high = 0.9, solid = 0.7, pale = 0.3, inset = 0.25, least = 2 }
local MARK = { flat = 2, dark = 3, light = 0.85, glow = 0.8, wide = 1.5, tall = 2.2, narrowest = 8 }
local BAND = { tip = 24, spark = 3, glow = 0.45, deep = 0.3, bright = 0.55, white = 0.88, hue = 0.2, wide = 1.5, tall = 2.2, narrowest = 10 }
local DARK_LOOK = { trough = { 0.027, 0.024, 0.039 }, hairline = { 0.227, 0.063, 0.125 } }
local PALETTE = {
	ff94008c = { deep = { 0.180, 0.086, 0.314 }, main = { 0.529, 0.345, 0.824 }, tip = { 0.780, 0.608, 1 }, spark = { 0.953, 0.902, 1 }, bloom = { 0.651, 0.424, 1 } },
	ff0063e0 = { deep = { 0.075, 0.141, 0.310 }, main = { 0.271, 0.451, 0.839 }, tip = { 0.612, 0.753, 1 }, spark = { 0.890, 0.933, 1 }, bloom = { 0.361, 0.557, 0.941 } },
}
local ART_MARK = { 0.9, 0.95, 1 }
local REST_ICON = { file = "Interface\\CharacterFrame\\UI-StateIcon", least = 12, extra = 6, gap = 3 }
local RETRY = { wait = 2, most = 3 }
local TEXT_IN, TEXT_OUT = 0.12, 0.15
local SAMPLE_EVERY, SAMPLE_STRETCH = 4, 0.04
local LATER_REP = "Flat UI: your reputations open when the fight ends."
local LATER_SWITCH = "Flat UI: the experience bar changes when the fight ends."
local MANAGER = "StatusTrackingBarManager"
local CONTAINERS = { "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" }
local RED, ORANGE, YELLOW, GREEN, BLUE = { 0.8, 0.3, 0.22 }, { 0.75, 0.27, 0 }, { 0.9, 0.7, 0 }, { 0, 0.6, 0.1 }, { 0, 0.39, 0.88 }
local REACTION = { RED, RED, ORANGE, YELLOW, GREEN, GREEN, GREEN, GREEN }
local ART = { xp = "UI-HUD-ExperienceBar-Fill-Experience", rested = "UI-HUD-ExperienceBar-Fill-Rested", back = "UI-HUD-ExperienceBar-Background",
	blue = "UI-HUD-ExperienceBar-Fill-Reputation-Faction-Blue", rep = {},
	missing = "Experience bar: the game has no modern bar art here, so the bar keeps its flat fill." }
for index, colour in ipairs({ "Red", "Red", "Orange", "Yellow", "Green", "Green", "Green", "Green" }) do
	ART.rep[index] = "UI-HUD-ExperienceBar-Fill-Reputation-Faction-" .. colour
end
local EVENTS = { "PLAYER_ENTERING_WORLD", "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_LEVEL_UP", "PLAYER_UPDATE_RESTING", "ENABLE_XP_GAIN",
	"DISABLE_XP_GAIN", "PLAYER_MAX_LEVEL_UPDATE", "UPDATE_EXPANSION_LEVEL", "UNIT_LEVEL", "UPDATE_FACTION", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED",
	"CVAR_UPDATE", "PLAYER_REGEN_ENABLED", "EDIT_MODE_LAYOUTS_UPDATED", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "UNIT_PET_EXPERIENCE" }
local OF_PLAYER = { PLAYER_XP_UPDATE = true, UNIT_LEVEL = true, UNIT_PET_EXPERIENCE = true }
local DIM = "|cffa9ae9f"
local SAMPLE_XP = { value = 12150, total = 27000, rested = 8000, state = 1, resting = true }
local SAMPLE_REP = { name = "Stormwind", standing = "Honored", reaction = 6, value = 4200, total = 12000 }
local SAMPLE_QUEST = 2700
local SAMPLE_LEVEL = 35
local SAMPLE_STATS = { time = "1h 20m to level", rate = "9,800 an hour", both = "1h 20m to level, 9,800 an hour", kills = "42 kills to level" }
local SAMPLE_REP_STATS = { time = "3h 10m to next standing", rate = "2,500 an hour", both = "3h 10m to next standing, 2,500 an hour" }

local S = { bars = {}, mouse = setmetatable({}, { __mode = "k" }), put = 0, queued = 0 }
local F = {}

local function Opt(key)
	return ns.Get(KEY .. "." .. key)
end

local function Frame(name)
	local frame = _G[name]
	if frame == nil or ns.Forbidden(frame) then
		return nil
	end
	return frame
end

local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return "none"
	end
	local ok, a, b, c = pcall(fn, ...)
	if not ok then
		return "none"
	elseif ns.IsSecret(a) or ns.IsSecret(b) or ns.IsSecret(c) then
		return "secret"
	end
	return "ok", a, b, c
end

function ns.XpOwn()
	return ns.Enabled(KEY) and not ns.PartStopped(KEY, "xpbar") and ns.Get(KEY .. ".xpOwn") == "flat"
end

function ns.XpUnder()
	return ns.XpOwn() and Opt("xpUnder") == true
end

function ns.XpBarAtBlockWidth()
	local block = S.block
	return block ~= nil and ns.Finite(block.width) and block.width > 0
end

function F.Width()
	if ns.XpBarAtBlockWidth() then
		return S.block.width
	end
	return FULL * Opt("xpWidth") / 100
end

local function Grouped(value)
	value = math.floor(value + 0.5)
	local ok, text = pcall(_G.BreakUpLargeNumbers, value)
	if ok and type(text) == "string" and not ns.IsSecret(text) and text ~= "" then
		return text
	end
	return tostring(value)
end

local function RestedCode()
	local r, g, b = ns.Colour(KEY .. ".xpRestedColour")
	local function Byte(value)
		return math.max(0, math.min(255, math.floor((ns.Finite(value) and value or 1) * 255 + 0.5)))
	end
	return ("|cff%02x%02x%02x"):format(Byte(r), Byte(g), Byte(b))
end

local function RestedShare(xp)
	if not (xp and ns.Finite(xp.rested) and ns.Finite(xp.total) and xp.total > 0 and xp.rested > 0) then
		return 0
	end
	return math.floor(xp.rested / xp.total * 100 + 0.5)
end

local function Short(value)
	value = math.floor(value + 0.5)
	if value < 10000 then
		return Grouped(value)
	end
	local text = ("%.1f"):format(value / 1000):gsub("%.0$", "")
	return text .. "k"
end

local function RestedWords(xp)
	local share = RestedShare(xp)
	if share <= 0 then
		return nil
	end
	return ("%sRested %s (%d%%)|r"):format(RestedCode(), Short(xp.rested), share)
end

local function Dark()
	return ns.ThemeDark ~= nil and ns.ThemeDark() == true
end

local function Mix(rgb, share)
	return { rgb[1] + (1 - rgb[1]) * share, rgb[2] + (1 - rgb[2]) * share, rgb[3] + (1 - rgb[3]) * share }
end

local function Stops(path, r, g, b)
	local saved = path and ns.Get(path) or nil
	local known = type(saved) == "string" and PALETTE[saved:lower()] or nil
	if known then
		return known
	end
	local rgb = { r, g, b }
	return { deep = { r * BAND.deep, g * BAND.deep, b * BAND.deep }, main = rgb, tip = Mix(rgb, BAND.bright), spark = Mix(rgb, BAND.white), bloom = Mix(rgb, BAND.hue) }
end

local function Grade(texture, low, lowAlpha, high, highAlpha)
	if type(_G.CreateColor) ~= "function" or type(texture.SetGradient) ~= "function" then
		return false
	end
	return (pcall(function()
		texture:SetGradient("HORIZONTAL", _G.CreateColor(low[1], low[2], low[3], lowAlpha), _G.CreateColor(high[1], high[2], high[3], highAlpha))
	end))
end

function ns.XpText(value, total, name, mode)
	local line
	if mode == "percent" then
		line = ("%d%%"):format(math.floor(value * 100 / total))
	elseif mode == "both" then
		line = ("%s / %s (%d%%)"):format(Grouped(value), Grouped(total), math.floor(value * 100 / total))
	elseif mode == "togo" then
		line = Grouped(math.max(total - value, 0)) .. " to go"
	else
		return nil
	end
	return name and (name .. " " .. line) or line
end

function ns.XpNumbers(bar)
	local value, total, name = bar.currXP, bar.maxBar, nil
	if not ns.IsSecret(value) and value == nil then
		value, total = bar.value, bar.max
		local text = bar.name
		if ns.IsSecret(text) or type(text) ~= "string" or not text:find("%d", 1, true) then
			return nil
		end
		name = text:gsub(" %%d / %%d$", "")
	end
	if not ns.Finite(value) or not ns.Finite(total) or total <= 0 then
		return nil
	end
	return math.floor(value), math.floor(total), name
end

function ns.XpLine(bar, mode)
	local value, total, name = ns.XpNumbers(bar)
	if not value then
		return nil
	end
	return ns.XpText(value, total, name, mode)
end

function F.Retry()
	S.reread = true
	if S.retry or (S.retries or 0) >= RETRY.most or type(_G.C_Timer) ~= "table" or type(_G.C_Timer.After) ~= "function" then
		return
	end
	S.retry, S.retries = true, (S.retries or 0) + 1
	if not pcall(_G.C_Timer.After, RETRY.wait, function()
		S.retry = nil
		if ns.XpBarRedraw ~= nil then
			ns.XpBarRedraw()
		end
	end) then
		S.retry = nil
	end
end

function F.ReadXp()
	local okA, value = Ask(_G.UnitXP, "player")
	local okB, total = Ask(_G.UnitXPMax, "player")
	local okC, rested = Ask(_G.GetXPExhaustion)
	local okD, state = Ask(_G.GetRestState)
	local was = S.xp
	if okA == "secret" or okB == "secret" then
		F.Retry()
		return was
	end
	if okA ~= "ok" or okB ~= "ok" or not ns.Finite(value) or not ns.Finite(total) then
		return was
	end
	if okC == "secret" or okD == "secret" then
		F.Retry()
	else
		S.retries = nil
	end
	if okC == "secret" then
		rested = was and was.rested or 0
	end
	if okD == "secret" then
		state = was and was.state or nil
	elseif not ns.Finite(state) then
		state = nil
	end
	S.xp = { value = value, total = total, rested = ns.Finite(rested) and rested or 0, state = state }
	return S.xp
end

function F.XpShown()
	local rules = _G.GameRulesUtil
	if type(rules) == "table" then
		local ok, shown = Ask(rules.CanShowExperienceBar)
		if ok == "ok" then
			return shown == true
		end
	end
	local _, off = Ask(_G.IsXPUserDisabled)
	return off ~= true and S.xp ~= nil and S.xp.total > 0
end

function F.ReadRep()
	local R = _G.C_Reputation
	local followed = ns.ErrandsRepFollowed ~= nil and ns.ErrandsRepFollowed() or nil
	local ok, data
	if type(followed) == "table" then
		ok, data = "ok", followed
	else
		followed = nil
		ok, data = Ask(type(R) == "table" and R.GetWatchedFactionData or nil)
	end
	if ok == "secret" then
		S.reread = true
		return S.rep
	elseif ok ~= "ok" then
		return nil
	end
	if type(data) ~= "table" or ns.IsSecret(data) or type(data.name) ~= "string" or data.name == "" or not ns.Finite(data.factionID) or data.factionID == 0 then
		S.rep = nil
		return nil
	end
	local id = data.factionID
	local rep = { name = data.name, reaction = ns.Finite(data.reaction) and data.reaction or 5, followed = followed ~= nil and data.isWatched ~= true }
	local low, high, value = data.currentReactionThreshold, data.nextReactionThreshold, data.currentStanding
	local level, top = rep.reaction, 8
	local at
	local function Call(table, name, ...)
		local state, a, b, c, d = Ask(type(table) == "table" and table[name] or nil, ...)
		if state == "secret" then
			S.reread = true
		end
		return a, b, c, d
	end
	local paragon = Call(R, "IsFactionParagonForCurrentPlayer", id) == true
	local major = Call(R, "IsMajorFaction", id) == true
	local friend = Call(_G.C_GossipInfo, "GetFriendshipReputation", id)
	if paragon then
		local current, threshold = Call(R, "GetFactionParagonInfo", id)
		low, high = 0, threshold
		if ns.Finite(current) and ns.Finite(threshold) and threshold > 0 then
			value, at = current % threshold, current
		end
		level, top = nil, nil
		rep.blue = major
		rep.standing = "Paragon"
	elseif major then
		local info = Call(_G.C_MajorFactions, "GetMajorFactionData", id)
		if type(info) == "table" and ns.Finite(info.renownLevelThreshold) then
			low, high = 0, info.renownLevelThreshold
			level = info.renownLevel
			rep.standing = ("Renown %s"):format(tostring(info.renownLevel or ""))
		end
		local levels = Call(_G.C_MajorFactions, "GetRenownLevels", id)
		top = type(levels) == "table" and #levels > 0 and type(levels[#levels]) == "table" and levels[#levels].level or nil
		rep.blue, rep.renown = true, true
	elseif type(friend) == "table" and ns.Finite(friend.friendshipFactionID) and friend.friendshipFactionID > 0 then
		local ranks = Call(_G.C_GossipInfo, "GetFriendshipReputationRanks", id)
		level = type(ranks) == "table" and ranks.currentLevel or nil
		top = type(ranks) == "table" and ranks.maxLevel or nil
		if ns.Finite(friend.nextThreshold) then
			low, high, value = friend.reactionThreshold, friend.nextThreshold, friend.standing
		else
			low, high, value = 0, 1, 1
		end
		at = friend.standing
		rep.reaction, rep.friend = 5, true
		rep.standing = type(friend.reaction) == "string" and friend.reaction or nil
	end
	if not (ns.Finite(low) and ns.Finite(high) and ns.Finite(value)) then
		S.rep = nil
		return nil
	end
	rep.total, rep.value = high - low, value - low
	rep.id, rep.at = id, ns.Finite(at) and at or value
	rep.capped = level ~= nil and top ~= nil and level >= top
	if rep.capped and rep.total == 0 then
		rep.total, rep.value = 1, 1
	end
	if not rep.standing then
		local label = _G["FACTION_STANDING_LABEL" .. tostring(rep.reaction)]
		rep.standing = type(label) == "string" and label or nil
	end
	S.rep = rep
	return rep
end

function F.List()
	local show, list = Opt("xpShow"), {}
	local xp = show ~= "rep" and F.ReadXp() ~= nil and F.XpShown()
	local rep = show ~= "xp" and F.ReadRep() ~= nil
	local testing = ns.TestMode ~= nil and ns.TestMode.IsOn()
	S.sampleXp = testing and show ~= "rep" and not xp or nil
	S.sampleRep = testing and show ~= "xp" and not rep or nil
	xp, rep = xp or S.sampleXp, rep or S.sampleRep
	local first, second = "xp", "rep"
	if Opt("xpOrder") == "rep" then
		first, second = "rep", "xp"
	end
	for _, id in ipairs({ first, second }) do
		if (id == "xp" and xp) or (id == "rep" and rep) then
			list[#list + 1] = id
		end
	end
	return list
end

function F.Data(bar)
	if bar.id == "xp" then
		if S.sampleXp then
			return SAMPLE_XP, true
		end
		return S.xp, false
	end
	if S.sampleRep then
		return SAMPLE_REP, true
	end
	return S.rep, false
end

function ns.XpBarSize()
	local count = #F.List()
	local height, gap = Opt("xpHeight"), Opt("xpGap")
	return FULL * Opt("xpWidth") / 100, count * height + math.max(count - 1, 0) * gap, count > 0
end

function F.Locked(manager)
	if not InCombatLockdown() then
		return false
	end
	local ok, protected = pcall(manager.IsProtected, manager)
	return not ok or ns.IsSecret(protected) or protected == true
end

function F.Alpha(value)
	local manager = Frame(MANAGER)
	if not manager then
		return
	end
	local ok, alpha = pcall(manager.GetAlpha, manager)
	if ok and ns.Finite(alpha) and alpha == value then
		S.alphaWait, S.zeroed = nil, value == 0
		return
	end
	if F.Locked(manager) then
		S.alphaWait = value
		S.queued = S.queued + 1
		return
	end
	S.alphaWait = nil
	local counted = S.zeroed and value == 0
	if pcall(manager.SetAlpha, manager, value) then
		S.zeroed = value == 0
		if counted then
			S.put = S.put + 1
		end
	end
end

function F.GameBars()
	local list = {}
	for _, name in ipairs(CONTAINERS) do
		local container = Frame(name)
		local bars = container ~= nil and container.bars or nil
		if type(bars) == "table" and not ns.IsSecret(bars) then
			for _, bar in pairs(bars) do
				if not ns.Forbidden(bar) then
					list[#list + 1] = bar
					local tick = bar.ExhaustionTick
					if tick ~= nil and not ns.Forbidden(tick) then
						list[#list + 1] = tick
					end
				end
			end
		end
	end
	return list
end

function F.Mouse(on)
	if InCombatLockdown() then
		S.mouseWait = true
		return
	end
	S.mouseWait = nil
	for _, frame in ipairs(F.GameBars()) do
		local ok, enabled = pcall(frame.IsMouseEnabled, frame)
		if ok and not ns.IsSecret(enabled) then
			if on and S.mouse[frame] then
				if pcall(frame.EnableMouse, frame, true) then
					S.mouse[frame] = nil
				end
			elseif not on and enabled == true then
				if S.mouse[frame] then
					S.put = S.put + 1
				end
				if pcall(frame.EnableMouse, frame, false) then
					S.mouse[frame] = true
				end
			end
		end
	end
end

function F.Park()
	F.Alpha(0)
	F.Mouse(false)
	S.parked = true
end

function F.Unpark()
	if not S.parked then
		return
	end
	S.parked = false
	F.Alpha(1)
	F.Mouse(true)
	if S.frame then
		S.frame:Hide()
	end
	for _, bar in pairs(S.bars) do
		bar.ratio, bar.key, bar.raw, bar.rawAt, bar.rawId = nil, nil, nil, nil, nil
		bar.level, bar.repId, bar.reaction, bar.readyWas, bar.readyKey, bar.readyCount = nil, nil, nil, nil, nil, nil
	end
end

function F.Hover(bar, on)
	bar.hover = on
	if bar.lit then
		bar.lit:SetShown(on == true and (Opt("xpClicks") == true or Opt("xpTooltip") == true))
	end
	if on and Opt("xpTooltip") then
		F.Tip(bar)
	elseif not on and _G.GameTooltip ~= nil then
		local ok, owner = pcall(_G.GameTooltip.GetOwner, _G.GameTooltip)
		if ok and owner == bar.frame then
			_G.GameTooltip:Hide()
		end
	end
	F.Text(bar)
end

function F.ChatLine(bar)
	local data, sample = F.Data(bar)
	if not data or sample then
		return nil
	end
	local value, total = math.floor(data.value), math.floor(data.total)
	if bar.id == "xp" then
		if total <= 0 then
			return nil
		end
		local line = ("%s / %s (%d%%)"):format(Grouped(value), Grouped(total), math.floor(value * 100 / total))
		local ok, level = Ask(_G.UnitLevel, "player")
		if ok == "ok" and ns.Finite(level) then
			line = ("Level %d: %s"):format(level, line)
		end
		local eta = ns.XpStatsText ~= nil and ns.XpStatsText("time") or nil
		if type(eta) == "string" and eta ~= "" then
			line = line .. ", " .. eta
		end
		return line
	end
	local standing = type(data.standing) == "string" and data.standing or nil
	if data.capped or total <= 0 then
		return standing and ("%s: %s"):format(data.name, standing) or data.name
	end
	local line = ("%s / %s (%d%%)"):format(Grouped(value), Grouped(total), math.floor(value * 100 / total))
	return ("%s: %s%s"):format(data.name, standing and (standing .. " ") or "", line)
end

function F.Click(bar, button)
	if Opt("xpClicks") ~= true or button ~= "LeftButton" or not bar.shown then
		return
	end
	local _, ctrl = Ask(_G.IsControlKeyDown)
	local _, shift = Ask(_G.IsShiftKeyDown)
	if ctrl == true then
		local _, sample = F.Data(bar)
		if not sample and ns.XpStatsReset ~= nil then
			print(ns.XpStatsReset() and "Flat UI: the experience and reputation count starts again now."
				or "Flat UI: the experience and reputation count starts with the next login.")
		end
	elseif shift == true then
		local line = F.ChatLine(bar)
		if line and ns.PutInChat ~= nil then
			ns.PutInChat(line)
		end
	elseif bar.id == "rep" and type(_G.ToggleCharacter) == "function" and ns.OpenAfterFight ~= nil then
		ns.OpenAfterFight(function()
			_G.ToggleCharacter("ReputationFrame")
		end, LATER_REP)
	end
end

function F.NewBar(root, id)
	local bar = { id = id }
	local frame = CreateFrame("StatusBar", nil, root)
	ns.Own[frame] = true
	bar.frame = frame
	frame:SetStatusBarTexture(FILE)
	frame:SetMinMaxValues(0, 1)
	frame:SetValue(0)
	bar.rested = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	bar.rested:SetTexture(FILE)
	bar.quest = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
	bar.quest:SetTexture(FILE)
	bar.quest:Hide()
	bar.ticks = {}
	bar.outline = ns.Outline(frame, frame)
	ns.KeepOutline(bar.outline)
	ns.Count(KEY)
	bar.over = CreateFrame("Frame", nil, frame)
	ns.Own[bar.over] = true
	bar.over:SetAllPoints(frame)
	bar.over:SetFrameLevel(frame:GetFrameLevel() + 3)
	bar.text = bar.over:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	bar.lit = bar.over:CreateTexture(nil, "ARTWORK", nil, 3)
	bar.lit:SetAllPoints(frame)
	bar.lit:SetColorTexture(1, 1, 1, HOVER_LIGHT)
	pcall(bar.lit.SetBlendMode, bar.lit, "ADD")
	bar.lit:Hide()
	frame:SetScript("OnEnter", function()
		F.Hover(bar, true)
	end)
	frame:SetScript("OnLeave", function()
		F.Hover(bar, false)
	end)
	frame:SetScript("OnMouseDown", function(_, button)
		bar.pressed = button
	end)
	frame:SetScript("OnMouseUp", function(self, button)
		local wanted = bar.pressed ~= nil and bar.pressed == button
		bar.pressed = nil
		if not wanted then
			return
		end
		local ok, over = pcall(self.IsMouseOver, self)
		if not ok or ns.IsSecret(over) or over ~= false then
			F.Click(bar, button)
		end
	end)
	frame:SetScript("OnHide", function()
		bar.pressed = nil
	end)
	return bar
end

function F.Build()
	if S.frame then
		return S.frame
	end
	local root = CreateFrame("Frame", MOVER, UIParent)
	ns.Own[root] = true
	root:SetFrameStrata("LOW")
	root:SetSize(1, 1)
	S.frame = root
	S.bars.xp, S.bars.rep = F.NewBar(root, "xp"), F.NewBar(root, "rep")
	return root
end

function F.Tip(bar)
	local tip = _G.GameTooltip
	if tip == nil or ns.IsSecret(tip) then
		return
	end
	local lines = F.TipLines(bar)
	if #lines == 0 then
		return
	end
	tip:SetOwner(bar.frame, "ANCHOR_TOP")
	for index, line in ipairs(lines) do
		if index == 1 then
			tip:SetText(line)
		else
			tip:AddLine(line, 1, 1, 1)
		end
	end
	tip:Show()
end

local function Fmt(text, fallback, ...)
	local ok, line = pcall(string.format, type(text) == "string" and text or fallback, ...)
	return ok and line or ""
end

function F.PetLine()
	local okThere, there = Ask(_G.UnitExists, "pet")
	if okThere ~= "ok" or there ~= true then
		return nil
	end
	local ok, have, need = Ask(_G.GetPetExperience)
	if ok ~= "ok" or not (ns.Finite(have) and ns.Finite(need)) or need <= 0 or have < 0 then
		return nil
	end
	local _, level = Ask(_G.UnitLevel, "pet")
	local _, mine = Ask(_G.UnitLevel, "player")
	level = ns.Finite(level) and level > 0 and math.floor(level) or nil
	if level and ns.Finite(mine) and mine > 0 and level >= mine then
		return nil
	end
	local share = math.max(0, math.min(100, math.floor(have * 100 / need)))
	local amount = ("%s / %s (%d%%)"):format(Grouped(math.floor(have)), Grouped(math.floor(need)), share)
	return DIM .. (level and ("Pet, level %d: %s"):format(level, amount) or ("Pet: %s"):format(amount)) .. "|r"
end

function F.TipLines(bar)
	local lines = {}
	local data, sample = F.Data(bar)
	if bar.id == "xp" and data then
		local xp = data
		local percent = xp.total > 0 and math.ceil(xp.value / xp.total * 100) or 0
		lines[1] = Fmt(_G.XP_TEXT, "Experience: %s/%s (%s%%)", Grouped(xp.value), Grouped(xp.total), tostring(percent))
		if xp.total > 0 and xp.value < xp.total then
			local left = xp.total - xp.value
			lines[2] = ("To level: %s (%d%%)"):format(Grouped(math.floor(left)), math.floor(left / xp.total * 100 + 0.5))
		end
		local ok, id, name, factor = "none", nil, nil, nil
		if not sample then
			ok, id, name, factor = Ask(_G.GetRestState)
		end
		if ok == "ok" and id ~= nil and type(name) == "string" and ns.Finite(factor) then
			lines[#lines + 1] = Fmt(_G.EXHAUST_TOOLTIP1, "You are %s. (%d%% of normal experience)", name, factor * 100)
			local _, resting = Ask(_G.IsResting)
			if resting ~= true and (id == 4 or id == 5) and type(_G.EXHAUST_TOOLTIP2) == "string" then
				lines[#lines + 1] = _G.EXHAUST_TOOLTIP2
			end
		end
		if xp.rested > 0 then
			local share = RestedShare(xp)
			local past = xp.total > 0 and xp.value + xp.rested > xp.total
			lines[#lines + 1] = RestedCode() .. "Rested: " .. Grouped(math.floor(xp.rested))
				.. (xp.total > 0 and (" (%d%% of the level)"):format(share) or "") .. (past and ", into the next level" or "") .. "|r"
		end
		local _, resting = Ask(_G.IsResting)
		if (sample and xp.resting) or (not sample and resting == true) then
			lines[#lines + 1] = RestedCode() .. "Resting: rested experience builds up here.|r"
		end
		local pet = not sample and F.PetLine() or nil
		if pet then
			lines[#lines + 1] = pet
		end
		local more = not sample and ns.XpStatsLines ~= nil and ns.XpStatsLines(Opt("xpQuest") == true, Opt("xpStatsTip") == true) or nil
		for _, line in ipairs(type(more) == "table" and more or {}) do
			lines[#lines + 1] = line
		end
	elseif bar.id == "rep" and data then
		local rep = data
		lines[1] = rep.name
		if rep.standing then
			lines[#lines + 1] = rep.standing
		end
		if not rep.capped then
			local share = rep.total > 0 and math.floor(rep.value / rep.total * 100) or 0
			lines[#lines + 1] = ("%s / %s (%d%%)"):format(Grouped(math.floor(rep.value)), Grouped(math.floor(rep.total)), share)
			local following = nil
			if not (rep.blue or rep.friend or rep.standing == "Paragon") then
				local label = _G["FACTION_STANDING_LABEL" .. tostring(rep.reaction + 1)]
				following = type(label) == "string" and label ~= "" and label or nil
			end
			lines[#lines + 1] = ("%s: %s"):format(following and ("To " .. following) or "To the next standing",
				Grouped(math.max(0, math.floor(rep.total - rep.value))))
		end
		local more = not sample and Opt("xpStatsTip") == true and ns.XpStatsRepLines ~= nil and ns.XpStatsRepLines() or nil
		for _, line in ipairs(type(more) == "table" and more or {}) do
			lines[#lines + 1] = line
		end
		if rep.followed then
			lines[#lines + 1] = "The last faction you gained reputation with."
		end
	end
	if #lines > 0 and sample then
		lines[#lines + 1] = DIM .. "A sample while test mode is on.|r"
	elseif #lines > 0 and Opt("xpClicks") == true then
		local hint = InCombatLockdown() and "Click: your reputations, after the fight. Shift-click: put this in chat"
			or "Click: your reputations. Shift-click: put this in chat"
		lines[#lines + 1] = DIM .. (bar.id == "rep" and hint or "Shift-click: put this in chat") .. "|r"
		lines[#lines + 1] = DIM .. "Ctrl-click: count this session from now|r"
	end
	return lines
end

function F.Line(bar)
	local mode = Opt("xpText")
	local data, sample = F.Data(bar)
	if bar.id == "xp" and data then
		local xp, line = data, nil
		local value, total = math.floor(xp.value), math.floor(xp.total)
		if mode == "game" then
			line = Fmt(_G.XP_STATUS_BAR_TEXT, "%s / %s", Grouped(value), Grouped(total))
		elseif mode ~= "hide" and total > 0 then
			line = ns.XpText(value, total, nil, mode)
		end
		if line == "" then
			line = nil
		end
		local rested = line and Opt("xpTextRested") == true and Opt("xpRested") == true and RestedWords(xp) or nil
		if rested then
			line = line .. "  " .. rested
		end
		local extra
		if sample then
			extra = SAMPLE_STATS[Opt("xpStats")]
		else
			extra = ns.XpStatsText ~= nil and ns.XpStatsText(Opt("xpStats")) or nil
		end
		if type(extra) == "string" and extra ~= "" then
			line = line and (line .. ", " .. extra) or extra
		end
		return line
	end
	if bar.id == "rep" and data then
		local rep, line = data, nil
		local value, total = math.floor(rep.value), math.floor(rep.total)
		if mode == "game" then
			line = rep.capped and rep.name or ("%s %s / %s"):format(rep.name, Grouped(value), Grouped(total))
		elseif mode ~= "hide" then
			line = rep.capped and rep.name or (total > 0 and ns.XpText(value, total, rep.name, mode) or rep.name)
		end
		local extra
		if sample then
			extra = SAMPLE_REP_STATS[Opt("xpRepStats")]
		else
			extra = ns.XpStatsRepText ~= nil and ns.XpStatsRepText(Opt("xpRepStats")) or nil
		end
		if type(extra) == "string" and extra ~= "" then
			line = line and (line .. ", " .. extra) or extra
		end
		return line
	end
	return nil
end

function F.TextShown(bar)
	local when = Opt("xpTextWhen")
	if when == "always" or bar.hover then
		return true
	elseif when == "hover" then
		return false
	end
	local ok, value = Ask(type(_G.C_CVar) == "table" and _G.C_CVar.GetCVar or nil, "xpBarText")
	if ok == "ok" and value == "1" then
		return true
	end
	local manager = Frame(MANAGER)
	if manager then
		local okLock, locked = pcall(rawget, manager, "textLocked")
		return okLock and not ns.IsSecret(locked) and locked == true
	end
	return false
end

function F.TextStop(bar)
	if bar.textAnim then
		bar.textAnim:Hide()
	end
	bar.textTo = nil
end

function F.TextStep(bar, anim, elapsed)
	bar.textT = bar.textT + (ns.Finite(elapsed) and elapsed or 0)
	local run = bar.textSpan > 0 and math.min(bar.textT / bar.textSpan, 1) or 1
	bar.text:SetAlpha(bar.textFrom + (bar.textTo - bar.textFrom) * run)
	if run >= 1 then
		anim:Hide()
		if bar.textTo == 0 then
			bar.text:Hide()
		end
	end
end

function F.TextFade(bar, to)
	local text, anim = bar.text, bar.textAnim
	local running = F.Running(anim)
	if running and bar.textTo == to then
		return
	end
	local ok, alpha = pcall(text.GetAlpha, text)
	alpha = ok and ns.Finite(alpha) and alpha or to
	if math.abs(alpha - to) < 0.01 then
		if running then
			anim:Hide()
		end
		bar.textTo = to
		text:SetAlpha(to)
		if to == 0 then
			text:Hide()
		end
		return
	end
	if not anim then
		anim = CreateFrame("Frame", nil, bar.over)
		ns.Own[anim] = true
		anim:Hide()
		anim:SetScript("OnUpdate", function(self, elapsed)
			F.TextStep(bar, self, elapsed)
		end)
		bar.textAnim = anim
	end
	bar.textFrom, bar.textTo, bar.textT = alpha, to, 0
	bar.textSpan = (to == 1 and TEXT_IN or TEXT_OUT) * math.abs(to - alpha)
	anim:Show()
end

function F.Text(bar)
	local text, line = bar.text, F.Line(bar)
	if not (line and bar.shown and F.TextShown(bar)) then
		if bar.shown and text:IsShown() then
			F.TextFade(bar, 0)
		else
			F.TextStop(bar)
			text:Hide()
		end
		return
	end
	local size = Opt("xpTextSize")
	if bar.fontSize ~= size then
		bar.fontSize = size
		ns.TextStyle(text, { percent = size, flags = "OUTLINE" })
	end
	local place = Opt("xpTextPlace")
	if bar.place ~= place then
		bar.place = place
		text:ClearAllPoints()
		if place == "above" then
			text:SetPoint("BOTTOM", bar.frame, "TOP", 0, 2)
		elseif place == "right" then
			text:SetPoint("LEFT", bar.frame, "RIGHT", 4, 0)
		else
			text:SetPoint("CENTER", bar.frame, "CENTER", 0, 1)
		end
	end
	text:SetText(line)
	if not text:IsShown() then
		F.TextStop(bar)
		text:SetAlpha(0)
		text:Show()
	end
	F.TextFade(bar, 1)
end

function F.Ticks(bar, width, height)
	local count = tonumber(Opt("xpTicks")) or 0
	local r, g, b = ns.Colour("general.border")
	for index = 1, math.max(count - 1, #bar.ticks) do
		local tick = bar.ticks[index]
		if index < count then
			if not tick then
				tick = bar.over:CreateTexture(nil, "ARTWORK", nil, 2)
				bar.ticks[index] = tick
			end
			tick:ClearAllPoints()
			tick:SetPoint("TOPLEFT", bar.frame, "TOPLEFT", width * index / count - 0.5, 0)
			tick:SetSize(1, height)
			tick:SetColorTexture(r, g, b, 1)
			tick:Show()
		elseif tick then
			tick:Hide()
		end
	end
end

function F.Art()
	if Opt("xpArt") ~= "game" then
		return false
	end
	if S.artThere == nil then
		local api, ok, info = _G.C_Texture, false, nil
		if type(api) == "table" and not ns.IsSecret(api) and type(api.GetAtlasInfo) == "function" then
			ok, info = pcall(api.GetAtlasInfo, ART.xp)
		end
		S.artThere = ok and not ns.IsSecret(info) and type(info) == "table"
	end
	return S.artThere
end

function F.Look(bar, index, width, height, gap)
	local frame = bar.frame
	frame:ClearAllPoints()
	frame:SetPoint("TOP", S.frame, "TOP", 0, -(index - 1) * (height + gap))
	frame:SetSize(width, height)
	bar.tall = height
	local art = F.Art()
	if not art then
		local file = Dark() and FILE or ns.BarTexture(Opt("xpTexture")) or FILE
		if bar.file ~= file then
			bar.file = file
			frame:SetStatusBarTexture(file)
		end
	elseif not bar.back then
		bar.back = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
		pcall(bar.back.SetAtlas, bar.back, ART.back)
		bar.back:SetAllPoints(frame)
	end
	if bar.back then
		bar.back:SetShown(art and Opt("xpBack") == true)
	end
	ns.SetOutline(bar.outline, true, Opt("xpBack") and not art)
	ns.SetOutlineBare(bar.outline, not Opt("xpFrame"))
	if Dark() then
		local trough, hairline = DARK_LOOK.trough, DARK_LOOK.hairline
		local alpha = ns.OutlineBackdropAlpha(bar.outline)
		if ns.WindowOpacity ~= nil then
			alpha = ns.WindowOpacity(alpha)
		end
		ns.SetOutlineFill(bar.outline, trough[1], trough[2], trough[3], alpha)
		ns.SetOutlineColour(bar.outline, hairline[1], hairline[2], hairline[3])
	else
		ns.SetOutlineFill(bar.outline, nil, nil, nil, nil)
		ns.SetOutlineColour(bar.outline, nil, nil, nil)
	end
	F.Ticks(bar, width, height)
end

function F.ColourPath(bar, data)
	if bar.id == "xp" then
		return KEY .. "." .. (Opt("xpRested") == true and data and data.state == 1 and "xpRestedColour" or "xpColour")
	end
	return Opt("xpRepMode") == "one" and KEY .. ".xpRepColour" or nil
end

function F.Colour(bar)
	local data = F.Data(bar)
	if bar.id == "xp" then
		return ns.Colour(F.ColourPath(bar, data))
	end
	local rep = data
	if Opt("xpRepMode") == "one" then
		return ns.Colour(KEY .. ".xpRepColour")
	end
	local rgb = rep and (rep.blue and BLUE or REACTION[rep.reaction]) or GREEN
	return rgb[1], rgb[2], rgb[3]
end

function F.Key(bar, data, sample)
	if sample or not data then
		return "sample"
	elseif bar.id == "xp" then
		local ok, level = Ask(_G.UnitLevel, "player")
		return "xp:" .. tostring(ok == "ok" and ns.Finite(level) and level or "?")
	end
	return "rep:" .. tostring(data.id) .. ":" .. tostring(data.standing or data.reaction)
end

function F.EaseEnd(bar, hide)
	if not bar.easing then
		return
	end
	bar.easing, bar.at, bar.flashing = false, nil, nil
	bar.frame:SetValue(bar.to or bar.ratio or 0)
	F.Edge(bar, bar.to or bar.ratio or 0)
	if bar.gain then
		bar.gain:Hide()
	end
	if hide and bar.anim then
		bar.anim:Hide()
	end
end

function F.PlaceGain(bar, width)
	local gain, left = bar.gain, bar.from * width
	bar.easeWidth = width
	gain:ClearAllPoints()
	if bar.flashing then
		gain:SetAllPoints(bar.frame)
		return
	end
	gain:SetPoint("TOPLEFT", bar.frame, "TOPLEFT", left, 0)
	gain:SetPoint("BOTTOMLEFT", bar.frame, "BOTTOMLEFT", left, 0)
	gain:SetWidth(math.max((bar.to - bar.from) * width, 1))
end

function F.EaseStep(bar, elapsed)
	if not bar.easing then
		bar.anim:Hide()
		return
	end
	bar.t = bar.t + (ns.Finite(elapsed) and elapsed or 0)
	if bar.flashing then
		local fade = math.min(bar.t / EASE_FLASH, 1)
		bar.gain:SetAlpha(FLASH_ALPHA * (1 - fade) ^ 2)
		if fade >= 1 then
			F.EaseEnd(bar, true)
		end
		return
	end
	local fill, glow = math.min(bar.t / EASE_FILL, 1), math.min(bar.t / EASE_GLOW, 1)
	bar.at = bar.from + (bar.to - bar.from) * (1 - (1 - fill) ^ 2)
	bar.frame:SetValue(bar.at)
	F.Edge(bar, bar.at)
	bar.gain:SetAlpha(GLOW_ALPHA * (1 - glow))
	if fill >= 1 and glow >= 1 then
		F.EaseEnd(bar, true)
	end
end

function F.Parts(bar)
	if not bar.anim then
		local anim = CreateFrame("Frame", nil, bar.frame)
		ns.Own[anim] = true
		anim:Hide()
		anim:SetScript("OnUpdate", function(_, elapsed)
			F.EaseStep(bar, elapsed)
		end)
		anim:SetScript("OnHide", function()
			F.EaseEnd(bar, false)
		end)
		bar.anim = anim
		bar.gain = bar.over:CreateTexture(nil, "ARTWORK", nil, 1)
		bar.gain:SetColorTexture(1, 1, 1, 1)
		pcall(bar.gain.SetBlendMode, bar.gain, "ADD")
		bar.gain:Hide()
	end
end

function F.Ease(bar, from, to, width)
	F.Parts(bar)
	bar.from, bar.to, bar.t, bar.easing, bar.at, bar.flashing = from, to, 0, true, from, nil
	bar.frame:SetValue(from)
	F.PlaceGain(bar, width)
	bar.gain:SetVertexColor(1, 1, 1, 1)
	bar.gain:SetAlpha(GLOW_ALPHA)
	bar.gain:Show()
	bar.anim:Show()
end

function F.Flash(bar, ratio, width, rgb)
	F.Parts(bar)
	bar.from, bar.to, bar.t, bar.easing, bar.at, bar.flashing = ratio, ratio, 0, true, ratio, true
	bar.frame:SetValue(ratio)
	F.PlaceGain(bar, width)
	bar.gain:SetVertexColor(rgb[1], rgb[2], rgb[3], 1)
	bar.gain:SetAlpha(FLASH_ALPHA)
	bar.gain:Show()
	bar.anim:Show()
end

function F.Rose(bar, data, sample)
	if sample or not data then
		return nil
	end
	local okSeen, seen = pcall(bar.frame.IsVisible, bar.frame)
	seen = okSeen and seen == true
	if bar.id == "xp" then
		local ok, level = Ask(_G.UnitLevel, "player")
		if ok ~= "ok" or not ns.Finite(level) then
			return nil
		end
		local was = bar.level
		bar.level = level
		return (seen and ns.Finite(was) and level > was) and FLASH_GOLD or nil
	end
	local id, reaction = data.id, data.reaction
	local wasId, was = bar.repId, bar.reaction
	bar.repId, bar.reaction = id, reaction
	if seen and wasId ~= nil and wasId == id and ns.Finite(was) and ns.Finite(reaction) and reaction > was then
		local r, g, b = F.Colour(bar)
		return { r, g, b }
	end
	return nil
end

function F.Value(bar, ratio, key, sample, width, flash)
	local smooth = Opt("xpSmooth") == true and not sample
	local before = bar.key == key and bar.ratio or nil
	if smooth and flash then
		F.EaseEnd(bar, false)
		F.Flash(bar, ratio, width, flash)
	elseif smooth and bar.easing and before ~= nil and math.abs(ratio - before) < EASE_LEAST then
		bar.to = ratio
		if bar.easeWidth ~= width then
			F.PlaceGain(bar, width)
		end
	elseif smooth and before ~= nil and ratio > before + EASE_LEAST then
		F.Ease(bar, (bar.easing and not bar.flashing and bar.at) or before, ratio, width)
	else
		F.EaseEnd(bar, true)
		bar.frame:SetValue(ratio)
	end
	bar.ratio, bar.key = ratio, key
end

function F.FloatStep(bar, elapsed)
	bar.floatT = bar.floatT + (ns.Finite(elapsed) and elapsed or 0)
	local done = math.min(bar.floatT / (bar.floatSpan or FLOAT_TIME), 1)
	bar.float:SetPoint("BOTTOM", bar.frame, "TOPLEFT", bar.floatX, bar.floatY + FLOAT_RISE * (1 - (1 - done) ^ 2))
	bar.float:SetAlpha(1 - done * done)
	if done >= 1 then
		bar.floatAnim:Hide()
	end
end

function F.Float(bar, gained, ratio, width, word, rgb)
	local okSeen, seen = pcall(bar.frame.IsVisible, bar.frame)
	if not (okSeen and seen == true) then
		return
	end
	if not bar.float then
		local host = bar.floatHost
		if not host then
			host = CreateFrame("Frame", nil, bar.frame)
			ns.Own[host] = true
			host:SetAllPoints(bar.frame)
			host:SetFrameStrata("HIGH")
			bar.floatHost = host
		end
		bar.float = ns.OwnText(host, "OVERLAY", "GameFontHighlightSmall")
		if not bar.float then
			return
		end
		bar.float:Hide()
		local anim = CreateFrame("Frame", nil, bar.frame)
		ns.Own[anim] = true
		anim:Hide()
		anim:SetScript("OnUpdate", function(_, elapsed)
			F.FloatStep(bar, elapsed)
		end)
		anim:SetScript("OnHide", function()
			bar.float:Hide()
		end)
		bar.floatAnim = anim
	end
	local text, size = bar.float, Opt("xpTextSize")
	if bar.floatSize ~= size then
		bar.floatSize = size
		ns.TextStyle(text, { percent = size, flags = "OUTLINE" })
	end
	if rgb then
		text:SetTextColor(rgb[1], rgb[2], rgb[3], 1)
	elseif bar.id == "xp" then
		text:SetTextColor(1, 1, 1, 1)
	else
		local r, g, b = F.Colour(bar)
		text:SetTextColor(r, g, b, 1)
	end
	text:SetText(word or ("+" .. Grouped(gained)))
	bar.floatSpan = (word and FLOAT_TIME * FLOAT_WORD) or FLOAT_TIME
	local okWide, wide = pcall(text.GetStringWidth, text)
	local half = (okWide and ns.Finite(wide) and wide > 0) and wide / 2 + 2 or FLOAT_EDGE
	bar.floatX = math.max(math.min(ratio * width, width - half), math.min(half, width / 2))
	bar.floatY = 2
	if Opt("xpTextPlace") == "above" and bar.text:IsShown() then
		local okHeight, tall = pcall(bar.text.GetStringHeight, bar.text)
		bar.floatY = 2 + ((okHeight and ns.Finite(tall) and tall > 0) and tall or 10) + 1
	end
	bar.floatT = 0
	text:ClearAllPoints()
	text:SetPoint("BOTTOM", bar.frame, "TOPLEFT", bar.floatX, bar.floatY)
	text:SetAlpha(1)
	text:Show()
	bar.floatAnim:Show()
end

function F.Running(anim)
	if not anim then
		return false
	end
	local ok, shown = pcall(anim.IsShown, anim)
	return ok and shown == true
end

function ns.XpBarLively()
	if not ns.XpOwn() then
		return false
	end
	for _, bar in pairs(S.bars) do
		if bar.shown then
			if bar.easing then
				return true
			end
			if F.Running(bar.floatAnim) or F.Running(bar.questAnim) then
				return true
			end
		end
	end
	return false
end

function F.SampleGain()
	if not ns.XpOwn() then
		return
	end
	local float, smooth, width = Opt("xpGainText") == true, Opt("xpSmooth") == true, F.Width()
	S.sampleRound = (S.sampleRound or 0) % 3 + 1
	for _, bar in pairs(S.bars) do
		if bar.shown then
			local ratio = ns.Finite(bar.ratio) and bar.ratio or 0
			local _, level = Ask(_G.UnitLevel, "player")
			local word = S.sampleXp and SAMPLE_LEVEL or (ns.Finite(level) and level + 1) or nil
			local rise = bar.id == "xp" and S.sampleRound == 3 and word ~= nil
			if float and rise then
				F.Float(bar, 0, 0.5, width, ("Level %d"):format(word), FLASH_GOLD)
			elseif float then
				F.Float(bar, bar.id == "xp" and 1240 or 75, ratio, width)
			end
			if smooth and rise and not bar.easing then
				F.Flash(bar, ratio, width, FLASH_GOLD)
			elseif smooth and ratio > 0 and not bar.easing then
				F.Ease(bar, math.max(0, ratio - SAMPLE_STRETCH), ratio, width)
			end
		end
	end
end

function F.Change(bar, data, sameKey, ratio, width, flash)
	local delta
	if bar.id == "xp" then
		delta = (sameKey and ns.Finite(bar.raw)) and math.max(data.value - bar.raw, 0) or 0
		bar.raw = data.value
	else
		local same = bar.rawId == data.id and ns.Finite(bar.rawAt) and ns.Finite(data.at) and (sameKey or not data.renown)
		delta = same and data.at - bar.rawAt or 0
		bar.raw, bar.rawAt, bar.rawId = data.value, ns.Finite(data.at) and data.at or nil, data.id
	end
	if Opt("xpGainText") ~= true then
		return
	elseif flash and bar.id == "xp" and ns.Finite(bar.level) then
		F.Float(bar, 0, 0.5, width, ("Level %d"):format(bar.level), FLASH_GOLD)
	elseif flash and type(data.standing) == "string" and data.standing ~= "" then
		F.Float(bar, 0, ratio, width, data.standing, flash)
	elseif delta >= 1 then
		F.Float(bar, math.floor(delta), ratio, width)
	elseif delta <= -1 then
		F.Float(bar, 0, ratio, width, "-" .. Grouped(math.floor(-delta)), LOSS)
	end
end

function F.QuestGlow(bar, from, to, width)
	if not bar.questAnim then
		local glow = bar.over:CreateTexture(nil, "ARTWORK", nil, 1)
		glow:SetTexture(FILE)
		pcall(glow.SetBlendMode, glow, "ADD")
		glow:Hide()
		bar.questGlow = glow
		local anim = CreateFrame("Frame", nil, bar.frame)
		ns.Own[anim] = true
		anim:Hide()
		anim:SetScript("OnUpdate", function(self, elapsed)
			bar.questT = bar.questT + (ns.Finite(elapsed) and elapsed or 0)
			local fade = math.min(bar.questT / EASE_GLOW, 1)
			glow:SetAlpha(GLOW_ALPHA * (1 - fade))
			if fade >= 1 then
				self:Hide()
			end
		end)
		anim:SetScript("OnHide", function(self)
			glow:Hide()
			self:Hide()
		end)
		bar.questAnim = anim
	end
	local glow, left = bar.questGlow, from * width
	local qr, qg, qb = ns.Colour(KEY .. ".xpQuestColour")
	glow:ClearAllPoints()
	glow:SetPoint("TOPLEFT", bar.frame, "TOPLEFT", left, 0)
	glow:SetPoint("BOTTOMLEFT", bar.frame, "BOTTOMLEFT", left, 0)
	glow:SetWidth(math.max((to - from) * width, 1))
	glow:SetVertexColor(qr, qg, qb, 1)
	glow:SetAlpha(GLOW_ALPHA)
	glow:Show()
	bar.questT = 0
	bar.questAnim:Show()
end

function F.BandParts(bar)
	if bar.tip then
		return
	end
	local frame = bar.frame
	bar.tip = frame:CreateTexture(nil, "ARTWORK", nil, 1)
	bar.tip:SetTexture(FILE)
	bar.bloom = frame:CreateTexture(nil, "ARTWORK", nil, 2)
	bar.bloom:SetTexture(SPARK_FILE)
	pcall(bar.bloom.SetBlendMode, bar.bloom, "ADD")
	bar.spark = frame:CreateTexture(nil, "ARTWORK", nil, 3)
	bar.spark:SetTexture(FILE)
end

function F.Edge(bar, at)
	if not bar.banded then
		return
	end
	local reach = (ns.Finite(at) and at or 0) * (bar.bandWidth or 0)
	local on = reach >= 1
	bar.tip:SetWidth(math.max(math.min(BAND.tip, reach), 1))
	bar.tip:SetShown(on)
	bar.spark:SetShown(on)
	bar.bloom:SetShown(on)
end

function F.Unband(bar, r, g, b)
	if not bar.banded then
		return
	end
	bar.banded = nil
	bar.tip:Hide()
	bar.spark:Hide()
	bar.bloom:Hide()
	local ok, fill = pcall(bar.frame.GetStatusBarTexture, bar.frame)
	if ok and fill ~= nil and not ns.IsSecret(fill) then
		pcall(fill.SetVertexColor, fill, r, g, b, 1)
	end
end

function F.Band(bar, stops, width)
	local ok, fill = pcall(bar.frame.GetStatusBarTexture, bar.frame)
	if not ok or fill == nil or ns.IsSecret(fill) then
		F.Unband(bar, stops.main[1], stops.main[2], stops.main[3])
		return
	end
	F.BandParts(bar)
	Grade(fill, stops.deep, 1, stops.main, 1)
	local tall = ns.Finite(bar.tall) and bar.tall or 8
	local tip, spark, bloom = bar.tip, bar.spark, bar.bloom
	tip:ClearAllPoints()
	tip:SetPoint("TOPRIGHT", fill, "TOPRIGHT", 0, 0)
	tip:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
	tip:SetVertexColor(stops.tip[1], stops.tip[2], stops.tip[3], 1)
	Grade(tip, stops.main, 1, stops.tip, 1)
	spark:ClearAllPoints()
	spark:SetPoint("TOP", fill, "TOPRIGHT", 0, 0)
	spark:SetPoint("BOTTOM", fill, "BOTTOMRIGHT", 0, 0)
	spark:SetWidth(BAND.spark)
	spark:SetVertexColor(stops.spark[1], stops.spark[2], stops.spark[3], 1)
	bloom:ClearAllPoints()
	bloom:SetPoint("CENTER", fill, "RIGHT", 0, 0)
	bloom:SetSize(math.max(BAND.narrowest, tall * BAND.wide), tall * BAND.tall)
	bloom:SetVertexColor(stops.bloom[1], stops.bloom[2], stops.bloom[3], BAND.glow)
	bar.banded, bar.bandWidth = true, width
end

function F.RestParts(bar)
	if bar.mark then
		return
	end
	bar.markGlow = bar.over:CreateTexture(nil, "ARTWORK", nil, 0)
	bar.markGlow:SetTexture(SPARK_FILE)
	pcall(bar.markGlow.SetBlendMode, bar.markGlow, "ADD")
	bar.mark = bar.over:CreateTexture(nil, "ARTWORK", nil, 4)
	bar.mark:SetTexture(FILE)
	bar.restIcon = bar.over:CreateTexture(nil, "OVERLAY", nil, 1)
	bar.restIcon:SetTexture(REST_ICON.file)
	bar.restIcon:SetTexCoord(0, 0.5, 0, 0.421875)
end

function F.RestHide(bar)
	bar.rested:Hide()
	if bar.mark then
		bar.mark:Hide()
		bar.markGlow:Hide()
	end
end

function F.Rested(bar, xp, sample, ratio, width, art, questReach)
	local stretch = bar.rested
	local on = Opt("xpRested") == true
	if not (on and xp and ns.Finite(xp.rested) and xp.rested > 0 and xp.total > 0) then
		F.RestHide(bar)
	else
		F.RestParts(bar)
		local tall = ns.Finite(bar.tall) and bar.tall or 8
		local reach = math.max(ratio, math.min((xp.value + xp.rested) / xp.total, 1))
		local left = ratio * width
		local inset = questReach > ratio and math.floor(tall * REST.inset + 0.5) or 0
		if tall - 2 * inset < REST.least then
			inset = 0
		end
		stretch:ClearAllPoints()
		stretch:SetPoint("TOPLEFT", bar.frame, "TOPLEFT", left, -inset)
		stretch:SetPoint("BOTTOMLEFT", bar.frame, "BOTTOMLEFT", left, inset)
		stretch:SetWidth(math.max((reach - ratio) * width, 1))
		if art and not bar.restedArt then
			bar.restedArt = true
			pcall(stretch.SetAtlas, stretch, ART.rested)
		elseif not art and bar.restedArt then
			bar.restedArt = nil
			stretch:SetTexture(FILE)
		end
		local rr, rg, rb = ns.Colour(KEY .. ".xpRestedColour")
		local rested = { rr, rg, rb }
		local low, high, mark, glow
		if art then
			low, high, mark, glow = { 1, 1, 1 }, { 1, 1, 1 }, ART_MARK, BLUE
		elseif Dark() then
			local stops = Stops(KEY .. ".xpRestedColour", rr, rg, rb)
			low, high, mark, glow = stops.main, stops.tip, stops.spark, stops.bloom
		else
			low, high, mark, glow = rested, Mix(rested, REST.pale), Mix(rested, MARK.light), rested
		end
		stretch:SetVertexColor(high[1], high[2], high[3], REST.solid)
		Grade(stretch, low, REST.low, high, REST.high)
		stretch:Show()
		local size = Dark() and MARK.dark or MARK.flat
		local x = math.max(0, math.min(reach * width - size / 2, width - size))
		bar.mark:ClearAllPoints()
		bar.mark:SetPoint("TOPLEFT", bar.frame, "TOPLEFT", x, 0)
		bar.mark:SetSize(size, tall)
		bar.mark:SetVertexColor(mark[1], mark[2], mark[3], 1)
		bar.mark:Show()
		bar.markGlow:ClearAllPoints()
		bar.markGlow:SetPoint("CENTER", bar.frame, "TOPLEFT", x + size / 2, -tall / 2)
		bar.markGlow:SetSize(math.max(MARK.narrowest, tall * MARK.wide), tall * MARK.tall)
		bar.markGlow:SetVertexColor(glow[1], glow[2], glow[3], MARK.glow)
		bar.markGlow:Show()
	end
	local resting = false
	if on and xp then
		if sample then
			resting = xp.resting == true
		else
			local _, now = Ask(_G.IsResting)
			resting = now == true
		end
	end
	if resting then
		F.RestParts(bar)
		local tall = ns.Finite(bar.tall) and bar.tall or 8
		local side = math.max(REST_ICON.least, tall + REST_ICON.extra)
		bar.restIcon:ClearAllPoints()
		bar.restIcon:SetPoint("RIGHT", bar.frame, "LEFT", -REST_ICON.gap, 0)
		bar.restIcon:SetSize(side, side)
		bar.restIcon:Show()
	elseif bar.restIcon then
		bar.restIcon:Hide()
	end
end

function F.Fill(bar, width)
	local data, sample = F.Data(bar)
	local ratio = 0
	if data then
		local total = data.total
		ratio = total > 0 and math.max(0, math.min(data.value / total, 1)) or 0
	end
	local key = F.Key(bar, data, sample)
	local real = data ~= nil and not sample and ns.Finite(data.value)
	local flash, sameKey = F.Rose(bar, data, sample), bar.key == key
	F.Value(bar, ratio, key, sample, width, flash)
	local art = F.Art()
	if art then
		local atlas
		if bar.id == "xp" then
			atlas = Opt("xpRested") == true and data and data.state == 1 and ART.rested or ART.xp
		else
			atlas = data and (data.blue and ART.blue or ART.rep[data.reaction]) or nil
		end
		atlas = atlas or ART.rep[5]
		if bar.file ~= atlas then
			bar.file = atlas
			if not pcall(bar.frame.SetStatusBarTexture, bar.frame, atlas) then
				S.artThere = false
			end
		end
		F.Unband(bar, 1, 1, 1)
		bar.frame:SetStatusBarColor(1, 1, 1, 1)
	else
		local r, g, b = F.Colour(bar)
		if Dark() then
			local stops = Stops(F.ColourPath(bar, data), r, g, b)
			bar.frame:SetStatusBarColor(stops.main[1], stops.main[2], stops.main[3], 1)
			F.Band(bar, stops, width)
		else
			F.Unband(bar, r, g, b)
			bar.frame:SetStatusBarColor(r, g, b, 1)
		end
	end
	F.Edge(bar, bar.easing and bar.at or ratio)
	if real then
		F.Change(bar, data, sameKey, ratio, width, flash)
	else
		bar.raw, bar.rawAt, bar.rawId = nil, nil, nil
	end
	local xp = bar.id == "xp" and data or nil
	local quest = bar.quest
	local ready, counted, count, seeded = 0, false, 0, false
	if bar.id == "xp" and Opt("xpQuest") == true and xp ~= nil and xp.total > 0 then
		local state = not sample and ns.XpQuestState ~= nil and ns.XpQuestState() or nil
		if sample then
			ready = SAMPLE_QUEST
		elseif type(state) == "table" then
			ready, count = state.xp, state.count
			counted = real and state.known == true and ns.Finite(ready) and ns.Finite(count)
			seeded = state.seed == true
		end
	end
	local questReach = 0
	if ns.Finite(ready) and ready > 0 then
		questReach = math.max(0, math.min((xp.value + ready) / xp.total, 1))
		local qr, qg, qb = ns.Colour(KEY .. ".xpQuestColour")
		quest:ClearAllPoints()
		quest:SetPoint("TOPLEFT", bar.frame, "TOPLEFT", 0, 0)
		quest:SetPoint("BOTTOMLEFT", bar.frame, "BOTTOMLEFT", 0, 0)
		quest:SetWidth(math.max(questReach * width, 1))
		quest:SetVertexColor(qr, qg, qb, QUEST_ALPHA)
		quest:Show()
	else
		quest:Hide()
	end
	F.Rested(bar, xp, sample, ratio, width, art, questReach)
	local was = not seeded and bar.readyKey == key and bar.readyWas or nil
	local countWas = not seeded and bar.readyKey == key and bar.readyCount or nil
	bar.readyWas, bar.readyKey, bar.readyCount = counted and ready or nil, counted and key or nil, counted and count or nil
	if was and countWas and ready > was and count > countWas and Opt("xpSmooth") == true then
		local okSeen, seen = pcall(bar.frame.IsVisible, bar.frame)
		local from = math.min((xp.value + was) / xp.total, 1)
		local to = math.min((xp.value + ready) / xp.total, 1)
		if okSeen and seen == true and to - from > EASE_LEAST then
			F.QuestGlow(bar, from, to, width)
		end
	end
end

function F.DefaultSpot(height)
	local first = ns.OwnOn() and ns.OwnBarFrame(1) or Frame("MainActionBar")
	local left, bottom, width, tall = nil, nil, nil, nil
	if first then
		left, bottom, width, tall = ns.MoverRect(first)
	end
	if not left then
		return nil
	end
	local low, high
	for _, name in ipairs(CONTAINERS) do
		local container = Frame(name)
		if container and ns.MoverShown(container) then
			local l, b, _, h = ns.MoverRect(container)
			if l then
				low, high = math.min(low or b, b), math.max(high or b + h, b + h)
			end
		end
	end
	local y = low and (low + high) / 2 - height / 2 or bottom + tall + 4
	return left + width / 2, y
end

function F.Place()
	local root = S.frame
	if not root then
		return
	end
	local point, x, y = "BOTTOM", ns.MoverSpot(MOVER, "BOTTOM")
	if S.block then
		point, x, y = S.block.point, S.block.x, S.block.y
	elseif not x then
		local _, height = root:GetSize()
		x, y = F.DefaultSpot(height)
	end
	if not x then
		x, y = UIParent:GetWidth() / 2, 60
	end
	local now = S.placed
	if not (now and now.point == point and math.abs(now.x - x) < 0.01 and math.abs(now.y - y) < 0.01) then
		S.placed = { point = point, x = x, y = y }
		root:ClearAllPoints()
		root:SetPoint(point, UIParent, "BOTTOMLEFT", x, y)
	end
end

function F.Update(layout)
	local root = F.Build()
	local list = F.List()
	local width, height, gap = F.Width(), Opt("xpHeight"), Opt("xpGap")
	local shown = {}
	for index, id in ipairs(list) do
		shown[id] = index
	end
	local mouse = Opt("xpTooltip") or Opt("xpTextWhen") == "hover" or Opt("xpClicks") == true
	for id, bar in pairs(S.bars) do
		bar.shown = shown[id] ~= nil
		if bar.shown then
			F.Look(bar, shown[id], width, height, gap)
			F.Fill(bar, width)
			bar.frame:EnableMouse(mouse)
			bar.frame:Show()
		else
			F.EaseEnd(bar, true)
			bar.frame:Hide()
			bar.hover, bar.pressed = false, nil
			bar.lit:Hide()
			bar.ratio, bar.key, bar.raw, bar.rawAt, bar.rawId = nil, nil, nil, nil, nil
			bar.level, bar.repId, bar.reaction, bar.readyWas, bar.readyKey, bar.readyCount = nil, nil, nil, nil, nil, nil
		end
		F.Text(bar)
	end
	root:SetSize(width, #list * height + math.max(#list - 1, 0) * gap)
	if #list > 0 then
		root:Show()
	else
		root:Hide()
	end
	F.Place()
	for _, bar in pairs(S.bars) do
		if bar.hover and bar.shown and Opt("xpTooltip") and F.TipOwned(bar) then
			F.Tip(bar)
		end
	end
end

function F.TipOwned(bar)
	local tip = _G.GameTooltip
	if tip == nil or ns.IsSecret(tip) then
		return false
	end
	local ok, owned = pcall(tip.IsOwned, tip, bar.frame)
	if not ok or owned ~= true then
		return false
	end
	local okShown, shown = pcall(tip.IsShown, tip)
	if okShown and shown == false then
		return false
	end
	local okOver, over = pcall(bar.frame.IsMouseOver, bar.frame)
	return not okOver or ns.IsSecret(over) or over ~= false
end

function F.Refresh()
	local want = ns.XpOwn() and "flat" or "game"
	if S.mode ~= want then
		if S.mode == nil and want == "game" then
			S.mode = "game"
			return
		elseif S.mode ~= nil and InCombatLockdown() then
			S.waiting = true
			if not S.told and ns.PanelShown ~= nil and ns.PanelShown() then
				S.told = true
				print(LATER_SWITCH)
			end
			return
		end
		S.mode, S.waiting = want, nil
	elseif S.waiting then
		S.waiting = nil
	end
	if want == "flat" then
		F.Park()
		F.Update()
		if ns.XpStatsRefresh ~= nil then
			ns.XpStatsRefresh()
		end
	else
		F.Unpark()
	end
end

function F.Upkeep()
	local manager = Frame(MANAGER)
	if manager then
		local ok, alpha = pcall(manager.GetAlpha, manager)
		if S.alphaWait ~= nil or (ok and ns.Finite(alpha) and alpha > 0) then
			F.Alpha(0)
		end
	end
	if not InCombatLockdown() then
		F.Mouse(false)
	end
end

function F.Event(event, ...)
	if event == "CVAR_UPDATE" then
		local name = ...
		if ns.IsSecret(name) or name ~= "xpBarText" then
			return
		end
	end
	if event == "PLAYER_REGEN_ENABLED" then
		S.told = nil
	end
	if S.waiting then
		if event == "PLAYER_REGEN_ENABLED" then
			F.Refresh()
		end
		return
	end
	if S.mode == nil then
		F.Refresh()
		return
	end
	if event == "PLAYER_REGEN_ENABLED" then
		S.reread = nil
	end
	if not ns.XpOwn() then
		if S.mode == "flat" then
			F.Refresh()
		elseif event == "PLAYER_REGEN_ENABLED" then
			if S.alphaWait ~= nil then
				F.Alpha(S.alphaWait)
			end
			if S.mouseWait then
				F.Mouse(not S.parked)
			end
		end
		return
	end
	F.Upkeep()
	F.Update()
end

for _, event in ipairs(EVENTS) do
	ns.AddEvent(KEY, event, function(...)
		F.Event(event, ...)
	end, OF_PLAYER[event] and function(unit)
		return not ns.IsSecret(unit) and unit == "player"
	end or nil)
end

function ns.XpBarRefresh()
	F.Refresh()
	if ns.BarBlockReplan ~= nil then
		ns.BarBlockReplan()
	end
end

function ns.XpBarRedraw()
	if S.mode == "flat" and not S.waiting and ns.XpOwn() then
		F.Update()
	end
end

function ns.XpBarShowsXp()
	return F.XpShown()
end

function ns.XpRepNow()
	local rep, bar = S.rep, S.bars.rep
	if not (rep and bar and bar.shown and not S.sampleRep and S.mode == "flat" and ns.XpOwn() and ns.Finite(rep.id) and ns.Finite(rep.at)) then
		return nil
	end
	return rep.id, rep.at, not rep.capped and math.max(rep.total - rep.value, 0) or nil, rep.name
end

function ns.XpBarFrame()
	return S.frame
end

function ns.XpBarRow()
	local movers = ns.MoverHoldGates()
	if S.frame and S.mode == "flat" and movers then
		return { S.frame }, S.frame
	end
	return {}
end

function ns.XpBarFollows()
	if S.block then
		return "the bar block"
	end
	return nil
end

function ns.XpBarMoved()
	S.placed = nil
	F.Place()
end

function ns.XpBarBlock(spot)
	local was, wide = S.block, ns.XpBarAtBlockWidth()
	S.block = type(spot) == "table" and ns.Finite(spot.x) and ns.Finite(spot.y)
		and { point = spot.point or "BOTTOMLEFT", x = spot.x, y = spot.y, width = ns.Finite(spot.width) and spot.width or nil } or nil
	local now = S.block
	local moved = (was ~= nil) ~= (now ~= nil) or (was and now and (was.point ~= now.point or was.x ~= now.x or was.y ~= now.y))
	local resized = (was and was.width) ~= (now and now.width)
	if not (moved or resized) then
		return
	end
	if ns.XpBarAtBlockWidth() ~= wide and ns.RefreshPanel ~= nil then
		ns.RefreshPanel()
	end
	S.placed = nil
	if resized and S.frame and S.mode == "flat" and not S.waiting and ns.XpOwn() then
		F.Update()
	else
		F.Place()
	end
end

ns.AddStatus(KEY, function()
	if S.artThere == false and Opt("xpArt") == "game" and ns.XpOwn() then
		return { ART.missing }
	end
	return {}
end)

ns.ClickPathReporter(function()
	if S.mode == "flat" then
		return "Experience bar: Flat UI's. The game's bar is not drawn."
	end
end)
ns.ClickPathReporter(function()
	if S.put > 0 then
		return ("Experience bar: the game made its bars visible or clickable again %d %s."):format(S.put, S.put == 1 and "time" or "times")
	end
end)
ns.ClickPathReporter(function()
	if S.waiting then
		return "Experience bar: changes after the fight."
	elseif S.queued > 0 and S.alphaWait ~= nil then
		return "Experience bar: the game's bar is hidden after the fight."
	end
end)

if ns.TestMode then
	ns.TestMode.Register("xpbar", { module = KEY, label = "Experience bar", Start = ns.XpBarRedraw, Stop = ns.XpBarRedraw,
		every = SAMPLE_EVERY, Tick = function()
			F.SampleGain()
		end })
end
