local _, ns = ...

local KEY = "windows"
local K = {
	ROW_ALPHA = 0.18,
	NEAR = 0.02,
	BNET = 2,
	BLUE_NAME = { 0.510, 0.773, 1 },
	BLUE_BACK = { 0, 0.694, 0.941, 0.05 },
	BLUE_TAG = { 0.345, 0.667, 0.867 },
	GAME_SUFFIX = "|cff416380",
	ART = "battlenet%-friends%-main",
	FILE = { "GetTextureFilePath", "GetTexture" },
	ROWS = "FriendsFrame_UpdateFriendButton",
	INVITES = { "FriendsFrame_UpdateFriendInviteButton", "FriendsFrame_UpdatePartyInviteButton" },
	HEADER = "FriendsFrame_CheckBattlenetStatus",
}

local rows = setmetatable({}, { __mode = "k" })
local invites = setmetatable({}, { __mode = "k" })
local entered = setmetatable({}, { __mode = "k" })
local S = { hooked = false, header = nil, art = nil, tip = nil, followed = {}, suffix = nil }

local function Usable(value)
	return value ~= nil and not ns.IsSecret(value) and type(value) == "table" and not ns.Forbidden(value)
end

local function Wanted()
	return ns.Enabled(KEY) and ns.Get(KEY .. ".social") == true and type(ns.ThemeDark) == "function" and ns.ThemeDark() == true
end

local function Crimson()
	return ns.WindowColour(KEY .. ".accent")
end

local function Tint()
	return ns.WindowColour("general.border")
end

local function GameColour(name, fallback)
	local colour = _G[name]
	if Usable(colour) then
		local r, g, b, a
		if type(colour.GetRGBA) == "function" then
			local ok, cr, cg, cb, ca = pcall(colour.GetRGBA, colour)
			if ok then
				r, g, b, a = cr, cg, cb, ca
			end
		end
		if not (ns.Finite(r) and ns.Finite(g) and ns.Finite(b)) then
			r, g, b, a = colour.r, colour.g, colour.b, colour.a
		end
		if ns.Finite(r) and ns.Finite(g) and ns.Finite(b) then
			return r, g, b, ns.Finite(a) and a or fallback[4] or 1
		end
	end
	return fallback[1], fallback[2], fallback[3], fallback[4] or 1
end

local function Near(r, g, b, cr, cg, cb)
	return ns.Finite(r) and ns.Finite(g) and ns.Finite(b) and math.abs(r - cr) <= K.NEAR and math.abs(g - cg) <= K.NEAR and math.abs(b - cb) <= K.NEAR
end

local function TextColour(text)
	if not Usable(text) then
		return nil
	end
	local ok, r, g, b = pcall(text.GetTextColor, text)
	if ok and ns.Finite(r) and ns.Finite(g) and ns.Finite(b) then
		return r, g, b
	end
	return nil
end

local function Blue(text)
	local br, bg, bb = GameColour("FRIENDS_BNET_NAME_COLOR", K.BLUE_NAME)
	local r, g, b = TextColour(text)
	return r ~= nil and Near(r, g, b, br, bg, bb)
end

local function Tip(button)
	local header, text, icon = _G.FriendsTooltipHeader, _G.FriendsTooltipBroadcastText, _G.FriendsTooltipBroadcastIcon
	local rec = button ~= nil and rows[button] or nil
	if Wanted() and rec and rec.tinted then
		local r, g, b = Crimson()
		if Usable(header) and Blue(header) then
			pcall(header.SetTextColor, header, r, g, b)
		end
		if Usable(text) then
			local tr, tg, tb = ns.ThemeRole("social")
			pcall(text.SetTextColor, text, tr, tg, tb)
		end
		if Usable(icon) then
			pcall(icon.SetDesaturated, icon, true)
			pcall(icon.SetVertexColor, icon, r, g, b)
		end
		S.tip = true
		return
	end
	if not S.tip then
		return
	end
	S.tip = nil
	if Usable(text) then
		pcall(text.SetTextColor, text, K.BLUE_TAG[1], K.BLUE_TAG[2], K.BLUE_TAG[3])
	end
	if Usable(icon) then
		pcall(icon.SetDesaturated, icon, false)
		pcall(icon.SetVertexColor, icon, 1, 1, 1)
	end
end

local function Enter(button)
	if not ns.IsStopped(KEY) then
		ns.Each(KEY, Tip, button)
	end
end

local function Restore(button, rec)
	local back, name = button.background, button.name
	if Usable(back) then
		pcall(back.SetColorTexture, back, GameColour("FRIENDS_BNET_BACKGROUND_COLOR", K.BLUE_BACK))
	end
	local colour = rec.name
	if Usable(name) and colour then
		pcall(name.SetTextColor, name, colour[1], colour[2], colour[3])
	end
end

local function Row(button)
	if not Usable(button) then
		return
	end
	if not entered[button] and type(button.OnEnter) == "function" and ns.Follow(button, "OnEnter", Enter) then
		entered[button] = true
	end
	local kind, wanted = button.buttonType, FRIENDS_BUTTON_TYPE_BNET
	if ns.IsSecret(wanted) or type(wanted) ~= "number" then
		wanted = K.BNET
	end
	local back, name = button.background, button.name
	local online = not ns.IsSecret(kind) and kind == wanted and Usable(back) and Usable(name) and Blue(name)
	if online and Wanted() then
		local r, g, b = TextColour(name)
		local tr, tg, tb = Tint()
		local cr, cg, cb = Crimson()
		pcall(back.SetColorTexture, back, tr, tg, tb, K.ROW_ALPHA)
		pcall(name.SetTextColor, name, cr, cg, cb)
		rows[button] = { tinted = true, name = { r, g, b } }
		return
	end
	rows[button] = nil
end

local function Invite(button)
	if not Usable(button) then
		return
	end
	local back, name = button.Background, button.Name
	local rec = invites[button]
	if Wanted() then
		local blue = Blue(name)
		if not (blue or rec) then
			return
		end
		local tr, tg, tb = Tint()
		local cr, cg, cb = Crimson()
		if Usable(back) then
			pcall(back.SetColorTexture, back, tr, tg, tb, K.ROW_ALPHA)
		end
		if blue then
			pcall(name.SetTextColor, name, cr, cg, cb)
		end
		invites[button] = true
		return
	end
	if not rec then
		return
	end
	invites[button] = nil
	if Usable(back) then
		pcall(back.SetColorTexture, back, K.BLUE_BACK[1], K.BLUE_BACK[2], K.BLUE_BACK[3], K.BLUE_BACK[4])
	end
	if Usable(name) then
		pcall(name.SetTextColor, name, GameColour("FRIENDS_BNET_NAME_COLOR", K.BLUE_NAME))
	end
end

local function Named(region)
	for _, method in ipairs(K.FILE) do
		local okFile, file = pcall(region[method], region)
		if okFile and not ns.IsSecret(file) and type(file) == "string" and file:lower():find(K.ART) then
			return true
		end
	end
	return false
end

local function Art(frame)
	if S.art then
		return S.art
	end
	local ok, regions = pcall(function() return { frame:GetRegions() } end)
	local found, only, count = nil, nil, 0
	for _, region in ipairs(ok and regions or {}) do
		if Usable(region) and not ns.Own[region] then
			local okType, kind = pcall(region.GetObjectType, region)
			local okLayer, layer = pcall(region.GetDrawLayer, region)
			if okType and kind == "Texture" and okLayer and layer == "BACKGROUND" then
				count = count + 1
				only = region
				if not found and Named(region) then
					found = region
				end
			end
		end
	end
	if not found and count == 1 then
		found = only
	end
	S.art = found
	return found
end

local function Suffix(tag, dark)
	local ok, text = pcall(tag.GetText, tag)
	if not ok or ns.IsSecret(text) or type(text) ~= "string" then
		return
	end
	local ours = S.suffix or ("|cff" .. ns.ThemeRoleHex("edge"))
	local to = dark and ("|cff" .. ns.ThemeRoleHex("edge")) or K.GAME_SUFFIX
	for _, from in ipairs(dark and { ours, K.GAME_SUFFIX } or { ours }) do
		local at = text:find(from, 1, true)
		if at then
			if from ~= to then
				pcall(tag.SetText, tag, text:sub(1, at - 1) .. to .. text:sub(at + #from))
			end
			S.suffix = dark and to or nil
			return
		end
	end
end

local function Header()
	local frame = _G.FriendsFrameBattlenetFrame
	if not Usable(frame) then
		return
	end
	local dark = Wanted()
	if not (dark or S.header) then
		return
	end
	local art, tag = Art(frame), frame.Tag
	if art then
		pcall(art.SetDesaturated, art, dark)
		if dark then
			pcall(art.SetVertexColor, art, Tint())
		else
			pcall(art.SetVertexColor, art, 1, 1, 1)
		end
	end
	if Usable(tag) then
		if dark then
			pcall(tag.SetTextColor, tag, Crimson())
		else
			pcall(tag.SetTextColor, tag, K.BLUE_TAG[1], K.BLUE_TAG[2], K.BLUE_TAG[3])
		end
		Suffix(tag, dark)
	end
	S.header = dark or nil
end

local function Each(fn)
	return function(...)
		if not ns.IsStopped(KEY) then
			ns.Each(KEY, fn, ...)
		end
	end
end

local function Hook()
	if S.hooked then
		return
	end
	local done = true
	local function follow(name, fn)
		if not S.followed[name] then
			S.followed[name] = ns.FollowGlobal(name, Each(fn)) == true or nil
		end
		done = done and S.followed[name] == true
	end
	follow(K.ROWS, Row)
	for _, name in ipairs(K.INVITES) do
		follow(name, Invite)
	end
	follow(K.HEADER, Header)
	S.hooked = done
end

local function Listed(button)
	if not rows[button] then
		Row(button)
	end
end

function ns.SocialTintSync()
	local dark = Wanted()
	if dark then
		Hook()
	end
	for button, rec in pairs(rows) do
		if not dark and rec.tinted then
			Restore(button, rec)
			rows[button] = nil
		end
	end
	for button in pairs(invites) do
		Invite(button)
	end
	local list = _G.FriendsListFrame
	local box = dark and Usable(list) and list.ScrollBox or nil
	if Usable(box) and type(box.ForEachFrame) == "function" then
		pcall(box.ForEachFrame, box, Listed)
	end
	Header()
	if not dark then
		Tip(nil)
	end
end
