local _, ns = ...

local KEY = "errands"
local Errands = ns.Errands

local function EachPart(method)
	for _, part in ipairs(Errands.parts) do
		if type(part[method]) == "function" then
			Errands.Run(part, part[method])
		end
	end
end

local function Start()
	EachPart("Start")
end

local function Refresh()
	EachPart("Refresh")
end

local function Status()
	local lines = {}
	if not ns.Enabled(KEY) then
		return lines
	end
	for _, part in ipairs(Errands.parts) do
		if type(part.Status) == "function" and not ns.PartStopped(KEY, part.label) then
			local ok, more = pcall(part.Status)
			if ok and type(more) == "table" then
				for _, line in ipairs(more) do
					lines[#lines + 1] = line
				end
			end
		end
	end
	return lines
end

Errands.slash, Errands.help = {}, {}

ns.Register(KEY, {
	label = "Errands",
	counted = false,
	Start = Start,
	Refresh = Refresh,
	Status = Status,
	slash = Errands.slash,
	help = Errands.help,
})

if type(Errands.MerchantJoin) == "function" then
	Errands.MerchantJoin()
end
