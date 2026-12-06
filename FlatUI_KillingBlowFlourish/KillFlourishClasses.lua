local _, ns = ...

local A = ns.KillFlourishArt
local Step, K = A.Step, A.K
local MOVE, ARRIVE, TOP = { unit = "p" }, { unit = "p", arrive = true }, { origin = "TOP" }

local function G(...)
	return { set = "start", steps = { ... } }
end

local function Face(def)
	def.unit, def.at = "p", "face"
	return def
end

local function Polar(r, degrees)
	local a = math.rad(degrees)
	return r * math.cos(a), r * math.sin(a)
end

local function Grit(id, angle, x, y, turn)
	return Face({ id = id, file = K.SHARD, layer = "OVERLAY", sub = 1, blend = "ADD", role = "tip", size = 0.24, angle = angle, only = "target", lean = true, tilt = true,
		groups = {
			G(Step("move", x, y, 0.12, 0.45, 1, "OUT", MOVE)),
			G(Step("alpha", 0, 1, 0.12, 0.14, 1), Step("alpha", 1, 0, 0.24, 0.45, 2, "IN")),
			G(Step("turn", turn, turn, 0.12, 0.45, 1, "OUT")),
		} })
end

A.CHOREO.WARRIOR = { name = "execute", hit = 0.10, ends = 1.00, pieces = {
	A.Hush(0.55, 0.90),
	Face({ id = "smear", file = K.SLASH, layer = "ARTWORK", sub = 1, blend = "ADD", role = "deep", size = 2.0, angle = -14, glow = true, lean = true, tilt = true,
		still = { 0.5, 1, -40 }, groups = {
			G(Step("alpha", 0, 0.6, 0.06, 0.10, 1, "OUT"), Step("alpha", 0.6, 0, 0.14, 0.42, 2, "IN")),
			G(Step("turn", -26, -26, 0.06, 0.16, 1, "OUT")),
		} }),
	Face({ id = "blade", file = K.SLASH, layer = "ARTWORK", sub = 2, blend = "ADD", role = "tip", size = 1.7, angle = -14, lean = true, tilt = true,
		still = { 1, 1, -40 }, groups = {
			G(Step("alpha", 0, 1, 0.06, 0.09, 1, "OUT"), Step("alpha", 1, 0, 0.18, 0.46, 2, "IN")),
			G(Step("turn", -26, -26, 0.06, 0.16, 1, "OUT")),
			G(Step("scale", 0.85, 1.05, 0.06, 0.16, 1, "OUT")),
		} }),
	Face({ id = "impact", file = K.GLOW, layer = "ARTWORK", sub = 0, blend = "ADD", role = "main", size = 1.3, glow = true, still = { 0.5 }, groups = {
		G(Step("alpha", 0, 0.9, 0.10, 0.13, 1, "OUT"), Step("alpha", 0.9, 0, 0.18, 0.55, 2, "IN")),
		G(Step("scale", 0.7, 1.15, 0.10, 0.40, 1, "OUT")),
	} }),
	Face({ id = "quake", file = K.RING, layer = "ARTWORK", sub = 1, blend = "ADD", role = "main", width = 2.0, height = 0.7, off = { 0, -0.30 }, glow = true, plain = true,
		still = { 0.6, 0.8 }, groups = {
			G(Step("scale", 0.45, 1, 0.12, 0.62, 1, "OUT")),
			G(Step("alpha", 0, 0.9, 0.12, 0.15, 1), Step("alpha", 0.9, 0, 0.15, 0.62, 2, "IN")),
		} }),
	Face({ id = "quake2", file = K.RING, layer = "ARTWORK", sub = 1, blend = "ADD", role = "deep", width = 2.0, height = 0.7, off = { 0, -0.30 }, glow = true, plain = true,
		only = "target", elite = true, groups = {
			G(Step("scale", 0.45, 1.12, 0.22, 0.72, 1, "OUT")),
			G(Step("alpha", 0, 0.7, 0.22, 0.25, 1), Step("alpha", 0.7, 0, 0.25, 0.72, 2, "IN")),
		} }),
	Grit("grit1", -11, 0.62, -0.12, 90),
	Grit("grit2", 184, -0.55, -0.04, -90),
	Grit("grit3", -50, 0.34, -0.40, 90),
} }

A.CHOREO.PALADIN = { name = "judgement", hit = 0.10, ends = 1.00, pieces = {
	A.Hush(0.60, 0.95),
	Face({ id = "pillar", file = K.GLOW, layer = "ARTWORK", sub = 1, blend = "ADD", role = "glow", width = 0.42, height = 1.1, off = { 0, 0.42 }, glow = true, still = { 0.7 },
		groups = {
			G(Step("scaley", 0.1, 1, 0.02, 0.10, 1, "OUT", TOP), Step("scalex", 1, 0.4, 0.12, 0.45, 2, "IN")),
			G(Step("alpha", 0, 1, 0.02, 0.06, 1), Step("alpha", 1, 0, 0.16, 0.50, 2, "IN")),
		} }),
	Face({ id = "core", file = K.GLOW, layer = "ARTWORK", sub = 2, blend = "ADD", role = "spark", width = 0.16, height = 1.1, off = { 0, 0.42 }, glow = true, still = { 0.8 },
		groups = {
			G(Step("scaley", 0.1, 1, 0.03, 0.10, 1, "OUT", TOP)),
			G(Step("alpha", 0, 1, 0.03, 0.07, 1), Step("alpha", 1, 0, 0.12, 0.32, 2, "IN")),
		} }),
	Face({ id = "flash", file = K.GLOW, layer = "ARTWORK", sub = 0, blend = "ADD", role = "main", size = 1.2, glow = true, still = { 0.4 }, groups = {
		G(Step("alpha", 0, 0.8, 0.10, 0.14, 1, "OUT"), Step("alpha", 0.8, 0, 0.18, 0.50, 2, "IN")),
		G(Step("scale", 0.8, 1.1, 0.10, 0.40, 1, "OUT")),
	} }),
	Face({ id = "cross", file = K.STAR, layer = "OVERLAY", sub = 2, blend = "ADD", role = "spark", size = 1.5, off = { 0, 0.05 }, still = { 0.9 }, groups = {
		G(Step("scale", 0.4, 1, 0.10, 0.20, 1, "OUT")),
		G(Step("alpha", 0, 1, 0.10, 0.12, 1), Step("alpha", 1, 0, 0.30, 0.60, 2, "IN")),
	} }),
	Face({ id = "seal", file = K.RINGFINE, layer = "ARTWORK", sub = 2, blend = "ADD", role = "main", width = 1.7, height = 0.7, off = { 0, -0.32 }, glow = true, plain = true,
		still = { 0.8 }, groups = {
			G(Step("scale", 1.25, 1, 0.12, 0.30, 1, "OUT")),
			G(Step("alpha", 0, 0.9, 0.12, 0.16, 1), Step("alpha", 0.9, 0, 0.60, 0.95, 2, "IN")),
		} }),
	Face({ id = "seal2", file = K.RINGFINE, layer = "ARTWORK", sub = 2, blend = "ADD", role = "tip", width = 1.15, height = 0.45, off = { 0, -0.32 }, glow = true, plain = true,
		only = "target", elite = true, groups = {
			G(Step("scale", 1.3, 1, 0.18, 0.36, 1, "OUT")),
			G(Step("alpha", 0, 0.7, 0.18, 0.22, 1), Step("alpha", 0.7, 0, 0.62, 0.95, 2, "IN")),
		} }),
} }

local function Tick(id, width, height, x, y, ux, uy)
	return Face({ id = id, file = K.WHITE, layer = "ARTWORK", sub = 3, blend = "ADD", role = "tip", width = width, height = height, off = { x, y }, still = { 1 }, groups = {
		G(Step("move", 0.20 * ux, 0.20 * uy, 0.00, 0.12, 1, "OUT", ARRIVE), Step("move", 0.05 * ux, 0.05 * uy, 0.14, 0.20, 2, "OUT", ARRIVE)),
		G(Step("alpha", 0, 1, 0.00, 0.06, 1), Step("alpha", 1, 0, 0.45, 0.85, 2, "IN")),
	} })
end

A.CHOREO.HUNTER = { name = "marked shot", hit = 0.12, ends = 1.00, pieces = {
	A.Hush(0.60, 0.95),
	Face({ id = "thud", file = K.GLOW, layer = "ARTWORK", sub = 0, blend = "ADD", role = "main", size = 1.0, glow = true, still = { 0.4 }, groups = {
		G(Step("alpha", 0, 0.9, 0.12, 0.15, 1, "OUT"), Step("alpha", 0.9, 0, 0.18, 0.50, 2, "IN")),
		G(Step("scale", 0.6, 1.1, 0.12, 0.40, 1, "OUT")),
	} }),
	Face({ id = "mark", file = K.RINGFINE, layer = "ARTWORK", sub = 2, blend = "ADD", role = "main", size = 1.25, glow = true, still = { 0.9, 0.85 }, groups = {
		G(Step("scale", 1.5, 1, 0.00, 0.12, 1, "OUT"), Step("scale", 1, 0.85, 0.14, 0.20, 2, "OUT")),
		G(Step("alpha", 0, 0.9, 0.00, 0.06, 1), Step("alpha", 0.9, 0, 0.45, 0.85, 2, "IN")),
	} }),
	Face({ id = "mark2", file = K.RINGFINE, layer = "ARTWORK", sub = 2, blend = "ADD", role = "deep", size = 1.6, glow = true, only = "target", elite = true, groups = {
		G(Step("scale", 1.3, 1, 0.04, 0.16, 1, "OUT")),
		G(Step("alpha", 0, 0.7, 0.04, 0.10, 1), Step("alpha", 0.7, 0, 0.45, 0.85, 2, "IN")),
	} }),
	Tick("tickN", 0.06, 0.24, 0, 0.80, 0, -1),
	Tick("tickS", 0.06, 0.24, 0, -0.80, 0, 1),
	Tick("tickE", 0.24, 0.06, 0.80, 0, -1, 0),
	Tick("tickW", 0.24, 0.06, -0.80, 0, 1, 0),
	Face({ id = "streak", file = K.GLOW, layer = "ARTWORK", sub = 2, blend = "ADD", role = "glow", width = 1.2, height = 0.12, off = { -1.05, 0 }, glow = true, lean = true,
		groups = {
			G(Step("move", 0.75, 0, 0.00, 0.12, 1, nil, MOVE)),
			G(Step("alpha", 0, 0.8, 0.00, 0.03, 1), Step("alpha", 0.8, 0, 0.12, 0.24, 2, "IN")),
		} }),
	Face({ id = "arrow", file = K.ARROW, layer = "OVERLAY", sub = 2, blend = "BLEND", role = "tip", width = 1.0, height = 0.25, off = { -1.30, 0 }, lean = true, still = { 1 },
		groups = {
			G(Step("move", 0.90, 0, 0.00, 0.12, 1, nil, ARRIVE), Step("move", -0.04, 0, 0.12, 0.16, 2, "OUT", ARRIVE)),
			G(Step("alpha", 0, 1, 0.00, 0.03, 1), Step("alpha", 1, 0, 0.50, 0.80, 2, "IN")),
		} }),
	Face({ id = "glint", file = K.STAR, layer = "OVERLAY", sub = 3, blend = "ADD", role = "spark", size = 0.7, angle = 45, groups = {
		G(Step("scale", 0.5, 1.1, 0.12, 0.20, 1, "OUT")),
		G(Step("alpha", 0, 1, 0.12, 0.13, 1), Step("alpha", 1, 0, 0.16, 0.36, 2, "IN")),
		G(Step("turn", 30, 30, 0.12, 0.36, 1, "OUT")),
	} }),
} }

local function Smoke(id, size, x, y, t, drift, only)
	return Face({ id = id, file = K.GLOW, layer = "ARTWORK", sub = 0, blend = "BLEND", role = "smoke", size = size, off = { x, y }, only = only, groups = {
		G(Step("scale", 0.6, 1.5, t, t + 0.58, 1, "OUT")),
		G(Step("alpha", 0, 0.5, t, t + 0.08, 1), Step("alpha", 0.5, 0, t + 0.18, t + 0.60, 2, "IN")),
		G(Step("move", drift, 0.12, t, t + 0.60, 1, "OUT", MOVE)),
	} })
end

A.CHOREO.ROGUE = { name = "crossed blades", hit = 0.10, ends = 0.95, pieces = {
	A.Hush(0.55, 0.90),
	Smoke("smoke1", 0.9, -0.15, -0.05, 0.22, -0.08),
	Smoke("smoke2", 0.8, 0.18, 0, 0.25, 0.08, "target"),
	Smoke("smoke3", 0.75, 0, 0.16, 0.28, 0, "target"),
	Face({ id = "cut1", file = K.SLASH, layer = "OVERLAY", sub = 1, blend = "ADD", role = "tip", size = 1.4, angle = 40, lean = true, tilt = true, still = { 0.9 }, groups = {
		G(Step("alpha", 0, 1, 0.04, 0.06, 1), Step("alpha", 1, 0, 0.10, 0.30, 2, "IN")),
		G(Step("move", 0.10, 0.08, 0.04, 0.14, 1, "OUT", MOVE)),
		G(Step("scale", 0.9, 1.05, 0.04, 0.10, 1, "OUT")),
	} }),
	Face({ id = "cut2", file = K.SLASH, layer = "OVERLAY", sub = 1, blend = "ADD", role = "tip", size = 1.4, angle = -40, lean = true, tilt = true, still = { 0.9 }, groups = {
		G(Step("alpha", 0, 1, 0.10, 0.12, 1), Step("alpha", 1, 0, 0.16, 0.36, 2, "IN")),
		G(Step("move", 0.10, -0.08, 0.10, 0.20, 1, "OUT", MOVE)),
		G(Step("scale", 0.9, 1.05, 0.10, 0.16, 1, "OUT")),
	} }),
	Face({ id = "cut3", file = K.SLASH, layer = "OVERLAY", sub = 1, blend = "ADD", role = "tip", size = 1.2, angle = 0, lean = true, tilt = true, only = "target", elite = true,
		groups = {
			G(Step("alpha", 0, 0.9, 0.16, 0.18, 1), Step("alpha", 0.9, 0, 0.22, 0.40, 2, "IN")),
			G(Step("move", 0.13, 0, 0.16, 0.26, 1, "OUT", MOVE)),
		} }),
	Face({ id = "glint", file = K.STAR, layer = "OVERLAY", sub = 3, blend = "ADD", role = "spark", size = 0.9, still = { 0.8 }, groups = {
		G(Step("scale", 0.3, 1, 0.14, 0.20, 1, "OUT")),
		G(Step("alpha", 0, 1, 0.14, 0.15, 1), Step("alpha", 1, 0, 0.18, 0.34, 2, "IN")),
		G(Step("turn", 45, 45, 0.14, 0.34, 1, "OUT")),
	} }),
} }

local function Mote(id, size, x, y, t, dx, dy, only)
	return Face({ id = id, file = K.GLOW, layer = "OVERLAY", sub = 1, blend = "ADD", role = "spark", size = size, off = { x, y }, only = only, groups = {
		G(Step("move", dx, dy, t, t + 0.70, 1, "OUT", MOVE)),
		G(Step("alpha", 0, 1, t, t + 0.08, 1), Step("alpha", 1, 0, t + 0.40, t + 0.70, 2, "IN")),
	} })
end

A.CHOREO.PRIEST = { name = "absolution", hit = 0.12, ends = 1.10, pieces = {
	A.Hush(0.65, 1.00),
	Face({ id = "wash", file = K.GLOW, layer = "ARTWORK", sub = 0, blend = "ADD", role = "glow", width = 1.1, height = 1.5, off = { 0, 0.15 }, glow = true, still = { 0.5 },
		groups = {
			G(Step("alpha", 0, 0.55, 0.04, 0.20, 1, "OUT"), Step("alpha", 0.55, 0, 0.45, 0.95, 2, "IN")),
			G(Step("scale", 0.9, 1.05, 0.04, 0.60, 1, "OUT")),
		} }),
	Face({ id = "haloGlow", file = K.GLOW, layer = "ARTWORK", sub = 1, blend = "ADD", role = "main", width = 1.1, height = 0.45, off = { 0, 0.58 }, glow = true, still = { 0.5 },
		groups = {
			G(Step("alpha", 0, 0.6, 0.06, 0.20, 1), Step("alpha", 0.6, 0, 0.60, 1.00, 2, "IN")),
			G(Step("move", 0, 0.10, 0.30, 1.05, 1, "IN_OUT", MOVE)),
		} }),
	Face({ id = "halo", file = K.RING, layer = "ARTWORK", sub = 2, blend = "ADD", role = "spark", width = 0.9, height = 0.26, off = { 0, 0.58 }, glow = true, still = { 1 },
		groups = {
			G(Step("scale", 0.6, 1, 0.06, 0.30, 1, "OUT")),
			G(Step("alpha", 0, 1, 0.06, 0.16, 1), Step("alpha", 1, 0, 0.70, 1.05, 2, "IN")),
			G(Step("move", 0, 0.10, 0.30, 1.05, 1, "IN_OUT", MOVE)),
		} }),
	Face({ id = "halo2", file = K.RING, layer = "ARTWORK", sub = 2, blend = "ADD", role = "tip", width = 1.25, height = 0.36, off = { 0, 0.50 }, glow = true,
		only = "target", elite = true, groups = {
			G(Step("scale", 0.6, 1, 0.16, 0.40, 1, "OUT")),
			G(Step("alpha", 0, 0.7, 0.16, 0.26, 1), Step("alpha", 0.7, 0, 0.70, 1.05, 2, "IN")),
		} }),
	Face({ id = "twinkle", file = K.STAR, layer = "OVERLAY", sub = 2, blend = "ADD", role = "spark", size = 0.5, off = { 0, 0.58 }, still = { 0.8 }, groups = {
		G(Step("scale", 0.4, 1, 0.12, 0.24, 1, "OUT")),
		G(Step("alpha", 0, 1, 0.12, 0.14, 1), Step("alpha", 1, 0, 0.20, 0.45, 2, "IN")),
		G(Step("turn", 45, 45, 0.12, 0.45, 1, "OUT")),
	} }),
	Mote("mote1", 0.26, -0.30, -0.12, 0.10, 0.05, 0.62),
	Mote("mote2", 0.22, 0.26, -0.24, 0.16, -0.04, 0.58),
	Mote("mote3", 0.28, -0.06, 0, 0.22, 0.03, 0.58, "target"),
	Mote("mote4", 0.24, 0.32, 0.06, 0.28, -0.05, 0.52, "target"),
} }

A.CHOREO.SHAMAN = { name = "lightning strike", hit = 0.08, ends = 0.95, pieces = {
	A.Hush(0.55, 0.90),
	Face({ id = "flash", file = K.GLOW, layer = "ARTWORK", sub = 0, blend = "ADD", role = "glow", size = 1.4, glow = true, still = { 0.4 }, groups = {
		G(Step("alpha", 0, 1, 0.08, 0.10, 1), Step("alpha", 1, 0, 0.14, 0.45, 2, "IN")),
		G(Step("scale", 0.7, 1.1, 0.08, 0.40, 1, "OUT")),
	} }),
	Face({ id = "shock", file = K.SPENT, layer = "ARTWORK", sub = 1, blend = "ADD", role = "main", width = 1.9, height = 0.6, off = { 0, -0.30 }, glow = true, plain = true,
		still = { 0.6, 0.8 }, groups = {
			G(Step("scale", 0.4, 1, 0.12, 0.60, 1, "OUT")),
			G(Step("alpha", 0, 0.85, 0.12, 0.15, 1), Step("alpha", 0.85, 0, 0.15, 0.60, 2, "IN")),
		} }),
	Face({ id = "column", file = K.GLOW, layer = "ARTWORK", sub = 1, blend = "ADD", role = "main", width = 0.5, height = 1.0, off = { 0, 0.45 }, glow = true, still = { 0.5 },
		groups = {
			G(Step("alpha", 0, 0.6, 0.06, 0.08, 1), Step("alpha", 0.6, 0, 0.10, 0.35, 2, "IN")),
		} }),
	Face({ id = "burst", file = K.BURST, layer = "ARTWORK", sub = 2, blend = "ADD", role = "tip", size = 1.2, angle = 0, spin = true, still = { 0.8 }, groups = {
		G(Step("alpha", 0, 1, 0.08, 0.11, 1), Step("alpha", 1, 0.3, 0.11, 0.15, 2, nil, { calm = { 1, 0.85 } }),
			Step("alpha", 0.3, 0.9, 0.15, 0.18, 3, nil, { calm = { 0.85, 0.8 } }), Step("alpha", 0.9, 0, 0.18, 0.40, 4, "IN", { calm = { 0.8, 0 } })),
		G(Step("scale", 0.8, 1.15, 0.08, 0.40, 1, "OUT")),
	} }),
	Face({ id = "arcs", file = K.ARCS, layer = "ARTWORK", sub = 3, blend = "ADD", role = "spark", size = 1.5, angle = 45, spin = true, only = "target", groups = {
		G(Step("alpha", 0, 0.9, 0.14, 0.16, 1), Step("alpha", 0.9, 0, 0.16, 0.22, 2),
			Step("alpha", 0, 0.7, 0.26, 0.28, 3, nil, { calm = { 0, 0 } }), Step("alpha", 0.7, 0, 0.28, 0.38, 4, nil, { calm = { 0, 0 } })),
		G(Step("turn", 20, 20, 0.14, 0.38, 1, "OUT")),
	} }),
	Face({ id = "bolt", file = K.BOLT, layer = "OVERLAY", sub = 1, blend = "ADD", role = "spark", width = 0.55, height = 1.0, off = { 0, 0.45 }, mirror = "even", still = { 1 },
		groups = {
			G(Step("alpha", 0, 1, 0.06, 0.08, 1), Step("alpha", 1, 0.25, 0.08, 0.11, 2, nil, { calm = { 1, 0.85 } }),
				Step("alpha", 0.25, 1, 0.11, 0.13, 3, nil, { calm = { 0.85, 0.8 } }), Step("alpha", 1, 0, 0.13, 0.30, 4, "IN", { calm = { 0.8, 0 } })),
		} }),
	Face({ id = "bolt2", file = K.BOLT, layer = "OVERLAY", sub = 1, blend = "ADD", role = "tip", width = 0.45, height = 0.85, off = { 0.24, 0.40 }, mirror = "odd",
		only = "target", elite = true, groups = {
			G(Step("alpha", 0, 1, 0.16, 0.18, 1), Step("alpha", 1, 0, 0.18, 0.34, 2, "IN")),
		} }),
} }

local function Mist(id, x, y, drift)
	return Face({ id = id, file = K.GLOW, layer = "ARTWORK", sub = 0, blend = "ADD", role = "glow", size = 1.0, off = { x, y }, glow = true, only = "target", groups = {
		G(Step("scale", 0.7, 1.5, 0.44, 1.10, 1, "OUT")),
		G(Step("alpha", 0, 0.4, 0.44, 0.55, 1), Step("alpha", 0.4, 0, 0.60, 1.10, 2, "IN")),
		G(Step("move", drift, 0.06, 0.44, 1.10, 1, "OUT", MOVE)),
	} })
end

local function Spike(k)
	local angle = 60 * k
	local dx, dy = Polar(1, angle)
	local turn = k % 2 == 0 and 40 or -40
	return Face({ id = "spike" .. (k + 1), file = K.SHARD, layer = "OVERLAY", sub = 1, blend = "ADD", role = "tip", size = 0.50, angle = angle, off = { 0.62 * dx, 0.62 * dy },
		still = { 1 }, groups = {
			G(Step("move", -0.38 * dx, -0.38 * dy, 0.00, 0.16, 1, "OUT", ARRIVE), Step("move", 0.55 * dx, 0.55 * dy, 0.42, 0.80, 2, "OUT", MOVE)),
			G(Step("alpha", 0, 1, 0.00, 0.08, 1), Step("alpha", 1, 0, 0.55, 0.80, 2, "IN")),
			G(Step("turn", turn, turn, 0.42, 0.80, 1, "OUT")),
			G(Step("scale", 1, 0.7, 0.42, 0.80, 1, "IN")),
		} })
end

local MAGE = {
	A.Hush(0.70, 1.05),
	Face({ id = "chill", file = K.GLOW, layer = "ARTWORK", sub = 0, blend = "ADD", role = "glow", size = 1.3, glow = true, still = { 0.6 }, groups = {
		G(Step("alpha", 0, 0.6, 0.00, 0.18, 1, "OUT"), Step("alpha", 0.6, 0, 0.45, 0.80, 2, "IN")),
	} }),
	Mist("mist1", -0.20, -0.10, -0.10),
	Mist("mist2", 0.22, -0.16, 0.10),
	Face({ id = "crack", file = K.GLOW, layer = "ARTWORK", sub = 1, blend = "ADD", role = "spark", size = 1.1, glow = true, groups = {
		G(Step("alpha", 0, 1, 0.42, 0.44, 1), Step("alpha", 1, 0, 0.46, 0.70, 2, "IN")),
		G(Step("scale", 0.6, 1.2, 0.42, 0.70, 1, "OUT")),
	} }),
	Face({ id = "nova", file = K.RING, layer = "ARTWORK", sub = 2, blend = "ADD", role = "main", size = 1.0, glow = true, plain = true, groups = {
		G(Step("scale", 0.5, 1.7, 0.42, 0.85, 1, "OUT")),
		G(Step("alpha", 0, 0.85, 0.42, 0.45, 1), Step("alpha", 0.85, 0, 0.45, 0.85, 2, "IN")),
	} }),
	Face({ id = "nova2", file = K.RING, layer = "ARTWORK", sub = 2, blend = "ADD", role = "deep", size = 1.0, glow = true, plain = true, only = "target", elite = true, groups = {
		G(Step("scale", 0.5, 2.0, 0.52, 0.95, 1, "OUT")),
		G(Step("alpha", 0, 0.7, 0.52, 0.55, 1), Step("alpha", 0.7, 0, 0.55, 0.95, 2, "IN")),
	} }),
}
for k = 0, 5 do
	MAGE[#MAGE + 1] = Spike(k)
end
MAGE[#MAGE + 1] = Face({ id = "core", file = K.GLOW, layer = "OVERLAY", sub = 2, blend = "ADD", role = "spark", size = 0.4, still = { 1 }, groups = {
	G(Step("alpha", 0, 1, 0.10, 0.16, 1), Step("alpha", 1, 0, 0.42, 0.50, 2)),
} })
A.CHOREO.MAGE = { name = "shatter", hit = 0.42, ends = 1.15, pieces = MAGE }

local CLAW_ACROSS, CLAW_DOWN = { Polar(1, 28) }, { Polar(1, -62) }

local function Claw(id, share, t, still, only, elite)
	return Face({ id = id, file = K.SLASH, layer = "OVERLAY", sub = 1, blend = "ADD", role = "tip", size = 1.15, angle = -62, lean = true, tilt = true,
		off = { share * CLAW_ACROSS[1], share * CLAW_ACROSS[2] }, still = still, only = only, elite = elite, groups = {
			G(Step("alpha", 0, 1, t, t + 0.03, 1), Step("alpha", 1, 0, t + 0.12, t + 0.38, 2, "IN")),
			G(Step("move", 0.16 * CLAW_DOWN[1], 0.16 * CLAW_DOWN[2], t, t + 0.10, 1, "OUT", MOVE)),
			G(Step("scale", 0.8, 1, t, t + 0.06, 1, "OUT")),
		} })
end

local function Leaf(k, only)
	local th = 60 * k + 15
	local spin = k % 2 == 0 and 200 or -200
	local points = {}
	for index, at in ipairs({ { 0.22, 20 }, { 0.40, 45 }, { 0.54, 70 }, { 0.62, 90 } }) do
		points[index] = { Polar(at[1], th + at[2]) }
	end
	return Face({ id = "leaf" .. (k + 1), file = K.SHARD, layer = "OVERLAY", sub = 2, blend = "BLEND", role = "main", size = 0.40, angle = th + 90, only = only, groups = {
		G(Step("curve", 0, 0, 0.18, 0.80, 1, "OUT", { points = points }), Step("move", 0, -0.22, 0.80, 1.05, 2, "IN", MOVE)),
		G(Step("turn", spin, spin, 0.18, 1.05, 1, "IN_OUT")),
		G(Step("alpha", 0, 1, 0.18, 0.24, 1), Step("alpha", 1, 0, 0.75, 1.05, 2, "IN")),
		G(Step("scale", 0.5, 1, 0.18, 0.40, 1, "OUT")),
	} })
end

local DRUID = {
	A.Hush(0.65, 1.00),
	Face({ id = "wound", file = K.GLOW, layer = "ARTWORK", sub = 0, blend = "ADD", role = "main", size = 0.9, glow = true, still = { 0.5 }, groups = {
		G(Step("alpha", 0, 0.7, 0.08, 0.12, 1), Step("alpha", 0.7, 0, 0.14, 0.45, 2, "IN")),
		G(Step("scale", 0.8, 1.1, 0.08, 0.40, 1, "OUT")),
	} }),
	Claw("claw1", -0.22, 0.04, { 1 }),
	Claw("claw2", 0, 0.06, { 1 }),
	Claw("claw3", 0.22, 0.08, { 1 }),
	Claw("claw4", 0.44, 0.10, nil, "target", true),
}
for k = 0, 5 do
	DRUID[#DRUID + 1] = Leaf(k, k >= 3 and "target" or nil)
end
A.CHOREO.DRUID = { name = "claws and leaves", hit = 0.06, ends = 1.10, pieces = DRUID }
