local _, ns = ...

local H = ns.HealthCurve
local PART, LOW, weak = H.PART, H.LOW, H.weak
local Get, Step, Tint, Probe, Switches, Sync = H.Get, H.Step, H.Tint, H.Probe, H.Switches, H.Sync
local plates = setmetatable({}, weak)
local installed, missing = false, false

local function Bar(frame)
	local bar = frame.healthBar
	if bar == nil then
		local container = frame.HealthBarsContainer
		bar = container ~= nil and not ns.Forbidden(container) and container.healthBar or nil
	end
	if bar ~= nil and not ns.Forbidden(bar) then
		return bar
	end
	return nil
end

local function Styled(frame)
	local friend = frame.isFriend
	return Get("nameplates.friendly") == true or ns.IsSecret(friend) or friend ~= true
end

local function PlateUnit(frame)
	local unit = frame.unit
	if type(unit) == "string" and not ns.IsSecret(unit) then
		return unit
	end
	return nil
end

local function PlateOn(frame)
	return ns.Enabled("nameplates") and ns.IsPlate(frame) and Styled(frame) and Probe(false)
end

local function ColourPlate(frame, rec, fromGame)
	local bar = Bar(frame)
	if bar == nil then
		return
	end
	local unit = PlateUnit(frame)
	local wanted = unit ~= nil and Get("nameplates.healthByLeft") == true and PlateOn(frame) and not ns.PartStopped("nameplates", PART)
	local overridden = wanted and ns.PlateOverride ~= nil and ns.PlateOverride(frame)
	if wanted and not overridden then
		if fromGame or not rec.painted then
			local r, g, b, a = bar:GetStatusBarColor()
			rec.game = { r, g, b, a }
		end
		rec.painted = true
		Tint(bar, unit)
	elseif rec.painted then
		rec.painted = nil
		local game = rec.game
		if overridden then
			rec.game = nil
		elseif game ~= nil and not fromGame then
			bar:SetStatusBarColor(game[1], game[2], game[3], game[4])
		end
	end
end

local RunPlate

local function BorderPlate(frame, rec)
	local bar = Bar(frame)
	if bar == nil then
		return
	end
	local unit = PlateUnit(frame)
	local want = unit ~= nil and Get("nameplates.lowHealth") == true and PlateOn(frame) and not ns.PartStopped("nameplates", LOW)
	local low = rec.low
	if not want then
		if low ~= nil and low.shown then
			low.shown = nil
			low.holder:Hide()
		end
		return
	end
	if low == nil then
		if InCombatLockdown() and ns.MaybeProtected(bar) then
			if not rec.lowQueued then
				rec.lowQueued = true
				ns.OutOfCombat(function()
					rec.lowQueued = nil
					if ns.IsPlate(frame) then
						RunPlate(frame, false)
					end
				end)
			end
			return
		end
		local holder = CreateFrame("Frame", nil, bar)
		ns.Own[holder] = true
		holder:SetAllPoints(bar)
		low = { holder = holder, outline = ns.Outline(holder, holder) }
		rec.low = low
		ns.SetOutline(low.outline, true, false)
	end
	ns.SetOutlineColour(low.outline, ns.Colour("nameplates.lowHealthColour"))
	low.holder:SetAlpha(UnitHealthPercent(unit, true, Step(Get("nameplates.lowHealthAt"))))
	if not low.shown then
		low.shown = true
		low.holder:Show()
	end
end

local function Record(frame)
	local rec = plates[frame]
	if rec == nil then
		rec = {}
		plates[frame] = rec
	end
	return rec
end

function RunPlate(frame, fromGame)
	local rec = Record(frame)
	if ns.IsStopped("nameplates") then
		pcall(ColourPlate, frame, rec, fromGame)
		pcall(BorderPlate, frame, rec)
		return
	end
	if not ns.EachPart("nameplates", PART, ColourPlate, frame, rec, fromGame) and ns.PartStopped("nameplates", PART) then
		ns.EachPlate(function(other)
			pcall(ColourPlate, other, Record(other), false)
		end)
	end
	if not ns.EachPart("nameplates", LOW, BorderPlate, frame, rec) and ns.PartStopped("nameplates", LOW) then
		ns.EachPlate(function(other)
			pcall(BorderPlate, other, Record(other))
		end)
	end
end

local function OnHealth(frame)
	if ns.IsPlate(frame) and (plates[frame] ~= nil or Get("nameplates.healthByLeft") == true or Get("nameplates.lowHealth") == true) then
		RunPlate(frame, true)
	end
end

local function Install()
	if installed or missing or not (Get("nameplates.healthByLeft") == true or Get("nameplates.lowHealth") == true) or not Probe(false) then
		return
	end
	if ns.FollowGlobal("CompactUnitFrame_UpdateHealthColor", OnHealth) then
		installed = true
	else
		missing = true
		ns.Note("nameplates", "Health curve: the game's health colour call was not found, so nameplate health bars keep the game's colours.")
	end
end

local extra = ns.PlateExtra
extra.show[#extra.show + 1] = function(frame)
	Install()
	if plates[frame] ~= nil or Get("nameplates.healthByLeft") == true or Get("nameplates.lowHealth") == true then
		RunPlate(frame, false)
	end
end
extra.leave[#extra.leave + 1] = function(frame)
	local rec = plates[frame]
	if rec ~= nil then
		rec.painted, rec.game, rec.lowQueued = nil, nil, nil
		if rec.low ~= nil and rec.low.shown then
			rec.low.shown = nil
			rec.low.holder:Hide()
		end
	end
end
extra.refresh[#extra.refresh + 1] = function()
	if Switches() then
		Probe(true)
	end
	Install()
	if Switches() or next(plates) ~= nil then
		ns.EachPlate(RunPlate, false)
	end
	Sync()
end
