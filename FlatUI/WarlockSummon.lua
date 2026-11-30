local _, ns = ...

local WL = ns.Warlock
local D = WL.D
local Su = { pending = {}, done = {}, sent = 0, held = 0, refused = 0 }
WL.Summon = Su

local K = {
	KEEP = 10,
	SAY = "Summoning %s to %s, click the portal please", SAY_NO_PLACE = "Summoning %s, click the portal please", SAY_NO_NAME = "Summoning to %s, click the portal please",
	SAY_BARE = "Summoning, click the portal please",
	WHISPER = "%s is summoning you to %s", WHISPER_NO_PLACE = "%s is summoning you",
	HELD = "Flat UI: the summon lines were not sent, as the game holds chat in this fight.",
	OWN = "Flat UI (only you): %s", OWN_WHISPER = "Flat UI (only you), whisper to %s: %s",
	TO = "Now they would go to your %s.", NONE = "Now nothing would be sent, as %s.",
	PLACES = { PARTY = "party", RAID = "raid", INSTANCE_CHAT = "instance group" },
	STATUS = "Warlock: summon lines: %d sent, %d held, %d refused.",
}
Su.K = K

local function Ask(fn, ...)
	return WL.Ask(fn, ...)
end

function Su.Ritual(spellID)
	if WL.Whole(spellID) and D.RITUAL.ids[spellID] then
		return true
	end
	local name = WL.SpellName(spellID)
	return name ~= nil and D.RITUAL.names[name] == true
end

function Su.Place()
	local sub, zone = Ask(GetSubZoneText), Ask(GetZoneText)
	sub = WL.Text(sub) and sub or nil
	zone = WL.Text(zone) and zone or nil
	if sub and zone and sub ~= zone then
		return sub .. ", " .. zone
	end
	return sub or zone
end

function Su.Battle()
	if type(IsInInstance) == "function" then
		local ok, _, kind = pcall(IsInInstance)
		return ok and not ns.IsSecret(kind) and (kind == "pvp" or kind == "arena")
	end
	return false
end

function Su.Channel()
	if Su.Battle() then
		return nil, "you are in a battleground or arena"
	end
	local instance = _G.LE_PARTY_CATEGORY_INSTANCE
	if ns.Finite(instance) and Ask(IsInGroup, instance) == true then
		return "INSTANCE_CHAT"
	end
	if Ask(IsInRaid) == true then
		return "RAID"
	end
	if Ask(IsInGroup) == true then
		return "PARTY"
	end
	return nil, "you are not in a group"
end

function Su.SayLine(name, place)
	if name and place then
		return K.SAY:format(name, place)
	elseif name then
		return K.SAY_NO_PLACE:format(name)
	elseif place then
		return K.SAY_NO_NAME:format(place)
	end
	return K.SAY_BARE
end

function Su.WhisperLine(me, place)
	if place then
		return K.WHISPER:format(me, place)
	end
	return K.WHISPER_NO_PLACE:format(me)
end

function Su.Me()
	local me = Ask(UnitName, "player")
	return WL.Text(me) and me or nil
end

function Su.Sent(unit, target, castGUID, spellID)
	local now = WL.Now()
	for guid, entry in pairs(Su.pending) do
		if now - entry.at > K.KEEP then
			Su.pending[guid] = nil
		end
	end
	if not Su.Ritual(spellID) then
		return
	end
	local key = WL.Text(castGUID) and castGUID or ("secret:" .. tostring(now))
	Su.pending[key] = { name = WL.Text(target) and target or nil, at = now }
end

function Su.Find(castGUID)
	if WL.Text(castGUID) then
		return Su.pending[castGUID], castGUID
	end
	local best, bestKey
	local now = WL.Now()
	for key, entry in pairs(Su.pending) do
		if now - entry.at <= K.KEEP and (not best or entry.at > best.at) then
			best, bestKey = entry, key
		end
	end
	return best, bestKey
end

function Su.Started(_, castGUID, spellID)
	if not (WL.On() and (WL.Opt("summonSay") or WL.Opt("summonWhisper"))) then
		return
	end
	if WL.Whole(spellID) and not Su.Ritual(spellID) then
		return
	end
	local entry, key = Su.Find(castGUID)
	if not entry or Su.done[key] then
		return
	end
	Su.done[key] = true
	Su.pending[key] = nil
	Su.Say(entry.name)
end

Su.ChannelStart = Su.Started
Su.Succeeded = Su.Started

function Su.Say(name)
	if Su.Battle() then
		return
	end
	local place = Su.Place()
	local me = Su.Me()
	local lines = {}
	if WL.Opt("summonSay") then
		local chat = Su.Channel()
		if chat then
			lines[#lines + 1] = { Su.SayLine(name, place), chat }
		end
	end
	if WL.Opt("summonWhisper") and name and me and name ~= me then
		lines[#lines + 1] = { Su.WhisperLine(me, place), "WHISPER", name }
	end
	if #lines == 0 then
		return
	end
	if type(ns.MessagesOpen) == "function" and ns.MessagesOpen() == false then
		Su.held = Su.held + #lines
		print(K.HELD)
		return
	end
	for _, line in ipairs(lines) do
		local ok = false
		if type(ns.AnnounceSend) == "function" then
			ok = ns.AnnounceSend(line[1], line[2], line[3])
		end
		if ok then
			Su.sent = Su.sent + 1
		else
			Su.refused = Su.refused + 1
		end
	end
end

function Su.Test()
	local place = Su.Place() or D.SAMPLE.place
	local name = D.SAMPLE.target
	if Ask(UnitIsPlayer, "target") == true and Ask(UnitIsFriend, "player", "target") == true then
		local target = Ask(UnitName, "target")
		if WL.Text(target) then
			name = target
		end
	end
	local me = Su.Me() or "Mira"
	print(K.OWN:format(Su.SayLine(name, place)))
	print(K.OWN_WHISPER:format(name, Su.WhisperLine(me, place)))
	local chat, why = Su.Channel()
	if chat then
		print(K.TO:format(K.PLACES[chat] or "group"))
	else
		print(K.NONE:format(why))
	end
end

function Su.Status()
	if not WL.IsWarlock() then
		return {}
	end
	return { K.STATUS:format(Su.sent, Su.held, Su.refused) }
end
