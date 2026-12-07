local _, ns = ...

local F = { held = {}, found = {} }
ns.FrameHold = F

local SNIPPET_HOLD = [[
	local f = self:GetFrameRef("f")
	if f then f:SetParent(self) end
]]
local SNIPPET_SHOWN = [[
	local f = self:GetFrameRef("f")
	if not f then return end
	if self:GetAttribute("show") then f:Show(true) else f:Hide(true) end
]]
local SNIPPET_BACK = [[
	local f, p = self:GetFrameRef("f"), self:GetFrameRef("p")
	if not (f and p) then return end
	local shown = self:GetAttribute("show")
	if shown then f:Hide(true) end
	f:SetParent(p)
	local strata, level = self:GetAttribute("strata"), self:GetAttribute("level")
	if strata and f:GetFrameStrata() ~= strata then f:SetFrameStrata(strata) end
	if level and f:GetFrameLevel() ~= level then f:SetFrameLevel(level) end
	if shown then f:Show(true) end
]]
local SNIPPET_FILL = [[
	self:ClearAllPoints()
	self:SetAllPoints("$parent")
]]
F.SNIPPET_HOLD = SNIPPET_HOLD

local function Methods()
	if F.methods == nil then
		local ok, meta = pcall(GetFrameMetatable)
		F.methods = ok and type(meta) == "table" and type(meta.__index) == "table" and meta.__index or false
	end
	return F.methods or nil
end

local function Read(method, frame)
	local methods = Methods()
	if not (methods and type(methods[method]) == "function") then
		return nil
	end
	local ok, value = pcall(methods[method], frame)
	if not ok or ns.IsSecret(value) then
		return nil
	end
	return value
end

local function Call(method, frame, ...)
	local methods = Methods()
	return methods ~= nil and type(methods[method]) == "function" and (pcall(methods[method], frame, ...))
end

local function Holder()
	if F.holder ~= nil then
		return F.holder or nil
	end
	if InCombatLockdown() then
		return nil
	end
	local ok, frame = pcall(CreateFrame, "Frame", nil, UIParent, "SecureHandlerBaseTemplate")
	if ok and type(frame) == "table" and not ns.IsSecret(frame) then
		ns.Own[frame] = true
		frame:Hide()
		frame:SetAllPoints(UIParent)
		F.holder = frame
	else
		F.holder = false
	end
	return F.holder or nil
end

local function Protected(frame)
	return Read("IsProtected", frame) == true
end

local function Explicit(frame)
	local methods = Methods()
	if type(frame) ~= "table" or not (methods and type(methods.IsProtected) == "function") then
		return false
	end
	local ok, _, explicit = pcall(methods.IsProtected, frame)
	return ok and not ns.IsSecret(explicit) and explicit == true
end

local function Returner()
	if F.returner ~= nil then
		return F.returner or nil
	end
	if InCombatLockdown() then
		return nil
	end
	local ok, frame = pcall(CreateFrame, "Frame", nil, UIParent, "SecureHandlerBaseTemplate")
	if ok and type(frame) == "table" and not ns.IsSecret(frame) and pcall(frame.Execute, frame, SNIPPET_FILL) then
		ns.Own[frame] = true
		F.returner = frame
	else
		F.returner = false
	end
	return F.returner or nil
end

local function Snippet(frame, body, show, back)
	local holder = not InCombatLockdown() and not F.inside and Holder()
	if not holder then
		return false
	end
	F.inside = true
	local ok = pcall(function()
		holder:SetFrameRef("f", frame)
		holder:SetAttribute("show", show == true or nil)
		if back then
			holder:SetFrameRef("p", back.parent)
			holder:SetAttribute("strata", back.strata)
			holder:SetAttribute("level", back.level)
		end
		holder:Execute(body)
	end)
	F.inside = false
	return ok
end

local function Resolve(name)
	local frame = F.found[name]
	if frame then
		return frame
	end
	local first, rest = name:match("^([^.]+)%.?(.*)$")
	local at = _G[first]
	for key in rest:gmatch("[^.]+") do
		if type(at) ~= "table" or ns.IsSecret(at) or ns.Forbidden(at) then
			return nil
		end
		local ok, child = pcall(function()
			return at[key]
		end)
		at = ok and child or nil
	end
	if type(at) == "table" and not ns.IsSecret(at) and not ns.Forbidden(at) and at ~= UIParent then
		F.found[name] = at
		return at
	end
	return nil
end

local function Hold(held, wait, frame, key, lent)
	local holder = Holder()
	local parent = Read("GetParent", frame)
	if holder and parent == holder then
		if held[frame] then
			held[frame].stuck = nil
		end
		return
	elseif InCombatLockdown() then
		wait()
		return
	elseif not (holder and parent) then
		return
	end
	local record = { parent = parent, strata = Read("GetFrameStrata", frame), level = Read("GetFrameLevel", frame), key = key, lent = lent == true }
	if type(ns.FadeLetGo) == "function" then
		pcall(ns.FadeLetGo, frame)
	end
	if Snippet(frame, SNIPPET_HOLD) and Read("GetParent", frame) == holder then
		held[frame] = record
	end
end

local function PutBack(frame, record, shown)
	if shown then
		Snippet(frame, SNIPPET_SHOWN, false)
	end
	if not (Call("SetParent", frame, record.parent) and Read("GetParent", frame) == record.parent) then
		return false
	end
	if record.strata and Read("GetFrameStrata", frame) ~= record.strata then
		Call("SetFrameStrata", frame, record.strata)
	end
	if ns.Finite(record.level) and Read("GetFrameLevel", frame) ~= record.level then
		Call("SetFrameLevel", frame, record.level)
	end
	if shown then
		Snippet(frame, SNIPPET_SHOWN, true)
	end
	return true
end

local function Release(held, wait, frame)
	local record = held[frame]
	if not record or record.stuck then
		return
	elseif InCombatLockdown() then
		wait()
		return
	end
	local holder = Holder()
	if not (holder and Read("GetParent", frame) == holder) then
		held[frame] = nil
		return
	end
	local shown = Read("IsShown", frame) == true
	local done
	if Protected(frame) then
		local parent = Explicit(record.parent) and record.parent or Returner()
		local back = { parent = parent, strata = record.strata, level = ns.Finite(record.level) and record.level or nil }
		done = parent ~= nil and Snippet(frame, SNIPPET_BACK, shown, back) and Read("GetParent", frame) == parent
	else
		done = PutBack(frame, record, shown)
	end
	if done then
		held[frame] = nil
	else
		record.stuck = true
		print(("Flat UI: %s could not be shown again. It comes back after a reload (/reload)."):format((ns.HideFrames and ns.HideFrames.Label or tostring)(record.key)))
	end
end

local function Later()
end

function F.Lend(name, label, on)
	if type(name) ~= "string" then
		return false
	end
	local want = on == true and (type(label) == "string" and label or name) or nil
	local frame = Resolve(name)
	if frame and want then
		Hold(F.held, Later, frame, want, true)
	elseif frame and not pcall(Release, F.held, Later, frame) then
		F.held[frame] = nil
	end
	local record = frame and F.held[frame]
	return want ~= nil and record ~= nil and record.lent and Read("GetParent", frame) == F.holder
end

F.Read, F.Holder, F.Snippet, F.Resolve, F.Hold, F.Release = Read, Holder, Snippet, Resolve, Hold, Release
