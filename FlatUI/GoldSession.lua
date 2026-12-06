local _, ns = ...

local function Client(name)
	local fn = _G[name]
	if ns.IsSecret(fn) or type(fn) ~= "function" then
		return nil
	end
	return fn
end

local function Ask(fn, ...)
	if not fn then
		return nil
	end
	local ok, value = pcall(fn, ...)
	if ok and not ns.IsSecret(value) then
		return value
	end
	return nil
end

local function Count(value)
	if ns.Finite(value) and value % 1 == 0 and value >= 0 then
		return value
	end
	return nil
end

local function SessionStart(initial)
	local char = ns.Character()
	local money = Count(Ask(Client("GetMoney")))
	if type(char) ~= "table" or not money then
		return
	end
	if (not ns.IsSecret(initial) and initial == true) or not Count(char.sessionMoney) then
		char.sessionMoney = money
		char.sessionStartAt = Count(Ask(Client("time")))
	end
end

function ns.SessionMoney()
	local char = ns.Character()
	local start = type(char) == "table" and Count(char.sessionMoney) or nil
	local money = Count(Ask(Client("GetMoney")))
	if not (start and money) then
		return nil
	end
	local began, now = Count(char.sessionStartAt), Count(Ask(Client("time")))
	return money - start, began and now and now >= began and (now - began) or nil
end

function ns.SessionSince()
	local char = ns.Character()
	local began = type(char) == "table" and Count(char.sessionStartAt) or nil
	local when = began and Client("date")
	if not when then
		return nil
	end
	local ok, parts = pcall(when, "*t", began)
	if not ok or type(parts) ~= "table" or not ns.Finite(parts.hour) or not ns.Finite(parts.min) then
		return nil
	end
	local hour, minute = math.floor(parts.hour) % 24, math.floor(parts.min) % 60
	local cvars = type(C_CVar) == "table" and not ns.IsSecret(C_CVar) and C_CVar or nil
	local military = Ask(cvars and cvars.GetCVarBool or Client("GetCVarBool"), "timeMgrUseMilitaryTime")
	local pattern, fallback, shown = _G.TIMEMANAGER_TICKER_24HOUR, "%02d:%02d", hour
	if military == false then
		shown = hour % 12 == 0 and 12 or hour % 12
		if hour < 12 then
			pattern, fallback = _G.TIME_TWELVEHOURAM, "%d:%02d AM"
		else
			pattern, fallback = _G.TIME_TWELVEHOURPM, "%d:%02d PM"
		end
	end
	if type(pattern) == "string" and not ns.IsSecret(pattern) then
		local okText, text = pcall(string.format, pattern, shown, minute)
		if okText and type(text) == "string" and text ~= "" then
			return text
		end
	end
	return fallback:format(shown, minute)
end

function ns.SessionRestart()
	local char = ns.Character()
	local money, now = Count(Ask(Client("GetMoney"))), Count(Ask(Client("time")))
	if type(char) ~= "table" or not (money and now) then
		return false
	end
	char.sessionMoney, char.sessionStartAt = money, now
	print("Flat UI: the gold count of this session starts again now.")
	local panels = ns.DataPanels
	if type(panels) == "table" and type(panels.Mark) == "function" then
		pcall(panels.Mark, "gold")
	end
	return true
end

do
	local ok, frame = pcall(CreateFrame, "Frame")
	if ok and type(frame) == "table" then
		ns.Own[frame] = true
		pcall(frame.RegisterEvent, frame, "PLAYER_ENTERING_WORLD")
		frame:SetScript("OnEvent", function(_, _, initial)
			local done, err = pcall(SessionStart, initial)
			if not done then
				geterrorhandler()(err)
			end
		end)
	end
end
