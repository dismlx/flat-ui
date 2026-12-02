local _, ns = ...

local M = {}
ns.Motion = M

M.PATH = "general.motion"
M.TIME = { quick = 0.12, normal = 0.2, slow = 0.35, leave = 0.25, breath = 1.8, heart = 0.9 }
M.CALM = { time = 1.25, amount = 0.5 }

local PI = math.pi

local function Clamp01(t)
	if t < 0 then
		return 0
	elseif t > 1 then
		return 1
	end
	return t
end

M.Ease = {
	linear = function(t)
		return t
	end,
	outQuad = function(t)
		return 1 - (1 - t) * (1 - t)
	end,
	outCubic = function(t)
		local u = 1 - t
		return 1 - u * u * u
	end,
	inOutSine = function(t)
		return 0.5 - math.cos(PI * t) / 2
	end,
	inOutCubic = function(t)
		if t < 0.5 then
			return 4 * t * t * t
		end
		local u = -2 * t + 2
		return 1 - u * u * u / 2
	end,
	outBack = function(t)
		local c1 = 1.70158
		local c3 = c1 + 1
		local u = t - 1
		return 1 + c3 * u * u * u + c1 * u * u
	end,
}

function M.Level()
	local level = type(ns.Get) == "function" and ns.Get(M.PATH) or nil
	if level == "calm" or level == "off" then
		return level
	end
	return "full"
end

function M.Off()
	return M.Level() == "off"
end

function M.Time(seconds)
	if not ns.Finite(seconds) or seconds <= 0 or M.Off() then
		return 0
	end
	if M.Level() == "calm" then
		return seconds * M.CALM.time
	end
	return seconds
end

function M.Amount(amount)
	if not ns.Finite(amount) then
		return 0
	end
	local level = M.Level()
	if level == "off" then
		return 0
	elseif level == "calm" then
		return amount * M.CALM.amount
	end
	return amount
end

function M.Curve(name)
	if M.Level() == "calm" and name == "outBack" then
		name = "outCubic"
	end
	return M.Ease[name] or M.Ease.outCubic
end

local tweens = {}
local count = 0
local driver

local function Key(object, channel)
	local list = tweens[object]
	return list and list[channel]
end

local function Remove(object, channel)
	local list = tweens[object]
	if list and list[channel] then
		list[channel] = nil
		count = count - 1
		if next(list) == nil then
			tweens[object] = nil
		end
	end
end

local function Read(object, channel)
	local live = Key(object, channel)
	if live then
		return live.value
	end
	local getter = channel == "alpha" and "GetAlpha" or channel == "scale" and "GetScale" or nil
	local fn = getter and type(object) == "table" and object[getter]
	if type(fn) == "function" then
		local ok, value = pcall(fn, object)
		if ok and not ns.IsSecret(value) and ns.Finite(value) then
			return value
		end
	end
	return nil
end

local function Setter(object, channel)
	if channel == "alpha" then
		return function(value)
			pcall(object.SetAlpha, object, value)
		end
	elseif channel == "scale" then
		return function(value)
			local fn = object.SetScale
			if type(fn) == "function" then
				pcall(fn, object, math.max(0.01, value))
			end
		end
	end
	return nil
end

local function Step(tween, elapsed)
	tween.clock = tween.clock + elapsed
	local t = tween.length > 0 and Clamp01(tween.clock / tween.length) or 1
	if tween.loop then
		local phase = (tween.clock % tween.length) / tween.length
		local wave = 0.5 - math.cos(2 * PI * phase) / 2
		tween.value = tween.from + (tween.to - tween.from) * wave
		tween.apply(tween.value)
		return false
	end
	tween.value = tween.from + (tween.to - tween.from) * tween.ease(t)
	tween.apply(tween.value)
	return t >= 1
end

local function Tick(_, elapsed)
	elapsed = ns.Finite(elapsed) and elapsed or 0
	local finished = {}
	for object, list in pairs(tweens) do
		for channel, tween in pairs(list) do
			local ok, over = pcall(Step, tween, elapsed)
			if not ok or over then
				finished[#finished + 1] = { object, channel, tween }
			end
		end
	end
	for _, item in ipairs(finished) do
		local object, channel, tween = item[1], item[2], item[3]
		if Key(object, channel) == tween then
			Remove(object, channel)
			if tween.done then
				pcall(tween.done)
			end
		end
	end
	if count <= 0 and driver then
		count = 0
		driver:Hide()
	end
end

local function Drive()
	if not driver then
		driver = CreateFrame("Frame")
		ns.Own[driver] = true
		driver:SetScript("OnUpdate", Tick)
	end
	driver:Show()
end

function M.Stop(object, channel, finish)
	local tween = Key(object, channel)
	if not tween then
		return false
	end
	Remove(object, channel)
	if finish then
		pcall(tween.apply, tween.loop and tween.rest or tween.to)
	end
	return true
end

function M.Active(object, channel)
	return Key(object, channel) ~= nil
end

function M.Value(object, channel)
	return Read(object, channel)
end

function M.To(object, channel, to, seconds, ease, apply, done, start)
	if object == nil or not ns.Finite(to) then
		return nil
	end
	apply = apply or Setter(object, channel)
	if type(apply) ~= "function" then
		return nil
	end
	local length = M.Time(seconds)
	local from = Read(object, channel)
	if from == nil and ns.Finite(start) then
		from = start
	end
	M.Stop(object, channel)
	if length <= 0 or from == nil or from == to then
		pcall(apply, to)
		if done then
			pcall(done)
		end
		return nil
	end
	local tween = { from = from, to = to, value = from, clock = 0, length = length, ease = M.Curve(ease or "outCubic"), apply = apply, done = done }
	tweens[object] = tweens[object] or {}
	tweens[object][channel] = tween
	count = count + 1
	Drive()
	return tween
end

function M.Set(object, channel, value, apply)
	M.Stop(object, channel)
	apply = apply or Setter(object, channel)
	if type(apply) == "function" then
		pcall(apply, value)
	end
end

function M.Fade(region, to, seconds, done)
	return M.To(region, "alpha", to, seconds or M.TIME.normal, to > 0 and "outCubic" or "inOutSine", nil, done)
end

function M.Pop(region, peak, seconds)
	local lift = M.Amount((peak or 1.3) - 1)
	if lift <= 0 then
		M.Set(region, "scale", 1)
		return nil
	end
	M.Set(region, "scale", 1 + lift)
	return M.To(region, "scale", 1, seconds or M.TIME.slow, "outBack")
end

function M.Flash(region, peak, rise, fall, done)
	peak = peak or 1
	if M.Off() then
		M.Set(region, "alpha", 0)
		if done then
			pcall(done)
		end
		return nil
	end
	return M.To(region, "alpha", peak, rise or M.TIME.quick * 0.6, "outQuad", nil, function()
		M.To(region, "alpha", 0, fall or M.TIME.slow * 1.4, "inOutSine", nil, done)
	end)
end

function M.Breathe(object, channel, low, high, period, apply, rest)
	apply = apply or Setter(object, channel)
	if type(apply) ~= "function" then
		return nil
	end
	M.Stop(object, channel)
	if M.Off() then
		pcall(apply, rest or high)
		return nil
	end
	local depth = M.Amount(high - low)
	local base = period or M.TIME.breath
	local tween = { from = high - depth, to = high, value = high - depth, clock = 0, length = M.Time(base), base = base, low = low, high = high, apply = apply, loop = true,
		rest = rest or high }
	if tween.length <= 0 then
		pcall(apply, tween.rest)
		return nil
	end
	tweens[object] = tweens[object] or {}
	tweens[object][channel] = tween
	count = count + 1
	Drive()
	return tween
end

function M.Glide(object, key, to, seconds, apply)
	return M.To(object, key, to, seconds or M.TIME.normal, "outCubic", apply)
end

function M.Count()
	return count
end

function ns.MotionChanged()
	for object, list in pairs(tweens) do
		for channel, tween in pairs(list) do
			if M.Off() then
				M.Stop(object, channel, true)
			elseif tween.loop then
				tween.length = M.Time(tween.base)
				tween.from = tween.high - M.Amount(tween.high - tween.low)
			end
		end
	end
end

function M.Smooth(anim, smoothing)
	if type(anim) == "table" and type(anim.SetSmoothing) == "function" then
		pcall(anim.SetSmoothing, anim, smoothing or "OUT")
	end
	return anim
end

function M.Play(group)
	if type(group) ~= "table" then
		return false
	end
	if M.Off() then
		pcall(group.Stop, group)
		return false
	end
	if type(group.SetAnimationSpeedMultiplier) == "function" then
		pcall(group.SetAnimationSpeedMultiplier, group, M.Level() == "calm" and 1 / M.CALM.time or 1)
	end
	pcall(group.Stop, group)
	pcall(group.Play, group)
	return true
end
