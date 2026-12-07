local _, ns = ...

if type(ns.PlateExtra) == "table" and type(ns.PlateExtra.refresh) == "table" and type(ns.InterruptSync) == "function" then
	ns.PlateExtra.refresh[#ns.PlateExtra.refresh + 1] = ns.InterruptSync
end

if type(ns.InterruptStatusLines) == "function" then
	ns.AddStatus("castbars", ns.InterruptStatusLines)
end
