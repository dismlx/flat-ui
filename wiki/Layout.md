The **Layout** group decides where things sit and when they show. It holds four pages: **Movers**, **Fading**, **Hidden frames** and **Tooltip position**. The boxes you drag to move frames open with `/flatui move`, or with the **Move frames** row at the top of the options window's sidebar.

## Move frames

**Move frames**, above the groups in the sidebar, opens the same boxes as `/flatui move`. Every frame Flat UI can move gets a box: the game's unit frames, action bars, minimap, buffs, chat and the rest, Flat UI's own frames such as the cooldown icons, trackers and combat text, and the game's windows. Drag a box to move its frame.

![The /flatui move boxes](https://raw.githubusercontent.com/dismlx/flat-ui/main/media/flatui-movers.jpg)

### Opening and closing

- Type `/flatui move` to open the boxes, and again to close them. The first time after a login or reload, chat explains how the boxes work.
- **Done**, on the toolbar or the lower **Movers** panel, ends the session and keeps your changes.
- Escape first lets go of any selected boxes. With nothing selected, it asks **Keep your changes?** and says how many frames moved. **Keep moving** goes back to the boxes, **Discard** puts every frame back as it was when you opened them, and **Keep** keeps them.
- While the boxes are open, every faded frame is at full, so a frame at 0% is never an empty box. After **Done**, faded frames wait **Wait before fading** and fade again.

The boxes do not open in a fight. Typed in a fight, `/flatui move` says "Flat UI: /flatui move opens when the fight ends." and the boxes open as it ends; typing it again in the same fight takes that back. The **Move frames** row reads **After the fight** while you are in a fight. If a fight starts while the boxes are open, chat says "Flat UI: Movers pause for combat." and they open again as it ends.

### Moving one frame

| Action | What it does |
| --- | --- |
| Drag | Moves the frame. |
| Mouse wheel | Nudges it up or down by a pixel. |
| Shift and mouse wheel | Nudges it left or right by a pixel. |
| Ctrl and mouse wheel | Changes its size in 5% steps, from 50% to 200%. Windows go from 60% to 150%. |
| Drag the grip at the bottom right of a game window's box | Sizes the window in 5% steps, from 60% to 150%, with its top left corner where it is. The box, its label and the inspector's **Scale** follow as you drag, and letting go saves the size as **Scale** does; with **Positions and sizes** at **Back to default when the window closes**, as Flat UI comes, that size lasts until the window closes, and **Kept** keeps it. Double-click the grip for 100%. It sizes only its own window, also with several boxes selected, and a right-click there does what a right-click on the box does. With **Every window together** it sets **Size of every window**, as Ctrl and scroll does, saves no spot, and the size stays when the window closes. |
| Right-click | Puts it back where the game has it. |
| Shift and right-click | Hides a HUD frame of the game, as a tick on the **Hidden frames** page does. |

One **Undo** takes back a size from the grip together with the spot it saved. With **Every window together** the grip saves no spot, and **Undo** and **Discard** do not take back **Size of every window**.

A moved frame keeps its place from the nearest corner, edge or the middle of the screen, so a new UI scale or screen size moves it with that part of the screen, at once and with no reload. A window dropped where Flat UI cannot save a spot does the same until you log out.

A grey box moves with the frame it hangs from. A hidden frame the game has not placed yet has no box. A name too long for its box is cut short; point at the box to see it drawn over the others with its whole name.

### Frames that follow

A frame can hang on another frame. It keeps the side it sits on (above, below, left or right), the edges it lines up by and the gap between them. When the frame it hangs on grows, moves, shows or hides, it moves along, and so does anything hanging on it. A frame that is turned off leaves its place to the one hanging on it. To hang a frame, select its box and press **Hang on…** in the inspector; see The inspector below.

- Flat UI's own frames, the player, target and focus frames and the pet cast bar can follow. The cast bar and the swing timer follow once Edit Mode has let them go, after the reload that keeps their spots in the Edit Mode layout.
- Action bars and the other frames Edit Mode places, rather than Flat UI, never follow, so following never asks for a reload. Nor do the bar blocks, Flat UI's experience bar, the pet frame, the parts of unit frames, the game's windows and the frames the game places itself. Other frames can still hang on them.
- The player, target, focus and pet frames count as the frame Flat UI draws for them, so the player, target and focus frames follow, and frames hanging on any of them move along, only while Flat UI restyles them on the **Unit frames** page. While no pet is out, a frame hanging on the pet frame keeps to where Flat UI last drew the pet frame on that character; see [Frames and bars](Frames-and-bars).
- **Action bar block** counts as its rows, with the stance and experience bars above it while they show. A bar that shows only while something is on the cursor does not move what hangs on it. With **Group action bars into blocks** off, frames hanging on it stay where they are.
- Nothing follows in a fight or while Edit Mode is open. Frames catch up as either ends.
- Dragging a frame that hangs on another keeps it hanging there, with the gap you left. While the frame it hangs on is hidden, it sits in that frame's place, and moving it along that place, such as left or right for a frame hanging above or below, keeps it hanging there too. Moved anywhere else, or while either frame has no size or place yet, it stays where you put it and lets go, and chat says so, as "Flat UI: Consumables bar no longer hangs on Warlock: Soul Shard count, which is hidden, so it stays where you put it." An exported profile keeps what each frame hangs on.
- Frames that hang on each other in a ring stay where they are, and chat names them once, as "Flat UI: Cast bar and Player frame hang on each other, so they stay where they are."
- **Frames follow what they hang on**, on the **Movers** page, turns following off: every frame then stays at its own spot.
- **Starcaller** comes with its frames hung this way. See [Profiles](Profiles).

### Parts of unit frames

The parts that hang on the game's unit frames have boxes of their own, listed under **Unit frames** in the frame list:

| Box | What it moves |
| --- | --- |
| **Target cast bar**, **Focus cast bar** | The cast bar under the target or focus frame. |
| **Target buffs and debuffs**, **Focus buffs and debuffs** | The block of auras on the target or focus frame. The game lays out a unit's buffs and debuffs as one block, debuffs first on an enemy and buffs first on a friend, so they move together. |
| **Target of target**, **Focus target** | The small frame of the target's or the focus's target. |
| **Boss cast bars** | The cast bar of each boss frame; one spot serves all five. |
| **Party buffs and debuffs** | The auras on each party frame; one spot serves all four members. |

Drag, scroll, the arrow keys, right-click and **Undo** work on them as on any other box, but a part has no size of its own: it takes the size of its frame. A moved part keeps its place from the nearest corner, edge or middle of its unit frame, so it goes along when the frame is moved, scaled or sized, and stays where you put it through a new target, auras coming and going, reloads and fights. Wherever the game puts it back, Flat UI puts it where you left it. A block of auras is held by its left edge, so it grows to the right, and down when it hangs below or beside the frame, up when it sits above it. Right-click puts a part back where the game puts it.

- With the target's or the focus's auras moved and its cast bar not, the cast bar stays under the frame where the game puts it with no auras, rather than following the moved auras.
- A moved target or focus cast bar, target of target or focus target is no longer placed by Flat UI's own spots for them, such as **Beside the target frame** for the target of target (see [Frames and bars](Frames-and-bars)); a right-click on the box gives those back. With the target of target or focus target moved and the unit frames restyled, the cast bar of that frame keeps the spot it has with no target of target, as with the frame beside the target frame, rather than dropping each time the target of target shows.
- The game protects the target of target and the focus target in a fight, so a move they need then waits for the fight to end, as for any part the game protects, and `/flatui status` says so, as "Target of target: the move waits for the fight to end." If the game refuses a move, the part keeps the game's spot and `/flatui status` says so too.
- A part has a box once its frame has been placed: a boss cast bar once a boss frame has shown or Edit Mode is open, and party auras once the party frames have shown.
- With **Move the game's own frames** off, every part is back where the game puts it and has no box, as the game's other frames. A part left to another frame mover has no box either; see Next to another frame mover below.
- In test mode, the samples of the target, focus, target of target, party frames and cast bars show the moved parts where they would be, with the rows of a block of auras in the order the game stacks them.

**Pet cast bar**, also listed under **Unit frames**, moves your pet's cast bar. It hangs from your own cast bar, not from a unit frame, so it is not a part: its box works as the boxes of the game's other frames do. It keeps a spot on the screen, Ctrl and scroll size it, and it keeps its box and its spot with **Move the game's own frames** off, as **Error text** does. It can also hang on another frame, as it hangs on the pet frame in **Starcaller**; see Frames that follow above.

### Snapping and centring

- A box you drag snaps to the middle of the screen when its middle is within 8 units of it (**Snap while dragging**).
- It also snaps to other boxes: a guide shows when an edge or the middle of the box lines up with another box within 5 units. **Snap to other frames**, on the **Options and setup** tab of the **Flat UI** page, turns this on or off.
- The **Snap** switch on the toolbar turns both on or off at once.
- **Centre a handle with** sets how you centre one box across the screen, at its height: **A button on the handle** (the default), **Alt and click**, or **Both**.
- With **Centre everything** at **A button in the Movers panel**, tick the box on each handle you want centred, then press **Centre ticked**.
- **Middle line** draws a line down the middle of the screen: **Shown while dragging** (the default), **Always shown with the handles** or **Off**.

### Selecting several frames

- A click on a box selects it alone. Shift or Ctrl and click adds a box to the selection or takes it away, as on a name in the frame list.
- Press on empty space and drag to draw a rectangle. Every box it touches is selected as you let go, except the boxes of frames the game places. Shift and drag adds them to the selection, Ctrl and drag takes them away.
- Ctrl-A selects every box that can move: every shown box except those of frames the game places and those hidden with their eye in the frame list, including boxes behind the toolbar or the inspector. The arrow keys, the align buttons and **Reset these** then work on them all.
- A click on empty space, or Escape, lets go of them all.
- Drag any selected box and the others move with it, keeping their places to one another. With **Snap** on, the box under the mouse snaps and the others follow it.
- The arrow keys move what is selected 1 unit, Shift and an arrow key 10.

With two or more selected, the inspector reads, for example, "3 frames selected" and offers:

- **Align left**, **Align right**, **Align top** and **Align bottom**.
- **Centre horizontally** and **Centre vertically**, on the middle of the space they cover together.
- **Distribute across** and **Distribute down**. The outer two stay put and the gaps between them all become the same. These need three or more frames.
- **Reset these**, which puts each selected frame you moved back where the game has it.
- **Hide these**, beside it while the Hidden frames part is in, which hides every selected frame that has a row on the **Hidden frames** page, as a tick there does. It reads **Show these** when all of them are hidden already, and shows them again. It is dimmed when no selected frame has such a row, and chat names once any selected frame that has none, as "Flat UI: Chat has no row on the Hidden frames page, so it stays."

A frame that is hidden, not on screen now or placed by the game stays put in these group moves, and the inspector says how many stay put.

### The inspector

With one box selected, the inspector at the right shows its **X** and **Y**, a **Scale** slider with its own box, and buttons for **Centre** and **Reset**. With the Hidden frames part in, a HUD frame of the game also gets **Hide frame**, which reads **Show frame** once it is hidden. Type a number in **X**, **Y** or the scale box to place the frame exactly. A frame the game places, or one not on screen now, reads **Not available** for its position.

For a window, **Scale** and its track go from 60% to 150%. While **Size applies to** is **Every window together**, a window's **Scale** reads and sets **Size of every window**, as Ctrl and scroll and the grip on its box do, and the box's label shows that size. None of them saves a spot then, and **Undo** and **Discard** do not take that size back.

Under the scale, a line says what the frame hangs on, as "Hangs on: Player frame, above", or "Hangs on nothing". **Hang on…** starts picking: the line reads "Click a box to hang it on", and a click on another box hangs this frame on that one, just where it stands: on the side it is on, by the edges nearest in line and with the gap between them now. If frames already hang on that side of the other box, this one slots in between and they move along to make room. Escape, a right-click or the same button, which reads **Stop** while picking, stops without hanging it. **Let go** keeps the frame where it is and stops it following. **Undo** takes back either in one step. A frame that cannot hang on another, such as a window, a part of a unit frame or a frame Edit Mode places, has **Hang on…** dimmed, and its tooltip and chat say why, as "Flat UI: Action bar 4 is placed by Edit Mode, so other frames can hang on it but it cannot hang on them." A frame cannot hang on one that already hangs on it, also through others, and chat says so, as "Flat UI: Cast bar already hangs on Player frame, so they cannot hang on each other."

### The toolbar

- The grid: **Off**, **Dim** or **Bright**. It draws lines every 32 units behind the frames, with the middle of the screen marked. **Movers grid**, on the **Options and setup** tab, sets the same choice.
- **Snap** turns snapping on or off.
- **Samples** turns test mode on or off, so frames that are hidden until a fight, a target or a group show samples in their boxes while you place them. See [Test mode](Test-mode).
- **Frame list** shows or hides the list of frames at the left.
- **Undo** puts back the last change, and Ctrl-Z does the same. **Redo** puts back what **Undo** took away, and Ctrl-Y or Ctrl-Shift-Z does the same. Their tooltips say how many steps each holds.
- **Done** ends the session and keeps your changes.

A group drag, a run of arrow presses less than a second apart, an align, a distribute, **Reset these**, **Reset all** or **Centre ticked** each count as one **Undo** step, however many frames they change. A new move clears what can be redone.

### The frame list

The frame list sorts every box into groups: **Hidden**, **Unit frames**, **Action bars**, **Flat UI**, **Windows** and **Other**. Type in its search box to narrow it. Click a name to select its frame, or Shift or Ctrl and click to add it or take it away. The eye at the right of a row hides that box while you work. On a row of the **Hidden** group, the eye shows the frame again.

### The Movers panel

The lower **Movers** panel holds four buttons:

- **Pick a frame**: point at any frame on the screen and press Alt to give it a box of its own. Shift picks the frame around it. While picking, the button reads **Stop picking**.
- **Reset all** puts every moved frame back where the game has it. Click it twice. **Undo** takes it back.
- **Centre ticked** centres each ticked handle across the screen, at its height.
- **Done** ends the session and keeps your changes.

You can drag the panel out of the way.

### Bars in a bar block

While the **Bar block** page is on, its blocks have one box each, **Action bar block** to **Action bar block 3**. Drag the tab on a bar of a block to give it another place in the block, or to put it in another block. See [Action bars](Action-bars).

### Boxes that ask

The boxes and lines that ask you something have boxes too, under **Flat UI** in the frame list, so you can put them where they do not cover what you need:

- **Yes or no box**: the question of **Clear the damage meter** at **Ask when you enter one**, of **Buy in bulk** and of the bank clean-up. Its box shows while a question is up, or while either of those two is on with its module's switch on too.
- **Ready-made look line**: "1 of your spells is ready for an empty bar button." and its other wordings, and the card "Your own look is ready.", which shows in the same spot.
- **Moved bars notice**: "Reload to keep moved bars in the Edit Mode layout." and its other wordings.
- **Copy recent chat**, **Taint log**, **Edit Mode layout as text**, **Mount key prompt** and **Bag section name box**.

Apart from the **Yes or no box**, each has a box once it has shown in the session. Each opens where its box puts it, and until you move it, where it always did. One with a secure button, such as **Reload**, moves only out of a fight; moved in one, it goes there as the fight ends.

### Commands

| Command | What it does |
| --- | --- |
| `/flatui move` | Shows or hides the boxes that move frames. |
| `/flatui move reset` | Puts every moved frame back where the game has it. |
| `/flatui move reset windows` | Puts every window back to its default place and size. |
| `/flatui grab` | Opens the boxes with **Pick a frame** running: point at a frame and press Alt to take it. In a fight it starts when the fight ends; a second one in the same fight takes it back. |

## Movers

The **Movers** page holds the switches and rules behind `/flatui move`. Its first row, **Move frames**, is on as Flat UI comes. With it off, `/flatui move` only says in chat that the movers are off.

### Frames of the game

- **Move the game's own frames** lets the boxes move the player frame, the minimap and the game's other frames, and the parts that hang on the unit frames. Edit Mode still works, and a frame moved here stays where you put it. While **Leave the game's action bars alone** is on (on the **Flat UI** page), the game's action bars stay where the game puts them, except the bars of a block of the **Bar block** page.
- **Moved bars in Edit Mode**: Flat UI never writes into a preset or into an Edit Mode layout of yours. With **Copy into a Flat UI layout**, the Reload button copies the layout in use into a character layout named Flat UI, keeps the moved bars there and switches to it in the click that reloads the game, so your own layout stays as it was. Flat UI never switches the layout in use while you play on: if the game still has your old layout in use after the reload, `/flatui status` says so, and you choose Flat UI in Edit Mode. Every Reload of Flat UI saves these changes first: the welcome card, the options window, Home and the reload notice as well as the line's own. Only the line's own Reload takes you back to the layout named Flat UI after you chose another one in Edit Mode, or away from a layout of your own. **Leave the layout as it is** writes nothing, and moved bars go back to the game's spot in a fight. **Give back the game's setup** on the **Flat UI** page names your own layout, to choose in Edit Mode (see [Look](Look)). For each character, Flat UI keeps what each bar had in its layout named Flat UI before Flat UI first changed it, so a bar Flat UI lets go, or a bar block turned off, gets back that character's own spot and settings, never another character's. A layout named Flat UI that Flat UI makes again, such as after you delete it in Edit Mode, starts afresh from the layout in use.
- **Edit Mode layout as text**: pick **Show as import text** to open a box with your layout as text. Copy it, open Edit Mode, choose Import in the layout list, paste it and name it Flat UI. Close Edit Mode first, and do it out of a fight. The **Edit Mode layout as text** box of `/flatui move` places it.
- **Show handles in Edit Mode** shows Flat UI's boxes while Edit Mode is open. It is off as Flat UI comes.
- **Keep moved frames in place** puts a frame back when the game moves it. A moved part of a unit frame goes back to its spot either way.
- **Frames follow what they hang on** lets a frame that hangs on another move along with it. It is on as Flat UI comes. Off, every frame stays at its own spot. See Frames that follow above.
- **Leave frames MoveAnything moves** is on as Flat UI comes. See Next to another frame mover below.

### Next to another frame mover

With the frame mover that **Leave frames MoveAnything moves** names loaded, Flat UI reads which frames it moves, sizes or hides for your character, from the profile that character uses there, and leaves each of them to it. Other frame movers still turn Flat UI's movers off.

Next to that mover:

- Flat UI does not move, size, hide, fade or hold such a frame in place, and gives it no box in `/flatui move`. A frame that addon lets go of is placed by Flat UI again within a few seconds.
- A window you size or move with that addon is left to it from the first time, as soon as that addon saves it, and after a reload: Flat UI puts back neither its own size and spot nor the size the window had when it opened, its title bar and corner grip go from that window, and **Open windows under the unit frames** leaves it where it is. `/flatui status` names it at once.
- With **Every window together**, a window that addon sizes keeps that size when the game opens or fits it again, and the other windows still get **Size of every window**: one the game sizes again gets it back within half a second.
- While that addon keeps anything for one of its movers for the game's windows, Flat UI leaves to it every game window that can open at the left of the screen, whether that mover holds the window or not: those windows get no title bar, corner grip, size or place from Flat UI, and are listed as "Game windows".
- Flat UI's own windows, such as its bag window, keep a size that addon gives them. The game's bag and bank windows stay hidden while Flat UI's bags show in their place, so the place and size that addon gives them do not show; `/flatui status` says so and does not list them as left to it.
- The bar block lays out its other bars without a bar that addon holds, and turns no such bar on in the game's options. A button of a bar held there counts for its whole bar.
- A part of a unit frame, such as the target's cast bar, is left to it only when that addon moves the part itself: Flat UI then does not place the part and gives it no box. When that addon moves, sizes, hides or fades the unit frame the part hangs on, the part keeps its box, and Flat UI places it from that frame wherever that addon puts it.
- A ready-made look, **Starcaller** too, leaves out the spots of those frames, and turns on no action bar that addon places.
- The other frames are placed by Flat UI as before.

At login one chat line says how many frames are left to it and names them, and `/flatui status` has the same line, for example "Left to another addon: 2 frames: Buffs, Error text." An entry Flat UI cannot read is skipped, and the status line says how many were. Nothing that addon saved is ever changed by Flat UI, so turning Flat UI off leaves your setup there as it was.

Turn **Leave frames MoveAnything moves** off to have Flat UI place those frames too; the two addons may then move a frame back and forth. If you turn it on after **Every window together** sized windows while it was off, chat says once to type /reload, so that a window the game fits to the screen keeps the size that addon gives it.

### Sizes in Edit Mode

The **Sizes in Edit Mode** section puts the sizes of two frames into the Edit Mode layout and keeps them there:

- **Own quest tracker height** (off) with **Quest tracker height** (800 px; 400 to 1000 px). The game uses that height only while the tracker is away from its own spot. Quests that do not fit are left out until there is room.
- **Own damage meter size** (off) with **Damage meter width** (400 px; 200 to 600 px) and **Damage meter height** (140 px; 120 to 400 px).

They apply after a reload, and only while **Move frames** is on: a line at the top of the screen says "Reload to keep bar changes in the Edit Mode layout.", and its **Reload** saves them and reloads. Turning one off gives the layout back what it had there before, at the next reload, and so does turning **Move frames** off or switching to a profile where it is off. If Edit Mode does not keep a size, `/flatui status` says so, as "Quest tracker height: Edit Mode did not take it.", and where the game has no such frame it says, for example, "Damage meter size: not available in this build." **Starcaller** makes the tracker 460 px tall and the meter 284 by 169 px.

### Centre

The **Centre** section holds **Snap while dragging**, **Centre a handle with**, **Middle line** and **Centre everything**. See Snapping and centring above.

### Windows

The **Windows** section is about the game's windows: Character, Spellbook, Quest, the merchant, the bank, Professions and the rest.

- **Open windows under the unit frames** is on as Flat UI comes. Where the game would put a window's title over the player or target frame at the top of the screen, the window opens just under them, with any window beside it at the same height. A window you moved, or one another frame mover places, stays where it is, and a unit frame you moved lower down leaves the windows where the game puts them. In a fight, a window the game protects stays where the game opens it.
- **Window dragging** lets you drag a window to move it. Right-click its title bar to put it back.
- **Drag from**: **Anywhere on the window** (the default) or **Title bar**. Buttons, slots, lists and models keep their clicks.
- **Key held while dragging**: with a key held, a drag also starts on models. The choices are **None**, **Shift**, **Alt** and **Ctrl**.
- **Corner grip**: drag a window's corner to size it, or right-click the corner for 100%. It is **Shown on mouseover**, **Always shown** or **Off**.
- **Positions and sizes**: **Back to default when the window closes** (the default) or **Kept**.
- **Size applies to**: **Each window**, or **Every window together**, which uses **Size of every window** for all of them.
- **Reset windows** puts every window back to its default place and size, as `/flatui move reset windows` does.

In a fight, a window the game protects cannot be moved or sized, and chat says so once.

## Fading

The **Fading** page fades bars and frames while nothing needs them. **Fade frames when idle** is on as Flat UI comes, with only the **Micro menu** and **Bag bar** ticked. Faded buttons still work.

A faded frame comes back to full in a tenth of a second while the mouse is over it, then waits **Wait before fading** and fades down over **Fade time**. Every faded frame is at full in Edit Mode and while `/flatui move` is open. A frame ticked on the **Hidden frames** page is not faded; once it is back, it fades again.

### What fades

Tick each frame to fade:

- **Main action bar** and **Action bar 2** to **Action bar 8**. With Flat UI's action buttons they fade Flat UI's bars, also while **Leave the game's action bars alone** is on. With the game's buttons they wait for that row to be off.
- **Stance bar** and **Pet bar**, while **Leave the game's action bars alone** is off.
- **Micro menu**: its buttons fade together, the help ticket button too, and the mouse over any of them shows them all.
- **Bag bar**: the backpack, the bag slots, the reagent bag and the keyring fade together in the same way.
- **Bag windows**: your open bag and bank windows, Flat UI's or the game's. A window shows in full as it opens, under the mouse, while an item is on the cursor, a stack is being split or you type in its search box.
- **Player frame** and **Pet frame**.
- **Experience bar**: Flat UI's experience and reputation bar, while it is the one in use. A gain shows it in full while it rises.
- **Minimap buttons**: the minimap buttons of the game and of your addons, shown while the mouse is over the minimap.

Pointing at Flat UI's page arrows beside the main bar brings the main bar back as pointing at its buttons does. A bar in a block of the **Bar block** page that fades follows that page instead.

### When shown

These rows show a frame only at certain times, and fade it like the frames above at other times:

- **Target frame**, with its cast bar, combo points and target of target.
- **Focus frame**, with its cast bar and target of target.
- **Buffs**: your buffs and weapon enchants, not your debuffs.
- **Objective tracker**. **Only outside an instance** with **Faded opacity** at 0% takes the tracker away in dungeons and raids until the mouse is over it. In a fight, the tracker's **Opacity in combat** on the **Quests and loot** page comes first while it is under 100%.
- **Damage meter**. The game's own Visibility setting in Edit Mode still applies.

Each one is **Always** (the default), **Only in combat**, **Only in a group**, **Only in an instance**, **Only outside an instance** or **Only when not mounted**.

### Fade

- **Faded opacity** sets how far frames fade, down to 0%.
- **Micro menu faded opacity** and **Bag bar faded opacity** give those two an opacity of their own: **As Faded opacity**, **0%, gone until the mouse is over it**, **10%**, **25%** or **50%**. At 0% their buttons still take clicks where they are.
- **Action bars faded opacity** does the same for the action bars, the stance bar and the pet bar together. So the bars can fade to 10% or 0% while the player frame, pet frame and experience bar stay at **Faded opacity**.
- **Bars come back together** (off as Flat UI comes): pointing at any faded action bar, the stance bar, the pet bar or the page arrows brings all of them back to full. Once the mouse leaves, they wait and fade together, so you never hunt for a key on bar 2 at 0% while the mouse rests on bar 3.
- **Wait before fading** and **Fade time** set the timing.

### Stay visible

These rows bring faded frames back to full while something is going on:

- **In combat** and **With a target**.
- **While casting**: while you cast or channel, for a moment after each instant spell or item, and for **Wait before fading** after. So a buff, a meal, a hearthstone or an instant spell outside a fight brings the bars back.
- **While a proc is up** (on as Flat UI comes): an action bar that holds the spell of a proc alert of the **Trackers** page, such as Overpower, Revenge or Execute, is at full while the proc is up. See [Combat](Combat).
- **Until health and mana are full**: faded frames stay at full while your health, or your mana if you have mana, is under full. So the bars are there while you eat and drink after a fight. Not while you are dead.
- **While a key is held**: **None**, **Shift**, **Ctrl** or **Alt**. Holding the key brings every faded frame back to full at once, the frames a **When shown** rule keeps faded too and the bars of a block that fades on the **Bar block** page, so you can glance at a cooldown or your bags. They fade again after **Wait before fading** once you let go. It does nothing while you type in a box.

## Hidden frames

The **Hidden frames** page takes frames of the game off the screen. **Hide the ticked frames** is on, with nothing ticked, as Flat UI comes. Tick a frame and it is gone; untick it and it is back as it was. A hidden frame stays hidden when the game shows it again, also after a reload.

The page lists the game's HUD frames, in groups:

- **Action bars**: the main bar, bars 2 to 8, the stance, pet, possess and totem bars, the **Leave vehicle button**, the **Micro menu**, the **Bag bar**, and the game's experience and second status bars.
- **Unit frames**: the player, target, focus, pet, party, raid and boss frames.
- **Minimap**: the whole minimap, or its parts one by one: the zone name, the tracking button, the mail icon, the calendar button, the clock, the addon button and the zoom buttons.
- **Buffs and debuffs**: your buffs, your debuffs and the external defensives others cast on you.
- **Bars and timers**: the cast bar, the personal resource display, the swing timers, the timer bars, the encounter bar, durability and the archaeology bar.
- **Messages and alerts**: alerts, error text, zone text, raid warnings, loss of control, the talking head and the top widgets.
- **Trackers and meters**: the objective tracker, the damage meter, the group finder eye, extra abilities, vehicle seats and the rows of the game's cooldown manager.

The chat, the loot window, the tooltip, the windows and Flat UI's own frames are not on this page.

Each tick's tip says what goes with the frame and what still works. For example, the keys of a hidden action bar still work, B and the bag keys still open your bags without the bag bar, and C, P, L and Escape still open their windows without the micro menu. While **Leave the game's action bars alone** is on, the rows for the game's bars are not applied, except **Micro menu** and **Bag bar**, which hide either way.

In `/flatui move`, Shift and right-click a box to hide its frame, or press **Hide frame** in the inspector. The **Hidden** group at the top of the frame list shows a frame again with its eye. A change made in a fight waits for its end. **Fading** leaves a hidden frame alone: once it is back, it comes back at its own opacity and fades again from there.

`/flatui hide` opens the **Hidden frames** page. `/flatui hide tracker` hides the objective tracker, or shows it again if it is hidden, and says which in chat; it takes any row's name or part of it, as `minimap`, `buffs` or `objective tracker`, so a macro can hide a frame for a boss and bring it back after. In a fight the change waits for its end. `/flatui hide list` names the frames you have hidden.

## Tooltip position

The **Tooltip position** page places the game's tooltip. **Place the tooltip** is on as Flat UI comes.

- **Position**: **At the cursor** (the default) or **Fixed**. With **Fixed**, a **Tooltip** box shows in `/flatui move` so you can put the tooltip where you like.
- **Tooltip point** is the corner of the tooltip placed at the cursor or at the fixed spot. At the cursor, a tooltip that would pass the edge of the screen goes to the cursor's other side, mirrored, so it never covers what you point at.
- **X offset** and **Y offset** shift the tooltip from that point. Positive moves it right and up while it follows the cursor.
- **Applies to**: **Every tooltip** (the default), or **Unit frames, action bars and the world** only.

Every setting of this group, with its default: [Settings: Layout](Settings-Layout).
