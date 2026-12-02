local _, ns = ...

local Kit = ns.ClassKit

local function ButtonK(name, x, y)
	return {
		CROP = 0.08, GAP = 3, BACK = { 0, 0, 0 }, BACK_A = 0.7, RED = { 0.9, 0.2, 0.2 }, GOLD = { 1, 0.82, 0 }, AMBER = { 1, 0.7, 0.2 }, WHITE_TEXT = { 1, 1, 1 },
		DIM = 0.45, LOW = 60, SPOTS = { [name] = { x, y } }, ANCHOR = {},
		NIGHT = { CELL = { 1, 1, 1 }, CELL_A = 0.07, PET_A = 0.06, TAP = { 0.353, 0.784, 0.471 }, TAP_A = 0.2, TAP_PX = 1.8, EDGE_PX = 1 },
		TIP_CAST = "Click: cast it.", TIP_NEXT = "Right-click: the next one you know.", TIP_LEFT = "%s left.", TIP_NONE = "Not up.",
		MINUTES = "%dm", SECONDS = "%d",
	}
end
Kit.ButtonK = ButtonK

function Kit.ButtonRow(C, R, cfg)
	local K = ButtonK(cfg.name, cfg.x or 0, cfg.y or 240)
	R.K, R.looks, R.cells, R.known = K, {}, {}, {}
	Kit.Buttons(C, R, K)
	local Try = Kit.Try

	local function Short(left)
		if not ns.Finite(left) or left <= 0 then
			return ""
		end
		if left >= 60 then
			return K.MINUTES:format(math.floor(left / 60 + 0.5))
		end
		return K.SECONDS:format(math.floor(left + 0.5))
	end
	R.Short = Short

	function R.KnownOf(choice)
		local id = R.known[choice]
		if id == nil then
			id = Kit.FindKnown(choice) or false
			R.known[choice] = id
		end
		return id or nil
	end

	function R.Choices(slot)
		local out = {}
		for _, choice in ipairs(slot.choices) do
			if R.KnownOf(choice) then
				out[#out + 1] = choice
			end
		end
		return out
	end

	function R.Chosen(slot)
		local known = R.Choices(slot)
		if #known == 0 then
			return nil
		end
		local store = C.Store()
		local picked = store and store.choice and store.choice[cfg.name .. ":" .. slot.key]
		for _, choice in ipairs(known) do
			if choice.key == picked then
				return choice
			end
		end
		for _, choice in ipairs(known) do
			if choice.key == slot.default then
				return choice
			end
		end
		return known[1]
	end

	function R.Cycle(slot)
		if C.Fighting() then
			return false
		end
		local known, now = R.Choices(slot), R.Chosen(slot)
		if #known < 2 or not now then
			return false
		end
		local at = 1
		for index, choice in ipairs(known) do
			if choice.key == now.key then
				at = index
			end
		end
		local store = C.Store()
		if not store then
			return false
		end
		store.choice = store.choice or {}
		store.choice[cfg.name .. ":" .. slot.key] = known[at % #known + 1].key
		R.Apply()
		return true
	end

	function R.Wanted()
		return C.On() and C.Opt(cfg.option) == true
	end

	function R.Shown()
		for _, slot in ipairs(cfg.slots) do
			if R.Chosen(slot) then
				return true
			end
		end
		return false
	end

	function R.Size()
		local size = C.Opt("buttonSize")
		return ns.Finite(size) and size or 32
	end

	function R.Apply()
		if C.Fighting() then
			R.Queue()
			return
		end
		local wanted = R.Wanted()
		if not wanted and not R[cfg.name] then
			return
		end
		local size = R.Size()
		local holder = R.Holder(cfg.name, size, size)
		local used = 0
		for index, slot in ipairs(cfg.slots) do
			local cell = R.cells[index]
			local choice = wanted and R.Chosen(slot) or nil
			if choice and not cell then
				local button, look = R.Secure(nil, holder, size, "cell")
				if button then
					cell = { button = button, look = look, slot = slot }
					R.cells[index] = cell
					button.flatSlot = slot
					button:HookScript("OnClick", function(_, mouse)
						if mouse == "RightButton" then
							R.Cycle(slot)
						end
					end)
				end
			end
			if cell then
				cell.choice = choice
				if choice then
					local name = C.SpellName(R.KnownOf(choice)) or choice.names[1]
					R.Attr(cell.button, { "type1", "spell", "spell1", name, "type2", "" })
					cell.button:SetSize(size, size)
					cell.button:ClearAllPoints()
					cell.button:SetPoint("LEFT", holder, "LEFT", used * (size + K.GAP), 0)
					cell.button:Show()
					used = used + 1
				else
					R.Attr(cell.button, {})
					cell.button:Hide()
				end
			end
		end
		holder:SetSize(math.max(1, used * (size + K.GAP) - K.GAP), size)
		holder:SetShown(wanted and used > 0)
		R.Paint()
	end

	function R.Paint()
		for _, cell in pairs(R.cells) do
			local choice = cell.choice
			if choice and cell.button:IsShown() then
				local look = cell.look
				look.icon:SetTexture(C.SpellIcon(R.KnownOf(choice)) or 134400)
				local info = type(cfg.info) == "function" and cfg.info(cell.slot, choice, R) or nil
				local on = info and info.on
				look.icon:SetAlpha((on or info == nil) and 1 or K.DIM)
				Try(look.icon, "SetDesaturated", info ~= nil and not on)
				if look.count then
					local text = info and (info.text or (info.left and Short(info.left))) or ""
					look.count:SetText(text)
					local low = info and info.left and info.left < (cfg.low or K.LOW)
					local tone = low and K.AMBER or K.WHITE_TEXT
					look.count:SetTextColor(tone[1], tone[2], tone[3])
				end
				if look.cd and info and info.start and info.length then
					Try(look.cd, "SetCooldown", info.start, info.length)
				elseif look.cd then
					Try(look.cd, "Clear")
				end
				if look.auto then
					look.auto:SetShown(info ~= nil and info.lit == true)
				end
			end
		end
	end

	function R.Tip(button)
		local tip, slot = GameTooltip, button.flatSlot
		if not (tip and slot) then
			return
		end
		local choice = R.Chosen(slot)
		Try(tip, "SetOwner", button, "ANCHOR_TOP")
		Try(tip, "AddLine", slot.label .. (choice and (": " .. (C.SpellName(R.KnownOf(choice)) or choice.names[1])) or ""), 1, 1, 1)
		local info = choice and type(cfg.info) == "function" and cfg.info(slot, choice, R) or nil
		if info then
			Try(tip, "AddLine", info.left and K.TIP_LEFT:format(Short(info.left)) or (info.on and info.text) or (not info.on and K.TIP_NONE) or "")
		end
		Try(tip, "AddLine", K.TIP_CAST, 0.6, 0.6, 0.6)
		if #R.Choices(slot) > 1 then
			Try(tip, "AddLine", K.TIP_NEXT, 0.6, 0.6, 0.6)
		end
		Try(tip, "Show")
	end

	function R.Sync()
		R.known = {}
		R.Apply()
	end

	function R.Spells()
		R.Sync()
	end

	function R.Fight(on)
		if not on then
			R.Apply()
		end
	end

	R.Totems, R.Weapons, R.Aura, R.Form, R.Cooldowns, R.Power, R.Usable = R.Paint, R.Paint, R.Paint, R.Paint, R.Paint, R.Paint, R.Paint

	function R.SampleTick()
		R.Paint()
	end

	function R.Sample(on)
		R.sampling = on and true or nil
		R.Apply()
	end

	function R.Status()
		local names = {}
		for _, slot in ipairs(cfg.slots) do
			local choice = R.Chosen(slot)
			if choice then
				names[#names + 1] = slot.label .. " " .. (C.SpellName(R.KnownOf(choice)) or choice.names[1])
			end
		end
		return #names > 0 and { cfg.status:format(table.concat(names, ", ")) } or {}
	end

	return R
end
