local _, ns = ...

local SH = { D = {} }
ns.Shaman = SH
local D = SH.D

D.FAMILIES = {
	{ key = "lightningshield", kind = "buff", names = { "Lightning Shield" }, ids = { 324, 325, 905, 945, 8134, 10431, 10432 }, du = 600 },
	{ key = "watershield", kind = "buff", names = { "Water Shield" }, ids = { 408510 }, du = 600 },
	{ key = "flameshock", kind = "debuff", names = { "Flame Shock" }, ids = { 8050, 8052, 8053, 10447, 10448, 29228 }, du = 12, cd = 6 },
	{ key = "stormstrike", kind = "cooldown", names = { "Stormstrike" }, ids = { 17364 }, cd = 20 },
	{ key = "lavalash", kind = "cooldown", names = { "Lava Lash" }, ids = { 408507 }, cd = 6 },
	{ key = "earthshock", kind = "cooldown", names = { "Earth Shock" }, ids = { 8042, 8044, 8045, 8046, 10412, 10413, 10414 }, cd = 6 },
	{ key = "frostshock", kind = "cooldown", names = { "Frost Shock" }, ids = { 8056, 8058, 10472, 10473 }, cd = 6 },
	{ key = "moltenblast", kind = "cooldown", names = { "Molten Blast" }, ids = { 425339 }, cd = 6 },
	{ key = "chainlightning", kind = "cooldown", names = { "Chain Lightning" }, ids = { 421, 930, 2860, 10605 }, cd = 6 },
	{ key = "maelstrom", kind = "proc", label = "Maelstrom Weapon", names = { "Maelstrom Weapon" }, ids = { 408505, 403, 529, 548, 915, 943, 6041, 10391, 10392, 15207, 15208 }, need = 5 },
}
D.DEFAULT = { "lightningshield", "flameshock", "stormstrike", "earthshock", "lavalash" }

D.ELEMENTS = {
	{ key = "fire", slot = 1, label = "Fire", default = "searing", totems = {
		{ key = "searing", names = { "Searing Totem" }, ids = { 3599, 6363, 6364, 6365, 10437, 10438 } },
		{ key = "firenova", names = { "Fire Nova Totem" }, ids = { 1535, 8498, 8499, 11314, 11315 } },
		{ key = "magma", names = { "Magma Totem" }, ids = { 8190, 10585, 10586, 10587 } },
		{ key = "flametongue", names = { "Flametongue Totem" }, ids = { 8227, 8249, 10526, 16387 } },
		{ key = "frostres", names = { "Frost Resistance Totem" }, ids = { 8181, 10478, 10479 } },
	} },
	{ key = "earth", slot = 2, label = "Earth", default = "strength", totems = {
		{ key = "strength", names = { "Strength of Earth Totem" }, ids = { 8075, 8160, 8161, 10442, 25361 } },
		{ key = "stoneskin", names = { "Stoneskin Totem" }, ids = { 8071, 8154, 8155, 10406, 10407, 10408 } },
		{ key = "tremor", names = { "Tremor Totem" }, ids = { 8143 } },
		{ key = "earthbind", names = { "Earthbind Totem" }, ids = { 2484 } },
		{ key = "stoneclaw", names = { "Stoneclaw Totem" }, ids = { 5730, 6390, 6391, 6392, 10427, 10428 } },
	} },
	{ key = "water", slot = 3, label = "Water", default = "manaspring", totems = {
		{ key = "manaspring", names = { "Mana Spring Totem" }, ids = { 5675, 10495, 10496, 10497 } },
		{ key = "healingstream", names = { "Healing Stream Totem" }, ids = { 5394, 6375, 6377, 10462, 10463 } },
		{ key = "poison", names = { "Poison Cleansing Totem" }, ids = { 8166 } },
		{ key = "disease", names = { "Disease Cleansing Totem" }, ids = { 8170 } },
		{ key = "fireres", names = { "Fire Resistance Totem" }, ids = { 8184, 10537, 10538 } },
		{ key = "manatide", names = { "Mana Tide Totem" }, ids = { 16190, 17354, 17359 } },
	} },
	{ key = "air", slot = 4, label = "Air", default = "windfury", totems = {
		{ key = "windfury", names = { "Windfury Totem" }, ids = { 8512, 10613, 10614 } },
		{ key = "graceofair", names = { "Grace of Air Totem" }, ids = { 8835, 10627, 25359 } },
		{ key = "grounding", names = { "Grounding Totem" }, ids = { 8177 } },
		{ key = "natureres", names = { "Nature Resistance Totem" }, ids = { 10595, 10600, 10601 } },
		{ key = "windwall", names = { "Windwall Totem" }, ids = { 15107, 15111, 15112 } },
		{ key = "tranquil", names = { "Tranquil Air Totem" }, ids = { 25908 } },
		{ key = "sentry", names = { "Sentry Totem" }, ids = { 6495 } },
	} },
}

D.IMBUES = {
	{ key = "windfury", names = { "Windfury Weapon" }, ids = { 8232, 8235, 10486, 16362 } },
	{ key = "flametongue", names = { "Flametongue Weapon" }, ids = { 8024, 8027, 8030, 16339, 16341, 16342 } },
	{ key = "rockbiter", names = { "Rockbiter Weapon" }, ids = { 8017, 8018, 8019, 10399, 16314, 16315, 16316 } },
	{ key = "frostbrand", names = { "Frostbrand Weapon" }, ids = { 8033, 8038, 10456, 16355, 16356 } },
}

D.SHIELDS = {
	{ key = "lightning", names = { "Lightning Shield" }, ids = { 324, 325, 905, 945, 8134, 10431, 10432 }, charges = 3 },
	{ key = "water", names = { "Water Shield" }, ids = { 408510 }, charges = 3 },
}
