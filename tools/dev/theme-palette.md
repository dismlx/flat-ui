# Theme palette

This note is for working on the Starcaller Dark Side theme and the Modern theme that will grow from it. It is not part of the wiki.

The theme is on when `windows.theme` is `"dark"`; code asks `ns.ThemeDark()`. Every colour the theme paints now comes from `FlatUI/ThemePalette.lua`, which holds one palette, `starcaller`, with today's values. The files read a colour by its role, when they paint:

| Call | Gives |
| --- | --- |
| `ns.ThemeRole(name)` | r, g, b and, for a role with one, a |
| `ns.ThemeRoleTable(name)` | the `{ r, g, b }` table itself, read only |
| `ns.ThemeRoleHex(name)` | `rrggbb`, lower case |
| `ns.ThemeRoleValue(name)` | a number role |
| `ns.ThemeClassRole(set, token)` | a class's own colour from `classes` or `classText` |
| `ns.ThemeBandStops(name)` | the stops of a named band |
| `ns.ThemeTone()` | the options window's tone |
| `ns.ThemeFlourish()` | the kill flourish colours |
| `ns.ThemePalette()`, `ns.ThemePaletteId()` | the palette in use, and its id |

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

## Left out of the palette, on purpose

- The warlock tools' own violets: `NIGHT` in WarlockPanel (but for its aura edge), `K.DARK` in WarlockDotMarker, and WarlockShards. They are the warlock tools' look, for the step that gives class tools roles of their own.
- `PALETTE` in XpBar: the bands of the game's experience and rested colours, the same stops as the `self` and `mana` bands, in either theme.
- Alphas that are a part's own share: `AURA_A` in UnitBand and WarlockPanel, `ROW_ALPHA` in SocialTint, the 0.35 fallback of the glow, `SHARE` in GuideSkinPolestar.
- The neutral text of GuideSkinPolestar, which both themes use.
- Colours that carry meaning: spell schools, dispel types, reaction, power, item quality, bag kinds, threat and ready states.

## Before a second palette

Today only one palette exists, so nothing switches it. These places keep a colour once it is painted and must repaint when the palette changes:

- `ns.ThemeGlow` shades its four textures when it makes them (`Shade` in WindowTheme).
- `Aura` in UnitBand sets the edge colour only while `outline.r` is nil.
- `P.AuraPaint` in WarlockPanel returns early while `look.dark` is the same.
- `Suffix` in SocialTint finds the current edge's `|cff` code to swap it back; it needs the code it wrote.
- CastTicks and CastTime build their cache keys from `"dark"`; they need the palette id in them.
- `A.Palette` in KillFlourishArt starts from the active palette's flourish in either theme, and only a warlock in the dark theme keeps all of it.

ThemeBand keys its cache by palette id and PanelLook's `Look.Key` holds the palette id, so both already follow a change.
