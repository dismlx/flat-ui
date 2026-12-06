local _, ns = ...

local KEY = "windows"
local K = ns.WindowKit
local A = { arts = setmetatable({}, { __mode = "k" }), inks = setmetatable({}, { __mode = "k" }), texts = setmetatable({}, { __mode = "k" }),
	html = setmetatable({}, { __mode = "k" }), rules = setmetatable({}, { __mode = "k" }), mirrors = setmetatable({}, { __mode = "k" }),
	headers = setmetatable({}, { __mode = "k" }), watched = setmetatable({}, { __mode = "k" }), hooked = {},
	STATES = { "Normal", "Pushed", "Disabled", "Highlight" }, RADIO = { "Normal", "Pushed", "Highlight", "Checked", "Disabled", "DisabledChecked" },
	TAGS = { P = "body", H1 = "header", H2 = "header", H3 = "header" },
	BAR_ART = { "Border", "BarBG", "Background", "BG", "BorderLeft", "BorderRight", "BorderMid", "LeftBorder", "RightBorder", "MiddleBorder" },
	MATERIAL = { "Bg", "MaterialTopLeft", "MaterialTopRight", "MaterialBotLeft", "MaterialBotRight", "SealMaterialBG" },
	SPELL = { "Border", "BorderShadow", "TrainableShadow" }, TALENT = { "StateBorderHover", "Shadow", "BorderSheen", "Ghost" },
	LIT = { [1] = true, [6] = true }, DIM = { [2] = true, [3] = true, [4] = true }, ERROR = { [8] = true, [9] = true },
	POOLS = { "headerFramePool", "campaignHeaderFramePool", "campaignHeaderMinimalFramePool", "covenantCallingsHeaderFramePool" },
	QUEST_HEADERS = { "QuestInfoTitleHeader", "QuestInfoDescriptionHeader", "QuestInfoObjectivesHeader" },
	QUEST_BODY = { "QuestInfoDescriptionText", "QuestInfoObjectivesText", "QuestInfoGroupSize", "QuestInfoRewardText", "QuestInfoTimerText",
		"QuestInfoSpellObjectiveLearnLabel", "QuestInfoQuestType" },
	REWARD_TEXTS = { "ItemChooseText", "ItemReceiveText", "PlayerTitleText" },
	SHOWN = { "Show", "Hide", "SetShown" }, MAX_DEPTH = 10, MAX_FRAMES = 1500, PROBE_SIZE = 24, PROBE_LINES = 40 }
local ATLAS = {
	pages = { { "^questbg%-", "questPages" }, { "^questdetailsbackgrounds", "questPages" }, { "^questlog%-main%-background" }, { "^questlog%-frame$" },
		{ "^questlog%-frame%-filigree" }, { "^questlog%-frame%-gradient" }, { "^questlog%-reward%-" }, { "^storyheader%-bg" }, { "^profession%-background" },
		{ "^professions%-background" }, { "^professions%-qualitypane%-bg" }, { "^talents%-background", nil, "bookArt" }, { "^talents%-inner%-frame", nil, "bookArt" },
		{ "^spellbook%-page", nil, "bookPages" } },
	dividers = { "devider", "divider", "^ui%-frame%-btndivmiddle" },
	buttons = { { "^redbutton%-expand", "up" }, { "^redbutton%-condense", "down" }, { "^questcollapse%-show", "left" }, { "^questcollapse%-hide", "right" } },
}
local ART = {
	WorldMapFrame = {
		{ "art", "@QuestMapFrame.QuestsFrame.Background" }, { "art", "@QuestMapFrame.QuestsFrame.Edge" },
		{ "art", "@QuestMapFrame.QuestsFrame.BorderFrame.Border" }, { "art", "@QuestMapFrame.QuestsFrame.BorderFrame.TopDetail" },
		{ "art", "@QuestMapFrame.QuestsFrame.BorderFrame.Shadow" }, { "art", "@QuestMapFrame.QuestsFrame.StoryHeader.Background" },
		{ "art", "@QuestMapFrame.QuestSessionManagement.BG" }, { "arts", "@QuestMapFrame.DetailsFrame.BackFrame" }, { "art", "@QuestLogCount.Left" },
		{ "art", "@QuestLogCount.Middle" }, { "art", "@QuestLogCount.Right" }, { "box", "@QuestLogCount" }, { "quiet", "@QuestLogQuestCount" },
		{ "art", "@QuestMapFrame.QuestsFrame.StoryHeader.HighlightTexture" }, { "art", "@QuestMapFrame.DetailsFrame.BorderFrame.Border" },
		{ "art", "@QuestMapFrame.DetailsFrame.BorderFrame.TopDetail" }, { "art", "@QuestMapFrame.DetailsFrame.RewardsFrameContainer.RewardsFrame.Top" },
		{ "art", "@QuestMapFrame.DetailsFrame.RewardsFrameContainer.RewardsFrame.Bottom" },
		{ "art", "@QuestMapFrame.DetailsFrame.RewardsFrameContainer.RewardsFrame.Background" }, { "art", "@QuestMapFrame.VerticalSeparator" },
		{ "art", "@QuestMapFrame.DetailsFrame.Bg", "questPages" }, { "art", "@QuestMapFrame.DetailsFrame.SealMaterialBG", "questPages" },
		{ "rule", "@QuestMapFrame.QuestsFrame.Separator.Divider" }, { "rule", "@QuestMapFrame.QuestsFrame.StoryHeader.Divider" },
		{ "header", "@QuestMapFrame.QuestsFrame.StoryHeader.Text" },
		{ "header", "@QuestMapFrame.DetailsFrame.RewardsFrameContainer.RewardsFrame.Label", "questPages" },
		{ "quiet", "@QuestMapFrame.QuestsFrame.StoryHeader.Progress" },
		{ "up", "BorderFrame.MaximizeMinimizeFrame.MaximizeButton" }, { "down", "BorderFrame.MaximizeMinimizeFrame.MinimizeButton" },
		{ "left", "SidePanelToggle.OpenButton" }, { "right", "SidePanelToggle.CloseButton" },
	},
	QuestLogPopupDetailFrame = { { "material", "" } },
	QuestFrame = {
		{ "material", "@QuestFrameRewardPanel" }, { "material", "@QuestFrameProgressPanel" }, { "material", "@QuestFrameDetailPanel" },
		{ "material", "@QuestFrameGreetingPanel" },
		{ "art", "@QuestModelScene.ModelBackground" }, { "art", "@QuestModelScene.ModelNameDivider" }, { "art", "@QuestModelScene.ShadowOverlay" },
		{ "art", "@QuestModelScene.ModelNameBackground" }, { "art", "@QuestModelScene.ModelTextFrame.TextBackground" }, { "art", "@QuestModelScene.Border" },
		{ "art", "@QuestModelScene.TopBarBg" }, { "box", "@QuestModelScene" },
		{ "header", "@QuestProgressTitleText", "questPages" }, { "header", "@QuestProgressRequiredItemsText", "questPages" },
		{ "header", "@CurrentQuestsText", "questPages" }, { "header", "@AvailableQuestsText", "questPages" }, { "body", "@QuestProgressText", "questPages" },
		{ "body", "@GreetingText", "questPages" },
	},
	GossipFrame = {
		{ "art", "Background", "questPages" }, { "material", "GreetingPanel" }, { "bar", "FriendshipStatusBar" },
	},
	ItemTextFrame = {
		{ "art", "@ItemTextFramePageBg", "questPages" }, { "art", "@ItemTextMaterialTopLeft", "questPages" }, { "art", "@ItemTextMaterialTopRight", "questPages" },
		{ "art", "@ItemTextMaterialBotLeft", "questPages" }, { "art", "@ItemTextMaterialBotRight", "questPages" }, { "bar", "@ItemTextStatusBar" },
		{ "quiet", "@ItemTextCurrentPage" }, { "left", "@ItemTextPrevPageButton" }, { "right", "@ItemTextNextPageButton" },
		{ "html", "@ItemTextPageText", "questPages" },
	},
	MailFrame = {
		{ "art", "@InboxFrameBg" }, { "art", "@SendStationeryBackgroundLeft" }, { "art", "@SendStationeryBackgroundRight" },
		{ "rule", "@SendMailHorizontalBarLeft" }, { "rule", "@SendMailHorizontalBarLeft2" }, { "left", "@InboxPrevPageButton" }, { "right", "@InboxNextPageButton" },
		{ "body", "@SendMailBodyEditBox" },
	},
	OpenMailFrame = {
		{ "art", "@OpenStationeryBackgroundLeft" }, { "art", "@OpenStationeryBackgroundRight" }, { "rule", "@OpenMailHorizontalBarLeft" }, { "html", "@OpenMailBodyText" },
	},
	MerchantFrame = { { "left", "@MerchantPrevPageButton" }, { "right", "@MerchantNextPageButton" } },
	PlayerSpellsFrame = {
		{ "art", "TalentsFrame.OverlayBackgroundRight", nil, "bookArt" }, { "art", "TalentsFrame.OverlayBackgroundMid", nil, "bookArt" },
		{ "art", "TalentsFrame.Clouds1", nil, "bookArt" }, { "art", "TalentsFrame.Clouds2", nil, "bookArt" },
		{ "art", "TalentsFrame.AirParticlesClose", nil, "bookArt" }, { "art", "TalentsFrame.AirParticlesFar", nil, "bookArt" },
		{ "rule", "TalentsFrame.DividerHorizontalLeft" }, { "rule", "TalentsFrame.DividerHorizontalRight" }, { "rule", "TalentsFrame.DividerVerticalLeft" },
		{ "rule", "TalentsFrame.DividerVerticalRight" }, { "art", "TalentsFrame.ClassCurrencyDisplay.Border", nil, "bookArt" },
		{ "box", "TalentsFrame.ClassCurrencyDisplay.Border", nil, "bookArt" }, { "art", "TalentsFrame.ActiveSpec.MainRing", nil, "bookArt" },
		{ "art", "TalentsFrame.ActiveSpec.TextBackground", nil, "bookArt" }, { "box", "TalentsFrame.ActiveSpec.Icon", nil, "bookArt" },
	},
	GameMenuFrame = { { "title", "Header.Text" } },
	ColorPickerFrame = { { "title", "Header.Text" } },
	ChatConfigFrame = { { "title", "Header.Text" } },
	SettingsPanel = { { "title", "NineSlice.Text" } },
}
for index = 1, 4 do
	ART["StaticPopup" .. index] = { { "rule", "Separator" } }
end

local function Opt(key)
	return ns.Get(KEY .. "." .. key)
end

local function Dark()
	return ns.Enabled(KEY) and ns.ThemeDark() == true
end

local function On(group)
	return ns.Enabled(KEY) and (group == nil or Opt(group) == true)
end

function A.RGB(role)
	local r, g, b
	if role == "header" then
		r, g, b = ns.ThemeHeaderRGB()
	elseif role == "body" then
		r, g, b = ns.ThemeBodyRGB()
	elseif role == "quiet" then
		r, g, b = ns.ThemeQuietRGB()
	end
	if ns.Finite(r) and ns.Finite(g) and ns.Finite(b) then
		return r, g, b
	end
	return nil
end

function A.Near(colour, r, g, b)
	return colour ~= nil and math.abs(colour[1] - r) < 0.002 and math.abs(colour[2] - g) < 0.002 and math.abs(colour[3] - b) < 0.002
end

function A.Ink(text, role, fresh)
	if not (K.Usable(text) and type(text.SetTextColor) == "function" and type(text.GetTextColor) == "function") then
		return
	end
	local rec = A.inks[text]
	local r, g, b
	if role then
		r, g, b = A.RGB(role)
	end
	if r == nil then
		if rec then
			A.inks[text] = nil
			pcall(text.SetTextColor, text, rec[1], rec[2], rec[3], rec[4])
		end
		return
	end
	if rec == nil or fresh then
		local ok, gr, gg, gb, ga = pcall(text.GetTextColor, text)
		if ok and ns.Finite(gr) and ns.Finite(gg) and ns.Finite(gb) and not (rec and A.Near(rec.wrote, gr, gg, gb)) then
			rec = { gr, gg, gb, ns.Finite(ga) and ga or 1 }
			A.inks[text] = rec
		end
	end
	if rec then
		rec.wrote = { r, g, b }
		pcall(text.SetTextColor, text, r, g, b, rec[4])
	end
end

function A.Wants(spec)
	return Dark() and On(spec.group) and (spec.need == nil or Opt(spec.need) == true) and not (spec.unless and Opt(spec.unless) == true)
end

function A.Text(text, role, group, fresh, need)
	if not K.Usable(text) then
		return
	end
	local spec = { role = role, group = group, need = need }
	A.texts[text] = spec
	A.Ink(text, A.Wants(spec) and role or nil, fresh)
end

function A.Repaint(text, spec)
	A.Ink(text, A.Wants(spec) and spec.role or nil)
end

function A.Html(html, group, need)
	if not (K.Usable(html) and type(html.SetTextColor) == "function") then
		return
	end
	local rec = A.html[html]
	if rec == nil then
		rec = { group = group, need = need, kept = {}, wrote = {} }
		A.html[html] = rec
	end
	local dark = A.Wants(rec)
	for tag, role in pairs(A.TAGS) do
		local r, g, b = A.RGB(dark and role or nil)
		if r then
			if type(html.GetTextColor) == "function" then
				local ok, gr, gg, gb = pcall(html.GetTextColor, html, tag)
				if ok and ns.Finite(gr) and ns.Finite(gg) and ns.Finite(gb) and not A.Near(rec.wrote[tag], gr, gg, gb) then
					rec.kept[tag] = { gr, gg, gb }
				end
			end
			rec.wrote[tag] = { r, g, b }
			pcall(html.SetTextColor, html, tag, r, g, b)
		elseif rec.kept[tag] then
			local was = rec.kept[tag]
			rec.kept[tag], rec.wrote[tag] = nil, nil
			pcall(html.SetTextColor, html, tag, was[1], was[2], was[3])
		end
	end
end

function A.PaintArt(region, spec)
	K.Fade(region, A.Wants(spec))
end

function A.Art(region, group, need, unless)
	if not K.IsTexture(region) or ns.Own[region] then
		return
	end
	local spec = A.arts[region]
	if spec == nil then
		if K.faded[region] ~= nil then
			return
		end
		spec = { group = group, need = need, unless = unless }
		A.arts[region] = spec
	end
	A.PaintArt(region, spec)
end

function A.PaintRule(region, rec)
	local dark = Dark() and On(rec.group)
	local width, height = K.SizeOf(region)
	if dark and rec.line == nil and width and not InCombatLockdown() then
		local parent = K.ParentOf(region)
		rec.line = false
		if parent and not ns.Forbidden(parent) and type(parent.CreateTexture) == "function" then
			local line = K.Mine(parent:CreateTexture(nil, "ARTWORK", nil, 7))
			local px = ns.Pixels(parent, 1)
			if height > width then
				line:SetPoint("TOP", region, "TOP", 0, 0)
				line:SetPoint("BOTTOM", region, "BOTTOM", 0, 0)
				line:SetWidth(px)
			else
				line:SetPoint("LEFT", region, "LEFT", 0, 0)
				line:SetPoint("RIGHT", region, "RIGHT", 0, 0)
				line:SetHeight(px)
			end
			rec.line = line
			for _, method in ipairs(A.SHOWN) do
				ns.Follow(region, method, A.RuleShown)
			end
		end
	end
	K.Fade(region, dark and rec.line ~= nil and rec.line ~= false)
	if rec.line then
		local r, g, b = ns.WindowColour("general.border")
		rec.line:SetColorTexture(r, g, b, 1)
		rec.line:SetShown(dark and K.Shown(region))
	end
end

function A.RuleShown(region)
	local rec = A.rules[region]
	if rec and rec.line then
		ns.EachPart(KEY, "dividers", A.PaintRule, region, rec)
	end
end

function A.Rule(region, group)
	if not K.IsTexture(region) or ns.Own[region] then
		return
	end
	local rec = A.rules[region]
	if rec == nil then
		if K.faded[region] ~= nil then
			return
		end
		rec = { group = group }
		A.rules[region] = rec
	end
	A.PaintRule(region, rec)
end

function A.TitleWords(text)
	local ok, now = pcall(text.GetText, text)
	if not ok or ns.IsSecret(now) or type(now) ~= "string" then
		return nil
	end
	return ns.ThemeTitleWords(now)
end

function A.TitleChanged(text)
	local rec = A.mirrors[text]
	if not (rec and rec.on) then
		return
	end
	if rec.frame and ns.Items and ns.Items.Title then
		ns.EachPart(KEY, "window titles", ns.Items.Title, rec.frame, true)
	else
		ns.EachPart(KEY, "window titles", ns.WindowArtTitle, rec.frame, text, true)
	end
end

function A.Mirror(text)
	local parent = K.ParentOf(text)
	if not parent or ns.Forbidden(parent) or type(parent.CreateFontString) ~= "function" then
		return nil
	end
	local mirror = K.Mine(parent:CreateFontString(nil, "OVERLAY", ns.ThemeTitleFont))
	pcall(mirror.SetFontObject, mirror, ns.ThemeTitleFont)
	mirror:SetAllPoints(text)
	local ok, justify = pcall(text.GetJustifyH, text)
	pcall(mirror.SetJustifyH, mirror, ok and not ns.IsSecret(justify) and (justify == "LEFT" or justify == "RIGHT") and justify or "CENTER")
	pcall(mirror.SetWordWrap, mirror, false)
	pcall(mirror.SetMaxLines, mirror, 1)
	mirror:Hide()
	ns.Follow(text, "SetText", A.TitleChanged)
	ns.Follow(text, "SetFormattedText", A.TitleChanged)
	for _, method in ipairs(A.SHOWN) do
		ns.Follow(text, method, A.TitleChanged)
	end
	return { mirror = mirror }
end

function ns.WindowArtTitle(frame, text, on)
	if not K.Usable(text) or type(text.GetText) ~= "function" then
		return false
	end
	local rec = A.mirrors[text]
	local words = on and Dark() and Opt("titleOwn") ~= true and A.TitleWords(text) or nil
	if words and rec == nil then
		rec = A.Mirror(text)
		A.mirrors[text] = rec
	end
	if not rec then
		return false
	end
	rec.frame, rec.on = frame, on
	if words then
		local r, g, b = ns.WindowTitleRGB()
		rec.mirror:SetText(words)
		if ns.Finite(r) and ns.Finite(g) and ns.Finite(b) then
			rec.mirror:SetTextColor(r, g, b, 1)
		end
		rec.mirror:SetShown(K.Shown(text))
		K.Fade(text, true, true)
		return true
	end
	rec.mirror:Hide()
	K.Fade(text, false, true)
	return false
end

function A.Header(text, group)
	if K.Usable(text) then
		A.headers[text] = group
		ns.WindowArtTitle(nil, text, On(group))
	end
end

function A.Find(root, path)
	local current, from = root, path
	if path:sub(1, 1) == "@" then
		local first, rest = path:match("^@([^%.]+)%.?(.*)$")
		current, from = first and rawget(_G, first), rest
		if not K.Usable(current) then
			return nil
		end
	end
	for key in from:gmatch("[^%.]+") do
		if ns.Forbidden(current) then
			return nil
		end
		current = K.Part(current, key)
		if current == nil then
			return nil
		end
	end
	return current
end

function A.Material(host, group)
	for _, key in ipairs(A.MATERIAL) do
		A.Art(K.Part(host, key), group, "questPages")
	end
end

function A.Arts(frame, group)
	if not ns.Forbidden(frame) and type(frame.GetRegions) == "function" then
		for _, region in ipairs({ frame:GetRegions() }) do
			A.Art(region, group)
		end
	end
end

function A.Entry(root, def, entry)
	local role, target = entry[1], A.Find(root, entry[2])
	if target == nil then
		return
	end
	local group = def.group
	if role == "art" then
		A.Art(target, group, entry[3], entry[4])
	elseif role == "rule" then
		A.Rule(target, group)
	elseif role == "material" then
		A.Material(target, group)
	elseif role == "arts" then
		A.Arts(target, group)
	elseif role == "box" then
		K.Style("darkBox", K.IsTexture(target) and K.ParentOf(target) or target, group, { target = target, unless = entry[4] })
	elseif role == "header" or role == "body" or role == "quiet" then
		A.Text(target, role, group, nil, entry[3])
	elseif role == "html" then
		A.Html(target, group, entry[3])
	elseif role == "title" then
		A.Header(target, group)
	elseif role == "bar" then
		K.Style("gameBar", target, group)
	else
		local entries = K.styled[target]
		if not entries or next(entries) == nil or entries.redButton then
			K.Style("redButton", target, group, role)
		end
	end
end

function A.Atlas(region)
	local ok, atlas = pcall(region.GetAtlas, region)
	if ok and not ns.IsSecret(atlas) and type(atlas) == "string" then
		return atlas:lower()
	end
	return nil
end

function A.Matches(atlas, list)
	for _, pattern in ipairs(list) do
		if atlas:find(pattern) then
			return true
		end
	end
	return false
end

function A.Page(atlas)
	for _, entry in ipairs(ATLAS.pages) do
		if atlas:find(entry[1]) then
			return entry
		end
	end
	return nil
end

function A.Kept(frame, region)
	local own = K.styled[frame] and K.styled[frame].fades
	for _, item in ipairs(own and own.list or {}) do
		if item == region then
			return true
		end
	end
	return false
end

function A.ButtonShape(frame)
	local normal = K.State(frame, "Normal")
	local atlas = normal and A.Atlas(normal)
	if atlas then
		for _, pair in ipairs(ATLAS.buttons) do
			if atlas:find(pair[1]) then
				return pair[2]
			end
		end
	end
	return nil
end

function A.IsRadio(frame)
	if type(frame.GetCheckedTexture) ~= "function" or K.Part(frame, "Icon") or K.Part(frame, "icon") or K.Part(frame, "Name") then
		return false
	end
	local width, height = K.SizeOf(frame)
	return width ~= nil and width >= 12 and width < 20 and height >= 12 and height < 20 and math.abs(width - height) <= 2 and K.State(frame, "Checked") ~= nil
end

function A.IsBar(frame)
	return type(frame.GetStatusBarTexture) == "function" and type(frame.GetMinMaxValues) == "function" and type(frame.GetStatusBarColor) == "function"
		and K.Part(frame, "Fill") == nil
end

function A.Regions(frame, group)
	if type(frame.GetRegions) ~= "function" then
		return
	end
	for _, region in ipairs({ frame:GetRegions() }) do
		if K.IsTexture(region) and not ns.Own[region] then
			local atlas = not A.Kept(frame, region) and A.Atlas(region)
			local page = atlas and A.Page(atlas)
			if page then
				A.Art(region, group, page[2], page[3])
			elseif atlas and A.Matches(atlas, ATLAS.dividers) then
				A.Rule(region, group)
			end
		end
	end
end

function A.Control(child, group)
	local entries = K.styled[child]
	if entries and next(entries) ~= nil and not (entries.radio or entries.gameBar or entries.redButton) then
		return
	end
	if A.IsRadio(child) then
		K.Style("radio", child, group)
	elseif A.IsBar(child) then
		K.Style("gameBar", child, group)
	else
		local shape = A.ButtonShape(child)
		if shape then
			K.Style("redButton", child, group, shape)
		end
	end
end

function A.Visit(frame, group, state, depth)
	if depth > A.MAX_DEPTH then
		return
	end
	for _, child in ipairs(K.Children(frame)) do
		if state.count >= A.MAX_FRAMES then
			return
		end
		state.count = state.count + 1
		if K.Usable(child) and not ns.Own[child] and not state.skip[child] and not ns.Forbidden(child)
			and type(child.SetCooldown) ~= "function" and type(child.CreateActor) ~= "function" and type(child.SetDisplayInfo) ~= "function" then
			A.Control(child, group)
			A.Regions(child, group)
			A.Visit(child, group, state, depth + 1)
		end
	end
end

function A.Sweep(root, def)
	if not Dark() or ns.Forbidden(root) then
		return
	end
	for _, entry in ipairs(ART[def.name] or {}) do
		ns.EachPart(KEY, "window art", A.Entry, root, def, entry)
	end
	local skip = {}
	for _, text in ipairs(def.skip or {}) do
		local frame = K.Path(text)
		if frame then
			skip[frame] = true
		end
	end
	A.Regions(root, def.group)
	A.Visit(root, def.group, { count = 0, skip = skip }, 1)
	A.Talents(K.Held(root, "TalentsFrame"), def.group)
	if not A.watched[root] then
		A.watched[root] = K.HookScript(root, "OnShow", A.Shown)
	end
end

function A.Shown(root)
	local def = K.roots[root]
	if def and Dark() then
		K.Soon("window art", A.Sweep, root, def)
	end
end

ns.WindowArtSweep = A.Sweep

function ns.WindowArtSpell(frame, group)
	if K.Part(frame, "Button") then
		K.Style("spellSlot", frame, group)
	end
end

function A.Allowed(frame)
	return not K.Dry() and not (InCombatLockdown() and K.Protected(frame))
end

K.Kind("redButton", "window buttons", "buttons",
	function(frame, own, shape)
		own.shape = shape
	end,
	function(frame, own, on)
		local dark = on and ns.ThemeDark()
		if dark and not own.made and A.Allowed(frame) then
			own.made = true
			local box = K.Box(frame, frame, 4, 4, 4, 4)
			K.Outlined(own, frame, box, "panel")
			K.Tint(own, frame, box, "HIGHLIGHT", "accent", 0.25)
			if own.shape ~= "box" then
				K.Glyph(own, frame, box, { layer = "OVERLAY", shape = own.shape, role = "white", alpha = 0.6, size = 8 })
				K.Glyph(own, frame, box, { layer = "HIGHLIGHT", shape = own.shape, role = "accent", alpha = 1, size = 8 })
			end
		end
		for _, which in ipairs(A.STATES) do
			K.Fade(K.State(frame, which), dark and own.made == true)
		end
		K.Reveal(own, dark)
	end)

K.Kind("radio", "radio buttons", "checks",
	function() end,
	function(frame, own, on)
		local dark = on and ns.ThemeDark()
		if dark and not own.made and A.Allowed(frame) then
			own.made = true
			local box = K.Box(frame, frame, 1, 1, 1, 1)
			K.Outlined(own, frame, box, "panel")
			own.dot = K.Tint(own, frame, box, "OVERLAY", "accent", 1, nil, true)
			own.dot.texture:ClearAllPoints()
			own.dot.texture:SetPoint("TOPLEFT", box, "TOPLEFT", 3, -3)
			own.dot.texture:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -3, 3)
			ns.Follow(frame, "SetChecked", A.RadioChanged)
			K.HookScript(frame, "OnClick", A.RadioChanged)
		end
		for _, which in ipairs(A.RADIO) do
			K.Fade(K.State(frame, which), dark and own.made == true)
		end
		K.Reveal(own, dark)
		if own.dot then
			local ok, checked = pcall(frame.GetChecked, frame)
			K.Show(own.dot, dark and ok and not ns.IsSecret(checked) and checked == true)
		end
	end)

K.Kind("darkBox", "window boxes", nil,
	function(frame, own, flag)
		own.target, own.unless = flag.target, flag.unless
	end,
	function(frame, own, on)
		local dark = on and ns.ThemeDark() and not (own.unless and Opt(own.unless) == true)
		if dark and not own.made and K.Usable(own.target) and A.Allowed(frame) then
			own.made = true
			K.Outlined(own, frame, own.target, "panel", false, "dark")
		end
		K.Reveal(own, dark)
	end)

function A.RadioChanged(frame)
	if K.styled[frame] and K.styled[frame].radio then
		K.Again(frame, "radio")
	end
end

function A.BarColour(frame)
	local ok, r, g, b = pcall(frame.GetStatusBarColor, frame)
	if ok then
		return ns.BandFrom(r, g, b)
	end
	return nil
end

K.Kind("gameBar", "status bars", "bars",
	function(frame, own)
		local ok, fill = pcall(frame.GetStatusBarTexture, frame)
		own.fill = ok and K.IsTexture(fill) and fill or nil
	end,
	function(frame, own, on)
		local dark = on and ns.ThemeDark()
		if dark and not own.made and own.fill and A.Allowed(frame) then
			own.made = true
			own.band = ns.BandMake(frame, own.fill)
			own.trough = ns.ThemeCalm(ns.ThemeOutline(ns.Outline(frame, frame)), "trough")
			ns.Follow(frame, "SetStatusBarColor", A.BarChanged)
		end
		local pal = dark and own.band and A.BarColour(frame) or nil
		for _, key in ipairs(A.BAR_ART) do
			K.Fade(K.Part(frame, key), dark and own.made == true)
		end
		K.Fade(own.fill, pal ~= nil)
		if pal then
			ns.BandPaint(own.band, pal)
		else
			ns.BandShow(own.band, false)
		end
		if own.trough then
			ns.SetOutline(own.trough, dark, dark)
		end
	end)

function A.BarChanged(frame)
	if K.styled[frame] and K.styled[frame].gameBar then
		K.Again(frame, "gameBar")
	end
end

K.Kind("spellSlot", "spell slots", "slots",
	function(frame, own)
		local button = K.Part(frame, "Button")
		own.button, own.icon, own.mask = button, K.Part(button, "Icon"), K.Part(button, "IconMask")
	end,
	function(frame, own, on)
		local dark = on and ns.ThemeDark() and Opt("bookPages") ~= true
		local button = own.button
		if dark and not own.made and own.icon and A.Allowed(button) then
			own.made = true
			K.Outlined(own, button, own.icon, "panel")
		end
		for _, key in ipairs(A.SPELL) do
			K.Fade(K.Part(button, key), dark)
		end
		K.Fade(K.Part(frame, "Backplate"), dark)
		K.Unmask(own, "unmasked", own.icon, own.mask, dark)
		if dark then
			K.Crop(own.icon, 0.08)
		elseif own.icon then
			K.Uncrop(own.icon)
		end
		K.Reveal(own, dark)
	end)

K.Kind("talent", "talent slots", "slots",
	function(frame, own)
		own.icon, own.mask = K.Part(frame, "Icon"), K.Part(frame, "IconMask")
		local state = K.Field(frame, "visualState")
		own.state = ns.Finite(state) and state or nil
	end,
	function(frame, own, on)
		local dark = on and ns.ThemeDark() and Opt("bookArt") ~= true
		if dark and not own.made and own.icon and A.Allowed(frame) then
			own.made = true
			K.Outlined(own, frame, own.icon, "panel")
			ns.Follow(frame, "ApplyVisualState", A.TalentState)
		end
		local state = own.state
		K.Fade(K.Part(frame, "StateBorder"), dark and not A.ERROR[state])
		for _, key in ipairs(A.TALENT) do
			K.Fade(K.Part(frame, key), dark)
		end
		K.Unmask(own, "unmasked", own.icon, own.mask, dark)
		if dark then
			K.Crop(own.icon, 0.08)
		elseif own.icon then
			K.Uncrop(own.icon)
		end
		local outline = own.outlines[1] and own.outlines[1].outline
		if outline then
			local r, g, b
			if dark and A.LIT[state] then
				r, g, b = ns.WindowColour(KEY .. ".accent")
			end
			ns.SetOutlineColour(outline, r, g, b)
			ns.SetOutlineAlpha(outline, dark and A.DIM[state] and 0.5 or nil, nil)
			ns.SetOutlineEdges(outline, not (dark and A.ERROR[state]))
		end
		K.Reveal(own, dark)
	end)

function A.TalentState(frame, state)
	local own = K.styled[frame] and K.styled[frame].talent
	if own and not ns.IsSecret(state) and ns.Finite(state) then
		own.state = state
		K.Again(frame, "talent")
	end
end

function A.Talents(talents, group)
	if not talents or ns.Forbidden(talents) or type(talents.EnumerateAllTalentButtons) ~= "function" then
		return
	end
	pcall(function()
		for button in talents:EnumerateAllTalentButtons() do
			if K.Usable(button) and not ns.Forbidden(button) and K.Part(button, "Icon") then
				local own = K.styled[button] and K.styled[button].talent
				if own then
					K.Again(button, "talent")
				else
					K.Style("talent", button, group)
				end
			end
		end
	end)
	if not A.watched[talents] then
		A.watched[talents] = K.HookScript(talents, "OnShow", A.TalentsShown)
	end
end

function A.TalentsShown(talents)
	local root = K.ParentOf(talents)
	local def = root and K.roots[root]
	if def and Dark() then
		K.Soon("talent slots", A.Talents, talents, def.group)
	end
end

function A.Tick(frame)
	if not Dark() or ns.Forbidden(frame) then
		return
	end
	local tick = K.Field(frame, "leftTexture2")
	if K.IsTexture(tick) then
		local r, g, b = ns.WindowColour(KEY .. ".accent")
		pcall(tick.SetDesaturated, tick, true)
		pcall(tick.SetVertexColor, tick, r, g, b, 1)
	end
end

function A.QuestInfo(_, _, _, _, mapView)
	if not Dark() then
		return
	end
	local group = mapView == true and "maps" or "npc"
	for _, name in ipairs(A.QUEST_HEADERS) do
		A.Text(rawget(_G, name), "header", group, true, "questPages")
	end
	local rewards = rawget(_G, "QuestInfoRewardsFrame")
	A.Text(K.Part(rewards, "Header"), "header", group, true, "questPages")
	for _, name in ipairs(A.QUEST_BODY) do
		A.Text(rawget(_G, name), "body", group, true, "questPages")
	end
	for _, key in ipairs(A.REWARD_TEXTS) do
		A.Text(K.Part(rewards, key), "body", group, true, "questPages")
	end
	A.Text(K.Part(rawget(_G, "QuestInfoSealFrame"), "Text"), "body", group, true, "questPages")
end

function A.SetMaterial(frame)
	if Dark() and K.Usable(frame) and not ns.Forbidden(frame) then
		A.Material(frame, "npc")
	end
end

function A.Heading(header)
	for _, region in ipairs({ header:GetRegions() }) do
		if K.IsTexture(region) then
			A.Art(region, "maps")
		elseif K.Usable(region) and type(region.SetTextColor) == "function" and type(region.GetText) == "function" then
			A.Text(region, "header", "maps", true)
		end
	end
end

function A.QuestLog()
	local scroll = rawget(_G, "QuestScrollFrame")
	if not Dark() or not K.Usable(scroll) then
		return
	end
	for _, key in ipairs(A.POOLS) do
		local pool = K.Field(scroll, key)
		if type(pool) == "table" and type(pool.EnumerateActive) == "function" then
			pcall(function()
				for header in pool:EnumerateActive() do
					if K.Usable(header) and not ns.Forbidden(header) then
						A.Heading(header)
					end
				end
			end)
		end
	end
end

function A.Book()
	if Dark() then
		A.Html(rawget(_G, "ItemTextPageText"), "npc", "questPages")
	end
end

function A.Letter()
	if Dark() then
		A.Html(rawget(_G, "OpenMailBodyText"), "npc")
	end
end

function A.Global(name, fn)
	if not A.hooked[name] and type(rawget(_G, name)) == "function" then
		A.hooked[name] = ns.FollowGlobal(name, function(...)
			ns.EachPart(KEY, "page text", fn, ...)
		end) ~= nil
	end
end

function A.TitleColour(text)
	if Dark() then
		A.Text(text, "header", "npc", true, "questPages")
	end
end

function A.BodyColour(text)
	if Dark() then
		A.Text(text, "body", "npc", true, "questPages")
	end
end

function ns.WindowArtHooks()
	A.Global("QuestInfo_Display", A.QuestInfo)
	A.Global("QuestFrame_SetTitleTextColor", A.TitleColour)
	A.Global("QuestFrame_SetTextColor", A.BodyColour)
	A.Global("QuestFrame_SetMaterial", A.SetMaterial)
	A.Global("QuestLogQuests_Update", A.QuestLog)
	local menus = rawget(_G, "MenuTemplates")
	if not A.hooked.menus and type(menus) == "table" and not ns.IsSecret(menus) then
		A.hooked.menus = ns.FollowTable(menus, "CreateSelectionTextures", function(frame)
			ns.EachPart(KEY, "menus", A.Tick, frame)
		end) ~= nil
	end
	local book = rawget(_G, "ItemTextFrame")
	if not A.hooked.book and K.Usable(book) then
		A.hooked.book = K.HookScript(book, "OnEvent", A.Book)
	end
	local letter = rawget(_G, "OpenMailFrame")
	if not A.hooked.letter and K.Usable(letter) then
		A.hooked.letter = K.HookScript(letter, "OnShow", A.Letter)
	end
end

function ns.WindowArtRefresh()
	ns.WindowArtHooks()
	for region, spec in pairs(A.arts) do
		ns.EachPart(KEY, "window art", A.PaintArt, region, spec)
	end
	for region, rec in pairs(A.rules) do
		ns.EachPart(KEY, "dividers", A.PaintRule, region, rec)
	end
	for text, spec in pairs(A.texts) do
		ns.EachPart(KEY, "page text", A.Repaint, text, spec)
	end
	for html in pairs(A.html) do
		ns.EachPart(KEY, "page text", A.Html, html)
	end
	for text, group in pairs(A.headers) do
		ns.EachPart(KEY, "window titles", ns.WindowArtTitle, nil, text, On(group))
	end
	if Dark() then
		for root, def in pairs(K.roots) do
			K.Soon("window art", A.Sweep, root, def)
		end
	end
end

function A.Count(list)
	local count = 0
	for _ in pairs(list) do
		count = count + 1
	end
	return count
end

function A.Status()
	if not Dark() then
		return {}
	end
	local shown = 0
	for _, rec in pairs(A.mirrors) do
		shown = shown + (K.Shown(rec.mirror) and 1 or 0)
	end
	return { ("Modern windows: %d parts of game art hidden, %d dividers, %d texts recoloured, %d titles minimal."):format(A.Count(A.arts),
		A.Count(A.rules), A.Count(A.texts), shown) }
end

function A.Probe(frame, out, depth)
	if depth > A.MAX_DEPTH or #out >= A.PROBE_LINES or ns.Forbidden(frame) or ns.Own[frame] then
		return
	end
	if type(frame.GetRegions) == "function" then
		for _, region in ipairs({ frame:GetRegions() }) do
			local atlas = K.IsTexture(region) and not ns.Own[region] and K.Shown(region) and A.Atlas(region)
			local width, height = K.SizeOf(region)
			local ok, alpha = pcall(region.GetAlpha, region)
			if atlas and ok and ns.Finite(alpha) and alpha > 0 and width and width >= A.PROBE_SIZE and height >= A.PROBE_SIZE and #out < A.PROBE_LINES then
				out[#out + 1] = atlas
			end
		end
	end
	for _, child in ipairs(K.Children(frame)) do
		if K.Usable(child) and K.Shown(child) then
			A.Probe(child, out, depth + 1)
		end
	end
end

function ns.WindowArtProbe()
	local any = false
	for root, def in pairs(K.roots) do
		if K.Shown(root) then
			local out = {}
			A.Probe(root, out, 1)
			if #out > 0 then
				any = true
				print(("%s: %s"):format(def.name, table.concat(out, ", ")))
			end
		end
	end
	if not any then
		print("Windows: no game art is still shown in the open windows.")
	end
end

ns.AddStatus(KEY, A.Status)

ns.ItemMarks.Hear(KEY)
ns.AddStatus(KEY, ns.ItemMarks.Status)
