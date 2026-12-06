When something in Flat UI looks wrong, start with `/flatui status`. This page explains what it tells you, what the error messages mean, why some changes wait for the end of a fight, and answers the questions players ask most.

## /flatui status

Type `/flatui status` to print a report in chat. It starts with:

- the version, as "Flat UI 0.5.47";
- the profile in use, as "Profile: Raid";
- your **Border thickness**.

Then each part of Flat UI has a line, in one of these forms:

| Line | What it means |
| --- | --- |
| "Unit frames: on, 12 styled" | The part runs and counts what it styled |
| "Bags: off" | Its switch is off |
| "Trackers: on, not started" | Its switch is on, but it has not started yet |
| "Nameplates: on, 40 styled, 2 failed." | It runs, but some frames failed. The first error follows. |
| "Chat and tooltips: stopped." | It hit an error and stopped. The error follows. |
| "Not installed: Bags, Warlock." | Those parts' add-ons are not loaded: their folders are missing, or unticked at the character list |
| "Other versions: FlatUI_Bags 0.5.63. Every Flat UI addon should be the same version." | That part's folder is from another version. Put in the same version of every Flat UI folder |

Many parts add lines of their own under theirs, such as what they see or why they show nothing. Later lines cover test mode, the UI scale, the game settings Flat UI sets, setup's last result, and anything the game blocked.

`/flatui status` is the first thing to look at, and the first thing to share when you ask for help.

## Error messages

### A part stopped

If a part of Flat UI hits an error, it stops so it does no more harm, and chat says:

"Flat UI: Unit frames stopped. /flatui status shows why. Type /reload if the look is left half changed."

A `/reload` starts it again. A part that fails on five different frames stops in the same way. The line of that part in `/flatui status` says what went wrong.

### Blocked by the game

The game keeps some actions to itself, many of them only in a fight. If the game blocks an action of Flat UI, `/flatui status` lists it under "Blocked by the game:". For a blocked action, Flat UI also checks for values an add-on changed: the click path of the action buttons, the party and raid frames and their options, the Edit Mode systems, the bars the game's experience and status bars show or wait to show, how the bottom action bars and the status bars snap to each other, the game's stored soft target and cooldown number settings, and the category open in the game's options. `/flatui status` prints what it found, as "Tainted: ... by ..." lines, for the last three blocks.

`/flatui taint` runs the same check now, on the action button under the mouse if there is one.

### Item moves

Flat UI picks items up and puts them down with the cursor in a few places: a slot of its bank window, a drop on a section title or a + slot, **Put pinned items back**, **Make room in full bags**, a swap of the **Trinket queue**, a drop on the **Compare gear** button and **Put a macro on your cursor**. While it does, the game's action bars do not hear it, so none of their code runs as part of Flat UI's, which could make the game block Edit Mode or end in Lua errors from its party frames. With the game's action buttons in use, their empty slots do not light up for these moves, and a grid your own drag showed can stay up after one, until your next drag ends.

In a fight Flat UI moves no item: what you drop on its windows and buttons stays on the cursor.

If the game will not let one of its bars hear item drags again, `/flatui status` says so under **Action bars**, as "Item moves: the game kept action bar 6 from hearing item drags, so its empty slots do not light up while you drag until you type /reload." Two more lines can show there:

- "Item moves: the game would not let Flat UI keep its action bars from hearing item drags, so Flat UI's item moves still run the bars' code." Flat UI could not quiet a bar, so its moves work as before this version.
- "Item moves: the game would not say whether its action bars hear item drags again. /reload makes sure they do."

Writing the drink and health macros keeps the game's action buttons and its zone ability button from hearing the write in the same way. If the game kept them from hearing slot changes afterwards, a line under **Action bars** says the game's buttons can show old icons until you type `/reload`.

### Other checks

| Command | What it does |
| --- | --- |
| `/flatui check` | Says what the game shows and hides from add-ons where you stand: buffs, cooldowns, casts and names |
| `/flatui check last` | Prints the last check again |
| `/flatui cvar` | Lists each game setting that Flat UI sets: its value, default and secure flag |
| `/flatui cvar check` | Says which of those the game keeps locked or read-only, may refuse as secure, or kept at the last reload, from the game's own flags; it changes nothing |

## The taint log box

The game has a setting, taintLog, that writes a log of what add-ons change. While it is on, Flat UI leaves out the looks that follow the game's frames, and a box says so at login:

"taintLog is on. Flat UI leaves out the looks that follow game frames until it is off."

- **Turn off and reload** turns taintLog off and reloads, so Flat UI follows the game's frames again. Where the game will not let Flat UI make it a secure button, a click turns taintLog off at the next reload instead and says so; then type `/reload`.
- **Ignore** closes the box until you next log in or reload.
- The **Taint log** box of `/flatui move` places it.

Turning taintLog on during a session prints "Flat UI: taintLog is on. Turn it off with /console taintLog 0, then /reload." While it is on, the **Flat UI** button in the game menu does not show, and `/flatui status` counts the game methods Flat UI did not follow.

## The reload notice

Most settings apply at once. A few need a reload, and some need one only when you turn them off. A row that changes one of the game's own settings, such as the nameplate rows of **Size and clicks**, shows your choice at once and changes the game's setting right before the next reload, never while you play on. **Custom UI scale** is the one row that still sets the game's own UI scale at once, at 65% and up. When a reload or logout comes in a fight, such as a `/reload` typed in one, the game settings wait for the next reload out of a fight, and the notice names them again after you log in. When a change needs a reload, a small notice at the top of the screen says so, with **Reload**, **Undo** and **Later**, and `/flatui status` lists it under "Needs a reload":

- **Reload** works on WoW: Forever, where the game blocks reloads for add-ons, as long as you are out of a fight.
- **Undo** puts back the changes you made, so no reload is needed for them; a game setting Flat UI set for the next reload by itself still waits for it.
- **Later** hides the notice until your next change that needs a reload.

In a fight, every **Reload** button of Flat UI is dimmed, and a press says "Flat UI: Reload works here again after the fight. Type /reload to reload now." Typing `/reload` yourself always works.

Home's **Needs a reload** card lists the same changes, each with its own **Undo**. See [Getting started](Getting-started) for more.

## What waits for the end of a fight, and why

In a fight, the game protects many of its frames: the unit frames, the action buttons and their bars, nameplates and more. No add-on may move, show, hide or resize them then, and trying makes the game block the action. So Flat UI makes those changes as soon as the fight ends, and tells you so.

What waits:

- **Profile changes.** A profile picked in a fight, by hand or by **Switch automatically**, switches as the fight ends. Creating, copying, deleting, renaming, resetting and importing profiles say "Profiles change after the fight."
- **The UI scale and the Fonts page.** Chat says "Flat UI: the UI scale changes when the fight ends." or "Flat UI: fonts change when the fight ends."
- **Action buttons and bars.** A new button look, and bars that hide or show, wait. Chat says "Flat UI: action buttons take their new look when the fight ends."
- **Frame sizes and places**, such as the cast bar sizes, the pet frame's size, a unit frame's **Own sizes**, and a target of target or focus target moved in `/flatui move`. For unit frame sizes, while the options window is open, chat says "Flat UI: unit frame sizes change when the fight ends."
- **The options window**, if you have not opened it since you logged in: it opens as the fight ends, with your search if you typed one.
- **`/flatui move`** opens when the fight ends. Boxes open before the fight pause and open again after it.
- **Test mode** waits to come on, and pauses if a fight starts. See [Test mode](Test-mode).
- **The welcome screen, the ready-made looks, setup's card and What's new** hide in a fight and come back after it. Setup's **Finish** waits for you to press it after the fight.
- **The reload notice's Undo** says "Flat UI: Undo after the fight.", and the **Undo** buttons of Home's **Needs a reload** are dimmed.
- **Edit a tracker** shows "Open this page after the fight."
- **Trinket swaps** of the **Trinket queue** wait: "Flat UI: trinkets change after the fight."
- **The Flat UI button** in the game menu does not work in combat.

Many other settings change at once in a fight too.

## Test mode limits

Test mode draws samples of your frames, but some things never show in it:

- The game's own unit frames are never shown or given a unit, and Flat UI never opens Edit Mode. Doing either from an add-on taints them and can block targeting.
- Real nameplates are not forced on screen, so threat colours show on the sample nameplate only.
- The game's windows are not opened for you. Open them yourself to see their look change.
- Chat and tooltips get no sample.

See [Test mode](Test-mode) for the full list.

## Questions

### My new character does not have my settings.

Each character uses one profile, and a new character starts on Default or on what **Profile on a new character** says. Pick your profile under **Profile in use**, on the **Profiles** page or Home's **Profile** card, or type `/flatui profile Raid`. See [Profiles](Profiles).

### I reset a page or a profile by mistake.

After **Reset page**, press Ctrl+Z in the options window: one press puts the whole page back. After **Reset profile**, **Copy from**, an import with **Replace** or setup's **Finish**, press **Bring back** on the **Reset profile** row. After **Delete profile**, press **Bring back** on the delete row. **Bring back** works until you reload.

### A frame is off the screen, or in the wrong place.

Type `/flatui move` and drag its box back. **Reset all** on the movers bar, or `/flatui move reset`, puts every moved frame back where the game has it. `/flatui move reset windows` does the same for windows. Frame positions belong to the profile, so another profile can have other places. See [Layout](Layout).

### A frame of the game has gone.

It may be ticked on the **Hidden frames** page: type `/flatui hide` and untick it. In `/flatui move`, Shift and right-click on the box of a HUD frame of the game hides it too. See [Layout](Layout).

### A setting seems to do nothing.

- The row may be dimmed because it needs another row that is off. Turn that row on first.
- The part may be off: check its switch at the top of its page or on its tile on Home.
- The change may need a reload. Look for the reload notice, or **Needs a reload** on Home.
- Some action bar rows are not applied while **Leave the game's action bars alone** is on. Their tips say so.
- **Custom scale** reads "not used now" while **Pixel-perfect scale** or **Scale below 65%** sets the scale.
- In a fight, the change may wait for its end. See above.

### My action buttons do not respond at a small UI scale.

The game can refuse presses of its own action buttons below 65%. Use `/flatui scale 65` or more, or `/flatui scale off` to give the game its own scale back. Turning **Scale below 65%** off needs a reload.

### The options window does not open in a fight.

The first time after you log in, the window can only open out of a fight. Chat says "Flat UI: the options window opens after the fight." and it opens as the fight ends.

### The Flat UI button is missing from the game menu.

Check **Flat UI button in the game menu** on the **Options and setup** tab of the **Flat UI** page. The button does not show while the game's taintLog setting is on.

### I want the game's own look back.

- To drop one part, turn its switch off.
- To try the game's look on one character, set **Keep this look uses** to **The game's look** and press **Use the game's look** on the welcome screen (`/flatui welcome`). It makes a profile named Game look with every Flat UI module off. Some parts, such as restyled action bars and windows, change after a `/reload`.
- To stop Flat UI loading, first type `/flatui giveback` (or press **Give back the game's setup** on the **Flat UI** page), so the game's own scale comes back at once and its other settings, combat numbers among them, at the next reload, and choose your own Edit Mode layout in Edit Mode. Then untick it in the game's **AddOns** list: the reload or logout that follows, out of a fight, puts the game's settings back first. One made in a fight leaves them as they are, and Flat UI keeps the game's own values, so tick it again and give back once more. See [Look](Look) and [Installing](Installing).

### What's new opens after every update, and I do not want it.

Set **What's new after an update**, on the **Options and setup** tab, to **One line in chat** or **Nothing**. `/flatui new` still opens it when you want.

### The welcome screen shows on every new character.

Tick **Do not show on new characters** on the welcome screen before you choose, or set **Profile on a new character** to another choice. **Welcome screen shows** at **First login on the account** shows it only while no character has a profile.

### The game kept a setting.

Flat UI changes the game's own settings right before a reload. A value the game does not take is named in chat when the same character logs in next, as "Flat UI: the game kept Nameplate distance at 45 yd.", and `/flatui status` lists the rows of one game setting each under "Game settings: the game kept ...". `/flatui cvar check` says which of them the game keeps locked or read-only. Flat UI cannot change those.

Every setting, with its default, is in the settings pages, such as [Settings: Look](Settings-Look) and [Settings: Layout](Settings-Layout).
