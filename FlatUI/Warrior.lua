local _, ns = ...

local Kit = ns.ClassKit
local WR = ns.Warrior
local D = WR.D

WR.Tools, WR.Rage = {}, {}

Kit.Class(WR, { key = "warrior", token = "WARRIOR", label = "Warrior", plural = "warriors", panel = "FlatUIWarriorPanel", picker = "FlatUIWarriorSpells",
	spotY = 300, parts = { "Tools", "Rage" } })

local STANCE_BY_ID, STANCE_BY_KEY = {}, {}
for _, stance in ipairs(D.STANCES) do
	STANCE_BY_KEY[stance.key] = stance
	for _, id in ipairs(stance.ids) do
		STANCE_BY_ID[id] = stance
	end
end

function WR.Stance()
	if type(GetNumShapeshiftForms) ~= "function" or type(GetShapeshiftFormInfo) ~= "function" then
		return nil
	end
	local count = WR.Ask(GetNumShapeshiftForms)
	if not ns.Finite(count) then
		return nil
	end
	for index = 1, count do
		local ok, _, active, _, id = pcall(GetShapeshiftFormInfo, index)
		if ok and not ns.IsSecret(active) and active and not ns.IsSecret(id) then
			local stance = STANCE_BY_ID[id]
			if stance then
				return stance.key
			end
		end
	end
	return nil
end

function WR.Blocked(family)
	if not family.stances or WR.Opt("stanceMarks") == false then
		return nil
	end
	local now = WR.Stance()
	if not now then
		return nil
	end
	for _, key in ipairs(family.stances) do
		if key == now then
			return nil
		end
	end
	local need = STANCE_BY_KEY[family.stances[1]]
	return need and need.label or nil
end

function WR.MarkOf(label)
	for _, stance in ipairs(D.STANCES) do
		if stance.label == label then
			return stance.mark
		end
	end
	return label:sub(1, 3)
end

local slots = {}
for _, stance in ipairs(D.STANCES) do
	slots[#slots + 1] = { key = stance.key, label = stance.label, choices = { stance }, default = stance.key, stance = stance.key, part = "stances" }
end
slots[#slots + 1] = { key = "shout", label = "Shout", choices = D.SHOUTS, default = "battleshout", part = "shout" }

local function ShoutInfo()
	local found = WR.Panel.ReadUnit("player", "HELPFUL")
	if found == nil then
		return nil
	end
	local info = found.battleshout
	if info then
		return { on = true, left = info.expires and (info.expires - WR.Now()) or nil }
	end
	return { on = false }
end
WR.ShoutInfo = ShoutInfo

Kit.ButtonRow(WR, WR.Tools, { name = "FlatUIWarriorTools", option = "buttons", x = 0, y = 240, slots = slots, low = 15, status = "Warrior: buttons: %s.",
	info = function(slot)
		if WR.Tools.sampling then
			return { on = slot.key ~= "defensive", lit = slot.key == "battle", left = slot.key == "shout" and 80 or nil }
		end
		if slot.stance then
			local now = WR.Stance()
			return { on = now == slot.stance, lit = now == slot.stance }
		end
		return ShoutInfo()
	end })

local inner = WR.Tools.Chosen
function WR.Tools.Chosen(slot)
	if WR.Opt(slot.part) == false then
		return nil
	end
	return inner(slot)
end

local R = WR.Rage
R.K = { HEIGHT = 6, GAP = 4, MARK = 1, MAX = 100, RAGE = 1, BACK = { 0, 0, 0 }, BACK_A = 0.6, FILL = { 0.78, 0.25, 0.25 }, MARK_C = { 1, 1, 1 }, MARK_A = 0.8 }

function R.Wanted()
	return WR.On() and WR.Opt("panel") == true and WR.Opt("rage") == true
end

function R.Build(panel)
	if R.bar then
		return
	end
	local bar = Kit.Own(CreateFrame("StatusBar", nil, panel))
	bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	bar:SetMinMaxValues(0, R.K.MAX)
	bar:SetValue(0)
	local back = Kit.Tex(bar, "BACKGROUND")
	back:SetAllPoints(bar)
	Kit.Colour(back, R.K.BACK, R.K.BACK_A)
	R.bar, R.back, R.marks = bar, back, {}
end

function R.Cost(family)
	local spell = C_Spell
	local id = family.ids and (WR.KnownId(family) or Kit.FindKnown(family))
	if id and type(spell) == "table" and type(spell.GetSpellPowerCost) == "function" then
		local ok, costs = pcall(spell.GetSpellPowerCost, id)
		if ok and type(costs) == "table" and not ns.IsSecret(costs) then
			for _, cost in ipairs(costs) do
				if type(cost) == "table" and not ns.IsSecret(cost.cost) and ns.Finite(cost.cost) and cost.type == R.K.RAGE then
					return cost.cost
				end
			end
		end
	end
	return family.rage
end

function R.Costs()
	local out, seen = {}, {}
	local list = WR.Order()
	list[#list + 1] = D.HEROIC
	for _, family in ipairs(list) do
		local cost = R.Cost(family)
		if ns.Finite(cost) and cost > 0 and cost < R.K.MAX and not seen[cost] then
			seen[cost] = true
			out[#out + 1] = cost
		end
	end
	table.sort(out)
	return out
end

function R.Value()
	if not R.bar then
		return
	end
	if R.sampling then
		R.bar:SetValue(45)
		return
	end
	if type(UnitPower) ~= "function" then
		return
	end
	local ok, power = pcall(UnitPower, "player", R.K.RAGE)
	if ok then
		pcall(R.bar.SetValue, R.bar, power)
	end
end

function R.Layout(panel)
	if not R.Wanted() then
		if R.bar then
			R.bar:Hide()
		end
		return
	end
	R.Build(panel)
	local width = Kit.Ask(panel.GetWidth, panel)
	width = ns.Finite(width) and width > 1 and width or 200
	local dark = ns.ThemeDark ~= nil and ns.ThemeDark() == true
	local fill = dark and ns.ThemeRoleTable("accent") or R.K.FILL
	R.bar:SetStatusBarColor(fill[1], fill[2], fill[3], 1)
	R.bar:ClearAllPoints()
	R.bar:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", 0, -R.K.GAP)
	R.bar:SetSize(width, R.K.HEIGHT)
	local costs = R.Costs()
	for index, cost in ipairs(costs) do
		local mark = R.marks[index]
		if not mark then
			mark = Kit.Tex(R.bar, "OVERLAY", 7)
			R.marks[index] = mark
		end
		Kit.Colour(mark, R.K.MARK_C, R.K.MARK_A)
		mark:ClearAllPoints()
		mark:SetPoint("TOPLEFT", R.bar, "TOPLEFT", math.floor(width * cost / R.K.MAX + 0.5), 0)
		mark:SetSize(R.K.MARK, R.K.HEIGHT)
		mark:Show()
	end
	for index = #costs + 1, #R.marks do
		R.marks[index]:Hide()
	end
	R.marked = costs
	R.bar:Show()
	R.Value()
end

function WR.AfterLayout(panel)
	R.Layout(panel.frame)
end

function R.Power()
	R.Value()
end

function R.Sample(on)
	R.sampling = on and true or nil
	R.Value()
end

function R.Status()
	if not R.Wanted() or not R.marked then
		return {}
	end
	local parts = {}
	for _, cost in ipairs(R.marked) do
		parts[#parts + 1] = tostring(cost)
	end
	return { ("Warrior: rage marks at %s."):format(table.concat(parts, ", ")) }
end

function R.Form()
	if WR.Panel and WR.Panel.Aura then
		WR.Panel.Aura()
	end
end

ns.WarriorShownTools = WR.Shown("Tools", "buttons")
