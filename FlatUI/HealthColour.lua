local _, ns = ...

local PART, LOW = "health curve", "low health border"
local EVERY = 0.1
local WHITE = "Interface\\Buttons\\WHITE8X8"
local TELL_LOW = "Flat UI: the low health border shows when the fight ends."
local weak = { __mode = "k" }

local state = { probed = false, works = false, why = nil, steps = {} }
local resource = {}

local function Get(path)
	return ns.Get(path)
end

local function Colour(path)
	local r, g, b = ns.Colour(path)
	return CreateColor(r, g, b, 1)
end

local function Curve()
	local key = table.concat({ Get("general.healthLow"), Get("general.healthHalf"), Get("general.healthFull") }, ":")
	if state.curve == nil or state.curveKey ~= key then
		local curve = C_CurveUtil.CreateColorCurve()
		curve:AddPoint(0, Colour("general.healthLow"))
		curve:AddPoint(0.5, Colour("general.healthHalf"))
		curve:AddPoint(1, Colour("general.healthFull"))
		state.curve, state.curveKey = curve, key
	end
	return state.curve
end

function ns.HealthLeftColour(fraction)
	local share = math.max(0, math.min(1, fraction))
	local from, to, at = "general.healthLow", "general.healthHalf", share * 2
	if share > 0.5 then
		from, to, at = "general.healthHalf", "general.healthFull", (share - 0.5) * 2
	end
	local r1, g1, b1 = ns.Colour(from)
	local r2, g2, b2 = ns.Colour(to)
	return r1 + (r2 - r1) * at, g1 + (g2 - g1) * at, b1 + (b2 - b1) * at
end

local function Step(at)
	local curve = state.steps[at]
	if curve == nil then
		curve = C_CurveUtil.CreateCurve()
		curve:SetType(Enum.LuaCurveType.Step)
		curve:AddPoint(0, 1)
		curve:AddPoint(at / 100, 0)
		state.steps[at] = curve
	end
	return curve
end

local function Tint(bar, unit)
	local colour = UnitHealthPercent(unit, true, Curve())
	bar:SetStatusBarColor(colour:GetRGB())
end

local function Probe(again)
	if state.works or (state.probed and not again) then
		return state.works
	end
	state.probed = true
	local ok, err = pcall(function()
		if state.hidden == nil then
			state.hidden = CreateFrame("StatusBar")
			ns.Own[state.hidden] = true
			state.hidden:Hide()
		end
		if not state.textured then
			state.hidden:SetStatusBarTexture(WHITE)
			state.textured = true
		end
		Tint(state.hidden, "player")
	end)
	state.works, state.why = ok, not ok and tostring(err) or nil
	return ok
end

local function Switches()
	return (ns.Enabled("unitframes") and (Get("unitframes.healthByLeft") == true or Get("unitframes.lowHealth") == true))
		or (Get("resource.healthByLeft") == true and ns.Enabled("resource"))
		or (ns.Enabled("nameplates") and (Get("nameplates.healthByLeft") == true or Get("nameplates.lowHealth") == true))
end

local function FrameOn(rec)
	return rec.kind ~= "raid" and Get("unitframes.healthByLeft") == true and Get("unitframes.flat") == true and ns.Enabled("unitframes")
		and not ns.PartStopped("unitframes", PART) and Probe(false)
end

function ns.HealthLeftFrameOn(rec)
	return FrameOn(rec)
end

function ns.HealthLeftTint(bar, unit)
	if ns.PartStopped("unitframes", PART) or not Probe(false) then
		return false
	end
	return pcall(Tint, bar, unit) == true
end

local driver, clock = nil, 0
local Tick

local function Drive()
	if driver == nil then
		driver = CreateFrame("Frame")
		ns.Own[driver] = true
		driver:SetScript("OnUpdate", Tick)
	end
	driver:Show()
end

local function Sync()
	if driver ~= nil then
		if Switches() or resource.painted then
			driver:Show()
		else
			driver:Hide()
		end
	end
end

ns.HealthCurve = { PART = PART, LOW = LOW, WHITE = WHITE, TELL_LOW = TELL_LOW, weak = weak, resource = resource, Get = Get, Step = Step, Tint = Tint,
	Probe = Probe, Switches = Switches, FrameOn = FrameOn, Drive = Drive, Sync = Sync, steps = {} }

function Tick(_, elapsed)
	clock = clock + elapsed
	if clock < EVERY then
		return
	end
	clock = 0
	local steps = ns.HealthCurve.steps
	for index = 1, 4 do
		local step = steps[index]
		if step then
			step()
		end
	end
	Sync()
end

function ns.HealthLeftSync()
	if Get("resource.healthByLeft") == true and ns.Enabled("resource") then
		Probe(true)
		Drive()
	end
	Sync()
end

local function StatusLine()
	if not Switches() then
		return nil
	end
	if Probe(false) then
		return "Health curve: works"
	end
	return "Health curve: refused. Colouring by health left and Low health border, on unit frames and nameplates, do nothing. " .. tostring(state.why)
end

local base = ns.StatusLines
function ns.StatusLines()
	local lines = base()
	local line = StatusLine()
	if line ~= nil then
		lines[#lines + 1] = line
	end
	return lines
end
