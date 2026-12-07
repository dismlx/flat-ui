local _, ns = ...

local MAX_ID = 2147483647
local IMPORT_FIRST = { false, 61, 49, 25, 37, 145, 157, 169 }
local MAX_PAGE = 15

local IsSecret = ns.IsSecret

local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, answer = pcall(fn, ...)
	if ok and not IsSecret(answer) then
		return answer
	end
	return nil
end

local function Plain(value, kind)
	return not IsSecret(value) and type(value) == kind
end

local function Whole(value)
	return Plain(value, "number") and value > 0 and value <= MAX_ID and value == math.floor(value)
end

local function SpellName(spellID)
	local name = Ask(C_Spell and C_Spell.GetSpellName, spellID)
	if Plain(name, "string") and name ~= "" then
		return name
	end
	return nil
end

local function Name(spellID)
	return SpellName(spellID) or ("Spell " .. spellID)
end

local function PetBank()
	local banks = type(Enum) == "table" and Enum.SpellBookSpellBank or nil
	local value = type(banks) == "table" and banks.Pet or nil
	return Plain(value, "number") and value or 1
end

local function Known(spellID)
	local book = C_SpellBook
	if book then
		for _, call in ipairs({ "IsSpellKnownOrInSpellBook", "IsSpellKnown" }) do
			local known = Ask(book[call], spellID)
			if type(known) == "boolean" then
				return known or Ask(book[call], spellID, PetBank()) == true
			end
		end
	end
	return true
end

function ns.SpellKnown(id)
	return Whole(id) and Known(id)
end

local function SpellBook()
	local book = C_SpellBook
	if book and book.GetNumSpellBookSkillLines and book.GetSpellBookSkillLineInfo and book.GetSpellBookItemInfo
		and Enum and Enum.SpellBookSpellBank and Enum.SpellBookItemType then
		return book
	end
	return nil
end

local function WalkBook(book, visit)
	local bank, spellType = Enum.SpellBookSpellBank.Player, Enum.SpellBookItemType.Spell
	local lines = Ask(book.GetNumSpellBookSkillLines)
	for line = 1, Plain(lines, "number") and lines or 0 do
		local skill = Ask(book.GetSpellBookSkillLineInfo, line)
		if type(skill) == "table" and skill.shouldHide ~= true and skill.offSpecID == nil
			and Plain(skill.itemIndexOffset, "number") and Plain(skill.numSpellBookItems, "number") then
			for slot = skill.itemIndexOffset + 1, skill.itemIndexOffset + skill.numSpellBookItems do
				local item = Ask(book.GetSpellBookItemInfo, slot, bank)
				if type(item) == "table" and item.itemType == spellType and item.isPassive ~= true and item.isOffSpec ~= true then
					local id = item.spellID or item.actionID
					if Whole(id) then
						visit(slot, id, item, bank)
					end
				end
			end
		end
	end
end

function ns.SpellRanks(name)
	local ids, book = {}, SpellBook()
	if book then
		WalkBook(book, function(_, id)
			if SpellName(id) == name then
				ids[#ids + 1] = id
			end
		end)
	end
	return ids
end

local function Distinguish(rows)
	local seen = {}
	for _, row in ipairs(rows) do
		seen[row[2]] = (seen[row[2]] or 0) + 1
	end
	for _, row in ipairs(rows) do
		if seen[row[2]] > 1 then
			local subtext = Ask(C_Spell and C_Spell.GetSpellSubtext, row[1])
			if Plain(subtext, "string") and subtext ~= "" then
				row[2] = row[2] .. " (" .. subtext .. ")"
			end
		end
	end
end

function ns.SpellBookList(keep)
	local rows = {}
	local book = SpellBook()
	if not book then
		return rows
	end
	local bank, spellType = Enum.SpellBookSpellBank.Player, Enum.SpellBookItemType.Spell
	local listed = {}
	local lines = Ask(book.GetNumSpellBookSkillLines)
	for line = 1, Plain(lines, "number") and lines or 0 do
		local skill = Ask(book.GetSpellBookSkillLineInfo, line)
		if type(skill) == "table" and skill.shouldHide ~= true and skill.offSpecID == nil
			and Plain(skill.itemIndexOffset, "number") and Plain(skill.numSpellBookItems, "number") then
			for slot = skill.itemIndexOffset + 1, skill.itemIndexOffset + skill.numSpellBookItems do
				local item = Ask(book.GetSpellBookItemInfo, slot, bank)
				if type(item) == "table" and item.itemType == spellType and item.isPassive ~= true and item.isOffSpec ~= true then
					local id = item.spellID or item.actionID
					if Whole(id) and not listed[id] and Ask(book.IsSpellBookItemLowRank, slot, bank) ~= true then
						local label = Plain(item.name, "string") and item.name ~= "" and item.name or Name(id)
						if type(keep) ~= "function" or keep(id, label) then
							listed[id] = true
							rows[#rows + 1] = { id, label }
						end
					end
				end
			end
		end
	end
	table.sort(rows, function(a, b)
		local first, second = a[2]:lower(), b[2]:lower()
		if first ~= second then
			return first < second
		end
		return a[1] < b[1]
	end)
	Distinguish(rows)
	return rows
end

local function MainPage()
	local bars = type(C_ActionBar) == "table" and C_ActionBar or {}
	local page = Ask(bars.GetActionBarPage)
	if page == 1 and Ask(bars.HasBonusActionBar) == true then
		page = Ask(bars.GetBonusBarIndex)
	end
	if Whole(page) and page <= MAX_PAGE then
		return page
	end
	return 1
end

local function SlotAction(slot)
	local ok, kind, id, sub = pcall(GetActionInfo, slot)
	if not ok or IsSecret(kind) or IsSecret(id) or IsSecret(sub) or kind == nil then
		return nil
	end
	if kind == "macro" then
		if sub == "spell" then
			return "spell", id
		end
		local spell = (sub == nil or sub == "") and Plain(id, "number") and Ask(GetMacroSpell, id) or nil
		if Whole(spell) then
			return "spell", spell
		end
	end
	return kind, id
end

function ns.ActionSpell(slot)
	if not Whole(slot) then
		return nil
	end
	local kind, id = SlotAction(slot)
	if kind == "spell" and Whole(id) then
		return id
	end
	return nil
end

function ns.BarSpells(bar)
	local spells, others = {}, 0
	if not (Whole(bar) and bar <= #IMPORT_FIRST) or type(GetActionInfo) ~= "function" then
		return spells, others
	end
	local first = bar == 1 and (MainPage() - 1) * 12 + 1 or IMPORT_FIRST[bar]
	local seen = {}
	for slot = first, first + 11 do
		local kind, id = SlotAction(slot)
		if kind == "spell" and Whole(id) then
			if not seen[id] then
				seen[id] = true
				spells[#spells + 1] = id
			end
		elseif kind ~= nil then
			others = others + 1
		end
	end
	return spells, others
end

ns.SpellBookKit = { Known = Known, SpellBook = SpellBook, Walk = WalkBook, Distinguish = Distinguish, MainPage = MainPage, SlotAction = SlotAction,
	IMPORT_FIRST = IMPORT_FIRST }
