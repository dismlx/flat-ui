local _, ns = ...

local S = ns.Setup
local E = ns.Errands
local B = { token = 0, placed = 0 }
local LINE = "Flat UI: put %d of your spells on your bars; nothing you placed was moved."
local ONE, MANY = "1 of your spells is ready for an empty bar button.", "%d of your spells are ready for empty bar buttons."
local MACRO = "/stopmacro [combat]\n/reload"
local ONLY_LAYOUT, LAYOUT_TEXT = "Your bars can take the order of your old ones.", "%d bar buttons take the order of your old bars; what is in the way goes to another bar."
local LAYOUT_LABEL = "Lay out my bars like my old ones"
local LAID = "Flat UI: laid out %d of your spells like your old bars; %d of your buttons went to another bar."
local STUCK = "Flat UI: %d of your buttons could not be moved, as no other bar shown has an empty button; they stay where they were."
local DONE = "Flat UI: your bars already have the order of your old ones."
local REFUSED = "Flat UI: the game placed none of your spells on your bars."
local CARD_TEXT, CARD_LATER = "Your own look is ready.", "Flat UI: your own look stays in /flatui profiles."
local SECOND, SECOND_FIRST, WIDTH, SCAN = "MultiBarBottomLeftButton", 61, 12, 180
local SPARE = { { key = "bar4", frame = "MultiBarRight", button = "MultiBarRightButton", first = 25 },
	{ key = "bar5", frame = "MultiBarLeft", button = "MultiBarLeftButton", first = 37 },
	{ key = "bar3", frame = "MultiBarBottomRight", button = "MultiBarBottomRightButton", first = 49 } }
local LOGIN_WAIT, PICK_WAIT, LEARN_WAIT, CARD_WAIT = 2, 0.2, 1, 3
local NOTICE_WIDTH, NOTICE_HEIGHT, NOTICE_Y, PLACE_WIDTH, LATER_WIDTH, GAP = 380, 30, -222, 124, 60, 4
local TICK_ROW, TICK_SIZE, TICK_WIDTH, CARD_WIDTH, USE_WIDTH, NOT_WIDTH = 24, 14, 240, 300, 70, 70
local MOVER = "FlatUIReadyLine"

local function Whole(value)
	return ns.Finite(value) and value > 0 and value % 1 == 0
end

function E.Placer()
	if type(PlaceAction) == "function" then
		return PlaceAction
	elseif type(C_ActionBar) == "table" and type(C_ActionBar.PutActionInSlot) == "function" then
		return C_ActionBar.PutActionInSlot
	end
	return nil
end

function E.CursorBusy()
	if type(GetCursorInfo) ~= "function" then
		return true
	end
	local ok, kind = pcall(GetCursorInfo)
	if not ok or ns.IsSecret(kind) or kind ~= nil then
		return true
	end
	return E.Ask(CursorHasItem) == true or E.Ask(CursorHasSpell) == true
end

function E.PickupSpell(item)
	if type(C_Spell) == "table" and type(C_Spell.PickupSpell) == "function" then
		return E.Call(C_Spell.PickupSpell, item.new)
	elseif type(PickupSpell) == "function" then
		return E.Call(PickupSpell, item.new)
	elseif type(C_SpellBook) == "table" and type(C_SpellBook.PickupSpellBookItem) == "function" and Whole(item.bookSlot) then
		return E.Call(C_SpellBook.PickupSpellBookItem, item.bookSlot, Enum.SpellBookSpellBank.Player)
	end
	return false
end

local function Using(profile)
	local name = ns.Profile()
	return type(profile) == "table" and type(profile.label) == "string" and type(name) == "string" and not ns.IsSecret(name)
		and name:lower() == profile.label:lower()
end

local function Look()
	for _, profile in ipairs(S.Presets()) do
		if profile.only ~= nil and profile.bars and S.ForYou(profile) and Using(profile) then
			return profile
		end
	end
	return nil
end

local function Record(create)
	local char = ns.Character()
	if type(char) ~= "table" then
		return nil
	end
	if type(char.readyBars) ~= "table" then
		if not create then
			return nil
		end
		char.readyBars = {}
	end
	return char.readyBars
end

local function ButtonSlot(prefix, first, index)
	local button = _G[prefix .. index]
	local ok, action = false, nil
	if type(button) == "table" then
		ok, action = pcall(function()
			return button.action
		end)
	end
	if ok and not ns.IsSecret(action) and Whole(action) and action <= SCAN then
		return action
	end
	return first + index - 1
end

local function SecondSlot(index)
	return ButtonSlot(SECOND, SECOND_FIRST, index)
end

local function Slots(profile)
	local list = {}
	local bars = profile.bars
	for index = 1, WIDTH do
		local ids = type(bars.main) == "table" and bars.main[index]
		if type(ids) == "table" then
			list[#list + 1] = { slot = index, ids = ids }
		end
	end
	for index = 1, WIDTH do
		local ids = type(bars.bar2) == "table" and bars.bar2[index]
		if type(ids) == "table" then
			list[#list + 1] = { slot = SecondSlot(index), ids = ids }
		end
	end
	return list
end

local function Held(slot)
	if type(GetActionInfo) ~= "function" then
		return nil
	end
	local ok, kind, id = pcall(GetActionInfo, slot)
	if not ok or ns.IsSecret(kind) or ns.IsSecret(id) then
		return nil
	end
	if kind ~= nil then
		return kind, id
	end
	if type(HasAction) == "function" then
		local fine, has = pcall(HasAction, slot)
		if not fine or ns.IsSecret(has) then
			return nil
		elseif has then
			return "other", nil
		end
	end
	return false, nil
end

local function OnBars()
	local on = {}
	for slot = 1, SCAN do
		local kind, id = Held(slot)
		if kind == "spell" and Whole(id) then
			on[id] = true
		end
	end
	return on
end

local function Known(id)
	local book = type(C_SpellBook) == "table" and C_SpellBook or nil
	if book and E.Ask(book.IsSpellKnown, id) == true then
		return true
	end
	return E.Ask(IsPlayerSpell, id) == true
end

local function Best(ids)
	for index = #ids, 1, -1 do
		local id = ids[index]
		if Whole(id) and Known(id) then
			return id
		end
	end
	return nil
end

local function Listed(ids, on)
	for _, id in ipairs(ids) do
		if on[id] then
			return true
		end
	end
	return false
end

local function BookSlot(id)
	local book = type(C_SpellBook) == "table" and C_SpellBook or nil
	local slot = book and E.Ask(book.FindSpellBookSlotForSpell, id)
	return Whole(slot) and slot or nil
end

local function Put(slot, id)
	B.touched = true
	if not E.PickupSpell({ new = id, base = id, bookSlot = BookSlot(id) }) then
		E.Call(ClearCursor)
		return false
	end
	local ok, kind = pcall(GetCursorInfo)
	if not ok or ns.IsSecret(kind) or kind ~= "spell" then
		E.Call(ClearCursor)
		return false
	end
	E.Call(E.Placer(), slot)
	E.Call(ClearCursor)
	return Held(slot) == "spell"
end

local function Usable()
	return type(GetActionInfo) == "function" and type(GetCursorInfo) == "function" and type(ClearCursor) == "function"
		and type(E.PickupSpell) == "function" and type(E.Placer) == "function" and E.Placer() ~= nil
end

local function Own(ids, kind, id)
	return kind == "spell" and Whole(id) and Listed(ids, { [id] = true })
end

local function Note(record, slot, what, dry)
	if not dry then
		record[slot] = what
	end
end

local function Scan(profile, record, dry)
	local on, list = OnBars(), {}
	for _, spot in ipairs(Slots(profile)) do
		if record[spot.slot] == nil then
			local kind, id = Held(spot.slot)
			if Own(spot.ids, kind, id) then
				Note(record, spot.slot, "there", dry)
			elseif kind then
				Note(record, spot.slot, "kept", dry)
			elseif kind == false and Listed(spot.ids, on) then
				Note(record, spot.slot, "elsewhere", dry)
			elseif kind == false then
				local best = Best(spot.ids)
				if best then
					list[#list + 1] = { slot = spot.slot, id = best }
				end
			end
		end
	end
	return list
end

local function Signature(list)
	local parts = {}
	for _, item in ipairs(list) do
		parts[#parts + 1] = item.slot .. ":" .. item.id
	end
	return table.concat(parts, ",")
end

local function Targets(profile)
	local list, on = {}, OnBars()
	for _, spot in ipairs(Slots(profile)) do
		local kind, id = Held(spot.slot)
		if kind ~= nil and not Own(spot.ids, kind, id) then
			local best = Best(spot.ids)
			if best or Listed(spot.ids, on) then
				list[#list + 1] = { slot = spot.slot, ids = spot.ids, best = best }
			end
		end
	end
	return list
end

local function Mark(profile, record)
	local slots = {}
	for _, target in ipairs(Targets(profile)) do
		slots[#slots + 1] = target.slot
	end
	return Signature(Scan(profile, record, true)) .. "|" .. table.concat(slots, ",")
end

local function Spares(look)
	local list = {}
	for _, bar in ipairs(SPARE) do
		local hidden = ns.Installed("hide") and ns.Get("hide.enabled") ~= false and ns.Get("hide." .. bar.key) == true
		if not hidden and E.Shown(_G[bar.frame]) then
			for index = 1, WIDTH do
				local slot = ButtonSlot(bar.button, bar.first, index)
				if not look[slot] and Held(slot) == false then
					list[#list + 1] = slot
				end
			end
		end
	end
	return list
end

local function Move(from, to)
	if from == to or E.CursorBusy() or type(PickupAction) ~= "function" then
		return false
	end
	B.touched = true
	E.Call(PickupAction, from)
	if not E.CursorBusy() then
		return false
	end
	E.Call(E.Placer(), to)
	if E.CursorBusy() then
		E.Call(E.Placer(), from)
		if E.CursorBusy() then
			E.Call(ClearCursor)
		end
		return false
	end
	return Held(to) ~= false
end

local function Owner(targets, kind, id, except)
	if kind ~= "spell" or not Whole(id) then
		return nil
	end
	for _, target in ipairs(targets) do
		if target ~= except and Listed(target.ids, { [id] = true }) then
			return target
		end
	end
	return nil
end

local function Copy(target)
	local found, rank
	for slot = 1, SCAN do
		if slot ~= target.slot then
			local kind, id = Held(slot)
			if kind == "spell" and Whole(id) then
				for index, want in ipairs(target.ids) do
					if want == id and (rank == nil or index > rank) then
						found, rank = slot, index
					end
				end
			end
		end
	end
	return found
end

local function Swap(targets)
	for _ = 1, #targets do
		local moved = false
		for _, target in ipairs(targets) do
			local kind, id = Held(target.slot)
			local other = kind and Owner(targets, kind, id, target)
			if other and Held(other.slot) == false and Move(target.slot, other.slot) then
				moved = true
			end
		end
		if not moved then
			return
		end
	end
end

local function Park(target, spares)
	local to = spares[1]
	if to and Move(target.slot, to) then
		table.remove(spares, 1)
		return to
	end
	if to and Held(to) ~= false then
		table.remove(spares, 1)
	end
	B.stuck = B.stuck + 1
	return nil
end

local function Aside(targets, look)
	local spares, parked = Spares(look), {}
	for _, target in ipairs(targets) do
		local kind, id = Held(target.slot)
		if kind and not Own(target.ids, kind, id) and not Owner(targets, kind, id, target) and Park(target, spares) then
			B.aside = B.aside + 1
		end
	end
	Swap(targets)
	for _, target in ipairs(targets) do
		local kind, id = Held(target.slot)
		if kind and not Own(target.ids, kind, id) and Owner(targets, kind, id, target) then
			parked[#parked + 1] = Park(target, spares)
			Swap(targets)
		end
	end
	return parked
end

local function Layout()
	local profile, record = Look(), Record(false)
	if not profile or not record or not Usable() or type(PickupAction) ~= "function" or E.Fighting() or E.CursorBusy() then
		return
	end
	local targets, look = Targets(profile), {}
	for _, spot in ipairs(Slots(profile)) do
		look[spot.slot] = true
	end
	Swap(targets)
	local parked = Aside(targets, look)
	for _, target in ipairs(targets) do
		local kind, id = Held(target.slot)
		local done = Own(target.ids, kind, id)
		if not done and kind == false then
			local from = Copy(target)
			if from then
				done = Move(from, target.slot)
			elseif target.best then
				done = Put(target.slot, target.best)
			end
		end
		if done then
			B.placed = B.placed + 1
			record[target.slot] = "filled"
		else
			record[target.slot] = nil
		end
	end
	for _, slot in ipairs(parked) do
		if Held(slot) ~= false then
			B.aside = B.aside + 1
		end
	end
	if E.CursorBusy() then
		B.touched = true
		E.Call(ClearCursor)
	end
end

local function Fill()
	local profile, record = Look(), Record(false)
	if not profile or not record or not Usable() or E.Fighting() or E.CursorBusy() then
		return
	end
	for _, item in ipairs(Scan(profile, record)) do
		if Put(item.slot, item.id) then
			record[item.slot] = "filled"
			B.placed = B.placed + 1
		end
	end
	if E.CursorBusy() then
		B.touched = true
		E.Call(ClearCursor)
	end
end

local function Detach()
	local notice = B.notice
	if not notice or E.InCombat() then
		return
	end
	pcall(function()
		notice.overlay:Hide()
		notice.overlay:ClearAllPoints()
		notice.overlay:SetParent(UIParent)
	end)
end

local function Attach()
	local notice = B.notice
	if not notice or E.InCombat() then
		return
	end
	pcall(function()
		notice.overlay:SetParent(notice.place)
		notice.overlay:SetAllPoints(notice.place)
		notice.overlay:Show()
	end)
	pcall(function()
		local level = notice.place:GetFrameLevel()
		if ns.Finite(level) then
			notice.overlay:SetFrameLevel(level + 2)
		end
	end)
end

local function Hide()
	if not B.notice then
		return
	end
	if E.InCombat() then
		ns.OutOfCombat(Hide)
		return
	end
	Detach()
	B.notice.frame:Hide()
end

local function Later()
	local record = Record(false)
	if record and B.mark then
		record.later = B.mark
	end
	Hide()
end

local function Why(layout)
	if E.Fighting() then
		return "Flat UI: not in a fight. The offer comes back after it."
	elseif E.CursorBusy() then
		return "Flat UI: put down what the cursor holds first."
	elseif layout and B.stuck > 0 then
		return STUCK:format(B.stuck)
	elseif B.touched then
		return REFUSED
	elseif layout then
		return DONE
	end
	return "Flat UI: no empty bar button needs a spell now."
end

local function Settle()
	local profile, record = Look(), Record(false)
	if profile and record then
		record.later = Mark(profile, record)
	end
end

local function PreClick(self)
	B.keep = E.CursorBusy()
	B.placed, B.aside, B.stuck, B.touched = 0, 0, 0, false
	local layout = B.layout == true
	local ok, err = pcall(layout and Layout or Fill)
	if not ok then
		geterrorhandler()(err)
	end
	if B.placed + B.aside > 0 then
		local char = ns.Character()
		if type(char) == "table" then
			char.readyBarsSaid = not layout and B.placed or nil
			char.readyBarsLaid = layout and { placed = B.placed, aside = B.aside, stuck = B.stuck } or nil
		end
		local fine, why = pcall(Settle)
		if not fine then
			geterrorhandler()(why)
		end
		return
	end
	if B.touched then
		local char = ns.Character()
		if type(char) == "table" then
			char.readyBarsWhy = Why(layout)
		end
		return
	end
	print(Why(layout))
	if not E.InCombat() then
		pcall(self.SetAttribute, self, "type", nil)
	end
end

local function PostClick(self)
	if not E.InCombat() then
		pcall(self.SetAttribute, self, "type", "macro")
	end
	if not B.keep then
		Hide()
	end
end

local function Forward(overlay, button, script)
	overlay:SetScript(script, function(_, ...)
		local got, fn = pcall(button.GetScript, button, script)
		if got and type(fn) == "function" then
			fn(button, ...)
		end
	end)
end

local function Words()
	local notice = B.notice
	local text
	if B.layout then
		text = LAYOUT_TEXT:format(B.plan)
	elseif B.count > 0 then
		text = B.count == 1 and ONE or MANY:format(B.count)
	else
		text = ONLY_LAYOUT
	end
	notice.text:SetText(text)
	local fine, width = pcall(notice.text.GetStringWidth, notice.text)
	if fine and ns.Finite(width) then
		notice.frame:SetWidth(math.max(NOTICE_WIDTH, math.ceil(width) + PLACE_WIDTH + LATER_WIDTH + 30))
	end
	notice.mark:SetShown(B.layout == true)
end

local function Toggle()
	if not B.notice or (B.plan or 0) <= 0 then
		return
	end
	B.layout = not B.layout
	Words()
end

local function Tick(frame)
	local box = CreateFrame("Frame", nil, frame)
	ns.Own[box] = true
	box:SetSize(TICK_SIZE, TICK_SIZE)
	box:SetPoint("LEFT", frame, "TOPLEFT", 10, -NOTICE_HEIGHT - TICK_ROW / 2 + GAP)
	local edge = ns.Outline(box, box, true)
	if edge then
		ns.SetOutlineFill(edge, 0.05, 0.05, 0.05, 1)
	end
	local mark = box:CreateTexture(nil, "ARTWORK")
	mark:SetPoint("TOPLEFT", box, "TOPLEFT", 3, -3)
	mark:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -3, 3)
	mark:SetColorTexture(0.62, 0.08, 0.1, 1)
	mark:Hide()
	local label = ns.OwnText(frame, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("LEFT", box, "RIGHT", 6, 0)
	label:SetText(LAYOUT_LABEL)
	local hit = CreateFrame("Frame", nil, frame)
	ns.Own[hit] = true
	hit:SetPoint("LEFT", box, "LEFT", 0, 0)
	hit:SetSize(TICK_WIDTH, TICK_SIZE + GAP)
	hit:EnableMouse(true)
	hit:SetScript("OnMouseUp", function(_, which)
		if which == "LeftButton" then
			local ok, err = pcall(Toggle)
			if not ok then
				geterrorhandler()(err)
			end
		end
	end)
	return { box = box, mark = mark, label = label, hit = hit }
end

local function Place(frame)
	if not frame or E.InCombat() then
		return
	end
	local x, y
	if type(ns.MoverSpot) == "function" then
		x, y = ns.MoverSpot(MOVER, "TOP")
	end
	frame:ClearAllPoints()
	if ns.Finite(x) and ns.Finite(y) then
		frame:SetPoint("TOP", UIParent, "BOTTOMLEFT", x, y)
	else
		frame:SetPoint("TOP", UIParent, "TOP", 0, NOTICE_Y)
	end
end

local function Build()
	if B.notice then
		return true
	end
	if B.broken or E.InCombat() then
		return false
	end
	local ok, made = pcall(function()
		local frame = CreateFrame("Frame", nil, UIParent)
		ns.Own[frame] = true
		frame:SetSize(NOTICE_WIDTH, NOTICE_HEIGHT)
		Place(frame)
		frame:SetFrameStrata("DIALOG")
		pcall(frame.SetClampedToScreen, frame, true)
		local outline = ns.Outline(frame, frame, true)
		if outline then
			ns.SetOutlineFill(outline, 0.09, 0.09, 0.09, 0.95)
		end
		local text = ns.OwnText(frame, "OVERLAY", "GameFontHighlight")
		text:SetPoint("LEFT", frame, "TOPLEFT", 10, -NOTICE_HEIGHT / 2)
		local place = E.Button(frame, "Place and reload", PLACE_WIDTH, function()
			print("Flat UI: the Place button is not ready. Try again in a moment.")
		end)
		place:SetPoint("RIGHT", frame, "TOPRIGHT", -GAP, -NOTICE_HEIGHT / 2)
		local later = E.Button(frame, "Later", LATER_WIDTH, function()
			local fine, err = pcall(Later)
			if not fine then
				geterrorhandler()(err)
			end
		end)
		later:SetPoint("RIGHT", place, "LEFT", -GAP, 0)
		local tick = Tick(frame)
		local overlay = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
		ns.Own[overlay] = true
		overlay:Hide()
		overlay:SetFrameStrata("DIALOG")
		overlay:RegisterForClicks("LeftButtonUp")
		overlay:SetAttribute("type", "macro")
		overlay:SetAttribute("macrotext", MACRO)
		overlay:SetAttribute("useOnKeyDown", false)
		overlay:SetScript("PreClick", PreClick)
		overlay:SetScript("PostClick", PostClick)
		Forward(overlay, place, "OnEnter")
		Forward(overlay, place, "OnLeave")
		frame:Hide()
		return { frame = frame, text = text, place = place, overlay = overlay, tick = tick, mark = tick.mark }
	end)
	if not ok or type(made) ~= "table" then
		B.broken = true
		return false
	end
	B.notice = made
	return true
end

local function Shown()
	return B.notice ~= nil and E.Shown(B.notice.frame)
end

local function Show(count, plan)
	if E.InCombat() or not Build() then
		return
	end
	local notice = B.notice
	if not Shown() or plan <= 0 then
		B.layout = false
	end
	B.count, B.plan = count, plan
	local tick = notice.tick
	for _, part in ipairs({ tick.box, tick.label, tick.hit }) do
		part:SetShown(plan > 0)
	end
	notice.frame:SetHeight(plan > 0 and NOTICE_HEIGHT + TICK_ROW or NOTICE_HEIGHT)
	Words()
	Place(notice.frame)
	Attach()
	notice.frame:Show()
end

local function Offer(profile, fresh)
	local record = Record(false)
	if not record or not Usable() or E.Gamepad() then
		Hide()
		return
	end
	local list = Scan(profile, record)
	local plan = type(PickupAction) == "function" and #Targets(profile) or 0
	if #list == 0 and plan == 0 then
		Hide()
		return
	end
	local mark = Mark(profile, record)
	if not fresh and record.later == mark then
		return
	end
	B.mark = mark
	Show(#list, plan)
end

local function CardShown()
	return B.card ~= nil and E.Shown(B.card.frame)
end

local function CardHide()
	if B.card then
		B.card.frame:Hide()
	end
end

local Soon, CardSoon

local function Run()
	if E.Fighting() then
		ns.OutOfCombat(function()
			Soon(LEARN_WAIT)
		end)
		return
	end
	local touch = B.touch
	B.touch = nil
	local profile = Look()
	if not profile then
		Hide()
		return
	end
	local fresh = touch == profile.id
	if fresh then
		if profile.trackers and type(ns.TrackerAddClassNamed) == "function" then
			ns.TrackerAddClassNamed(profile.trackers)
		end
		Record(true)
	elseif CardShown() then
		return
	end
	Offer(profile, fresh)
end

Soon = function(wait)
	if type(C_Timer) ~= "table" or type(C_Timer.After) ~= "function" then
		return
	end
	B.token = B.token + 1
	local token = B.token
	C_Timer.After(wait, function()
		if token == B.token then
			ns.OutOfCombat(function()
				local ok, err = pcall(Run)
				if not ok then
					geterrorhandler()(err)
				end
			end)
		end
	end)
end

local function CardWanted()
	local profile = type(S.OwnPreset) == "function" and S.OwnPreset() or nil
	local char = ns.Character()
	if not profile or type(char) ~= "table" or B.touch or not ns.Started() or S.SeenNow(profile) then
		return nil
	end
	if type(ns.WelcomeWanted) == "function" and ns.WelcomeWanted() then
		return nil
	end
	if not Using(profile) or type(char.readyBars) ~= "table" or S.Stale(profile, S.FindProfile(profile.label)) then
		return profile
	end
	S.Seen(profile)
	return nil
end

local function Use()
	local profile = S.OwnPreset()
	if not profile then
		CardHide()
		return
	end
	local ok, why = S.UseReady(profile.id)
	if ok then
		CardHide()
		return
	end
	print(why == "combat" and "Flat UI: not in a fight. The card comes back after it." or ("Flat UI: %s"):format(tostring(why)))
end

local function NotNow()
	local profile = S.OwnPreset()
	if profile then
		S.Seen(profile)
	end
	CardHide()
	print(CARD_LATER)
	if Record(false) and Look() then
		Soon(PICK_WAIT)
	end
end

local function Guarded(fn)
	return function()
		local ok, err = pcall(fn)
		if not ok then
			geterrorhandler()(err)
		end
	end
end

local function CardBuild()
	if B.card then
		return true
	end
	if B.cardBroken or E.InCombat() then
		return false
	end
	local ok, made = pcall(function()
		local frame = CreateFrame("Frame", nil, UIParent)
		ns.Own[frame] = true
		frame:SetSize(CARD_WIDTH, NOTICE_HEIGHT)
		Place(frame)
		frame:SetFrameStrata("DIALOG")
		pcall(frame.SetClampedToScreen, frame, true)
		local outline = ns.Outline(frame, frame, true)
		if outline then
			ns.SetOutlineFill(outline, 0.09, 0.09, 0.09, 0.95)
		end
		local text = ns.OwnText(frame, "OVERLAY", "GameFontHighlight")
		text:SetPoint("LEFT", frame, "LEFT", 10, 0)
		text:SetText(CARD_TEXT)
		local use = E.Button(frame, "Use it", USE_WIDTH, Guarded(Use))
		use:SetPoint("RIGHT", frame, "RIGHT", -GAP, 0)
		local later = E.Button(frame, "Not now", NOT_WIDTH, Guarded(NotNow))
		later:SetPoint("RIGHT", use, "LEFT", -GAP, 0)
		local fine, width = pcall(text.GetStringWidth, text)
		if fine and ns.Finite(width) then
			frame:SetWidth(math.max(CARD_WIDTH, math.ceil(width) + USE_WIDTH + NOT_WIDTH + 30))
		end
		frame:Hide()
		return { frame = frame, text = text, use = use, later = later }
	end)
	if not ok or type(made) ~= "table" then
		B.cardBroken = true
		return false
	end
	B.card = made
	return true
end

local function CardMaybe()
	if E.Fighting() then
		B.cardAgain = true
		return
	end
	if not CardWanted() or not CardBuild() then
		return
	end
	Hide()
	Place(B.card.frame)
	B.card.frame:Show()
end

CardSoon = function(wait)
	if type(C_Timer) ~= "table" or type(C_Timer.After) ~= "function" then
		return
	end
	C_Timer.After(wait, function()
		ns.OutOfCombat(Guarded(CardMaybe))
	end)
end

function S.Touch(profile)
	if type(profile) ~= "table" or profile.only == nil or not (profile.bars or profile.trackers) then
		return
	end
	B.touch = profile.id
	if ns.Started() then
		Soon(PICK_WAIT)
	end
end

function S.Touched()
	local char = ns.Character()
	if type(char) == "table" and char.readyBarsSaid ~= nil then
		local count = char.readyBarsSaid
		char.readyBarsSaid = nil
		if Whole(count) then
			print(LINE:format(count))
		end
	end
	if type(char) == "table" and char.readyBarsLaid ~= nil then
		local laid = char.readyBarsLaid
		char.readyBarsLaid = nil
		if type(laid) == "table" and ns.Finite(laid.placed) and ns.Finite(laid.aside) then
			print(LAID:format(laid.placed, laid.aside))
			if Whole(laid.stuck) then
				print(STUCK:format(laid.stuck))
			end
		end
	end
	if type(char) == "table" and char.readyBarsWhy ~= nil then
		local why = char.readyBarsWhy
		char.readyBarsWhy = nil
		if type(why) == "string" and not ns.IsSecret(why) then
			print(why)
		end
	end
	if B.touch then
		Soon(LOGIN_WAIT)
	elseif type(S.OwnPreset) == "function" and S.OwnPreset() then
		CardSoon(CARD_WAIT)
	end
end

local function Heard(event)
	if event == "PLAYER_REGEN_DISABLED" then
		if Shown() then
			B.again = true
			Hide()
		end
		if CardShown() then
			B.cardAgain = true
			CardHide()
		end
		return
	elseif event == "PLAYER_REGEN_ENABLED" then
		if B.again then
			B.again = nil
			Soon(LEARN_WAIT)
		end
		if B.cardAgain then
			B.cardAgain = nil
			CardSoon(LEARN_WAIT)
		end
		return
	end
	if B.touch == nil and ns.Started() and Record(false) and Look() then
		Soon(LEARN_WAIT)
	end
end

local function Sized(method)
	local frame = (CardShown() and B.card.frame) or (B.notice and B.notice.frame)
	if frame then
		local ok, value = pcall(frame[method], frame)
		if ok and ns.Finite(value) and value > 0 then
			return value
		end
	end
end

function ns.ReadyLineShown()
	return B.notice ~= nil or B.card ~= nil
end

function ns.ReadyLineWidth()
	return Sized("GetWidth")
end

function ns.ReadyLineHeight()
	return Sized("GetHeight")
end

function ns.ReadyLineMoved()
	if E.InCombat() then
		ns.OutOfCombat(ns.ReadyLineMoved)
		return
	end
	Place(B.notice and B.notice.frame)
	Place(B.card and B.card.frame)
end

local frame = CreateFrame("Frame")
ns.Own[frame] = true
frame:SetScript("OnEvent", function(_, event)
	local ok, err = pcall(Heard, event)
	if not ok then
		geterrorhandler()(err)
	end
end)
for _, event in ipairs({ "LEARNED_SPELL_IN_TAB", "LEARNED_SPELL_IN_SKILL_LINE", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
	pcall(frame.RegisterEvent, frame, event)
end
