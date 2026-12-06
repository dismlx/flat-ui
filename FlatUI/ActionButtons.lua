local _, ns = ...

function ns.ButtonAction(button)
	local action, own = nil, false
	if type(button) == "table" and not ns.IsSecret(button) and type(ns.OwnBar) == "function" then
		local ok, bar = pcall(ns.OwnBar, button)
		own = ok and type(bar) == "number" and not ns.IsSecret(bar)
	end
	if own and type(ns.OwnSlot) == "function" then
		local ok, slot = pcall(ns.OwnSlot, button)
		action = ok and slot or nil
	else
		action = button.action
	end
	if type(action) ~= "number" or ns.IsSecret(action) or type(GetActionInfo) ~= "function" then
		return nil
	end
	local ok, kind, id, sub = pcall(GetActionInfo, action)
	if not ok or ns.IsSecret(kind) or ns.IsSecret(id) or ns.IsSecret(sub) or type(id) ~= "number" then
		return nil
	end
	if kind == "item" then
		return "item", id
	end
	if (kind == "spell" or (kind == "macro" and sub == "spell")) and C_Spell and C_Spell.GetSpellName then
		local named, name = pcall(C_Spell.GetSpellName, id)
		if not named or ns.IsSecret(name) or type(name) ~= "string" then
			return nil
		end
		return "spell", id, name
	end
	return nil
end

do
	local MODS = { "ALT", "CTRL", "META", "SHIFT" }
	local shortWords
	local function Words()
		if shortWords ~= nil then
			return shortWords
		end
		local map = {}
		local function Add(name, to)
			local word = _G[name]
			if type(word) == "string" and not ns.IsSecret(word) and word ~= "" then
				map[word] = to
			end
		end
		for n = 1, 31 do
			Add("KEY_BUTTON" .. n, "M" .. n)
		end
		for n = 0, 9 do
			Add("KEY_NUMPAD" .. n, "N" .. n)
		end
		Add("KEY_MOUSEWHEELUP", "WU")
		Add("KEY_MOUSEWHEELDOWN", "WD")
		Add("KEY_NUMPADPLUS", "N+")
		Add("KEY_NUMPADMINUS", "N-")
		Add("KEY_NUMPADMULTIPLY", "N*")
		Add("KEY_NUMPADDIVIDE", "N/")
		Add("KEY_NUMPADDECIMAL", "N.")
		Add("KEY_PAGEUP", "PU")
		Add("KEY_PAGEDOWN", "PD")
		Add("KEY_SPACE", "Sp")
		Add("KEY_BACKSPACE", "Bs")
		Add("KEY_DELETE", "Del")
		Add("KEY_INSERT", "Ins")
		Add("KEY_HOME", "Hm")
		Add("KEY_UP", "Up")
		Add("KEY_DOWN", "Dn")
		Add("KEY_LEFT", "Lt")
		Add("KEY_RIGHT", "Rt")
		Add("KEY_NUMLOCK", "NL")
		Add("KEY_ESCAPE", "Esc")
		Add("KEY_ENTER", "Ent")
		if next(map) ~= nil then
			shortWords = map
		end
		return map
	end

	function ns.HotkeyText(text, button)
		if type(text) ~= "string" or ns.IsSecret(text) then
			return text
		end
		if button ~= nil and not (ns.Enabled("actionbars") == true and ns.Get("actionbars.hotkeyText") == "short" and type(ns.ButtonIsOn) == "function"
			and ns.ButtonIsOn(button) == true) then
			return text
		end
		local words = Words()
		local prefix, rest = "", text
		local found = true
		while found do
			found = false
			for _, mod in ipairs(MODS) do
				local abbr = _G[mod .. "_KEY_TEXT_ABBR"]
				if type(abbr) == "string" and not ns.IsSecret(abbr) and abbr ~= "" then
					local head = abbr .. "-"
					if rest:sub(1, #head) == head and #rest > #head then
						prefix, rest, found = prefix .. head, rest:sub(#head + 1), true
						break
					end
				end
			end
		end
		return prefix .. (words[rest] or rest)
	end
end
