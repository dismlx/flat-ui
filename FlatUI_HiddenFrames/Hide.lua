local _, ns = ...

local KEY = "hide"
local PART = "hidden frames"
local EVERY = 0.25
local WAITS = "Flat UI: hidden frames change when the fight ends."

local ENTRIES = {
	{ key = "main", bar = true, frames = { "MainActionBar" } },
	{ key = "bar2", bar = true, frames = { "MultiBarBottomLeft" } },
	{ key = "bar3", bar = true, frames = { "MultiBarBottomRight" } },
	{ key = "bar4", bar = true, frames = { "MultiBarRight" } },
	{ key = "bar5", bar = true, frames = { "MultiBarLeft" } },
	{ key = "bar6", bar = true, frames = { "MultiBar5" } },
	{ key = "bar7", bar = true, frames = { "MultiBar6" } },
	{ key = "bar8", bar = true, frames = { "MultiBar7" } },
	{ key = "stance", bar = true, frames = { "StanceBar" } },
	{ key = "pet", bar = true, frames = { "PetActionBar" } },
	{ key = "possess", bar = true, frames = { "PossessActionBar" } },
	{ key = "totem", bar = true, frames = { "MultiCastActionBarFrame" } },
	{ key = "vehicleLeave", bar = true, frames = { "MainMenuBarVehicleLeaveButton" } },
	{ key = "micro", frames = { "MicroMenu" }, box = "MicroMenuContainer" },
	{ key = "bagBar", frames = { "BagsBar" } },
	{ key = "xpBar", bar = true, frames = { "MainStatusTrackingBarContainer" } },
	{ key = "statusBar", bar = true, frames = { "SecondaryStatusTrackingBarContainer" } },
	{ key = "playerFrame", frames = { "PlayerFrame" } },
	{ key = "targetFrame", frames = { "TargetFrame" } },
	{ key = "focusFrame", frames = { "FocusFrame" } },
	{ key = "petFrame", frames = { "PetFrame" } },
	{ key = "partyFrames", frames = { "PartyFrame" } },
	{ key = "raidFrames", frames = { "CompactRaidFrameContainer" } },
	{ key = "bossFrames", frames = { "BossTargetFrameContainer" } },
	{ key = "minimap", frames = { "MinimapCluster" } },
	{ key = "mapZone", frames = { "MinimapCluster.ZoneTextButton" } },
	{ key = "mapTracking", frames = { "MinimapCluster.Tracking" } },
	{ key = "mapMail", frames = { "MinimapCluster.IndicatorFrame" } },
	{ key = "mapCalendar", frames = { "GameTimeFrame" } },
	{ key = "mapClock", frames = { "TimeManagerClockButton" } },
	{ key = "mapAddons", frames = { "AddonCompartmentFrame" } },
	{ key = "mapZoom", frames = { "Minimap.ZoomIn", "Minimap.ZoomOut" } },
	{ key = "buffs", frames = { "BuffFrame" } },
	{ key = "debuffs", frames = { "DebuffFrame" } },
	{ key = "externals", frames = { "ExternalDefensivesFrame" } },
	{ key = "castBar", frames = { "PlayerCastingBarFrame" } },
	{ key = "resource", frames = { "PersonalResourceDisplayFrame" } },
	{ key = "swingMain", frames = { "SwingTimerMainHandFrame" } },
	{ key = "swingOff", frames = { "SwingTimerOffHandFrame" } },
	{ key = "swingRanged", frames = { "SwingTimerRangedFrame" } },
	{ key = "mirrorTimers", frames = { "MirrorTimerContainer" } },
	{ key = "encounterBar", frames = { "EncounterBar" } },
	{ key = "durability", frames = { "DurabilityFrame" } },
	{ key = "archaeology", frames = { "ArcheologyDigsiteProgressBar" } },
	{ key = "alerts", toasts = true, frames = { "AlertFrame" } },
	{ key = "errors", frames = { "UIErrorsFrame" } },
	{ key = "zoneText", frames = { "ZoneTextFrame", "SubZoneTextFrame" } },
	{ key = "raidWarning", frames = { "RaidWarningFrame" } },
	{ key = "lossOfControl", frames = { "LossOfControlFrame" } },
	{ key = "talkingHead", frames = { "TalkingHeadFrame" } },
	{ key = "topWidgets", frames = { "UIWidgetTopCenterContainerFrame" } },
	{ key = "tracker", frames = { "ObjectiveTrackerFrame" } },
	{ key = "damageMeter", frames = { "DamageMeter" } },
	{ key = "queue", frames = { "QueueStatusButton" } },
	{ key = "extraAbilities", frames = { "ExtraAbilityContainer" } },
	{ key = "vehicleSeats", frames = { "VehicleSeatIndicator" } },
	{ key = "essential", frames = { "EssentialCooldownViewer" } },
	{ key = "utility", frames = { "UtilityCooldownViewer" } },
	{ key = "trackedBuffs", frames = { "BuffIconCooldownViewer" } },
	{ key = "trackedBars", frames = { "BuffBarCooldownViewer" } },
}

local BY_NAME = {}
for _, entry in ipairs(ENTRIES) do
	if entry.box and BY_NAME[entry.box] == nil then
		BY_NAME[entry.box] = entry
	end
	for _, name in ipairs(entry.frames) do
		if not name:find(".", 1, true) and BY_NAME[name] == nil then
			BY_NAME[name] = entry
		end
	end
end
local BY_KEY = {}
for _, entry in ipairs(ENTRIES) do
	BY_KEY[entry.key] = entry
end

local state = { held = {}, lent = {}, told = false, waiting = false, clock = 0, toasts = setmetatable({}, { __mode = "k" }) }
local Read, Holder, Snippet, Resolve, SNIPPET_HOLD = ns.FrameHold.Read, ns.FrameHold.Holder,
	ns.FrameHold.Snippet, ns.FrameHold.Resolve, ns.FrameHold.SNIPPET_HOLD

local function Opt(key)
	return ns.Get(KEY .. "." .. key)
end

local function Wait()
	state.waiting = true
	if not state.told then
		state.told = true
		print(WAITS)
	end
end

local function Hold(frame, key, lent)
	ns.FrameHold.Hold(state.held, Wait, frame, key, lent)
end

local function Release(frame)
	ns.FrameHold.Release(state.held, Wait, frame)
end

local function HoldToasts()
	if not state.toastsOn or ns.FrameHold.inside or InCombatLockdown() or not Holder() then
		return
	end
	for _ = 1, 8 do
		local due = {}
		for toast in pairs(state.toasts) do
			if Read("IsShown", toast) == true and Read("GetParent", toast) ~= ns.FrameHold.holder then
				due[#due + 1] = toast
			end
		end
		if #due == 0 then
			return
		end
		for _, toast in ipairs(due) do
			Snippet(toast, SNIPPET_HOLD)
		end
	end
end

local function AfterAlert(_, toast)
	if type(toast) == "table" and not ns.IsSecret(toast) and not ns.Forbidden(toast) then
		state.toasts[toast] = true
		HoldToasts()
	end
end

local function Wanted(entry)
	return ns.Enabled(KEY) and not ns.PartStopped(KEY, PART) and Opt(entry.key) == true and not (entry.bar and ns.HandsOff())
end

local function Others(entry, name)
	local own = ns.OthersOwn
	return type(own) == "function" and (own(name) == true or (entry.box ~= nil and own(entry.box) == true))
end

local function LaidOut(entry)
	local box = entry.box and Resolve(entry.box)
	if not entry.box then
		return true
	elseif not box then
		return false
	end
	local width, height = Read("GetWidth", box), Read("GetHeight", box)
	return ns.Finite(width) and ns.Finite(height) and width > 1 and height > 1
end

local function Apply()
	local any = false
	local wanted = {}
	for _, entry in ipairs(ENTRIES) do
		local on = Wanted(entry)
		any = any or on
		for _, name in ipairs(entry.frames) do
			local frame = Resolve(name)
			if frame and on and not Others(entry, name) and (state.held[frame] or LaidOut(entry)) then
				wanted[frame] = true
				ns.EachPart(KEY, PART, Hold, frame, entry.key)
			end
		end
	end
	for name, label in pairs(state.lent) do
		local frame = Resolve(name)
		if frame then
			wanted[frame] = true
			ns.EachPart(KEY, PART, Hold, frame, label, true)
		end
	end
	state.toastsOn = Wanted(BY_KEY.alerts)
	if state.toastsOn then
		if not state.followed and type(AlertFrame) == "table" then
			state.followed = ns.Follow(AlertFrame, "AddAlertFrame", AfterAlert) == true
		end
		HoldToasts()
	end
	for frame in pairs(state.held) do
		if not wanted[frame] and not pcall(Release, frame) then
			state.held[frame] = nil
		end
	end
	return any or next(state.held) ~= nil
end

local driver = CreateFrame("Frame")
ns.Own[driver] = true
driver:Hide()

local function Run()
	state.waiting = false
	local busy = Apply()
	driver:SetShown(busy or state.waiting)
end

local function Step()
	if ns.IsStopped(KEY) then
		pcall(Run)
	else
		ns.Try(KEY, Run)
	end
end

driver:SetScript("OnUpdate", function(_, elapsed)
	state.clock = state.clock + elapsed
	if state.clock < EVERY then
		return
	end
	state.clock = 0
	if not InCombatLockdown() then
		Step()
	end
end)
driver:RegisterEvent("PLAYER_REGEN_ENABLED")
driver:RegisterEvent("PLAYER_REGEN_DISABLED")
driver:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_REGEN_DISABLED" then
		state.told = false
	elseif state.waiting or next(state.held) ~= nil then
		Step()
	end
end)

local function Refresh()
	Run()
end

local function Status()
	local count = 0
	for _, record in pairs(state.held) do
		count = count + (record.lent and 0 or 1)
	end
	local lines = {}
	if count > 0 or ns.Enabled(KEY) then
		lines[1] = ("Hidden frames: %d %s hidden"):format(count, count == 1 and "frame" or "frames")
	end
	if state.waiting then
		lines[#lines + 1] = "Hidden frames: a change waits for the end of the fight"
	end
	local stuck = 0
	for _, record in pairs(state.held) do
		stuck = stuck + ((record.stuck and not record.lent) and 1 or 0)
	end
	if stuck > 0 then
		lines[#lines + 1] = ("Hidden frames: %d unticked %s come back after a reload"):format(stuck, stuck == 1 and "frame" or "frames")
	end
	local missing = {}
	for _, entry in ipairs(ENTRIES) do
		if Wanted(entry) then
			local any = false
			for _, name in ipairs(entry.frames) do
				any = any or Resolve(name) ~= nil
			end
			if not any then
				missing[#missing + 1] = ns.HideFrames.Label(entry.key)
			end
		end
	end
	if #missing > 0 then
		lines[#lines + 1] = "Hidden frames: no frame found for " .. table.concat(missing, ", ")
	end
	return lines
end

local H = {}
ns.HideFrames = H

function H.Label(key)
	if not state.labels then
		state.labels = {}
		for _, page in ipairs(ns.PAGES) do
			if page.key == KEY then
				for _, item in ipairs(page) do
					if item.key then
						state.labels[item.key] = item.label
					end
				end
			end
		end
	end
	return state.labels[key] or key
end

function H.Key(name)
	local entry = type(name) == "string" and BY_NAME[name] or nil
	return entry and entry.key or nil
end

function H.Left(key)
	local entry = BY_KEY[key]
	return entry ~= nil and entry.bar == true and ns.HandsOff()
end

function H.Hidden(key)
	return BY_KEY[key] ~= nil and ns.Enabled(KEY) and Opt(key) == true and not H.Left(key)
end

function H.Holds(frame)
	local holder = ns.FrameHold.holder
	if not holder or next(state.held) == nil or type(frame) ~= "table" then
		return false
	end
	local at = frame
	for _ = 1, 20 do
		if at == holder then
			return true
		elseif at == nil or at == UIParent then
			return false
		end
		at = Read("GetParent", at)
	end
	return false
end

function H.Set(key, on)
	if not BY_KEY[key] then
		return
	end
	if on and ns.Get(KEY .. ".enabled") ~= true then
		ns.Set(KEY .. ".enabled", true)
	end
	ns.Set(KEY .. "." .. key, on == true)
	if on and H.Left(key) then
		print("Flat UI: Leave the game's action bars alone is on (Flat UI page), so " .. H.Label(key) .. " stays shown.")
	end
end

function H.Ticked(key)
	return BY_KEY[key] ~= nil and ns.Enabled(KEY) and Opt(key) == true
end

function H.Toggle(key)
	H.Set(key, not H.Ticked(key))
end

function H.HeldBy(frame)
	local holder = ns.FrameHold.holder
	if not holder or next(state.held) == nil or type(frame) ~= "table" then
		return nil
	end
	local at = frame
	for _ = 1, 20 do
		if at == nil or at == UIParent or at == holder then
			return nil
		end
		local parent = Read("GetParent", at)
		if parent == holder then
			local record = state.held[at]
			return record and record.key or nil
		end
		at = parent
	end
	return nil
end

function H.Lend(name, label, on)
	if type(name) ~= "string" then
		return false
	end
	local want = on == true and (type(label) == "string" and label or name) or nil
	if state.lent[name] ~= want then
		state.lent[name] = want
		if InCombatLockdown() then
			state.waiting = true
			driver:Show()
		else
			Step()
		end
	end
	local frame = Resolve(name)
	local record = frame and state.held[frame]
	return want ~= nil and record ~= nil and record.lent and Read("GetParent", frame) == ns.FrameHold.holder
end

function H.List()
	local list = {}
	for _, entry in ipairs(ENTRIES) do
		if H.Hidden(entry.key) then
			local name = entry.box or entry.frames[1]
			list[#list + 1] = { key = entry.key, label = H.Label(entry.key), name = BY_NAME[name] == entry and name or nil }
		end
	end
	return list
end

ns.Register(KEY, {
	label = "Hidden frames",
	counted = false,
	Start = Refresh,
	Refresh = Refresh,
	Status = Status,
	slash = {
		hide = function(rest)
			local text = (type(rest) == "string" and rest or ""):match("^%s*(.-)%s*$"):lower():gsub("%s+", " ")
			if text == "" then
				if type(ns.OpenPanelPage) == "function" then
					ns.OpenPanelPage(KEY)
				end
				return
			elseif text == "list" then
				local names = {}
				for _, item in ipairs(H.List()) do
					names[#names + 1] = item.label
				end
				print(#names > 0 and ("Flat UI: hidden: %s."):format(table.concat(names, ", ")) or "Flat UI: no frame is hidden.")
				return
			end
			local found, near
			for _, entry in ipairs(ENTRIES) do
				local label = tostring(H.Label(entry.key)):lower()
				if entry.key:lower() == text or label == text then
					found = entry.key
					break
				elseif not near and label:find(text, 1, true) then
					near = entry.key
				end
			end
			found = found or near
			if not found then
				print(("Flat UI: the Hidden frames page has no \"%s\". Try minimap, tracker, buffs, debuffs, castBar or /flatui hide list."):format(text))
				return
			end
			H.Toggle(found)
			if not H.Ticked(found) then
				print(("Flat UI: %s shows again."):format(H.Label(found)))
			elseif not H.Left(found) then
				print(("Flat UI: %s is hidden. /flatui hide %s shows it again."):format(H.Label(found), text))
			end
		end,
	},
	help = { "/flatui hide - the Hidden frames page of the options", "/flatui hide <frame> - hide a frame or show it again",
		"/flatui hide list - name the frames you have hidden" },
})
