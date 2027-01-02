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

A battle can be played with the mouse alone, the keyboard alone or a gamepad alone.

`Esc` backs out one step at a time: a path being previewed, then the action that is up, back to **Move**, then
Move itself. Only once there is nothing left to back out of does it open the pause menu, and pressed again it
closes it.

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
| Write lore | On a roster's Lore tab, or a character's Lore page: click the box, or press `↓` from the tabs, and write, as in any text box (`Ctrl+C` / `Ctrl+V`, `Ctrl+Z` and the rest). It is saved as you write. `Esc`, or `↑` from its very beginning, goes back to the tabs, and `Tab` moves on. During a battle a character's can only be read, on the pause menu's Roster tab: `↑` / `↓`, `PageUp` / `PageDown`, `Home` / `End` or the mouse wheel scroll it |
| Recolor a roster or a character | **Recolor Roster** along the bottom of the Characters tab, or **Recolor** on a character's Details page. Click a color, or a group's name for all its shades at once; drag the sliders, or type a code such as `#2C563A`. With the keyboard, the arrow keys go about the colors and `Enter` goes on to the sliders, which `←` / `→` move; `Esc` goes back to the colors, and again to the roster. Drag the model to turn it (`←` / `→` while it has the keyboard); `<` and `>` under it show the faction's other models |
| Turn the model on a Details or Recolor page | Drag it, or, once the keyboard has moved on to it, `←` / `→` |
| Start a match another player has joined, or turn them away | **Start Battle** and **Turn Them Away** on the host's page, or, on a server nobody plays on, the page of whoever joined first. **Back** calls the match off |
| Rename or dismiss a character, rename or delete a roster | The buttons along the bottom of the roster's Characters tab. Dismissing and deleting ask first, and cannot be undone |
| Choose who fights | Before a match, with more than six on the roster or anybody on it hurt: double-click a character, or press `Enter` / `Space` on one, to tick or untick them |
| Hire, buy or sell | On a roster's Hire and Shop tabs, select who or what, then hold the button at the bottom for 2 seconds, with the mouse or `Enter` / `Space`. A double-click, or `Enter` / `Space`, on an item or a character moves the keyboard to that button |
| Learn a skill | On the Roster's Skills page, hold an available skill (its edge lit) for 2 seconds, with the mouse or `Enter` / `Space`: it fills round like a clock face, from the top. It costs a skill point, and cannot be done during a battle. One per press. A skill with rings round it can be taken again, once for each ring: hold it again and the next ring out fills round the same way, for another skill point |
| Choose a class | On the Roster's Skills page, under Main Class or Multi-Class, click one, or move the keyboard to it and press `Enter` / `Space`. **Change**, beside the name of a class no skill of which has been learned yet, brings the classes back to choose another, and **Cancel** keeps it. Not during a battle |
| Equip | On the Roster's Equipment page, pick a slot, then double-click an item under it, press `Enter` / `Space` on one, or press **Equip**. **Unequip** puts back what the slot holds. Neither can be done during a battle. A second two-handed weapon cannot be equipped until the first is taken off, but by a [Heavy](#the-heavy) with Giant's Grip; the page says which it is |
| Look up the controls | The pause menu's Controls tab: **Keyboard & Mouse** and **Controller**, opening on whichever is in use. `↓` from the sub-tabs scrolls a page too tall for the window |
| Change how loud anything is | **Settings** on the main menu, or the pause menu's **Sound** tab, during a battle too: drag a slider, or select it and press `←` / `→`. Music, effects, the interface, ambience and voices each have one, under a master volume |
| Turn the close cameras off, or down | **Settings** on the main menu, or the pause menu's System tab, during a battle too. **Targeting Camera** is the view over a squad member's shoulder as they line up an attack, on or off. **Action Cameras** is how many attacks are shown from close to as they happen: **Off**, **Downs Only** (those that down or kill somebody), all of those and a share of the other attacks (**Downs + 25%** or **Downs + 50%**), or **100%** |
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
| Zoom | Mouse wheel. Zoomed far in, the camera sits back by itself for anybody standing too high up to fit on the screen, and comes in again as you look elsewhere |
| Select a squad member | `Tab` / `Shift+Tab`, left-click them, or click their card on the squad panel (bottom left) |
| Choose an action | Press its number, `1` to `9`, `0` for the tenth, `-` for the eleventh, `=` for the twelfth, `Backspace` for the thirteenth and `\` for the fourteenth, or click its icon, on the action bar (bottom middle). Over the bar is what the one up, or the one under the mouse, is called, does and costs, and if it is greyed out, why. Choose it again, or press `Esc`, to go back to **Move**, which is taken up whenever a squad member is selected |
| Point at a tile without the mouse | The arrow keys bring out the tile cursor, a bright square with a marker bobbing over it, on the squad member selected, and step it a tile at a time, for **Move** and **Throw Grenade**. Using the mouse again puts it away |
| Move | Hold right-click to preview the path to the tile under the mouse, and let go to walk it. Let go off the tinted tiles, or press `Esc` while holding, to call it off. With the arrow keys, the path to the tile cursor is shown as it moves, and `Enter` / `Space` walks it |
| Shoot / Strike | The view goes over the squad member's shoulder. `Tab` / `Shift+Tab` go from target to target, or click one, or its head in the row at the bottom right. Fire or strike with `Enter` / `Space`, the button under the target's name, or a click on the target lined up or on its head. Right-click or `Esc` goes back. The cursor turns to a hand over a target. With the Scout's **Charge** a strike is lined up from above: point at a tile beside the target to strike from there, and click it, or strike as usual |
| Ask allies to shoot too | With a [Freeman's](#the-freemen) **Assist**, while a shot is lined up: `R` goes from one choice of who joins in to the next, then nobody. Or click them at the bottom of the panel, in the order they are to fire. Their odds are beside their names |
| Skip the close view of an attack | Any key or mouse button, while an attack is shown from close to |
| Overwatch | `Enter` / `Space`, or the button over the action bar, goes on overwatch, for every action the squad member has left |
| Hunker Down | `Enter` / `Space`, or the button over the action bar, hunkers down behind cover, for one action. Only in cover; moving afterwards ends it |
| Aim | With a Sharpshooter's **Aim**: `Enter` / `Space`, or the button over the action bar, takes aim, for one action. Moving afterwards ends it |
| Unleash | With a Heavy's **Unleash**: lined up and fired as **Shoot** is, and it goes on until the magazine is empty, for three actions |
| All Out Attack | With a Heavy's **All Out Attack**: `Enter` / `Space`, or the button over the action bar, goes all out, for one action |
| Reload | `Enter` / `Space`, or the button over the action bar, loads a fresh magazine, for one action (the gun's Reload). Greyed out while the magazine is full. The rounds left show in the bottom-right corner |
| Throw Grenade | Point at a tile to see the arc and the blast. Click it (left or right button), or press `Enter` / `Space`, to throw. A left click on a squad member still selects them |
| Mark | With a Support's **Mark**: `Tab` / `Shift+Tab` go from one enemy they could shoot at to the next, or click one, or its head in the row at the bottom right. Mark them with `Enter` / `Space`, or a click on the one lined up, on its head or on the tick beside what the mark gives |
| Lend a Hand / Name the Debt | As **Mark**: `Tab` / `Shift+Tab` go from one they could be used on to the next, or click one, and `Enter` / `Space`, a click on the one lined up or on the tick goes ahead. The tiles in reach are tinted. Lend a Hand is an [Infantry's](#the-freemen), and picks an ally; Name the Debt is a [dwarf's](#the-dwarven-guilds), and picks an enemy |
| Inspire | With a [Freeknight's](#the-freemen) **Inspire**: `Enter` / `Space`, or the button over the action bar. The allies it would reach are marked |
| Devotion | With a [Dark One's](#the-dark-ones) **Devotion**: those they have learned are listed over the action bar. `Tab` / `Shift+Tab` go from one to the next, or click one, and `Enter` / `Space`, the button or a second click takes it up |
| Stabilize | Only on the action bar while an ally who is [down](#going-down-and-dying) lies next to the squad member. `Tab` / `Shift+Tab` cycle them, or click one (left or right button) to line them up. Get them up with `Enter` / `Space`, by clicking the one lined up, or by clicking the tick beside them |
| Use Medkit | `Tab` / `Shift+Tab` cycle the wounded and downed allies next to the squad member (or in reach, with a Support's **Long Toss**), then the squad member themselves if wounded, or click another (left or right button) to line them up. Heal with `Enter` / `Space`, by clicking the one lined up, or by clicking the tick beside what they would gain. A left click on one of them heals or lines them up rather than selecting them. The cursor turns to a hand over them. The button's corner counts the uses the squad member can draw on where they stand: their own, and those of the squad members beside them with a Medkit |
| See Additional Info on anyone | Point at a squad member, on the map or on their card, or at an enemy, and press `F`: their stats, equipment and skills. `F`, `Esc` or **Close** closes it (see [Additional Info](#additional-info)) |
| React | During a reaction window, `1`–`6`, or a click on their odds, fires the squad member with that number beside them (their place on the squad panel), or has them strike, and `0`, or a click on **Continue**, lets the move carry on. There are 5 seconds to choose, counted down at the top of the screen. When a hit is about to land on someone with a [shield](#shields), or who can [parry](#the-scout), the same keys raise it, or parry, and `0` takes the hit. When an enemy is about to act in sight of a [Sharpshooter](#the-sharpshooter) with **Hair Trigger** on overwatch, they fire first, and `0`, or a click on **Hold fire**, lets the enemy go ahead. Someone who could do either of two things has a second key for the second: `7`, `8`, `9`, `-`, `=` or `Backspace`, as shown beside them. A [Guildgunner](#the-dwarven-guilds) with **Second Barrel** is asked the same way whether to shoot again after a miss |
| End the turn early | Hold `Shift` for a second, or hold **End Turn** in the top-right corner. Letting go calls it off, and with `Shift` so does pressing any other key |
| Show or hide the tile grid | `G`, or **Tile Grid** on the pause menu's System tab: faint lines along the edges of the ground's tiles. Off until turned on |
| See inside a building | On a map with floors, a stack of sheets halfway down the left edge: click a sheet, or press `PageUp` / `PageDown` to go up or down a floor. The top sheet shows everything; a floor under it hides every wall, gable and roof at that height and above, and whatever stands on them, units included. Only the view changes: the hidden units still see, shoot and can be shot |
| Open the pause menu | `Esc`, with no action up |

While Shoot, Strike or Use Medkit is up, `Tab` cycles targets rather than squad members. During the enemies'
turn only the camera, the reactions, Additional Info with the mouse and the pause menu answer. The camera moves itself then: to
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
| Choose a class, or change it | `A` on the class, or on **Change** |
| Learn a skill, hire, buy or sell | Hold `A` on it, or on its button, for 2 seconds |
| Type a name or a host's address | `A` on its box opens a keyboard on the screen, which opens by itself when a name is asked for. D-pad or left stick moves over the keys and `A` types; `X` deletes, `Y` is a space, `L3` is Shift, `LB` / `RB` move the caret. `Menu` is Done, and accepts what was typed; `B` closes the keyboard |
| Write lore | `A` on its box opens the same keyboard, with a key for a new line, `RT`. The right stick moves the caret too, up and down as well, and with Shift the row of digits has `! ? " : ; ( ) & / *`. `Menu` or `B` closes it, what was written kept. Without the keyboard, up / down scroll the text |
| Recolor a roster or a character | `A` on a color, or on a group's name, goes on to its sliders; left / right move one, and `B` goes back to the colors. The right stick turns the model, and `LT` / `RT` show the faction's others |
| Turn the model on a character's Details page | The right stick |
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
| Choose an action | D-pad left / right, through the actions the squad member can take now. `B` goes back to **Move** |
| Move | The path to the cursor is shown as it moves; `A` walks it |
| Shoot / Strike | The view goes over the squad member's shoulder. `LB` / `RB` go from target to target, `A` fires or strikes, as the button under the target's name says, and `B` goes back. With the Scout's **Charge** a strike is lined up from above: move the cursor on to a tile beside the target to strike from there |
| Skip the close view of an attack | Any button, while an attack is shown from close to |
| Ask allies to shoot too | With a Freeman's **Assist**, while a shot is lined up: `X` goes from one choice of who joins in to the next, then nobody |
| Overwatch / Hunker Down / Aim / All Out Attack / Inspire / Reload | `A` |
| Devotion | `LB` / `RB` go from one to the next, and `A` takes it up |
| Throw Grenade | The arc and the blast follow the cursor; `A` throws |
| Mark / Name the Debt / Lend a Hand | `LB` / `RB` go from one they could be used on to the next, the cursor going with them, or put the cursor on one. `A` goes ahead |
| Stabilize | `LB` / `RB` cycle the allies who are [down](#going-down-and-dying) next to the squad member, or put the cursor on one. `A` gets them up |
| Use Medkit | `LB` / `RB` cycle the wounded and downed allies next to the squad member (or in reach, with a Support's **Long Toss**), and the squad member themselves if wounded, the cursor going with them, or put the cursor on one. `A` heals |
| See Additional Info on anyone | `Y`, with the cursor on them. `LB` / `RB` change tab, d-pad down scrolls or goes into the skill trees, and `Y`, `B` or `Menu` closes it |
| React | In a reaction window, one squad member's odds have an `A` beside them: `LB` / `RB` pick another, `A` fires or strikes, or raises their shield or parries, `B` lets the move or the enemy's action carry on, or takes the hit. There are 5 seconds to choose |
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
- **Host Match**: choose a roster, and who goes if it has more than six, or anybody on it is hurt. The page shows this computer's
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

A roster opens on four tabs. **Characters** shows everyone on it, with their portraits, and their model (holding what they have equipped), details, equipment and
skills. There you can rename or dismiss a character, and rename, [recolor](#recoloring) or delete the roster; someone
dismissed leaves their gear behind, but what they cost is not paid back. **Hire** takes on any of the faction's four [unit types](#factions),
each at its own price, as often as you like. **Shop** sells every item without
running out, and buys yours for half its price. A new hire carries nothing, so buy them a gun and
equip it. **Lore** is for the roster's story: a box to write as much of it as you like. Each character has
one of their own, the last of their pages on the Characters tab. A character's lore goes with them when they die or are
dismissed, and nobody you play against is sent any of it. Everything is saved as you do it.

An exported game keeps its rosters and settings in `save`, a hidden folder beside its `.exe`, so every copy of the
game on a PC has its own. Copying the game's whole folder copies its saves too; delete `save` from the copy to start
it afresh. Put it somewhere it can write, not in Program Files. Run from Godot, they are in Godot's `user://` folder.

#### Recoloring

**Recolor Roster** lists every color your faction's models are drawn in, once each: the cloth's three shades, the
steel's five and so on. Change one and everybody who wears it has it, those you have yet to hire too. Choose a group by its name
and all its shades change together, as light and dark beside each other as they were. The model beside them wears
it as you choose, and you can look at each of the faction's four.

**Recolor**, on a character's Details page, does the same for them alone, with the colors on their own model. They start from the
roster's, and go on following it in every color you have not changed there.

A corner turned down marks a color you have changed. **Reset This Color** puts one back and **Reset All** the lot; for a
character, **Use Roster Color** and **Use All Roster Colors** go back to the roster's. Any color goes, though
blood shows poorly on red. Their portraits, in the menus and in battle, change with them; the color behind each, which tells two of a kind apart,
and whatever they carry stay as they are. Whoever you play against sees your units
in your colors.

### Playing another player

One player hosts and the other joins at their address, such as `192.168.1.20`. On one home network that
is all there is to it, though Windows may ask the host whether to let the game through its firewall.
Across the internet the host has a little to set up first: see
[Playing over the internet](#playing-over-the-internet).

- **Both squads fight for keeps**, any size against any other: deaths, wounds, coins, experience
  and a win's gold all stay with the roster, and each loss is saved as it happens.
- **Who starts, and at which end, is drawn by lot.** A turn lasts two minutes, its last 30 seconds
  counted down at the top of the screen, and ends when they are up. The clock stops while anything
  plays out.
- **It is fought in the [fog of war](#fog-of-war)** unless the host turns it off. Whoever joins is told which
  while they wait.
- **The other player's soldiers** are in their own colours, with words over anyone who is on overwatch,
  hunkered down and the like. [Additional Info](#additional-info) shows the rest: their stats,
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

You take up to six characters into a battle. Every battle is fought on a map put together for it: a **plot**, 44 tiles by 60 and walled in by
forest, with eight **parcels** set in it, all drawn at random, and some turned round or mirrored. The plots are a tidy village, its corridors lined with
street lamps and low walls, and an abandoned one, its corridors overgrown and littered with crates. The parcels are a large house, two small
houses with a garden, and a hill with crates and trees on it.

Your squad starts at one end, and the other at the far end: another player's, or as many of the computer's units as you brought, and
never fewer than four, of a faction drawn at random. It ends when nobody on one side is left standing, **Victory**
or **Defeat**, and then a battle report before the main menu: what each character took, dealt, downed
and earned, who died and who is dying, and the gold it brought in. Forfeiting it, or closing the game, counts as a loss.

What happens to a character in battle stays with them. Losing all their health puts them [down](#going-down-and-dying), and only somebody
left dying too long is dead: a death takes
them off the roster and puts their gear back in the inventory (what they are seen to drop on the
battlefield is only for show). After every battle, won, lost or forfeited, everyone on the roster gets back half their HP (rounded up), whether they fought in it or not:
the rest of their wounds go with them into the next. Grenades and Medkits are never lost by being used. A victory earns the roster 25 gold, plus a gold for every coin still lying on
the field (see [Coins](#coins)), plus whatever gold the skills of those still standing find, called over each one's
head as "+5 Gold". A defeat or a draw still earns 10. Forfeiting earns none of these. [Freemen](#the-freemen) can earn gold for enemies they down too, there and then.

Characters earn experience, and every 100 becomes a skill point (the rest carries over), shown on the
Skills tab as "Skills (1)". These are all the ways to earn it:

| | Experience |
|---|---|
| Hitting an enemy with a shot, a reaction or a strike, even one their armor stops | 1 |
| Downing an enemy, or killing one outright, with a shot, a strike or a grenade, for each one | 10, the hit's 1 included. Once a battle for each enemy: downed again, they are worth the 1 of any hit |
| Using an item: throwing a grenade, or healing with a Medkit, whoever's Medkit it was | 1 |
| Still standing at the end of a battle, won, lost or drawn, but not forfeited | 50 |

So a shot that downs an enemy earns 10, and a grenade that downs two earns 21: 1 for the throw and 10 for each. A grenade's blast is no hit
of its own: one that only hurts earns the 1 for being thrown. Downing one's own side earns nothing, nor does stabilizing. It is
earned there and then, and kept however the battle goes, by whoever is not dead by the end of it.

That tab lays out a skill tree for the character's [faction](#factions), their unit type, their Main Class and
their Multi-Class, each headed by its name. A skill point learns any skill once every skill linked above it is
learned (see [Menus](#menus)). Some skills can be taken more than once, up to four more times, a
skill point each: such a skill has a ring round it for every further time, lit from the innermost
out as it is taken, and taking it once is enough to open the skills below it. What a skill gives, it
gives from the moment it is learned: a bonus to a stat shows on the Details page at once, and goes
into the next battle.

Equipment, classes and skills hold still during a battle: they are changed from Roster Management.

A character has no class until you choose one, from **Scout**, **Support**, **Sharpshooter** and **Heavy**. Their
Main Class can be changed as often as you like until they learn a skill of it, and is theirs for good after that. The
same skill opens their Multi-Class, a second and different class, which can likewise be changed until they learn a skill
of that. What each can learn is below: the [Scout](#the-scout), the [Support](#the-support), the [Sharpshooter](#the-sharpshooter) and
the [Heavy](#the-heavy).

Their faction's tree and their unit type's come with them, and are a single path each: see [Factions](#factions), next.

### Going down and dying

**Nobody dies of losing all their health.** They go **down**: chunks are knocked off them, and they collapse on their tile. Someone has to get
to them before it is too late. The same goes for both sides, and for the computer's units.

- **Dying** is how near somebody is to dead, out of 5: one more each time they go down, and one more each time their side's turn starts with them
  down. Past 5 they die, for good, and break apart where they lie. So whoever goes down for the first time has four of their side's turns to be reached in.
  Whoever is at 5 and goes down again dies there and then.
- **While down** they do nothing, see nothing and cannot be hurt any more: no shot, strike or blast touches them. Anyone can walk over them, but not
  stop on their tile. If the ground goes from under them, they fall with it.
- **Stabilize** is every unit's action, there on the action bar only while an ally who is down lies next to them (as a strike reaches). For one action it gets them
  up with **1 HP**. Nothing is rolled.
- **[Medkits](#medkits)** get them up as well, with as much health as they heal: from further off with **Long Toss**. An ally next to them can use the Medkits they are
  lying on, too.
- **Back up**, with every chunk in place again, they have one action that turn if it is their side's, and no reactions until their next. What
  they were doing as they fell (overwatch, taking aim, a raised shield) is over, and so are marks on them and being stunned. Grudge Marks and their Devotion stay.
- **Dying stays with them**, through that battle and into the next ones, until they have all their HP back: from a Medkit, or from the half everyone gets back
  after a battle. A row of red pips shows it, over them while they are down, on their card and by their name on the roster.
- **Weakened** is anybody who goes *into* a battle dying: -15 Aim, Melee Accuracy and Evasion (none of them under 0) until it is over, even if they are healed. So leave
  them at home for one, if you can: whoever stays there heals as well.
- **Downing an enemy counts as killing them** for everything that asks: experience, gold and skills.

The computer's units go down by the same rules, and help each other up.

### Factions

A roster is drawn from one of three factions. Each has a skill tree everyone in it shares and four unit types, each with a tree of its own.
These are what a new hire starts with:

| | HP | Defense | Move | Aim | Melee Accuracy | Strength | Evasion | Actions | Gold |
|---|---|---|---|---|---|---|---|---|---|
| **[Freemen](#the-freemen)** | | | | | | | | | |
| Infantry | 14 | 0 | 4 | 65 | 65 | 0 | 0 | 3 | 15 |
| Raider | 15 | 0 | 4 | 75 | 75 | 0 | 10 | 3 | 20 |
| Marksman | 15 | 0 | 4 | 85 | 65 | 0 | 0 | 3 | 20 |
| Freeknight | 20 | 0 | 4 | 90 | 90 | 0 | 10 | 3 | 30 |
| **[Dwarven Guilds](#the-dwarven-guilds)** | | | | | | | | | |
| Initiate | 17 | 0 | 3 | 65 | 65 | 0 | 0 | 3 | 15 |
| Guildgunner | 18 | 0 | 3 | 80 | 70 | 1 | 0 | 3 | 20 |
| Breaker | 18 | 0 | 3 | 70 | 85 | 2 | 0 | 3 | 20 |
| Guardian | 24 | 2 | 3 | 65 | 65 | 1 | 0 | 3 | 30 |
| **[Dark Ones](#the-dark-ones)** | | | | | | | | | |
| Cultist | 6 | 0 | 4 | 50 | 50 | 0 | 0 | 2 | 10 |
| Legionnaire | 15 | 0 | 4 | 75 | 75 | 1 | 0 | 3 | 20 |
| Chosen | 20 | 0 | 4 | 75 | 75 | 1 | 0 | 3 | 20 |
| Lord | 22 | 1 | 4 | 85 | 90 | 2 | 0 | 3 | 35 |

In all of their skills:

- **An ally** is anyone else on the same side, never the character themself. **Next to** is any of the eight tiles around, up to a level up or down.
- **Can see** means with their own eyes: a clear line from them, whatever the rest of the squad sees. A skill that reaches **any distance** still needs that.
- **Two who could give the same thing never add up**: the better of the two counts.
- Skills in a tree are learned from the top down, each opening the next.

### The Freemen

None of them is much alone. They shoot together, stand together and get paid for it.

| | Skill | Times | What it gives |
|---|---|---|---|
| Everyone | **Unmatched Greed** | 3 | Coins the character walks on are worth 2 gold; then every enemy they down pays 2 gold, once each a battle; then 5 gold after every battle they are still standing at the end of |
| | **Assist** | 3 | When the character shoots, an ally they can see within 4 tiles can shoot the same target too, for a reaction, at −15 to hit; then without the −15; then sure to hit |
| | **Carrying Voice** | 4 | Allies can assist from 8 tiles; then 12; then 16; then any distance |
| | **Concentrated Fire** | 4 | Allies who assist do +1 damage; then +2; then +3; then +4 |
| Infantry | **Rifle Drill** | 1 | +5 Aim |
| | **Bayonet Drill** | 1 | +5 Melee Accuracy |
| | **Shoulder to Shoulder** | 2 | +10 Evasion next to an ally; then +20 |
| | **Lend a Hand** | 4 | A new action, **Lend a Hand**: give one of their actions to an ally they can see within 4 tiles; then 8; then 12; then 16 |
| Raider | **Head Start** | 3 | +1 Move on the first move of each turn; then +2; then +3 |
| | **Hard to Pin** | 4 | +5 Evasion; then +10; then +15; then +20 |
| | **Gang Up** | 4 | For each ally next to the enemy they strike, +15 Melee Accuracy and +1 Strength; then +30 and +2; then +45 and +3; then +60 and +4 |
| | **Pincer** | 2 | +40 Aim against a flanked target that an ally flanks as well; then sure to hit |
| Marksman | **Spotter** | 4 | +5 Aim next to an ally; then +10; then +15; then +20 |
| | **Pincer** | 2 | As the Raider's |
| | **Standing Orders** | 1 | Allies who assist this character spend no reaction, and need none |
| | **Firing Line** | 2 | Two allies can assist one shot; then three |
| Freeknight | **Inspire** | 3 | A new action, **Inspire**: allies they can see within 4 tiles have +2 Aim, Melee Accuracy and Evasion until your next turn; then +5; then +10 |
| | **Rallying Cry** | 4 | Inspire reaches 8 tiles; then 12; then 16; then any distance |
| | **Battle Fervor** | 3 | Inspired allies also have +1 Strength and +1 damage with guns; then +2; then +3 |
| | **Second Wind** | 4 | Inspire heals 1 HP; then 2; then 3; then 5 |

- **Assist** is chosen while you line up a **Shoot**, never for Unleash or a reaction. The character's shot comes first, then their allies', one after another.
  Each ally fires the gun in their hands, needs a clear shot of their own, and does not have to be on overwatch. **Their reaction and their round are spent even if the target is already down.**
  How far, how well and how hard they shoot goes by the skills of whoever asked; the ally needs none.
- **Lend a Hand** only fills an ally up again, never above the actions they have in a turn, and they can use it at once.
- **Inspire** is once a turn, and never helps the Freeknight who does it, though another can inspire them. An ally inspired twice has the better of the two, the healing too.
- **Pincer** goes by [flanking](#line-of-sight-and-cover) as it is for everyone: the target is in cover, and that cover faces neither the character nor the ally. The
  ally needs only a clear line, not a gun.

### The Dwarven Guilds

They forget nothing. Whoever wrongs one of them is written down, for all of them to settle.

**Grudge Marks** are held against an enemy by the whole squad until the battle ends, and there is no limit to them. The number beside an enemy's health says how
many they have. They do nothing by themselves: the dwarves' skills count them.

| | Skill | Times | What it gives |
|---|---|---|---|
| Everyone | **Stoneblood** | 4 | +1 HP; then +2; then +3; then +1 Defense as well |
| | **Long Memory** | 1 | An enemy who lands a critical hit on the character gets a Grudge Mark |
| | **Every Slight** | 1 | An enemy who lands any hit on them gets a Grudge Mark |
| | **Name the Debt** | 4 | A new action, **Name the Debt**: give an enemy they can see within 4 tiles a Grudge Mark; then 8; then 12; then 16 |
| Initiate | **Eager Apprentice** | 1 | +1 Move on the first move of each turn |
| | **Settle the Score** | 1 | +1 Strength against enemies with Grudge Marks |
| | **Grudge-Hardened** | 1 | Attacks by enemies with Grudge Marks have 1 less Armor Piercing against the character |
| | **Unbowed** | 1 | +1 Defense against enemies with Grudge Marks |
| Guildgunner | **Ledger Sights** | 4 | +1 Aim for each Grudge Mark on the target; then +2; then +3; then +4 |
| | **Paid in Lead** | 3 | +1 damage with guns against enemies with Grudge Marks; then +2; then +3 |
| | **Double Entry** | 1 | Critical hits on enemies with Grudge Marks do double damage, not half as much again |
| | **Second Barrel** | 1 | After missing an enemy with Grudge Marks, a reaction can be spent to shoot at them again |
| Breaker | **Rolling Start** | 2 | +1 Move on the first move of each turn; then +2 |
| | **Mounting Anger** | 4 | +1 Strength for each Grudge Mark on the enemy they strike, up to 1; then 2; then 3; then 4 |
| | **Crack the Shell** | 1 | Strikes at enemies with Grudge Marks shred 1 more Armor, with any melee weapon |
| | **Unburdened** | 1 | Armor takes nothing off the character's Move |
| Guardian | **Master Fitting** | 1 | Armor they wear gives 1 more Armor |
| | **Grudge-Hardened** | 1 | As the Initiate's |
| | **Held Against Them** | 1 | Their raised [shield](#shields) gives 1 more Defense against enemies with Grudge Marks |
| | **Never Lowered** | 1 | Their shield is always raised, for no reaction |

- **An attack gives its marks once it is over**, however many rounds or people it hit each dwarf with: 1 for a hit, 2 for a critical one to a dwarf with both skills. Grenades, grazes and
  hits that armor stops count, and so does one that downs them. They stay on an enemy who goes down.
- **Second Barrel** asks, with the odds of the second shot and 5 seconds to choose. It is at full odds, and costs a reaction and a round. A machine gun
  has to miss with all five.
- **Never Lowered** gives way only to a Heavy's **All Out Attack**, until the next turn.

### The Dark Ones

Each may give themself to something once a battle, and is the better for it. Those who are, are worse to stand near.

**A Devotion** is taken up once a battle, for no actions, and lasts until it ends. A Dark One who has learned several chooses one.

| | Skill | Times | What it gives |
|---|---|---|---|
| Everyone | **Devotion to Blood** | 3 | +1 Strength; then +2; then +3 |
| | **Devotion to Change** | 3 | +1 Move on the first move of each turn; then +2; then +3 |
| | **Devotion to Survival** | 3 | +1 Defense, but no Evasion at all; then +2; then +3 |
| | **Devotion to Perfection** | 3 | +2 Aim and Melee Accuracy; then +5; then +10 |
| Cultist | **Eager** | 1 | +1 Move on the first move of each turn |
| | **Restless** | 1 | +1 Move on every other move |
| | **Twitchy** | 2 | +5 Evasion; then +10 |
| | **Frenzied** | 1 | 3 actions a turn, not 2 |
| Legionnaire | **Blood Rite** | 3 | With Devotion to Blood, +5 Melee Accuracy; then +10; then +15 |
| | **Warped Stride** | 1 | With Devotion to Change, +1 Move on every move |
| | **Hardened Shell** | 1 | With Devotion to Survival, attacks on them have 1 less Armor Piercing |
| | **Flawless Guard** | 1 | With Devotion to Perfection, +1 Defense |
| Chosen | **Sapping Presence** | 1 | With Devotion to Blood, enemies they can see within 4 tiles have no Strength, wherever it comes from |
| | **Dragging Presence** | 1 | With Devotion to Change, every move of those enemies is 1 tile shorter |
| | **Uncanny Survival** | 1 | With Devotion to Survival, they keep their Evasion and have +20 more |
| | **Beyond Perfection** | 1 | With Devotion to Perfection, +5 more Aim and Melee Accuracy |
| Lord | **Fearsome** | 3 | With any Devotion, enemies they can see within 4 tiles have −2 Aim, Melee Accuracy and Evasion; then −5; then −10 |
| | **Long Shadow** | 4 | Fearsome reaches 8 tiles; then 12; then 16; then any distance |
| | **Fed by Pain** | 1 | With any Devotion, +1 Strength for the rest of the battle each time an attack hurts them |
| | **Refuse to Die** | 1 | With any Devotion, the first attack that would down them leaves them on 1 HP |

- **What a Lord or a Chosen does to those near them goes by where everyone is at that moment**: step out of reach or out of sight and it stops. A skull marks whoever is in it, and pointing at the
  Lord or the Chosen shows how far it goes. It never takes Evasion below 0, nor a move below 1 tile.
- **Refuse to Die** holds through the whole of the attack that would have downed them, all five rounds of a machine gun's too. The next can down them.
- A Cultist cannot fire the Heavy Machine Gun, which takes 3 actions, until they are **Frenzied**.

### The Scout

One skill to start with, **Mobility**, and three paths of three from there, each skill opening the one under it:

| | Skill | Times | What it gives |
|---|---|---|---|
| Start | **Mobility** | 4 | +1 Move on the first move of each turn; then +2; then +3; then +1 Move on every move, and +2 more on the first |
| Left | **Elusive** | 2 | +2 Evasion for each enemy the character can see; then +5 |
| | **Lightning Reflexes** | 1 | The first overwatch shot at the character each turn misses. Whoever would fire it is shown 0%, and why |
| | **Hit and Run** | 1 | Every enemy downed on the character's own turn gives a free move |
| Middle | **Flanker** | 4 | +1 damage with guns against flanked targets; then +2; then +3; then +4 |
| | **Target Rich** | 2 | +2 Aim for each enemy the character can see; then +5 |
| | **Opportunist** | 2 | +2% chance of a critical hit with guns for each enemy the character can see; then +5% |
| Right | **Bladestorm** | 1 | A reaction: strike an enemy moving next to the character |
| | **Parry** | 1 | A reaction: ignore a melee hit, and strike back |
| | **Charge** | 1 | A strike comes with a free move first |

- **A move is an action spent walking**, so Mobility's extra tiles are the first action's of a turn.
- **Enemies the character can see** are those with a clear line to them within 20 tiles, by the character's own eyes: what the
  rest of the squad sees does not count.
- **Free moves** show as green arrowheads on the squad member's card. Each is one action's worth of walking, for nothing.
  They are used before actions, and are gone when the turn ends. The tiles they reach are green. A grenade that downs two gives two; one
  downed by a reaction gives none.
- **Bladestorm** needs a melee weapon and an unspent reaction, and nothing else: it is always ready. When an enemy starts from,
  passes or stops on a tile next to the character, a [reaction window](#reactions-and-overwatch) opens with the odds of the strike. A hammer
  that pushes them ends their move.
- **Parry** is offered as a melee hit is about to land, by the same window as raising a shield. The character takes nothing from it
  and strikes whoever made it, at full odds and for no action. The strike back can be parried too, by someone with the skill and a reaction left.
- **Charge** lets a **Strike** be made at any enemy the character could get next to with one move, for the strike's actions alone. The
  tiles to strike from are marked: point at one to choose it. Reactions are made against the move as
  against any other, and if it is cut short out of reach, it has cost one move and no more.

Bladestorm's strike and the strike back do not take the −15 of an overwatch shot.

### The Support

One skill to start with, **Stopping Power**, and three paths of three from there: healing, spotting and overwatch.

| | Skill | Times | What it gives |
|---|---|---|---|
| Start | **Stopping Power** | 4 | Every shot or strike that hits has a 5% chance to [stun](#melee-weapons) whoever it hits; then 10%; then 15%; then 20% |
| Left | **Field Medic** | 4 | Medkits the character carries, or is healed with, heal 1 HP more; then 2; then 3; then 5 |
| | **Well Stocked** | 4 | Each Medkit the character carries, or is healed with, can be used 2 times a battle; then 3; then 4; then 5 |
| | **Long Toss** | 4 | Medkits the character carries, or is healed with, can be used on any ally in sight within 4 tiles; then 8; then 12; then 16 |
| Middle | **Mark** | 4 | A new action, **Mark**: the whole squad attacks the enemy marked at +5 to hit; then +10; then +15; then +20 |
| | **Weak Points** | 4 | The character's marks also give +5% chance of a critical hit; then +10%; then +15%; then +20% |
| | **Tracer Rounds** | 2 | The first enemy the character shoots at each turn is marked; then every enemy they shoot at |
| Right | **Covering Fire** | 3 | Overwatch shots by the character, and by allies within 4 tiles, are at −10 to hit instead of −15; then −5; then no penalty |
| | **Crossfire** | 4 | The same shots do +1 damage; then +2; then +3; then +4 |
| | **Vigilant** | 1 | A second reaction every turn |

- **Stopping Power** is rolled once for the whole attack, however many rounds of a machine gun hit. An axe rolls it for each enemy it
  hits, those it cleaves through included. Grenades never stun.
- **Mark** costs one action and is never rolled. It can be used on any enemy the character could shoot at with a gun they carry, even
  with its magazine empty. The mark lasts until the start of your next turn, so it helps your reactions in the enemy's turn too,
  and helps shots and strikes alike, but not grenades. A violet ring shows who is marked.
- **Two Supports never add up**: of two marks on one enemy, or two characters helping the same overwatch shot, the better counts.
- **Tracer Rounds** marks the enemy as the character fires, hit or miss, so that shot already has the bonus, and the odds you are shown
  count it.
- **Long Toss** needs whoever uses the Medkit to see the ally with their own eyes. The medkit is thrown to them, and is back on its carrier's belt after.
  Drawing on a neighbour's Medkit still takes standing next to that neighbour.
- **Whose medkit skills count:** those of whoever carries the Medkit and of whoever is healed with it. Of each skill the better of the two counts, once.
  So a Support is healed better by anyone's Medkit, and can be healed again with one that is used up for everybody else; but a Support who
  only borrows a neighbour's to heal a third gives it nothing.
- **Vigilant**: going on overwatch holds both reactions, for two shots, at the same enemy or at two. Either can go on raising a
  shield, or on Bladestorm or Parry, instead.

### The Sharpshooter

One skill to start with, **Aim**, and three paths of three from there: high ground, actions and staying low.

| | Skill | Times | What it gives |
|---|---|---|---|
| Start | **Aim** | 3 | A new action, **Aim**: the character's shots are at +10 to hit until they move; then +20; then +30 |
| Left | **High Ground** | 4 | Sniper Rifle only: +1 more to hit for every level the character is above their target; then +2; then +3; then +4 |
| | **Plunging Fire** | 4 | Sniper Rifle only: shots do +1 damage for every 2 levels above the target; then 1 for every level; then 3 for every 2; then 2 for every level |
| | **Keen Eye** | 4 | Shots ignore 5 of the Aim that cover and hunkering down take off; then 10; then 20; then 30 |
| Middle | **Hair Trigger** | 4 | Overwatch can also fire at an enemy about to shoot; then to throw a grenade; then to use a Medkit or stabilize somebody; then to strike |
| | **Clean Kill** | 2 | Every enemy downed on the character's own turn gives back an action; then downing one with a reaction gives that reaction back too |
| | **Quickdraw** | 1 | The first shot each turn costs 1 action less |
| Right | **Low Profile** | 1 | Half cover counts as full cover for the character |
| | **Go to Ground** | 1 | The character hunkers down for free at the end of your turn, if they are in cover and did not attack in it |
| | **Dug In** | 1 | The same, even after attacking |

- **Aim** costs one action and is for guns alone. It lasts, from turn to turn and for reactions too, until the character moves, falls or
  is pushed. A gunsight on their card shows it.
- **High Ground** and **Plunging Fire** work with the Sniper Rifle and no other gun. High Ground adds to the +5 a level everyone
  has with any gun (**Height**, [below](#chance-to-hit)). Neither it nor **Plunging Fire** costs
  anything when shooting uphill. Plunging Fire is worked out from all the levels at once and rounded down.
- **Keen Eye** takes at most what the cover is worth, the 20 for hunkering down behind it included: at 30, half cover does nothing
  and full cover takes off 10, or 10 and 30 with the target hunkered down.
- **Hair Trigger** stops an enemy the character can see and shoot just before they act, and asks whether to
  [fire first](#reactions-and-overwatch). If that downs them, or leaves them unable to go on, their action never happens. It works on
  enemies' reactions as well, on anyone's turn, so two Sharpshooters can answer each other until one side is out of reactions.
- **Clean Kill** works by gun, blade or grenade, and every time an enemy is downed, one who was helped up again too. A character still on overwatch after a reaction
  given back can go on firing for as long as each shot downs somebody and there are rounds left.
- **Quickdraw** counts the first shot with any gun: a Rifle's then costs nothing, a Sniper Rifle's 1 action and a Heavy Machine Gun's 2. One that costs nothing can be taken with no actions left, and your turn does not end by itself
  while somebody has one to take. Going on overwatch gives it up.
- **Go to Ground** and **Dug In** count a shot, a strike or a thrown grenade as attacking.

### The Heavy

One skill to start with, **Strong Arm**, and three paths of three from there: staying up, firepower and brute force.

| | Skill | Times | What it gives |
|---|---|---|---|
| Start | **Strong Arm** | 4 | Grenades can be thrown 1 tile further; then 2; then 3; then 5 |
| Left | **Vigor** | 4 | +1 HP; then +2; then +3; then +5, in all |
| | **Unburdened** | 1 | Armor takes nothing off the character's Move |
| | **Stalwart** | 2 | +1 Defense; then +2 |
| Middle | **Bandolier** | 2 | Each grenade equipped can be thrown twice a battle; then 3 times |
| | **Firepower** | 4 | +1 damage with grenades; then with the first round of a machine gun's burst too; then with every other two-handed gun too; then +2 with all of them |
| | **Unleash** | 1 | A new action, **Unleash**: once a battle, fire at one enemy until the magazine is empty |
| Right | **Brute Strength** | 4 | +1 Strength; then +2; then +3; then +4 |
| | **All Out Attack** | 1 | A new action, **All Out Attack**: double damage with melee weapons this turn, and no protection at all until the next |
| | **Giant's Grip** | 2 | The character can carry two two-handed melee weapons; then any two two-handed weapons, guns included |

- **Firepower** never adds up: a machine gun is two-handed as well, and still gets +1, or +2 at the last. The
  Pistol, the one gun for one hand, gets nothing.
- **Unleash** can be taken once a battle, with one gun or the other. It costs 3 actions whatever the gun, and needs at least a round in it. All its shots are at the odds you are shown: five from a full Rifle, seven from a Pistol,
  three bursts of five from a Heavy Machine Gun. **Each shot is an attack of its own**: each may be critical, stun, be met with a [shield](#shields), or be
  [fired first at](#reactions-and-overwatch) by an enemy Sharpshooter. If the target goes down, the rest of the magazine goes past where they stood all the same. Only when the target
  is still up and can no longer be seen does the character stop, and keep the rounds left.
- **All Out Attack** costs one action and needs a melee weapon. Until your turn ends the character's strikes do twice the damage, Strength and the weapon's rules included, before
  the target's Armor and Defense. Until your next turn starts they have no Armor, Defense or Evasion, every shot finds them in the open whatever they stand behind, and they can neither raise a
  shield nor hunker down, with a Tower Shield either. If they were hunkered down they get up. A red badge on their card shows it. The double damage is for your own turn, so a
  Bladestorm on the enemy's does the usual.

## Combat rules

### How an attack is shown

As in XCOM 2, lining up a **Shoot** or a **Strike** takes the view over the squad member's shoulder. If the shot has
to be taken from beside their cover, they step out to it as you aim. At the bottom are the chance to hit and
everything it is made of, the damage, what adds to it and what the target's Armor and Defense take off it, what a
critical hit would do, and how much health a plain one would leave, or that it downs them (or kills, for one who is at 5 of dying already). The target's name and health are over their head. At the bottom right is a head for each
enemy you could attack, with the odds on it, there while you are only looking about as well.

**Every attack that downs or kills somebody, and 25% of the others, is shown from close to as it happens**: shots, strikes, grenades,
reaction shots, and what the enemy does to you. Those and reaction shots are shown in slow motion. Any key skips it.
Whether an attack is shown so from the start says nothing of how it will go. Both cameras can be turned off, and
the second turned down to the first sort only, or up to 50% or 100% (see [Menus](#menus)).

Where a wall, a roof or somebody would be in the way, the view takes another angle, and with none that shows it
clearly stays above. Squad mates close by are faded. In the fog of war, the distance is lost in haze from close to.

From above, a soldier's health is over their head only once they have lost some, or while you point at them. None of
this changes the rules, or gives anyone more time.

### Actions and gear

Which actions a squad member has depends on what they have equipped. Everyone can **Move**,
**Hunker Down** and **Stabilize** an ally who is [down](#going-down-and-dying) beside them, and some skills bring an action of their own. **Shoot**, **Overwatch** and **Reload** need a gun (see [Guns](#guns)) in a weapon slot. **Strike**
needs a [melee weapon](#melee-weapons) in a weapon slot, and is greyed out until an enemy stands next
to the squad member. A [shield](#shields) goes in a weapon slot too, and gives a reaction, Raise Shield. Every gun but the Pistol, and the Greatsword, the Great Axe and the Great Hammer, are **two-handed**: a squad member
can carry only one two-handed weapon, with a one-handed weapon or a shield beside it, unless they are a [Heavy](#the-heavy) with **Giant's Grip**. A squad member with neither gun nor melee weapon can only move, hunker down and stabilize. **Throw Grenade**
needs a grenade (the Frag Grenade) in an item slot. Each can be thrown once a battle, and is back for the next. **Use Medkit** needs a Medkit in an item slot, or
a squad member with a Medkit use left standing next to them (it comes and goes as they move). It is
greyed out until the squad member is wounded or a wounded or downed ally is next to them, and once there is
no Medkit use left to draw on, theirs or a neighbour's (see [Medkits](#medkits)).

What a squad member carries shows on them: the gun in their hands, a sword, axe or hammer slung across their back
(drawn when they line up a Strike), and their grenades on their belt until thrown, with any medkits
beside them. While you line up a
shot they turn to the target with their gun raised, and they run, hop up and down ledges, kneel behind
half cover and press up to full cover, facing the nearest enemy. A unit that a shot can only see
where it leans out of its cover (see [Line of sight and cover](#line-of-sight-and-cover)) is seen
doing it: it steps to the end of its cover and leans out round it, looking at whoever is aiming,
from the moment it is targeted until the shot is over. Whoever goes [down](#going-down-and-dying) loses a tenth of
themselves in chunks and slumps on their tile, and the chunks fly back as they are helped up. Whoever dies, squad member or enemy,
breaks apart where they stand or lie into a heap of chunks in their colour, knocked the way the killing blow
went: back from a shot, along a weapon's swing, outward from a grenade. What they carried drops whole
beside them, and later shots and grenades wear it away like a crate's boards. It all stays for the
rest of the fight, and a grenade throws it about. None of it changes the rules: a shot, strike or throw
is settled exactly as below, the moment the gun fires, the blade lands or the grenade leaves the hand.

### Additional Info

Pointing at anyone in a battle, friend or enemy, offers **Additional Info** (`F`, or `Y` on a gamepad). It
shows what each of their stats is and does, what is in each of their equipment slots and what the battle
has left of it, their skill trees, what they have left this turn and have done this battle, and their
experience. It shows all of that for another player's soldiers as it does for your own; the computer's
units have no skills or experience. Whatever faction skills have going on with them is there in words too: that they are
inspired, their Devotion, the Grudge Marks against them, whose presence they are in. It pauses a battle against the computer.

### Action points

Every unit gets **3 actions** a turn, but for a [Cultist](#the-dark-ones), who starts out with 2. Moving costs one action per `move_range` tiles of path (4, or 3 for a dwarf),
so a long walk can cost two or three. Heavy [armor](#armor) makes them shorter. Striking, throwing a grenade, using a medkit and hunkering down cost
one each. Shooting and reloading cost what the gun says ([Guns](#guns)): one each for the Rifle, whose second shot in a turn takes two. The player's turn ends when every member has spent their budget, or early by
holding `Shift` or **End Turn**. Marking an enemy, with a [Support's](#the-support) **Mark**, costs one, and so do a [Sharpshooter's](#the-sharpshooter) **Aim** and a [Heavy's](#the-heavy) **All Out Attack**. A Heavy's **Unleash** costs three. An Infantry's **Lend a Hand**, a Freeknight's **Inspire** and a dwarf's **Name the Debt** cost one, and a Dark One's **Devotion** nothing.

### Reactions and overwatch

As in Pathfinder, every unit also gets **one reaction**, shown as the triangle beside its action
circles. Reactions are taken outside the unit's own turn, in answer to something another unit does,
and the unit gets its reaction back at the start of its turn. A [Support](#the-support) with **Vigilant** gets two.

**Overwatch** spends all the actions a unit has left and holds its reaction, for a shot at an enemy
moving across the ground it covers: all that the squad sees and it has a clear line to itself (marked in
gold while the action is selected), as far as its gun reaches. It takes at least the actions a shot with that
gun does. The triangle has
a pale rim while it is held, and overwatch ends when it fires (with two reactions, when both are gone) or when the unit's next turn starts.

**Reactions never go off by themselves.** When an enemy moves where squad members on overwatch can
see it, a *reaction window* opens:

- The move drops to **slow motion** (10% speed) and the camera pulls up to an angled top-down view
  of the enemy, the rest of its move and everyone who could fire at it on the way, and holds still
  there while the window is open.
- Beside each of them is a number, `1`–`4`, their place on the squad panel, and the odds of their
  shot. The odds move as the enemy does; the number shown when the key goes down is the one rolled.
- Pressing a number, or clicking the odds, fires that squad member: the enemy freezes while the shot plays
  out, then carries on. Their reaction is spent and their prompt goes, unless they have another.
- Pressing `0`, or clicking **Continue**, lets the move play out at normal speed without firing.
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

A [Scout](#the-scout) with **Bladestorm** may strike an enemy moving next to them in the same window, on overwatch or not.

A [Sharpshooter](#the-sharpshooter) with **Hair Trigger** may also fire at an enemy who is about to shoot, and with more of
it about to throw a grenade, use a Medkit, stabilize somebody or strike. Everything slows down before the enemy acts, the top of the screen says who is about to do
what, and the same keys fire, or hold fire with `0`. There are 5 seconds, as for a move. The shot comes first: if it downs the
enemy, they never act, and nothing is spent for what they did not do.

A reaction shot costs **15 aim** (the **Reaction** term below), for being snapped off at a moving
target. A [Support](#the-support) with **Covering Fire** near whoever shoots makes that less. Without Hair Trigger only walking sets off a window for it; leaning out of cover to shoot does not. A reaction to a move has to
see the enemy on the tile it is crossing: a moving enemy is not leaning out of anything, so the
tiles it could lean out to (see [Leaning out gives you away](#line-of-sight-and-cover)) count for
nothing, in the window and on the ground overwatch marks.

### Hunkering down

**Hunker Down** can only be taken in cover, half or full, on any side of the squad member's tile;
out of cover its button is greyed out, but for whoever carries a [Tower Shield](#shields). It costs **one action**, and the rest of the turn is theirs:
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

A [Sharpshooter](#the-sharpshooter) with **Go to Ground** or **Dug In** hunkers down by themselves, for nothing, as your turn ends.

The enemies' odds count it as yours do, so an enemy with a choice of targets is likely to pick one
who has not hunkered down.

### Guns

| | Damage | Terrain damage | Actions to shoot | Additional Attack Actions | Magazine | Actions to reload | Every 4 tiles | Hands | Price |
|---|---|---|---|---|---|---|---|---|---|
| **Rifle** | 4–6 | 5 | 1 | 1 | 5 | 1 | −5% to hit | 2 | 2 |
| **Pistol** | 1–3 | 2 | 1 | 0 | 7 | 1 | −5% to hit | 1 | 2 |
| **Shotgun** | 7–9 | 10 | 1 | 1 | 5 | 1 | −10% to hit, −2 damage | 2 | 12 |
| **Sniper Rifle** | 7–9 | 10 | 2 | 1 | 5 | 1 | −2% to hit | 2 | 15 |
| **Light Machine Gun** | 3–5, five times | 5 | 2 | 0 | 4 bursts | 2 | −5% to hit, −1 damage | 2 | 15 |
| **Heavy Machine Gun** | 4–6, five times | 10 | 3 | 0 | 3 bursts | 3 | −5% to hit | 2 | 20 |

**Damage is a range**: every round that hits does any number in it, each as likely.

**Additional Attack Actions** are what every attack after the first in a turn costs on top of the first's. The
Rifle's and the Shotgun's first shot takes 1 action and any other 2, so nobody shoots either more than twice a
turn, and the Sniper Rifle's first takes 2 and any other 3; every other gun costs the same each time. The [melee weapons](#melee-weapons) all have them too. Each weapon a squad member carries is
counted for itself, two of the same kind too, so a shot with one makes none with the other cost more. Going on
overwatch still takes only the actions of a first shot, and a reaction costs none and counts for nothing.

**Machine guns fire five rounds a shot**, each rolled on its own. The first has the full chance to hit, the
second 25 percentage points less and the last three 50 less, but none ever has less than **10%**, whatever is
against it. All five are fired even if the target falls to the first of them, a burst takes one shot off the
magazine, and armor and defense come off every round that hits. **Damage that skills add counts for the first round
alone**, whether it hits or not: the rest do what the gun does. While you aim, the odds of the later rounds are listed
under the first's; a reaction shows all five.

**The Shotgun and the Light Machine Gun lose damage with distance**, a step for every full 4 tiles as the
chance to hit does, though a hit never does less than 1 before armor. Where there would be none left, from 16 tiles away for both, the target is **out of
range**: it cannot be lined up, and nobody on overwatch is offered it. Everyone else can shoot as far as the
squad sees.

**A squad member with two guns chooses which to use.** Each gun has its own **Shoot** button, showing a picture
of the gun and the shots left in it, and its own **Overwatch** and **Reload**, with the gun in the corner of the
button. Going from one gun's Shoot to the other's keeps the same target lined up, so their odds and damage are
easily compared. Each gun has its own magazine, two of the same kind too, and changing guns costs nothing. On
overwatch a squad member reacts with the gun they took it up with. The ammo in the bottom-right corner is that of
the gun being used, its picture beside it.

Someone with two different melee weapons has a **Strike** for each in the same way. Two of the same are one Strike,
there being nothing to choose. With a single gun the buttons are the plain ones.

### Melee weapons

| | To hit | Armor Piercing | Damage | Actions, first / later | Critical | Rules | Hands | Price |
|---|---|---|---|---|---|---|---|---|
| **Shortsword** | | 2 | 2–4 | 1 / 2 | 5% | Graze, Puncture 1 | 1 | 4 |
| **Longsword** | +10% | 3 | 3–5 | 1 / 2 | 10% | Graze, Puncture 2 | 1 | 12 |
| **Greatsword** | +25% | 4 | 7–9 | 1 / 3 | 20% | Graze, Puncture 3 | 2 | 30 |
| **Handaxe** | −10% | 1 | 3–5 | 1 / 2 | 5% | Cleave, Shred 1 | 1 | 4 |
| **Battle Axe** | −5% | 2 | 5–7 | 1 / 2 | 10% | Cleave, Shred 2 | 1 | 12 |
| **Great Axe** | | 3 | 11–13 | 1 / 3 | 20% | Cleave, Shred 3 | 2 | 30 |
| **Light Hammer** | −15% | 0 | 4–6 | 1 / 2 | 5% | Push, Blunt 2 | 1 | 4 |
| **Warhammer** | −15% | 0 | 7–9 | 1 / 2 | 10% | Push, Blunt 4 | 1 | 12 |
| **Great Hammer** | −5% | 0 | 11–13 | 1 / 3 | 20% | Push, Blunt 6 | 2 | 30 |

**Actions** are what the first strike of a turn costs, and what each one after it does. Shots and strikes are counted
apart, so a shot never makes a strike cost more. Every one of them takes a single weapon slot, but only a Heavy with Giant's Grip carries two that are
[two-handed](#actions-and-gear).

**Swords** are sure, and at their best against armor:

- **Graze**: a strike that misses still does half its damage.
- **Puncture**: that much more damage to a target wearing armor, if the sword's Armor Piercing equals or exceeds the
  Armor they have left.

**Axes** are for crowds, and for whoever strikes next:

- **Cleave**: a hit also does half its damage to every other enemy next to both you and the target, corners included.
  While you aim, each of them has the damage they would take marked over them.
- **Shred**: a hit takes that much off the target's Armor for the rest of the battle, from the next hit on.

**Hammers** miss more, the Great Hammer least, crush whoever wears no armor, and move people:

- **Push**: a hit knocks the target back a tile, straight away from you, or does **2** more damage if a wall, a crate,
  a ledge up, somebody else or the edge of the map is in the way. They can be knocked off a ledge, or out of cover; it
  ends their hunkering, and the fall does no damage. The tile they would land on is marked while you aim. Nobody gets
  a reaction to somebody being pushed.
- **Blunt**: that much more damage to a target with no armor on, unless they raise a [shield](#shields) against it.
  Someone whose armor has been shredded away is still wearing it.

**Every melee weapon's critical hit stuns**, everyone an axe cleaves through as well: they have **1 action fewer** on their next turn, however many times
they are stunned before it. So may any hit by a [Support](#the-support) with **Stopping Power**. A gold star marks whoever is stunned.

### Shields

| | Raised | Also | Price |
|---|---|---|---|
| **Steel Shield** | +1 Defense | | 40 |
| **Tower Shield** | +2 Defense | Hunker Down anywhere | 100 |

A shield goes in a weapon slot, beside any weapon, and gives its bearer a reaction: **Raise Shield**. When a shot, a
strike or a blast is about to hit them, on anyone's turn, the fight slows to a crawl and you have **5 seconds** to
raise it or take the hit; the prompt says the least and the most you would take either way. A raised shield's Defense comes off that hit and every
other until the end of the turn. It uses up the squad member's reaction, so whoever raises a shield is no longer on
overwatch, and whoever has fired theirs cannot raise one. You are not asked when the hit is sure to down them all the same.

With a **Tower Shield** a squad member can **Hunker Down** anywhere, even out in the open. Behind the planted shield
they are in full cover from every side, hunkered, and cannot be flanked, until they move or their next turn starts.

### Armor

| | Armor | Weight | Tiles for 1, 2 and 3 actions | Price |
|---|---|---|---|---|
| **None** | 0 | | 4, 8, 12 | |
| **Light Armor** | +1 | None | 4, 8, 12 | 10 |
| **Chainmail** | +2 | None | 4, 8, 12 | 25 |
| **Half-Plate** | +3 | −1 tile to every move after the first each turn | 4, 7, 10 | 75 |
| **Full-Plate** | +4 | −1 tile to every move | 3, 6, 9 | 150 |

**Armor comes off the damage of every hit**, shots, strikes and grenades alike, down to nothing. Every round of a
machine gun is a hit of its own. Armor never changes the chance to hit.

**Defense** does the same, and the two add up, but it comes from skills and raised shields. The difference is in what
gets past them: a weapon's **Armor Piercing (AP)** ignores that many points of the target's Armor, and an axe can shred
it away for the rest of the battle, while nothing gets past Defense.

**A move is an action spent walking**, so a walk that costs two actions is two moves, and it makes no difference
whether you walk there in one go or a piece at a time. The first move of a turn is the first action spent walking,
whatever else was done before it. A step out of cover to shoot is no move. The tinted tiles always show how far each
action goes. A character's **Move** has the weight counted: 3 in Full-Plate, and "4, then 3" in Half-Plate.
Skills that add to Move add to that. Armor cannot be seen on a figure, but heavier armor sounds of metal as it is
hit.

### Ammo and reloading

Every gun has a **Magazine**, the shots it holds, and a **Reload**, the actions it takes to load a
fresh one: **5** and **1** for the Rifle, and [Guns](#guns) has the rest. Every shot fired spends one of them, a
reaction shot as much as one on the squad's own turn, hit or miss, and a machine gun's burst is one shot. With the magazine empty, **Shoot** and **Overwatch** are
greyed out and a squad member on overwatch is offered no reaction shot, until they **Reload**, which
is greyed out while the magazine is full and when they have too few actions left for it. Reloading
fills the magazine: there are no spare magazines to count, as in XCOM. Every battle starts with
everyone's magazine full; what is left at the end is not kept.

The shots the selected squad member has left show in the bottom-right corner: a bar for each one
the magazine holds, gold while loaded and hollow once fired, the panel edged in red when it is empty.

A reload plays over whatever the squad member is doing with their legs, so they stay kneeling or
hunkered behind cover: the rifle comes up across the chest, the spent magazine is dropped, and a
fresh one is taken from the belt and slapped home. Every other gun is loaded its own way: shells pushed into
the shotgun, a belt laid in the heavy machine gun. Nothing is called over their head: the reload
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

The computer fields one of each unit type of a [faction](#factions) drawn at random, with that type's stats and no skills. Each
brings one of a few sets of gear for its type, worth about what the type costs to hire: point at one for **Additional Info** to see it.
At most one of them has a shield, a Steel Shield.

Enemies play by the squad's rules, with the same actions at the same costs. They take cover, shoot, strike, throw grenades, reload, hunker down,
go on overwatch, use medkits and help each other up, and they raise shields. How each goes about it is its AI's call: a Marksman keeps its distance, a Breaker comes for you, a Cultist hardly minds being hurt.

- **They only know what they see.** In the [fog of war](#fog-of-war) they go by where your squad was last seen, and search from there. Break contact, come round where nobody
  is looking, or lie in wait for them.
- **They come looking for you** from the first turn, from cover to cover and keeping together.
- **Walking in sight of one on overwatch gets you shot at**, as it does them. Downing it, or going round, is worth a thought.
- **They mind being hurt**, but less the longer nobody has been: no battle ends with both sides waiting.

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
in XCOM. It is seen out there as you aim, and the tile is marked on the map; then it fires, and settles back
into cover. Cover is what makes the lean possible — a unit
caught in the open has nothing to lean out from and fires from where it stands.

**Leaning out gives you away.** As in XCOM 2, a unit can be seen on its own tile *or on any tile it
could lean out to*: the same tiles beside its cover that it would shoot from. So nobody is safe
behind a pillar from someone who can see the ground beside it, and whoever can lean out and shoot
you can be shot back at round the same corner: sight always runs both ways. It only matters when
you cannot be seen where you stand, and it takes nothing off your cover: a unit caught leaning out
from behind full cover is still shot at through full cover, −40. A unit in the open has nowhere to
lean out to and is seen where it stands or not at all. The game shows it: a target your shot only
sees leaning out is drawn leaning out round the end of its cover, standing at full cover and on one
knee at half, while it is in your sights and until the shot is over, and the reticle goes to it there. Your own squad does the same when an enemy takes such a shot at them.

**Any enemy your squad can see can be shot at**, by anyone with a clear line to them, at any range
but a gun's own ([Guns](#guns)): one soldier finds them, another further back fires. It is the distance that makes a long shot a poor one (see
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
Aim + Aiming − Evasion − Cover − Hunkered + Flanking + Height − Distance + Marked − Reaction
```

clamped to 0–100. Every term is whole percentage points, and all of it is measured from **where the
shot is actually taken** — a unit leaning out of cover has its height and distance reckoned from the
tile it leans to — to **the tile the target stands on**, even when the target is only seen where it
leans out: its cover, height and distance are its own tile's.

| Term | Source | Default |
|---|---|---|
| **Aim** | shooter's stat | 50 to 95, by [unit type](#factions) |
| **Aiming** | the shooter has taken [aim](#the-sharpshooter) and not moved since | +10 to +30 |
| **Evasion** | target's stat | 0 or 10 |
| **Cover** | half cover / full cover | −20 / −40 |
| **Hunkered** | the target has hunkered down, and its cover counts against the shot | −20 |
| **Flanking** | target in cover that does not face the shot | +20 |
| **Height** | shooter's stat, per tile of elevation difference | ±5 per tile |
| **Distance** | the gun's, per *full* 4 tiles to the target | −5 per step for the Rifle |
| **Marked** | the target is marked by a [Support](#the-support) of the shooter's side | +5 to +20 |
| **Reaction** | the shot is a reaction, such as overwatch fire; less near a Support with Covering Fire | −15 |

Height tells both ways: shooting uphill costs exactly what shooting down gains. Distance is stepped
rather than continuous, so the number holds still while you shuffle about within a step — 0–3 tiles
is free, 4–7 costs one step, and so on. Nothing else limits how far a shot can be taken from, but for the guns
that lose damage with distance. A machine gun's later rounds take their penalty off this sum
([Guns](#guns)). A [Scout's](#the-scout) Elusive and Target Rich, and a
[Sharpshooter's](#the-sharpshooter) High Ground, Keen Eye and Low Profile, are terms of their own, by those names, and
so is everything a [faction's](#factions) skills add or take off.

**Sure to hit**, as some of the [Freemen's](#the-freemen) shots are, means 100% whatever counts against it. For a machine gun that is the
first round, and the later ones lose their usual share: 75%, then 50%. Only Lightning Reflexes beats it.

The sum itself is beside the odds while you aim, one line per term that mattered.

Every shot that lands deals its weapon's damage (a rifle does 4 to 6 against an Infantry's 14 health), less the
target's **Armor** and **Defense**, down to nothing: a rifle does 3 to 5 to a target in Light Armor, and 2 at most to one
in Full-Plate.

**How much damage a hit does is rolled**, as in XCOM 2. Every weapon has a **Spread**, for now 1 for all of them, grenades
too: a hit does any number from that much under the weapon's damage to that much over it, each as likely. Everyone hit
gets a roll of their own, and so does each round of a machine gun. While you aim you see the least and the most it would
do, whether that downs them, may down them or how much health it leaves, and over the target's head the health it would take pulses,
faintly where only a high roll takes it. Some [guns](#guns) lose damage with distance as well.

**A hit may be a critical one**, which does **half as much damage again** (rounded down) before Armor and Defense come
off it. That is rolled once the shot has hit, **10%** for every gun and for each round of a machine gun, and 5 to 20%
for [melee weapons](#melee-weapons), whose critical hits stun as well. The chance, and what it would do, is with the
damage while you aim. A [mark](#the-support) can make it likelier, for shots and strikes alike. Grenades have no critical hits.

### Melee

**Strike** hits an enemy on one of the eight tiles around the striker, up to a level above or below.
Its chance to hit is the same sum with **Melee Accuracy** (a stat, shown on the Roster's
Details page) in place of Aim, and nothing about the ground counting:

```
Melee Accuracy + the weapon's own bonus or penalty − Evasion + Marked
```

Cover, flanking, height and distance are all worth nothing in melee for now, and a strike is only ever a
reaction with a [Scout's](#the-scout) Bladestorm or Parry. A strike that lands deals its weapon's damage (the Shortsword does 2 to 4)
plus the striker's **Strength** (0 to 2 to begin with, also on the Details page) and whatever its rules add
([Melee weapons](#melee-weapons)); a critical hit does half as much again as all of that; and only then are the
target's Armor, but for what the weapon pierces, and Defense taken off. So a Warhammer does 11 to 13 to a target with no
armor on, and 5 to 7 to one in Chainmail. Strength adds nothing to shots. A [Heavy](#the-heavy) who has gone all out does double all of that, before any critical hit. A strike lands at once, with its damage, **GRAZE**,
**CRITICAL** or **MISS** called over the target, and never touches the terrain.

### Grenades

**Throw Grenade** throws the first grenade a squad member carries (Item 1, then Item 2, then Item 3)
at a tile up to **10 tiles** away across the ground, or up to 15 with a [Heavy's](#the-heavy) Strong Arm, for one action. While it is selected, every tile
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
- **Whether it hits is not rolled.** A grenade always goes off where it is thrown.
- **The blast catches everyone in it**, friend or foe, the thrower included. It is a cube as tall as
  it is wide, centred on the target: the Frag Grenade's is **3×3** tiles across and reaches from the
  floor to head height, so it also catches anyone standing a level up or down. Anyone with any part
  of them inside it takes the grenade's damage (**4 to 6** for the Frag Grenade, rolled for each of them) less their Armor and Defense, as
  from a shot. Walls inside the blast shelter nobody.
- **It breaks every crate in the blast**, blows a crater in the grass and the trees there (see
  [Destructible terrain](#destructible-terrain)), and throws the debris there about. Crates stacked
  above the blast fall, and anyone left standing on nothing drops. Every pane of glass within 3
  tiles of it shatters, walls between or not.
- **Once a battle for each grenade.** A thrown grenade stays equipped and is ready again in the next battle. Two grenades are
  two throws, and with a Heavy's Bandolier each can be thrown two or three times. The button's corner counts the throws left; with none, it is
  greyed out for the rest of the battle.

The throw range is the same for every grenade (`Throwing.RANGE` in
`Scripts/Combat/Throwing.gd`, before any skill); each kind of grenade sets its own blast size and damage.

### Medkits

A **Medkit** is bought in a roster's Shop (see [Rosters and matches](#rosters-and-matches)). Equipped in an item slot, it gives the
squad member **Use Medkit**: for one action, heal themselves, or a wounded or [downed](#going-down-and-dying) ally on one of the
eight tiles around them, up to a level above or below (a strike's reach), by **4 HP**, never above
the most. It is lined up from above, with a green line and reticle to the ally, and the panel over
them shows their health now and after, and the HP they would gain.
Nothing is rolled: it always works. The squad member takes the medkit off their belt and holds it
out, and **+4 HP** (or less, for an ally nearly whole) is called over the ally in green as they mend.
Healing mends the character too, so it lasts after the battle as any wound does. **An ally who is down gets up** with as much health as it heals.

- **Themselves too.** A wounded squad member is on offer to their own medkit, after the allies
  beside them: the reticle and panel sit over them, with no line, and they press the medkit to their
  own middle rather than turn to anyone. Clicking themselves (either button) lines them up or heals
  them, as clicking an ally does. Never an enemy.
- **Once a battle for each Medkit.** Using one spends it for the rest of the battle, but it is never
  used up: it stays equipped and is ready again in the next battle. Two Medkits are two uses a
  battle, three are three.
- **A [Support](#the-support) does all of it better**, with the Medkits they carry and any used on them: they heal more, can each be used up to
  5 times a battle, and be thrown up to 16 tiles.
- **Shared with those beside them.** A squad member standing next to someone whose Medkits have a
  use left, up or down, gets **Use Medkit** too, even with no Medkit of their own, for as long as they stand there.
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
environmental damage (5 for a rifle, 10 for a shotgun). Grass and trees are hit where the round actually meets them,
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
  environmental damage (60 or so for a rifle), knocked out of the face it hit in small lumps that fall and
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

**One crate in four leaves a coin** where they broke, spinning in the air at the height of the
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
  a little back toward the gun. A sword's, axe's or hammer's sprays along its swing, a grenade's away from the blast.
  The more damage, the more blood, and a hit armor stops entirely draws none.
- **Spray.** Each drop flies as a voxel of blood, and stains whatever it lands on: the ground, walls,
  the glass of windows (an opaque red smear on the pane), crates, debris, other soldiers and the guns
  they carry, and what the dead broke into.
- **Coins stay clean.** They are the one exception: blood flies straight through a coin, and never
  stains it.
- **Pools.** Blood runs where it lands, voxel by voxel: it pools on flat ground, runs over an edge
  and down the wall below, and fills the bottom of a crater. Blood landing in a pool makes it bigger.
- **The downed bleed out.** A second after someone goes down, a pool about two tiles across spreads out over a few seconds under them, or where they
  stood if they died there and then.
- **Blood goes with what it is on.** A bloody crate breaks into bloody boards, a bloody block falling
  takes its blood with it, earth shot out of a pool flies off as red lumps, a bloodied soldier breaks
  into chunks red where they bled, and their dropped gear keeps its blood.

Every unit type has a model and colours of its own, on either side. A unit with no
model of its own is plain grey as an enemy, so its wounds show.

### Time of day and lamps

Every battle is fought by day, at dusk or at night, picked as it begins: by day half the time, at
dusk and at night a quarter of the time each. It is only for show: sight, cover, shots and paths
are the same at any hour.

- **By day** the battlefield is as it always was.
- **At dusk** the sun hangs low and orange in a sky going dark, and the shadows run long.
- **At night** the moon gives a faint blue light, with just enough light everywhere to fight by.
- **Lamps light up at dusk and at night.** A street lamp's bulb glows and lights the ground, the
  walls and the soldiers round it, throwing shadows; by day it is dark. They line the
  village's corridors, and a few still stand in the abandoned one.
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

**The camera is placed, or it stays out.** For every close view several places are tried, on both sides, nearer and
further, and each is checked against the voxels as they are drawn: nothing in the way, nothing touching it, the head
of whoever it is about in sight and on the screen, and nobody face on, as they have no faces. The best is taken, and
if none will do the battle is seen from above. What comes of an attack never decides how it opens, so the camera
cannot give away that somebody goes down before it lands.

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

**Enemy AI only decides.** An AI weighs up what its side knows of the fight and names one thing to do at a
time, and the battle carries that out as it would a player's order. It is made of small pieces, one for each thing an enemy can do and each
thing it thinks of, weighed by numbers in a file, so a new kind of enemy is new numbers and a new
trick is one script (`Docs/ENEMY_AI.md`).

## Layout

```
vcom/                     the Godot project
  Scripts/
    Campaign.gd           what outlives a battle: the rosters, each with its inventory and gold; and the
                          match being played
    Settings.gd           the player's name, window, cameras, blood, lamp lights and volumes, saved between
                          launches
    SaveFolder.gd         where all that is saved goes: beside the game's own executable
    Unit.gd               a unit on the map: walking, shooting, striking and throwing as the battle says
    PlayerSquad.gd        the units put on the map for both sides, and which squad member is selected
    TurnManager.gd        plays what the battle says has happened, in order, to victory or defeat
    Reactions.gd          walks, and the reaction window: slow motion, prompts, reaction fire; raising
                          shields is Combat/ShieldReactions.gd, and firing first at somebody about to act
                          Combat/FirstFire.gd
    Battle/               the battle itself, with no screen: turns, orders, dice, damage, what breaks,
                          and what each player is told
    Net/                  matches: the server, a player's end of it, the lines between them, and a
                          server that runs on its own
    CameraRig.gd          orbiting tactical camera: the player's moves ease, the game's glide as XCOM 2's
                          do, bringing each enemy into view, following its walks, framing its shots
                          and the reaction view, and sitting back for whoever stands high up
    Camera/               the second camera, down among the units: over the shoulder of whoever aims, and
                          close on attacks as they play out; finding it a place; slow motion
    InputDevice.gd        which the player is using, the gamepad or the keyboard and mouse
    Combat/               the grid, sight and cover, the fog of war, hit chance, where rounds and grenades
                          go, coins, the tile grid's switch, the gamepad's tile cursor, the time of day and
                          the lamps' lights
    AI/                   enemy AI: what a side knows, how a turn is planned, and the pieces it is planned with
    Level/                combat maps as levels of voxel pieces: the pieces, the voxels they add up
                          to, how those are drawn, what the rules see, and what an editor click does
    Terrain/              destructible terrain: what breaks, how, and what it brings down; the
                          level's voxels and loose models (a crate's boards) worn away voxel by voxel,
                          and the voxels broken off them; glass shattering, and its shards; how every
                          voxel model is drawn and recoloured (VoxelModel and its shaders, glass's
                          among them)
    Blood/                blood: wounds, the spray, and the pools it runs into
    Actions/              the action bar's actions: Move, Shoot, Strike, Overwatch, Reload, Hunker
                          Down, Throw Grenade, Use Medkit, Stabilize, and the skills': Mark, Aim, Unleash, All Out Attack,
                          Lend a Hand, Inspire, Name the Debt and Devotion
    Audio/                every sound and piece of music: what there is, how loud, and playing it
    Characters/           the rigged voxel figures units wear: their rig, animations and how they are baked
    Items/                items: weapons, armor, grenades, and the inventory
    Roster/               characters, factions and what they teach, rosters and saving them
    UI/                   HUD and menus, built in code rather than scenes, and the gamepad's prompts
      MainMenu/           the main menu's pages
  Resources/              shared resources: weapons and items, characters and their skills, AI,
                          factions and the unit types they hire
    Destruction/          what breaks and how: one resource per breakable kind of block
  Blocks/                 the level's pieces: their .vox models, and Pieces.tres, every kind and brush
  Audio/                  the sound files, all public domain; Docs/SOUND.md says where each is from
  Levels/                 the pieces of each plot, parcel and map, as the level editor leaves them
  addons/level_editor/    the level editor, a plugin for Godot's own editor
  Scenes/
    MainMenu.tscn         what the game opens on
    Battle.tscn           every battle: all but its ground, which is laid out as it opens
    Plots/, Parcels/      what that ground is put together from
    TestMap.tscn          a map painted whole, a field and a house, for tests
    DedicatedServer.tscn  a server with nobody playing on it
    LineOfSightTest.tscn  harness for the sight and shot rules
    Character_Bigger.tscn the plain figure, baked from Characters/Character_Bigger.vox
    Dwarf*.tscn, Freeman*.tscn, Freeknight.tscn, Dark*.tscn
                          each unit type's own, made in MagicaVoxel/Characters/
    Destruct_*.tscn       the pieces a breakable block breaks into
MagicaVoxel/              source .vox art
  Blocks/, Plants/, Items/
                          the crate, the ground, the tree, and what units carry, the axes and
                          hammers made by make_melee_weapons.py
  Buildings/              the building pieces: a wall, a truss and a roof drawn by hand, and a window
                          made from the wall by make_windows.py
  Lamps/                  the street lamp, drawn whole, and the script that cuts it into the game's
                          three pieces
  CharacterInspiration/   reference pictures, the plain figure, Character_Bigger.vox, and the first one,
                          BaseCharacter.vox, which it replaced
Icons/                    placeholder icons, black and white, for the UI to draw on; those it uses are
                          copied to vcom/UI/Icons/
Docs/                     each subsystem in full, split out of CLAUDE.md: ammo, blood, the two
                          cameras, destruction, going down and dying, the factions, the fog of war, the gamepad, glass and windows, grenades, the HUD,
                          hunkering down, levels, the level editor, lights and the time of day, medkits, melee weapons, menus,
                          multiplayer, plots and parcels, the roster, seeing inside buildings, shooting, skills, sound and voxel
                          models
Docs/ANIMATIONS.md        the figure's rig and animations, in full
```

## Credits

Voxel models are imported with [MagicaVoxel Importer with Extensions](vcom/addons/MagicaVoxel_Importer_with_Extensions).

Music is from the [Musopen collection](https://archive.org/details/MusopenCollectionAsFlac), and sounds from
CC0 packs on [OpenGameArt](https://opengameart.org), all public domain: [Docs/SOUND.md](Docs/SOUND.md) names
every file's source and maker.

Placeholder icons: nieobie.itch.io/free-icons
