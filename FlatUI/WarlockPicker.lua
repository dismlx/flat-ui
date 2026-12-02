local _, ns = ...

local WL = ns.Warlock
local Pk = { rows = {}, offRows = {}, drag = nil }
WL.Picker = Pk

local K = {
	NAME = "FlatUIWarlockSpells", W = 300, PAD = 8, BAR = 24, ROW = 22, ICON = 16, BOX = 14, GRIP = 12, ARROW = 16, HEAD = 18, FOOT = 46, RULE = 9,
	TITLE = "DoT priority", ON = "On the panel", OFF = "Not on the panel", NONE_ON = "No spell on the panel: tick one below.", NONE_OFF = "Every spell you know is on the panel.",
	RESET = "Put back the Affliction order", FOOT_LINE = "Changes apply at once and are kept for this character.",
	UP = { "Move up", "Shift-click: to the top of the list." }, DOWN = { "Move down", "Shift-click: to the bottom of the list." },
	GRIP_TIP = { "Drag to move", "Press here and drag the row to its new place." }, CLOSE_TIP = "Close",
	DIM = { 0.66, 0.68, 0.62 }, ACCENT = { 1, 0.82, 0 }, LINE = { 1, 0.82, 0, 0.9 }, WHITE = "Interface\\Buttons\\WHITE8X8", CROP = 0.08,
}
Pk.K = K

ns.ClassKit.Picker(WL, Pk, K)
