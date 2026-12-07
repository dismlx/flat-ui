local _, ns = ...

local DIM, GOOD, WARN, BAD = "|cffa9ae9f", "|cff7ccb8f", "|cffe6b85c", "|cffe5776c"
local DIM_RGB = { 0.66, 0.68, 0.62 }
local SLOT_NAMES = { [1] = "Head", [2] = "Neck", [3] = "Shoulders", [4] = "Shirt", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet",
	[9] = "Wrists", [10] = "Hands", [11] = "Finger", [12] = "Finger", [13] = "Trinket", [14] = "Trinket", [15] = "Back", [16] = "Main hand",
	[17] = "Off hand", [18] = "Ranged", [19] = "Tabard" }
local RATES = { fps = { 60, 30 }, ms = { 100, 200 } }
local T = { Tips = {} }
ns.DataTips = T

do
	local function Code(rgb)
		return ("|cff%02x%02x%02x"):format(math.floor(rgb[1] * 255 + 0.5), math.floor(rgb[2] * 255 + 0.5), math.floor(rgb[3] * 255 + 0.5))
	end
	RATES.codes = { Code({ 0.1, 1, 0.1 }), Code({ 1, 0.82, 0.18 }), Code({ 0.93, 0.07, 0.07 }) }
end

function T.Plain(value)
	if value == nil or ns.IsSecret(value) then
		return nil
	end
	return value
end

function T.Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b, c, d = pcall(fn, ...)
	if not ok then
		return nil
	end
	return T.Plain(a), T.Plain(b), T.Plain(c), T.Plain(d)
end

function T.Read(fn, ...)
	if type(fn) ~= "function" then
		return false
	end
	local ok, a, b, c, d = pcall(fn, ...)
	if not ok then
		return false
	end
	if ns.IsSecret(a) or ns.IsSecret(b) or ns.IsSecret(c) or ns.IsSecret(d) then
		return true
	end
	return false, a, b, c, d
end

function T.Count(value)
	if ns.Finite(value) and value >= 0 then
		return math.floor(value)
	end
	return nil
end

function T.Field(object, key)
	if type(object) ~= "table" or ns.IsSecret(object) then
		return nil
	end
	local ok, value = pcall(function()
		return object[key]
	end)
	return ok and T.Plain(value) or nil
end

function T.Text(value)
	if type(value) == "number" and ns.Finite(value) then
		return tostring(value)
	end
	return type(value) == "string" and value ~= "" and value or nil
end

function T.InCombat()
	return T.Ask(InCombatLockdown) == true
end

function T.Time(seconds)
	if seconds >= 3600 then
		return ("%dh %dm"):format(math.floor(seconds / 3600), math.floor(seconds % 3600 / 60))
	elseif seconds >= 60 then
		return ("%dm"):format(math.ceil(seconds / 60))
	end
	return ("%ds"):format(math.ceil(seconds))
end

local Ask, Read, Count, Field, Text = T.Ask, T.Read, T.Count, T.Field, T.Text
local UNSAID = { DIM .. "The game does not say now.|r" }
T.UNSAID = UNSAID

function T.Money(copper, size)
	copper = math.max(0, math.floor(copper))
	local currency = type(C_CurrencyInfo) == "table" and not ns.IsSecret(C_CurrencyInfo) and C_CurrencyInfo or nil
	local coins
	if currency and size then
		coins = Ask(currency.GetCoinTextureString, copper, math.floor(size + 0.5))
	elseif currency then
		coins = Ask(currency.GetCoinTextureString, copper)
	end
	if type(coins) == "string" and coins ~= "" then
		return coins
	end
	local gold, silver, rest = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
	local parts = {}
	if gold > 0 then
		parts[#parts + 1] = gold .. "g"
	end
	if silver > 0 then
		parts[#parts + 1] = silver .. "s"
	end
	if rest > 0 or #parts == 0 then
		parts[#parts + 1] = rest .. "c"
	end
	return table.concat(parts, " ")
end

local function Worn(percent)
	local whole = math.floor(percent + 0.5)
	return whole > 80 and GOOD or whole > 50 and WARN or BAD
end

local function Durability()
	if type(GetInventoryItemDurability) ~= "function" then
		return nil
	end
	local items, now, most, broken, zero = {}, 0, 0, 0, 0
	for slot = 1, 19 do
		local hidden, current, maximum = Read(GetInventoryItemDurability, slot)
		current, maximum = Count(current), Count(maximum)
		if hidden then
			return nil
		elseif current and maximum and maximum > 0 then
			current = math.min(current, maximum)
			now, most = now + current, most + maximum
			items[#items + 1] = { slot = slot, percent = current / maximum * 100 }
			if Worn(current / maximum * 100) == BAD then
				broken = broken + 1
			end
			if current <= 0 then
				zero = zero + 1
			end
		end
	end
	table.sort(items, function(a, b)
		if a.percent ~= b.percent then
			return a.percent < b.percent
		end
		return a.slot < b.slot
	end)
	return most > 0 and now / most * 100 or 100, items, broken, zero
end

local function NoWear()
	local kinds = Field(_G.Enum, "GameRule")
	local rule = Field(kinds, "RepairArmorDisabled")
	local active = Field(_G.C_GameRules, "IsGameRuleActive")
	if rule == nil or type(active) ~= "function" then
		return false
	end
	return Ask(active, rule) == true
end

local function RepairCost(items)
	local call = Field(_G.C_TooltipInfo, "GetInventoryItem")
	if type(call) ~= "function" or T.InCombat() then
		return nil
	end
	local total = 0
	for _, item in ipairs(items) do
		if item.percent < 100 then
			local cost = Field((Ask(call, "player", item.slot)), "repairCost")
			if ns.Finite(cost) and cost > 0 then
				total = total + cost
			end
		end
	end
	return total > 0 and total or nil
end

T.Worn, T.Durability, T.NoWear = Worn, Durability, NoWear

T.Tips.durability = function()
	if NoWear() then
		return { title = "Durability", { DIM .. "Gear does not wear out here.|r" } }
	end
	local percent, items, _, zero = Durability()
	if not percent then
		return { title = "Durability", UNSAID }
	end
	local lines = { title = "Durability" }
	if zero > 0 then
		lines[#lines + 1] = { ("%s%d %s broken: no stats until repaired|r"):format(BAD, zero, zero == 1 and "item" or "items") }
	end
	for _, item in ipairs(items) do
		local link = Text((Ask(GetInventoryItemLink, "player", item.slot)))
		lines[#lines + 1] = { link or SLOT_NAMES[item.slot] or ("Slot %d"):format(item.slot),
			("%s%d%%|r"):format(Worn(item.percent), math.floor(item.percent + 0.5)) }
	end
	if #items == 0 then
		lines[#lines + 1] = { DIM .. "Nothing you wear wears out.|r" }
	else
		lines[#lines + 1] = { " " }
		lines[#lines + 1] = { "All items", ("%s%d%%|r"):format(Worn(percent), math.floor(percent + 0.5)) }
		local cost = RepairCost(items)
		if cost then
			lines[#lines + 1] = { "Repair cost", T.Money(cost) }
		end
	end
	return lines
end

local function Position()
	local maps = type(C_Map) == "table" and C_Map or nil
	local map = maps and Count((Ask(maps.GetBestMapForUnit, "player")))
	if not map then
		return nil
	end
	local position = Ask(maps.GetPlayerMapPosition, map, "player")
	local x, y = Field(position, "x"), Field(position, "y")
	if not (ns.Finite(x) and ns.Finite(y)) or (x == 0 and y == 0) then
		return nil
	end
	return x * 100, y * 100
end

T.Position = Position

T.Tips.coords = function()
	local x, y = Position()
	local zone, sub = Text((Ask(GetZoneText))), Text((Ask(GetSubZoneText)))
	local lines = { title = zone or "Coordinates" }
	if sub and sub ~= zone then
		lines[#lines + 1] = { DIM .. sub .. "|r" }
	end
	lines[#lines + 1] = { "Coordinates", x and ("%.1f, %.1f"):format(x, y) or "None here" }
	return lines
end

local function QuestLog()
	local log = _G.C_QuestLog
	return type(log) == "table" and not ns.IsSecret(log) and type(log.GetNumQuestLogEntries) == "function" and log or nil
end

local function EachQuest(log, fn)
	local entries = type(log.GetInfo) == "function" and Count((Ask(log.GetNumQuestLogEntries))) or nil
	if not entries then
		return nil
	end
	local count, seen = 0, {}
	for index = 1, math.min(entries, 100) do
		local info = Ask(log.GetInfo, index)
		local id = Count(Field(info, "questID"))
		if id and id > 0 and not seen[id] and Field(info, "isHeader") ~= true and Field(info, "isHidden") ~= true then
			seen[id], count = true, count + 1
			if fn then
				fn(id)
			end
		end
	end
	return count
end

local function Quests()
	local log = QuestLog()
	if not log then
		return nil
	end
	local hidden, _, quests = Read(log.GetNumQuestLogEntries)
	if hidden then
		return nil
	end
	quests = Count(quests) or EachQuest(log)
	if not quests then
		return nil
	end
	local _, most = Read(log.GetMaxNumQuestsCanAccept)
	most = Count(most)
	if not (most and most > 0) then
		most = Count(_G.MAX_QUESTLOG_QUESTS) or Count(_G.MAX_QUESTS)
	end
	return quests, most and most > 0 and most or nil
end

local function ReadyQuests()
	local log = QuestLog()
	if not (log and type(log.IsComplete) == "function") then
		return nil
	end
	local ready = 0
	local walked = EachQuest(log, function(id)
		if Ask(log.IsComplete, id) == true then
			ready = ready + 1
		end
	end)
	return walked and ready or nil
end

T.Quests = Quests

T.Tips.quests = function()
	local quests, most = Quests()
	if not quests then
		return { title = "Quest log", UNSAID }
	end
	local lines = { title = "Quest log", { "Quests", most and ("%d of %d"):format(quests, most) or quests } }
	if most and quests >= most then
		lines[#lines + 1] = { BAD .. "Your quest log is full.|r" }
	end
	local ready = ReadyQuests()
	if ready then
		lines[#lines + 1] = { "Ready to hand in", ready > 0 and (GOOD .. ready .. "|r") or ready }
	end
	local xp = type(ns.XpQuestReady) == "function" and ns.XpQuestReady() or 0
	if ready and ready > 0 and ns.Finite(xp) and xp > 0 then
		xp = math.floor(xp)
		lines[#lines + 1] = { "Their experience", Text((Ask(_G.BreakUpLargeNumbers, xp))) or tostring(xp) }
	end
	return lines
end

local function Latency()
	local _, _, home, world = Ask(GetNetStats)
	return Count(home), Count(world)
end

local memory

local function Memory(fresh)
	if fresh and not T.InCombat() and type(UpdateAddOnMemoryUsage) == "function" and pcall(UpdateAddOnMemoryUsage) then
		local kb
		for _, name in ipairs(ns.FlatAddons()) do
			local each = Ask(GetAddOnMemoryUsage, name)
			if ns.Finite(each) and each >= 0 then
				kb = (kb or 0) + each
			end
		end
		memory = kb or memory
	end
	if not memory then
		return nil
	end
	return memory >= 1024 and ("%.1f MB"):format(memory / 1024) or ("%d KB"):format(math.floor(memory + 0.5))
end

local PERF = { GOOD, WARN, BAD }

local function Perf(kind, value, text)
	text = text or tostring(value)
	local code = ns.Get("datapanels.perfColour") == true and type(ns.PerfColour) == "function" and ns.PerfColour(kind, value, PERF) or nil
	return code and (code .. text .. "|r") or text
end

T.Latency, T.Perf = Latency, Perf

T.Tips.fps = function(fresh)
	local rate = Ask(GetFramerate)
	local home, world = Latency()
	local lines = { title = "Frame rate and latency" }
	if ns.Finite(rate) and rate >= 0 then
		lines[#lines + 1] = { "Frame rate", Perf("fps", rate, ("%.1f"):format(rate)) .. " fps" }
	end
	lines[#lines + 1] = { "Home latency", home and (Perf("ms", home) .. " ms") or "Unknown" }
	lines[#lines + 1] = { "World latency", world and (Perf("ms", world) .. " ms") or "Unknown" }
	local used = Memory(fresh)
	if used then
		lines[#lines + 1] = { "Flat UI memory", used }
	end
	return lines
end

local function Tooltip()
	local tip = _G.GameTooltip
	if tip == nil or ns.Forbidden(tip) then
		return nil
	end
	return tip
end

function T.Draw(owner, anchor, lines, label, hints)
	local tip = Tooltip()
	if not (owner and tip and type(lines) == "table") then
		return false
	end
	return (pcall(function()
		tip:SetOwner(owner, anchor or "ANCHOR_TOP")
		tip:SetText(lines.title or label, 1, 1, 1)
		for _, line in ipairs(lines) do
			if line[2] ~= nil then
				tip:AddDoubleLine(line[1], line[2], DIM_RGB[1], DIM_RGB[2], DIM_RGB[3], 1, 1, 1)
			else
				tip:AddLine(line[1] or " ", 1, 1, 1)
			end
		end
		for _, hint in ipairs(type(hints) == "table" and hints or {}) do
			tip:AddLine(hint, DIM_RGB[1], DIM_RGB[2], DIM_RGB[3])
		end
		tip:Show()
	end))
end

function ns.PerfColour(kind, value, codes)
	if not ns.Finite(value) then
		return nil
	end
	local level
	if kind == "fps" then
		level = (value < RATES.fps[2] and 3) or (value < RATES.fps[1] and 2) or 1
	else
		level = (value > RATES.ms[2] and 3) or (value > RATES.ms[1] and 2) or 1
	end
	return (type(codes) == "table" and codes or RATES.codes)[level]
end

function ns.PutInChat(text)
	local util = _G.ChatFrameUtil
	if type(text) ~= "string" or text == "" or type(util) ~= "table" or ns.IsSecret(util) then
		return false
	end
	if type(util.GetActiveWindow) == "function" then
		local ok, box = pcall(util.GetActiveWindow)
		if ok and type(box) == "table" and not ns.IsSecret(box) and not ns.Forbidden(box) and type(box.Insert) == "function"
			and pcall(box.Insert, box, text) then
			pcall(box.SetFocus, box)
			return true
		end
	end
	if type(util.OpenChat) == "function" then
		return (pcall(util.OpenChat, text))
	end
	return false
end

local opening = {}
function ns.OpenAfterFight(open, said)
	if type(open) ~= "function" then
		return false
	end
	if not InCombatLockdown() then
		return (pcall(open))
	end
	if type(said) == "string" and said ~= opening.said then
		print(said)
	end
	opening.open, opening.said = open, said
	if not opening.queued then
		opening.queued = true
		ns.OutOfCombat(function()
			local fn = opening.open
			opening.queued, opening.open, opening.said = false, nil, nil
			if type(fn) == "function" then
				pcall(fn)
			end
		end)
	end
	return false
end
