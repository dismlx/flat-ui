The **Combat text** page, in the **Combat** group, places the game's combat numbers where you can read them: in front of enemy nameplates, in columns beside your character, and over friendly units. It also adds warnings in the middle of the screen, such as No target and Low health, and can tell your group what you avoid while you tank.

![Flat UI in a fight, with combat numbers in front of the enemy's nameplate](https://raw.githubusercontent.com/dismlx/flat-ui/main/media/flatui-in-play.jpg)

## Combat text

The page has six tabs: **General**, **Scroll areas**, **Hits and colours**, **Friendly units**, **You and warnings** and **Killing blow flourish**. Above the rows, each tab shows a picture of the numbers that follows every change you make. Point at a number in the picture to find its row. On **You and warnings** the picture shows the combat alerts instead.

### Where numbers show

Flat UI can put numbers in five places:

- Over enemies: your hits, in front of each enemy's nameplate. This is on as Flat UI comes.
- The Outgoing area: a column of your hits beside your character. It is off at first; **Where your hits show** turns it on.
- The Incoming area: the damage and healing on you, on the other side of your character.
- Over friendly units: the damage and healing on party and raid members, over their nameplates or their frames.
- The middle of the screen: the alerts, such as **No target**, **Low health**, **Pet missing**, **+Combat** and **-Combat**.

### Turning it on

**Place combat numbers**, at the top of the **General** tab, turns the whole page on. It is on as Flat UI comes. It changes a few of the game's own combat number settings to do its work, at the next reload or login and never while you play on, so Flat UI's own numbers change at once and the game's settings follow at the reload. After an update or a new install, the game's numbers show beside Flat UI's until the first reload. `/flatui combat` lists them, and `/flatui combat reset` sets them back to the game's defaults for the next reload and turns **Place combat numbers** off.

The game keeps these settings between sessions, and Flat UI does not put them back as you log out. Before you turn Flat UI off, type `/flatui giveback` and reload, so the game's own numbers come back. See [Look](Look).

**Numbers over enemies** picks how hits over enemies are drawn:

- **In front of nameplates** (the default): Flat UI draws the numbers in front of the nameplate, so the nameplate does not hide them.
- **As the game has them**: the game's own numbers, which show only your and your pet's hits, behind the nameplate.

### Look

The rows under **Look** set how every number is drawn.

- **Style**: **Classic** (the default) is the game's old floating text, rising straight up at a steady speed. **Flat UI** unlocks **Movement** and **Overlapping numbers** below.
- **Font**: **Arial Narrow** (the default), **Friz Quadrata (the game's damage font)**, **Skurri** or **Morpheus**. It is used for numbers in front of nameplates, the Outgoing area and your own text.
- **Outline** (**None** by default, or **Thin** or **Thick**) and **Shadow** (off).
- **How a number appears**: **With a pop, larger for critical hits** (the default) or **Plainly**. The scroll areas follow it too. **Classic** keeps its own look over enemies.
- **Partial effects**: what a Glancing, Crushing, Block, Resist or Absorb hit shows. **Word after the number** (the default), **Smaller number only** or **Off**.
- **Miss words**: Miss, Dodge, Parry, Immune and the other words show as a **Bare word** (the default), as "Dodge", or **In parentheses**, as "(Dodge)".
- **Size of miss words**: **Three quarters of the numbers** (the default) or **Same as the numbers**. This holds over enemies, over friendly units and in both scroll areas, so a Dodge does not look larger than the hits around it.

### Position and size

- **Height above the enemy** (60) sets how high the numbers start. With **As the game has them**, 40 is the game's own height. The numbers over friendly nameplates use it too.
- **Critical hits**: **Higher** (the default) starts a critical hit above the other numbers. **Same height** keeps it in line.
- **Size** (170%) sets the size of the numbers over enemies. 100% is the game's own size. Both scroll areas follow it by default.

### Spread and movement

- **Spread**: **Loose** (the default) spreads the numbers over an enemy to the sides, as far as **Spread width** (160%). **Tight** starts them all on one spot.
- **Movement**, with **Style** at **Flat UI**: **Burst** (the default) starts a critical hit large; the other numbers rise and fall. **Rise and fall** and **Straight up** are the other choices.
- **Overlapping numbers**, with **Style** at **Flat UI**: **Keep apart** (the default) starts a number in a free lane, or higher up. **Stay in turn** keeps them in order.
- **Rows** (4) is the most numbers stacked one above another.

### Scroll areas tab

The two scroll areas sit either side of your character. The Outgoing area holds your hits; the Incoming area holds the numbers on you.

**Where your hits show** decides where your hits go:

- **Over enemies** (the default): each hit shows over the enemy it hit, and nowhere else.
- **Scroll area**: only the hits on your target show, in the Outgoing area beside your character.
- **Both**: the numbers show over each enemy, and every hit on an enemy with a nameplate is also copied into the Outgoing area.

The Outgoing rows below are dimmed until you pick **Scroll area** or **Both**.

#### The Outgoing area

- **Outgoing style**: **Arc** (the default) curves out to the side, as far as **Arc width** (**Wide** or **Narrow**). **Straight** rises in a line, **Horizontal** slides sideways, and **Static** stays put and fades, stacking rows.
- **Size of the Outgoing area**: **Same as numbers over enemies** (the default), **Same as your text**, or **Smaller than numbers over enemies**. Big numbers over the enemy can go with a calmer column beside you.
- **Outgoing direction**: **Up** (the default) or **Down**. Horizontal and Static numbers stack their rows this way.

#### The Incoming area

These rows work while **Combat text for you**, on the **You and warnings** tab, is on.

- **Incoming style**: **Straight** (the default), **Arc**, **Horizontal** or **Static**.
- **Size of the Incoming area**: **Same as numbers over enemies** (the default) follows **Size**, so a hit on you reads as large as your own. **Same as your text** uses **Size of your text**. **Smaller than numbers over enemies** is the third choice.
- **Incoming direction**: **Down** (the default) or **Up**.

#### Both areas

- **Spell icons**: **All** (the default) shows the icon of your spell, swing or shot in the Outgoing area, and of your own heals on you in the Incoming area. **Spells only** leaves swings and shots bare, and **Off** shows none. Numbers over enemies and damage on you show no icon. The row is greyed while **Where your hits show** is **Over enemies** and **Combat text for you** is **Off**, as no area then draws an icon.
- **Speed**: how long a number stays. **Slow** (the default), **Normal** or **Fast**.

The lanes of both areas lie about a number's width apart, so a burst stays a tight column by its box instead of spreading across the screen.

#### Your interrupts

**Your interrupts** (off) pops "Interrupted" each time your interrupt stops an enemy's cast. It shows the icon of your Kick, Counterspell, Pummel or your pet's Spell Lock, in **Interrupt ready colour** from the **Colours** tab of the **Flat UI** page. You see each kick land without looking up.

- With **Where your hits show** at **Over enemies** (the default), it pops over the nameplate of the enemy you stopped, at the size of the miss words. This needs **Numbers over enemies** at **In front of nameplates**.
- With **Scroll area** or **Both**, it goes into the Outgoing area.

It shows when the game names you or your pet as the one who stopped the cast. When the game keeps that secret, it follows the target or focus cast bar turning Interrupted right after your interrupt, as **Sound when your interrupt lands** on the **Cast bars** page does. See [Frames and bars](Frames-and-bars). Test mode's target cast bar and `/flatui combat test` show it once.

**Also kicks that stop nothing** (on, under it) answers a kick that did nothing, where **Your interrupts** shows, with your interrupt's icon in **Interrupt on cooldown colour**:

- "Not interrupted" when your interrupt went off while your target or focus was casting and the cast went on: pressed half a second late, dodged or parried.
- "Too late" when another player's interrupt stopped the cast first.

It judges only once the game has named who stopped a cast this session, so it never guesses while the game keeps that secret. A cast that cannot be interrupted counts as neither. `/flatui status` counts both, as "Your interrupts: 4 shown." and "Kicks that stopped nothing: 2 Not interrupted, 1 Too late."

#### Classic

The rows under **Classic** shape the numbers while **Style** is **Classic**:

- **Colours**: **White and yellow** (the default) or **Red and purple**. **Colour by school of magic**, when on, takes their place.
- **Plus and minus signs over enemies** (off).
- **Rise distance** (175) and **Time on screen** (100%, the game's own 1.9 seconds).
- **Stacking**: as numbers come fast, **Older numbers move up** (the default) pushes the earlier ones higher, and **New numbers start lower** starts each new one under the last.
- **Critical hits stay in place** (on): a critical hit pops in larger where it starts and fades there, while the other numbers rise.

### Hits and colours tab

The rows under **In front of nameplates** pick which hits show over enemies, and their colours.

#### Whose hits

The game does not say who made a hit, so Flat UI works it out.

- **Yours** (the default) shows every hit on an enemy that only you and your pet are fighting, alone or in a party. Otherwise it shows one hit for each of your casts, swings, shots, auras and pet swings.
- **Everyone's** shows the hits of everyone on the enemy.

#### In a group

**Numbers over enemies in a group** picks what you see over enemies while you are in a group:

- **The game's own numbers** (the default) show every hit of yours and your pet's, behind the nameplate. They take **Size of experience and other gains**, as the game has one size for both.
- **Flat UI numbers** keep the numbers in front of the nameplate, but can miss a proc that casts nothing.

#### Which enemies and what colour

- **Enemies**: **Every enemy with a nameplate** (the default) or **Target only**.
- **Extra attacks**: with **Extra attack** (the default), an extra swing, such as Windfury or Hand of Justice, shows in white with "(Extra attack)" after it. In a group or with a pet out, it shows only when the game reports it as a swing of yours. **Off** turns this marking off.
- **Colour by school of magic** (off). Off, the hits of your spells are yellow and your swings and shots white. On, each hit takes its school's colour, so a Frostbolt shows light blue, a Fireball orange and a Shadow Bolt purple. Spells that hit you take their colour in the Incoming area too, while physical hits on you keep **Damage on you colour**.
- **Physical ability hits**: Maul, Heroic Strike and other special attacks show in **Yellow** (the default), as spells, or in **White**, as swings.

#### Spell names

**Spell names** writes the name of the spell after its number:

- **Next melee abilities** (the default) names Maul, Heroic Strike, Cleave and Raptor Strike.
- **After every spell** names every spell or special attack of yours, as "1,234 Fireball", over enemies and in the Outgoing area. Swings and shots stay bare.
- **Off** names none.

In the Outgoing area a named number takes a lane as wide as its name, so an Arcane Explosion or Multi-Shot on four enemies reads as clean columns instead of names printed over each other.

**Extra attacks**, **Physical ability hits**, **Spell names** and **Spell icons** need **Whose hits** at **Yours**.

### Friendly units tab

**Where friendly numbers show** puts numbers over party and raid members: **Both** (the default), **Friendly nameplates**, **Party and raid frames** or **Off**. With **Both**, the party and raid frames show numbers where friendly nameplates are not available.

- **Friendly units**: **Every friendly unit** (the default) or **Target only**.
- **Damage friendly units take** (on) and **Your pet** (on).
- **Healing over friendly units**: **Healing you do** (the default) is the game's own number, on your target only and behind the nameplate. **Healing they take from anyone** shows every heal on them. **Off** shows none.
- **Misses and dodges over friendly units** (off).
- **Plus and minus signs** (on): heals show + and damage shows -.
- **Friendly damage colour** (red) and **Friendly healing colour** (green). **Colour by school of magic**, when on, takes the place of the damage colour.
- **Size over friendly units** (100%, the game's own size).
- **Height above frames** (10) lifts the numbers over party and raid frames.

Friendly nameplates need the game's **Friendly Player Nameplates** option. `/flatui status` says when it is off.

### You and warnings tab

#### Your character

**Combat text for you** sets the numbers on you in the Incoming area:

- **Also misses, dodges and gains** (the default) shows damage and healing you take, and also misses, dodges and gains.
- **Damage and healing you take** shows only those.
- **Off** shows none.

While your text shows, the game's **Scrolling Combat Text for Self** is off, and its other messages do not show. That is why **Low health and mana warning**, below, brings back its Low Health and Low Mana.

- **Size of your text** (90%) sizes your own text. The Incoming area takes it while **Size of the Incoming area** is **Same as your text**.
- **Healing on you** (on). Turn it off and the Incoming area shows only what hurts you, so in a raid with five healers the heals do not hide the hits.
- **Damage on you colour** (red) and **Healing on you colour** (green). **Colour by school of magic** still takes the place of the damage colour for a spell.
- **Size of experience and other gains** sizes the text the game draws near you, such as experience: **Same as your text** (the default), **Smaller than your text**, **The game's own size** or **Same as numbers over enemies**.

#### No target

**No target warning** (on) shows **No target** in the middle of the screen, after a second, while you fight with no target or with a dead or friendly one.

- **Name the key to target an enemy** (on) adds the key bound to Target Nearest Enemy, as "No target  (Tab)". Nothing is added with no key bound, or while you heal.
- **Warn with a friendly target** (on). Turn it off for healing in a group, so a friendly target keeps the warning away. While you heal (by your group role, else most talent points in a healing tree, else as a priest), a living friendly target never brings the warning.
- **No target sound** (**None** by default) plays at most once every 3 seconds.
- **No target colour** and **Size of No target** (100%, the size of the game's own combat messages).

**No target** gently breathes while it shows, and fades out over a quarter of a second as you take a target.

#### Low health and Low mana

**Low health and mana warning** (on) brings back the game's own Low Health and Low Mana lines.

- **Low health** shows under No target while your health is under **Low health below** (20%; 5% to 50%), in **Low health colour** (orange).
- **Low mana** shows under it while your mana is under **Low mana below** (20%), in **Low mana colour** (blue).
- **Share on Low health and Low mana** (on) adds how low, as "Low health  14%", and follows every change. Turn it off for the words alone.
- **Glow at the screen's edges** (off) lays a soft glow in **Low health colour** along all four edges of the screen while your health is low, so you notice it while you watch the boss.
- **Only in a fight** (on) keeps them to fights. Turn it off to see them out of a fight too, as while you eat or drink.

A healer can set **Low mana below** to 35% and a tank **Low health below** to 30%. The lines take the size of **Size of No target** and breathe in step with it.

#### Pet missing and Pet low health

These two show only for a hunter or warlock; for any other class their rows are not used. They sit under the lowest of the lines above.

**Pet missing warning** (on) shows **Pet missing** with the icon of your summon while you have no pet out, and gently breathes until one is. A warlock sees the highest demon they know, as Summon Felhunter; a hunter sees Call Pet, and **Pet dead** with Revive Pet once their pet has died. It waits until you know a spell that brings a pet.

- It stays away while you are mounted, on a flight path, dead or a ghost, resting in a city or inn, or in a vehicle, and for a few seconds after you log in, change zone or get off your mount, while the game brings your pet back by itself. It also waits a moment after your pet goes, so a mount or flight path that takes it away is not taken for a missing pet. While a warlock's demon is sacrificed, it stays away too.
- **Pet missing colour** (yellow) and **Size of Pet missing** (100%), which Pet low health takes too.
- **Pet missing sound** (**None** by default) plays once as the warning starts.

**Pet low health warning** (on) shows **Pet** and your pet's health, as "Pet 23%", in **Pet low health colour** (red) while your pet's health is under **Pet low below** (35%; 5% to 75%). It is read at most once a second, breathes faster the lower it goes, and goes as your pet heals over the line. If your pet dies, Pet missing takes over.

- **Pet low health sound** (**None** by default) plays at most once each time your pet's health falls under the line.
- In a fight where the game keeps your pet's health from addons, the game itself still shows the line only while your pet is under the line, with its share, as "Pet 23%". It then breathes at a steady pace and plays no sound, as Flat UI cannot tell how low it is.

#### +Combat and -Combat

**Entering and leaving combat** (on) shows **+Combat** as a fight starts and **-Combat** as it ends, in the middle of the screen for a moment. They pop in a little larger and settle.

- **Entering combat colour** (red), **Leaving combat colour** (green) and **Size of +Combat and -Combat** (100%).
- **Fight length on -Combat** (on) says how long the fight lasted, as "-Combat  1:24".
- **Entering combat sound** and **Leaving combat sound** (**None** by default) play as each shows.

The sounds of this tab are **Spell alert**, **Chimes**, **Bell**, **Warhorn**, **Raid warning**, **Alarm** and **Whisper warning**. Picking one in the options window plays it once, so you can choose by ear.

### Announce to your group

**Announce blocks, dodges and parries** (off), under **Announce to your group** at the end of the **You and warnings** tab, tells your group what you avoid while you tank. It needs **Place combat numbers** on, as the combat alerts do.

#### When it sends

Lines go out while you count as a tank in a party or raid. You count as a tank by your group role, a tank stance or form, **Your role** on the **Threat** tab of **Nameplates**, or most talent points in a tank tree.

Each attack on you that you block, dodge or parry, or that misses you, sends a short line:

- "Dodged", "Parried" or "Missed me".
- "Blocked 245" when the game gives the blocked amount.
- "Blocked 120 of a hit" when a hit gets through your shield, 120 being your block value. Until Flat UI has read it, the line says "Blocked part of a hit".
- A spell or attack of a school other than physical is named by its school: "Resisted a Frost spell", "Immune to a Shadow attack", "Absorbed a Fire attack", "Missed me with a Frost attack", "Dodged a Fire attack" or "Blocked 120 of a Fire attack". A melee swing can have a school too, so only a resist, which takes a whole spell, says "spell". The game names no spell or attacker for the hits you avoid, so the line cannot say which spell it was.

Nothing is sent while you are alone, in a battleground or arena, outside a dungeon or raid while **Only in dungeons and raids** is on, while you do not count as a tank, or while the game closes addon chat, as it can in a boss fight.

#### Where and how often

- **Send to**: **Your group's chat** (the default) uses instance chat in an instance group, else raid chat in a raid and party chat in a party. **Party chat only** reaches, in a raid, the members of your raid group. **Raid chat only** sends nothing outside a raid. **Only me** writes the lines in your own chat window and sends nothing to anyone.
- **Only in dungeons and raids** (on): sends the lines only inside a dungeon or raid, so a party out in the world, questing with a friend, gets none. It holds for every line of this part sent to a chat, the interrupt, lockout and grounding lines too, though the lockout and grounding lines also go to an arena team. `/flatui announce` then says "nothing sent now, as you are not in a dungeon or raid". Lockout and grounding lines set to **Only me** are never held back.
- **How often**: **Each one** (the default) sends a line as it happens, at most one a second, counting the rest into the next line, as "Dodged x3" or "Dodged, Parried x2". **A summary every few seconds** sends "Last 5 s: 3 dodges, 2 parries, 4 blocks" after **Seconds of a summary** (5; 3 to 15). **One line when the fight ends** sends "Fight: 12 dodges, 8 parries, 15 blocks, 3 misses" as you leave combat, and waits up to 30 seconds for addon chat to open. A school goes in brackets where hits are counted together, as "Resisted x2 (Frost)" or "3 resists (Frost x2, Fire)". A school only some of the hits had gives its count, as "Dodged x3 (Fire x1)", and past two schools the rest are counted, as "5 resists (Frost x2, Fire x2, 1 more)". A line longer than a chat line goes without the brackets.

Never more than one line a second goes out, whichever you pick.

#### What it sends

**Announce blocks**, **Announce dodges**, **Announce parries** and **Announce misses** are on at first. **Announce resists**, **Announce immunities** and **Announce absorbs** are off. A resist or absorb counts only when it takes the whole spell or hit.

**Announce your defensives** (off) sends "Shield Wall up (12 s)" or "Last Stand up (20 s)" as you use a defensive with a cooldown of a minute or more, such as Shield Wall, Last Stand, Barkskin, Divine Protection or Evasion. It goes to **Send to**'s chat while you count as a tank, at most one line a second, so your healers know a big cooldown is running.

#### Announce your interrupts

**Announce your interrupts** (**Off** by default, at the end of the part) sends "Interrupted Shadow Bolt" as your interrupt, or your pet's, stops an enemy's cast. It needs neither **Announce blocks, dodges and parries** nor a tank role.

- Its choices are **Your group's chat**, **Party chat only**, **Raid chat only** and **Only me**, as **Send to** has them.
- The game hides most enemy casts from interface mods, and who stopped them with them. A group's chat gets a line only when the game names both the spell and you or your pet, which it does for few enemy casts, so it never claims another player's kick.
- **Only me** writes the line in your own chat window and names the spell even when the game hides it. While the game hides who stopped a cast, an enemy cast on your target or focus, or on your pet's target after its interrupt, that stops within 0.4 seconds of your interrupt is taken as yours, so another player's kick, or a channel that ends, at that moment can show there too.
- Where your own chat window cannot show a hidden name, **Only me** writes "Interrupted Fizzle's cast", or "Interrupted a cast" when the caster's name is hidden too.
- At most one line a second goes out. Nothing is sent alone, in a battleground or arena, outside a dungeon or raid while **Only in dungeons and raids** is on, or while the game closes addon chat.

#### Announce when you are interrupted

**Announce when you are interrupted** (**Only me** by default, with the same choices) sends "Lightning Bolt kicked by Fizzle (Kick): Nature locked 5 s" as an enemy's interrupt stops your cast or channel and locks you out of a school. Your spell, the name, the interrupt, the school and the seconds are in the line as far as the game gives them, so it can be as short as "Lightning Bolt kicked: Nature locked 4 s". When another unit stops your cast and the game shows no lockout, as after a stun or a kick whose lockout the game keeps hidden, it sends "Lightning Bolt interrupted by Fizzle", or "Lightning Bolt interrupted" when the game says who it was but hides or lacks the name, as it can for a creature; **Only me** then shows the name in your own chat window where the game lets it, and "Lightning Bolt interrupted" where it does not.

- It works in any role, at most one line a second.
- It sends nothing for a cast you stop yourself by moving or pressing Escape, or while the game keeps the interrupter secret and shows no lockout.
- **Only me** writes the line in your own chat window wherever you are: alone, in the world, in a battleground or an arena. It sends nothing to anyone.
- **Your group's chat**, **Party chat only** and **Raid chat only** reach your group as in **Send to**, and your team in an arena. They send nothing alone, in a battleground, outside a dungeon, raid or arena while **Only in dungeons and raids** is on, or while the game closes addon chat.

#### Announce grounded spells

**Announce grounded spells** (**Only me** by default, with the same choices) is for a shaman, and greyed for other classes. It sends "Grounded Polymorph from Fizzle" as your Grounding Totem takes an enemy's spell.

- The totem takes one harmful spell cast at you or a party member near it every 10 seconds, and stays up unless that spell does damage. Its effect, the Grounding Totem Effect buff (8178), sits on you and the party near the totem and goes as a spell is taken, then comes back with the next 10 seconds.
- A line is sent as that effect leaves you or a party member early, or the totem goes early, while a harmful enemy spell that is not an area spell finished casting at that moment. When several enemy casts finished then, the one aimed at the player who lost the effect is taken. It works while you move.
- An enemy's cast is seen only while that enemy is your target or focus or shows a nameplate, so turn on enemy nameplates. An enemy mage you have not targeted, with enemy nameplates hidden, is never heard, and nothing is sent for the spell it casts.
- The game hides most enemy spells, in a fight or not, and never lets a hidden name go to a chat. With **Only me** your own chat window still shows it: "Grounded Polymorph from Fizzle", or "Grounded Polymorph or Frostbolt from Fizzle" when two spells could have been taken. Where the game will not show a hidden name there, or more than two spells could have been taken, **Only me** shows the line a group's chat gets.
- A group's chat gets what is known: the caster, an enemy player's class and how long the cast took, as "Grounded Fizzle's 1.5 s cast (Mage)", "Grounded Fizzle's channel", or "Grounded Fizzle's spell (Mage)" when its start was not seen; "Grounded a 2.5 s cast" or "Grounded a spell" when the caster's name is hidden too. A spell the game names is named in every chat. When two spells could have been taken, a group's chat gets both names when the game names them, as "Grounded Polymorph or Frostbolt from Fizzle", "Grounded Polymorph or another spell from Fizzle" when it names one, and "Grounded one of 2 enemy spells from Fizzle" when it names neither; more give "Grounded one of 3 enemy spells".
- An enemy's cast start is heard while the totem is down too, so a totem you drop as you see the cast still knows how long it took. A cast that is interrupted, fails or stops, a new target or focus and a nameplate that goes each clear the start.
- The spell named is the enemy spell heard ending at that moment; the game does not say which spell the totem took. Two enemies whose casts end at the same moment stay two, even when the game hides who they are, so neither lends its spell to the other. One enemy heard as your target and on its nameplate counts once; heard as your focus and on its nameplate, it can count as two where the game will not compare the two. A hidden ability of an enemy warrior or rogue is never taken for the spell, as the totem takes none of theirs.
- Nothing is sent when no enemy cast was seen at that moment, or when the totem went for another reason, such as a new air totem, its time running out or your death. Walking out of the totem's reach also takes its effect away, from you or a party member, so a line comes then only if an enemy spell finished at that moment. A party member who dies or goes offline sends nothing.
- At most one line a second, with the same chats and places as **Announce when you are interrupted**.
- `/flatui announce trace` writes a short line in your own chat window for each step, until you type it again: "Grounding trace: totem up", "8178 seen on you", "enemy cast heard: hidden spell from Fizzle, a 1.5 s cast, at you", "8178 gone early from you", then the line matched, how long after the cast the effect went and where the line went, or why it was not sent, the game refusing the line too. 8178 is the number of the totem's effect. Use it to see why a spell was or was not announced.

Type `/flatui announce` to see where the lines go now, or why nothing is sent, whether you count as a tank, the last line sent, how many lines with a name the game hides were shown in your own chat window, or that the game would not show one there this session, where **Announce your interrupts**, **Announce when you are interrupted** and **Announce grounded spells** send, and whether the grounding trace is on. `/flatui announce test` writes sample lines in your own chat window only; they are never sent. `/flatui status` counts the lines of each.

### Killing blow flourish tab

**Killing blow flourish** (off) plays a short flourish in your class's style over the enemy's portrait when you, your pet or your damage over time kill an enemy you were fighting. **Class flourish** picks another class's.

- **Warrior**: a heavy blade arc chops down through the portrait, a shock rolls out wide and low along the ground, and grit flies off.
- **Paladin**: a pillar of light falls onto the portrait, a cross of light flares where it lands, and a ring settles round the portrait and lingers.
- **Hunter**: a mark closes in on the portrait, an arrow flies in from your side and thuds home, and the mark snaps tight.
- **Rogue**: two blades cross in an X over the portrait, a glint flashes where they meet, and the mark goes in a puff of smoke.
- **Priest**: a halo lights above the portrait, a soft light washes over it, and motes of light rise and fade.
- **Shaman**: a forked bolt strikes the portrait, the hit crackles, and a shock ring rolls out along the ground.
- **Mage**: ice shards snap into a frost crystal over the portrait, hold for a moment, then shatter outward in a ring of frost and a cold mist.
- **Warlock**: the soul harvest. The enemy's portrait darkens under a faint skull, and a crimson line on its health bar is pulled into it; a violet bloom swells, a crimson ring spreads and a crackle flickers once, at a different angle each time; then the enemy's soul gathers, writhes and drifts along your frames to your portrait, where it fades with a soft glow and two sparks.
- **Druid**: three claws rake down across the portrait, then leaves whirl out from the wound and drift down.

Each lasts under a second and a half and plays at the same place and size, with the same sound. By the target frame it stays under your cast bar and in the lowest quarter of the screen, so the middle of the screen, where your character stands, stays clear. Where there is not room for it at full size by the target frame, it plays smaller at its own spot, which `/flatui move` places, and the warlock's soul still flies to your portrait wherever that is. It keeps clear of the chat window.

**When it plays**

- It plays for your own killing blows and your pet's, damage over time included, as the game reports them. While you are alone, it also plays when your target dies after you fought it and the game said nothing, as long as no one else had tagged it.
- In a party or raid, a kill by another member never plays it.
- One plays at a time, with a short rest after it, and nothing waits in a queue: a pack that dies together shows one. A kill of your target wins over a kill elsewhere at the same moment.
- Critters, totems, pets and friendly units never play it, nor does a corpse you target. Each kill plays once.
- It does not play from real kills while test mode is on.

**Rows**

- **Shard trail on Drain Soul kills** (on, warlocks only, with the warlock's flourish): when a kill during Drain Soul, within half a second after it, or within 5 seconds of your Shadowburn gives you a Soul Shard, the soul turns crimson as it flies and lands on your shard count, which glows with a small +1. The flourish never waits for your bags: a shard counted a little late shows as a short brand on the count, and one counted too late, or none at all (a grey mob or full bags), shows nothing extra. It needs a Flat UI shard count on screen, such as the **Soul Shard** tracker.
- **Enemy players** (off): also plays it for enemy players you kill.
- **Small flourish for kills off your target** (on): a smaller flourish at its own spot, between your player and target frames at first, when something you are not targeting dies to you, such as a mob carrying your damage over time. Move it with the **Killing blow flourish** box in `/flatui move`. Only enemies Flat UI saw as your target or with a nameplate count.
- **Skip grey mobs** (off): no flourish for enemies too low to give experience. Grey mobs never get the shard trail, as they give no shard.
- **Class flourish** (**Your class**): whose flourish plays. **Your class** plays your own class's; a class from the list plays that class's in its place, such as **Warlock** for the soul harvest. It plays once as you pick it, out of combat, while the options window fades for 2 seconds so you can see it; a click on the window brings it back. With test mode on, the window stays and test mode plays the new one at once.
- **Size** (100%, from 60% to 140%): scales the flourish. By the target frame it still never climbs above your cast bar.
- **Sound** (**None**): plays as the flourish strikes, at most once every 2 seconds, and once as you pick it.

Each plays in its own class's colours: in **Modern** that class's palette, whatever **Palette** is picked, and in **Flat** the game's class colour, plainer, with no darkening behind the portrait. The priest's class colour is white, so in **Flat** the priest's takes the ivory of the **Priest** palette. The warlock's keeps its violet and crimson in **Modern**, from the palette in use, and plays with no skull or crackle in **Flat**. Each class has its own extra piece for an elite, rare or boss, such as a second shock ring for the warrior's or a second crimson ring for the warlock's.

It follows **Motion** on the **Flat UI** page: **Calm** moves each part half as far in the same time, with no flicker, and the soul's arc is half as high; **Off** shows a still picture of the strike for a moment, with nothing moving or flying.

## Moving and trying the numbers

`/flatui move` shows three boxes for combat text, and a fourth, **Killing blow flourish**, while that tab is on. Drag them to move each part. See [Layout](Layout).

- **Combat text: your hits** is the Outgoing area.
- **Combat text: you** is the Incoming area.
- **Combat text: alerts** reaches from +Combat down to Low mana, so you can see where the low lines fall. Pet missing and Pet low health sit just under it while Low health and mana warning is on.
- **Killing blow flourish** is the spot of the small flourish for kills off your target, and of any flourish that has no room by the target frame. Until you move it, it sits midway between your player and target frames.

To see your settings without a fight:

- `/flatui combat test` shows sample numbers for you, over your target and over friendly units, then plays one quiet round of the alerts. Target an enemy with a nameplate to see the numbers over it. With **Your interrupts** on, it also shows "Interrupted" once.
- [Test mode](Test-mode) sends sample numbers and alerts while it runs, and plays the killing blow flourish of your class, or the one picked, every 3 seconds while it is on. A change of **Class flourish** while it runs plays the new one at once.
- `/flatui flourish`, or **Show me** beside its rows in **#new**, plays the killing blow flourish once, on your target frame while it shows, and with the shard trail every other time for a warlock with the warlock's flourish. `/flatui flourish mage`, or any other class, plays that class's once and leaves **Class flourish** as it is.
- The picture above the rows of each tab follows every change.

## When something looks wrong

`/flatui status` explains most surprises. For example:

- "Numbers in front of nameplates: waiting for the first hit." The game's numbers show until the reload after Flat UI sees your first hit.
- "Combat text: the game's own number settings change at the next reload." Flat UI has set the game's numbers for the next reload or login.
- In a group, the game's own numbers show over enemies by default, from a reload made in the group. Set **Numbers over enemies in a group** to **Flat UI numbers** to keep Flat UI's.
- "Whose hits: none of your casts or swings reached Flat UI here, so Flat UI shows everyone's hits until the next reload, then the game's own numbers." Flat UI hears none of your casts, so it hands your numbers back to the game at the next reload.
- If your numbers show twice, **Scrolling Combat Text for Self** is ticked in the game's options. The next reload unticks it.
- No numbers over friendly nameplates: turn on the game's **Friendly Player Nameplates**.

`/flatui combat trace` prints each hit report of yours in chat, until you type it again. It helps when a hit seems to be missing.

## Commands for this page

| Command | What it does |
| --- | --- |
| `/flatui combat` | Lists the game's combat number settings: now, default and wanted |
| `/flatui combat test` | Shows sample numbers for you, over your target and over friendly units, and one round of the combat alerts |
| `/flatui combat reset` | Sets the game's combat number settings back to their defaults at the next reload, and turns **Place combat numbers** off |
| `/flatui combat trace` | Prints each hit report and signal of yours in chat, until you type it again |
| `/flatui announce` | Says where the announce lines of **Combat text** go now, or why they send nothing |
| `/flatui announce test` | Writes sample lines in your own chat window only, never sent to the group, with a defensive, an interrupt, a lockout and a grounding line while those rows are on |
| `/flatui announce trace` | Writes a short line in your own chat window for each step of a Grounding Totem announce, its effect on you and your party too, and why a line was or was not sent, until you type it again |
| `/flatui flourish [class]` | Plays the killing blow flourish once as a sample, out of combat; name a class, such as `mage`, to see its flourish |
| `/flatui status` | Counts the numbers shown, your interrupts, the lines announced and the killing blow flourishes played, names the flourish that plays, and says what stops a part |

See [Commands](Commands) for every command, and [Combat](Combat) for the rest of the **Combat** group.

Every setting of this group, with its default: [Settings: Combat](Settings-Combat).
