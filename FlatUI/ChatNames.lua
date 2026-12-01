local _, ns = ...

local KEY = "chat"
local PART = "who is speaking"
local SKIP = { CHAT_MSG_SAY = "none", CHAT_MSG_YELL = "none", CHAT_MSG_EMOTE = "none", CHAT_MSG_TEXT_EMOTE = "none", CHAT_MSG_WHISPER = "none", CHAT_MSG_WHISPER_INFORM = "none",
	CHAT_MSG_BN_WHISPER = "none", CHAT_MSG_BN_WHISPER_INFORM = "none", CHAT_MSG_AFK = "none", CHAT_MSG_DND = "none", CHAT_MSG_CHANNEL = "none",
	CHAT_MSG_PARTY = "group", CHAT_MSG_PARTY_LEADER = "group", CHAT_MSG_RAID = "group", CHAT_MSG_RAID_LEADER = "group", CHAT_MSG_RAID_WARNING = "group",
	CHAT_MSG_INSTANCE_CHAT = "group", CHAT_MSG_INSTANCE_CHAT_LEADER = "group", CHAT_MSG_GUILD = "guild", CHAT_MSG_OFFICER = "guild" }
local WHISPERS = { CHAT_MSG_WHISPER = true, CHAT_MSG_WHISPER_INFORM = true, CHAT_MSG_BN_WHISPER = true, CHAT_MSG_BN_WHISPER_INFORM = true }
local BNET = { CHAT_MSG_BN_WHISPER = true, CHAT_MSG_BN_WHISPER_INFORM = true }
local KINDS = {
	{ name = "bnet", bit = 1, on = "whoBnet", colour = "whoBnetColour" },
	{ name = "friend", bit = 2, on = "whoFriend", colour = "whoFriendColour" },
	{ name = "guild", bit = 4, on = "whoGuild", colour = "whoGuildColour" },
	{ name = "group", bit = 8, on = "whoGroup", colour = "whoGroupColour" },
}
local DARK_BNET = "ffff5a6e"
local SOFT = 0.5
local WHISPER_RGB = { 1, 0.5, 1 }
local MOST = 500
local ROSTER_EVERY = 60
local BAR = "|TInterface\\Buttons\\WHITE8X8:10:3:0:0:8:8:0:8:0:8:%d:%d:%d|t "
local FORGET = { "FRIENDLIST_UPDATE", "GUILD_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE", "GROUP_ROSTER_UPDATE", "BN_FRIEND_INFO_CHANGED",
	"BN_FRIEND_LIST_SIZE_CHANGED", "BN_FRIEND_ACCOUNT_ONLINE", "BN_FRIEND_ACCOUNT_OFFLINE", "BN_CONNECTED", "BN_DISCONNECTED", "PLAYER_ENTERING_WORLD" }
local SETS = { FRIENDLIST_UPDATE = "friends", GUILD_ROSTER_UPDATE = "guild", PLAYER_GUILD_UPDATE = "guild", GROUP_ROSTER_UPDATE = "group" }

local N = { cache = {}, size = 0, coloured = 0, asked = -math.huge }

local function Opt(key)
	return ns.Get(KEY .. "." .. key)
end

local function Plain(value, kind)
	return not ns.IsSecret(value) and type(value) == kind
end

local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, value = pcall(fn, ...)
	if ok and not ns.IsSecret(value) then
		return value
	end
	return nil
end

local function Wanted()
	return ns.Enabled(KEY) and Opt("who") == true and not ns.PartStopped(KEY, PART)
end

local function Mode()
	local mode = Opt("whoShows")
	if mode == "name" or mode == "line" or mode == "mark" then
		return mode
	end
	return "whispers"
end

local function Has(bits, bit)
	return math.floor(bits / bit) % 2 == 1
end

local function Realm()
	if N.realm == nil then
		local realm = Ask(GetNormalizedRealmName)
		if type(realm) ~= "string" or realm == "" then
			local ok, _, own = pcall(UnitFullName, "player")
			realm = ok and Plain(own, "string") and own ~= "" and own or nil
		end
		N.realm = realm
	end
	return N.realm
end

local function Full(name)
	if not Plain(name, "string") or name == "" or name:find("|", 1, true) then
		return nil
	end
	if name:find("-", 1, true) then
		return name
	end
	local realm = Realm()
	return realm and (name .. "-" .. realm) or name
end

local function Usable(guid)
	return Plain(guid, "string") and guid:find("^Player%-") ~= nil
end

local function Me(guid, sender)
	if N.guid == nil then
		local mine = Ask(UnitGUID, "player")
		N.guid = Usable(mine) and mine or nil
	end
	if Usable(guid) and N.guid then
		return guid == N.guid
	end
	if N.name == nil then
		local name = Ask(UnitName, "player")
		N.name = Plain(name, "string") and name ~= "" and name or nil
	end
	local short = Plain(sender, "string") and (sender:match("^([^%-]+)") or sender) or nil
	return short ~= nil and short == N.name
end

local function Friends()
	if N.friends then
		return N.friends
	end
	local set, list = {}, C_FriendList
	if Plain(list, "table") then
		local count = Ask(list.GetNumFriends)
		for index = 1, ns.Finite(count) and count or 0 do
			local info = Ask(list.GetFriendInfoByIndex, index)
			if Plain(info, "table") then
				local name, guid = info.name, info.guid
				local full = Full(name)
				if full then
					set[full] = true
				end
				if Usable(guid) then
					set[guid] = true
				end
			end
		end
	end
	N.friends = set
	return set
end

local function AskRoster()
	if Ask(IsInGuild) ~= true then
		return
	end
	local count = Ask(GetNumGuildMembers)
	local now = Ask(GetTime)
	if (ns.Finite(count) and count > 0) or not ns.Finite(now) or now - N.asked < ROSTER_EVERY then
		return
	end
	N.asked = now
	local info = C_GuildInfo
	local request = Plain(info, "table") and info.GuildRoster or GuildRoster
	Ask(request)
end

local function Guild()
	if N.guild then
		return N.guild
	end
	local set = {}
	if Ask(IsInGuild) == true and type(GetGuildRosterInfo) == "function" then
		local count = Ask(GetNumGuildMembers)
		for index = 1, ns.Finite(count) and count or 0 do
			local ok, name, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, guid = pcall(GetGuildRosterInfo, index)
			if ok then
				local full = Full(name)
				if full then
					set[full] = true
				end
				if Usable(guid) then
					set[guid] = true
				end
			end
		end
	end
	N.guild = set
	return set
end

local function Group()
	if N.group then
		return N.group
	end
	local set = {}
	local raid = Ask(IsInRaid) == true
	local count = Ask(GetNumGroupMembers)
	for index = 1, ns.Finite(count) and count or 0 do
		local unit = (raid and "raid" or "party") .. index
		local guid = Ask(UnitGUID, unit)
		if Usable(guid) then
			set[guid] = true
		end
		local ok, name, realm = pcall(UnitName, unit)
		if ok and Plain(name, "string") and name ~= "" then
			local full = (Plain(realm, "string") and realm ~= "") and (name .. "-" .. realm) or Full(name)
			if full then
				set[full] = true
			end
		end
	end
	N.group = set
	return set
end

local function Bits(guid, sender)
	local id = Usable(guid) and guid or nil
	local full = Full(sender)
	local key = id or full
	if not key then
		return 0
	end
	local have = N.cache[key]
	if have then
		return have
	end
	local bits = 0
	local bnet = C_BattleNet
	if id and Plain(bnet, "table") and Plain(Ask(bnet.GetGameAccountInfoByGUID, id), "table") then
		bits = bits + 1
	end
	local list = C_FriendList
	if Opt("whoFriend") == true and ((id and Plain(list, "table") and Ask(list.IsFriend, id) == true) or Friends()[key] or (full and Friends()[full])) then
		bits = bits + 2
	end
	if Opt("whoGuild") == true and Ask(IsInGuild) == true and ((id and Ask(IsGuildMember, id) == true) or Guild()[key] or (full and Guild()[full])) then
		bits = bits + 4
	end
	if Opt("whoGroup") == true and (Group()[key] or (full and Group()[full])) then
		bits = bits + 8
	end
	if N.size >= MOST then
		N.cache, N.size = {}, 0
	end
	N.cache[key], N.size = bits, N.size + 1
	return bits
end

local function Relation(event, sender, guid)
	local skip = SKIP[event]
	if skip == nil then
		return nil
	end
	if BNET[event] then
		return Opt("whoBnet") == true and KINDS[1] or nil
	end
	if Me(guid, sender) then
		return nil
	end
	local bits = Bits(guid, sender)
	if bits == 0 then
		return nil
	end
	for _, kind in ipairs(KINDS) do
		if kind.name ~= skip and Opt(kind.on) == true and Has(bits, kind.bit) then
			return kind
		end
	end
	return nil
end

local function Default(key)
	local def = ns.Def(KEY .. "." .. key)
	local hex = type(def) == "table" and def.default or nil
	return type(hex) == "string" and hex:find("^%x%x%x%x%x%x%x%x$") and hex or "ffffffff"
end

local function Hex(kind)
	local hex = Opt(kind.colour)
	local default = Default(kind.colour)
	if not Plain(hex, "string") or not hex:find("^%x%x%x%x%x%x%x%x$") then
		hex = default
	end
	if kind.name == "bnet" and type(ns.ThemeDark) == "function" and ns.ThemeDark() and hex:lower() == default:lower() then
		hex = DARK_BNET
	end
	return "ff" .. hex:sub(3)
end

local function RGB(hex)
	return tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16), tonumber(hex:sub(7, 8), 16)
end

local function Bar(hex)
	return BAR:format(RGB(hex))
end

local function Paint(name, hex)
	if Mode() == "mark" then
		return Bar(hex) .. name
	end
	local inner = name:match("^|c%x%x%x%x%x%x%x%x(.*)|r$")
	if inner and not inner:find("|c", 1, true) and not inner:find("|r", 1, true) then
		return "|c" .. hex .. inner .. "|r"
	end
	if not name:find("|c", 1, true) then
		return "|c" .. hex .. name .. "|r"
	end
	return Bar(hex) .. name
end

local function LineColour(event)
	local info = ChatTypeInfo
	local entry = Plain(info, "table") and info[event:sub(10)] or nil
	if Plain(entry, "table") and ns.Finite(entry.r) and ns.Finite(entry.g) and ns.Finite(entry.b) then
		return entry.r * 255, entry.g * 255, entry.b * 255
	end
	return WHISPER_RGB[1] * 255, WHISPER_RGB[2] * 255, WHISPER_RGB[3] * 255
end

local function Soft(hex, event)
	local r, g, b = RGB(hex)
	local lr, lg, lb = LineColour(event)
	local function Mix(a, c)
		return math.max(0, math.min(255, math.floor(a * SOFT + c * (1 - SOFT) + 0.5)))
	end
	return ("ff%02x%02x%02x"):format(Mix(r, lr), Mix(g, lg), Mix(b, lb))
end

local function Decorate(event, name, sender, guid)
	local kind = Relation(event, sender, guid)
	if kind then
		N.out = Paint(name, Hex(kind))
	end
end

local function Named(event, name, ...)
	if ns.IsSecret(event) or ns.IsSecret(name) or type(event) ~= "string" or SKIP[event] == nil or type(name) ~= "string" or name == "" then
		return nil
	end
	if not Wanted() then
		return nil
	end
	local sender, lineID, guid = (select(2, ...)), (select(11, ...)), (select(12, ...))
	if ns.IsSecret(sender) or ns.IsSecret(guid) or ns.IsSecret(lineID) then
		return nil
	end
	local id = ns.Finite(lineID) and lineID or nil
	if id ~= nil and id == N.line and event == N.event and name == N.nameIn then
		return N.nameOut
	end
	N.out = nil
	ns.EachPart(KEY, PART, Decorate, event, name, sender, guid)
	local out = N.out
	N.out = nil
	if out ~= nil and (id == nil or id ~= N.line) then
		N.coloured = N.coloured + 1
	end
	N.line, N.event, N.nameIn, N.nameOut = id, event, name, out
	return out
end

local function TintWanted(event)
	if not Wanted() then
		return false
	end
	local mode = Mode()
	return (mode == "line" and SKIP[event] ~= nil) or (mode == "whispers" and WHISPERS[event] == true)
end

local function Shade(event, msg, author, guid)
	local kind = Relation(event, author, guid)
	if not kind then
		return
	end
	local hex = Hex(kind)
	if Mode() == "whispers" then
		hex = Soft(hex, event)
	end
	local code = "|c" .. hex
	N.tinted = code .. (msg:gsub("|r", "|r" .. code)) .. "|r"
end

local function Tint(frame, event, msg, author, ...)
	if ns.IsSecret(event) or type(event) ~= "string" or not TintWanted(event) or not Plain(msg, "string") or msg == "" then
		return false
	end
	local lineID, guid = (select(9, ...)), (select(10, ...))
	if ns.IsSecret(author) or ns.IsSecret(guid) or ns.IsSecret(lineID) then
		return false
	end
	local id = ns.Finite(lineID) and lineID or nil
	if not (id ~= nil and id == N.tintLine and event == N.tintEvent and msg == N.tintIn) then
		N.tinted = nil
		ns.EachPart(KEY, PART, Shade, event, msg, author, guid)
		N.tintLine, N.tintEvent, N.tintIn, N.tintOut = id, event, msg, N.tinted
		N.tinted = nil
	end
	if N.tintOut ~= nil then
		return false, N.tintOut, author, ...
	end
	return false
end

local function Registry()
	local util = ChatFrameUtil
	if Plain(util, "table") and type(util.AddMessageEventFilter) == "function" and type(util.RemoveMessageEventFilter) == "function" then
		return util.AddMessageEventFilter, util.RemoveMessageEventFilter
	end
	if type(ChatFrame_AddMessageEventFilter) == "function" and type(ChatFrame_RemoveMessageEventFilter) == "function" then
		return ChatFrame_AddMessageEventFilter, ChatFrame_RemoveMessageEventFilter
	end
	return nil
end

local function Byte(value)
	return math.max(0, math.min(255, math.floor(value * 255 + 0.5)))
end

local function Violet(event, name, ...)
	if ns.IsSecret(event) or ns.IsSecret(name) or type(name) ~= "string" or ns.ThemeDark == nil or not ns.ThemeDark() or not ns.Enabled(KEY) then
		return nil
	end
	local guid = (select(12, ...))
	if not Plain(guid, "string") or type(GetPlayerInfoByGUID) ~= "function" then
		return nil
	end
	local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
	if not ok or not Plain(class, "string") then
		return nil
	end
	local gr, gg, gb = ns.GameClassRGB(class)
	local tr, tg, tb = ns.ThemeClassTextRGB(class)
	if gr == nil or tr == nil or (tr == gr and tg == gg and tb == gb) then
		return nil
	end
	local code = name:match("^|c(%x%x%x%x%x%x%x%x)")
	if code == nil or math.abs(Byte(gr) - tonumber(code:sub(3, 4), 16)) > 2 or math.abs(Byte(gg) - tonumber(code:sub(5, 6), 16)) > 2
		or math.abs(Byte(gb) - tonumber(code:sub(7, 8), 16)) > 2 then
		return nil
	end
	return ("|c%s%02x%02x%02x"):format(code:sub(1, 2), Byte(tr), Byte(tg), Byte(tb)) .. name:sub(11)
end

local function Drop()
	N.cache, N.size = {}, 0
	N.line, N.nameIn, N.nameOut, N.event = nil, nil, nil, nil
	N.tintLine, N.tintIn, N.tintOut, N.tintEvent = nil, nil, nil, nil
end

local function Forget()
	Drop()
	N.friends, N.guild, N.group = nil, nil, nil
end

local function SyncNames()
	local util = ChatFrameUtil
	local add = Plain(util, "table") and util.AddSenderNameFilter or nil
	local remove = Plain(util, "table") and util.RemoveSenderNameFilter or nil
	N.missing = type(add) ~= "function" or type(remove) ~= "function"
	if N.missing then
		N.naming = false
		return
	end
	local violet = ns.ThemeDark ~= nil and ns.ThemeDark() and ns.Enabled(KEY)
	if violet and not N.violet then
		N.violet = pcall(add, Violet)
	elseif not violet and N.violet then
		pcall(remove, Violet)
		N.violet = false
	end
	local want = Wanted()
	if want and not N.naming then
		N.naming = pcall(add, Named)
	elseif not want and N.naming then
		pcall(remove, Named)
		N.naming = false
	end
end

local function SyncTint()
	local add, remove = Registry()
	if not add then
		return
	end
	for event in pairs(SKIP) do
		pcall(remove, event, Tint)
	end
	if not Wanted() then
		return
	end
	local mode = Mode()
	for event in pairs(SKIP) do
		if mode == "line" or (mode == "whispers" and WHISPERS[event]) then
			pcall(add, event, Tint)
		end
	end
end

local function Sync()
	Forget()
	SyncNames()
	SyncTint()
	if Wanted() and Opt("whoGuild") == true then
		AskRoster()
	end
end

function ns.ChatNamesSync()
	if ns.Enabled(KEY) and not ns.PartStopped(KEY, PART) then
		ns.EachPart(KEY, PART, Sync)
	else
		pcall(Sync)
	end
end

for _, event in ipairs(FORGET) do
	ns.AddEvent(KEY, event, function()
		if event == "PLAYER_ENTERING_WORLD" then
			Forget()
		else
			Drop()
			if SETS[event] then
				N[SETS[event]] = nil
			end
		end
		if event == "PLAYER_GUILD_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
			N.realm, N.guid, N.name = nil, nil, nil
			if Wanted() and Opt("whoGuild") == true then
				AskRoster()
			end
		end
	end)
end

ns.AddStatus(KEY, function()
	if not Wanted() then
		return {}
	end
	if N.missing then
		return { "Colour by who is speaking: this game has no sender name filters, so names keep the game's colour." }
	end
	if N.coloured > 0 then
		return { ("Colour by who is speaking: %d %s coloured."):format(N.coloured, N.coloured == 1 and "name" or "names") }
	end
	return {}
end)
