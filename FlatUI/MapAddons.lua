local _, ns = ...

local PREFIX = "LibDBIcon10_"
local LOOK_AGAIN = 1
local cache = { found = nil, foundAt = nil }

local function Num(value)
	return type(value) == "number" and not ns.IsSecret(value) and value == value
end

local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b, c, d, e = pcall(fn, ...)
	if not ok or ns.IsSecret(a) or ns.IsSecret(b) or ns.IsSecret(c) or ns.IsSecret(d) or ns.IsSecret(e) then
		return nil
	end
	return a, b, c, d, e
end

local function Map()
	local map = Minimap
	if type(map) ~= "table" or ns.IsSecret(map) or ns.Forbidden(map) then
		return nil
	end
	return map
end

local function Scan(map)
	local list = { pcall(map.GetChildren, map) }
	if not list[1] then
		return nil
	end
	local out = {}
	for i = 2, #list do
		local child = list[i]
		if ns.IsSecret(child) then
			return nil
		end
		if type(child) == "table" and not ns.Forbidden(child) then
			local name = Ask(child.GetName, child)
			if type(name) == "string" and name:sub(1, #PREFIX) == PREFIX and #name > #PREFIX and Ask(child.IsProtected, child) == false
				and Ask(child.IsShown, child) == true then
				out[#out + 1] = { name = name, frame = child }
			end
		end
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out
end

local function Now()
	local ok, now = pcall(GetTime)
	return ok and Num(now) and now or nil
end

local function Fresh(map)
	local all = Scan(map)
	if all then
		cache.found, cache.foundAt = all, Now()
	end
	return all
end

function ns.MapAddonScan(map)
	return Scan(map)
end

function ns.MapAddonFresh(map)
	return Fresh(map)
end

function ns.MapAddonButtons()
	local now = Now()
	if cache.found and now and cache.foundAt and now >= cache.foundAt and now - cache.foundAt < LOOK_AGAIN then
		return cache.found
	end
	local map = Map()
	local all = map and Scan(map) or nil
	cache.found, cache.foundAt = all or {}, now
	return cache.found
end
