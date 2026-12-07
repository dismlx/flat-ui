local _, ns = ...
if type(FlatUI) == "table" and ns ~= FlatUI then
	setmetatable(ns, { __index = FlatUI, __newindex = FlatUI })
end
