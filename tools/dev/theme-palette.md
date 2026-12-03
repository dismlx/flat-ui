# Theme palette

This note is for working on the Modern theme, once Starcaller Dark Side. It is not part of the wiki.

The theme is on when `windows.theme` is `"dark"`, shown as **Modern**; code asks `ns.ThemeDark()` or its other name `ns.ThemeModern()`. Every colour the theme paints comes from `FlatUI/ThemePalette.lua`. `windows.palette` picks the palette: `class` (the default) takes the player's class's palette, `starcaller` for a warlock and `neutral` for a class not known; or a palette by id: `starcaller` (the old Starcaller Dark Side), `neutral`, or a class's, such as `shaman`. A value it does not know gives `starcaller`. At load, a profile with `windows.theme` at `"dark"` and no palette gets `starcaller` saved, so a profile from before palettes keeps its look. Its row shows while Theme is Modern, and a change calls `ns.ThemeChanged`, as Theme does.

Starcaller and Neutral are written out by hand. The class palettes are made from one colour each (`CLASSES` in ThemePalette.lua) by `Derive`, on top of Neutral: the colour is the highlight, `edge` 61% of it, `calmEdge` 30%, `troughEdge` 28%, `panel` the backdrop plus 5.5% of it, `rim` and `social` it lightened toward white, the `self` and `crimson` bands it, `broken` the edge, the options window's tone the same shares, and the flourish Starcaller's with the rim and the colour. The files read a colour by its role, when they paint:

| Call | Gives |
| --- | --- |
| `ns.ThemeRole(name)` | r, g, b and, for a role with one, a |
| `ns.ThemeRoleTable(name)` | the `{ r, g, b }` table itself, read only |
| `ns.ThemeRoleHex(name)` | `rrggbb`, lower case |
| `ns.ThemeRoleValue(name)` | a number role |
| `ns.ThemeClassRole(set, token)` | a class's own colour from `classes` or `classText` |
| `ns.ThemeBandStops(name)` | the stops of a named band |
| `ns.ThemeTool(name)` | a class tool's own shade, as a `{ r, g, b }` table |
| `ns.ThemeTone()` | the options window's tone |
| `ns.ThemeFlourish(themed)` | the kill flourish colours; `false` gives Starcaller's, for Flat |
| `ns.ThemePalette()`, `ns.ThemePaletteId()` | the palette in use, and its id |
| `ns.ThemePaletteIds()`, `ns.ThemePaletteName(id)` | every palette's id, in order, and a palette's name |
| `ns.ThemePaletteOfClass(token)` | the palette `class` gives a class |
| `ns.ThemeClassPalette(token)` | a class's own palette table, whatever palette is picked, read only: Starcaller for a warlock, nil for a class with none |

A new palette needs every role and tool role Starcaller has; a check in the suite holds each palette to that, and to text and labels at 7:1 or more on its backdrop, quiet text and titles at 4.5:1 and the highlight at 3:1.

## Roles

| Role | Starcaller | Used for | Read by |
| --- | --- | --- | --- |
| `backdrop` | #070709 | window background | WindowTheme (`general.backdrop`) |
| `panel` | #12080A | buttons, slots, the panel back | WindowTheme (`windows.panel`, back `panel`) |
| `edge` | #7A0A10 | window border, the friends list BattleTag | WindowTheme (`general.border`), SocialTint |
| `accent` | #C8102E | highlight, chosen tab, glow, cursor ring, plate target, aura edges, the cast flash | WindowTheme, CastDark, SetupDrawCasts, UnitBand, WarlockPanel |
| `calmEdge` | #3D0A0E | the calm window edge | WindowTheme (calm `window`) |
| `partEdge` | #232022 | the neutral edge of bag slots and parts | WindowTheme (calm `part`) |
| `troughEdge` | #3A1020 | the edge of a bar's trough | WindowTheme (calm `trough`), XpBar |
| `trough` | #07060A | a bar's trough | WindowTheme (back `trough`), Windows, XpBar |
| `lift` | white at 7% | a lifted back | WindowTheme (back `lift`) |
| `auraBack` | white at 8% | the back of an aura | WindowTheme (back `aura`) |
| `barBack` | #161618 | the body behind a cast bar and a unit frame | CastDark, SetupDrawCasts, UnitBand |
| `portraitBack` | #202022 | behind a portrait | UnitBand |
| `badge` | #D9B44A | the disc of the class badge | UnitBand |
| `rim` | #E8DDFF | the rim of an enemy cast, the edge of a plate | CastDark, SetupDrawCasts, PlatePaint |
| `text` | #F2F0FF | body text, plate health text | WindowTheme |
| `title` | #8A8792 | small uppercase titles | WindowTheme, HudTheme |
| `quiet` | #B8B4BE | quiet text | WindowTheme |
| `label` | #CCC9D1 | labels | WindowTheme |
| `social` | #FF5A6E | Battle.net names | SocialTint, ChatNames |
| `opacity` | 0.94 | the least window opacity | WindowTheme |
| `glowRest`, `glowOver` | 0.22, 0.42 | the glow round a window, at rest and under the mouse | WindowTheme |
| `classes`, `classText` | warlock violet | a class's own colour in place of the game's | WindowTheme |
| `bands` | hostile, self, hero, shadow, crimson, broken | the glowing bar bands | ThemeBand |
| `tone` | the options window's starcaller tone | the options window | PanelLook |
| `flourish` | the kill flourish | the kill flourish | KillFlourishArt |

`mana` and `pet` stay fixed in ThemeBand: they mean mana and your pet, not the look.

## Class tools

A class's own tools, such as the warlock panel, its Shadow Trance pop-up and the DoT marker, paint their own look from `tool`, a set of shades of one colour each palette has:

| Tool role | Starcaller | Used for |
| --- | --- | --- |
| `edge` | #9A8FB0 | the edge of a tool's icons |
| `glow` | #A06EFF | a band of light on a bar (the DoT marker, at 55%) |
| `ring` | #7A2BB3 | a ring or swipe |
| `ringBase` | #5A1E78 | under the ring |
| `popEdge` | #3B1652 | a pop-up's edge |
| `void` | #2A0F3D | a pop-up's shade |
| `popBack` | #1A0A26 | a pop-up's back |
| `voidOut` | #12061C | the dark round a pop-up |
| `text` | #F2E6FF | text on a pop-up |

Starcaller's are written by hand, in the warlock's violet. Every other palette makes its own with `Tool` from one colour, the class's colour or Neutral's highlight: `ring` is the colour, `ringBase` 70% of it, `popEdge` 47%, `void` 34%, `popBack` 21%, `voidOut` 15%, `glow` and `text` it lightened toward white, and `edge` it mixed with a mid grey.

A new class tool follows the same pattern: status colours that carry meaning (ready, missing, a warning) stay fixed in the tool, and everything else is a theme role or a tool role read when it paints, with the palette id in any key that decides whether to paint again.

## Left out of the palette, on purpose

- The warlock tools' status colours: in `NIGHT` in WarlockPanel the next spell's gold, a missing debuff's rose, a channel's cyan and the bar's green, and in WarlockShards the Life Tap and shard warnings.
- `PALETTE` in XpBar: the band of the game's rested colour, the same stops as the `mana` band. The game's experience colour takes the palette's `self` band in Modern.
- Alphas that are a part's own share: `AURA_A` in UnitBand and WarlockPanel, `ROW_ALPHA` in SocialTint, the 0.35 fallback of the glow, `SHARE` in GuideSkinPolestar.
- The neutral text of GuideSkinPolestar, which both themes use.
- Colours that carry meaning: spell schools, dispel types, reaction, power, item quality, bag kinds, threat and ready states.

## Repainting on a change of palette

These keep a colour once painted, so each now notes the palette it painted with and paints again when it changes:

- `ns.ThemeGlowPaint` shades the four textures of a glow again when the palette is not the one it was shaded in.
- `Aura` in UnitBand sets the edge while `outline.r` is nil or still the highlight it set.
- `P.AuraPaint` in WarlockPanel paints again when the palette changes, not only the theme.
- `Suffix` in SocialTint keeps the `|cff` code it wrote, to find it again.
- `A.Palette` in KillFlourishArt: the warlock's flourish starts from Starcaller's in Flat and from the active palette's in Modern; every other class reads its own class palette (accent, rim, tool glow, ringBase and edge) in Modern, whatever palette is picked, and the game's class colour in Flat, or the palette's accent where that colour is near white (every channel over `K.PALE`, 0.9), as the priest's is.

ThemeBand keys its cache by palette id, and PanelLook's `Look.Key` holds it, so both follow a change. CastTicks and CastTime key on `"dark"` but paint fixed colours, not palette ones, so they need nothing.
