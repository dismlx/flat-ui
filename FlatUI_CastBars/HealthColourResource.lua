local _, ns = ...

local H = ns.HealthCurve
local PART, resource = H.PART, H.resource
local Get, Tint, Probe = H.Get, H.Tint, H.Probe

local function ResourceBar()
	local display = PersonalResourceDisplayFrame
	if display == nil or ns.IsSecret(display) or ns.Forbidden(display) then
		return nil
	end
	local container = display.HealthBarsContainer
	local bar = container ~= nil and not ns.Forbidden(container) and container.healthBar or nil
	if bar ~= nil and not ns.Forbidden(bar) then
		return bar
	end
	return nil
end

function ns.ResourceHealthLeft()
	return Get("resource.healthByLeft") == true and Get("resource.flat") == true and ns.Enabled("resource") and not ns.PartStopped("resource", PART)
		and Probe(false)
end

local function PaintResource(_)
	local bar = ResourceBar()
	if bar == nil then
		return
	end
	if ns.ResourceHealthLeft() then
		if not resource.painted then
			local r, g, b, a = bar:GetStatusBarColor()
			resource.game = { r, g, b, a }
		end
		resource.painted = true
		Tint(bar, "player")
	elseif resource.painted then
		resource.painted = nil
		local game = resource.game
		if game ~= nil then
			bar:SetStatusBarColor(game[1], game[2], game[3], game[4])
		end
	end
end

local function StepResource()
	if resource.painted or ns.ResourceHealthLeft() then
		if not ns.EachPart("resource", PART, PaintResource, {}) and ns.PartStopped("resource", PART) then
			pcall(PaintResource)
		end
	end
end

H.steps[4] = StepResource
