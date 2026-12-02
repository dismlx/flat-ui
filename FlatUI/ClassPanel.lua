local ADDON, ns = ...

local Kit = ns.ClassKit
local MEDIA = "Interface\\AddOns\\" .. (ADDON or "FlatUI") .. "\\Media\\"

function Kit.PanelK(name, spotY)
	return {
		NAME = name, GAP = 8, BAR = 6, BAR_GAP = 3, NEXT = 1.25, CROP = 0.08, THIN = 1, BOLD = 2, DASH = 6, DASH_GAP = 4, MISSING_ALPHA = 0.45,
		COOLING_ALPHA = 0.5, FADE = 0.2, TICK = 0.1, GCD = 1.6, SPOT_Y = spotY or 300,
		GOLD = { 1, 0.82, 0 }, RED = { 0.9, 0.2, 0.2 }, AMBER = { 1, 0.7, 0.2 }, DARK = { 0, 0, 0 }, WRONG = { 1, 0.3, 0.25 },
		WHITE = "Interface\\Buttons\\WHITE8X8", GLOW = MEDIA .. "Glow.tga",
		NIGHT = { EDGE_PX = 1.2, BACK = { 1, 1, 1 }, BACK_A = 0.1, NEXT = { 1, 0.82, 0.4 }, NEXT_PX = 3, NEXT_A = 0.18, MISS = { 0.761, 0.227, 0.42 },
			MISS_A = 0.22, DASH = 4, DASH_GAP = 3, BAR = { 0.561, 0.82, 0.541 }, BAR_H = 3, BAR_GAP = 2 },
		TIP_ON = "On: %s left.", TIP_ON_PLAIN = "On.", TIP_OFF = "Not on.", TIP_READY = "Ready.", TIP_COOLING = "Ready in %s.", TIP_STACKS = "%d of %d stacks.",
		TIP_NEXT = "Next to cast.", TIP_WAIT = "Waiting: %d of %d.", TIP_CLICK = "Click: choose and order the spells.", TIP_WRONG = "Needs %s.",
		SECONDS = "%d s", TENTHS = "%.1f s",
	}
end

function Kit.Panel(C, P, K)
	local Own, Try, Tex, Colour = Kit.Own, Kit.Try, Kit.Tex, Kit.Colour
	P.recs, P.states, P.alpha, P.wait, P.ledger = P.recs or {}, {}, 0, 0, {}
	P.K = K

	local function Dark()
		return ns.ThemeDark ~= nil and ns.ThemeDark() == true
	end
	P.Dark = Dark

	local function Seconds(left)
		if not ns.Finite(left) or left <= 0 then
			return ""
		end
		if left >= 10 then
			return K.SECONDS:format(math.floor(left + 0.5))
		end
		return K.TENTHS:format(left)
	end
	P.Seconds = Seconds

	Kit.Visuals(P, K)

	function P.DashSpec()
		if Dark() then
			return K.NIGHT.DASH, K.NIGHT.DASH_GAP, K.NIGHT.EDGE_PX
		end
		return K.DASH, K.DASH_GAP, K.BOLD
	end

	function P.Size()
		local size = C.Opt("size")
		return ns.Finite(size) and size or 48
	end

	function P.Spot()
		if type(ns.MoverSpot) == "function" then
			local ok, x, y = pcall(ns.MoverSpot, K.NAME, "BOTTOM")
			if ok and ns.Finite(x) and ns.Finite(y) then
				return x, y
			end
		end
		return nil
	end

	function P.Place()
		local frame = P.frame
		if not frame then
			return
		end
		local x, y = P.Spot()
		frame:ClearAllPoints()
		if x then
			frame:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", x, y)
		else
			frame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, K.SPOT_Y)
		end
	end
	P.Placed = P.Place

	function P.MakeRec(index)
		local frame = Own(CreateFrame("Frame", nil, P.frame))
		frame:SetSize(48, 48)
		local rec = { frame = frame, index = index }
		rec.back = Tex(frame, "BACKGROUND")
		rec.back:SetAllPoints(frame)
		Colour(rec.back, K.DARK, 0.7)
		rec.icon = Tex(frame, "ARTWORK")
		rec.icon:SetAllPoints(frame)
		rec.icon:SetTexCoord(K.CROP, 1 - K.CROP, K.CROP, 1 - K.CROP)
		rec.tint = Tex(frame, "ARTWORK", 1)
		rec.tint:SetAllPoints(frame)
		rec.tint:Hide()
		P.Edges(rec)
		rec.bar, rec.barBack = P.Bar(frame, K.GOLD)
		rec.bar:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, -K.BAR_GAP)
		rec.bar:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 0, -K.BAR_GAP)
		rec.bar:SetHeight(K.BAR)
		local top = Own(CreateFrame("Frame", nil, frame))
		top:SetAllPoints(frame)
		top:SetFrameLevel(frame:GetFrameLevel() + 6)
		rec.top = top
		rec.text = ns.OwnText(top, "OVERLAY", "NumberFontNormalLarge")
		if rec.text then
			rec.text:SetPoint("CENTER", top, "CENTER", 0, 0)
		end
		rec.count = ns.OwnText(top, "OVERLAY", "NumberFontNormal")
		if rec.count then
			rec.count:SetPoint("BOTTOMRIGHT", top, "BOTTOMRIGHT", -2, 2)
		end
		rec.mark = ns.OwnText(top, "OVERLAY", "GameFontNormalSmall")
		if rec.mark then
			rec.mark:SetPoint("TOPLEFT", top, "TOPLEFT", 2, -2)
		end
		frame:SetScript("OnEnter", function()
			P.Enter(rec)
		end)
		frame:SetScript("OnLeave", function()
			P.Leave()
		end)
		frame:SetScript("OnMouseUp", function()
			P.Click()
		end)
		P.recs[index] = rec
		return rec
	end

	function P.Build()
		if P.frame then
			return true
		end
		local frame = Own(CreateFrame("Frame", K.NAME, UIParent))
		frame:SetSize(1, 1)
		frame:SetFrameStrata("MEDIUM")
		frame:SetAlpha(0)
		frame:Hide()
		P.frame = frame
		P.Place()
		frame:SetScript("OnUpdate", function(_, elapsed)
			P.Update(elapsed)
		end)
		return true
	end

	function P.AurasOpen()
		local secrets = C_Secrets
		local call = type(secrets) == "table" and secrets.ShouldAurasBeSecret
		if type(call) == "function" then
			local ok, answer = pcall(call)
			return ok and not ns.IsSecret(answer) and answer == false
		end
		return not C.Fighting()
	end

	function P.ReadUnit(unit, filter)
		local units = C_UnitAuras
		if type(units) ~= "table" or type(units.GetUnitAuras) ~= "function" or not P.AurasOpen() then
			return nil
		end
		local ok, list = pcall(units.GetUnitAuras, unit, filter)
		if not ok or ns.IsSecret(list) or type(list) ~= "table" then
			return nil
		end
		local found = {}
		for _, aura in ipairs(list) do
			if type(aura) == "table" and not ns.IsSecret(aura) then
				local id, name = aura.spellId, aura.name
				local family = (C.Whole(id) and C.FamilyOfId(id)) or (C.Text(name) and C.FamilyOfName(name)) or nil
				if family and found[family.key] == nil then
					local expires, length, stacks = aura.expirationTime, aura.duration, aura.applications
					found[family.key] = { expires = ns.Finite(expires) and expires > 0 and expires or nil, length = ns.Finite(length) and length > 0 and length or nil,
						stacks = ns.Finite(stacks) and stacks > 0 and stacks or 1 }
				end
			end
		end
		return found
	end

	function P.Read()
		local mine, any, own = P.ReadUnit("target", "HARMFUL|PLAYER"), P.ReadUnit("target", "HARMFUL"), P.ReadUnit("player", "HELPFUL")
		if mine == nil and any == nil and own == nil then
			return nil
		end
		return { mine = mine or {}, any = any or {}, own = own or {} }
	end

	function P.Cooldown(family)
		local id = C.KnownId(family)
		local spell = C_Spell
		if id and type(spell) == "table" and type(spell.GetSpellCooldown) == "function" then
			local ok, info = pcall(spell.GetSpellCooldown, id)
			if ok and type(info) == "table" and not ns.IsSecret(info) then
				local start, length = info.startTime, info.duration
				if ns.Finite(start) and ns.Finite(length) and not ns.IsSecret(start) and not ns.IsSecret(length) then
					if length > K.GCD and start + length > C.Now() then
						return start + length
					end
					return false
				end
			end
		end
		local cast = P.ledger.casts and P.ledger.casts[family.key]
		if cast and ns.Finite(family.cd) and cast + family.cd > C.Now() then
			return cast + family.cd
		end
		return false
	end

	function P.IsUsable(family)
		local id = C.KnownId(family)
		local spell = C_Spell
		local call = type(spell) == "table" and spell.IsSpellUsable or IsUsableSpell
		if not id or type(call) ~= "function" then
			return false
		end
		local ok, usable = pcall(call, id)
		return ok and not ns.IsSecret(usable) and usable == true
	end

	function P.DurationOf(family, id)
		local du = family.du
		if type(du) == "table" then
			for index, each in ipairs(family.ids) do
				if each == id then
					return du[index] or du[#du]
				end
			end
			return du[#du]
		end
		return du
	end

	function P.Guess(family)
		local entry = P.ledger[family.kind == "debuff" and "target" or "player"]
		local info = entry and entry[family.key]
		if info and info.expires and info.expires > C.Now() then
			return info
		end
		return nil
	end

	function P.StateOf(family, index, reading, low)
		local st = { family = family, key = family.key, index = index }
		local now = C.Now()
		if family.kind == "cooldown" then
			local ready = P.Cooldown(family)
			if ready then
				st.state, st.expires, st.left = "cooling", ready, ready - now
			else
				st.state = "ready"
			end
		elseif family.kind == "usable" then
			local ready = P.Cooldown(family)
			local usable = P.IsUsable(family)
			if ready then
				st.state, st.expires, st.left = "cooling", ready, ready - now
			else
				st.state = usable and "ready" or "waiting"
			end
		elseif family.kind == "proc" then
			local info = reading and reading.own[family.key] or P.Guess(family)
			local stacks = info and (info.stacks or 1) or 0
			st.stacks, st.want = stacks, family.need or 1
			st.state = stacks >= st.want and "ready" or "waiting"
			st.expires = info and info.expires
		else
			local set = family.kind == "buff" and "own" or (family.any and "any" or "mine")
			local info = reading and reading[set][family.key]
			if not info then
				info = P.Guess(family)
				if info then
					st.guess = true
				end
			end
			if info then
				st.expires, st.length = info.expires, info.length or P.DurationOf(family, C.KnownId(family))
				st.left = info.expires and (info.expires - now) or nil
				st.stacks, st.want = info.stacks or 1, family.stacks
				if st.want and st.stacks < st.want then
					st.state = "stacking"
				else
					st.state = "on"
				end
				if st.left and st.left < low then
					st.low = true
				end
			else
				st.state, st.want = "missing", family.stacks
			end
		end
		if type(C.Blocked) == "function" then
			local ok, need = pcall(C.Blocked, family)
			if ok and need then
				st.blocked = need
			end
		end
		return st
	end

	function P.Wants(st)
		return st.state == "missing" or st.state == "stacking" or st.state == "ready" or (st.state == "on" and st.low)
	end

	function P.Compute()
		local order = C.Order()
		local low = C.Opt("lowTime") or 3
		local reading = P.Read()
		local states, pick = {}, nil
		for index, family in ipairs(order) do
			local st = P.StateOf(family, index, reading, low)
			if not pick and not st.blocked and P.Wants(st) then
				pick = index
			end
			states[index] = st
		end
		if pick then
			states[pick].next = true
		end
		return states, reading ~= nil
	end

	function P.SampleStates()
		local states = {}
		local kinds = { "on", "missing", "ready", "cooling", "stacking" }
		for index, family in ipairs(C.Order()) do
			local state = kinds[(index - 1) % #kinds + 1]
			states[index] = { family = family, key = family.key, index = index, state = state, left = 6 + index, length = 15, expires = C.Now() + 6 + index,
				stacks = family.stacks and 3 or nil, want = family.stacks, next = index == 2 }
		end
		return states
	end

	function P.Wanted()
		if not (C.On() and C.Opt("panel")) then
			return false
		end
		if P.sampling then
			return true
		end
		if #C.Order() == 0 then
			return false
		end
		if C.Fighting() then
			return true
		end
		local ok, exists = pcall(UnitExists, "target")
		return ok and not ns.IsSecret(exists) and exists == true
	end

	function P.Edge(rec, st)
		local dark, N = Dark(), K.NIGHT
		if st.next then
			if dark then
				P.SetEdges(rec, N.NEXT_PX, N.NEXT)
			else
				P.SetEdges(rec, K.BOLD, K.GOLD)
			end
		elseif st.state == "missing" or st.state == "stacking" then
			P.PlaceDashes(rec, rec.size)
			P.SetDashes(rec, dark and N.MISS or K.RED)
		elseif st.low then
			P.SetEdges(rec, K.BOLD, K.AMBER)
		elseif dark then
			P.SetEdges(rec, N.EDGE_PX, ns.ThemeTool("edge") or K.DARK)
		else
			P.SetEdges(rec, K.THIN, K.DARK)
		end
	end

	function P.PaintRec(rec, st)
		local size = P.Size()
		local grow = st.next and K.NEXT or 1
		rec.size = math.floor(size * grow + 0.5)
		if rec.drawn ~= rec.size then
			local frame = rec.frame
			local function Apply(value)
				rec.drawn = value
				frame:SetSize(value, value)
			end
			if ns.Motion then
				ns.Motion.To(rec, "size", rec.size, ns.Motion.TIME.normal, "outBack", Apply, nil, rec.drawn)
			else
				Apply(rec.size)
			end
		end
		rec.icon:SetTexture(C.FamilyIcon(st.family))
		local alpha = 1
		if st.state == "missing" or st.state == "waiting" then
			alpha = K.MISSING_ALPHA
		elseif st.state == "cooling" then
			alpha = K.COOLING_ALPHA
		end
		if st.next then
			alpha = 1
		end
		rec.icon:SetAlpha(alpha)
		Try(rec.icon, "SetDesaturated", st.state == "cooling" or st.state == "waiting")
		P.Edge(rec, st)
		if Dark() then
			Colour(rec.back, K.NIGHT.BACK, K.NIGHT.BACK_A)
		else
			Colour(rec.back, K.DARK, 0.7)
		end
		local left = st.left
		if rec.text then
			rec.text:SetText((st.state == "on" or st.state == "stacking" or st.state == "cooling") and Seconds(left) or "")
		end
		if rec.count then
			local show = st.want and st.want > 1 and (st.stacks or 0) > 0
			local text = show and tostring(st.stacks) or ""
			if text ~= rec.countText then
				rec.countText = text
				rec.count:SetText(text)
				if text ~= "" and ns.Motion then
					ns.Motion.Pop(rec.count, 1.5, ns.Motion.TIME.slow)
				end
			end
		end
		if rec.mark then
			rec.mark:SetText(st.blocked and (type(C.MarkOf) == "function" and C.MarkOf(st.blocked) or st.blocked:sub(1, 1):upper()) or "")
			if st.blocked then
				rec.mark:SetTextColor(K.WRONG[1], K.WRONG[2], K.WRONG[3])
			end
		end
		local barShown = (st.state == "on" or st.state == "stacking") and ns.Finite(left) and ns.Finite(st.length) and st.length > 0
		rec.bar:SetShown(barShown == true)
		if barShown then
			local tone = st.low and K.AMBER or (Dark() and K.NIGHT.BAR or K.GOLD)
			rec.bar:SetStatusBarColor(tone[1], tone[2], tone[3], 1)
			rec.bar:SetValue(math.max(0, math.min(1, left / st.length)))
		end
		rec.ends = barShown and st.expires or nil
		rec.length = barShown and st.length or nil
		rec.st = st
		rec.frame:Show()
	end

	function P.Layout(states)
		local x, gap, size = 0, K.GAP, P.Size()
		for index, st in ipairs(states) do
			local rec = P.recs[index] or P.MakeRec(index)
			P.PaintRec(rec, st)
			rec.frame:ClearAllPoints()
			rec.frame:SetPoint("BOTTOMLEFT", P.frame, "BOTTOMLEFT", x, K.BAR + K.BAR_GAP)
			x = x + rec.size + gap
		end
		for index = #states + 1, #P.recs do
			P.recs[index].frame:Hide()
			P.recs[index].st = nil
		end
		P.frame:SetSize(math.max(1, x - gap), size * K.NEXT + K.BAR + K.BAR_GAP)
		if type(C.AfterLayout) == "function" then
			pcall(C.AfterLayout, P, states)
		end
	end

	function P.Paint()
		if not P.frame then
			return
		end
		local states = P.sampling and P.SampleStates() or P.Compute()
		P.states = states
		P.Layout(states)
	end

	function P.Update(elapsed)
		P.wait = P.wait - (ns.Finite(elapsed) and elapsed or 0)
		local goal = P.Wanted() and 1 or 0
		if P.alpha ~= goal then
			local step = (ns.Finite(elapsed) and elapsed or 0) / K.FADE
			P.alpha = goal > P.alpha and math.min(goal, P.alpha + step) or math.max(goal, P.alpha - step)
			P.frame:SetAlpha(P.alpha)
		end
		if P.alpha <= 0 and goal == 0 then
			P.frame:Hide()
			return
		end
		if P.wait <= 0 then
			P.wait = K.TICK
			P.Paint()
			return
		end
		local now = C.Now()
		for _, rec in ipairs(P.recs) do
			if rec.ends and rec.length and rec.st then
				rec.bar:SetValue(math.max(0, math.min(1, (rec.ends - now) / rec.length)))
			end
		end
	end

	function P.Sync()
		if not C.On() then
			if P.frame then
				P.frame:Hide()
			end
			return
		end
		P.Build()
		P.Place()
		if P.Wanted() or P.alpha > 0 then
			P.frame:Show()
			P.wait = 0
		end
	end

	function P.Shown(option)
		return option ~= "panel" or #C.Order() > 0
	end

	function P.Changed()
		if P.frame then
			P.wait = 0
			P.Sync()
		end
	end

	function P.Target()
		local guid = C.Ask(UnitGUID, "target")
		if guid ~= P.ledger.guid then
			P.ledger.guid, P.ledger.target = guid, {}
		end
		P.Sync()
	end

	function P.Aura()
		P.wait = 0
	end

	P.Cooldowns, P.Usable, P.Fight, P.Health = P.Aura, P.Aura, P.Sync, P.Aura

	function P.Spells()
		P.Changed()
	end

	function P.Succeeded(_, _, spellID)
		if ns.IsSecret(spellID) or not C.Whole(spellID) then
			return
		end
		local family = C.FamilyOfId(spellID)
		if not family then
			return
		end
		local now = C.Now()
		P.ledger.casts = P.ledger.casts or {}
		P.ledger.casts[family.key] = now
		if family.kind == "debuff" or family.kind == "buff" then
			local side = family.kind == "debuff" and "target" or "player"
			P.ledger[side] = P.ledger[side] or {}
			local was = P.ledger[side][family.key]
			local stacks = family.stacks and math.min(family.stacks, ((was and was.expires and was.expires > now) and was.stacks or 0) + 1) or 1
			local du = P.DurationOf(family, spellID)
			P.ledger[side][family.key] = { expires = ns.Finite(du) and now + du or nil, stacks = stacks }
		end
		if type(C.Spent) == "function" then
			pcall(C.Spent, family)
		end
		P.wait = 0
	end

	function P.Click()
		if C.Fighting() then
			return
		end
		if C.Picker and C.Picker.Toggle then
			C.Picker.Toggle()
		end
	end

	function P.Enter(rec)
		local tip, st = GameTooltip, rec.st
		if not (tip and st) or not P.AurasOpen() then
			return
		end
		Try(tip, "SetOwner", rec.frame, "ANCHOR_TOP")
		Try(tip, "AddLine", C.Label(st.family), 1, 1, 1)
		local line
		if st.state == "on" then
			line = ns.Finite(st.left) and K.TIP_ON:format(Seconds(st.left)) or K.TIP_ON_PLAIN
		elseif st.state == "stacking" or (st.state == "missing" and st.want) then
			line = K.TIP_STACKS:format(st.stacks or 0, st.want or 1)
		elseif st.state == "missing" then
			line = K.TIP_OFF
		elseif st.state == "ready" then
			line = st.want and st.want > 1 and K.TIP_STACKS:format(st.stacks or 0, st.want) or K.TIP_READY
		elseif st.state == "cooling" then
			line = K.TIP_COOLING:format(Seconds(st.left))
		elseif st.state == "waiting" then
			line = K.TIP_WAIT:format(st.stacks or 0, st.want or 1)
		end
		if line then
			Try(tip, "AddLine", line)
		end
		if st.blocked then
			Try(tip, "AddLine", K.TIP_WRONG:format(st.blocked), K.WRONG[1], K.WRONG[2], K.WRONG[3])
		end
		if st.next then
			Try(tip, "AddLine", K.TIP_NEXT, K.GOLD[1], K.GOLD[2], K.GOLD[3])
		end
		Try(tip, "AddLine", K.TIP_CLICK, 0.6, 0.6, 0.6)
		Try(tip, "Show")
	end

	function P.Leave()
		if GameTooltip then
			Try(GameTooltip, "Hide")
		end
	end

	function P.Sample(on)
		P.sampling = on and true or nil
		P.Sync()
	end

	function P.Status()
		local names = {}
		for _, st in ipairs(P.states or {}) do
			names[#names + 1] = C.Label(st.family) .. " " .. st.state .. (st.next and " (next)" or "")
		end
		return #names > 0 and { C.T.PANEL_NOW:format(table.concat(names, ", ")) } or {}
	end

	return P
end
