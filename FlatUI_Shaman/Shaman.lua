local _, ns = ...

local Kit = ns.ClassKit
local SH = ns.Shaman
local D = SH.D

SH.Tools = {}

Kit.Class(SH, { key = "shaman", token = "SHAMAN", label = "Shaman", plural = "shamans", panel = "FlatUIShamanPanel", picker = "FlatUIShamanSpells",
	spotY = 300, parts = { "Tools" } })

local function TotemInfo(slot)
	if type(GetTotemInfo) ~= "function" then
		return nil
	end
	local ok, have, _, start, length = pcall(GetTotemInfo, slot)
	if not ok or ns.IsSecret(have) or ns.IsSecret(start) or ns.IsSecret(length) then
		return nil
	end
	if have and ns.Finite(start) and ns.Finite(length) and length > 0 then
		local left = start + length - SH.Now()
		if left > 0 then
			return { on = true, left = left, start = start, length = length }
		end
	end
	return { on = false }
end
SH.TotemInfo = TotemInfo

local function ImbueInfo()
	local call = type(C_Item) == "table" and C_Item.GetWeaponEnchantInfo
	if type(call) == "function" then
		local slots = type(Enum) == "table" and type(Enum.WeaponSlot) == "table" and Enum.WeaponSlot or {}
		local main = slots.MainHand
		local ok, answer = pcall(call, (not ns.IsSecret(main) and type(main) == "number") and main or 0)
		if not ok or ns.IsSecret(answer) or type(answer) ~= "table" then
			return nil
		end
		local item = answer.hasEnchant ~= nil and answer or answer[1]
		if type(item) ~= "table" or ns.IsSecret(item) then
			return { on = false }
		end
		local has, left = item.hasEnchant, item.timeLeft
		if ns.IsSecret(has) or ns.IsSecret(left) then
			return nil
		end
		if has and ns.Finite(left) and left > 0 then
			return { on = true, left = left / 1000 }
		end
		return { on = false }
	end
	if type(GetWeaponEnchantInfo) ~= "function" then
		return nil
	end
	local ok, has, expires = pcall(GetWeaponEnchantInfo)
	if not ok or ns.IsSecret(has) or ns.IsSecret(expires) then
		return nil
	end
	if has and ns.Finite(expires) and expires > 0 then
		return { on = true, left = expires / 1000 }
	end
	return { on = false }
end
SH.ImbueInfo = ImbueInfo

local SHIELD_FAMILY = { lightning = "lightningshield", water = "watershield" }

local function ShieldInfo(choice)
	local found = SH.Panel.ReadUnit("player", "HELPFUL")
	if found == nil then
		return nil
	end
	local info = found[SHIELD_FAMILY[choice.key]]
	if info then
		return { on = true, text = tostring(info.stacks or choice.charges), lit = true }
	end
	return { on = false }
end
SH.ShieldInfo = ShieldInfo

local slots = {}
for _, element in ipairs(D.ELEMENTS) do
	slots[#slots + 1] = { key = element.key, label = element.label .. " totem", choices = element.totems, default = element.default, totem = element.slot, part = "totems" }
end
slots[#slots + 1] = { key = "imbue", label = "Weapon imbue", choices = D.IMBUES, default = "windfury", part = "imbue" }
slots[#slots + 1] = { key = "shield", label = "Shield", choices = D.SHIELDS, default = "lightning", part = "shield" }

Kit.ButtonRow(SH, SH.Tools, { name = "FlatUIShamanTools", option = "buttons", x = 0, y = 240, slots = slots, status = "Shaman: buttons: %s.",
	info = function(slot, choice)
		if SH.Tools.sampling then
			return { on = slot.key ~= "water", left = 40 + (slot.totem or 0) * 30 }
		end
		if slot.totem then
			return TotemInfo(slot.totem)
		elseif slot.key == "imbue" then
			return ImbueInfo()
		end
		return ShieldInfo(choice)
	end })

local inner = SH.Tools.Chosen
function SH.Tools.Chosen(slot)
	if SH.Opt(slot.part) == false then
		return nil
	end
	return inner(slot)
end

ns.ShamanShownTools = SH.Shown("Tools", "buttons")
