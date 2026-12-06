local _, ns = ...

local WR = { D = {} }
ns.Warrior = WR
local D = WR.D

D.FAMILIES = {
	{ key = "battleshout", kind = "buff", names = { "Battle Shout" }, ids = { 6673, 5242, 6192, 11549, 11550, 11551, 25289 }, du = 120, rage = 10 },
	{ key = "sunder", kind = "debuff", any = true, stacks = 5, names = { "Sunder Armor" }, ids = { 7386, 7405, 8380, 11596, 11597 }, du = 30, rage = 15 },
	{ key = "rend", kind = "debuff", names = { "Rend" }, ids = { 772, 6546, 6547, 6548, 11572, 11573, 11574 }, du = { 9, 12, 15, 18, 21, 21, 21 }, rage = 10,
		stances = { "battle", "defensive" } },
	{ key = "demoshout", kind = "debuff", any = true, names = { "Demoralizing Shout" }, ids = { 1160, 6190, 11554, 11555, 11556 }, du = 30, rage = 10 },
	{ key = "thunderclap", kind = "debuff", any = true, names = { "Thunder Clap" }, ids = { 6343, 8198, 8204, 8205, 11580, 11581 }, du = { 10, 14, 18, 22, 26, 30 },
		cd = 4, rage = 20, stances = { "battle" } },
	{ key = "hamstring", kind = "debuff", names = { "Hamstring" }, ids = { 1715, 7372, 7373 }, du = 15, rage = 10, stances = { "battle", "berserker" } },
	{ key = "mortalstrike", kind = "cooldown", names = { "Mortal Strike" }, ids = { 12294, 21551, 21552, 21553 }, cd = 6, rage = 30 },
	{ key = "bloodthirst", kind = "cooldown", names = { "Bloodthirst" }, ids = { 23881, 23892, 23893, 23894 }, cd = 6, rage = 30 },
	{ key = "shieldslam", kind = "cooldown", names = { "Shield Slam" }, ids = { 23922, 23923, 23924, 23925 }, cd = 6, rage = 20 },
	{ key = "whirlwind", kind = "cooldown", names = { "Whirlwind" }, ids = { 1680 }, cd = 10, rage = 25, stances = { "berserker" } },
	{ key = "overpower", kind = "usable", names = { "Overpower" }, ids = { 7384, 7887, 11584, 11585 }, cd = 5, rage = 5, stances = { "battle" } },
	{ key = "revenge", kind = "usable", names = { "Revenge" }, ids = { 6572, 6574, 7379, 11600, 11601, 25288 }, cd = 5, rage = 5, stances = { "defensive" } },
	{ key = "execute", kind = "usable", names = { "Execute" }, ids = { 5308, 20658, 20660, 20661, 20662 }, rage = 15, stances = { "battle", "berserker" } },
	{ key = "victoryrush", kind = "usable", names = { "Victory Rush" }, ids = { 402927 } },
}
D.DEFAULT = { "battleshout", "sunder", "rend", "mortalstrike", "bloodthirst", "shieldslam", "overpower", "revenge", "execute" }

D.HEROIC = { key = "heroicstrike", names = { "Heroic Strike" }, ids = { 78, 284, 285, 1608, 11564, 11565, 11566, 11567, 25286 }, rage = 15 }

D.STANCES = {
	{ key = "battle", label = "Battle Stance", mark = "Bat", names = { "Battle Stance" }, ids = { 2457 } },
	{ key = "defensive", label = "Defensive Stance", mark = "Def", names = { "Defensive Stance" }, ids = { 71 } },
	{ key = "berserker", label = "Berserker Stance", mark = "Ber", names = { "Berserker Stance" }, ids = { 2458 } },
}

D.SHOUTS = {
	{ key = "battleshout", names = { "Battle Shout" }, ids = { 6673, 5242, 6192, 11549, 11550, 11551, 25289 } },
}
