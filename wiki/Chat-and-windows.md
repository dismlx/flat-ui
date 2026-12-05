The **Chat and windows** group styles the chat windows, the tooltips and the game's windows. It also adds a few helpers to chat: web addresses you can copy, your name in colour when someone writes it, and a box to copy recent chat.

## Chat

**Restyle chat and tooltips** (on), at the top of the **Chat** page, is one switch for **Chat**, **Tooltips**, **Spell tooltips** and **Gear comparison**. The last two sit under **Character and gear**; see [Character and gear](Character-and-gear).

The **Chat** page has two tabs: **General** for the look of the chat windows and the input box, and **Chat text** for what the lines say.

### General tab

#### Chat windows

- **Chat window background** (on) gives each chat window a flat background, at **Chat window opacity** (60%). This replaces the opacity in the game's chat window settings. **Chat window border** (on) adds a thin border.
- **Chat tabs** (on) styles the tabs. **Chat tab opacity** sets how bright the tabs and their names are: **Selected 100%, others 60%** (the default), **All 100%** or **As the game has it**.
- **Tab colour by what the window shows** (on, needs **Chat tabs**) gives each tab the colour of what its window is for, in your own chat colours: a strip along the bottom of the tab and a faint tint over it, both brighter on the chosen tab. Whispers come first, then guild, officer, raid, instance and party, then channels (a window with one channel takes that channel's colour), then any other kind such as loot, then say, yell, emote or system. The combat log has a red of its own, and a window that shows most kinds of chat, as the main one does, stays plain. The tab names are plain light text in place of gold; a tab lit by a line that names you still lights up. Off gives the names the game's colours back.
- **Chat button background** (on) styles the buttons beside the chat.

#### Chat input

- **Chat input box** (on) styles the box you type in. **Input box position** is **Below the chat window** (the default) or **Above the chat window**, and **Input box opacity when idle** (35%) dims it while you are not typing.
- **Border while typing** colours the box's border as you type: **Chat type colour** (the default), **Highlight colour** or **Plain border**.
- **Letters left while typing** (on): once 50 or fewer letters are left in a line, a small dim number at the right of the box counts down what is left, amber at 20 and red at 0. A long raid call or trade post is then not cut off without warning. A link counts only its name.
- **Arrow keys without Alt** (on): while you type, the arrow keys move the cursor, and Up and Down bring back the lines you sent, as in any text box. Off, they turn and move your character as the game has it, and edit the text only with Alt held.

#### Border and background

**Own border and background** (off) gives the chat its own **Border colour**, **Background colour** and **Background opacity** (85%).

### Chat text tab

#### Game settings

**Timestamps** (**None** by default, or a time such as **15:27** or **03:27 PM**) and **Class colours in chat** (**Always** by default, or **Never** or **Per channel**) set the game's own settings, so you can change them here.

#### Font

**Chat font**, **Chat text outline** and **Chat text shadow** (on) set the look of the chat lines.

#### History and fading

- **Lines kept per window** (128, up to 2048) sets how far back you can scroll.
- **Fade old messages** (on) fades lines after **Fade after** (120 s).
- **Show recent chat after a reload** (off): each time you reload or log in, the lines of the last hour show again in your main chat window. That covers say, yell, emotes, party, raid, guild, officer and whispers. **Lines to show again** (50, 10 to 200) sets how many. Each name in those lines is a player link, in its class colour where the game knows it: click it to whisper, or right-click it for the player menu, as on a live line. They are kept in this character's saved settings. Lines the game withholds in fights and dungeons are not kept.
- **Numbered channels too** (off) adds General, Trade and the other numbered channels, both after a reload and in **Copy recent chat**. It works on its own, with **Show recent chat after a reload** off too.

#### Copy recent chat

**Copy recent chat** opens a tall box with the last lines Flat UI heard, ready to copy. Open it in any of three ways:

- Pick **The last 50 lines** or **The last 200 lines** in the **Copy recent chat** row.
- Type `/flatui copy`, or `/flatui copy 200` for up to 200 lines.
- Press a key of your own: bind **Copy recent chat** under **Flat UI** in the game's Key Bindings. The same key closes the box.

The box holds say, yell, emotes, party, raid, guild, officer and whispers, and with **Numbered channels too** the numbered channels. With **Show recent chat after a reload** on, it also holds lines from before your last reload. Each line reads as "[21:04] [Party] [Mara]: text", with links as their name in brackets and colours left out.

Every line is selected as the box opens, so Ctrl+C copies them all and the line over the box says "Copied 50 lines." To copy a part, drag over it, or use Shift and the arrows. After a click in the box, Ctrl+A (Cmd+A on a Mac) selects every line again. The box fades in with the game's window sounds. Escape, or the small cross at its top right, closes it. It never opens in a fight. The **Copy recent chat** box of `/flatui move` places it.

#### Channels

**Channel names** is **Number and name ([2. Trade])** by default. The lines of General, Trade, LocalDefense and the other numbered channels then read "[2. Trade]" and "[1. General]" in place of "[2. Trade - City]" and "[1. General - Elwynn Forest]". A click on the label still opens the channel. **As the game has it ([2. Trade - City])** gives the long names back.

#### Links

- **Web addresses as links** (on): a web address in a chat line becomes a link. Click it for a box with the address selected, ready to copy. Ctrl+C there says "Copied." and closes the box a moment later, so your keys move your character again. The box fades in with the game's window sounds, and the small cross at its top right closes it too. Not in a fight: chat then says to click it again after.
- **Tooltips of chat links** (on): while the mouse is over an item, spell, achievement or quest link in a chat window, its tooltip shows. A quest's shows its level, text and objectives. Not in a fight.

#### Mentions

**Your name in chat** (on) colours your name where another player writes it in say, yell, an emote, party, raid, guild, officer or a numbered channel such as Trade. It shows in **Your name colour**, a bright orange. It matches the whole name only, in any case, never inside a link or a web address, and not in whispers or your own lines.

- **Sound when you are named** (**None** by default, or **Spell alert**, **Chimes**, **Bell**, **Warhorn**, **Raid warning**, **Alarm** or **Whisper warning**) plays once for each line that names you, at most once a second. Picking a sound plays it.
- **Light the tab that names you** (on) needs **Chat tabs** on the **General** tab. A chat tab you are not looking at, such as Trade, Guild or LFG, lights up in **Your name colour** with a slow, soft pulse when a line in it names you. A small number at its top right corner counts those lines, up to "9+". It goes back as you click the tab.
- **Flash the game's icon when you are named** (on): while the game is in the background, its icon on the taskbar or dock flashes for a line that names you, as it does for a whisper, at most once every 10 seconds. A player who has alt-tabbed out while waiting for a raid call or a "Mara, inv?" in guild chat sees it.

**Other words to colour** colours more words the same way, with the same sound: "tank", the name of your alt, or your guild's raid call word.

- Its first line, **Add a word...**, opens a small box. Type the word and press Enter, or press Escape to close it. A word it will not take says why.
- Pick a word in the list to stop colouring it.
- You can keep up to 20 words, for all your characters. Each is one word of 2 to 24 letters with no space. Only whole words match, in any case.
- `/flatui words add tank`, `/flatui words remove tank` and `/flatui words` do the same from chat.

#### Who is speaking

**Colour by who is speaking** (on) gives the names of the people you know a colour of their own in the game's chat windows. It works in whispers you get and in those you send ("To [Name]:" takes the colour of who you wrote to), in Battle.net whispers, and in say, yell, emotes, party, raid, guild, officer, instance and the numbered channels such as Trade. System, loot and combat lines stay as they are, and so do your own lines. A click on a name, R to reply, whisper tabs, ignore and timestamps work as before.

- **Battle.net friends** (on) in **Battle.net friend colour**, the game's Battle.net blue. In the **Modern** theme the colour, left as it is, shows in the Battle.net colour of its palette: a light crimson with **Starcaller**, to match its red borders.
- **Friends** (on) in **Friend colour**, gold: the players on your friends list.
- **Guild members** (on) in **Guild member colour**, green. Not in guild and officer chat, where everyone is.
- **Party and raid members** (on) in **Party and raid member colour**, the party blue. Not in party, raid and instance chat, where everyone is.

Someone who is more than one takes the first that is on, in this order: Battle.net friend, friend, guild member, group member. Anyone else keeps the game's colour, or their class colour with **Class colours in chat**.

**What takes the colour**:

- **The name** only.
- **The name and a soft whisper tint** (the default): the name, and the text of a whisper in a soft mix of its colour and the whisper colour, so it still reads as a whisper.
- **The name and the whole line**: the text of every line from them too. Links in it keep their own colour.
- **A bar before the name**: a small bar in the colour, while the name keeps its class colour.

## Tooltips

The **Tooltips** page has two tabs: **General** for the look of every tooltip, and **Combat and extra lines** for when tooltips show and what they add. Where the tooltip sits on screen is set on the **Tooltip position** page; see [Layout](Layout).

### General tab

#### Tooltips

- **Tooltip border and background** (on) gives tooltips a flat look. **Tooltip background** is **Near black** (the default), **Black**, **Dark blue** or **Dark brown**, at **Tooltip opacity** (70%). **Tooltip shading** is **Flat** (the default), **Lighter at the top** or **Darker at the bottom**.
- **Item quality border** (on) gives an item's tooltip a border in the colour of its name.
- **Elite and Rare on tooltips** (on) ends a creature's tooltip with a line: Elite, Rare, Rare Elite or Boss. **Elite and Rare tooltip border** (on) makes the border gold for an Elite, silver for a Rare and red for a Boss.
- **Own border colour** (off), under **Tooltip panel**, sets a **Border colour** of your own.

#### Unit colours

- **Unit tooltip border** is **Plain** (the default), **Reaction colour** or **Class colour for players**.
- **Class colour on player names** (on) and **Class colour on the class line** (on) colour a player's name and the line with their level, race and class.
- **Raid marker on the name** (on) puts the skull, moon or other raid marker a unit carries as a small icon before its name, so the sheep target stands out in a dungeon.
- **Away and busy after the name** (on) writes a dim `<AFK>` or `<DND>` after the name of a player who is away or busy, as "`Mara <AFK>`".
- **Guild colour and rank** (on) colours a player's guild line green for your own guild and a soft blue for another, with their rank after the guild's name, as "Officer".

#### Size and text

**Tooltip size**, **Title size** and **Text size** (all 100%) size the tooltip, its first line and the rest.

#### Tooltip health bar

- **Health bar border and fill** (on) styles the health bar under a unit's tooltip, in **Bar texture**.
- **Health bar colour** is **Class colour for players, reaction for the rest** by default: a mage's bar in class blue, a hostile mob's in red and a neutral one's in yellow, kept through every change of health, in a fight too. **Green, as the game has it** gives the game's green back.
- **Hide the health bar** (off) takes the bar away. **Health bar height** is 8 px.
- **Health text on the bar** writes the unit's health on the bar in small outlined text, as 64% or 1.2k / 2k. It is **Percent** by default, or **Current / max**, **Current and percent** or **None**. It stays up to date while you point at the unit, also in a fight. Its size follows **Health bar height**, and a bar under 5 px has none. A dead unit reads Dead.

### Combat and extra lines tab

#### Fade

**Fade out** sets how a tooltip goes once you stop pointing at it: **Fast** (the default) ends the game's fade early, **At once** hides it straight away, and **As the game has it** keeps the game's fade.

#### Combat

- **Tooltips in combat** is **Show as usual** by default. **Hide unit tooltips** hides the tooltips of units in a fight, and **Unit tooltips hidden** then picks **Every unit** (the default), **Enemies** or **Friendly units**. **Hide every tooltip** hides them all in a fight.
- **Where**, for either kind of hiding, is **In combat** (the default) or **In combat in dungeons and raids**. With the second, tooltips still show in fights in the open world.
- **Show anyway while holding** (**No key** by default, or **Shift**, **Ctrl** or **Alt**) shows a hidden tooltip while you hold that key.
- **Spell tooltips**, **Buff and debuff tooltips** and **Item tooltips** each pick **Show** (the default), **Hide in combat**, **Hide in dungeons and raids** or **Hide always**. **Show anyway while holding** still shows them. **Buff and debuff tooltips** covers your own buffs and debuffs and those on party and raid frames; the target and focus frames use a tooltip of the game's own that Flat UI cannot hide.
- **Party and raid frame tooltips** covers the unit tooltips of the game's party and raid frames: **As other units** (the default), **Out of combat only**, **Only with a key** or **Off**. With **Only with a key**, hold **Key for party and raid frames** (**Shift** by default) as you point at a frame. Clicks on the frames do not change, and the box of buffs and debuffs beside a party frame still shows.

#### Extra lines

- **Item, spell, quest and NPC IDs** (on) ends a tooltip with a grey ID line: Item ID, Spell ID, "Quest ID: 5149" on a quest link, Currency ID on a currency, and "NPC ID: 448" on a creature. Players get none.
  - **Icon ID** (off) adds the number of the icon file after it.
  - **Show IDs** is **Always** by default, or **While holding Shift**, **While holding Ctrl** or **While holding Alt**.
  - **Temporary enchant ID** (on) shows, on a weapon you wear, the ID of its poison, oil, stone or imbue.
- **Item count in bags and bank** (on) adds a grey line such as "Count: 5 in bags, 25 with bank". When **Counts in tooltips** on the **Bags** page names this character, its line takes this one's place, so the count is not said twice. See [Bags and items](Bags-and-items).
- **Item level** (on) writes a weapon's or a piece of armour's level under the game's own lines, as "Item level 63" in gold. It shows on a quest reward, a chat link and a loot roll item too, and in the comparison beside it, so the levels stand side by side.
- **Proc rates and cooldowns** (on) adds a grey line for each proc of a weapon, its enchant, a set bonus or other gear, also in the comparison beside it: how many times a minute it fires, its chance on each hit, and its cooldown.
  - On a weapon the chance is at its own speed, as "Proc: 1 a minute, 4.3% a hit at speed 2.60; no cooldown". A weapon enchant gets a line of its own, named, as "Crusader proc: 1 a minute, 4.3% a hit at speed 2.60; no cooldown".
  - On other gear the chance is at the speed of the main hand you wear, as "at main-hand speed 2.40"; with none, the line gives the rate a minute only.
  - A proc that is a chance and not a rate reads as "Proc: 2% a melee hit taken; no cooldown", and one that fires every time as "Proc: every block; cooldown 1 sec". A proc with its own name says it, as "Drain Life proc: 3% a melee hit taken; no cooldown" on Skullflame Shield, which has a second line for its Flamestrike.
  - A set bonus starts with the pieces it needs, as "(6) Set proc", and shows on each piece of the set.
  - "about" marks a rate that is not known for sure: an estimate, or a classic item's rate taken from its Season of Discovery version, as "Proc: about 0.4 a minute, 1.6% a hit at main-hand speed 2.40; no cooldown" on Heart of Wyrmthalak.
  - The rates come from the numbers of two simulators: the Classic Era one for classic items and the Season of Discovery one for the rest. An item with no known rate gets no line, and a temporary enchant such as a poison or an oil gets none either.
- **Item and spell icons** (on) puts the icon before the name of an item, a spell, a buff or a debuff. Not on the target and focus frames, whose buff tooltip is the game's own.
- **Who cast a buff or debuff** (on) ends a buff's or debuff's tooltip with a grey line naming who cast it, in their class colour: "Cast by Eli", "Cast by You", "Cast by your pet (Wolf)", or "Cast by Mara's pet (Imp)" for a group member's pet. On a debuff on a party member it names the enemy that put it there. It works on your own buffs and debuffs and those on party and raid frames.
- **Target of units** (on) adds a line naming what a unit targets, in its class or reaction colour. When it targets you it reads "You", in red while it is a unit you can attack.
- **Who in your group targets it** (on): in a party or raid, a grey line names the members whose target the unit is, as "Targeted by: Mara, Eli, Ivo" in class colours, at most six then +N. It stays up to date while you point at the unit, and reads "Targeted by: no one" once no one has it.

#### Item comparison

- **Compare items only while holding Shift** (on): the items you wear show beside an item's tooltip only while you hold Shift. This sets a game setting that the game's options do not show, at the next reload, and the reload notice names the row until then; turned off, the game's own value is back at the next reload.
- **Hint while Shift is up** (on): an item you could wear ends its tooltip with a dim line, "Shift: compare with what you wear", which goes as you hold Shift. It reads "and your spells" too while the gear lines wait for the comparison. Not on the items you wear.

## Windows

**Restyle windows** (on), at the top of the **Windows** page, gives the game's windows a dark, flat look. It is also the switch for the **Which windows** tab and the **Item slots** page (under **Bags and items**; see [Bags and items](Bags-and-items)). Turning it off takes full effect after `/reload`.

The **Windows** page has two tabs: **General** for the look, and **Which windows** to choose the windows it styles.

### General tab

#### Look

- **Theme** (**Flat**) chooses the look of the windows. **Flat** is the dark, flat look in your own colours. **Modern** has near-black backgrounds, nearly solid, edges in the colours of its **Palette**, small uppercase titles in a dim grey, the chosen tab, highlights and ticked check boxes in the palette's highlight, and a faint glow in it just outside the edge of each window that brightens a little while you point at it. With the **Starcaller** palette it is black and red: deep red borders and crimson highlights. The game's windows have a calm edge one pixel wide, dark red with **Starcaller**; the bag and bank windows have no glow, and neutral dark grey edges on their slots and buttons. It covers the game's windows Flat UI restyles, Flat UI's own windows (the bags and bank, the gear comparison window and item finder, the trinket queue, **What's new** and the copy boxes), the accent of the options window and Flat UI's nameplates (see [Nameplates](Nameplates)), and also the unit frames, cast bars, tooltips, chat, the friends list, the cursor ring, the minimap and HUD, the objective tracker, the loot window and the warlock's, shaman's and warrior's tools. It changes at once; a window the game guards in a fight changes as the fight ends. Your **Button and slot colour**, **Highlight colour**, **Window opacity** and the options window's **Accent colour** stay as you set them and are back with **Flat**. **Own title colour** still colours the titles with **Modern**.
- **Palette** (**Your class**), greyed until **Theme** is **Modern**, chooses its colours. **Your class** takes the palette of the class you play. **Starcaller**, a warlock's, is the deep red and crimson that was **Starcaller Dark Side**, with a warlock's violet for warlocks. Each other class has a palette made from one colour of its own: bronze for a warrior, rose for a paladin, green for a hunter, gold for a rogue, ivory for a priest, blue for a shaman, ice blue for a mage and orange for a druid, with edges, lines and the glow in deeper shades of it. **Neutral** is the same near-black with grey-blue edges and highlight. Every palette but Starcaller keeps the game's class colours. Any palette can be picked by name, and a change shows at once, with no reload. A profile that had **Starcaller Dark Side** keeps it as **Modern** with **Starcaller**.
- **Window opacity** (80%) sets how solid the windows are.
- **Button and slot colour** and **Highlight colour** colour the buttons, slots and highlights.
- **Icon crop** (9%) trims the edge of each icon.
- **Show portrait** (off) brings back the round picture at the top left of a window.

#### Controls

- **Buttons**, **Tabs**, **Scroll bars**, **Text boxes and dropdowns** and **Progress bars** (all on) style each kind of control.
- **Side tabs** (on) styles the icon tabs of the Character, Inspect, Collections, Looking For Group, bank and Professions windows. **Square side tab icons** (on) makes them square, and **Side tab size** is **Small** by default, or **Medium**, **Large** or **Game's size**.
- **Check boxes** (on) styles check boxes.

**Side tabs** and **Check boxes** take full effect after `/reload` when you turn them off.

#### Menus, lists and toasts

**Right-click and dropdown menus**, **Chat name completion list**, **Battle.net toasts** and **List rows and headers** (all on) style each of these. **List rows and headers** takes full effect after `/reload` when you turn it off.

#### Window art

These rows choose which of the game's pictures and page art the restyled windows keep. Each needs its window ticked on the **Which windows** tab.

- **Race background on the Character window** (off): the picture behind your character.
- **Spellbook parchment** (off): as Flat UI comes, the Spellbook has dark flat pages with light text. Spell names are white, the lines under them grey, and headers and the page number gold. Tick this row for the game's parchment pages and their dark text.
- **Dark quest, gossip and book pages** (on): the quest giver, gossip, book and letter pages and the quest log details are dark with light text. This sets the game's own Quest Text Contrast to Dark for your account at the next reload, and the game draws the dark page itself. The reload notice names the row until then. Off, the parchment comes back, and the contrast you had before at the next reload. A page already open changes the next time it opens. `/flatui status` says when the game kept its own value.
- **Talent window backdrop** (off): the class picture behind the talents and the Legacy pages.
- **Looking For Group eye** (off) and **Looking For Group role backgrounds** (off).

#### Title

**Title size** (100%) sizes the window titles. **Own title colour** (off) colours them in **Title colour**, a gold.

#### Other addons

**RestedXP's windows** (on) gives that guide addon's windows Flat UI's look while it is loaded: the guide window and the steps in it, the arrow, the active item and target buttons, its right-click and dropdown menus and its other windows, such as the party steps window. They take Flat UI's flat backdrop and thin border, the bar texture, the fonts of the **Fonts** page while that page is on, and the colours of **Theme**, black and red with **Modern** and its **Starcaller** palette. The rows of its step list light up in the accent colour while you point at them, and with **Modern** its arrow is in the palette's highlight all over, deep red with **Starcaller**. A window that addon hides the background of keeps it hidden. Without that addon the row does nothing, and its own settings are never changed. Off gives it its own look back, in full after `/reload`. `/flatui status` says when a version of it is not one Flat UI knows, which then keeps its own look.

**Polestar's windows** (on) offers that guide addon a skin named **Flat UI** while it is loaded. Pick it once in that addon's own Theme settings, where skins are chosen; Flat UI never picks it for you. Its windows, the guide window and its steps, buttons, scroll bars and menus then take the colours of **Theme**, Flat UI's thin borders and the fonts of the **Fonts** page while that page is on, and they change as soon as you change **Theme**, **Highlight colour**, **Button and slot colour** or **Window opacity**. The step you are on gets a thin bar in the accent colour. Its waypoint arrow becomes Flat UI's own flat dart in your **Highlight colour**; with **Modern** it is in the palette's highlight with a faint glow and a ring in it, deep red with **Starcaller**, and its windows have the same faint glow as Flat UI's. Your own colours in that addon, such as its arrow colour or accent, still win. Off gives it its own colours back at once and its own arrow after `/reload`; the skin you picked waits and comes back when you turn the row on. Without that addon the row does nothing. `/flatui status` says when a version of it is too old for the skin.

### Which windows tab

Each row styles one family of the game's windows, and all are on:

- **Character**
- **Looking For Group**
- **Friends, channels and raid**
- **Vendor, mail, quest, trade and trainer**
- **Bags and bank**
- **Spellbook, talents, professions and legacy**
- **Game menu, options and pop-ups**
- **Auction house**
- **Guild, communities and guild bank**
- **Inspect and dressing room**
- **Macros and help**
- **World map and flight map**
- **Collections, stable, sockets and other windows**

Untick a row to leave those windows as the game draws them. Turning a row off takes full effect after `/reload`.

### Where windows open

Where a window opens, how you drag it and its size are set in the **Windows** section of the **Movers** page, under **Layout**. With **Open windows under the unit frames** (on), a window the game would open with its title over the player or target frame at the top of the screen, as it does with the Character window, the Spellbook, the map and Professions, opens just under them. A window beside it opens at the same height. A window you drag by its title stays where you put it. In `/flatui move`, drag the grip at the bottom right of a window's box to size the window. See [Layout](Layout).

## Commands

| Command | What it does |
| --- | --- |
| `/flatui copy` | Opens a box with the last 50 chat lines Flat UI heard, ready to copy. Not in a fight. |
| `/flatui copy 200` | The same with up to 200 lines. |
| `/flatui words` | Lists the other words coloured in chat as your name is. |
| `/flatui words add tank` | Colours a word in other players' lines as your name is, with the same sound. |
| `/flatui words remove tank` | Stops colouring it. |
| `/flatui status` | Says what is styled, with notes such as whether the game kept its own Quest Text Contrast. |

See [Commands](Commands) for every command.

Every setting of this group, with its default: [Settings: Chat and windows](Settings-Chat-and-windows).
