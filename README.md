# Flat UI

Flat UI restyles the default interface of WoW: Forever with flat backgrounds and softly shaded bar fills, borderless by default or with thin dark borders, or in the near-black **Modern** theme in your class's colours. It has its own options window and profiles, handles to move and size every frame and window, combat numbers in front of enemy nameplates, and helpers for fights, groups, gear and bags.

![Flat UI in a fight: the player and target frames, the enemy's cast bar, combat numbers in front of the nameplate, proc art beside the character and the action bars](media/flatui-in-play.jpg)

**[Download on CurseForge](https://www.curseforge.com/projects/1750813)** · **[Wiki](https://github.com/dismlx/flat-ui/wiki)** · **[Releases](https://github.com/dismlx/flat-ui/releases)** · **[Changelog](CHANGELOG.md)**

For WoW: Forever 1.60.1 (interface 16001).

## What it does

The options window groups its pages the same way as the list below; each group has a guide on the wiki and a page that lists every setting with its default.

- **[Look](https://github.com/dismlx/flat-ui/wiki/Look)**: borders, backgrounds, bar textures, colours, the UI scale and fonts for everything Flat UI styles, and how its flashes, pops and fades move.
- **[Frames and bars](https://github.com/dismlx/flat-ui/wiki/Frames-and-bars)**: unit frames with portraits and bar sizes of their own, or mirroring another frame, party and raid frames, cast bars with interrupt readiness, the personal resource display and swing timers.
- **[Nameplates](https://github.com/dismlx/flat-ui/wiki/Nameplates)**: flat nameplates with your threat on each enemy, a clear mark on your target, combo points, quest marks and the Overpower window.
- **[Action bars](https://github.com/dismlx/flat-ui/wiki/Action-bars)**: styled buttons, cooldown numbers, proc glows, and bar blocks that line your bars up in one place.
- **[Combat](https://github.com/dismlx/flat-ui/wiki/Combat)**: cooldown icons and pulse, trackers for the buffs and items you must keep up, proc alerts, defensives and absorb shields on you, charges, priority panels and buttons for warlocks, shamans and warriors, enemy cooldowns, and boss alerts with cast bars, warnings and learned timers.
- **[Combat text](https://github.com/dismlx/flat-ui/wiki/Combat-text)**: the game's numbers in front of nameplates and in columns beside your character, warnings, and announcing what you avoid while you tank.
- **[Group](https://github.com/dismlx/flat-ui/wiki/Group)**: party cooldowns, a threat list, your healers' mana, group tools and a ping bar.
- **[Character and gear](https://github.com/dismlx/flat-ui/wiki/Character-and-gear)**: gear comparison with an Overall line, spell tooltips with what your stats give, a hit table and a trinket queue.
- **[HUD](https://github.com/dismlx/flat-ui/wiki/HUD)**: the minimap, buffs and debuffs, quests and loot, messages and timers, experience and reputation bars, and data panels.
- **[Chat and windows](https://github.com/dismlx/flat-ui/wiki/Chat-and-windows)**: chat, tooltips and the game's windows in Flat UI's look, or in the **Modern** theme with a palette for each class, with links to copy and your name in colour.
- **[Bags and items](https://github.com/dismlx/flat-ui/wiki/Bags-and-items)**: one bag window with sections and a search, your bank and other characters away from the banker, and item slots that show more.
- **[Helpers](https://github.com/dismlx/flat-ui/wiki/Helpers)**: errands such as selling, repairs and quests, drink and health macros, a consumables bar, a mount key and aids in the world.
- **[Layout](https://github.com/dismlx/flat-ui/wiki/Layout)**: move and size any frame with `/flatui move`, and move the cast bars, buffs and debuffs on unit frames too, fading, hidden frames and the tooltip's place.

## Install

Flat UI is a core addon, `FlatUI`, and an addon for each of its parts, in a folder named `FlatUI_` and the part's name, such as `FlatUI_Nameplates` or `FlatUI_Bags`. The core holds your settings and profiles, the options window, the setup, moving frames, test mode, the look every part shares and what several parts use; each part needs it and works with it alone. Put in the core with the parts you want, or every part.

1. Download the newest file from [CurseForge](https://www.curseforge.com/projects/1750813) or from the releases of this repository. `FlatUI-<version>.zip` holds the core and every part. The releases also have `FlatUI-Core-<version>.zip`, the core alone, and a zip for each part, such as `FlatUI_Bags-<version>.zip`.
2. Put the `FlatUI` folder, and the `FlatUI_` folder of each part you want, in the `Interface\AddOns` folder of your WoW: Forever install. Keep every Flat UI folder on the same version.
3. Start the game and type `/flatui`.

A part you leave out keeps its settings for when you put it in. Until then it has no tile, test mode sample, box in `/flatui move` or key binding of its own, and the setup walk leaves it out. Its pages and setup steps are gone too, unless parts you have still use some of its settings, such as the Windows look, which also colours Flat UI's own windows; then only those settings show. The [installing guide](https://github.com/dismlx/flat-ui/wiki/Installing) lists every part's folder and the few settings that hide while another part is missing.

The [wiki](https://github.com/dismlx/flat-ui/wiki) has a guide to each group of the options window and a list of every setting with its default.

## Getting started

Every setting starts at **Jon Default**, the author's own profile, and a new character is welcomed with a short setup that walks round the screen, or a ready-made look such as **Modern**, **Modern Healer** or **Modern Tank**, the one that fits your role and talents marked **Suggested**. These commands get you going; the wiki lists [every command](https://github.com/dismlx/flat-ui/wiki/Commands).

| Command | What it does |
| --- | --- |
| `/flatui` | Opens the options window. |
| `/flatui setup` | Walks round your screen in six short stops, fewer with a part left out, and saves what you pick. |
| `/flatui profiles` | Shows the ready-made looks, the Modern looks among them. |
| `/flatui move` | Shows a box for every frame, to move and size it. |
| `/flatui test` | Turns test mode on or off: sample frames while you change options. |
| `/flatui new` | Shows what changed in this version. |
| `/flatui help` | Lists the commands. |

The wiki also covers [getting started](https://github.com/dismlx/flat-ui/wiki/Getting-started), [profiles](https://github.com/dismlx/flat-ui/wiki/Profiles), [test mode](https://github.com/dismlx/flat-ui/wiki/Test-mode) and [troubleshooting](https://github.com/dismlx/flat-ui/wiki/Troubleshooting).

## Development

| Path | What it holds |
| --- | --- |
| `FlatUI/` | The core addon: settings, profiles, the options window, setup, moving frames, fonts, and the helpers and data the parts share. Plain Lua 5.1, no libraries. |
| `FlatUI_*/` | An addon for each part of Flat UI, each needing `FlatUI`. |
| `wiki/` | The wiki, published from `main`. |
| `tools/test/` | `FlatUI_test.lua`, which runs the addon in a simulated client, and `shards.sh`, which runs it in parallel. |
| `tools/dev/` | The code map and the scripts that make the data files and the wiki's settings pages. |
| `extras/Provisions/` | Provisions, a small separate addon of consumable buttons. |
| `media/` | Pictures for this page and CurseForge. |
| `.github/workflows/` | The checks, release and wiki workflows. |

### Run the addon outside the game

`tools/test/FlatUI_test.lua` runs the addon in a simulated client, from the top folder of the repository. It needs Lua 5.4.

```
lua5.4 tools/test/FlatUI_test.lua FlatUI
```

The last line must say `N passed, 0 failed`.

On one core the suite takes over half an hour. `tools/test/shards.sh` runs it in parallel: it shares the blocks of checks out over shards (8 unless you give a number), runs as many at once as you have cores, and merges their results into the same `FAIL` lines and last line as the serial run.

```
tools/test/shards.sh 8 4
```

The first number is the number of shards, the second how many run at once. The **Checks** workflow runs the same shards on GitHub for each pull request and each push to `main`: one job for the parse, Lua 5.1, comment and made-file checks, eight `suite` jobs, and a `checks` job that merges them. It fails if any check fails, a shard stops, or a block of checks ran in no shard or in two. A newer push to the same branch cancels the older run.

Each `TOC.guard` block at the top level runs in one shard only, so it must not need anything another block makes. A block that only makes helpers or data for other blocks is a `TOC.setup`, which runs in every shard; a wrapper whose own code makes helpers for the blocks inside it is a `TOC.kit`, whose own code runs in every shard while its inner blocks are shared out. `tools/test/FlatUI_test_weights.txt` holds how long each block takes, so the shards come out even; the `checks` job keeps a fresh copy as the `suite-weights` artifact.

### Code map

`tools/dev/flatui_map.py` builds the code map of Flat UI as one page: each file with its functions, its settings, its calls to other files, and the game's frames, functions, events and CVars it uses. It needs Python 3, Lua 5.4 and git.

```
python3 tools/dev/flatui_map.py --fetch
```

`--fetch` clones Forever's interface source and the client lists of [wowless](https://github.com/wowless/wowless), which name the game's functions, into `tools/dev/sources`, or brings them up to date. The page is `tools/dev/out/flat-ui-map.html`, with its data beside it.

### Spell data

`FlatUI/SpellData.lua` holds the spell values of the spell lines and the gear comparison. `tools/dev/make_spelltips.py` makes it from the inputs in `tools/dev/spelltips`. After a client build or a hotfix, read the client's spell rows again from a new capture of wowsims/forever (`assets/db_inputs/spell_store_inputs.json`, with GrunzForever's export for the few rows it lacks), then make the file:

```
python3 tools/dev/spelltips_import.py spell_store_inputs.json.gz wow_wowf_1.60.1.70888.sqlite
python3 tools/dev/make_spelltips.py
```

It needs Python 3. `make_spelltips.py --check` writes nothing; it lists every value of the inputs the new rows contradict.

### Rotation data

`FlatUI_ChatAndTooltips/RotationData.lua` holds the WoWSims rotations the gear comparison's **Overall** line counts: each ability's uses a minute and its share of the damage and threat, for each class and spec, and the share of the main hand's swings Heroic Strike and Maul take. `tools/dev/make_rotations.py` makes it from `tools/dev/rotations/data.json`, the results of the WoWSims Classic simulator's command line run with each spec's presets, and `FlatUI/SpellData.lua`, whose keys it matches the abilities to:

```
python3 tools/dev/make_rotations.py
```

It needs Python 3. `--check` writes nothing; it says whether the file is what the data makes.

### Item index

`FlatUI_ChatAndTooltips/ItemIndex.lua` holds the armor and weapons the item finder searches: each item's ID, English name, class and subclass, required level, item level, quality and the classes that may wear it, one string a slot, read only when the finder first searches that slot. `tools/dev/make_itemindex.py` makes it from GrunzForever's export of the client tables (`wow_wowf_1.60.1.70888.sqlite`), leaving out the client's test and placeholder items:

```
python3 tools/dev/make_itemindex.py wow_wowf_1.60.1.70888.sqlite
```

It needs Python 3. `--check` writes nothing; it says whether the file is what the export makes.

### Proc rates

`FlatUI_ChatAndTooltips/ProcRates.lua` holds the proc rates and cooldowns the tooltips show: for weapons, other gear and set bonuses by item ID or set name, and for weapon enchants by the enchant ID in item links, each with its rate a minute or its chance, its cooldown, what sets it off, and whether the rate is an estimate. The numbers come from two simulators by the wowsims team, both under the MIT licence: wowsims/classic at commit 7779ebb for classic items and wowsims/sod at commit 0e3f6ef for Season of Discovery items; only their numbers are used. `tools/dev/make_procrates.py` makes it from `tools/dev/procrates.tsv`, one row a proc with the simulator it comes from (`sim`: `classic` or `sod`) and the line of that simulator's source each number was read from:

```
python3 tools/dev/make_procrates.py
```

It needs Python 3 and Lua 5.4. `--check` writes nothing; it says whether the file is what the rows make. Where a classic row and a Season of Discovery row give the same item ID, enchant ID or set name, the classic row wins, marked as an estimate only when the classic simulator says so. A classic row with the trigger `not modelled` and no numbers is a bonus the classic simulator has but gives no rate for, as the 6-piece bonuses of Magister's Regalia, Vestments of the Devout and Dreadmist Raiment: it gives no line, and the Season of Discovery rows of that name, whose bonuses are not the classic ones, give none either. An item the Season of Discovery simulator models under its Season of Discovery ID takes its classic ID from the `alt_id` column too, with the rate marked as an estimate, unless the classic simulator has rows for that ID, a note of its rows says the rate changed in Season of Discovery or its rows name effects of their own.

### What's new data

`FlatUI/WhatsNewData.lua` holds the newest six versions of `CHANGELOG.md` for the **What's new** window. The newest three versions with notes keep every line; each older one is cut after 40 lines, with a last line that says how many more are in the full changelog. Should the file come to 200000 bytes or more, the oldest versions are cut further first (to 40, then 20, then 10 lines), and the script stops without writing if even that is too much. `tools/dev/make_whatsnew.py` makes it from `CHANGELOG.md`; run it after each change to the changelog:

```
python3 tools/dev/make_whatsnew.py
```

It needs Python 3. `--check` writes nothing; it says whether the file is what `CHANGELOG.md` makes.

### Wiki

The [wiki](https://github.com/dismlx/flat-ui/wiki) is made from the `wiki` folder: a guide for each group of the options window, written by hand, and a settings page for each group that lists every setting with its default. `tools/dev/make_wiki.py` makes the settings pages (`wiki/Settings-*.md`) and the footer from `FlatUI/Config.lua`, `FlatUI/PanelNav.lua`, `FlatUI/PanelTabs.lua` and `FlatUI/FlatUI.toc`; run it after each change to the options:

```
python3 tools/dev/make_wiki.py
```

It needs Python 3 and Lua 5.4. `--check` writes nothing; it says whether the pages are what the options make. A push to `main` that changes the `wiki` folder publishes it to the wiki with `.github/workflows/wiki.yml`, which replaces the whole wiki with the folder.

### Releases

A tag such as `v0.5.49` pushed to the repository, or the **Release** workflow run by hand with a tag and a commit, builds `FlatUI-<version>.zip` with every addon folder, `FlatUI-Core-<version>.zip` with the `FlatUI` folder alone and a zip for each `FlatUI_` folder, and publishes a GitHub release of them with that version's notes from `CHANGELOG.md` (`.github/workflows/release.yml`). The version in every addon's toc must match the tag.

## Credits

The art of the proc alerts follows what [SpellActivationOverlay](https://github.com/ennvina/spellactivationoverlay) by ennvina shows on WoW: Forever. Each proc has the same piece of the game's own spell alert art in the same place and colour, larger and fainter by default, and art from the side is turned a quarter across the top the same way. SpellActivationOverlay is under the MIT licence, Copyright (c) 2022-2026 ennvina. None of its files are in Flat UI, which draws the game's own art.

The spell power, attack power and threat values of the spell lines and the gear comparison are WoW: Forever's own. They come from the game's client data: the spell rows of build 1.60.1.70938 as [wowsims/forever](https://github.com/wowsims/forever) captured them from the game (MIT licence, Copyright (c) 2022 wowsims team), and a few rows of build 1.60.1.70888 from the client tables exported by [GrunzForever](https://github.com/10igma/GrunzForever) (a tool under the MIT licence). Where the server does what the data does not say, they come from Blizzard's development notes and hotfix posts for WoW: Forever, the in-game measurements of wowsims/forever and, where nothing was measured, the rules of its simulator, the downranking estimate of ForeverChanges, the Forever hunter wiki, gunba's notes on Ice Lance and, for a few spells unmeasured on Forever, Warcraft Tavern's Classic threat guide and Classic's rule for Power Word: Shield as Icy Veins and Wowhead Classic give it. The stat keys and rating sizes were checked against data from Efficient Games (https://efficient.games), licensed under CC BY 4.0. Flat UI holds these facts in a file of its own, made from the game's data; none of these projects' code is in it.

The rotations of the gear comparison's Overall line come from [WoWSims](https://github.com/wowsims/classic), the Classic Era simulator by the wowsims team (MIT licence, Copyright (c) 2024 wowsims team): what its command line gives for each spec's own presets in a three-minute boss fight, the bear's from its Season of Discovery sim ([wowsims/sod](https://github.com/wowsims/sod), the same licence) with no runes and Classic Era items. Flat UI holds those numbers in a file of its own, made from the simulator's results, with WoWSims' licences beside the data in `tools/dev/rotations`; none of WoWSims' code is in it.

The item finder's index of armor and weapons comes from the client tables of build 1.60.1.70888 as [GrunzForever](https://github.com/10igma/GrunzForever) (a tool under the MIT licence) exports them. Flat UI holds the items in a file of its own, made from that export; none of GrunzForever's code is in it.

The proc rates and cooldowns of the item tooltips come from the numbers of two simulators by the wowsims team, both under the MIT licence (Copyright (c) 2024 wowsims team): [wowsims/classic](https://github.com/wowsims/classic), the Classic Era simulator, at commit 7779ebb for classic items, and [wowsims/sod](https://github.com/wowsims/sod), the Season of Discovery simulator, at commit 0e3f6ef for Season of Discovery items. Flat UI holds those numbers in a file of its own, made from a table of them with the source line of each, and the licences are beside the rotations in `tools/dev/rotations`; none of their code is in it.

The threat feedback of the nameplates follows what [Threat Plates](https://www.curseforge.com/wow/addons/tidy-plates-threat-plates) by Suicidal Katt and Blacksalsify does: its threat colours and role detection, its warning glow, border colour and threat transparency, its threat value and its target of the enemy. Threat Plates is under the GNU GPL, so none of its code is in Flat UI; Flat UI does the same things in code of its own.

**Questie's tracker** styles the tracker of [Questie](https://github.com/Questie/Questie), the quest helper by Aero, Logon, Muehe, TheCrux (BreakBB), Drejjmit, Dyaxler, Cheeq, TechnoHunter, Yttrium and its other authors. Questie's team offers it under the GNU GPL 3 (its LICENSE.md): it was read only to learn the names of its tracker's frames and when it draws them again, and when it draws icons on nameplates (not while its nameplate icons are off, nor inside an instance on this game), and none of its code is in Flat UI.

Parts of the DoT damage band and its skull on the Warlock page are taken from [DoesItDie](https://github.com/swirllyman/DoesItDie) by swirllyman (MIT licence, Copyright (c) 2026 Joe Greive); its licence is in `FlatUI_Warlock/Licences/DoesItDie.txt`.

The Bags page follows the way well-known bag addons work: one window with sections and a search, the bank and your other characters away from the banker, and quick handling of junk, the bank and clean up. It is code of Flat UI's own, and no other addon's code is in it.

## Licence

MIT. See [LICENSE](LICENSE). The changes of each build are in [CHANGELOG.md](CHANGELOG.md).
