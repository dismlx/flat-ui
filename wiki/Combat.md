The **Combat** group holds what you watch in a fight: your own cooldowns, the buffs and items you must keep up, your procs, the shields and defensives on you, the tools of a warlock, shaman or warrior, the cooldowns of enemy players, and what a boss is about to do. Its pages are **Cooldowns**, **Trackers**, **Defensives on you**, **Absorb shields**, **Charges**, **Warlock**, **Shaman**, **Warrior**, **Enemy cooldowns**, **Boss alerts** and **Combat text**.

Every page has a switch at the top. Out of combat, most changes to a look show samples on screen for a few seconds, so you see the result as you set it. Test mode shows samples of every frame on these pages at once; see [Test mode](Test-mode). To move any of these frames, type `/flatui move` and drag its box; see [Layout](Layout).

## Cooldowns

The **Cooldowns** page puts a row of icons on screen for the spells, trinkets and items you pick, each with its cooldown sweep and time left. **Cooldown icons** at the top turns it on or off (on by default).

The row starts empty: you add what you want to watch. The list belongs to the character you play, so each character keeps its own.

The page has four tabs: **General**, **States and text**, **Rows 2 to 4** and **Cooldown pulse**.

### Adding spells and items

Use the rows under **Spells** on the **General** tab:

- **Add a spell** lists spells you can add. For a spell that is not listed, type `/flatui cooldown add` and its name, its spell ID or a shift-clicked spell. **Remove a spell** takes one off.
- **Add the spells of a bar** adds every spell with a cooldown on one action bar that the row does not have yet. Action bar 1 is the one the main bar shows now, such as a warrior's stance bar. Later changes to that bar are not followed. `/flatui cooldown import 1` does the same, and 2 to 8 for the other bars.
- **Equipped trinkets** (off) adds your two trinket slots after the spells.
- **On-use gear in other slots** (off) adds the gear you wear that has a use, such as engineering goggles or boots, after the trinkets.
- **Add a potion or healthstone** adds healing potions, mana potions or healthstones. Every rank shares one icon: the best one in your bags that your level allows, with how many you carry.
- **Add an item** adds an item in your bags that has a use, such as the Hearthstone, a mana gem or an engineering device, with how many you carry. For one that is not listed, type `/flatui cooldown add item` and its name.

Spells come first on the row. Trinkets, gear, potions and items keep their places after them.

### Changing the order

**Move a spell left** and **Move a spell right** move a picked spell one place earlier or later on its own row, past the next icon that really shows there. Its own ready sound and its row go with it.

- Both lists show each spell's place, as "2. Recklessness" or "1. Death Wish (row 2)".
- A spell the character has not learned yet reads "(not known)" with no number, and keeps its place.
- A line says what happened: "Recklessness is now number 1 of row 1.", or "Recklessness is first on its row already."
- The row lays out again at once out of a fight. In a fight it waits for the fight to end.

### Size, layout and when the row shows

The rows under **Icons** set the look of row 1:

- **Icon size** (48), **Spacing** (0) and **Icons per row** (12). After that many icons the row goes on in a new line, below or above as **Extra rows** says.
- **Row direction** sets where the row grows from: **From the middle**, **Left to right** or **Right to left**.
- **Icon crop** trims the edge of each icon. **Icon border** off also removes the dark background.
- **Time left** shows the seconds left on each cooldown.
- **Dim on cooldown** (off) darkens and greys out an icon while it cools down, as the **States and text** tab sets.
- **When the row shows**: **Always**, **In combat**, **Out of combat**, **In a group**, **In a dungeon or raid** or **Not mounted**.
- **Hide while mounted** and **Hide in cities and inns** (both off) hide every row while you ride or rest.
- **Tooltips on icons**: **Off** (the default), **Out of combat only** or **On**. With tooltips, the icons catch the mouse, but clicks still go through to the world.

The **Position** row, in the section of the same name, puts row 1 in the **Middle of the screen**, **Under the personal resource display**, **Under the player frame** or **Under the target frame**. Under a frame, **Left to right** starts at its left edge and **Right to left** ends at its right edge. **X offset** and **Y offset** move the row from there. You can also drag the **Cooldown icons** box in `/flatui move`.

### Ready sound

Under **Ready again**, **Sound** (**Raid warning** by default) plays as the cooldown of an icon ends. Pick **None** for silence.

**Sound of one icon** gives one icon a sound of its own: choose the icon, then open the list again for its sound. An icon without one plays **Sound**. In chat, `/flatui cooldown sound <spell> bell` does the same, and `row` gives the icon back the row's sound.

### Cooldown manager

**Cooldown manager icons** (on) gives the game's own cooldown manager square icons with a thin border.

### States and text tab

This tab sets how an icon looks in each state. Its rows apply to every row of icons.

Under **On cooldown**, **Grey out on cooldown** (on) and **Darkness on cooldown** (40%) apply while **Dim on cooldown** is on.

Under **Range and power**, both rows are on by default:

- **Tint when out of range** turns a spell **Out of range colour** (red) while your target is out of its range.
- **Tint without enough power** turns a spell **Not enough power colour** (blue) while you lack the mana, rage or energy for it.

Under **Opacity**, three rows fade icons on cooldown, ready icons or the whole row out of combat. **Opacity when ready** at 0% hides ready icons, and the row keeps its spacing.

**When one icon shows**, also under **Opacity**, gives one icon a rule of its own: as its row, only on cooldown, only when ready, or with a border while it cools down, in **Border on cooldown colour**. Choose the icon, then open the list again. A hidden icon keeps its place. This suits a long cooldown you only want to see once it is ready.

Under **Border**, these rows tell ready from cooling:

- **Border colour by state** (off) colours the border by state: green while ready and red while cooling, at first. It needs **Icon border**.
- **Flash when ready** (on) flashes the icon as its cooldown ends.
- **Glow on your interrupt** (on) puts a gold border on the icon of your class interrupt while your target or focus casts something you can interrupt and the interrupt is ready.

Under **Glow and buff time**:

- **Glow when ready** (on) puts a pulsing border round an icon from the end of its cooldown until you use it again.
- **Glow on procs** (on) makes a spell's icon glow while a proc alert for it is up, in the **Glow style** of the **Proc alerts** tab (see Trackers below).
- **Buff time on icons** (on) shows how long the buff a spell or trinket gave you has left, in **Buff time colour**. Nothing shows for a buff the game hides in a fight.

Under **Numbers and sweep**, the rows set the countdown's size, colour and place, the sweep's colour and opacity, an optional **Edge line**, and the counts on an icon:

- **Tenths below** shows tenths of a second under that many seconds (0, never).
- **Show the global cooldown** (off) runs the sweep for the global cooldown too, while dimming, the flash and the ready sound still leave it out.
- **Reagent counts** (on) shows the count the game shows on an action button for a spell that uses a reagent, such as Vanish or Rebirth.
- With **Count corner** at **Top right**, the keybind moves to the top left.

Under **Keybind**, **Keybind on icons** (off) shows the key bound to the spell on your action bars. It reads short (M4, N1) while **Hotkey text** of the action bars is **Short (M4, WU, N1, Sp)**, as it is at first.

### Rows 2 to 4 tab

Up to three more rows can hold icons of their own, each with its own place, size and direction. Each row is off until you switch it on.

1. Turn on **Show row 2**, **Show row 3** or **Show row 4**.
2. In **Row of one icon**, choose an icon, then open the list again and pick its row. The icons of a row that is off stay on row 1.
3. Set the row's **When it shows**, **Position**, **X offset**, **Y offset**, **Icon size** (36) and **Row direction**.

Otherwise a row has the look of row 1. It can show only in combat, out of it, in a group, in a dungeon or raid or when not mounted, and can hang under the player or target frame. Each row has its own box in `/flatui move`: **Cooldown icons: row 2**, **Cooldown icons: row 3** and **Cooldown icons: row 4**.

### Seeing a new look

Out of combat, with the options window open and test mode off, changing a row of the look shows every row in the new look for 4 seconds. This covers **Icon size**, **Spacing**, **Icons per row**, **Row direction**, **Extra rows**, **Icon crop**, **Icon border**, **Time left**, **Dim on cooldown**, any row of **States and text**, and the **Position**, **Icon size** and **Row direction** of rows 2 to 4.

- The icons sweep for 6 to 15 seconds each. The first icon is ready, with its glow. A row with no icons gets three samples.
- The samples show what the **States and text** rows do, each while its row is on: the second icon is in **Out of range colour**, the third is in **Not enough power colour** with a count of 5, and the icons carry the keys 1, 2 and 3.
- On every row, the second icon carries a sample buff time (8 of 12 seconds left) while **Buff time on icons** is on, and the third glows while **Glow on procs** is on.
- A dragged slider keeps them up until 4 seconds after its last step. Then your real icons come back, with no flash and no ready sound.

In test mode every row shows, with sweeps that loop. An empty row gets three samples, one icon stays ready, and your interrupt is ringed in gold.

### Cooldown pulse tab

**Cooldown pulse** (on) fades in the icon of a spell, trinket or item in the middle of the screen as its cooldown ends, so you see it is ready without watching the row. The icon eases in and fades out softly. It works for any spell of your spell book, a trinket you wear or an item you use, whether or not it is on the cooldown row.

**What pulses**

- **Shortest cooldown** (5 s): a shorter cooldown does not pulse, nor does the global cooldown.
- **When it pulses**: **Always** (the default), **In combat only**, or **Not while mounted or in a city**, which keeps the pulse quiet on a mount, on a flight path and where the game rests you, in a city or an inn. A cooldown that ends while it is quiet does not pulse later. `/flatui pulse test` and the samples of the look still show, and `/flatui pulse list` names the rule.
- **Your pet's abilities** (off) pulses your pet's abilities too, such as Spell Lock, Seduction, Sacrifice or Dash. A pet casts some of these on its own, which then pulse each time; leave those out with **Leave out**.
- **Leave out** stops one spell or item from pulsing, a spell with all its ranks. **Put back** lets it pulse again.

**Look**

- **Icon size** (72) and **How long it shows** (1 s). Cooldowns that end together pulse one after another.
- **Opacity** (70%) sets how solid a pulse is at its brightest.
- **Sound** (**None** by default) plays with each pulse. **Sound of one spell or item** gives one a sound of its own.
- **Name under the icon** (on) shows the name as it fades. An item's name is in its quality's colour.
- **Grow as it fades** (off) swells the icon by a quarter as it fades out, quickly at first and then slower.
- **Burst as it shows** (on) bursts the game's star flash, the one its own cooldowns show as they end, once over the icon as it comes in, slowing as it spreads: white for a spell, in the item's quality colour for an item.

**Spots**

**Pulse spots** (**One**, **Two** or **Three**) lets pulses show at up to three places. Each spot has its own box in `/flatui move` (**Cooldown pulse**, **Cooldown pulse, spot 2** and **Cooldown pulse, spot 3**) and pulses on its own. **Icon size** is the size at spot 1, and **Icon size at spot 2** and **Icon size at spot 3** set the others. **Spot of one spell or item** sends one to a spot of its own; one without it pulses at spot 1.

Out of combat, changing **Icon size**, **How long it shows**, **Opacity**, **Sound**, **Name under the icon**, **Grow as it fades**, **Burst as it shows** or **Pulse spots** shows a test pulse at each spot in use, in the new look. A **Sound** you pick plays with it. With two or three spots, each spot's test pulse shows another of your watched spells, named as "Spot 2: Frost Nova", so you can tell the spots apart. A pick in **Sound of one spell or item** or **Spot of one spell or item** pulses that one's own icon at its spot, with its own sound.

### Cooldown commands

| Command | What it does |
| --- | --- |
| `/flatui cooldown add <spell>` | Adds a spell to the row: a spell ID, a name or a shift-clicked spell |
| `/flatui cooldown remove <spell>` | Takes a spell off the row |
| `/flatui cooldown add healthstone` | Adds your healthstones, every rank as one icon. `healing` and `mana` do the same for potions |
| `/flatui cooldown add item <item>` | Adds an item with a use (an ID, a link or a name). `remove item` takes it off |
| `/flatui cooldown import 1` | Adds the spells with a cooldown on action bar 1 (2 to 8 likewise) |
| `/flatui cooldown sound <spell> bell` | Gives one icon its own ready sound: `none`, `spell`, `chimes`, `bell`, `warhorn`, `raid`, `alarm` or `whisper`. `row` gives back the row's sound |
| `/flatui cooldown list` | Lists what is on the row |
| `/flatui pulse test` | Shows a pulse at each spot in use |
| `/flatui pulse ignore <spell or item>` | Leaves one out. `/flatui pulse watch` puts it back |
| `/flatui pulse sound <spell or item> bell` | Gives one its own pulse sound. `none` silences it, and `page` gives it the page's sound again |
| `/flatui pulse spot <spell or item> 2` | Sends one to pulse spot 2. `1` puts it back |
| `/flatui pulse list` | Says what pulses, what is left out, the own sounds and spots, and **When it pulses** |

## Trackers

The **Trackers** page shows small icons, bars or text for what you must keep up: buffs on you, your debuffs on the target, weapon enchants, totems, your pet, items, ammunition, minimap tracking, your stance or form, durability and your class buff on the group. **Trackers** at the top turns them on or off (on by default).

By default a tracker shows only when it is low or missing. A low tracker is amber: its rim, count, countdown and bar. A missing one is red. So "renew soon" reads apart from "gone".

The list belongs to the character, and holds up to 40 trackers. The page has five tabs: **General**, **Look and position**, **Low and missing**, **Proc alerts** and **Edit a tracker**.

### Adding trackers

Use the rows under **List** on the **General** tab:

- **Add a buff** adds a buff on you. For one that is not listed, type `/flatui tracker add` and its name, spell ID or a shift-clicked spell.
- **Add a debuff on the target** adds your own debuff on your current target. For one that is not listed, type `/flatui tracker add debuff` and its name.
- **Add an item** adds an item in your bags. For an item you have none of, type `/flatui tracker add item` and its name.
- **Add a check** lists the other kinds: the enchant on your main hand, off hand or ranged weapon (a shaman's imbue, a rogue's poison, a sharpening stone or an oil), a fire, earth, water or air totem, your pet, ammunition, minimap tracking, durability, and each group buff you know.
- **Add a stance or form** adds a stance or form.
- **Add class trackers** (it names your class, as Add Warrior trackers) adds the usual trackers of your class, one at a time or all at once. A buff, stance, form or totem is added only when you know its spell, and an item only when it is in your bags. `/flatui tracker class` adds them all.

Adding a tracker out of combat shows the whole row as samples for 4 seconds, with the new tracker in its place.

**Missing class buffs** (on) shows a buff your class keeps up while it is missing, with no tracker to add: Demon Armor (Demon Skin before it is learned) and Soul Link, Inner Fire, Fortitude, Divine Spirit, Touch of Weakness and Shadowguard, Arcane Intellect and a mage's armour, Mark of the Wild, a shaman's shield, a paladin's aura and blessing, a hunter's aspect and Trueshot Aura, each once the spell is known. A warlock's Firestone or Spellstone and a rogue's poisons show only while one is in the bags. The icon is red with a red edge and its name under it, such as "Demon Armor missing", and it fades in once with no pulse. It follows the rules of **Only when low or missing** below; in a fight it shows only while it is known to be missing. Out of combat a click casts it, as **Click to apply** allows. A tracker of your own for the same buff, on or off, takes its place, so turning your own off hides the reminder too.

A warlock's **Armor** tracker counts Demon Skin, Demon Armor and **Fel Armor**, and a click casts Demon Armor once it is learned. A mage's **Armor** counts **Molten Armor** too. **Add class trackers** gives those names to an **Armor** tracker you already have.

### What each kind watches

- A buff, debuff or weapon enchant tracker is low by its charges or time left, as the **Low and missing** tab sets, and red when it is gone.
- A pet tracker is red while your pet is gone or dead. It shows the pet's health in red while it is under **Pet health minimum**, and is low while your pet is set to Passive, as **Pet on passive counts as low** says.
- A group buff tracker counts who in your group lacks your class buff, as 2/5 on its icon. `/flatui tracker add group` adds it.
- The ammunition tracker is low at **Ammunition minimum** arrows or bullets, or **Thrown weapon minimum** for a thrown weapon. A thrown weapon that wears out is low at a fifth of its durability.
- The tracking tracker is red while no minimap tracking is on.
- A stance or form tracker is red while you are in none of them.
- The durability tracker follows your most worn item. It is low at **Durability minimum** and red while an item is broken.
- A totem tracker watches one totem slot.

### When trackers show

**Show**, under **When shown**, sets when a tracker shows: **Always**, **Only when low or missing** (the default) or **Only in combat**. A tracker set to show only when low or missing fades in and out, eased, as **Motion** sets, and one told to go the other way partway turns from where it is.

These rows apply to the trackers set to **Only when low or missing**:

- **Hide while mounted or flying** (on) hides them while you ride, and on a flight path until you land.
- **Hide in cities and inns** (off) hides them while you rest.
- **Hide in combat** (off) shows a low or missing tracker only between fights.
- **Hide outside dungeons and raids** (off) keeps them empty in the open world. They come up as you zone into a dungeon or raid.

### Ready checks and pull countdowns

**Show at a ready check or pull countdown** (on) brings up every low or missing tracker while a ready check is open, or from a player's pull countdown until the pull (30 seconds at most). They show even while mounted, in a city, outside dungeons and raids or with **Only in combat**. At a ready check they stay up until it finishes or times out, and for 12 seconds at least, so an all-ready still leaves time to fix things.

A moment later, one chat line names them:

- "Flat UI: for the ready check, Arcane Brilliance is missing on 2 of 5 (Eli, Mara) and Durability is low (35%)."
- "Flat UI: before Ivo's pull, Mana Gem is low."

A group buff says how many lack it, and who, in class colours, when 3 or fewer do. Durability shows its percentage, and also counts as low at 40% or less until the pull. With every tracker fine there is no line. A cancelled countdown hides the trackers again, and the pull hands them back to their usual rules at once.

### In fights

The game hides your buffs in a fight. With **Game's own icon in fights** on, a tracker uses the game's own icon in a fight. While it is off, as it is at first, a tracker's charges and time left stop updating in a fight. **In fights without the game's icon** sets what a tracker shows then: **Last known** (the default) or **Hidden**.

A tracker you fix, by casting the buff, restocking or putting a poison back on, flashes green for a moment and stays up that long before it fades. This works out of combat, and in fights for weapon enchants, items and ammunition.

### Marking action buttons

**Mark action buttons** (off), under **Action buttons**, puts a border on the action button that fixes a tracker: amber while it is low, red while it is missing. A button that two trackers share stays marked while either is low or missing, and red while either is missing. It needs **Restyle action bars**.

### Clicks that fix a tracker

**Click to apply**, under **Clicks**, lets a click on a tracker fix it, out of combat only. At **Buffs, forms, pet, conjuring and tracking** (the default), a click:

- casts your buff, stance or form
- calls your pet, revives it or sets it to fight
- casts a group buff on a member who lacks it
- conjures a missing or low mana gem, water, food, Healthstone or Soulstone with the best spell you know for it. An improved Healthstone, from Improved Healthstone, counts as a Healthstone, so the tracker stays clear while one is in the bags
- casts the minimap tracking you last had on, such as Find Herbs or Track Beasts.

The tooltip says what a click does ("A click casts Conjure Mana Ruby."), or that you lack the reagent. An item no spell makes, such as an Ankh, takes no click.

**Buffs, forms, pet, conjuring, tracking and weapons** also puts a poison, stone or oil on a weapon, or casts a shaman's weapon imbue. **Item a click puts on a weapon** sets what goes on each weapon: choose a weapon tracker, then open the list again. **Off** turns clicks off.

### Tracker tooltips

**Tracker tooltips** sets when the mouse over a tracker shows a tooltip: **On**, **Out of combat only** (the default) or **Off**. The tooltip shows:

- the tracker's name, and whether it is up, low or missing, in green, amber or red
- its time left and charges
- a dim line with what counts as low, such as "Low at 2 charges or fewer or under 5:00 left", "Low under 5 in your bags" or "Low at 200 or fewer"
- for a group buff, who lacks it, in class colours.

A click still goes through to the world, except on a tracker that a click can fix. A tracker you cannot see has no tooltip and lets the mouse through. Settings on the **Tooltips** page do not change this tooltip.

### Look and position tab

**Shape**

- **Shape** draws each tracker as an **Icon** (the default), a **Bar** or **Text**. Icons take **Icon size**; bars and text take **Bar width** and **Bar height**, in **Colour**.
- **Bar fill** fills a bar by **Charges** or **Time left**. A buff without charges fills by time left.
- A bar glides as it fills and empties, with a thin bright spark riding its edge as on the game's cast bar. A bar filled by **Charges** has a thin notch between charges, for 2 to 10 charges, so 2 of 3 Lightning Shield, Inner Fire or Shadowguard charges reads at a glance.
- **Charges**, **Name** (on bars and text) and **Time left** choose what each tracker shows.
- **Row direction** lays the trackers out **From the middle**, **Left to right**, **Right to left**, **Column, downward** or **Column, upward**. A column stacks them under each other, left-aligned, as timer bars usually are.
- **Close up the gaps** (off) lets a hidden tracker take no room, so the ones that show sit together, centred or from the start as **Row direction** says. In a fight nothing moves: the row keeps the places it had when the fight began, and a tracker that shows there takes a place after them.

**Position**

- **Place**: **Personal resource display**, **Beside the character** or **Own position** (the default). For **Own position**, drag the **Trackers** box in `/flatui move`.
- **Side of the personal resource display**: **Above** or **Below**.
- **X offset** and **Y offset** move the trackers from their place.

Out of combat, changing a row of this tab shows every tracker that is on, at full opacity, as its sample (20 charges, 10:00) in the new look, until 4 seconds after the last change. A slider drag keeps them up. The procs of your class show in the preview too, at the end of the row.

### Low and missing tab

Under **Amounts**, 0 means never for each row:

- **Item minimum** (1): an item tracker is low when the bags hold fewer.
- **Ammunition minimum** (200) and **Thrown weapon minimum** (20) set when ammunition is low. Set to **Only when low or missing**, a low count waits for the end of a fight.
- **Durability minimum** (20%): durability is low when an item you wear is at this much of its durability or less.

Under **Pet**:

- **Pet health minimum** (30%) shows your pet's health in red while it is under this.
- **Pet on passive counts as low** (on) marks your pet low while it is out and set to Passive, when it does not fight for you.
- **Pet on defensive counts as low** (off) does the same for Defensive. With it on, a click sets your pet to Assist.

Under **Low**:

- **Low at (charges)** and **Low at (seconds left)** (both 0, never) set when a buff counts as low. Seconds go up to 30 minutes, so you can be warned well ahead of a long buff or poison.
- **Low in dungeons and raids (seconds left)** (120 s) warns earlier in a dungeon or raid. It applies to a buff or weapon enchant that lasts 10 minutes or more, and uses the larger of this and **Low at (seconds left)**. In a fight, a tracker set to **Only when low or missing** still hides while its buff is up, so the warning shows between pulls.

Under **Missing**:

- **When missing**: **Red icon** (the default), **Red icon that pulses**, **Red icon and the word Missing** or **Red icon and its name**, which writes the name under the icon, such as "Demon Armor missing", with room for it between icons in a row (beside it in a column). Out of combat, a change shows every tracker as missing for a few seconds.
- **Sound when it drops** (on) plays as a tracked buff ends.
- **Sound when it comes** and **Sound when it stacks** (both off) play as a buff or debuff comes back or gains a stack.
- **Sound when it turns low** (off) plays once as a tracker goes from fine to low. The game hides buffs in a fight, so a buff turns low by sound between fights.
- **Sound** (**Raid warning** by default) is the sound they all use. Out of combat, a pick plays it once. **Raid warning**, **Alarm** and **Whisper warning** also play for a buff in a fight, since the game plays them. **Spell alert**, **Chimes**, **Bell** and **Warhorn** play only while the game shows your buffs, so a buff that drops in a fight is silent with them: a pick of one of those, with a buff sound on, says so in chat, and `/flatui tracker check` names the trackers it leaves silent in a fight.

### Proc alerts tab

Proc alerts show the moment a proc of yours is up, such as Overpower after a dodge, Revenge or Execute. You get the game's own spell alert art beside your character and, if you like, a glow on the action button. Proc alerts belong to the trackers, so they need **Trackers** on.

![Flat UI in play](https://raw.githubusercontent.com/dismlx/flat-ui/main/media/flatui-in-play.jpg)

**Which procs**

- **Procs of your class** (on) shows every proc of your class whose spell you know, without adding it. Clearcasting, of a shaman, a mage or a druid, follows the buff itself: its art and seconds count down the buff's own time, the art pulses gently for the last 2 seconds, a new one while it is up starts the count again, and the art leaves as the buff is spent or runs out.
- **Add a proc** adds another one. For a spell that is not listed, type `/flatui tracker add proc`, the buff, `for` and the spell it is for, as `/flatui tracker add proc Shadow Trance for Shadow Bolt`. A proc you add keeps its own colour, time and sound.
- **Remove a proc** also lists the procs of your class. One you remove stays off for this character. **Bring back a proc** shows it again.
- **Colour** (gold) is the border of a proc alert, and the plain arc of a proc with no art of its own. `/flatui tracker proc colour 1 ffd100` gives a proc you added, here number 1 in `/flatui tracker list`, its own colour, which also tints its art. It works on the procs of your class too, by name or by the number **Remove a proc** shows, as `/flatui tracker proc colour Execute ff3030`, and a name may hold spaces, as Mongoose Bite. `proc sound Overpower bell` gives a proc its own sound (`none` silences it, as `proc sound Clearcasting none`), `proc time Revenge 5` its own time, and `proc reset Execute` puts all three back. The art, the border and the button glow take a new colour at once.
- **Sound** (**Spell alert** by default) plays as a proc comes up.

**Art beside the character**

- **Art beside the character** (on) draws the game's own art beside your character while a proc is up, larger and fainter than the game draws it by default.
- **Art size** (150%) sets its size; 100% is the game's size.
- **Art opacity** (40%) sets how solid it is; 65% is the game's. The game's Spell Alert Opacity has no effect here.
- **Art across** (0) moves it right, or left below 0, and **Art height** (0) raises or lowers it, from the **Proc art** box. They move all of the art: the art itself, the number of stacks and the seconds on it, and the art the game draws in a fight, also on the game's own icon with **Game's own icon in fights** on. **Edit a tracker** gives a proc you added its own **Art across** and **Art height**, which take the place of these two for that proc alone. Its spot, its place beside other procs that are up and **Art size** still apply, and the offset is added on top. `/flatui tracker check` names a proc's own values.
- **Stacks build the art** (on) is for Maelstrom Weapon, which is one of the procs of a shaman's class. Its art over your character starts as a faint outline and fills a fifth with each stack, with a large outlined count on it in the proc's colour. At 5 stacks the art is full and pulses, the count turns white, the proc sound plays and, with **Glow on the action button**, Lightning Bolt, Chain Lightning and the heals glow. In a fight, while the game hides your buffs, the game itself puts up the art for each stack and writes the number, in the same place and size as out of a fight, at every **Art size**. At 5 stacks Flat UI's own art shows in its place while the game signals the proc, and leaves as the signal ends. Where the game cannot draw the stacks, the art keeps the count it showed as the fight began until the game signals 5 stacks. Off, the art shows at 5 stacks alone and the stacks show on **Charges**; in a fight, unless **Game's own icon in fights** draws it, the art shows while the game signals 5 stacks, and where the game sends no signal, the art and glow stay as they were when the fight began.
- **Seconds left on the art** (on) writes the seconds a proc with a time has left, such as Overpower, Revenge, Riposte or Nature's Grace, as a large, thin, outlined number on its art in its colour. For its last 2 seconds it turns white and grows a little, and it fades out with the art. Execute and other procs with no time show none.
- In a fight the game hides your buffs, so the game itself draws the art of a proc that comes from a buff, such as Clearcasting or Missile Barrage, in the same place. It swells in as the proc comes, breathes while it is up and leaves the moment the buff is spent or runs out, with the buff's own seconds as a plain number, white for the last 2 seconds, while **Seconds left on the art** is on. It does not pulse for its last 2 seconds, and it stays for the buff's whole time, also for a proc given a shorter time with `proc time`. Nightfall and Decimation, which Flat UI follows in a fight by the cast time of the spell they are for, still show Flat UI's own art, Nightfall only while **Shadow Trance over the panel** is off. A proc that comes in a fight plays no sound and lights no glow. One that was up as the fight began keeps its glow and **Seconds left on the button** until the spell that spends it, such as a shaman's Lightning Bolt, Lava Burst, Chain Lightning or a shock, or until the end the buff had when last seen. As the fight ends, the art is Flat UI's own again, with no sound and with the buff's own seconds. Maelstrom Weapon at 5 stacks shows Flat UI's own art in a fight while the game signals the proc, also where the game cannot draw the stacks, and the art leaves as the signal ends. If it comes in a fight it plays no sound and lights no glow. If it was up as the fight began, its glow stays until the signal ends, but where the game draws the stacks the glow stops as the fight begins, since a cast there does not show whether it spent the stacks. As the fight ends with 5 stacks or more, its glow comes back, with no sound. A signal from before the fight counts only once the game has signalled the proc in a fight since you logged in or reloaded. Where the game sends no signal, it is as before: while **Stacks build the art** is on, the game alone draws it and its glow stops as a fight begins; with it off, or when the game will not draw the stacks, its art and glow stay through the fight. With **Game's own icon in fights** on, the icon draws the art instead, as before; when the game refuses art on its icon, Flat UI's own art stays until the glow stops. `/flatui tracker check` says "In fights the game draws it: ready." for a proc whose art the game draws, and for Maelstrom Weapon what the game draws of its stacks. Where the game draws nothing, the line says whether that art is "off", "not made yet" or "refused", with the game's reason; Flat UI tries a refused one again out of a fight, at least 30 seconds apart, 3 tries a session at most.
- A warlock's Nightfall (Shadow Trance) has a look of its own: its art swells in larger and brighter as it procs, glows a deep void violet, breathes slowly while it is up and pulses gently for its last 2 seconds, with a faint violet mist at the left and right edges of the screen, and a colour you give it with `/flatui tracker proc colour`, or a **Colour** of your own, takes the place of the violet. It plays no art while **Shadow Trance over the panel**, on the **Warlock** page, is on, as the icon over the DoT priority panel shows it.
- The **Proc art** box in `/flatui move` puts the art anywhere, and the art follows it in a fight too, also on the game's own icon. It sits in the middle of the screen until you move it. The mist of a look such as Nightfall's stays at the edges of the screen.

**Glow**

- **Glow on the action button** (off) puts a glow on the button that casts the spell the proc is for, and a border in the proc's colour, which needs **Restyle action bars**. The glow eases out over about 0.2 seconds as the proc is used or runs out.
- **Glow style**: **Soft** (the default) is a soft glow that spreads a little past the button's edge, with a thin, faint line on the edge, and breathes slowly, with a slow, gentle pulse of the art. In **Soft** the art's fade-in is eased, and it fades out, eased, over a quarter of a second, as **Motion** on the **Flat UI** page sets; see [Look](Look). **As the game has it** is the game's burst and loop, which lie over the buttons beside it, and the game's own pulse and fade-in of the art. With **Art size** at 100% and **Art opacity** at 65%, it is the game's whole look. The art and **Glow on procs** of the cooldown icons follow this row, with or without **Glow on the action button**.
- **Seconds left on the button** (on) counts down the seconds left of a proc with a time, such as Overpower, Revenge, Riposte or Mongoose Bite, in a small number on its button in the proc's colour. With **Glow on the action button** off, the number shows alone, with no glow and no border, and fades as the proc is used or ends. It takes the **Hotkey size** and **Button text outline** of the **Button text** page, and sits in a corner the hotkey, macro name and count leave free. For its last 2 seconds the number turns white and grows a little. Execute and other procs with no time show none.

With the options window open, out of a fight and test mode off, a change of **Art beside the character**, **Art size**, **Art opacity**, **Art across**, **Art height**, **Stacks build the art**, **Seconds left on the art**, **Glow on the action button**, **Glow style**, **Seconds left on the button** or **Colour** shows your class's first proc for 4 seconds in the new look, with no sound. A proc's own **Art across** or **Art height** in **Edit a tracker** shows that proc instead. A proc that stacks, such as Maelstrom Weapon, steps from 1 to 5 stacks in it and in test mode.

The **Fading** page can bring a faded action bar back to full while a proc is up for one of its buttons; see [Layout](Layout).

### Edit a tracker tab

Choose a tracker in **Tracker**, then give it a **Name** and settings of its own. The rows are those of the other tabs, for this tracker only: **On**, **Spell IDs** (a buff tracker only), **Shape**, **Place**, **Show**, **Low at (charges)**, **Low at (seconds left)**, **When missing**, the four sound rows, **Sound**, **Colour**, **Icon size**, **X offset**, **Y offset**, **Art across** and **Art height** (a proc tracker only; see [Proc alerts](#proc-alerts-tab)) and **Mark action buttons**. A row is dimmed while it follows the page.

- **Move up** and **Move down** change the tracker's place in the row.
- **Clear own settings** makes it follow the pages again.
- **Remove** takes it off, after asking.

Out of combat, a change of **Shape**, **Icon size**, **Colour**, **Place**, **X offset**, **Y offset** or **When missing** shows that one tracker as a sample.

### Removing, bringing back and sharing

**Remove a tracker**, on the **General** tab, takes one off. Out of combat, the row shows as samples for 4 seconds without it.

**Bring back a tracker** puts back one of the last five trackers you removed since you logged in or reloaded, in its old place with its own settings. `/flatui tracker back` brings back the last one.

To share trackers, use **Export trackers** and **Import trackers** under **Share** on the **Profiles** page. `/flatui tracker export` and `/flatui tracker import` open it. See [Profiles](Profiles).

### Checking your trackers

- Test mode steps each tracker through fine, low and missing, whatever its **Show** rule, and shows your class's first proc alert with its art and glow.
- `/flatui tracker test` shows each look for 3 seconds: fine, low, missing, then the game's own look. A pull ends it at once, with the line "Trackers: the pull ended the test."
- Over a sample, the tooltip says what the sample shows, such as "Sample: Low, 0:18 left, 2 charges".
- `/flatui tracker check` says what each tracker shows and why, and what happened in the last fight.

### Tracker commands

| Command | What it does |
| --- | --- |
| `/flatui tracker add <buff>` | A buff on you, by name, spell ID or shift-clicked spell |
| `/flatui tracker add debuff <spell>` | Your own debuff on your target |
| `/flatui tracker add item <item>` | An item in your bags, by name, item ID or shift-clicked item |
| `/flatui tracker add weapon main` | The enchant on a weapon: `main`, `off` or `ranged` |
| `/flatui tracker add totem fire` | A totem slot: `fire`, `earth`, `water` or `air` |
| `/flatui tracker add pet` | Your pet, red when it is gone or dead |
| `/flatui tracker add ammo` | The ammunition you carry |
| `/flatui tracker add tracking` | Red when no minimap tracking is on |
| `/flatui tracker add form <stance or form>` | Red when you are in none of them |
| `/flatui tracker add durability` | Your most worn item, red when one is broken |
| `/flatui tracker add group` | Your class buff on your group |
| `/flatui tracker add proc <buff> for <spell>` | A proc alert: its buff, then the spell it is for |
| `/flatui tracker class` | Adds the usual trackers of your class |
| `/flatui tracker remove 1` | Removes a tracker, by its number in the list or its name |
| `/flatui tracker back` | Puts the tracker you last removed back, with its own settings |
| `/flatui tracker list` | Lists your trackers with their numbers |
| `/flatui tracker set 1 low 2` | Gives tracker 1 its own value for a setting. `clear` makes it follow the page |
| `/flatui tracker set 1 shape bar` | `icon`, `bar` or `text`, and `colour 4d99e6` for a bar or text |
| `/flatui tracker set 3 kit bell` | Gives tracker 3 a sound of its own |
| `/flatui tracker set 1 health 40` | A pet tracker shows your pet's health in red under 40% |
| `/flatui tracker set 1 happy on` | A pet tracker is low while a hunter's pet is not happy |
| `/flatui tracker use 2 <item>` | Sets what weapon tracker 2 puts on its weapon with a click |
| `/flatui tracker proc colour 1 ffd100` | One added proc's colour. `proc time 1 10` sets its time |
| `/flatui tracker proc sound Overpower bell` | A proc's own sound, or `none` to silence it. A proc of your class goes by its name, as `proc colour Execute ff3030` |
| `/flatui tracker proc reset Execute` | A proc's colour, sound and time as the page has them again |
| `/flatui tracker export` | Opens **Share**, to copy every tracker as text. `import` opens it to paste trackers |
| `/flatui tracker test` | Each look for 3 seconds: fine, low, missing, then the game's own look |
| `/flatui tracker check` | What each tracker shows and why, what happened in the last fight, and which trackers have a sound the game does not play in a fight |

## Defensives on you

The **Defensives on you** page (on by default) shows a row of icons for the shields, wards and protections other players cast on you, such as Pain Suppression, Blessing of Protection or Power Word: Shield. Each icon has its time left and the caster's name in their class colour. The time left turns amber in its last 5 seconds.

### Where the row sits

- **Place**: **Above the player frame**, **At the personal resource display** (the default), **Own position** or **Off**. **Own position** has its own box, **Defensives on you**, in `/flatui move`.
- **X offset** and **Y offset** (0) move the row from where **Place** puts it, above the player frame or at the personal resource display.

### Look

- **Icon size** (32). The time left and the charges on an icon grow and shrink with it.
- **Time left**: **On the icon** (the default), **Thin bar under the icon** or **Off**. The bar runs down with the time left, in the **Bar texture** of **Your buffs**, so the two rows can match, and the caster's name moves under it. That row stays open while this one is the bar and **Your buffs** is on, even with the time of **Your buffs** on the icon, and a change reaches this bar at once. The bars the game draws in a fight change once the game shows your buffs again.
- **Spacing** (3), **Caster's name** (on) and **Icon border** (on).
- **Buff tooltips** shows the game's own tooltip over each icon: **On** (the default), **Out of combat only** or **Off**. A click still goes through to the world. Settings on the **Tooltips** page do not change this tooltip.
- **Your own defensives** (on) also shows the ones you cast on yourself, such as Shield Wall or Ice Barrier.

### Sounds and flash

- **Sound when one lands** (**None** by default; **Raid warning**, **Alarm** or **Whisper warning**) plays once as a listed defensive from someone else comes on you.
- **Sound when one ends** (**None** by default, the same three sounds) plays once as one leaves you, so you hear Blessing of Protection or Pain Suppression drop.
- The game plays both sounds, so they work in a fight too. Spells you know yourself are left out, so a priest's own Power Word: Shield stays silent.
- **Flash when one lands** (on) gives each icon a quick white flash as it lands. The game draws it, so it works in a fight too.

### Which spells

**Add a spell** and **Remove a spell**, under **Spells**, change the list. For a buff that is not listed, type `/flatui defensives add` and its spell ID.

### Seeing it

Out of combat with no defensive on you, changing **Place**, **X offset**, **Y offset**, **Icon size**, **Time left**, **Spacing**, **Caster's name**, **Icon border** or **Flash when one lands** shows sample icons where the row now sits, for about 4 seconds. Picking a sound plays it and shows the samples landing.

`/flatui test icons` shows three sample icons for 8 seconds, out of combat only. They flash as they appear, play **Sound when one lands**, and **Sound when one ends** as they go. A chat line names each sound and whether the game played it: "Sound when one lands: Raid warning, played." A pull ends the samples at once: "Defensives on you: the pull ended the test."

### Defensives commands

| Command | What it does |
| --- | --- |
| `/flatui test icons` | Three sample icons for 8 seconds on those you have of **Defensives on you**, **Your buffs**, **Party cooldowns** and **Enemy cooldowns** |
| `/flatui defensives add 10060` | Adds a buff, by spell ID or shift-clicked spell |
| `/flatui defensives remove <spell>` | Removes one, by spell ID or name |
| `/flatui defensives list` | Lists the listed defensives with their spell IDs |

**Your buffs** is a tab of the **Personal resource display** page; see [Frames and bars](Frames-and-bars). **Party cooldowns** is in the **Group** group; see [Group](Group).

## Absorb shields

The **Absorb shields** page (on by default) shows the shields on you as bars. You get the total of every absorb on you, and a bar for each Power Word: Shield, Ice Barrier, Mana Shield, Fire, Frost or Shadow Ward, Sacrifice, protection potion or item. Each bar has the shield's icon, the amount it has left, its time left and the colour of the school it takes. Nothing shows while no shield is up.

As damage eats a shield, its bar and the total bar glide down over about a quarter of a second, so you see each hit take it. In a fight, while the game hides your buffs, the total keeps its live amount and each shield shows its time, filling by it.

### Bars

- **Show**: **The total and each shield** (the default), **The total only** or **Each shield only**.
- **Total bar is full at**: **Your shields** (the default: the size of the shields on you, as far as Flat UI knows it) or **Your health** (the shield as a share of your health).
- **Bar height** is also the size of the icon and the text. **Bars grow** sets whether the bars stack **Down** or **Up** from the top or the bottom of the **Absorb shields** box in `/flatui move`.
- **Time strip** (off) adds a thin bar along the foot of each shield that runs down with its time.

### Text

- **Amount** shows **Amount left** (the default), **Amount left and size** or **None**. The size of a shield is the most it held as Flat UI read it, or for your own shield what Flat UI works out from your spell power.
- **Time left** (on) turns amber in its last 5 seconds. **Spell name** (off) adds the shield's name.
- **Bar tooltips** (**On** by default) shows, over a shield's bar, the game's tooltip of its buff with what it has left, and over the total bar, each shield on you with its amount and time left. A click still goes through to the world.

### Colour

**Colour by school** (on) draws a shield that takes one school in its colour: Fire Ward orange, Frost Ward light blue, Shadow Ward violet and Mana Shield grey. A shield that takes every school, and the total, are in **Shield colour**.

**Shield stripes** (on) lays the game's striped shield pattern over each bar's fill, as the game draws absorbs on its later frames, tinted by the colour under it, with a soft bright edge where the fill ends. The bars the game draws in a fight have it too.

### Which shields

**Priest shields**, **Mage shields**, **Warlock shields**, **Protection potions** and **Items** are all on:

- **Priest shields**: Power Word: Shield and Contingency Plan.
- **Mage shields**: Ice Barrier, Mana Shield, Fire Ward and Frost Ward, also those a mage casts on you.
- **Warlock shields**: Shadow Ward and a voidwalker's Sacrifice.
- **Protection potions**: Fire, Frost, Nature, Shadow, Holy and Arcane Protection, and the greater ones.
- **Items**: items whose use absorbs damage, such as the Gnomish Harm Prevention Belt.

**Add a spell** and **Remove a spell** change the list. For a shield that is not listed, type `/flatui absorbs add` and its spell ID. Every absorb counts in the total all the same.

### When a shield breaks

Under **When a shield breaks**, **Sound** (**None** by default) plays when a shield goes before its time is up, and the bars flash red. It works only while the game shows your buffs; in a fight it may hide them. Out of combat, a pick plays it once and flashes the bars, so you know the warning before a shield breaks.

### Your target

**Your target's total** (off) adds a bar with the total of every absorb on your target. It has its own box, **Absorb shields: target**, in `/flatui move`. Out of combat, turning it on shows sample bars for a few seconds, so you see where it sits with nothing targeted.

### Seeing it

Out of combat with no shield up, changing a row of the look shows sample bars in the new look for about 4 seconds. Picking a sound with no shield up shows them and flashes them red.

`/flatui absorbs test` shows sample bars for a few seconds, out of combat only. The samples include your target's bar (640 of 2400) while **Your target's total** is on. A pull takes any sample away at once, so your real shields show. Test mode shows a Power Word: Shield and a Fire Ward whose times loop, and their total.

The **Personal resource display** page can also lay your shields over its health bar; see [Frames and bars](Frames-and-bars).

### Absorb commands

| Command | What it does |
| --- | --- |
| `/flatui absorbs test` | Sample bars for a few seconds, out of combat |
| `/flatui absorbs check` | The amount, time and secrecy of each shield on you |
| `/flatui absorbs add 17` | Adds a shield, by spell ID or shift-clicked spell |
| `/flatui absorbs remove 17` | Removes one, by spell ID or name |
| `/flatui absorbs list` | Lists the listed shields with their spell IDs |

## Charges

The **Charges** page (on by default) shows your own buffs that have charges as a row of glowing gems, like the game's own class resources: combo points, arcane charges, chi or holy power. Each charge is a gem in a socket: lit gems are the charges left, and empty sockets the ones used. The spell's name sits small above the left end of the row, the charges left as a large number at its right end, and the time left small above its right end, all outlined; where the row is too short for the name and the time side by side, the time sits after the count. The row sits just under the bars of the personal resource display, the width of the bars, stays while the buff is up and fades out as it leaves you.

It covers Lightning Shield, Water Shield, Earth Shield, Inner Fire, Shadowguard and Holy Shield, the stacks of a shaman's Maelstrom Weapon, and any buff with more than one charge that you add yourself.

### The gems of each spell

Each spell has the resource art that suits it, in its own colour; Lightning Shield's is Flat UI's own, the others are the game's:

- Lightning Shield: Flat UI's own small orbs of blue-white lightning, with thin arcs that turn slowly and now and then flare; in a fight where the game hides the charges, the orbs show without their arcs.
- Water Shield: the chi orbs, tinted sea green.
- Earth Shield: the druid's combo points, tinted earthy green.
- Maelstrom Weapon: the arcane charges, tinted electric blue white.
- Inner Fire: the druid's combo points, tinted gold.
- Shadowguard: the arcane charges, violet.
- Holy Shield: the holy power runes, warm gold.
- A spell you added: the charged combo points in your class colour.

Where the game lacks a piece of that art, the next set fills in for it, and then Flat UI's own soft glow and ring, so the row always draws. Lightning Shield's orbs are Flat UI's own art, so they always draw.

### How the gems move

- As a charge goes, its gem plays the game's fade of a spent resource with a quick white flash, and a Lightning Shield orb breaks in a small burst of sparks, with **Burst as a charge goes** (on).
- As you cast the buff again, or it gains charges or stacks, the gems light in turn, each with a short glow.
- As the count goes up, the large number pops: it jumps a little larger and settles back, as **Motion** on the **Flat UI** page sets.
- On the last charge, the last gem pulses.
- There are as many gems as the most charges the buff has had since you cast it, at most 10. Maelstrom Weapon has at least 5 gems, or as many as the game says it can stack, and more once it has had more stacks, at most 10; it lights one more with each stack, and its first stack does not pulse. In a fight it shows its stacks even when it was not on you as the fight began.
- While the **Proc alerts** art builds up Maelstrom Weapon's stacks over your character (**Art beside the character** and **Stacks build the art** on, as they are at first), its stacks show there and not here. Turn either off and they show here, as gems, or as its art with **Spell art**.
- With **Show used charges** (on), each charge you use stays as an empty socket, or a faint ring for Lightning Shield. Off, only the charges left show.
- Two buffs at once, such as a priest's Inner Fire and Shadowguard, sit one above the other, or side by side with the ring, arc or row of orbs.

### Look

- **Orb style**: **Resource bar** (the default), **Spell art**, **Ring round the icon**, **Arc over the icon** or **Row under the icon**.
- **Spell art** shows the game's own spell alert art for the buff, Maelstrom Weapon's for now, fainter on one charge and brighter with each one, with the count, time and name under it. A buff without such art, such as Lightning Shield, shows the resource bar. Maelstrom Weapon shows here only while **Art beside the character** or **Stacks build the art** of **Proc alerts** is off; with both on, its stacks build the **Proc alerts** art instead.
- **Fill the width** (on) spreads the gems out from end to end of the bars, each keeping its shape. Off, the gems sit 3 px apart in the middle, as they do at the row's own spot. With **Spell art**, the art takes the width of the bars, at most 240 px.
- **Gem size** (20 px) sets the size of each gem and its socket, or each orb of Lightning Shield. The text grows and shrinks with it. With **Spell art**, it sets only the size of the text under the art.
- **Name**, **Count** and **Time left** (all on) choose the text. The time turns amber in its last 10 seconds. With **Count** off, the number shows only past 10 charges.
- **Colour**: the **Spell's own colour** (the default, as listed above), your **Class colour**, or **One colour**, set with **Orb colour**. Class colour and One colour tint the gems and orbs.

The ring, arc and row of orbs round the icon stay as choices. Their orbs sit close round the middle, with the spell's name above them while **Name** is on, and **Spell icon** (off) shows the round spell icon there; without it the orbs ring the count. **Spin** (**Slow** by default, or **Still** or **Fast**) turns the ring, or sways the orbs of an arc or a row, and **Icon size** (40 px) and **Orb size** (12 px) set their sizes.

### Where it sits

**Place** puts the row **Under the personal resource display** (the default), **Above the personal resource display**, or at its **Own spot**. Under or above, it sits just clear of the bars, past a **Your buffs** row on that side, and follows them, also as Edit Mode moves the display or **Your buffs** changes its place. **Defensives on you**, a **Cooldowns** row and the **Trackers** placed at that display sit past it in turn. Above the display, **Defensives on you** and the **Trackers** both start at its top edge, so with both there, put the **Trackers** on the other **Side of the personal resource display** or move one with its **Y offset**. While that display is off or hidden, the row goes to its own spot, the **Charges** box of `/flatui move`, under the middle of the screen until you move it.

### When it shows

**Only in combat** and **Hide while mounted** (both off) hide it at those times, and the rows past it close up. **Sound when the last charge goes** (**None** by default) plays as such a buff leaves you on its last charge before its time is up; Maelstrom Weapon, which you spend on purpose, plays none.

In a fight, while the game hides your buffs, the game itself lights the gems and writes the count and time left. The glows, fades and pulse come back once it shows your buffs again. Under or above the display, the row keeps room in a fight for each such buff you have, so one you cast as the fight goes on does not run over the rows past it or over another.

### Which spells

**Add a spell** offers the buffs on you now with more than one charge, and the class spells you took off. **Take a spell off** removes one. You can also type `/flatui charges add` and a name, spell ID or shift-clicked spell.

### Seeing it

Test mode, a change of its look out of combat, and `/flatui charges` show a sample in the look you chose: Lightning Shield with 3 charges, one used every 2 seconds, then cast again, or with **Spell art**, Maelstrom Weapon gaining a stack each second up to 5. While the **Proc alerts** art builds up Maelstrom Weapon's stacks, the **Spell art** sample is Lightning Shield in the resource bar.

### Charges commands

| Command | What it does |
| --- | --- |
| `/flatui charges` | A sample for 8 seconds in the look you chose, out of combat and while none of its buffs is on you |
| `/flatui charges add Lightning Shield` | Adds a buff with charges, by name, spell ID or shift-clicked spell |
| `/flatui charges remove Lightning Shield` | Takes one off |
| `/flatui charges list` | Lists the buffs it shows |

## Warlock

The **Warlock** page is for warlocks only: a character of another class sees none of it, and its rows are greyed. It is on by default.

### DoT priority panel

A row of large icons between your player and target frames, one for each spell you choose, in your order. Each reads:

- **On your target**: full colour, with a bar under it and the seconds left on it.
- **Next to cast**: a quarter larger, with a bright gold edge. It is the first spell in your order that is not on your target, or your first channel when they all are.
- **Missing**: dimmed, with a red dashed edge.
- **Falling off**: under **Falling off under** (3 s), it pulses and its edge, bar and seconds turn amber.
- **Covered**: another bane or curse of yours is on the target, such as Bane of Doom while Bane of Agony is on the panel. It is never the next to cast.
- **Channelling**: Drain Life, Drain Soul and Wrack light up violet with a bar draining inside the icon while you channel them, and go back the moment the channel ends or is cut.

It shows while you have an enemy targeted. In a fight the game keeps your debuffs' times to itself, so the game draws the icon, bar and seconds of a DoT that is on the target; which one is next and the pulse come from Flat UI's count from your casts, and a resisted cast puts it back.

### The spell list

Click the panel out of a fight, or type `/flatui warlock`, for its list: every DoT, curse and channel you know. Tick a spell to put it on the panel and untick it to take it off. The arrows move a spell one place, Shift-click to the top or bottom, or drag a row by its grip. **Put back the Affliction order** gives Corruption, Bane of Agony, Siphon Life, Drain Life, Drain Soul and Wrack, the ones you know; Immolate stays in the list for you to tick. A spell of that order you learn later joins the panel once, in its place. The list is kept for each character.

### More on the page

- **Shadow Trance over the panel**: a large, dark Shadow Bolt icon fades in over the panel while Shadow Trance is up, with a violet edge that runs down as it runs out and the seconds inside it. While it is on, Shadow Trance plays no proc art beside your character; the glow on Shadow Bolt and the sound stay.
- **Your debuffs over the target frame**: your other debuffs on your target, such as a curse, Fear or Banish.
- **DoT damage on health bars**: a band on your target's and focus's health bar, and on enemy nameplates, as wide as the damage your DoTs still have to do. Where the health ends inside the band, your DoTs will finish the enemy, and a skull shows on the target frame and at the end of the panel. The game compares the two, so it works in a fight. After each fight it learns how hard your DoTs really hit from the game's damage meter. In **Modern** the band is one violet shade at 55% and the skull is white with a black outline; in **Flat** each DoT has its school's colour.

### Shards and summons

- **Soul Shard count**: how many are in your bags, amber at **Amber at or under** (3) and red at none.
- **Life Tap button**: casts your highest Life Tap and shows how many times you can cast it at your health now, leaving aside **Keep this much health for Life Tap**. Amber at 2 or fewer, red at none, and no number while the game keeps your health to itself. **Life Tap count on action buttons** shows the same count on your bars.
- **Stones**: Healthstone, Soulstone, Spellstone and Firestone, each with how many you carry. A click uses the stone you carry or makes one; a right-click makes one.
- **Summons**: your demons and Ritual of Summoning in a row from your pet frame.
- **Your demon's abilities**: up to four buttons for the demon you have out.

The buttons change out of a fight only: a demon brought out or a stone made in a fight gets its button as the fight ends.

As your Ritual of Summoning starts, **Say who you summon** writes in your party or raid chat "Summoning Ann to The Commons, Ironforge, click the portal please", and **Whisper the one you summon** whispers them "Mira is summoning you to The Commons, Ironforge". Once a cast, never in a battleground, and never while the game holds chat.

| Command | What it does |
| --- | --- |
| `/flatui warlock` | Opens the spell list |
| `/flatui warlock test` | Shows samples for 8 seconds |
| `/flatui warlock summon test` | Sample summon lines in your own chat only |

## Shaman

The **Shaman** page is for shamans only: a character of another class sees none of it, and its rows are greyed. **Shaman tools** at the top is on by default.

### Priority panel

**Priority panel** (on) is a row of large icons, one for each spell you choose, in your order. Each reads:

- **On**: Lightning Shield and Water Shield while they are on you, and your Flame Shock while it is on your target: full colour, with a bar under it and the seconds left.
- **Ready**: Stormstrike, Lava Lash, Earth Shock, Frost Shock, Chain Lightning and Molten Blast while they are ready: full colour. While they cool down they are dimmed and grey, with their seconds.
- **Maelstrom Weapon**: dimmed and grey, with its stacks, until it reaches five, then lit.
- **Missing**: dimmed, with a red dashed edge.
- **Running out**: with less time left than **Running out under** (3 s), its edge and bar turn amber.
- **Next to cast**: a quarter larger, with a bright gold edge: the first spell in your order that is missing, ready or running out. It grows to its larger size with a small spring, as **Motion** on the **Flat UI** page sets; see [Look](Look).

**Icon size** (48 px) sets the icons. The panel shows while you have a target, and all through a fight, once a spell is on it. It fades in and out over a fifth of a second, and the bars under the icons run down smoothly. A stack count pops as it changes, as **Motion** sets. Out of a fight, point at an icon for its name and state.

In a fight, while the game hides your auras, the panel counts your shields and Flame Shock from your own casts. Maelstrom Weapon has no cast to count, so it stays dim then.

In **Modern** the icons sit on a faint light fill with edges in the palette's colours, and the bars under them are green, as on the warlock's panel. The gold of the next spell, the dashes of a missing one and the amber of one running out keep their colours.

### The spell list

Click the panel out of a fight, or type `/flatui shaman`, for its list: every spell for the panel that you know. Tick a spell to put it on the panel and untick it to take it off. The arrows move a spell one place, Shift-click to the top or bottom, or drag a row by its grip. **Put back the first order** gives Lightning Shield, Flame Shock, Stormstrike, Earth Shock and Lava Lash, the ones you know. A spell of that order you learn later joins the panel once, in its place. **Spells on the panel**, **Move a spell earlier** and **Move a spell later** on the page do the same as the list. The order is kept for each character.

### Totem, imbue and shield buttons

**Totem, imbue and shield buttons** (on) is a row of buttons: one for each element, one for your weapon imbue and one for your shield. They start as Searing, Strength of Earth, Mana Spring and Windfury Totem, Windfury Weapon and Lightning Shield, or the first of each kind you know. A click casts it. A right-click out of a fight puts the next one of that kind you know on the button, and the choice is kept for the character.

- A totem's button shows the time left of the totem of its element you have down, with a sweep over the icon.
- The imbue's button shows the time left of the imbue on your main hand.
- The shield's button shows its charges, with a gold dot in its corner while it is on you. In a fight, while the game hides your auras, it shows no charges.
- A time turns amber under a minute. A button is dim and grey while its totem, imbue or shield is not up.

**A button for each element**, **Weapon imbue** and **Shield** turn the parts off, and **Button size** (32 px) sets their size. In **Modern** the buttons sit on a faint light fill with edges in the palette's colours. Buttons come, go and change spell out of a fight only.

`/flatui move` places the panel and the buttons with the **Shaman: priority panel** and **Shaman: totems, imbue and shield** boxes. Until you move them, they sit in the middle of the lower half of the screen, the buttons under the panel.

| Command | What it does |
| --- | --- |
| `/flatui shaman` | Opens the spell list, out of a fight |
| `/flatui shaman reset` | Puts back the first order |
| `/flatui shaman test` | Shows the panel and buttons as samples for 8 seconds |
| `/flatui shaman status` | Says what the panel and buttons show now |

## Warrior

The **Warrior** page is for warriors only: a character of another class sees none of it, and its rows are greyed. **Warrior tools** at the top is on by default.

### Priority panel

**Priority panel** (on) works as the shaman's, with **Running out under** (3 s) and **Icon size** (48 px), for the warrior's spells:

- **On**: Battle Shout while it is on you; Sunder Armor, Rend, Demoralizing Shout, Thunder Clap and Hamstring while they are on your target. Anyone's Sunder Armor, Demoralizing Shout and Thunder Clap count, so you do not cast them again in a group.
- **Building stacks**: Sunder Armor shows its stacks, with a red dashed edge, until it has five, and until then it can be the next to cast.
- **Ready**: Mortal Strike, Bloodthirst, Shield Slam and Whirlwind while they are ready; dimmed and grey with their seconds while they cool down.
- **Usable**: Overpower, Revenge, Execute and Victory Rush light the moment the game lets you use them, and are dimmed and grey otherwise, with their seconds while they cool down.
- **Next to cast**: a quarter larger, with a bright gold edge.
- **Stance each spell needs** (on): a spell that needs another stance shows that stance's short name in red in its corner, **Bat**, **Def** or **Ber**, and is never the next to cast. Point at it out of a fight to see the stance it needs.

In a fight, while the game hides your auras, the panel counts from your own casts alone, so another warrior's Sunder Armor, Demoralizing Shout or Thunder Clap does not count then.

**Rage bar with cost marks** (on) puts a thin rage bar under the panel, red, or the palette's highlight colour in **Modern**, with a white mark at the rage each spell on the panel costs and at Heroic Strike's, so you see what you can afford. It keeps working in a fight.

Click the panel out of a fight, or type `/flatui warrior`, for its spell list, which works as the shaman's. **Put back the first order** gives Battle Shout, Sunder Armor, Rend, Mortal Strike, Bloodthirst, Shield Slam, Overpower, Revenge and Execute, the ones you know.

### Stance and shout buttons

**Stance and shout buttons** (on) is a row of buttons for the stances you know and Battle Shout. A click casts it. The stance you are in is lit with a gold dot and the others are dim. Battle Shout shows its time left, amber under 15 seconds, and is dim while it is not on you; in a fight, while the game hides your auras, it shows no time. **Stances**, **Battle Shout** and **Button size** (32 px) set the parts and their size.

`/flatui move` places the panel and the buttons with the **Warrior: priority panel** and **Warrior: stances and shout** boxes.

| Command | What it does |
| --- | --- |
| `/flatui warrior` | Opens the spell list, out of a fight |
| `/flatui warrior reset` | Puts back the first order |
| `/flatui warrior test` | Shows the panel, rage bar and buttons as samples for 8 seconds |
| `/flatui warrior status` | Says what the panel, rage marks and buttons show now |

## Enemy cooldowns

The **Enemy cooldowns** page (on by default) puts icons for the cooldowns of enemy players beside their nameplates, so you see when an enemy has used Ice Block, Divine Shield or Kick, and when it will be back. It can also show bars for your target and focus.

### What Flat UI can see

The game hides enemy casts, and their buffs in a fight. Abilities that give a buff are tracked while you are out of combat, and timers already running stay. With **Show** at **Always, used ones dark**, an icon is bright only while a use of its ability would be seen. The others are dim with a question mark, not shown as ready. `/flatui enemy list` lists the abilities shown and whether their use can be seen where you are.

### Which abilities

- **Interrupts**, **Defensives**, **Crowd control breaks**, **Wards and immunities** and **Offensive cooldowns** are on. **Mobility** is off.
- **Add an ability** adds another one. For a spell that is not listed, type `/flatui enemy add`, the ability and its cooldown in seconds, as `/flatui enemy add Blink 15`.
- **Hide an ability** hides one you do not want.
- What you add or hide is saved for your whole account, not for one profile. `/flatui enemy reset` puts the list back as Flat UI ships it and says what it undid.
- **Crowd control break in arenas** (off) shows an enemy's crowd control break on the target and focus bars in an arena, so it needs **Place** at **Both** or **Bars for target and focus**.

### Where the icons show

- **Place**: **On enemy nameplates** (the default), **Bars for target and focus** or **Both**. The bars have their own boxes in `/flatui move`: **Enemy cooldowns: target** and **Enemy cooldowns: focus**.
- **Place on nameplates**: **Right of the health bar** (the default), **Left of the health bar**, **Above the name** or **Below the health bar**. Beside the health bar or above the name, the icons leave room for the game's own icons and stay off the enemy's character. Below the health bar they cover the enemy's character.

### Look

- **Show** sets whether an icon shows **Only while on cooldown** or **Always, used ones dark** (the default).
- **Border colour by kind** (on) gives interrupts, defensives and the others each a border colour of their own. Off, the border has the colour of the **Flat UI** page.
- **Icon tooltips** (**On** by default) work on the target and focus bars; icons on nameplates take no mouse. Pointing at an icon names the ability and the enemy and says Ready or the time left.

### Ready again

- **Flash when ready** (on) flashes the icon white as its cooldown ends.
- **Sound** (**Bell** by default) plays as a cooldown ends, for your target and focus only. Picking one plays it.
- **Shortest cooldown that sounds** (0 s, every cooldown) keeps short cooldowns quiet. At 30 s, a Kick or a Pummel on your target ends without the sound, while Divine Shield, Ice Block or a trinket still ring. The flash still shows for all of them.

### Seeing it

Test mode puts a Kick, an Ice Block and a Divine Shield on the target and focus bars, named in their tooltips, and plays **Sound** once. With **Show** at **Always, used ones dark**, the Kick stays bright and ready, the Ice Block sweeps dark and the Divine Shield is dim with the question mark of a use the game hides.

`/flatui test icons` shows three sample icons that flash and sound at their end, as **Flash when ready** and **Sound** say.

### Enemy cooldown commands

| Command | What it does |
| --- | --- |
| `/flatui enemy add Blink 15` | Adds an ability (a name, a spell ID or a shift-clicked spell) and its cooldown in seconds |
| `/flatui enemy hide 2139` | Hides an ability, by name or spell ID |
| `/flatui enemy list` | The abilities shown, and whether their use can be seen here |
| `/flatui enemy clear` | Forgets the running timers of enemies |
| `/flatui enemy reset` | Puts the abilities back as Flat UI ships them, undoing every add, hide and typed cooldown |
| `/flatui test icons` | Three sample icons on **Enemy cooldowns**, among other pages |

## Boss alerts

The **Boss alerts** page (on by default) shows what a boss is about to do, in boss fights only: a bar for each spell a boss casts, large warnings in the middle of the screen, and timers learned from your earlier pulls. The fight with Onyxia has rules of its own. The page needs the Boss alerts part, `FlatUI_BossAlerts`.

A boss fight starts when the game starts a boss encounter, or when a boss frame shows an enemy while you are in combat. It ends with the encounter, or, when the game started none, as you leave combat. Outside boss fights the page shows nothing and does no work.

### What Flat UI can see

The game hides most boss spells and their targets. A spell it hides shows on its bar only as the game draws it: Flat UI cannot read it, so it starts no timer or Onyxia warning, and when its time is hidden too the bar stays full until the cast ends. A target it hides shows only as the game draws it, and plays no sound. `/flatui bossalerts` says how many casts, targets and boss emotes the game hid in the last boss fight, and `/flatui status` adds that line while something was hidden.

### Casts

- **Cast bars** (on) shows a bar for each spell a boss casts, with its icon, name, caster and time left. Casts are amber and channels green.
- **Also adds on nameplates** (on) adds the casts of the other enemies with a nameplate in the fight, such as Onyxia's guards.
- **Who it is aimed at** (on) names the caster's target under the bar, as "on Mara". Flat UI reads it as the cast starts, again a moment later, and each time the caster turns to another target.

### Aimed at you

- **Big warning when it is aimed at you** (on) turns the bar of a cast aimed at you red and shows its name in large letters in the middle of the screen, as "Fireball on you", until the cast ends. While you tank the caster, its bar still turns red but no large warning shows, as most of its casts are aimed at you.
- **Sound when it is aimed at you** (**Raid warning** by default) plays once for each cast aimed at you, unless you tank the caster, and when a boss whispers to you. It never plays for a target the game hides. Picking one plays it.

### Onyxia

In the fight with Onyxia:

- **Deep Breath warning** (on) shows "Deep Breath" in large letters with a count from 5 as it starts, from Onyxia's emote or cast. When the game hides both, no warning shows.
- **Guards' Blast Nova** (on) names Onyxia's two Lair Guards "Guard 1" and "Guard 2" in the order they first cast. Their Blast Nova bars are purple and their Ignite Weapon bars blue, and "Guard 1: Blast Nova" shows in large letters as one starts. A spell the game hides gets no colour or warning and shows only as the game draws it, and when the game also hides which enemy cast it, so does the guard's name. Their casts show even with **Also adds on nameplates** off, and so do the casts of an add when the game hides which enemy it is, as Flat UI cannot tell it from a guard.
- **Fireball target** (on) shows who each of Onyxia's casts is aimed at, even with **Who it is aimed at** off, and a Fireball at you in large letters, even with **Big warning when it is aimed at you** off. A target the game hides shows only as the game draws it, and a Fireball the game hides shows in large letters only with **Big warning when it is aimed at you** on.
- **Threat warning** (on) shows "Your threat is over the tank's" in large letters when your threat on Onyxia passes the tank's, at most once in 5 seconds, unless you tank.

### Timers

- **Timers for what comes next** (on) learns from each pull when a boss's spells come: the time from the pull to the first one, and the time between them. From the next pull on, a dimmer bar counts down to the next one, as "in 12s", and stays 5 seconds past its time before it goes.
- The first pull of a boss has no timers. Each spell keeps its first time and its middle gap from each of its last 6 pulls, and the bar takes the middle one, so one odd pull does not throw it off. A boss encounter Flat UI joins late, after a reload or when you turn the page on during it, teaches only the time between spells.
- For every boss it learns the spells its boss frames cast and the spells its emotes name. For Onyxia it also learns Deep Breath, Fireball and her Knock Away, and Threat cut each time someone passes the tank's threat on Onyxia, even with **Threat warning** off; a taunt or her taking off is not counted. While **Guards' Blast Nova** is on, it learns each guard's Blast Nova and Ignite Weapon apart, as "Guard 1: Blast Nova". A spell the game hides starts no timer.
- What is learned is kept for your account, for every character, up to 60 bosses with 30 spells each. Past that, a new boss or spell takes the place of the one seen longest ago, and other spells never push out Onyxia's Deep Breath, Fireball, Threat cut, Knock Away or guard timers. `/flatui bossalerts` lists it, and `/flatui bossalerts forget` forgets it all.

### Look

- **Bar width** (220 px), **Bar height** (18 px) and **Bar texture** (**Same as the Flat UI page**) set the bars.
- **Most bars** (5) sets how many show at once. With more than that, the timers furthest off go first, then the oldest casts. Onyxia's timers for Deep Breath, Fireball, Threat cut, Knock Away and the guards go after the other timers.
- **Grow** (**Down**) stacks the bars down from the top of their box, or **Up** from its bottom.
- **Warning size** (28 px) sets the large letters. Up to 3 warnings show at once: a cast aimed at you comes first, then the newest. Casts whose target the game hides share one line, which shows only the one aimed at you and stays empty when none is.
- Two boxes in `/flatui move` place them: **Boss alerts: cast bars** and **Boss alerts: warning**.

### Seeing it

Test mode shows samples under the title "Boss alerts: samples": Onyxia's Fireball aimed at you, with its red bar and "Fireball on you", Guard 1's Blast Nova, a Deep Breath timer and the threat warning, each while its row is on. With **Moving** on they run on a 12 second loop, and the first round of a session plays **Sound when it is aimed at you** once. See [Test mode](Test-mode).

### Boss alert commands

| Command | What it does |
| --- | --- |
| `/flatui bossalerts` | What the timers have learned for each boss, and what the game hid in the last boss fight |
| `/flatui bossalerts forget` | Forgets every learned timer; each boss starts again from its next pull |
| `/flatui test` | Samples of the bars and warnings, among the other pages |

## Combat text

The **Combat text** page places your combat numbers in front of enemy nameplates and sets the scroll areas, colours, friendly units and warnings of combat text. It has its own guide: [Combat text](Combat-text).

Every setting of this group, with its default: [Settings: Combat](Settings-Combat).
