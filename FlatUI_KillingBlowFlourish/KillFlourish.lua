local _, ns = ...

local KEY, LABEL, MOVER = "killflourish", "Killing blow flourish", "FlatUIKillFlourish"
local A = ns.KillFlourishArt
local IsSecret = ns.IsSecret
local K = {
	SHARD = 6265, DRAIN = { [1120] = true, [8288] = true, [8289] = true, [11675] = true },
	BURN = { [17877] = true, [18867] = true, [18868] = true, [18869] = true, [18870] = true, [18871] = true },
	DRAIN_AFTER = 0.5, BURN_FOR = 5, WATCH = 2, OFF_WAIT = 0.10, FALLBACK_WAIT = 0.3, SAME_KILL = 1.0, RECENT = 8, RECENT_FOR = 10,
	KNOWN = 64, SKIP_TYPES = { [8] = true, [11] = true, [12] = true }, SOUND_EVERY = 2, PEEK = 2,
	P_MIN = 32, P_MAX = 96, P_FALLBACK = 56, P2_MIN = 16, P2_MAX = 48, P2_FALLBACK = 24, REACH = 1.0, SHRINK = 0.5, SMALL = 0.7,
	CAP_SHARE = 0.25, CAP_GAP = 4, GLOW_ROOM = 0.45, RISE = 0.9, RISE_MIN = 24, RISE_MAX = 60, CHAT_GAP = 4, BLOOM = 0.8,
	SAMPLE_CONFIRM = 0.2, SAMPLE_FOR = 2, BOX = 64, SPOT_Y = 200,
	TARGET_FACE = { "TargetFrameContainer", "Portrait" }, TARGET_BAR = { "TargetFrameContent", "TargetFrameContentMain", "HealthBarsContainer", "HealthBar" },
	PLAYER_FACE = { "PlayerFrameContainer", "PlayerPortrait" }, PLAYER_BAR = { "PlayerFrameContent", "PlayerFrameContentMain", "HealthBarsContainer", "HealthBar" },
	KITS = { spell = 1, chimes = 2, bell = 3, warhorn = 4, raid = 5, alarm = 6, whisper = 7 },
	CLASSES = { warrior = "WARRIOR", paladin = "PALADIN", hunter = "HUNTER", rogue = "ROGUE", priest = "PRIEST", shaman = "SHAMAN", mage = "MAGE", warlock = "WARLOCK",
		druid = "DRUID" },
}
local S = { target = {}, known = {}, order = {}, recent = {}, played = 0, lastSound = -math.huge, lastSecret = -math.huge, test = 0 }
local HELP = { "/flatui flourish [class] - plays the killing blow flourish once as a sample, out of combat; name a class to see its flourish" }
local USAGE = "Flat UI: /flatui flourish plays your flourish; add a class, such as mage, to see that one: warrior, paladin, hunter, rogue, priest, shaman, mage, warlock or druid."

local function Opt(name)
	return ns.Get(KEY .. "." .. name)
end

local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, answer, second = pcall(fn, ...)
	if ok and not IsSecret(answer) then
		return answer, second
	end
	return nil
end

local function Now()
	return Ask(GetTime) or 0
end

local function Text(value)
	return not IsSecret(value) and type(value) == "string" and value ~= "" and value or nil
end

local function Guid(unit)
	return Text(Ask(UnitGUID, unit))
end

local function Later(delay, fn)
	if type(C_Timer) ~= "table" or type(C_Timer.After) ~= "function" then
		return false
	end
	C_Timer.After(delay, function()
		ns.Try(KEY, fn)
	end)
	return true
end

local function Warlock()
	local ok, _, class = pcall(UnitClass, "player")
	return ok and not IsSecret(class) and class == "WARLOCK"
end

local function Own()
	local ok, _, class = pcall(UnitClass, "player")
	if ok and not IsSecret(class) and A.Has(class) then
		return class
	end
	return "WARLOCK"
end

local function Style()
	local token = K.CLASSES[Opt("style")]
	if A.Has(token) then
		return token
	end
	return Own()
end

local function InGroup()
	local grouped = Ask(IsInGroup)
	return grouped ~= false
end

local function Testing()
	local test = ns.TestMode
	return type(test) == "table" and type(test.IsOn) == "function" and test.IsOn() == true
end

local function Muted()
	return S.sampled == true or Testing()
end

local function Shards()
	local items = _G.C_Item
	local count = type(items) == "table" and Ask(items.GetItemCount, K.SHARD) or Ask(_G.GetItemCount, K.SHARD)
	return ns.Finite(count) and count or nil
end

local function Grey(unit)
	local mine, theirs = Ask(UnitLevel, "player"), Ask(UnitLevel, unit)
	local range = Ask(_G.GetQuestGreenRange)
	if ns.Finite(mine) and ns.Finite(theirs) and ns.Finite(range) and theirs > 0 then
		return mine - theirs > range
	end
	return Ask(_G.UnitIsTrivial, unit) == true
end

local function Info(unit)
	local _, kind = Ask(UnitCreatureType, unit)
	return {
		guid = Guid(unit), attackable = Ask(UnitCanAttack, "player", unit), denied = Ask(UnitIsTapDenied, unit), player = Ask(UnitIsPlayer, unit),
		type = ns.Finite(kind) and kind or nil, kind = ns.UnitKind(unit), grey = Grey(unit), dead = Ask(UnitIsDead, unit), at = Now(),
	}
end

local function Remember(info)
	local guid = info and info.guid
	if not guid then
		return
	end
	if not S.known[guid] then
		S.order[#S.order + 1] = guid
		if #S.order > K.KNOWN then
			S.known[table.remove(S.order, 1)] = nil
		end
	end
	S.known[guid] = info
end

local function Engaged()
	local mine, pet = Ask(UnitThreatSituation, "player", "target"), Ask(UnitThreatSituation, "pet", "target")
	return ns.Finite(mine) or ns.Finite(pet)
end

local function Region(root, path)
	local value = root
	for _, key in ipairs(path) do
		if ns.Forbidden(value) then
			return nil
		end
		local ok, child = pcall(function()
			return value[key]
		end)
		if not ok or IsSecret(child) or type(child) ~= "table" then
			return nil
		end
		value = child
	end
	return not ns.Forbidden(value) and value or nil
end

local function UiScale()
	local scale = Ask(UIParent.GetEffectiveScale, UIParent)
	return ns.Finite(scale) and scale > 0 and scale or nil
end

local function Rect(region)
	if not region or ns.Forbidden(region) then
		return nil
	end
	local ui = UiScale()
	local x, y = Ask(region.GetCenter, region)
	local w, h = Ask(region.GetWidth, region), Ask(region.GetHeight, region)
	local scale = Ask(region.GetEffectiveScale, region)
	if not ns.Finite(scale) then
		local parent = Ask(region.GetParent, region)
		scale = parent and not ns.Forbidden(parent) and Ask(parent.GetEffectiveScale, parent) or nil
	end
	if not (ui and ns.Finite(x) and ns.Finite(y) and ns.Finite(w) and ns.Finite(h) and ns.Finite(scale) and scale > 0) then
		return nil
	end
	local k = scale / ui
	x, y, w, h = x * k, y * k, w * k, h * k
	return { x = x, y = y, w = w, h = h, left = x - w / 2, right = x + w / 2, bottom = y - h / 2, top = y + h / 2 }
end

local function Shown(region)
	return region ~= nil and Ask(region.IsVisible, region) == true
end

local function Screen()
	local w, h = Ask(UIParent.GetWidth, UIParent), Ask(UIParent.GetHeight, UIParent)
	if ns.Finite(w) and ns.Finite(h) and w > 0 and h > 0 then
		return w, h
	end
	return nil
end

local function Clamp(value, low, high)
	return math.max(low, math.min(high, value))
end

local function Face(frameName, facePath, barPath)
	local frame = _G[frameName]
	if IsSecret(frame) or type(frame) ~= "table" or ns.Forbidden(frame) or not Shown(frame) then
		return nil
	end
	local width = Screen()
	local portrait = Region(frame, facePath)
	local face = Shown(portrait) and Rect(portrait) or nil
	local bar = Region(frame, barPath)
	local barRect = Shown(bar) and Rect(bar) or nil
	local size = Rect(portrait)
	if not face and barRect and width then
		local outer = barRect.x > width / 2
		local x = outer and barRect.right - barRect.h / 2 or barRect.left + barRect.h / 2
		face = { x = x, y = barRect.y, h = barRect.h }
	end
	face = face or Rect(frame)
	if not face then
		return nil
	end
	return { x = face.x, y = face.y }, barRect, size and size.h or nil
end

local function Chat()
	local chat = _G.ChatFrame1
	if IsSecret(chat) or type(chat) ~= "table" or not Shown(chat) then
		return nil
	end
	return Rect(chat)
end

local function Clear(spot, radius, chat)
	if spot and chat and spot.y - radius < chat.top and spot.x - radius < chat.right then
		spot.x = chat.right + K.CHAT_GAP + radius
	end
	return spot
end

local function Cast()
	local bar = _G.PlayerCastingBarFrame
	if IsSecret(bar) or type(bar) ~= "table" then
		return nil
	end
	return Rect(bar)
end

local function Cap(left, right)
	local _, height = Screen()
	local cap = (height or 768) * K.CAP_SHARE
	local cast = Cast()
	if cast and cast.right > left and cast.left < right then
		cap = math.min(cap, cast.bottom - K.CAP_GAP)
	end
	return cap
end

local function Counter()
	local frame = _G.FlatUIWarlockShards
	if IsSecret(frame) or type(frame) ~= "table" or ns.Forbidden(frame) or not Shown(frame) then
		frame = type(ns.TrackerItemFrame) == "function" and Ask(ns.TrackerItemFrame, K.SHARD) or nil
	end
	if IsSecret(frame) or type(frame) ~= "table" or ns.Forbidden(frame) or not Shown(frame) then
		return nil
	end
	local rect = Rect(frame)
	if not rect then
		return nil
	end
	return { x = rect.x, y = rect.y, top = rect.top, h = rect.h }
end

local function MoverPoint()
	local x, y
	if type(ns.MoverSpot) == "function" then
		x, y = ns.MoverSpot(MOVER, "CENTER")
	end
	if ns.Finite(x) and ns.Finite(y) then
		return { x = x, y = y }
	end
	local width = Screen()
	return { x = (width or 1024) / 2, y = K.SPOT_Y + K.BOX / 2 }
end

local function Midpoint()
	local player, target = Rect(_G.PlayerFrame), Rect(_G.TargetFrame)
	if player and target then
		return (player.x + target.x) / 2, (player.y + target.y) / 2
	end
	return nil
end

local function Size()
	local size = Opt("size")
	return ns.Finite(size) and Clamp(size, 60, 140) / 100 or 1
end

local function FontFile()
	local id = ns.Get("fonts.enabled") == true and ns.Get("fonts.numbers") or nil
	local file = id and type(ns.FontFile) == "function" and ns.FontFile(id) or nil
	if file then
		return file
	end
	local object = _G.NumberFontNormalLarge
	return object and not IsSecret(object) and Text(Ask(object.GetFont, object)) or nil
end

local function Theme(ctx, token)
	local dark = type(ns.ThemeDark) == "function" and ns.ThemeDark() == true
	local motion = ns.Motion
	local level = type(motion) == "table" and type(motion.Level) == "function" and motion.Level() or "full"
	ctx.flat = not dark
	ctx.token = A.Has(token) and token or Style()
	ctx.palette = A.Palette(dark, ctx.token)
	ctx.font = FontFile()
	ctx.calm, ctx.still = level == "calm", level == "off"
	return ctx
end

local function Small(ctx, base, chat)
	ctx.small = true
	ctx.face = Clear(MoverPoint(), base * K.SMALL * K.BLOOM, chat)
	ctx.P = base * K.SMALL
	ctx.bar = nil
	return ctx
end

local function Geometry(variant, token)
	local chat = Chat()
	local face, bar, portrait = Face("TargetFrame", K.TARGET_FACE, K.TARGET_BAR)
	local base = (ns.Finite(portrait) and Clamp(portrait, K.P_MIN, K.P_MAX) or K.P_FALLBACK) * Size()
	local ctx = Theme({}, token)
	local feed = Face("PlayerFrame", K.PLAYER_FACE, K.PLAYER_BAR)
	ctx.counter = Counter()
	local counterSize = ctx.counter and ctx.counter.h
	ctx.P2 = ns.Finite(counterSize) and Clamp(counterSize, K.P2_MIN, K.P2_MAX) or K.P2_FALLBACK
	if variant ~= "target" or not face then
		Small(ctx, base, chat)
	else
		local reach = K.REACH * base
		local cap = Cap(face.x - reach, face.x + reach)
		local scale = 1
		if face.y + reach > cap then
			scale = (cap - face.y) / reach
		end
		if scale < K.SHRINK then
			Small(ctx, base, chat)
		else
			ctx.P = base * math.min(1, scale)
			ctx.face = Clear(face, ctx.P * K.BLOOM, chat)
			if bar then
				ctx.bar = { x = bar.x, y = bar.y, w = bar.w, side = face.x > bar.x and "RIGHT" or "LEFT" }
			end
		end
	end
	ctx.feed = Clear(feed or { x = ctx.face.x, y = ctx.face.y }, ctx.P * K.BLOOM, chat)
	ctx.crestFor = function(dest)
		local high = math.max(ctx.face.y, dest.y)
		local cap = Cap(math.min(ctx.face.x, dest.x), math.max(ctx.face.x, dest.x))
		local crest = math.min(high + Clamp(K.RISE * ctx.P, K.RISE_MIN, K.RISE_MAX), cap - K.GLOW_ROOM * ctx.P)
		return math.max(crest, high)
	end
	return ctx
end

local function Sound()
	local kit = K.KITS[Opt("sound")]
	local sound = kit and ns.SOUNDS and ns.SOUNDS[kit]
	local now = Now()
	if not sound or now - S.lastSound < K.SOUND_EVERY then
		return
	end
	S.lastSound = now
	if type(ns.PlayKit) == "function" then
		ns.PlayKit(sound[1], KEY)
	end
end

local function Watch(guid, info, token)
	local armed = S.armed
	if not (armed and token == "WARLOCK" and Warlock() and Opt("shard") == true) or Now() > armed.untilAt or (info and info.grey) then
		return false
	end
	if armed.guid and guid and armed.guid ~= guid then
		return false
	end
	S.watch = { untilAt = Now() + K.WATCH, count = armed.count }
	return true
end

local function Start(variant, info, guid)
	local token = Style()
	if not A.Built(token) then
		return false
	end
	local ctx = Geometry(variant, token)
	ctx.elite = info and info.kind ~= nil
	if not Watch(guid, info, ctx.token) then
		ctx.counter = nil
	end
	if not A.Play(ctx) then
		return false
	end
	S.played = S.played + 1
	S.last = ctx.small and "a small flourish" or "a flourish on your target"
	if K.KITS[Opt("sound")] then
		Later(ctx.map(A.Hit(ctx)), function()
			if A.Playing() == ctx then
				Sound()
			end
		end)
	end
	return true
end

local function Seen(guid)
	local now = Now()
	if not guid then
		return now - S.lastSecret < K.SAME_KILL
	end
	for index = #S.recent, 1, -1 do
		local entry = S.recent[index]
		if now - entry.at > K.RECENT_FOR then
			table.remove(S.recent, index)
		elseif entry.guid == guid then
			return true
		end
	end
	return false
end

local function Mark(guid)
	if not guid then
		S.lastSecret = Now()
		return
	end
	S.recent[#S.recent + 1] = { guid = guid, at = Now() }
	while #S.recent > K.RECENT do
		table.remove(S.recent, 1)
	end
end

local function Allowed(info, guid)
	if guid and guid:find("^Pet%-") then
		return false
	end
	local player = (info and info.player == true) or (guid and guid:find("^Player%-") ~= nil)
	if player and Opt("players") ~= true then
		return false
	end
	if not info then
		return true
	end
	if info.attackable == false or (info.type and K.SKIP_TYPES[info.type]) then
		return false
	end
	return not (info.grey and Opt("skipGrey") == true)
end

local function Kill(kind, guid)
	if Muted() or Seen(guid) then
		return
	end
	local info
	if kind == "target" then
		info = S.target
		if guid and info.guid and info.guid ~= guid then
			info = S.known[guid]
		end
	elseif guid then
		info = S.known[guid]
		if not info then
			return
		end
	end
	if not Allowed(info, guid) then
		return
	end
	Mark(guid)
	if kind == "target" then
		S.pending = nil
		if not A.Busy() then
			Start("target", info, guid)
		end
		return
	end
	if Opt("offTarget") ~= true or A.Busy() or S.pending then
		return
	end
	local pending = { guid = guid, info = info }
	S.pending = pending
	Later(K.OFF_WAIT, function()
		if S.pending ~= pending then
			return
		end
		S.pending = nil
		if not (A.Busy() or Muted()) then
			Start("small", info, guid)
		end
	end)
end

local function OnPartyKill(attacker, victim)
	local mine
	if IsSecret(attacker) or type(attacker) ~= "string" then
		mine = not InGroup()
	else
		mine = attacker == Guid("player") or attacker == Guid("pet")
	end
	local plain = Text(victim)
	if not mine then
		S.other = { guid = plain, at = Now() }
		return
	end
	if plain then
		Kill(plain == Guid("target") and "target" or "off", plain)
	elseif Ask(UnitIsDead, "target") == true and (S.target.alive or (S.target.diedAt and Now() - S.target.diedAt < K.SAME_KILL)) then
		Kill("target", nil)
	else
		Kill("off", nil)
	end
end

local function Fallback(info)
	if InGroup() or info.attackable ~= true or info.denied ~= false or not info.engaged then
		return
	end
	local guid = info.guid
	Later(K.FALLBACK_WAIT, function()
		local other = S.other
		if other and Now() - other.at < K.SAME_KILL and (other.guid == nil or other.guid == guid) then
			return
		end
		Kill("target", guid)
	end)
end

local function Target()
	local info = Info("target")
	info.alive = info.dead == false
	info.engaged = info.alive and Engaged() or false
	S.target = info
	Remember(info)
end

local function OnHealth()
	local info = S.target
	local dead = Ask(UnitIsDead, "target")
	if dead == false then
		info.alive = true
		info.engaged = info.engaged or Engaged()
		local denied = Ask(UnitIsTapDenied, "target")
		if denied ~= nil then
			info.denied = denied
		end
		return
	end
	if dead == true and info.alive then
		info.alive, info.diedAt = false, Now()
		local guid = Guid("target")
		if guid and info.guid and guid ~= info.guid then
			return
		end
		local denied = Ask(UnitIsTapDenied, "target")
		if denied ~= nil then
			info.denied = denied
		end
		Fallback(info)
	end
end

local function Arm(channel)
	local count = Shards()
	if not count then
		return
	end
	S.armed = { untilAt = channel and math.huge or Now() + K.BURN_FOR, guid = Guid("target"), count = count, channel = channel }
	S.watch = nil
end

local function OnCast(event, unit, _, spellID)
	if IsSecret(unit) or unit ~= "player" or not ns.Finite(spellID) then
		return
	end
	if event == "UNIT_SPELLCAST_CHANNEL_START" then
		if K.DRAIN[spellID] then
			Arm(true)
		end
	elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
		local armed = S.armed
		if armed and armed.channel and K.DRAIN[spellID] then
			armed.untilAt = Now() + K.DRAIN_AFTER
		end
	else
		if K.BURN[spellID] then
			Arm(false)
		end
		local info = S.target
		if info.alive and info.attackable == true then
			info.engaged = true
		end
	end
end

local function OnBags()
	local count = Shards()
	if not count then
		return
	end
	local watch = S.watch
	if watch and Now() <= watch.untilAt then
		if count > watch.count then
			S.watch = nil
			A.Confirm()
		end
		return
	end
	S.watch = nil
	if S.armed then
		S.armed.count = count
	end
end

local function Build(token)
	if not ns.Enabled(KEY) or A.Built(A.Has(token) and token or Style()) then
		return
	end
	ns.OutOfCombat(function()
		if ns.Enabled(KEY) then
			A.Build(A.Has(token) and token or Style())
		end
	end)
end

local function Reset()
	A.Reset()
	S.pending, S.watch, S.armed, S.other = nil, nil, nil, nil
end

local function Refresh()
	if not ns.Enabled(KEY) then
		Reset()
		return
	end
	Build()
	Target()
end

local function Sample(token)
	if not ns.Enabled(KEY) then
		return false
	end
	token = A.Has(token) and token or Style()
	Build(token)
	if not A.Built(token) then
		return false
	end
	A.Reset()
	local face = Face("TargetFrame", K.TARGET_FACE, K.TARGET_BAR)
	local ctx = Geometry(face and "target" or "small", token)
	ctx.elite = S.test % 2 == 0
	local shard = ctx.token == "WARLOCK" and Warlock() and Opt("shard") == true and ctx.counter ~= nil and S.test % 2 == 1
	if not shard then
		ctx.counter = nil
	end
	S.test = S.test + 1
	S.sampled = true
	local mine = (S.sampleToken or 0) + 1
	S.sampleToken = mine
	if not A.Play(ctx) then
		S.sampled = false
		return false
	end
	if shard then
		Later(K.SAMPLE_CONFIRM, A.Confirm)
	end
	Later(K.SAMPLE_FOR, function()
		if S.sampleToken == mine then
			S.sampled = false
		end
	end)
	return true
end

function ns.KillFlourishSample(token)
	if InCombatLockdown() then
		return false
	end
	local ok, shown = pcall(Sample, token)
	if not ok then
		geterrorhandler()(shown)
		return false
	end
	return shown == true
end

function ns.KillFlourishNotWarlock()
	return not (Warlock() and Style() == "WARLOCK")
end

function ns.KillFlourishShown()
	return ns.Enabled(KEY)
end

function ns.KillFlourishStart(x, y)
	local mx, my = Midpoint()
	local width = Screen()
	if mx and width then
		return mx - width / 2, my - K.BOX / 2
	end
	return x, y
end

function ns.KillFlourishSoundPicked(path)
	if type(path) ~= "string" or InCombatLockdown() or not (type(ns.PanelShown) == "function" and ns.PanelShown() == true) then
		return
	end
	local kit = K.KITS[ns.Get(path)]
	local sound = kit and ns.SOUNDS and ns.SOUNDS[kit]
	if sound and type(ns.PlayKit) == "function" then
		ns.PlayKit(sound[1])
	end
end

function ns.KillFlourishStylePicked()
	if InCombatLockdown() or not ns.Enabled(KEY) then
		return
	end
	Build()
	if not (type(ns.PanelShown) == "function" and ns.PanelShown() == true) or Testing() then
		return
	end
	local new = ns.PanelNew
	if ns.KillFlourishSample() and type(new) == "table" and type(new.Peek) == "function" then
		new.Peek(K.PEEK)
	end
end

local function Slash(rest)
	local word = type(rest) == "string" and rest:match("^%s*(%S*)"):lower() or ""
	local token = K.CLASSES[word]
	if word ~= "" and not A.Has(token) then
		print(USAGE)
	elseif not ns.Enabled(KEY) then
		print("Flat UI: Killing blow flourish is off. Turn it on under Combat text, on its Killing blow flourish tab.")
	elseif InCombatLockdown() then
		print("Flat UI: the sample of the killing blow flourish plays out of combat.")
	elseif not ns.KillFlourishSample(token) then
		print("Flat UI: the killing blow flourish is not ready yet. Try again in a moment.")
	end
end

local function Named(token)
	local name = A.Name(token)
	return name and ("the %s's %s"):format(token:lower(), name) or nil
end

local function Status()
	if not ns.Enabled(KEY) then
		return {}
	end
	local named = Named(Style())
	local head = "Killing blow flourish: on" .. (named and (", " .. named) or "")
	if S.played == 0 then
		return { head .. ", none played since you logged in." }
	end
	return { ("%s, played %d %s since you logged in, the last %s."):format(head, S.played, S.played == 1 and "time" or "times", S.last or "") }
end

local function Plates(unit)
	if not IsSecret(unit) and type(unit) == "string" then
		Remember(Info(unit))
	end
end

ns.Register(KEY, {
	label = LABEL,
	counted = false,
	Start = Refresh,
	Refresh = Refresh,
	events = {
		PARTY_KILL = OnPartyKill,
		PLAYER_TARGET_CHANGED = Target,
		UNIT_HEALTH = OnHealth,
		UNIT_SPELLCAST_SUCCEEDED = function(...)
			OnCast("UNIT_SPELLCAST_SUCCEEDED", ...)
		end,
		UNIT_SPELLCAST_CHANNEL_START = function(...)
			OnCast("UNIT_SPELLCAST_CHANNEL_START", ...)
		end,
		UNIT_SPELLCAST_CHANNEL_STOP = function(...)
			OnCast("UNIT_SPELLCAST_CHANNEL_STOP", ...)
		end,
		NAME_PLATE_UNIT_ADDED = Plates,
		BAG_UPDATE_DELAYED = OnBags,
		PLAYER_REGEN_ENABLED = function()
			Build()
		end,
	},
	filters = {
		UNIT_HEALTH = function(unit)
			return not IsSecret(unit) and unit == "target"
		end,
		UNIT_SPELLCAST_SUCCEEDED = function(unit)
			return not IsSecret(unit) and unit == "player"
		end,
		UNIT_SPELLCAST_CHANNEL_START = function(unit)
			return not IsSecret(unit) and unit == "player"
		end,
		UNIT_SPELLCAST_CHANNEL_STOP = function(unit)
			return not IsSecret(unit) and unit == "player"
		end,
	},
	slash = { flourish = Slash },
	help = HELP,
	Status = Status,
})

if ns.TestMode then
	ns.TestMode.Register(KEY, { module = KEY, label = LABEL, every = 3, Start = Sample, Tick = Sample, Stop = Reset,
		Changed = function(path)
			if path == KEY .. ".style" then
				Build()
				Sample()
			end
		end })
end
