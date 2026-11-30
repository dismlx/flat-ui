local _, ns = ...

local ADDON = "MoveAnything"
local EVERY = 2
local KINDS = { pos = "move", forcedLock = "move", scale = "size", width = "size", height = "size", hidden = "hide", alpha = "fade" }
local MODIFIED = { "pos", "hidden", "scale", "width", "height", "alpha", "frameStrata", "unregisterAllEvents", "groups", "forcedLock", "disableLayerArtwork",
	"disableLayerBackground", "disableLayerBorder", "disableLayerHighlight", "disableLayerOverlay" }
local NAMES = {
	MainMenuBar = "MainActionBar", MainMenuBarArtFrame = "MainActionBar", BasicActionButtonsMover = "MainActionBar", BasicActionButtonsVerticalMover = "MainActionBar",
	MultiBarBottomLeftMover = "MultiBarBottomLeft", MultiBarBottomRightMover = "MultiBarBottomRight",
	MultiBarRightMover = "MultiBarRight", MultiBarRightHorizontalMover = "MultiBarRight", MultiBarLeftMover = "MultiBarLeft", MultiBarLeftHorizontalMover = "MultiBarLeft",
	StanceButtonsMover = "StanceBar", StanceButtonsVerticalMover = "StanceBar", StanceBarFrame = "StanceBar", ShapeshiftBarFrame = "StanceBar",
	PetActionButtonsMover = "PetActionBar", PetActionButtonsVerticalMover = "PetActionBar", PetActionBarFrame = "PetActionBar",
	MainMenuExpBar = "MainStatusTrackingBarContainer", ReputationWatchBar = "SecondaryStatusTrackingBarContainer",
	MicroButtonsMover = "MicroMenuContainer", MicroButtonsSplitMover = "MicroMenuContainer", MicroButtonsVerticalMover = "MicroMenuContainer", MicroMenu = "MicroMenuContainer",
	BagButtonsMover = "BagsBar", BagButtonsVerticalMover = "BagsBar", MainMenuBarBackpackButton = "BagsBar", KeyRingButton = "BagsBar",
	TargetBuffsMover = "TargetFrame", TargetDebuffsMover = "TargetFrame", TargetFrameToT = "TargetFrame",
	FocusBuffsMover = "FocusFrame", FocusDebuffsMover = "FocusFrame", PetDebuffsMover = "PetFrame",
	CompactRaidFrameManager = "CompactRaidFrameContainer", RaidUnitFramesMover = "CompactRaidFrameContainer",
	Minimap = "MinimapCluster", MinimapZoneTextButton = "MinimapCluster.ZoneTextButton", MiniMapTracking = "MinimapCluster.Tracking",
	MiniMapMailFrame = "MinimapCluster.IndicatorFrame", MinimapZoomIn = "Minimap.ZoomIn", MinimapZoomOut = "Minimap.ZoomOut",
	PlayerBuffsMover = "BuffFrame", PlayerBuffsMover2 = "BuffFrame", ConsolidatedBuffFrame = "BuffFrame",
	PlayerDebuffsMover = "DebuffFrame", PlayerDebuffsMover2 = "DebuffFrame", CastingBarFrame = "PlayerCastingBarFrame",
	ObjectiveTrackerFrameMover = "ObjectiveTrackerFrame", ObjectiveTrackerFrameScaleMover = "ObjectiveTrackerFrame", WatchFrame = "ObjectiveTrackerFrame",
	QuestWatchFrame = "ObjectiveTrackerFrame", ExtraActionButton1 = "ExtraAbilityContainer",
}
local PATTERNS = {
	{ "^ActionButton%d+$", "MainActionBar" }, { "^MultiBarBottomLeftButton%d+$", "MultiBarBottomLeft" }, { "^MultiBarBottomRightButton%d+$", "MultiBarBottomRight" },
	{ "^MultiBarRightButton%d+$", "MultiBarRight" }, { "^MultiBarLeftButton%d+$", "MultiBarLeft" }, { "^PetActionButton%d+$", "PetActionBar" },
	{ "^StanceButton%d+$", "StanceBar" }, { "^ShapeshiftButton%d+$", "StanceBar" }, { "^BuffButton%d+$", "BuffFrame" }, { "^DebuffButton%d+$", "DebuffFrame" },
	{ "^PartyMemberFrame%d$", "PartyFrame" }, { "^PartyMember%dDebuffsMover$", "PartyFrame" }, { "^Boss%dTargetFrame$", "BossTargetFrameContainer" },
	{ "^BagFrame(%d+)$", "ContainerFrame%1" }, { "^CharacterBag%dSlot$", "BagsBar" }, { "^%a+MicroButton$", "MicroMenuContainer" },
	{ "^MirrorTimer%d$", "MirrorTimerContainer" },
}

local cache = { at = nil, owned = {}, sig = "", told = false, later = false, odd = 0 }

local function Plain(value, kind)
	return not ns.IsSecret(value) and type(value) == kind
end

local function Field(t, key)
	if not Plain(t, "table") then
		return nil
	end
	local ok, value = pcall(rawget, t, key)
	if ok and not ns.IsSecret(value) then
		return value
	end
	return nil
end

local function Loaded()
	local api, ok, loaded = _G.C_AddOns, false, nil
	if Plain(api, "table") and type(api.IsAddOnLoaded) == "function" then
		ok, loaded = pcall(api.IsAddOnLoaded, ADDON)
	elseif type(_G.IsAddOnLoaded) == "function" then
		ok, loaded = pcall(_G.IsAddOnLoaded, ADDON)
	end
	if ok and not ns.IsSecret(loaded) and loaded == true then
		return true
	end
	return Plain(rawget(_G, "MADB"), "table") and Plain(rawget(_G, "MovAny"), "table")
end

local function Active()
	return ns.Get("movers.leaveOthers") == true and Loaded()
end

local function CharacterKey()
	if type(UnitName) ~= "function" or type(GetRealmName) ~= "function" then
		return nil
	end
	local okName, name = pcall(UnitName, "player")
	local okRealm, realm = pcall(GetRealmName)
	if okName and okRealm and Plain(name, "string") and Plain(realm, "string") and name ~= "" and realm ~= "" then
		return realm .. " " .. name
	end
	return nil
end

local function Frames(db)
	local profiles = Field(db, "profiles")
	if not Plain(profiles, "table") then
		return nil
	end
	local key, picked = CharacterKey(), nil
	local mine = key and Field(Field(db, "characters"), key)
	if Plain(mine, "table") then
		picked = Field(mine, "profile")
	end
	local name = Plain(picked, "string") and Plain(Field(profiles, picked), "table") and picked or "default"
	local frames = Field(Field(profiles, name), "frames")
	return Plain(frames, "table") and frames or nil
end

local function FlatName(name)
	local mapped = NAMES[name]
	if mapped then
		return mapped
	end
	for _, rule in ipairs(PATTERNS) do
		if name:find(rule[1]) then
			return (name:gsub(rule[1], rule[2]))
		end
	end
	return name
end

local function Kinds(entry)
	if Field(entry, "disabled") == true then
		return nil
	end
	local any, kinds = false, {}
	for _, field in ipairs(MODIFIED) do
		local value = Field(entry, field)
		if value ~= nil and value ~= false then
			any = true
			if KINDS[field] then
				kinds[KINDS[field]] = true
			end
		end
	end
	return any and kinds or nil
end

local function Read()
	local owned, odd = {}, 0
	local frames = Frames(rawget(_G, "MADB"))
	if not frames then
		return owned, odd
	end
	for name, entry in pairs(frames) do
		local kinds = Plain(name, "string") and Plain(entry, "table") and Kinds(entry) or nil
		if kinds then
			local flat = FlatName(name)
			local merged = owned[flat] or {}
			for kind in pairs(kinds) do
				merged[kind] = true
			end
			owned[flat] = merged
		elseif not (Plain(name, "string") and Plain(entry, "table")) then
			odd = odd + 1
		end
	end
	return owned, odd
end

local function Signature(owned)
	local names = {}
	for name, kinds in pairs(owned) do
		local list = {}
		for kind in pairs(kinds) do
			list[#list + 1] = kind
		end
		table.sort(list)
		names[#names + 1] = name .. "=" .. table.concat(list, "+")
	end
	table.sort(names)
	return table.concat(names, ",")
end

local function Refresh()
	cache.later = false
	for _, key in ipairs({ "movers", "hide", "fade" }) do
		pcall(ns.RefreshModule, key)
	end
	if type(ns.PetFrameSize) == "function" then
		pcall(ns.PetFrameSize)
	end
end

local function Later()
	if cache.later then
		return
	end
	cache.later = true
	if type(C_Timer) == "table" and type(C_Timer.After) == "function" and pcall(C_Timer.After, 0, Refresh) then
		return
	end
	Refresh()
end

local function Now()
	local ok, now = pcall(GetTime)
	return ok and ns.Finite(now) and now or 0
end

local function Owned()
	if ns.Get("movers.leaveOthers") ~= true then
		return nil
	end
	local now = Now()
	if cache.at ~= nil and now >= cache.at and now - cache.at < EVERY then
		return cache.loaded and cache.owned or nil
	end
	local first = cache.at == nil
	cache.at = now
	cache.loaded = Loaded()
	if not cache.loaded then
		return nil
	end
	local ok, owned, odd = pcall(Read)
	if not ok then
		owned, odd = {}, 1
	end
	cache.odd = odd or 0
	local sig = Signature(owned)
	if sig ~= cache.sig then
		cache.owned, cache.sig = owned, sig
		if not first then
			Later()
		end
	end
	return cache.owned
end

function ns.OthersOwn(name, kind)
	if not Plain(name, "string") then
		return false
	end
	local owned = Owned()
	if not owned then
		return false
	end
	local kinds = owned[name] or owned[name:match("^([^.]+)%.") or ""]
	return kinds ~= nil and (kind == nil or kinds[kind] == true)
end

local function Label(name)
	local label = type(ns.MoverLabel) == "function" and ns.MoverLabel(name) or nil
	local hide = ns.HideFrames
	if not label and type(hide) == "table" then
		local key = hide.Key(name)
		label = key and hide.Label(key) or nil
	end
	return label
end

function ns.OthersList()
	local list, seen = {}, {}
	for name in pairs(Owned() or {}) do
		local label = Label(name)
		if label and not seen[label] then
			seen[label] = true
			list[#list + 1] = label
		end
	end
	table.sort(list)
	return list
end

local function Counted(list)
	return ("%d %s"):format(#list, #list == 1 and "frame" or "frames")
end

function ns.OthersTell()
	if cache.told or not Active() then
		return
	end
	cache.told = true
	local list = ns.OthersList()
	if #list == 0 then
		return
	end
	print(("Flat UI: %s %s placed by another addon, so Flat UI leaves %s to it: %s. /flatui status lists them."):format(Counted(list), #list == 1 and "is" or "are",
		#list == 1 and "it" or "them", table.concat(list, ", ")))
end

function ns.OthersStatus()
	if not Loaded() then
		return nil
	end
	if not Active() then
		return "Another frame mover is loaded. Flat UI places the frames it places too, as the Movers page asks."
	end
	local list = ns.OthersList()
	local odd = cache.odd > 0 and (" %d of its entries could not be read and are skipped."):format(cache.odd) or ""
	if #list == 0 then
		return "Left to another addon: none of the frames Flat UI places." .. odd
	end
	return ("Left to another addon: %s: %s.%s"):format(Counted(list), table.concat(list, ", "), odd)
end

function ns.OthersChanged()
	cache.at = nil
	cache.owned, cache.sig = {}, ""
	Owned()
	Later()
end
