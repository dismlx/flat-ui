local _, ns = ...

local KEY, PART = "chat", "proc rate lines"
local IsSecret, Finite = ns.IsSecret, ns.Finite

local P = {
	ROW = "chat.procRates",
	ITEM = 0, MAIN = 16, LINES = 60, MOST = 8,
	TOOLTIPS = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2" },
	COLOUR = { 0.8, 0.8, 0.8 },
	PROC = "Proc", SET = "Set proc", NAMED = "%s proc", PIECES = "(%d) %s", LINE = "%s: %s; %s",
	MINUTE = "%s a minute", OWN_SPEED = "%s, %s a hit at speed %s", MAIN_SPEED = "%s, %s a hit at main-hand speed %s",
	CHANCE = "%s %s", EVERY = "every ", ABOUT = "about %s",
	COOLDOWN = "cooldown %s", NO_COOLDOWN = "no cooldown", SEC = "%s sec", MIN = "%s min",
	SET_LINE = "^(.-)%s*%(%d+/%d+%)$",
	MAGIC = "[%^%$%(%)%%%.%[%]%*%+%-%?]",
}

local added = setmetatable({}, { __mode = "k" })
local run = { reported = false }
local made = {}

local function Index(t, key)
	return t[key]
end

local function Field(t, key)
	if IsSecret(t) or type(t) ~= "table" then
		return nil, IsSecret(t)
	end
	local ok, value = pcall(Index, t, key)
	if ok and not IsSecret(value) then
		return value, false
	end
	return nil, true
end

local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, value = pcall(fn, ...)
	if ok and not IsSecret(value) then
		return value
	end
	return nil
end

local function Text(value)
	if IsSecret(value) or type(value) ~= "string" or value == "" then
		return nil
	end
	return value
end

local function Whole(value)
	if Finite(value) and value > 0 and value == math.floor(value) then
		return value
	end
	return nil
end

local function Clean(value)
	local text = Text(value)
	if not text then
		return nil
	end
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	text = text:match("^%s*(.-)%s*$")
	return text ~= "" and text or nil
end

local function Short(value, places)
	local text = ("%." .. places .. "f"):format(value)
	if text:find(".", 1, true) then
		text = text:gsub("0+$", ""):gsub("%.$", "")
	end
	return text
end

local function Pct(value)
	return Short(math.min(value, 1) * 100, 1) .. "%"
end

local function Sec(value)
	if value >= 60 and value % 60 == 0 then
		return P.MIN:format(Short(value / 60, 1))
	end
	return P.SEC:format(Short(value, 1))
end

local function Ours(tooltip)
	if ns.Forbidden(tooltip) then
		return false
	end
	local known = false
	for _, name in ipairs(P.TOOLTIPS) do
		known = known or rawequal(tooltip, _G[name])
	end
	if not known then
		return false
	end
	local embedded, hidden = Field(tooltip, "IsEmbedded")
	return not hidden and embedded ~= true
end

local function ItemType()
	local types = type(Enum) == "table" and Field(Enum, "TooltipDataType") or nil
	local value = Field(types, "Item")
	return Finite(value) and value or P.ITEM
end

local function LinkOf(data)
	local link = Text(Field(data, "hyperlink"))
	if link and link:find("item:", 1, true) then
		return link
	end
	local guid = Text(Field(data, "guid"))
	link = guid and type(C_Item) == "table" and Text(Ask(Field(C_Item, "GetItemLinkByGUID"), guid)) or nil
	if link and link:find("item:", 1, true) then
		return link
	end
	return nil
end

local function EnchantOf(link)
	local id = link and tonumber(link:match("item:%-?%d+:(%d+)") or "")
	return Whole(id)
end

local function Speeds()
	if made.speed == nil then
		local word = Text(_G.SPEED) or "Speed"
		made.speed = "^" .. (word:gsub(P.MAGIC, "%%%0")) .. "%s*([%d%.,]+)$"
		made.decimal = Text(_G.DECIMAL_SEPERATOR) or "."
	end
	return made.speed
end

local function Number(text)
	if not text then
		return nil
	end
	if made.decimal ~= "." then
		text = text:gsub((made.decimal:gsub(P.MAGIC, "%%%0")), ".")
	end
	local value = tonumber(text)
	return Finite(value) and value > 0 and value or nil
end

local function Read(data, sets)
	local read, hidden = { known = false }, false
	local lines = Field(data, "lines")
	local pattern = Speeds()
	for index = 1, P.LINES do
		local line, withheld = Field(lines, index)
		hidden = hidden or withheld
		if line == nil then
			break
		end
		local leftText, leftHidden = Field(line, "leftText")
		local rightText, rightHidden = Field(line, "rightText")
		hidden = hidden or leftHidden or rightHidden
		read.known = true
		local left, right = Clean(leftText), Clean(rightText)
		if not read.speed then
			read.speed = Number(right and right:match(pattern)) or Number(left and left:match(pattern))
		end
		if left and not read.set then
			local name = left:match(P.SET_LINE)
			read.set = name and type(sets[name]) == "table" and name or nil
		end
	end
	read.known = read.known and not hidden
	return read
end

local function MainSpeed(read)
	if read.main == nil then
		local model = ns.SpellModel
		local state = type(model) == "table" and Ask(Field(model, "State")) or nil
		local speed = Field(Field(Field(state, "weapons"), P.MAIN), "speed")
		read.main = Finite(speed) and speed > 0 and speed or false
	end
	return read.main or nil
end

local function Rate(R, row, read, on)
	local ppm, chance, text = row[1], row[2], nil
	if Finite(ppm) then
		text = P.MINUTE:format(Short(ppm, 2))
		local speed, form = read.speed, P.OWN_SPEED
		if not speed and read.known and not R.OWN[row[4]] then
			speed, form = MainSpeed(read), P.MAIN_SPEED
		end
		if speed then
			text = form:format(text, Pct(ppm * speed / 60), ("%.2f"):format(speed))
		end
	elseif Finite(chance) and chance < 1 then
		text = P.CHANCE:format(Pct(chance), on)
	else
		text = (on:gsub("^an? ", P.EVERY))
	end
	if row[5] == true then
		text = P.ABOUT:format(text)
	end
	return text
end

local function LineOf(R, row, read)
	local on = type(row) == "table" and R.ON[row[4]] or nil
	if type(on) ~= "string" then
		return nil
	end
	local pieces = Whole(row[7])
	local label = type(row[6]) == "string" and P.NAMED:format(row[6]) or (pieces and P.SET or P.PROC)
	if pieces then
		label = P.PIECES:format(pieces, label)
	end
	local icd = row[3]
	local cooldown = Finite(icd) and icd > 0 and P.COOLDOWN:format(Sec(icd)) or P.NO_COOLDOWN
	return P.LINE:format(label, Rate(R, row, read, on), cooldown)
end

local function Collect(data)
	local R = ns.ProcRates
	if type(R) ~= "table" or type(R.ON) ~= "table" or type(R.OWN) ~= "table" or type(R.ITEMS) ~= "table" or type(R.ENCHANTS) ~= "table"
		or type(R.SETS) ~= "table" then
		return nil
	end
	local id, enchant = Whole(Field(data, "id")), EnchantOf(LinkOf(data))
	local read = Read(data, R.SETS)
	local groups = { id and R.ITEMS[id], enchant and R.ENCHANTS[enchant], read.set and R.SETS[read.set] }
	local out = {}
	for index = 1, 3 do
		local rows = groups[index]
		for _, row in ipairs(type(rows) == "table" and rows or {}) do
			local text = #out < P.MOST and LineOf(R, row, read) or nil
			if text then
				out[#out + 1] = text
			end
		end
	end
	return out
end

local function Report(ok, err)
	if ok or err == nil or run.reported then
		return
	end
	run.reported = true
	local found, handler = false, nil
	if type(geterrorhandler) == "function" then
		found, handler = pcall(geterrorhandler)
	end
	if found and type(handler) == "function" then
		pcall(handler, ("Flat UI Chat and tooltips, %s: %s"):format(PART, tostring(err)))
	end
end

local function Work(data, tooltip)
	if not Ours(tooltip) or Field(data, "type") ~= ItemType() then
		return
	end
	local lines = Collect(data)
	if not lines or #lines == 0 then
		return
	end
	local ok, shown = pcall(tooltip.NumLines, tooltip)
	if not ok or not Finite(shown) then
		return
	end
	local record = added[tooltip]
	if record and rawequal(record.data, data) and shown >= record.lines then
		return
	end
	local colour, count = P.COLOUR, 0
	for _, text in ipairs(lines) do
		if not pcall(tooltip.AddLine, tooltip, text, colour[1], colour[2], colour[3]) then
			break
		end
		count = count + 1
	end
	added[tooltip] = { data = data, lines = shown + count }
end

function ns.ProcRateTipLines(tooltip, data)
	if ns.Get(P.ROW) ~= true or not ns.Enabled(KEY) or ns.PartStopped(KEY, PART) then
		return
	end
	if IsSecret(tooltip) or IsSecret(data) or type(data) ~= "table" then
		return
	end
	Report(ns.EachPart(KEY, PART, Work, data, tooltip))
end
