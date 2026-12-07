local _, ns = ...

local KEY = "sparkles"
local Sparkle, Stars = ns.SparkleChanged, ns.SelfSparkleChanged
local took

function ns.SparkleChanged(path)
	took = ns.Enabled(KEY)
	Sparkle(path)
end

function ns.SelfSparkleChanged(path)
	took = ns.Enabled(KEY)
	Stars(path)
end

local function Switch()
	if took ~= nil and took ~= ns.Enabled(KEY) then
		ns.SparkleChanged("general.questSparkle")
		ns.SelfSparkleChanged("general.selfSparkle")
	end
end

ns.Register(KEY, {
	label = "Sparkles",
	counted = false,
	Start = Switch,
	Refresh = Switch,
})
