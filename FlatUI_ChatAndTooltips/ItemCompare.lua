local _, ns = ...

local KEY = "chat"

ns.AddStatus(KEY, function()
	local result, wanted, now = ns.ItemCompareState()
	if not wanted or now == nil then
		return {}
	end
	if result == "later" then
		return { "Compare items: only while holding Shift, from the next reload." }
	elseif result == "refused" then
		return { "Compare items: the game kept comparing without Shift." }
	end
	return { "Compare items: only while holding Shift." }
end)
