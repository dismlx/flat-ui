Flat UI is an add-on for WoW: Forever, client 1.60.1 (build 71346, interface number 16001). This page shows how to get it, put it in place, update it and take it out again.

## What you need

- WoW: Forever on client 1.60.1. Flat UI's interface number is 16001, the number this client uses.
- Nothing else. Flat UI needs no other add-on and no libraries.

## The core and the parts

Flat UI is a core add-on, `FlatUI`, and an add-on for each of its parts, in a folder named `FlatUI_` and the part's name. The core holds your settings and profiles, the options window, the setup, moving frames, test mode, fonts, the look every part shares and what several parts use, such as proc glows on action buttons, item levels and junk selling. Every part needs the core; no part needs another part. Put in the core with the parts you want, or all of them.

| Folder | Part | What it holds |
| --- | --- | --- |
| `FlatUI_AbsorbShields` | Absorb shields | Absorb shields shown on your frames and bars. |
| `FlatUI_ActionBars` | Action bars | Flat action buttons and Flat UI's own action bars, with their text, states and effects. |
| `FlatUI_Bags` | Bags | One bag window with sections and a search, and the bank. |
| `FlatUI_BarBlock` | Bar block | Keeps the action bars you choose together in one block. |
| `FlatUI_BossAlerts` | Boss alerts | Cast bars, warnings and learned timers in boss fights. |
| `FlatUI_CastBars` | Cast bars | Cast bars, swing timers and the personal resource display. |
| `FlatUI_Charges` | Charges | A bar of your buffs with charges and stacks. |
| `FlatUI_ChatAndTooltips` | Chat and tooltips | Flat chat and tooltips, with spell lines, the gear comparison and the item finder. |
| `FlatUI_ClassAndItemBars` | Class and item bars | Places the class and item bars you pick around your action bars. |
| `FlatUI_CombatText` | Combat text | Flat UI's own combat text, with its cues for avoids, pets and announcements. |
| `FlatUI_ConsumablesBar` | Consumables bar | A bar of buttons for your consumables. |
| `FlatUI_CooldownPulse` | Cooldown pulse | Shows an icon in the middle of the screen when a spell or item is ready again. |
| `FlatUI_Cooldowns` | Cooldowns | Cooldown text on buttons and the row of cooldown icons. |
| `FlatUI_DataPanels` | Data panels | Panels of text across the screen, such as bag space, gold and durability. |
| `FlatUI_DefensivesOnYou` | Defensives on you | Icons for the defensive cooldowns on you. |
| `FlatUI_DrinkAndHealthMacros` | Drink and health macros | Two macros, Flat UI Drink and Flat UI Health, kept up to date with your best items. |
| `FlatUI_EnemyCooldowns` | Enemy cooldowns | Enemy cooldowns by their nameplates and frames. |
| `FlatUI_Errands` | Errands | Help with vendors, loot, trainers, quests and other errands. |
| `FlatUI_Fading` | Fading | Fades the frames you choose until you need them. |
| `FlatUI_GroupTools` | Group tools | Ready check and pull timer buttons for your group. |
| `FlatUI_HealerMana` | Healer mana | The mana of the healers in your group. |
| `FlatUI_HiddenFrames` | Hidden frames | Keeps the game frames you tick hidden. |
| `FlatUI_KillingBlowFlourish` | Killing blow flourish | A short flourish on screen when you land a killing blow. |
| `FlatUI_MinimapAndHUD` | Minimap and HUD | The minimap, experience bar, error text and other parts of the screen. |
| `FlatUI_MountKey` | Mount key | One key that mounts you. |
| `FlatUI_Nameplates` | Nameplates | Flat nameplates with health colours, threat, cast text, marks and quest icons. |
| `FlatUI_PartyCooldowns` | Party cooldowns | Your party's cooldowns beside their frames. |
| `FlatUI_PingBar` | Ping bar | A bar of ping buttons. |
| `FlatUI_QuestLines` | Quest lines | Follows long quest lines step by step. |
| `FlatUI_Shaman` | Shaman | A priority panel and buttons for a shaman's shields, shocks, strikes and totems. |
| `FlatUI_Sparkles` | Sparkles | Sparkle on quest items, a glow on the nearest object and stars on your character. |
| `FlatUI_ThreatList` | Threat list | A list of the enemies you have threat on. |
| `FlatUI_Tooltip` | Tooltip | Puts the tooltip where you want it. |
| `FlatUI_Trackers` | Trackers | Tracker icons for buffs, debuffs and cooldowns, with proc alerts. |
| `FlatUI_TrinketQueue` | Trinket queue | Puts on the best trinket of your list while the one you wear is on cooldown. |
| `FlatUI_UnitFrames` | Unit frames | Flat unit frames for you, your target, your group and the rest. |
| `FlatUI_Warlock` | Warlock | Warlock tools: DoT timing, soul shards and summons. |
| `FlatUI_Warrior` | Warrior | A priority panel, a marked rage bar and buttons for a warrior's shouts and stances. |
| `FlatUI_Windows` | Windows | Flat game windows, the character sheet and the bag clean-up button. |
| `FlatUI_YourBuffs` | Your buffs | Short buffs you cast, with their time left. |

A few settings work through another part, so they hide while that part is missing:

- **Cast bars**: the flat cast bar and **Cast time** of nameplates, and **Your interrupts** and **Announce your interrupts** of **Combat text**.
- **Trackers**: **Glow on procs** of the cooldown icons, **Buffs that have a tracker** of **Your buffs**, and the proc rows of **Fading** and **Bar block**.
- **Action bars**: **Mark action buttons** of **Trackers**.
- **Chat and tooltips**: the hit table on enemy tooltips.
- **Minimap and HUD**: the experience bar of **Fading**.
- **Hidden frames**: hiding a frame of the game in `/flatui move`.

`/flatui sort` is a command of **Windows**, and `/flatui sell` and `/flatui keep` are commands of **Errands**.

## Download

You can get Flat UI from two places.

### CurseForge

Download the newest file from Flat UI's CurseForge page: https://www.curseforge.com/projects/1750813. It holds the core and every part.

### GitHub releases

Each version is on the releases page: https://github.com/dismlx/flat-ui/releases

Under Assets:

- the zip named after the version, such as `FlatUI-0.5.66.zip`, holds the core and every part;
- `FlatUI-Core-0.5.66.zip` holds the core alone;
- a zip for each part, such as `FlatUI_Bags-0.5.66.zip`, holds that part alone.

Do not take the "Source code" zip: it holds the whole project, not the add-on folders on their own.

## Put it in place

Do this with the game closed.

1. Open the zip. The full zip holds the `FlatUI` folder and a `FlatUI_` folder for each part.
2. Copy the `FlatUI` folder, and the `FlatUI_` folders of the parts you want, into the `Interface\AddOns` folder of your WoW: Forever install. Leave out any part you do not want.
3. Check the paths. Each must end in `Interface\AddOns\` and the folder's name, with the toc of the same name straight inside it, such as `Interface\AddOns\FlatUI\FlatUI.toc` or `Interface\AddOns\FlatUI_Bags\FlatUI_Bags.toc`. A folder named `FlatUI-0.5.64`, or a `FlatUI` folder inside another `FlatUI` folder, does not load.
4. Start the game. At the character list, the **AddOns** button lists **Flat UI** and each part, as **Flat UI: Bags**. Make sure the ones you want are ticked.
5. Log in and type `/flatui`. The options window opens.

## Your first login

- A new character with no profile is greeted by the welcome screen, with a picture of their own frame while the Unit frames part is in, and a short setup. See [Getting started](Getting-started).
- A new install does not show **What's new**, since the welcome screen and setup walk you through Flat UI.
- Every setting starts at the settings of the **Jon Default** look, with its frame positions fitted to your screen. See [Profiles](Profiles).

## Updating

1. Close the game.
2. Delete the old Flat UI folders from `Interface\AddOns`: `FlatUI` and every `FlatUI_` folder.
3. Put the new folders in their place, as above, all from the same version. `/flatui status` names any Flat UI add-on on another version.

Your settings stay. The game saves them outside the add-on folders, so deleting or replacing a folder does not touch them.

Updating from 0.5.63 or older: that version was one `FlatUI` folder with every part inside. Take the full zip, so every part stays; with the core alone, every part is gone until its folder is put in.

After an update, the first login on the account shows **What's new**: what changed in each version since the one you last played. **What's new after an update**, on the **Options and setup** tab of the **Flat UI** page, can make that one line in chat, or nothing. `/flatui new` opens the window at any time.

The full list of changes is in the changelog: https://github.com/dismlx/flat-ui/blob/main/CHANGELOG.md

## Turning it off or taking it out

- To try the game without Flat UI, untick **Flat UI** in the **AddOns** list at the character list. Its parts need it, so they do not load either.
- To take it out for good, first type `/flatui giveback`, so the game gets back its own settings, then delete the `FlatUI` folder and every `FlatUI_` folder from `Interface\AddOns`.
- To keep Flat UI but drop a part of it, turn that part's switch off in the options window. Each module has its own switch, at the top of its page and on its tile on **Home**. Or untick the part at the character list, or delete its folder: until it is back it has no tile, test mode sample, box in `/flatui move` or key binding of its own, and the setup walk leaves it out. The **Flat UI bags: clean up** key is the core's, for Bags and Windows alike; with both out, it says "Flat UI: Bags is not installed." Its pages and setup steps go too, unless parts you have still use some of its settings, such as the **Windows** look, which also colours Flat UI's own windows; then only those settings show. Its settings wait for it. `/flatui giveback` still gives back what it changed in the game's settings, apart from the macros of **Drink and health macros**, the **In-game navigation** of **Errands** and the game settings changed for the quest item sparkle of **Sparkles**: type it before you take out any of those.

## Check that it works

Type `/flatui status`. The first lines name the version and the profile in use, as "Flat UI 0.5.66" and "Profile: Default", and a line follows for each part of Flat UI. A line "Not installed:" names the parts whose add-ons are not loaded. If something looks wrong, see [Troubleshooting](Troubleshooting).

Next: [Getting started](Getting-started). Every setting, with its default, starts at [Settings: Look](Settings-Look).
