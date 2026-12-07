Flat UI is plain Lua 5.1 for the WoW: Forever client 1.60.1 (interface 16001), with no libraries. The source is at https://github.com/dismlx/flat-ui. This page covers the files made from data, the code map, releases and this wiki. The data sources and their licences are in the README: https://github.com/dismlx/flat-ui/blob/main/README.md.

## Running the addon outside the game

`tools/test/FlatUI_test.lua` runs the addon in a simulated client, from the top folder of the repository. It needs Lua 5.4.

```
lua5.4 tools/test/FlatUI_test.lua FlatUI
```

The last line must say `N passed, 0 failed`. The suite reads `FlatUI/FlatUI.toc` and then the toc of every `FlatUI_` folder beside it, in the order the game loads them: an add-on after the ones it depends on.

On one core the suite takes over half an hour. `tools/test/shards.sh` runs it in parallel: it shares the blocks of checks out over shards (8 unless you give a number), runs as many at once as you have cores, and merges their results into the same `FAIL` lines and last line as the serial run.

```
tools/test/shards.sh 8 4
```

The first number is the number of shards, the second how many run at once. The **Checks** workflow runs the same shards on GitHub for each pull request and each push to `main`: one job for the parse, Lua 5.1, comment and made-file checks, eight `suite` jobs, and a `checks` job that merges them. It fails if any check fails, a shard stops, or a block of checks ran in no shard or in two. A newer push to the same branch cancels the older run.

Each `TOC.guard` block at the top level runs in one shard only, so it must not need anything another block makes. A block that only makes helpers or data for other blocks is a `TOC.setup`, which runs in every shard; a wrapper whose own code makes helpers for the blocks inside it is a `TOC.kit`, whose own code runs in every shard while its inner blocks are shared out. `tools/test/FlatUI_test_weights.txt` holds how long each block takes, so the shards come out even; the `checks` job keeps a fresh copy as the `suite-weights` artifact.

## The core and the module add-ons

`FlatUI/` is the core: settings, profiles, the options window and the rows and pages of every module in `Config.lua`, setup, test mode, moving frames, fonts, and the helpers and data several parts use. Every other part is an add-on of its own, `FlatUI_` and its name, with one module of `MODULE_ORDER`, or `castbars`, `resource` and `swing` for cast bars; `fonts` and `movers` stay in the core. Its toc has `## Dependencies: FlatUI`, and `## OptionalDeps` for the parts it must load after, and lists first a file of its folder's name. That file points the add-on's own table at the core's, which `Core.lua` puts in the global `FlatUI`, so every file reads and writes one `ns` as before. Its keys go in a `Bindings.xml` in its own folder, under the **Flat UI** heading; a key two parts share, as **Flat UI bags: clean up** for Bags and Windows, goes in the core's.

A helper that two parts use lives once in the core, never in a module: modules load after the core, so a module that set the same `ns` name would replace the core's for every part. The core has made them by the time a module's files run, so a module can bind the ones it calls to locals as its file loads, as `local TipLines = ns.ItemTipLines` in `GearModel.lua`. These core files hold such helpers:

| File | What the parts share |
| --- | --- |
| `ActionButtons.lua` | `ns.ButtonAction` and `ns.HotkeyText`, the action and the hotkey text of a button |
| `ButtonGlow.lua` | The proc glow on buttons: `ns.ProcGlowOwn`, `ns.ProcGlowSoft`, `ns.ProcGlowSoftFit`, `ns.ProcGlowTint`, and `ns.ButtonGlowKit` for Trackers |
| `AuraTime.lua` | Time text of auras and totems: `ns.AuraWarnAt`, `ns.AuraTenthsAt`, `ns.AuraTimeFollow`, `ns.TotemTimeText`, `ns.TotemTimeNote` |
| `DataTips.lua` | `ns.DataTips`, the tooltips of the data texts, with `ns.PerfColour`, `ns.PutInChat` and `ns.OpenAfterFight` |
| `MapAddons.lua` | Other add-ons' minimap buttons: `ns.MapAddonScan`, `ns.MapAddonFresh`, `ns.MapAddonButtons` |
| `SpellBook.lua` | `ns.SpellKnown`, `ns.SpellRanks`, `ns.SpellBookList`, `ns.ActionSpell`, `ns.BarSpells` and `ns.SpellBookKit` |
| `GearSheet.lua` | `ns.ItemTipLines`, the lines of an item's tooltip, and `ns.AvoidSheet` |
| `ItemMarks.lua` | Item levels and marks on item slots: `ns.ItemMarks`, `ns.ItemLevelOf` |
| `BagSort.lua` | `ns.BagSort`, the clean up of your bags, with its key and the give-back of the clean-up direction |
| `GroupFrames.lua` | `ns.PartyFrames`, `ns.IsRaidFrame`, `ns.IsGroupFrame` |
| `FrameHold.lua` | `ns.FrameHold`, which holds a frame of the game hidden, for Hidden frames and the totem bar of Unit frames |
| `ThreatJudge.lua` | `ns.ThreatMobs`, which judges who holds each enemy, and `ns.ThreatOtherTank` |
| `InterruptWatch.lua` | Your interrupt and its cooldown: `ns.InterruptReady`, `ns.InterruptSpell`, `ns.InterruptStatusLines` and the rest |
| `BarSwitches.lua` | The game's action bar switches: `ns.BarTurnOn`, `ns.BarSwitchQueue`, `ns.BarSwitchQueued`, `ns.BarSwitchesNow`, and their give-back |
| `ErrandsMerchant.lua` | Junk, selling and the sell and keep lists; Errands adds its events, words and help lines with `E.MerchantJoin` |
| `GoldSession.lua` | The gold of this session: `ns.SessionMoney`, `ns.SessionSince`, `ns.SessionRestart` |
| `Tracking.lua` | Also `ns.TotemInfo`, `ns.TotemSlotHidden`, `ns.PlateUnitFrame`, `ns.PartyMembers`, `ns.PartyStyleMembers`, `ns.AbilitiesUndone`, `ns.CombatWithheld` |
| `IconRow.lua` | Also `ns.SOUND_FILES`, `ns.TrackerSoundFile`, `ns.CombatCueSoundPicked` |
| `ThemePalette.lua` | Also `ns.GAME_DEBUFF` and `ns.GameDebuffColour` |
| `ClassKit.lua` | Also `ns.TrackerTarget` |
| `GiveBack.lua` | Also the give-back of item comparison and quest page contrast, and of the party and raid options and combat text settings of a part that is not installed |
| `Core.lua` | Also `ns.CheckSlash`, `ns.TestIconsSlash`, `ns.AnnounceSend`, `ns.DefensivesSeenText`, and `ns.TankFury` and `ns.TankAuto` for `ns.PlayerRole` |

`Config.lua` holds every module's rows, so `ns.Get` answers for a module that is not loaded too. `Core.lua` decides what such a module leaves out:

- `ns.Installed(key)` is true for a key that is no module's, and for a module's key once its add-on has registered it. Home tiles, module switches, test mode samples, `/flatui move` boxes and `/flatui help` lines follow it.
- `ns.PathInstalled(path)` asks it about the module the path starts with, but also passes the rows `CORE_READS` marks `true`, which the core reads itself: the **Windows** look, which also colours Flat UI's own windows.
- `ns.RowShown(path)` decides which rows the options window, search, Home and setup show. It also shows a row `CORE_READS` names an installed reader for, such as `unitframes.numberStyle`, which the nameplates use, so a setting an installed part still reads stays in reach. `ns.PageHasRows` and `ns.SectionShown` keep only the pages and sections with a row to show.
- `ns.StepInstalled(step)` keeps a setup step while the module of its first row is loaded. A step with a `bare` table stays without that module while one of its rows shows, under the bare `title` and `draw`; `S.StepShown` decides. The walk leaves out values whose path is not installed, a part left with too few cards and a stop left with no part.
- `needsPart` on a row names another module it works through. While that module is not installed, `ns.PathInstalled` and `ns.RowShown` leave the row out, and a ready-made look names that module. The rows of the **Sparkles** page keep their `general.` paths through `page = "general"` and name their own part, `sparkles`, this way.
- `READERS` names the modules that refresh when a setting of another module changes. While the setting's own module is not installed, the readers `CORE_READS` names for it refresh too.
- A `/flatui` word of a module that is not installed prints "Flat UI: Bags is not installed." A module's key does that by itself; any other word goes in the word map of the slash handler in `Core.lua`. The core answers `check` and `test icons` when no module takes them.
- `ns.ClickPathReporter(fn, key)` adds a line to `/flatui status`. The lines keep one order whatever loads: those with no key first, then `hud`, `fade`, `movers`, `barblock`, `errands` and `consumables`.

A file that reads another module's setting asks first whether that module is there, with `ns.Enabled` or `ns.Installed`, unless `CORE_READS` lists the setting for the reader's module.

## Code map

`tools/dev/flatui_map.py` builds the code map of Flat UI as one page: each file with its functions, its settings, its calls to other files, and the game's frames, functions, events and CVars it uses. It needs Python 3, Lua 5.4 and git.

```
python3 tools/dev/flatui_map.py --fetch
```

`--fetch` clones the game's interface source and the client lists that name the game's functions into `tools/dev/sources`, or brings them up to date. The page is `tools/dev/out/flat-ui-map.html`, with its data beside it.

The map reads `FlatUI.toc` and then every module's toc, in the order the game loads them, and sorts the files into areas, listed in `AREAS` in the script. Each file must be in one of them, or match one of `AREA_PATTERNS`: `SetupDraw*` goes to setup, and `FlatUI_*`, the file each module's toc lists first, to the core. A file in none stops the script, which names the file. Add a new file to its area with the change that adds it.

## Files made from data

Each of these files is made by a script in `tools/dev`, and each script takes `--check`, which writes nothing and says whether the file is what its inputs make. They need Python 3.

| File | Script | Made from |
| --- | --- | --- |
| `FlatUI/SpellData.lua` | `make_spelltips.py` | The client's spell rows in `tools/dev/spelltips`, read again with `spelltips_import.py` after a client build or a hotfix. `--check` lists every value the new rows contradict. |
| `FlatUI_ChatAndTooltips/RotationData.lua` | `make_rotations.py` | The simulated rotations in `tools/dev/rotations/data.json` and the keys of `FlatUI/SpellData.lua`. The gear comparison's **Overall** line counts them. |
| `FlatUI_ChatAndTooltips/ItemIndex.lua` | `make_itemindex.py` | An export of the client's item tables. The item finder searches it. |
| `FlatUI_ChatAndTooltips/ProcRates.lua` | `make_procrates.py` | The proc rates and cooldowns in `tools/dev/procrates.tsv`, each with its source line. The item tooltips show them. |
| `FlatUI/WhatsNewData.lua` | `make_whatsnew.py` | The newest six versions of `CHANGELOG.md`, for the **What's new** window, and for each the settings that came in it, from `tools/dev/row_since.tsv`. Run it after each change to the changelog or to the settings in `Config.lua`; it needs Lua 5.4. |

`tools/dev/row_since.tsv` holds the first version of every setting. It is kept by the script: a setting it has not seen gets the version in `FlatUI.toc`, and a setting gone from `Config.lua` leaves it. Commit it with the change.

```
python3 tools/dev/spelltips_import.py spell_store_inputs.json.gz wow_wowf_1.60.1.70888.sqlite
python3 tools/dev/make_spelltips.py
python3 tools/dev/make_rotations.py
python3 tools/dev/make_itemindex.py wow_wowf_1.60.1.70888.sqlite
python3 tools/dev/make_whatsnew.py
```

## This wiki

The wiki is made from the `wiki` folder of the repository. The guide pages are written by hand. The settings pages (`wiki/Settings-*.md`) and the footer are made by `tools/dev/make_wiki.py` from `FlatUI/Config.lua`, `FlatUI/PanelNav.lua`, `FlatUI/PanelTabs.lua` and `FlatUI/FlatUI.toc`. Run it after each change to the options. It needs Python 3 and Lua 5.4.

```
python3 tools/dev/make_wiki.py
```

`--check` writes nothing; it says whether the pages are what the options make. A push to `main` that changes the `wiki` folder publishes it to the wiki (`.github/workflows/wiki.yml`), and the workflow can also be run by hand from the Actions tab. Each publish replaces the whole wiki with the folder, so change pages in the repository: an edit made on the wiki itself is gone at the next publish.

## Theme palettes

The **Modern** theme (`windows.theme` at `"dark"`) takes every colour it paints from `FlatUI/ThemePalette.lua`, and `windows.palette` picks the palette: `class`, the default, gives the palette of the player's class, or a palette is picked by its id. Code asks for a colour by its role when it paints, such as `ns.ThemeRole("edge")` or `ns.ThemeTool("ring")`, never for a number of its own, and puts `ns.ThemePaletteId()` in any key that decides whether to paint again, so a change of palette shows at once.

- **A new class palette** is one line in `CLASSES` at the top of `ThemePalette.lua`: the class token, its id, its name and one colour. The rest of the palette is made from that colour. Add its id to the **Palette** choices in `Config.lua`, then run `make_wiki.py`.
- **A hand-made palette** is a table in `PALETTES` with every role Starcaller has, and its id in `ORDER`.
- **A class's own tools** paint their look from the tool roles of the palette and keep their status colours, such as ready or missing, fixed. The warlock panel, its Shadow Trance pop-up and the DoT marker are the model.

The suite holds every palette to every role and tool role, to readable text and highlight on its backdrop, and checks that a change of palette repaints what keeps a colour. `tools/dev/theme-palette.md` lists the roles, the shares a class palette is made with, and what was left out of the palettes on purpose.

## Motion

`Motion.lua` (`ns.Motion`) is the shared motion kit. `M.Ease` holds the easings (`outQuad`, `outCubic`, `inOutSine`, `inOutCubic`, `outBack`), `M.TIME` the standard times, and `M.To`, `M.Fade`, `M.Pop`, `M.Flash`, `M.Breathe` and `M.Glide` move a value from where it is now, so a fade turned back half way goes back from there. One frame drives them and only runs while something moves. `M.Smooth` sets the smoothing of an animation, and `M.Play` plays an animation group, a quarter slower for Calm and not at all for Off. **Motion** on the Flat UI page (`general.motion`) scales them: `M.Time` and `M.Amount` give the time and the movement for Full, Calm and Off, and `M.Curve` drops the spring for Calm. `ns.MotionChanged`, run when the setting changes, ends every move under way for Off and fits the breaths under way to Full or Calm. New animations go through the kit rather than their own timers and easings.

## Killing blow flourish

`KillFlourishArt.lua` is the engine, `KillFlourishClasses.lua` holds eight of the nine flourishes and `KillFlourish.lua` decides when one plays. `A.CHOREO[token]` is a class's flourish: its `name`, `hit` (when it strikes, and its sound plays), `ends` (no later than `K.END`, 1.4 seconds) and its `pieces`. The warlock's soul harvest stays in the engine file. **Class flourish** (`killflourish.style`) picks one, and a class's textures are made the first time it is wanted, out of combat.

- A piece is one texture or text: `file`, `layer` and `sub`, `blend`, a colour `role` that `A.Palette` gives, `size` or `width` and `height` in P (the target portrait's height times **Size**), `at = "face"`, and as needed `off` (an offset in P), `angle` (square pieces only), `spin` (turned to another angle each time), `tilt` (the whole pose turned a little each time), `lean` (mirrored when your frame is right of the target's), `mirror` (also mirrored on `"even"` or `"odd"` plays), `only = "target"` (left out of the small flourish), `elite`, `glow` and `plain` (how it looks in **Flat**), `dark` (left out in **Flat**) and `still` (its picture with **Motion** at **Off**: alpha, size and angle).
- Its `groups` are animation groups of `A.Step(kind, from, to, t0, t1, phase, smooth, extra)`: `alpha`, `scale`, `scalex` and `scaley` (with an `origin`), `turn`, `move` (`unit = "p"`, and `arrive` for a move that ends where the piece rests), `curve` (four `points` in P) and the warlock's `fly`. The phases of a group play one after another, and different kinds of change go in separate groups.
- **Calm** keeps every time, halves each scale change, move, turn and curve, uses an alpha step's `calm` values where it has them, and makes the soul's arc half as high. **Off** plays no group: each piece with a `still` shows at once where its `arrive` moves end, or at its `off` place when it has none, for `K.STILL` seconds.
- `tools/dev/media_flourish.py` draws `Slash.tga`, `Shard.tga`, `Bolt.tga` and `Arrow.tga` into `FlatUI/Media`, and `--check` says whether the files are what it draws. It needs Python 3 only.

## Class tools

The warlock, shaman and warrior pages are built from one kit:

- `ClassKit.lua`: `Kit.Core` gives a class its spell list, the order kept for each character, the picker's rows and the page's list rows; `Kit.Visuals` draws edges, dashed edges and bars; `Kit.Buttons` makes secure buttons, their looks and the fight queue; `Kit.Module` registers the module, its events, `/flatui <class>`, status and test mode; `Kit.Texts` and `Kit.PickerK` hold its chat lines and the picker's words; `Kit.Class` puts them together for a class.
- `ClassPicker.lua`: `Kit.Picker`, the spell list window, where spells are ticked, moved with the arrows and dragged.
- `ClassPanel.lua`: `Kit.Panel`, the priority panel. Each spell in the class's data has a kind: `debuff` (on the target, `any` for anyone's, `stacks` to build), `buff` (on you), `cooldown` (ready or cooling), `usable` (lit while the game lets you use it) or `proc` (a buff with `need` stacks). Out of a fight it reads auras; in a fight, where the game hides them, it counts buffs and debuffs from your casts with the spell's `du`. A cooldown the game will not give is counted from your last cast with its `cd`. A `proc` has no cast to count, so it waits while auras are hidden. A class can add `Blocked` (a spell that cannot be cast now, such as a warrior's stance), `MarkOf` (the short word shown for it) and `AfterLayout` (drawing under the panel, such as the warrior's rage bar). The next spell's growth and the stack counts go through the motion kit.
- `ClassButtons.lua`: `Kit.ButtonRow`, a row of buttons that cast a chosen spell, where a right-click out of a fight picks the next one of the same kind, with an `info` callback for its time, charges and light.

A new class is a data file with its spell families, its default order and its button choices, and a file that calls `Kit.Class` and adds its buttons. Both go in an add-on of the class's own, `FlatUI_` and the class, whose toc depends on `FlatUI` and lists its folder's file first and then the data file, and in the code map's `AREAS`. The class also needs its page in `Config.lua`, its frames in `Movers.lua`, its key in `MODULE_ORDER` in `Core.lua`, its step in `SetupSteps.lua`, its place in `PanelNav.lua`, and the spots of its panel and buttons in `CLASS_SPOTS` in `SetupProfiles.lua`, so the Modern looks place them. The warlock keeps its own DoT panel, which also counts DoT damage still to come; it takes its spell list, picker, button and drawing helpers from the kit.

## Ready-made looks

`FlatUI/SetupProfiles.lua` holds the ready-made looks in `ns.SETUP_PROFILES`, in the order the tiles show. Each has an `id`, a `label` (the profile it makes), a `line` and `values`, a table of setting paths. `S.Presets` in `Setup.lua` checks every value once: one with no setting, one a profile never sets, one no setup step has or one the setting does not take is left out and reported. A look's values must differ from the defaults, outside Jon Default, whose values are the defaults.

- `movers` lists frame positions, as `/flatui move` saves them, and `screen` the width, height and UI scale they were made at; `ns.FitSpots` fits them to the player's screen when the look is picked.
- `blocks = true` lets a look set the `barblock.*` rows.
- `base = true` marks Jon Default, whose positions a new install and **Create** start from.
- `only` names the one character a look is made for; `shared` is its line for everyone else, and without it no one else sees the look. `version`, `was` and `wasSpots` let a look made for a character offer its update again.

**Modern**, **Modern Healer** and **Modern Tank** are built from Starcaller: the value tables `MODERN`, `MODERN_HEALER` and `MODERN_TANK` are Starcaller's values with its palette and unit frame border colours left out and the Damage, Healer or Tank look's rows on top, written out in full. `ModernSpots` copies Starcaller's positions and puts `CLASS_SPOTS` and the role's `ROLE_SPOTS` on top. The looks go in just before Starcaller, which stays last.

`S.Recommend` picks the **Suggested** look: a group role or a tank aura first, then **Large** or **Minimal** for the scale, the Classic experience or a small screen, then `ns.PlayerRole()` (a tank stance or form, the nameplate threat role, the talent tree with the most points, then the class) for **Modern Tank**, **Modern Healer** or **Modern**, and **Standard** with no class.

`S.Listed` leaves out a look whose values all belong to parts that are not installed, unless it also has `base`, `movers`, `screen`, `bars`, `trackers` or `blocks`, and `S.Noted` adds a note such as "Not installed here: Nameplates." to the line of a look that sets some of them. A **Suggested** look that is left out falls back to **Standard**.

## Releases

A tag such as `v0.5.47` pushed to the repository, or the **Release** workflow run by hand with a tag and a commit, builds `FlatUI-<version>.zip` with every add-on folder, `FlatUI-Core-<version>.zip` with the `FlatUI` folder alone and a zip for each `FlatUI_` folder, and publishes a GitHub release of them with that version's notes from `CHANGELOG.md` (`.github/workflows/release.yml`). The version in every add-on's toc must match the tag.

Every setting, with its default: start at [Settings: Look](Settings-Look), or see the full list on [Home](Home).
