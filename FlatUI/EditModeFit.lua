local _, ns = ...

local GAP = 4

local state = { show = false, layout = false, queued = false, again = false, fits = 0 }

local function Manager()
	local manager = _G.EditModeManagerFrame
	if type(manager) ~= "table" or ns.IsSecret(manager) or ns.Forbidden(manager) then
		return nil
	end
	return manager
end

local function Part(frame, key)
	local ok, part = pcall(function()
		return frame[key]
	end)
	if ok and not ns.IsSecret(part) and type(part) == "table" and not ns.Forbidden(part) then
		return part
	end
	return nil
end

local function Read(frame, method)
	local ok, value = pcall(function()
		return frame[method](frame)
	end)
	if ok and ns.Finite(value) then
		return value
	end
	return nil
end

local function Shown(frame)
	local ok, shown = pcall(function()
		return frame:IsShown()
	end)
	return ok and not ns.IsSecret(shown) and shown == true
end

local function Span(frame)
	local ok, _, bottom, _, height = pcall(function()
		return frame:GetRect()
	end)
	local scale = Read(frame, "GetEffectiveScale")
	if ok and ns.Finite(bottom) and ns.Finite(height) and scale and scale > 0 then
		return bottom * scale, (bottom + height) * scale
	end
	return nil
end

local function Over(manager)
	local settings, button = Part(manager, "AccountSettings"), Part(manager, "SaveChangesButton")
	if not settings or not button or not Shown(settings) or not Shown(button) then
		return nil
	end
	local bottom = Span(settings)
	local _, top = Span(button)
	if not bottom or not top then
		return nil
	end
	return top - bottom
end

local Soon

local function Fit()
	state.queued = false
	local again = state.again
	state.again = false
	local manager = Manager()
	if not manager or InCombatLockdown() or not Shown(manager) then
		return
	end
	local over, scale, height = Over(manager), Read(manager, "GetEffectiveScale"), Read(manager, "GetHeight")
	if not over or not scale or scale <= 0 or not height or over <= GAP * scale then
		return
	end
	if not pcall(manager.SetHeight, manager, height + over / scale) then
		return
	end
	if not again then
		state.fits = state.fits + 1
		state.again = true
		Soon()
	end
end

function Soon()
	if state.queued then
		return
	end
	state.queued = true
	if type(C_Timer) ~= "table" or type(C_Timer.After) ~= "function" or not pcall(C_Timer.After, 0, Fit) then
		state.queued = false
	end
end

local function Wake()
	state.again = false
	Soon()
end

local function Hook()
	local manager = Manager()
	if not manager then
		return
	end
	if not state.show then
		state.show = ns.Follow(manager, "Show", Wake) == true
	end
	local settings = Part(manager, "AccountSettings")
	if settings and not state.layout then
		state.layout = ns.Follow(settings, "Layout", Wake) == true
	end
end

function ns.EditModeFitStatus()
	if state.fits == 0 then
		return nil
	end
	return ("Edit Mode window: made tall enough for its options %d %s"):format(state.fits, state.fits == 1 and "time" or "times")
end

Hook()

local events = CreateFrame("Frame")
pcall(events.RegisterEvent, events, "PLAYER_LOGIN")
events:SetScript("OnEvent", Hook)
