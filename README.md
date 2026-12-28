# VoxelSkirmish

A turn-based tactics prototype in the vein of XCOM and Star Wars: Zero Company, built in Godot 4.7
on a voxel grid.

Your squad fights over a map a tile at a time, against another player's or the computer's: spend
action points to move, take cover behind terrain, lean out around it to find a firing angle, and roll
against a percentage chance to hit.

It is a fork of [VCOM](https://github.com/TylerMoser/VCOM), taken as the groundwork for a different
style of game, and cut back to its combat to begin with: VCOM's world map, and everything that hung
off it (travel, settlements, quests), is gone. Between battles everything is done in menus: make a
roster, hire, equip and level it up, and take it into a match, against another player over a network or
against the enemy AI.

## Playing over the internet

One player hosts and the other joins at their address. **Only the host has anything to set up**, and all
but the last step only once: their router has to pass **UDP port 27333** on to their computer. On the same
home network none of this is needed: the joiner types the address the host's page shows.

**The host:**

1. **Find your computer's address on your network.** Choose **Host Match** and it is on the page, such as
   `192.168.1.20`. If the page shows several, it is the one `ipconfig` in a Command Prompt gives as the
   IPv4 address of your Wi-Fi or Ethernet adapter.
2. **Keep it from changing.** In your router's settings (often at `http://192.168.1.1` or
   `http://192.168.0.1`, or in its app), reserve that address for your computer. It is usually called
   *address reservation* or *static DHCP*.
3. **Forward the port.** Under *port forwarding* (some routers say *virtual server* or *NAT*), add a rule:

   | Setting | Value |
   | --- | --- |
   | Protocol | **UDP** (not TCP) |
   | External port | `27333` |
   | Internal port | `27333` |
   | Internal address | your computer's, from step 1 |

4. **Let it through Windows Firewall.** The first time you host, Windows may ask whether to allow the game
   (or Godot, when run from the project): allow it, on the kind of network you are on. If it never asked,
   run this in PowerShell as an administrator:

   ```powershell
   New-NetFirewallRule -DisplayName "VoxelSkirmish" -Direction Inbound -Protocol UDP -LocalPort 27333 -Action Allow
   ```

   If it asked and was refused, find the game (or Godot) under **Allow an app through Windows Firewall** and
   tick it: a refusal blocks it whatever other rules say.
5. **Send the other player your public address.** Your router's status page shows it, or search the web for
   "what is my IP". It may change from day to day, so check it each time.

**The other player** chooses **Join Match** and types that public address, which the game remembers. Both
need the same version of the game.

**If they cannot get through:**

- **The host has to be on the Host Match page already** as the other player joins.
- **The host's page shows a port**, as in `192.168.1.20:27334`: another program, or another copy of the
  game, has 27333. Close it and host again, or forward the port shown and have the other player type it
  after the address, as in `203.0.113.7:27334`.
- **Your router's own internet address is not the public one a website shows**, or is between `100.64.0.0`
  and `100.127.255.255`. Your provider shares one address between customers (*carrier-grade NAT*), or
  there is a second router in the way, and forwarding cannot work as it is. Have the other player host, ask
  the provider for a public address, or put both computers on a VPN made for this, such as Tailscale or
  ZeroTier, and join at the host's address on it.
- **Trying your own public address from inside your network proves nothing.** Many routers do not allow it.
  Test it with someone elsewhere, or a computer on a phone's hotspot.

Turn the forwarding rule off when you are done hosting for good. Joining by a short code, with nothing to set
up, waits for Epic's online services. [Playing another player](#playing-another-player) has how such a
battle goes, and how to run a server nobody plays on.

## Controls

The game plays with the keyboard and mouse or with a gamepad, whichever was touched last (see
[Gamepad](#gamepad)). Letter keys go by where they sit on the keyboard, not what is printed on them,
so `WASD` is `ZQSD` on an AZERTY keyboard. `Enter` and the number keys work on the number pad too.

`Esc` backs out one step at a time: a path being previewed, then the action that is up. Only once
there is nothing left to back out of does it open the pause menu, and pressed again it closes it.

### Menus

The main menu is what the game opens on, and the pause menu (its Campaign, Roster, Inventory,
Controls and System tabs) pauses a battle behind it, unless it is against another player: that one goes on, and the
System tab says so. They work the same way. What can only be changed between
battles, as the table says, is changed from the main menu's Roster Management.

| | |
|---|---|
| Change tab | Click it, or `←` / `→` while its row of tabs has the keyboard |
| Move between rows | `↓` / `↑`: from the tabs to any sub-tabs under them, to what is selected under those, and back |
| Move within a row or a grid | Arrow keys. Characters, items, slots and skills are selected as the keyboard reaches them. On the Skills page, `↑` / `↓` follow a skill tree and `←` / `→` cross to the trees beside it; the selected skill's circle is filled a shade lighter |
| See what a skill is | On the Roster's Skills page, hover over it, or move the keyboard on to it: a panel beside it gives its name, a line about it, what the level the character has gives (**Current**) and what the next would (**Next**). It follows whichever of the mouse and the keyboard was used last |
| Scroll the skill trees | On the Roster's Skills page, once the trees run past the bottom of the page: the mouse wheel over them, or drag the bar beside them. They also scroll to keep the skill the keyboard moves on to in sight. Their headings stay put |
| Press a button | Click it, or `Enter` / `Space` |
| Go back a page | In the main menu, `Esc` or **Back**. On the first page `Esc` asks whether to exit |
| Answer a question | `←` / `→` between its buttons, and `Enter` / `Space`, or click one. `Esc` cancels |
| Type a name or a host's address | Click its box, or move the keyboard to it. `Enter` accepts a name, or joins the match at an address; `Esc` leaves it |
| Start a match another player has joined, or turn them away | **Start Battle** and **Turn Them Away** on the host's page, or, on a server nobody plays on, the page of whoever joined first. **Back** calls the match off |
| Rename or dismiss a character, rename or delete a roster | The buttons along the bottom of the roster's Characters tab. Dismissing and deleting ask first, and cannot be undone |
| Choose who fights | Before a match, with more than four on the roster: double-click a character, or press `Enter` / `Space` on one, to tick or untick them |
| Hire, buy or sell | On a roster's Hire and Shop tabs, select who or what, then hold the button at the bottom for 2 seconds, with the mouse or `Enter` / `Space`. A double-click, or `Enter` / `Space`, on an item or a character moves the keyboard to that button |
| Learn a skill | On the Roster's Skills page, hold an available skill (its edge lit) for 2 seconds, with the mouse or `Enter` / `Space`: it fills round like a clock face, from the top. It costs a skill point, and cannot be done during a battle. One per press. A skill with rings round it can be taken again, once for each ring: hold it again and the next ring out fills round the same way, for another skill point |
| Equip | On the Roster's Equipment page, pick a slot, then double-click an item under it, press `Enter` / `Space` on one, or press **Equip**. **Unequip** puts back what the slot holds. Neither can be done during a battle |
| Look up the controls | The pause menu's Controls tab: **Keyboard & Mouse** and **Controller**, opening on whichever is in use. `↓` from the sub-tabs scrolls a page too tall for the window |
| Change how loud anything is | **Settings** on the main menu, or the pause menu's **Sound** tab, during a battle too: drag a slider, or select it and press `←` / `→`. Music, effects, the interface, ambience and voices each have one, under a master volume |
| Close the pause menu | `Esc`, or **Return to Game** on the System tab |
| Show or hide the tile grid | **Tile Grid** on the pause menu's System tab. The lines show in combat, and stay as set until the game closes |
| Give up a battle | **Forfeit Match** on the pause menu's System tab. It counts as a loss, and whatever happened to the roster stays |
| Leave the battle report | **Continue**, `Enter` / `Space` or `Esc` |
| Quit the game | **Exit Game** on the main menu, or **Exit to Desktop** on the pause menu's System tab, which during a battle forfeits it |

### Combat

| | |
|---|---|
| Pan the camera | `WASD`, push the cursor to a screen edge, or drag with the middle mouse button: the ground under the cursor comes with it |
| Turn the camera | Hold `Q` / `E` |
| Zoom | Mouse wheel |
| Select a squad member | `Tab` / `Shift+Tab`, left-click them, or click their card on the squad panel (bottom left) |
| Choose an action | Click its icon on the action bar (bottom middle). Over the bar is what the one up, or the one under the mouse, is called, does and costs, and if it is greyed out, why. Click it again, or press `Esc`, to put it away. **Move** is taken up whenever a squad member is selected |
| Move | Hold right-click to preview the path to the tile under the cursor, and let go to walk it. Let go off the tinted tiles, or press `Esc` while holding, to call it off |
| Shoot / Strike | `Tab` / `Shift+Tab` cycle targets, or click another target (left or right button) to line it up. Fire or strike with `Enter` / `Space`, by clicking the target lined up, or by clicking the tick beside its odds. The camera goes to a target out of view, and back afterwards. The cursor turns to a hand over a target |
| Overwatch | `Enter` / `Space` goes on overwatch, for every action the squad member has left |
| Hunker Down | `Enter` / `Space` hunkers down behind cover, for one action. Only in cover; moving afterwards ends it |
| Reload | `Enter` / `Space` loads a fresh magazine, for one action (the gun's Reload). Greyed out while the magazine is full. The rounds left show in the bottom-right corner |
| Throw Grenade | Point at a tile to see the arc and the blast. Click it (left or right button), or press `Enter` / `Space`, to throw. A left click on a squad member still selects them |
| Use Medkit | `Tab` / `Shift+Tab` cycle the wounded allies next to the squad member, then the squad member themselves if wounded, or click another (left or right button) to line them up. Heal with `Enter` / `Space`, by clicking the one lined up, or by clicking the tick beside what they would gain. A left click on one of them heals or lines them up rather than selecting them. The cursor turns to a hand over them. The button's corner counts the uses the squad member can draw on where they stand: their own, and those of the squad members beside them with a Medkit |
| See Additional Info on anyone | Point at a squad member, on the map or on their card, or at an enemy, and press `F`: their stats, equipment and skills. `F`, `Esc` or **Close** closes it (see [Additional Info](#additional-info)) |
| Show the hit breakdown | Hold `Ctrl` while a shot or a strike is lined up |
| React | During a reaction window, `1`–`4` fires the squad member with that number beside them (their place on the squad panel), and `0` lets the move carry on. There are 5 seconds to choose, counted down at the top of the screen |
| End the turn early | Hold `Shift` for a second. Letting go, or pressing any other key, calls it off |
| Show or hide the tile grid | `G`, or **Tile Grid** on the pause menu's System tab: faint lines along the edges of the ground's tiles. Off until turned on |
| See inside a building | On a map with floors, a stack of sheets halfway down the left edge: click a sheet, or press `PageUp` / `PageDown` to go up or down a floor. The top sheet shows everything; a floor under it hides every wall, gable and roof at that height and above, and whatever stands on them, units included. Only the view changes: the hidden units still see, shoot and can be shot |
| Open the pause menu | `Esc`, with no action up |

While Shoot, Strike or Use Medkit is up, `Tab` cycles targets rather than squad members. During the enemies'
turn only the camera, the reaction keys, Additional Info with the mouse and the pause menu answer. The camera moves itself then: to
each enemy as it acts, unless it is in view already, after any walk that would leave the view, and to
show both ends of a shot, pulling back if it must; panning it yourself takes it over until it next has
something to show. Another player's turn plays the same way (see
[Playing another player](#playing-another-player)).

### Gamepad

Everything plays with a gamepad laid out as an Xbox controller's; a Steam Deck's buttons are the
same. Pressing a button or pushing a stick switches to it: the mouse pointer hides, and prompts show
what each button does right now, drawn as the buttons on the pad, in a column down the right of the
screen (in combat) or a row along the bottom (in a menu). A key, a click or a
move of the mouse switches back.

`B` backs out as `Esc` does, a step at a time, but never opens the pause menu: `Menu` does that, and
closes it again.

**Menus**

| | |
|---|---|
| Move | D-pad or left stick, as the arrow keys. On the Skills page the trees scroll to keep the skill moved on to in sight |
| Change tab | `LB` / `RB` |
| Change sub-tab | `LT` / `RT`: the sub-tabs the selection is in (a character's pages, the kinds of item), or the first under the tabs |
| Press a button | `A` |
| Learn a skill, hire, buy or sell | Hold `A` on it, or on its button, for 2 seconds |
| Type a name or a host's address | `A` on its box opens a keyboard on the screen, which opens by itself when a name is asked for. D-pad or left stick moves over the keys and `A` types; `X` deletes, `Y` is a space, `L3` is Shift, `LB` / `RB` move the caret. `Menu` is Done, and accepts what was typed; `B` closes the keyboard |
| Go back a page, or cancel | `B` |
| Close the pause menu | `B` or `Menu` |
| Leave the battle report | `A`, `B` or `Menu` |

**Combat**

| | |
|---|---|
| Point at a tile | Left stick: the tile cursor, a bright square with a marker bobbing over it, steps a tile at a time the way the stick is pushed on screen, and the camera follows it. `L3` puts it back on the selected squad member |
| Turn and zoom the camera | Right stick: left / right turns it, up / down zooms |
| See inside a building | D-pad up / down, on a map with floors: up or down a floor on the stack at the left edge. They do nothing else |
| Select a squad member | `LB` / `RB`, or the cursor on them and `A` while **Move** is up |
| Choose an action | D-pad left / right, through the actions the squad member can take now. `B` puts it away |
| Move | The path to the cursor is shown as it moves; `A` walks it |
| Shoot / Strike | `LB` / `RB` cycle targets, the cursor going with them, or put the cursor on one. `A` fires or strikes, as the `A` beside the odds says. Hold `LT` for the hit breakdown |
| Overwatch / Hunker Down / Reload | `A` |
| Throw Grenade | The arc and the blast follow the cursor; `A` throws |
| Use Medkit | `LB` / `RB` cycle the wounded allies next to the squad member, and the squad member themselves if wounded, the cursor going with them, or put the cursor on one. `A` heals |
| See Additional Info on anyone | `Y`, with the cursor on them. `LB` / `RB` change tab, d-pad down scrolls or goes into the skill trees, and `Y`, `B` or `Menu` closes it |
| React | In a reaction window, one squad member's odds have an `A` beside them: `LB` / `RB` pick another, `A` fires, `B` lets the move carry on. There are 5 seconds to choose |
| End the turn early | Hold `View` for a second. Letting go, or pressing any other button, calls it off |
| Show or hide the tile grid | `R3` (press the right stick) |
| Open the pause menu | `Menu` |
| Change how loud anything is | On the pause menu's Sound tab or the main menu's Settings, d-pad left / right on a slider |

### Level editor

Combat maps are painted in Godot's own editor, with the **Level Editor** plugin (enabled in the
project): select a map's `Level` node and its panel opens beside the 3D view, with every kind of
piece and every brush (a whole tree, a wall two courses high). These keys and clicks are the level
editor's while a level is selected and the mouse is over the 3D view, in place of what Godot does
with them there (selecting, freelook, its Select and Rotate tools on `Q` and `E`);
[Docs/LEVEL_EDITOR.md](Docs/LEVEL_EDITOR.md) has the rest: how painting behaves, making a new map,
adding pieces.

| To | Do |
|---|---|
| Paint the selected piece or brush | Left click, or drag to paint more |
| Erase the last piece placed in a slot | Right click or drag, or `Shift` + left, or the panel's Erase |
| See what an erase would take out | Hold `Shift` |
| Pick the kind under the cursor | `Alt` + left click, keeping to the middle, edge or corner it was picked from |
| Go down or up a floor | `Q` / `E` |
| Turn what is placed | `S` / `Shift` + `S` |
| Place in the middle of a cell, on the edge between two, or on the corner where four meet | `T`, from one to the next, or the panel's Middle, Edge and Corner |
| Paint a smaller or bigger square | `[` / `]` |
| Undo or redo a stroke | `Ctrl` + `Z` / `Ctrl` + `Shift` + `Z` |
| Save the level's pieces | `Ctrl` + `S`, with the scene, or the panel's Save |

## Rosters and matches

The first launch asks for your name. After that the game opens on the main menu:

- **Rejoin Match**: only there after a crash in the middle of a match you had joined: goes back to it, with
  all the ground your squad had explored.
- **Host Match**: choose a roster, and who goes if it has more than four. The page shows this computer's
  address for another player to join at, and once they have, their name and **Start Battle**. Until
  then **Start vs Enemy AI** begins a battle against the computer. **Fog of War**, on the same page, turns
  the [fog](#fog-of-war) off or on for either; it starts out on.
- **Join Match**: choose a roster and enter the host's address, then wait for them to start.
- **Roster Management**: your rosters, and **+ Create Roster**, which asks for a faction (the Freemen,
  the Dwarven Guilds or the Dark Ones) and a name. A new roster has nobody on it and 100 gold.
- **Settings**: your name, the resolution, windowed or full screen, **Blood** on or off, and **Lamp
  Lights**, omni or area (see [Time of day and lamps](#time-of-day-and-lamps)), and how loud everything
  is, which the pause menu's Sound tab changes too. In full screen the
  resolution is how finely battles are drawn, scaled up to fill the screen.

A roster opens on three tabs. **Characters** shows everyone on it, their details, equipment and
skills. There you can rename or dismiss a character, and rename or delete the roster; someone
dismissed leaves their gear behind, but what they cost is not paid back. **Hire** takes on any of the faction's unit types for 20 gold
each, as often as you like; for now they differ only in name. **Shop** sells every item without
running out, and buys yours for half its price. A new hire carries nothing, so buy them a Rifle and
equip it. Everything is saved as you do it.

### Playing another player

One player hosts and the other joins at their address, such as `192.168.1.20`. On one home network that
is all there is to it, though Windows may ask the host whether to let the game through its firewall.
Across the internet the host has a little to set up first: see
[Playing over the internet](#playing-over-the-internet).

- **Both squads fight for keeps**, any size against any other: deaths, thrown grenades, coins, experience
  and a win's gold all stay with the roster, and each loss is saved as it happens.
- **Who starts, and at which end, is drawn by lot.** A turn lasts two minutes, its last 30 seconds
  counted down at the top of the screen, and ends when they are up. The clock stops while anything
  plays out.
- **It is fought in the [fog of war](#fog-of-war)** unless the host turns it off. Whoever joins is told which
  while they wait.
- **The other player's soldiers** are in their own colours with a red marker over each, which says who
  is on overwatch or hunkered down. [Additional Info](#additional-info) shows the rest: their stats,
  gear, skills, rounds and actions left. They can see the same of yours.
- **Overwatch works both ways.** Your walk slows where theirs can see it, and the top of the screen says they
  are choosing and how long they have left: 5 seconds, as you have for yours. The turn's clock stops meanwhile.
  It slows for someone you cannot see, too, so you know somebody has a shot, but not who.
- **A dropped connection** stops the battle, and the game keeps trying to get back. Whoever is cut off has
  three minutes in all over the battle; after that whoever is still there wins. If the joiner's game crashes
  it can go back with **Rejoin Match**. Either way they find all the ground their squad had explored still
  explored. The host's game runs the battle, so a match whose host has crashed cannot be gone back to, and
  the joiner wins it.
- **Forfeiting, or closing the game's window,** gives the other player the win at once.

Both players need the same version of the game.

A server can also run with nobody playing on it, one match after another, joined by both players at its
address. The first to join has the **Start Battle** button and the **Fog of War** one. Its port is
forwarded, and let through its firewall, just as a host's is:

```
godot --headless --path vcom res://Scenes/DedicatedServer.tscn -- --port=27333
```

### Battles

The battle is `vcom/Scenes/TestMap.tscn`, a field with a house on it, walled in by forest. Against the
computer your squad is at one end and four enemies about the rest; against another player the two squads
start at either end. It ends when either side is wiped out, **Victory**
or **Defeat**, and then a battle report before the main menu: what each character took, dealt, killed
and earned, who died, and the gold it brought in. Forfeiting it, or closing the game, counts as a loss.

What happens to a character in battle stays with them: a grenade thrown is gone, and a death takes
them off the roster and puts their gear back in the inventory (what they are seen to drop on the
battlefield is only for show). Wounds heal once the battle is over. A victory earns the roster 10 gold, plus a gold for every coin still lying on
the field (see [Coins](#coins)), plus whatever gold the survivors' skills find, called over each one's
head as "+5 Gold". Forfeiting earns none of these.

Characters earn experience, and every 100 becomes a skill point (the rest carries over), shown on the
Skills tab as "Skills (1)". These are all the ways to earn it:

| | Experience |
|---|---|
| Hitting an enemy with a shot, a reaction or a strike, even one their defense stops | 1 |
| Killing an enemy, with a shot, a strike or a grenade, for each one killed | 10, the hit's 1 included |
| Using an item: throwing a grenade, or healing with a Medkit, whoever's Medkit it was | 1 |
| Still standing at the end of a battle, won, lost or drawn, but not forfeited | 50 |

So a shot that kills earns 10, and a grenade that kills two enemies earns 21: 1 for the throw and 10 for each. A grenade's blast is no hit
of its own: one that only hurts earns the 1 for being thrown. Killing one's own side earns nothing. It is
earned there and then, and kept however the battle goes, by whoever lives to the end of it.

That tab lays out a skill tree for each of the character's Species, Sub-Species, Main Class and
Multi-Class, headed by its name. A skill point learns any skill once every skill linked above it is
learned (see [Menus](#menus)). Some skills can be taken more than once, up to four more times, a
skill point each: such a skill has a ring round it for every further time, lit from the innermost
out as it is taken, and taking it once is enough to open the skills below it. What a skill gives, it
gives from the moment it is learned: a bonus to a stat shows on the Details page at once, and goes
into the next battle.

Equipment and skills hold still during a battle: they are changed from Roster Management.

Everyone is a Human Minor Noble for now, and nobody has a class yet. The Human tree starts with
**Ambition**: +1 HP, and taken again +1, +1, +2 and +5 more, +10 HP in all. It raises the most health
the character can have, so one who is wounded stays as wounded as they were. Under it is
**Hardiness**: +1 Defense, taken once, which comes off every hit as armor's does and adds to it. Then
**Dexterity**: +1 Move, a tile further for every action spent moving, and +5 Evasion, off the chance of
every shot and strike at the character; taken once. Last is **Adaptability**: 5 skill points, there
and then, once. It costs the one it takes to learn, so it leaves a character four better off, to
spend on anything open to them.

The Minor Noble tree starts with **Money Grubbing**: +1 Gold for the party after a combat the
character fights in, and taken again +1, +3, +5 and +5 more, +15 Gold in all, and only if they are
still standing at the end of it. Under it is **Ballistics Skill**: +10 Aim, taken once, on
every shot the character takes, reactions included (not on a melee strike, which goes by Melee
Accuracy). Last is **Weapon Skill**: +10 Melee Accuracy, on every strike, and taken again +1 Strength as
well, a point more damage on every strike that lands.

## Combat rules

### Actions and gear

Which actions a squad member has depends on what they have equipped. Everyone can **Move** and
**Hunker Down**. **Shoot**, **Overwatch** and **Reload** need a gun (the Rifle) in a weapon slot. **Strike**
needs a melee weapon (the Shortsword) in a weapon slot, and is greyed out until an enemy stands next
to the squad member. A squad member with neither can only move and hunker down. **Throw Grenade**
needs a grenade (the Frag Grenade) in an item slot. A thrown grenade is gone for good. **Use Medkit** needs a Medkit in an item slot, or
a squad member with a Medkit use left standing next to them (it comes and goes as they move). It is
greyed out until the squad member is wounded or a wounded ally stands next to them, and once there is
no Medkit use left to draw on, theirs or a neighbour's (see [Medkits](#medkits)).

What a squad member carries shows on them: the gun in their hands, a sword slung across their back
(drawn when they line up a Strike), and their grenades on their belt until thrown, with any medkits
beside them. While you line up a
shot they turn to the target with their gun raised, and they run, hop up and down ledges, kneel behind
half cover and press up to full cover, facing the nearest enemy. A unit that a shot can only see
where it leans out of its cover (see [Line of sight and cover](#line-of-sight-and-cover)) is seen
doing it: it steps to the end of its cover and leans out round it, looking at whoever is aiming,
from the moment it is targeted until the shot is over. Whoever dies, squad member or enemy,
breaks apart where they stand into a heap of chunks in their colour, knocked the way the killing blow
went: back from a shot, along a sword's swing, outward from a grenade. What they carried drops whole
beside them, and later shots and grenades wear it away like a crate's boards. It all stays for the
rest of the fight, and a grenade throws it about. None of it changes the rules: a shot, strike or throw
is settled exactly as below, the moment the gun fires, the blade lands or the grenade leaves the hand.

### Additional Info

Pointing at anyone in a battle, friend or enemy, offers **Additional Info** (`F`, or `Y` on a gamepad). It
shows what each of their stats is and does, what is in each of their equipment slots and what the battle
has left of it, their skill trees, what they have left this turn and have done this battle, and their
experience. It shows all of that for another player's soldiers as it does for your own; the computer's
units have no skills or experience. It pauses a battle against the computer.

### Action points

Every unit gets **3 actions** a turn. Moving costs one action per `move_range` (4) tiles of path,
so a long walk can cost two or three. Shooting costs one, and so do striking, throwing a grenade,
using a medkit and hunkering down. Reloading costs what the gun's **Reload** says: one for the Rifle. The player's turn ends when every member has spent their budget, or early by
holding `Shift`.

### Reactions and overwatch

As in Pathfinder, every unit also gets **one reaction**, shown as the triangle beside its action
circles. Reactions are taken outside the unit's own turn, in answer to something another unit does,
and the unit gets its reaction back at the start of its turn.

**Overwatch** spends all the actions a unit has left and holds its reaction, for a shot at an enemy
moving across the ground it covers: all that the squad sees and it has a clear line to itself (marked in
gold while the action is selected). The triangle has
a pale rim while it is held, and overwatch ends when it fires or when the unit's next turn starts.

**Reactions never go off by themselves.** When an enemy moves where squad members on overwatch can
see it, a *reaction window* opens:

- The move drops to **slow motion** (10% speed) and the camera pulls up to an angled top-down view
  of the enemy, the rest of its move and everyone who could fire at it on the way, and holds still
  there while the window is open.
- Beside each of them is a number, `1`–`4`, their place on the squad panel, and the odds of their
  shot. The odds move as the enemy does; the number shown when the key goes down is the one rolled.
- Pressing a number fires that squad member: the enemy freezes while the shot plays out, then carries
  on. Their reaction is spent and their prompt goes.
- Pressing `0` lets the move play out at normal speed without firing.
- **There are 5 seconds to choose**, counted down at the top of the screen. Once they are up, it is as if
  `0` had been pressed. The count goes back to 5 when someone else gets a shot, and, after a reaction is
  fired, for whoever is left.
- **You always get all 5.** If the enemy is about to leave the sight of someone who could fire, or to stop
  moving, it freezes there until you have chosen or the time is up.

Whoever lets an enemy go by is not asked again while they go on seeing it, but is if it leaves their sight
and comes back during the same move; and the window closes when no one is left to ask. A standing enemy cannot
be fired on. Every move is a new trigger with the prompts back up, so the player can let an enemy come closer,
or out of cover, before choosing to fire. Half a second after the window closes, or as the enemy stops, the camera
goes back to following the enemy, or to its normal view. Another player's overwatch works the same way
against your moves.

A reaction shot costs **15 aim** (the **Reaction** term below), for being snapped off at a moving
target. Only walking sets off a window; leaning out of cover to shoot does not. A reaction has to
see the enemy on the tile it is crossing: a moving enemy is not leaning out of anything, so the
tiles it could lean out to (see [Leaning out gives you away](#line-of-sight-and-cover)) count for
nothing, in the window and on the ground overwatch marks.

### Hunkering down

**Hunker Down** can only be taken in cover, half or full, on any side of the squad member's tile;
out of cover its button is greyed out. It costs **one action**, and the rest of the turn is theirs:
they can shoot, strike, throw or go on overwatch from where they are, before or after, and stay
hunkered. Until the start of the player's next turn every shot at them loses **20 more aim** on
top of their cover's (the **Hunkered** term below), as long as their cover counts against that
shot: a shot that flanks them, or one taken after their cover has been shot away, loses nothing for
it. Melee counts no cover, so hunkering does nothing against a strike.

**Moving ends it.** The moment a hunkered squad member sets off on a **Move**, or falls when the
ground under them is broken, they are no longer hunkered; in cover again, they can hunker down
again for another action. Stepping out of cover to take a shot and back does not count as moving.
Nor does hunkering hide them: a shot that can only see them where they could lean out of their
cover (see [Leaning out gives you away](#line-of-sight-and-cover)) still sees them there, and they
lean out for it, as anyone does, and duck back down once it is over.

A hunkered squad member ducks low behind their cover, their weapon hugged close, and their card on
the squad panel shows a blue shield until it ends.

The enemies' odds count it as yours do, so an enemy with a choice of targets is likely to pick one
who has not hunkered down.

### Ammo and reloading

Every gun has a **Magazine**, the shots it holds, and a **Reload**, the actions it takes to load a
fresh one. The Rifle's are **5** and **1**. Every shot fired spends a round, a reaction shot as much
as one on the squad's own turn, hit or miss. With the magazine empty, **Shoot** and **Overwatch** are
greyed out and a squad member on overwatch is offered no reaction shot, until they **Reload**, which
is greyed out while the magazine is full and when they have too few actions left for it. Reloading
fills the magazine: there are no spare magazines to count, as in XCOM. Every battle starts with
everyone's magazine full; what is left at the end is not kept.

The rounds the selected squad member has left show in the bottom-right corner: a bar for each round
the magazine holds, gold while loaded and hollow once fired, the panel edged in red when it is empty.

A reload plays over whatever the squad member is doing with their legs, so they stay kneeling or
hunkered behind cover: the rifle comes up across the chest, the spent magazine is dropped, and a
fresh one is taken from the belt and slapped home. Nothing is called over their head: the reload
itself is the sign.

### Seeing inside buildings

A map with buildings can have **floors**, set on the map (its `Level` node's **Cutaway Heights**). It
then shows a stack of sheets halfway down the left edge of the screen: a whole sheet on top, and the
edge of a sheet under it for each floor, the highest first. The top is chosen as the battle starts,
and everything shows. Choosing a floor hides every wall, window, gable and roof from that height up,
and whatever stands on them (a unit, a coin, a crate's pieces, debris, broken glass), so you can see
in. The sheet chosen is gold and those above it, hidden, faint. Choose the top to see it all again.

The game changes the floor too, so you never lose sight of anyone who matters: when an enemy acts,
when you line up an enemy to shoot or strike, when you select a squad member (or your turn starts on
one), when you line one up for a medkit, or when an enemy shoots at one. If they are hidden this way,
the floor comes up to the one they are on; if they are inside a house, out of sight under its roof,
it goes down to their floor, as long as that shows them. It never hides one of the others in the same
moment (a shooter for their target), and it stays where it was put until you choose again. In a
reaction window it shows the enemy and everyone who could fire at it, and every shot, yours, the
enemies' and reactions', shows both the shooter and the target as it is fired, even if you changed
the floor after lining it up.

Only the view changes. A hidden roof still casts its shadow, so the inside is lit as before, and
everything hidden is still there to the rules: it blocks sight and rounds, gives cover, and a unit
standing on a hidden roof still sees, shoots and can be shot. A click goes through what is hidden to
the floor you can see, and the gamepad's tile cursor keeps to tiles that are shown.

### Enemies

Enemies play by the squad's rules: an action per 4 tiles walked, one per shot, a round per shot and
an action to reload, and they walk into overwatch the same way. They only shoot at whoever one of them
sees, though for now they know where your whole squad is, and come for it. What each one does with its actions
is its AI's call. Every enemy so far uses the **assault** AI, which takes, for each action, the first
of these it can do:

1. **Its magazine empty:** reloads.
2. **Next to a squad member it can shoot:** shoots them. Once it gets there, every action it has
   left goes on them.
3. **Any action but its last:** moves as close as it can get to the nearest squad member, up to 4
   tiles. Nearest counts steps walked, not distance as the crow flies.
4. **Its last action:** shoots whoever it has the best odds on, or moves closer if it has no shot with
   any chance of hitting.

"Next to" means one tile away in any of the eight directions, at most a level up or down. An enemy
that cannot get any closer shoots rather than waste the action, and with nothing to shoot either it
tops up a part-spent magazine. Its reload plays as the squad's does.

### The grid

The map is a level of 1×1×1 cells, built of voxel blocks 16 voxels to a side: in the middles of
cells, as the ground, crates and trees are, and on the edges between them, as fences and walls are.
A tile is an empty cell with solid ground beneath it and two cells of headroom — a unit fills its
tile and the cell above. Units step to any of the eight neighbours, climbing at most 1 level and
dropping at most 2. Diagonal steps cost the same as straight ones but cannot cut a corner. A fence,
or a wall a cell high, on the edge between two tiles is stepped over (the soldier hops it), as a
climb of a level is; a taller wall is not, and nobody steps diagonally past either. Stepping over
one needs only the level above it to be open, so a soldier vaults through a window over its sill even
with wall above the window, breaking the glass as they go; a glass door, a window on the ground, is
walked through. A piece on the corner where four cells meet, a post, is only decoration in a fight:
it blocks no step, sight line, shot or throw and gives no cover, though it holds up a beam laid
across it and falls with what is under it. `G` draws the tiles' edges on the ground, for counting
them.

### Line of sight and cover

Cover is whatever is solid beside a tile, on any of its four cardinal sides:

- **1 cell tall → half cover.** A unit sights from the centre of the cell above its own tile, so
  sight lines pass clean over anything only one cell high. Half cover costs the shooter aim but
  never blocks the shot.
- **2+ cells tall → full cover.** Tall enough to sit in the sight line and stop it dead.
- **Fences and walls on the edges between tiles** are cover the same way, to both sides of them: a
  fence or a wall a cell high is half cover, a wall two cells high full cover, and they block sight
  as a block does. Nobody leans out through one.
- **Windows are seen, shot and thrown through.** A window gives no cover itself: what a soldier
  crouches behind is the wall under it, its sill, a cell high, so half cover to both sides. Its glass
  is only for show: whole or broken, a window is the same in the fight, and nobody hides behind a
  pane.

**Stepping out.** A unit behind cover leans out to either side of it to shoot around it, exactly as
in XCOM, and the tile it leans to is marked on the map while you aim. The lean is played out: the
unit walks out, fires, and settles back into cover. Cover is what makes the lean possible — a unit
caught in the open has nothing to lean out from and fires from where it stands.

**Leaning out gives you away.** As in XCOM 2, a unit can be seen on its own tile *or on any tile it
could lean out to*: the same tiles beside its cover that it would shoot from. So nobody is safe
behind a pillar from someone who can see the ground beside it, and whoever can lean out and shoot
you can be shot back at round the same corner: sight always runs both ways. It only matters when
you cannot be seen where you stand, and it takes nothing off your cover: a unit caught leaning out
from behind full cover is still shot at through full cover, −40. A unit in the open has nowhere to
lean out to and is seen where it stands or not at all. The game shows it: a target your shot only
sees leaning out is drawn leaning out round the end of its cover, standing at full cover and on one
knee at half, while it is in your sights and until the shot is over, and the sight line and reticle
go to it there. Your own squad does the same when an enemy takes such a shot at them.

**Any enemy your squad can see can be shot at**, by anyone with a clear line to them, at any range: one
soldier finds them, another further back fires. It is the distance that makes a long shot a poor one (see
[Chance to hit](#chance-to-hit)).

**Flanking** means the target is in cover but none of it faces your shot. A target standing in the
open is *not* flanked: there was nothing to get around.

Units never block line of sight; only terrain does. Sight is also slightly more permissive than
movement — a shot can thread a diagonal gap between two blocks that touch at a corner, which a unit
cannot walk through.

### Fog of war

As in XCOM 2, you are only shown the enemies your squad sees. Whoever sets the battle up can turn it off
(**Fog of War**, on the Host Match page), and then everyone is always seen.

- **What a soldier sees** is anyone within **20 tiles** with nothing solid in the way: the same lines they
  could shoot along, leaning out round cover and all. Someone a step away is always seen. What one of the
  squad sees they all do, and sight runs both ways: an enemy you see sees you.
- **What it looks like.** Ground the squad sees now is bright, ground it has seen before is dim, and ground
  it has never seen is nearly dark. An enemy nobody sees is not shown at all, nor is a coin on ground nobody
  sees. What is broken stays in view, whoever broke it.
- **Whoever attacks out of the fog is shown while they do it**, with the camera on them and whoever they shoot
  at, and is hidden again once it is over. The other player is shown yours the same way.
- **An enemy's move is shown where your squad sees it**, and the rest of it is not. Nothing says what else
  they do out of sight.
- **You can walk into someone you cannot see.** The tiles you can move to are no help: they are drawn as if
  nobody were there. Your soldier stops beside them and sees them. The move costs what one that far always
  does, in whole actions: stopped 2 tiles into a 4-tile move it costs the action, and stopped 3 tiles into a
  10-tile move it costs 1 action rather than 3.
- **You can throw a grenade where nobody sees.** The preview marks only the enemies you see. Anyone else the
  blast catches is shown as it hits them, and then hidden again.
- **The fog clears once the battle is over.**

### Chance to hit

```
Aim − Evasion − Cover − Hunkered + Flanking + Height − Distance − Reaction
```

clamped to 0–100. Every term is whole percentage points, and all of it is measured from **where the
shot is actually taken** — a unit leaning out of cover has its height and distance reckoned from the
tile it leans to — to **the tile the target stands on**, even when the target is only seen where it
leans out: its cover, height and distance are its own tile's.

| Term | Source | Default |
|---|---|---|
| **Aim** | shooter's stat | 90 |
| **Evasion** | target's stat | 0 |
| **Cover** | half cover / full cover | −20 / −40 |
| **Hunkered** | the target has hunkered down, and its cover counts against the shot | −20 |
| **Flanking** | target in cover that does not face the shot | +20 |
| **Height** | shooter's stat, per tile of elevation difference | ±5 per tile |
| **Distance** | shooter's stat, per *full* 4 tiles to the target | −5 per step |
| **Reaction** | the shot is a reaction, such as overwatch fire | −15 |

Height tells both ways: shooting uphill costs exactly what shooting down gains. Distance is stepped
rather than continuous, so the number holds still while you shuffle about within a step — 0–3 tiles
is free, 4–7 costs one step, and so on. Nothing else limits how far a shot can be taken from.

Hold `Ctrl` while aiming to see the sum itself, one line per term that mattered.

Every shot that lands deals its weapon's damage (a rifle does 4 against 10 health), less the
target's **Defense**, down to nothing: a rifle does 3 to a target with 1 Defense, and none to one
with 4. Everyone's own Defense is 0 for now; armor adds to it, Light Armor by 1. There are no
critical hits yet, and damage does not vary.

### Melee

**Strike** hits an enemy on one of the eight tiles around the striker, up to a level above or below.
Its chance to hit is the same sum with **Melee Accuracy** (90 by default, shown on the Roster's
Details page) in place of Aim, and nothing about the ground counting:

```
Melee Accuracy − Evasion
```

Cover, flanking, height and distance are all worth nothing in melee for now, and a strike is never a
reaction. The target panel reads **Melee** where a shot's shows the target's cover, and `Ctrl` shows
the sum as it does for a shot. A strike that lands deals its weapon's damage (the Shortsword does 4)
plus the striker's **Strength** (0 by default, also on the Details page), and only then is the
target's Defense taken off, as it is from a shot: a Shortsword swung with 3 Strength does 7, or 6
to a target with 1 Defense. Strength adds nothing to shots. A strike lands at once, with its damage
or **MISS** called over the target, and never touches the terrain.

### Grenades

**Throw Grenade** throws the first grenade a squad member carries (Item 1, then Item 2, then Item 3)
at a tile up to **10 tiles** away across the ground, for one action. While it is selected, every tile
it can reach is tinted faintly. Point at one to see the throw: its arc, the ground the blast covers,
and a bracket on everyone it would catch that you can see, with the damage each would take, red on enemies
and gold on the squad. Click the tile, with either mouse button, or press `Enter` / `Space`, to throw. A left
click on a squad member's figure selects them instead, as it does whatever action is up, so to
throw at a tile one of them stands on, right-click it or use the keys.

- **The arc must be clear.** The grenade flies in an arc from over the thrower's head to the target,
  higher the further it goes. If anything solid stands in its way the arc turns red up to where it
  is stopped, with a cross there, and the throw cannot be made. Units never block it. It clears the
  thrower's own full cover, and drops behind half cover from the full 10 tiles, but it can never land
  right behind full cover: throw it a tile past whoever is hiding there and the blast still catches
  them. A window is no obstacle: the grenade flies through it, breaking the glass, though the wall
  round the window stops the arc as any wall does.
- **Nothing is rolled.** A grenade always goes off where it is thrown.
- **The blast catches everyone in it**, friend or foe, the thrower included. It is a cube as tall as
  it is wide, centred on the target: the Frag Grenade's is **3×3** tiles across and reaches from the
  floor to head height, so it also catches anyone standing a level up or down. Anyone with any part
  of them inside it takes the grenade's damage (**5** for the Frag Grenade) less their Defense, as
  from a shot. Walls inside the blast shelter nobody.
- **It breaks every crate in the blast**, blows a crater in the grass and the trees there (see
  [Destructible terrain](#destructible-terrain)), and throws the debris there about. Crates stacked
  above the blast fall, and anyone left standing on nothing drops. Every pane of glass within 3
  tiles of it shatters, walls between or not.
- **It is gone for good.** A thrown grenade is gone from the character, not only for the battle.
  With none left, the button leaves the action bar.

The throw range is the same for every squad member and every grenade (`Throwing.RANGE` in
`Scripts/Combat/Throwing.gd`); each kind of grenade sets its own blast size and damage.

### Medkits

A **Medkit** is bought in a roster's Shop (see [Rosters and matches](#rosters-and-matches)). Equipped in an item slot, it gives the
squad member **Use Medkit**: for one action, heal themselves, or a wounded ally standing on one of the
eight tiles around them, up to a level above or below (a strike's reach), by **4 HP**, never above
the most. Lined up as a strike is, it draws a green line and reticle to the ally, and the panel over
them shows their health now and after, and the HP they would gain where a strike's odds would be.
Nothing is rolled: it always works. The squad member takes the medkit off their belt and holds it
out, and **+4 HP** (or less, for an ally nearly whole) is called over the ally in green as they mend.
Healing mends the character too, so it lasts after the battle as any wound does.

- **Themselves too.** A wounded squad member is on offer to their own medkit, after the allies
  beside them: the reticle and panel sit over them, with no line, and they press the medkit to their
  own middle rather than turn to anyone. Clicking themselves (either button) lines them up or heals
  them, as clicking an ally does. Never an enemy.
- **Once a battle for each Medkit.** Using one spends it for the rest of the battle, but it is never
  used up: it stays equipped and is ready again in the next battle. Two Medkits are two uses a
  battle, three are three.
- **Shared with those beside them.** A squad member standing next to someone whose Medkits have a
  use left gets **Use Medkit** too, even with no Medkit of their own, for as long as they stand there.
  They heal as the carrier would (themselves, or a wounded ally next to *them*), for one of their own
  actions, but the use is the carrier's: once a neighbour has spent a carrier's last use, the carrier
  has none left either. A squad member with Medkits of their own uses theirs first, and only then a
  neighbour's. With several neighbours to draw on, the first in the squad panel's order lends. The
  panel over the one lined up says whose it is ("Blue's Medkit"), and the borrower holds one in hand
  as they use it. The number in the corner of the action's button is every use the squad member can
  draw on where they stand: their own and their neighbours'.

### Where shots go

Every shot is drawn as a tracer, and its result, damage included, is called when the round arrives.
A hit flies straight along the sight line into the target, so it never touches terrain. It is drawn
landing somewhere on the side of the target facing the gun, mostly the torso, and the target bleeds
there (see [Blood](#blood)). A target caught leaning out of its cover is hit where it leans, on the
part of it that is out, and a miss is aimed round it there; the cover it leans out from is the
cover those misses chew.

A miss still goes somewhere, as in XCOM 2. Once the roll has said it misses, the round is aimed at a
point near the target (above or beside its body, never through it) and flies on until it strikes
something solid or leaves the map. When the target has cover facing the shot, about a third of misses
are aimed at that cover instead. With the misses that clip it anyway, around half of all misses
against a target in cover strike the cover.

- **A stray round never hurts anyone.** It never passes through another unit, friend or foe, unless
  that unit is standing right in the line of fire, where any round passes through it because units
  never block sight.
- **A miss never lands well short of the target**, no more than 2 tiles in front of it.

Where a miss strikes terrain it leaves a mark and is reported to the map with the weapon's
environmental damage (5 for a rifle). Grass and trees are hit where the round actually meets them,
voxel by voxel: a miss that passes beside a tree's trunk, or through a hole blown in a wall, flies on.

### Destructible terrain

**Crates break.** A crate struck by a stray round, or caught in a grenade's blast, is gone the
moment the round arrives or the grenade goes off: sight, cover and paths change at once, so an enemy
crouched behind it is in the open for the next shot. What is left of it bursts apart, throwing its
boards a cell or two, and further when a grenade did it.

- **Stacks fall, then break.** A crate stacked on a broken one drops whole and breaks where it
  lands, bursting apart just the same, and so does everything breakable above it. They are gone
  from the fight the moment the crate under them is struck; the fall is only for show.
  Unbreakable blocks stay where they are, and so does whatever stands on them.
- **A soldier on a crate falls.** Anyone left standing on nothing drops to the ground below.
- **The pieces are only for show.** They are real physics debris that stays for the rest of the
  fight and bumps off soldiers, but they never block sight, give cover or get in anyone's way.
- **The boards break down further.** Once the crate has come apart, each of its boards wears away
  as a block does: a round flying through one tears a bite out of it, three voxels for each point of
  environmental damage, and flies on as if it were not there; a grenade's blast craters the boards
  within its reach. A board shot in two becomes two boards, a splinter too small to stand on its own
  falls as lumps, and a board worn below half of itself crumbles.

**Grass, trees, fences and stone walls wear away, a few voxels at a time.** Every block is 16 voxels
to a side, and these come apart into them, across blocks as if they were one: a crater or a bite
that reaches several blocks is one round hole, with no seam where the blocks met.

- **A round takes a bite** where it strikes: about a dozen voxels for each point of the weapon's
  environmental damage (60 for a rifle), knocked out of the face it hit in small lumps that fall and
  stay where they land.
- **A grenade blows a crater**: every voxel in a ball round where it goes off, as big as its
  environmental damage makes it (a little over two tiles across for the Frag Grenade), but only within its
  blast. Its earth is thrown up and out round the crater.
- **Worn is not gone.** However chewed up it looks, a block still counts as the whole block for sight,
  cover and movement until it is **worn below half** of its voxels. Then it collapses: it is gone from
  the fight at once, what is left of it crumbles into lumps, the edges of the hole it leaves crumble a
  little too, blocks stacked on it (and walls standing on it) fall, and anyone on it drops.
- **Cut through, it falls.** A block holding something up collapses as soon as nothing joins its bottom
  to its top: a tree's thin trunk, shot through, brings its crown down with it.
- **The ground never gives way.** The bottom of the map only craters, and only a quarter of a tile
  deep. Soldiers still stand at the ground's full height, so they float a little over a crater.
- **What falls off hanging** - a lump of earth left holding on to nothing, even through several
  blocks - drops with the rest.

**Glass shatters.** A window's panes break, all of them at once, when a round flies through the
window or its frame, hit or miss, when a soldier vaults through it or a grenade flies through it, when
a grenade goes off within 3 tiles of it, or when a bite takes any of its glass. The glass falls in
shards that tumble, bounce and lie where they land for the rest of the fight. It is only for show: a
window is seen and shot through whole or broken, and its frame wears away like any wall.

As with crates, the debris is only for show and stays for the rest of the fight. After a great deal of
destruction, the debris furthest from where the camera is looking stops moving, though it stays where
it lies; a blast, the ground going from under it, or a soldier walking into it sets it moving again.

### Coins

**Three crates in four leave a coin** where they broke, spinning in the air at the height of the
crate's top, or where a falling crate landed. Coins on the same tile stack up, and a coin whose
ground is shot away drops to the ground below.

- **Walk through a coin to take it.** A soldier takes every coin on each tile they pass through,
  ending their move there or not: along a path, stepping out of cover to shoot, or dropping when the
  crate under them breaks. Each is 1 gold for the party at once, "+1 Gold" over their head, and is
  kept even if the battle is lost. The computer's enemies ignore coins; another player's soldiers do not.
- **A victory sweeps up the rest.** Every coin still on the field is the party's the moment the
  last enemy falls.

### Blood

Every hit that does damage draws blood, as exaggerated as Fat Princess's, and all of it stays for the
rest of the fight; the next battle starts clean. It is only for show: it never changes a shot, cover
or a path.

**To play clean**, turn **Blood** off in the main menu's Settings: battles are then fought without any
of it.

- **Wounds.** A hit lands anywhere on the side of the body facing whoever dealt it, mostly the torso,
  and the body is stained round there, the stain leaning a little downward. A round goes through and
  through: most of its blood sprays out of the far side along its flight,
  a little back toward the gun. A sword's sprays along its swing, a grenade's away from the blast.
  The more damage, the more blood, and a hit armor stops entirely draws none.
- **Spray.** Each drop flies as a voxel of blood, and stains whatever it lands on: the ground, walls,
  the glass of windows (an opaque red smear on the pane), crates, debris, other soldiers and the guns
  they carry, and what the dead broke into.
- **Coins stay clean.** They are the one exception: blood flies straight through a coin, and never
  stains it.
- **Pools.** Blood runs where it lands, voxel by voxel: it pools on flat ground, runs over an edge
  and down the wall below, and fills the bottom of a crater. Blood landing in a pool makes it bigger.
- **The dead bleed out.** A second after someone dies, once their chunks have mostly landed, a pool
  about two tiles across spreads out over a few seconds where they stood.
- **Blood goes with what it is on.** A bloody crate breaks into bloody boards, a bloody block falling
  takes its blood with it, earth shot out of a pool flies off as red lumps, a bloodied soldier breaks
  into chunks red where they bled, and their dropped gear keeps its blood.

Enemies are slate grey, so their wounds show.

### Time of day and lamps

Every battle is fought by day, at dusk or at night, picked as it begins: by day half the time, at
dusk and at night a quarter of the time each. It is only for show: sight, cover, shots and paths
are the same at any hour.

- **By day** the battlefield is as it always was.
- **At dusk** the sun hangs low and orange in a sky going dark, and the shadows run long.
- **At night** the moon gives a faint blue light, with just enough light everywhere to fight by.
- **Lamps light up at dusk and at night.** A street lamp's bulb glows and lights the ground, the
  walls and the soldiers round it, throwing shadows; by day it is dark. TestMap has two, in front of
  its house.
- **Broken lamps go dark.** A lamp dims as blood spatters its bulb, and goes out the moment it is
  broken or knocked down. A lamp stands on a corner, so it is only decoration to the fight: rounds
  pass by it and it gives no cover, but a grenade breaks it.
- **Sharp or soft shadows.** **Lamp Lights** in the main menu's Settings chooses how lamps light: omni lights, the default, throw sharp shadows; area lights throw soft ones and
  light mostly downward, and cost far more to draw.

## Notable decisions

**Cover is read off what stands, in cells and on their edges.** XCOM puts cover on tile edges; here
most obstacles are whole cells, and fences and walls stand on the edges between them, each a 16³
block offset half a cell. Mapping "1 cell tall" to half cover and "2+ cells" to full cover means the
eye-height sight line reproduces XCOM's behaviour for free, with no separate cover data to author —
build terrain and the cover falls out of it. A fence or a wall is cover to both sides and blocks
sight as a block does, and is stepped over only if a cell high.

**Sight lines are symmetric by construction.** Where a shot crosses two cell boundaries at once — a
diagonal — it cuts the corner rather than clipping the cells to either side. This is verified across
every pair of tiles on the test map: if A can see B, B can see A, with no exceptions.

**So are shots, XCOM 2's way.** A sight line being symmetric is not enough when one end can step out
of cover and the other cannot: the unit behind the pillar could shoot and not be shot. XCOM 2 checks
every position the shooter can fire from against every position the target could lean out to, and so
does this: a target is seen on its own tile or on a tile it could lean out to, which makes having a
shot run both ways too. A target's lean tiles are only tried when it cannot be seen where it stands,
so the rule adds shots and never changes one; reactions leave them out, as XCOM 2's overwatch does,
since a unit on the move is not leaning anywhere. Checked by standing two units on thousands of
random pairs of tiles on every map: whenever one has a shot, so has the other, or, in the fog of war,
whenever one sees the other.

**Being seen and being shot at are one question.** Whom the fog of war hides, whom a soldier may shoot and
whom overwatch may fire on all come from the same rule, asked in one place by the battle and the screen
alike. So an enemy you are shown is never one the rules say you cannot see, or the other way about, and a
battle without the fog is the same battle with that one question always answered yes.

**The number you are shown is the number that is rolled.** The hit chance is worked out once, when
the shot is lined up, and kept until the trigger goes.

**Where a miss goes is settled when it is fired, XCOM 2's way.** XCOM: Enemy Unknown flew a real
projectile and damaged whatever it bumped into on the way; XCOM 2 works the whole path out first and
has the tracer play it back. The path is traced through the voxel grid, with no physics, so it is
decided before anything is drawn and can be tested headless. It goes through grass and trees voxel by
voxel, so a round hits the trunk it is drawn hitting, but sight and cover still read whole blocks.

**Blocks wear away, the rules see whole blocks.** A block losing voxels is drawn as what is left of it,
but sight, cover and movement still read whole cells, so the fight stays as predictable as XCOM's:
a wall is cover until it collapses, and it collapses at a clear point (half gone, or cut through),
decided the moment the round or grenade lands.

**The rules never wait on physics.** A broken block leaves the grid the instant it is struck, and
so does everything breakable stacked on it, even while those blocks are still to be seen falling;
its debris is physics for the eye only. The fight stays exactly as predictable as before, however
the pieces happen to fall.

**Breakable blocks are data.** How a block breaks is a resource naming it, and a new breakable
object is a pre-cut MagicaVoxel model plus one of those. A block that wears away a voxel at a time
needs only the resource: its voxels are read from the model it is drawn with. No code changes are
needed. By default the
pieces simply collapse; whether they burst apart instead is a tick box on the resource, and where
the blast goes off and how hard is a marker placed in the model's scene. Whether the pieces then wear
away themselves is one more setting on it, how soft they are: their voxels are read from the models
they are drawn with, as a block's are.

**Any voxel model can wear away, not just blocks.** A crate's boards are the first loose models to:
pieces of debris that rounds and blasts eat into a few voxels at a time, which split in two when cut
through and crumble when worn down. Like all debris they are only for show, so a round tears through
them and flies on, and the rules never see them.

**A blast pushes like a real one.** Its push fades with the square of the distance, and each piece
catches it in proportion to the area it turns toward the blast. So the boards nearest and facing it
fly furthest, one edge-on to it far less, and every piece tumbles as it goes.

**A blocked throw is not thrown.** In XCOM 2 a grenade whose arc meets a wall goes off where it hits.
Here an arc that meets anything before its target cannot be thrown at all, so the blast the preview
shows is always where the grenade goes. The arc is traced through the same voxel grid as a round, and
the preview and the blast ask the same question of who is caught, so the two cannot disagree.

**Blood is written into the voxels.** Every voxel model, the ground, a crate's board, a rifle, a
soldier, is drawn one way, from a texture of its voxels' colours, and blood changes a voxel's colour
there. So blood keeps exactly to the voxel grid, nothing is drawn over anything, landing never
rebuilds a block, a board or a body, wherever a voxel goes its blood goes, and the rules never see it.
Where it lands it runs like a liquid, cheapest way first and downhill cheapest, so a pool fills a
crater and drips over a ledge with no fluid simulation.

**A lamp is drawn, not set up.** A bulb painted in MagicaVoxel with the Emit material glows as
brightly as its Emission and lights what is round it as far as its Power, so a new lamp needs only
its model; Godot can override either for a kind of piece. The light is one of Godot's own: an omni
light casting sharp shadows, or an area light casting soft ones, whose shadows come from a copy of
the level cut fine round it so that no light leaks through a wall. The lantern's own frame, right
beside the bulb, is left out of its shadow, which would otherwise throw hard wedges across the map,
while the post holding it up keeps its shadow.

**Glass is for show; a window is not.** As in XCOM 2, soldiers see, shoot, throw and vault through
windows, and any of it breaks the glass. A window is a piece the fight looks through, the wall under
it the cover, and its glass only for show, so the fight reads the same whether a pane is whole or
broken. Glass is MagicaVoxel's own Glass material, painted with the rest of a model, and it is drawn
as a tint multiplied over whatever is behind it with the sky's reflection added on top: multiplying
and adding give the same result in any order, so panes seen through panes never sort wrong, and the
sun falls through on to the floor inside.

**Death removes a unit at once.** A fallen unit leaves its groups immediately rather than when the
node is freed, so nothing shoots at it or paths around it in the meantime. Its figure breaks apart into
debris in the same moment, the way a crumbling block does, so nothing of it is left standing for the
rules to see.

**A battle is run by a server, always.** The rules, the dice and the true state of a fight are in one
piece of code with no screen in it, which checks what each player asks for and tells each what came of
it. Hosting runs it in the host's game, a battle against the computer in the player's own, and a
dedicated server on its own, so there is one set of rules, not one for each.

**Voxels are never sent.** The server sends which blocks broke and the number their wear was worked out
from, and every game wears the same voxels by the same steps, so two screens show the same holes to the
last voxel for a few bytes a shot. How the debris flies is each screen's own.

**Enemy AI only decides.** An AI looks at the fight and names one action at a time — walk here,
shoot that — and the battle carries it out and charges for it. Walking, shooting, reactions
and the camera are the same code for every kind of enemy, so a new enemy type is a new decision
routine and nothing else.

## Layout

```
vcom/                     the Godot project
  Scripts/
    Campaign.gd           what outlives a battle: the rosters, each with its inventory and gold; and the
                          match being played
    Settings.gd           the player's name, window, blood, lamp lights and volumes, saved between launches
    Unit.gd               a unit on the map: walking, shooting, striking and throwing as the battle says
    PlayerSquad.gd        the units put on the map for both sides, and which squad member is selected
    TurnManager.gd        plays what the battle says has happened, in order, to victory or defeat
    Reactions.gd          walks, and the reaction window: slow motion, prompts, reaction fire
    Battle/               the battle itself, with no screen: turns, orders, dice, damage, what breaks,
                          and what each player is told
    Net/                  matches: the server, a player's end of it, the lines between them, and a
                          server that runs on its own
    CameraRig.gd          orbiting tactical camera: the player's moves ease, the game's glide as XCOM 2's
                          do, bringing each enemy into view, following its walks, framing its shots
                          and the reaction view
    InputDevice.gd        which the player is using, the gamepad or the keyboard and mouse
    Combat/               the grid, sight and cover, the fog of war, hit chance, where rounds and grenades
                          go, coins, the tile grid's switch, the gamepad's tile cursor, the time of day and
                          the lamps' lights
    AI/                   enemy AI: the base, the assault AI, and the queries they share
    Level/                combat maps as levels of voxel pieces: the pieces, the voxels they add up
                          to, how those are drawn, what the rules see, and what an editor click does
    Terrain/              destructible terrain: what breaks, how, and what it brings down; the
                          level's voxels and loose models (a crate's boards) worn away voxel by voxel,
                          and the voxels broken off them; glass shattering, and its shards; how every
                          voxel model is drawn and recoloured (VoxelModel and its shaders, glass's
                          among them)
    Blood/                blood: wounds, the spray, and the pools it runs into
    Actions/              the action bar's actions: Move, Shoot, Strike, Overwatch, Reload, Hunker
                          Down, Throw Grenade, Use Medkit
    Audio/                every sound and piece of music: what there is, how loud, and playing it
    Characters/           the rigged voxel figure every unit wears: its rig, animations and how it is baked
    Items/                items: weapons, armor, grenades, and the inventory
    Roster/               characters, factions, rosters and saving them
    UI/                   HUD and menus, built in code rather than scenes, and the gamepad's prompts
      MainMenu/           the main menu's pages
  Resources/              shared resources: weapons and items, characters and their skills, AI,
                          factions and the unit types they hire
    Destruction/          what breaks and how: one resource per breakable kind of block
  Blocks/                 the level's pieces: their .vox models, and Pieces.tres, every kind and brush
  Audio/                  the sound files, all public domain; Docs/SOUND.md says where each is from
  Levels/                 each combat map's pieces, as the level editor leaves them
  addons/level_editor/    the level editor, a plugin for Godot's own editor
  Scenes/
    MainMenu.tscn         what the game opens on
    TestMap.tscn          the battle: a field and a house in a ring of forest
    DedicatedServer.tscn  a server with nobody playing on it
    LineOfSightTest.tscn  harness for the sight and shot rules
    Character_Bigger.tscn the figure every unit wears, baked from Characters/Character_Bigger.vox
    Destruct_*.tscn       the pieces a breakable block breaks into
MagicaVoxel/              source .vox art
  Blocks/, Plants/, Items/
                          the crate, the ground, the tree, and what units carry
  Buildings/              the building pieces: a wall, a truss and a roof drawn by hand, and a window
                          made from the wall by make_windows.py
  Lamps/                  the street lamp, drawn whole, and the script that cuts it into the game's
                          three pieces
  Characters/             the figure every unit wears, Character_Bigger.vox, and the first one,
                          BaseCharacter.vox, which it replaced
Icons/                    placeholder icons, black and white, for the UI to draw on; those it uses are
                          copied to vcom/UI/Icons/
Docs/                     each subsystem in full, split out of CLAUDE.md: ammo, blood, the combat
                          camera, destruction, the fog of war, the gamepad, glass and windows, grenades, the HUD,
                          hunkering down, levels, the level editor, lights and the time of day, medkits, menus,
                          multiplayer, the roster, seeing inside buildings, shooting, skills, sound and voxel
                          models
Docs/ANIMATIONS.md        the figure's rig and animations, in full
```

## Credits

Voxel models are imported with [MagicaVoxel Importer with Extensions](vcom/addons/MagicaVoxel_Importer_with_Extensions).

Music is from the [Musopen collection](https://archive.org/details/MusopenCollectionAsFlac), and sounds from
CC0 packs on [OpenGameArt](https://opengameart.org), all public domain: [Docs/SOUND.md](Docs/SOUND.md) names
every file's source and maker.

Placeholder icons: nieobie.itch.io/free-icons
