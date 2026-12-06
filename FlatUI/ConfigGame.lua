local _, ns = ...

local function Rows()
	local rows = {}
	for _, page in ipairs(ns.PAGES) do
		for _, item in ipairs(page) do
			if item.key and item.cvar and ns.PathInstalled(item.path) then
				rows[#rows + 1] = item
			end
		end
	end
	return rows
end

local function Ask(call, name)
	if type(C_CVar) ~= "table" or type(C_CVar[call]) ~= "function" then
		return nil
	end
	local ok, first, second, third, fourth, fifth, sixth, seventh = pcall(C_CVar[call], name)
	if not ok or ns.IsSecret(first) then
		return nil
	end
	return first, second, third, fourth, fifth, sixth, seventh
end

local function Flag(value)
	if ns.IsSecret(value) or type(value) ~= "boolean" then
		return nil
	end
	return value
end

local function List()
	local lines = {}
	for _, item in ipairs(Rows()) do
		local value, default, _, _, _, secure = Ask("GetCVarInfo", item.cvar)
		secure = Flag(secure)
		if value == nil then
			value = Ask("GetCVar", item.cvar)
			default = Ask("GetCVarDefault", item.cvar)
		end
		if value == nil then
			lines[#lines + 1] = ("%s: not in this client"):format(item.cvar)
		else
			local flag = secure == true and "secure" or (secure == false and "not secure" or "secure unknown")
			lines[#lines + 1] = ("%s: %s, default %s, %s"):format(item.cvar, tostring(value), default ~= nil and tostring(default) or "unknown", flag)
		end
	end
	return lines
end

local marked = {}

local function Check()
	local lines = {}
	for _, item in ipairs(Rows()) do
		local value, _, _, _, locked, secure, readOnly = Ask("GetCVarInfo", item.cvar)
		locked, secure, readOnly = Flag(locked), Flag(secure), Flag(readOnly)
		if value == nil then
			value = Ask("GetCVar", item.cvar)
		end
		if value ~= nil and not (readOnly == true or locked == true) and marked[item.cvar] then
			marked[item.cvar] = nil
			ns.CVarMarkRefused(item.cvar, false)
		end
		if value == nil then
			lines[#lines + 1] = ("%s: not in this client"):format(item.cvar)
		elseif readOnly == true or locked == true then
			marked[item.cvar] = true
			ns.CVarMarkRefused(item.cvar, true)
			lines[#lines + 1] = ("%s: refused (the game keeps it %s)"):format(item.cvar, readOnly == true and "read-only" or "locked")
		elseif ns.CVarRefused(item.cvar) then
			lines[#lines + 1] = ("%s: refused (the game kept its own value at the last reload)"):format(item.cvar)
		elseif secure == true then
			lines[#lines + 1] = ("%s: secure, so the game may refuse a change at the next reload"):format(item.cvar)
		elseif secure == false then
			lines[#lines + 1] = ("%s: not secure, so the game takes a change at the next reload"):format(item.cvar)
		else
			lines[#lines + 1] = ("%s: the game does not say whether it is secure, so it may refuse a change at the next reload"):format(item.cvar)
		end
	end
	return lines
end

function ns.CVarCommand(rest)
	local word = (rest or ""):lower()
	local lines
	if word == "" then
		lines = List()
	elseif word == "check" then
		lines = Check()
	else
		lines = { "/flatui cvar lists each game setting row. /flatui cvar check says which ones the game takes at the next reload, and changes nothing." }
	end
	for _, line in ipairs(lines) do
		print(line)
	end
end

function ns.GameSettingsStatus()
	local rows = Rows()
	if #rows == 0 then
		return nil
	end
	if type(C_CVar) ~= "table" or type(C_CVar.SetCVar) ~= "function" then
		return { "Game settings: off, this client has no SetCVar" }
	end
	local open, kept = 0, {}
	for _, item in ipairs(rows) do
		if ns.RowShown(item.path) then
			if ns.CVarRefused(item.cvar) then
				kept[#kept + 1] = item.label
			else
				open = open + 1
			end
		end
	end
	local lines = { ("Game settings: %d of %d rows not turned down so far"):format(open, open + #kept) }
	if #kept > 0 then
		lines[#lines + 1] = "Game settings: the game kept " .. table.concat(kept, ", ")
	end
	return lines
end
