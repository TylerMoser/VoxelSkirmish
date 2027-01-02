# Roster

The squad between battles and in them, in full: who the characters are (`Character`, `Roster`), how
each becomes a unit for a battle and what the battle writes back, experience and the gold a battle
pays, the six equipment slots, and items and the inventory: `Campaign.roster` and `inventory`,
`PlayerSquad`, and the Roster tab. The player's rosters themselves, saving, hiring, the shop and the
menus over them are `Docs/MENUS.md`'s. It was split out of `CLAUDE.md`, which keeps a summary and the
rules a change must keep (the rules read the unit, never the character; every item in the inventory
or in one slot). The skills a character learns and the classes they take are `Docs/SKILLS.md`'s. A section named here that is not in this file (Gotchas, Verification,
Known gaps, another subsystem's notes) is `CLAUDE.md`'s.

## How it works

### Characters, and the units they become

**Squad units are roster characters, spawned for each battle.** A `Character`
is who someone is between battles: a copy of the unit type they were hired as, on one of the player's
rosters, of which `Campaign.roster` is the open one. A combat map opened on its own has a copy of
`Resources/StartingRoster.tres` instead, never saved, whose list is its own but whose characters are
the loaded `.tres` (`Resources/Characters/`). A
combat map has no squad of its own: it has `SquadStart` markers (its plot's, six a side: `Docs/PLOTS.md`), each for one `side`, and the `Battle`
puts a `Combatant` on the tile under each of a side's (`Battle.add_squad()`), for each character
`Campaign.squad()` sends: those chosen for the battle, or with nobody chosen the first that many of the
roster, in its order. `PlayerSquad` then puts a `Scenes/SquadUnit.tscn` (a `Unit` with a `Model`) on the
map for every unit the battle tells of, its own in `players`, another player's in `enemies` with an
`EnemyStance` over them (the computer's too, if their figure is in its own colours). Each wears its unit type's figure
(`Character.figure`, `Unit.wear()`), so the squad panel, the reaction keys and everything else reading
`PlayerSquad.members` follow roster order. It does this in its own `_ready`, which runs after
`CombatGrid`'s and before anything that reads the members. A marker's order among its side's is its
number; in the editor it draws a square on the tile it counts as over, and nothing in game. So they are
linked: a `Combatant` takes its `display_name`, colour and the character's stats (`max_health`, `defense`,
`move_range`, `aim`, `melee_accuracy`, `strength`, `evasion`, `actions_per_turn`) from its character as it is made
(`Combatant.take_character()`), and the `Unit` is told them. Each is `Character.total(stat)`, not the
character's own property: their own with what their learned skills add (`Docs/SKILLS.md`) and what their
armor does to `move_range`. The armor's own **Armor is a stat apart from Defense** ("Armor" below): it is read off
what is worn (`Character.armor_value()`, `Combatant.armor_value()`), a Guardian's Master Fitting adding to that (`Character.fitted()`), and nothing else does. They are copied once, when the
unit enters the battle: the rules read the `Combatant`, never the character. The unit's other stats
(sight, height bonus) are still its own, set in `SquadUnit.tscn`. A stat that
should differ per character moves to `Character`, gets copied in `Combatant.take_character()` through
`total()`, gets a row in `DetailsPage.STATS`, and a name in `StatBonus`'s list, so a skill can add to it.
`Character.experience` (out of `Character.EXPERIENCE_TO_LEVEL`, 100) is the character's alone and never
copied to the unit. It only goes up through `Character.gain_experience()`, where every 100 becomes a
`skill_points` and the rest carries over (97 + 10 is 7 and a point; a big award gives several); any new
way to earn experience calls that (see "Experience" below). As a battle ends, `Battle._end()` pays whatever
gold each one's skills find after a combat (`Character.combat_gold()`, `Docs/SKILLS.md`), which
`TurnManager` calls as "+N Gold" over that unit's head as a coin it picked up would be
(`ShotOverlay.flash_pickup()`). A win also pays `Battle.VICTORY_GOLD` (25; a loss or a draw `DEFEAT_GOLD`, 10, and giving up nothing: `Battle.gold_for()`), and for every coin still lying
on the map, which `Coins.sweep()` shows (`CLAUDE.md`, "Coins are rolled as blocks break and go by tiles").
`Campaign._record()` adds the experience and the gold to the roster as the battle says so.

### Experience

Every way there is to earn it, each a constant of `Battle`'s and a call to `Battle._earn()`:

| What earns it | How much | Constant | Where |
|---|---|---|---|
| Hitting an enemy with a shot, reaction fire included, short of killing | 1 | `HIT_EXPERIENCE` | `_land()`, from `_fire()` |
| Hitting an enemy with a melee strike, short of killing, however many it cleaves through | 1 | `HIT_EXPERIENCE` | `_land_swing()` |
| Killing an enemy, by any means, for each one | 10 | `KILL_EXPERIENCE` | `_hit()` |
| Throwing a grenade | 1 | `ITEM_EXPERIENCE` | `_order_throw()` |
| Healing with a medkit | 1 | `ITEM_EXPERIENCE` | `_order_medkit()` |
| Standing at the end of a battle one's side did not forfeit | 50 | `SURVIVAL_EXPERIENCE` | `_end()` |

- **A kill is an enemy downed, or killed outright** (`Docs/DYING.md`), and is paid once a battle for each of them (`Battle._paid_for`): downed again, they are worth the 1 of any hit. Stabilizing earns nothing.
- **A kill is worth 10 in all**, its hit included: a shot or strike that kills earns 10, not 11. The item's 1
  is for using it, whatever it goes on to do, so a grenade that kills two earns 1 + 2 × 10 = 21.
- A hit counts even if armor stops all of it. A miss earns nothing, nor does one that grazes, unless it kills.
- A grenade's blast is no "hit": one that only hurts earns the 1 for the item.
- Whoever *uses* a medkit earns for it, not whoever lent it. Reloading, overwatch and hunkering earn nothing.
- Lending an action, inspiring, naming a debt and taking up a Devotion earn nothing, as marking does. A shot fired to assist somebody is the experience of whoever fires it.
- Killing one's own side earns nothing (`_hit()` counts it as nobody's kill), nor does what a fall or a
  collapse does. A unit with no character (the computer's) earns nothing.

It is earned at once and kept whatever comes of the battle, a forfeit included, by whoever lives.
`_earn()` adds to the unit's `BattleReport.Fighter.experience`, and `Battle._standing_of()` tells everyone
the total so far, never a difference; `Campaign._record()` gives the character what it has not had yet
(`_earned`, by unit id), so a message told twice, or a battle told anew to a player who dropped out, pays
nothing twice. For a game closed in the middle of a match, `_earned` is in the ticket beside `paid`.

**Another way to earn it** is a constant and an `_earn()` where the battle settles the thing, a row in this
table and the one in `README.md` ("Battles"), and `MatchServer.VERSION` raised.

What happens in battle goes the other way, through `Campaign._record()` as each message arrives, not at
the end: every change to a member's health is written to `Character.wounds` (health missing, so a
character is whole by default and stays as hurt if `max_health` grows; `Character.health` is what is
left), and a unit starts at its character's `health`; how near they are to dying to `Character.dying`, with which it starts too, the worse for it (`Docs/DYING.md`). (Characters are found by their `uid`, theirs for good, not by
name.) **Nothing is used up for good**: a grenade is thrown and a medkit used so many times a battle, and both are whole again for the next
(the user's, 2026-12-30; a thrown grenade was lost before). A member who dies is taken off the roster by `Campaign.lose()`, which returns everything they still
had equipped to the inventory (dismissing someone between battles does the same, `Campaign.dismiss()`).
That is the only way gear leaves a character mid-battle. The gear a dying member is seen to drop on
the map (`Docs/ANIMATIONS.md`, 9.8) is only for show: it is in the inventory already. As the map goes,
`Campaign.settle_battle()` has everyone on the roster, those who stayed at home too, get back half their most health, rounded up (`Character.heal_after_battle()`), and saves it. Unlike an `Item`, a character is
state and changes in play, so what a new property of one holds has to be written and read by `RosterStore`
too. The computer's units have no character: they keep the scene's tint, and have the name and stats of a unit type of
whichever faction the computer fields and one of its loadouts (`Combatant.take_type()`; `Docs/ENEMY_AI.md`). `LineOfSightTest`'s keep the scene's name too; the
harness has no `SquadStart`s, so its eight fixed units are its squad and nothing is spawned.

### Items and the inventory

**Items are shared resources, the inventory is state.** An `Item` (`Weapon`, `Armor`, `BattleItem`) is a
stateless `.tres`: the same `Rifle.tres` is what units shoot with and what the inventory lists. Its
`tags` (`StringName`s, the ones the rules read as constants on `Item`) say what sort of thing it is,
finer than its class: `Rifle.tres` is tagged `gun`, `FragGrenade.tres` (a `Grenade`, the `BattleItem`
that carries its blast: 4 to 6 damage, 3 tiles across) `grenade`, the nine melee weapons
(`Docs/MELEE.md`) `melee` (a `Weapon` that is not a gun, so it gives Strike rather than Shoot), `Medkit.tres` (a `Medkit`, the `BattleItem`
that carries its `heal`) `medkit`, `SteelShield.tres` and `TowerShield.tres` `shield` (a `Shield`, the `Weapon` that
is raised against hits and attacks with nothing: `Docs/SHIELDS.md`). A new gun is a `Weapon` `.tres` tagged `gun`, and gets Shoot and
Overwatch with no code (`Docs/SHOOTING.md`, "Guns"). How many the party holds lives in `ItemStack`s in an `Inventory`, and the live
one is `Campaign.inventory`, the open roster's (for the starting roster a `duplicate_deep()` of
`Resources/StartingInventory.tres`: change that copy, never the `.tres`). `Item.price` is what the
shop asks. A new kind of item is an `Item`
subclass plus an `ItemBrowser` sub-tab over `inventory.stacks_of(ThatKind)` in `InventoryTab`.

### Equipment

**Equipment is on the character, the spares in the inventory.** A character has six typed slots
(`armor`, `weapon_1`, `weapon_2`, `item_1`..`item_3`), listed with their titles and kinds in
`Character.slots` (a `static var`: a `const` cannot hold a class). Every item is either in
`Campaign.inventory` or in one slot, never both, so equipment only changes through `Campaign.equip()`
/ `unequip()`, which move one copy across and put a swapped-out item back, and refuse a second two-handed weapon (below). A new hire
has whatever their unit type's `.tres` holds, which is nothing. What is equipped decides a
squad unit's actions by its tags (`CLAUDE.md`, "An action can need an item"): with no gun it has only
Move. With two guns it has each gun action twice, to choose by, and the same with two unlike melee weapons and
Strike (`Unit.guns`, `Unit.blades`; `Docs/HUD.md`, "The action bar"). `Unit.weapon` is the gun in its hands, the last
it used, Weapon 1 as a battle begins (null with none), and `Unit.melee_weapon` the same. A grenade in any item slot gives it Throw Grenade, which throws the first one, Item 1 before
Item 2 before Item 3 (`Unit.grenade`), a throw a battle for each (`Docs/GRENADES.md`). A medkit in any item slot gives it Use Medkit,
a use a battle for each. Neither is ever used up. Armor comes off every hit on its wearer and may slow them ("Armor"
below); the Details page shows the totals and
refreshes as it comes into view, since the Equipment page may have changed the armor. During a battle
`Campaign.in_mission` is true (the `TurnManager` sets it while in the tree) and both calls refuse,
since a unit took its gear when the map loaded; the Equipment page greys its buttons and says why.
Learning a skill is locked the same way (`Docs/SKILLS.md`), and so are hiring and the shop.
`Campaign.lose()` does not refuse: it follows what the battle did. A character's `lore`, what the player has written
about them, and `livery`, the colours they wear over their roster's, are no part of the rules, and are not changed in a battle either
(`Docs/MENUS.md`, "Rosters").

The Roster tab is a `CharacterBrowser`, whose sub-tabs are `CharacterPage`s. Whenever the selection in
the strip changes, every page (not just the open one) gets `show_character(character)`, so a page is
never left showing someone else; a page with content overrides `_refresh()`, and `focus_selection()`
if Down from the sub-tabs should land somewhere in it. Changing character keeps the open page; opening
the menu goes back to Details.

**Nobody carries two two-handed weapons** (the user's, 2026-12-29) **but a Heavy with Giant's Grip**, whose first level is for two melee ones and whose second
for any two (2026-12-30); a character of theirs in `RosterStore` or `SquadWire` is read skills first, or the second weapon would be taken for a mistake. Firepower asks whether a gun
is two-handed too; otherwise that is all being two-handed means: anything
else goes beside one, a shield or a one-handed weapon. `Weapon.two_handed` marks them: the Rifle, the Shotgun, the
Sniper Rifle, both machine guns, the Greatsword, the Great Axe and the Great Hammer. The one place it is worked out is
`Character.two_hander_barring(slot, item)`, the two-handed weapon in another slot that keeps `item` out, or null; one in
the slot itself is only replaced. `Campaign.equip()` refuses by it. The Equipment page greys out Equip and says beside
the slot which weapon is in the way (the user chose that over swapping the first one out). `SquadWire` turns away a squad with two,
and `RosterStore` puts the second of a roster saved before this back in its inventory as it is read. A unit type or a
character made by hand (`Resources/Recruits/`, `Resources/Characters/`) is not checked, so never give one two. What a figure
holds in both hands is `hold`'s, and only for show.

### Armor

An `Armor` is an `Item` for the Armor slot, with nothing in code for any one kind: each is a `.tres` in
`Resources/Items/` and a stack in `Resources/ShopStock.tres`. The numbers are the user's (2026-12-29; prices 2027-01-01):

| | `armor_value` | `move_penalty` | `later_move_penalty` | `price` | `sound` |
|---|---|---|---|---|---|
| `LightArmor.tres` | 1 | 0 | 0 | 10 | `armor_light` |
| `Chainmail.tres` | 2 | 0 | 0 | 25 | `armor_heavy` |
| `HalfPlate.tres` | 3 | 0 | 1 | 75 | `armor_heavy` |
| `FullPlate.tres` | 4 | 1 | 0 | 150 | `armor_heavy` |

- **`armor_value`** is the wearer's **Armor**, which comes off every hit in `Combatant.damage_from()`. It does just what
  Defense does, but is a stat of its own (the user's): a weapon's Armor Piercing goes through it and an axe shreds it
  for the rest of the battle (`Combatant.shredded`), and neither touches Defense, which skills and raised shields give
  (`Docs/MELEE.md`, "Armor and Defense"). Whoever wears any is "armored" to swords and hammers, though all of it be
  shredded. Between battles it is whole again.
- **`move_penalty`** comes off every move, in `Character.total(&"move_range")`, so whatever reads Move has it
  counted already.
- **A Heavy with Unburdened has neither**: `slowing_armor()`, on the `Character` and the `Combatant`, is none for them.
- **`later_move_penalty`** comes off every move after a turn's first, on top of it. It cannot be in a stat, since it
  depends on the turn: `Combatant.moves` counts the moves made since `start_turn()`. The Scout's Mobility is the other
  way about, more on the first (`Docs/SKILLS.md`).

**A move is an action spent walking**, not a walk: a walk of two actions is two moves. Otherwise one long walk
would get out of Half-Plate's weight and the same walk in pieces would not. So how far and for how much is asked of
the `Combatant`, never worked out from `move_range`:

| | |
|---|---|
| `move_tiles(after)` | Tiles the next move takes it, or the one `after` more from now |
| `tiles_for(cost)` | The furthest it can walk for that many actions, from now |
| `moves_for(tiles)` | The actions a walk that long takes, from now |

A move may be free (Hit and Run): `free_moves` go before actions, in `spend_moves()`, and `moves_left()` is the two together, so
ask that and not `actions` whether anybody can still walk. The Move action (its reach, its tints, its words), `Battle._order_move()`, `_move()` and the AI all go by those
three, so what a player is shown is what is charged. `moves` is told with the actions (`_standing_of()`), and set
before them in `Unit.take_actions()`, since whoever hears of the actions may ask how far they go. A walk cut short
by someone in the fog of war counts the moves it was charged. Falling, and stepping out to shoot, are no move. No
armor brings a move under a tile.

`Armor.move_words()` is how Move is written on the Details page and in Additional Info: "4", or "4, then 3".
Armor does not show on the figure, nor drop from it (the user's, 2026-12-29); its sounds are `Docs/SOUND.md`'s.

**Another kind of armor** is its `.tres` and its stack in `ShopStock.tres`, and rows here and in `README.md` ("Armor").
One that does something new needs a property on `Armor`, a line in `UnitGearPage.numbers_of()`, and
`MatchServer.VERSION` raised.

## Its scripts

`CLAUDE.md`'s Layout lists every script in a line or two; here are `Roster/`'s in full. The Roster
tab's widgets are listed there in full already.

```
  Roster/
    Character.gd       Resource: display_name, color, figure, livery, faction_tree / unit_tree / main_class / multi_class
                       (TREES), learned (node ids by SkillSource, one for each time taken), learned_of() /
                       times_learned() / can_learn() / learn(), skill_effects(), its own stats and total(stat)
                       (with its skills' bonuses, and armor for move_range), armor_value(), fitted(), two_hander_barring(), combat_gold() (what its skills find
                       after a battle), take_class() / can_change_class() / class_words(), ability_level(), wounds / health,
                       experience, skill_points, gain_experience(), equipment slots
    Roster.gd          characters in display order; its name, faction, inventory, gold and id
    Faction.gd         Resource: name, description, the unit types it can hire, the tree it teaches them
    RosterStore.gd     rosters to and from rosters/ in the SaveFolder (Docs/MENUS.md)
    FactionTree.gd     SkillSource: what a faction teaches everyone of its (Docs/FACTIONS.md)
    UnitTree.gd        SkillSource: what one unit type of a faction can learn
    CharacterClass.gd  SkillSource: what someone trained as, and a line on it; one tree, as Main Class or Multi-Class
```

## Probing it

The roster is probed headless, as the rest is (`CLAUDE.md`'s Verification), with `APPDATA` pointed at
a scratch folder (`Docs/MENUS.md`, "Probing it"). `Campaign` is there at
run time (`root.get_node("Campaign")`), but a `--script` probe cannot name `PlayerSquad`, or anything
else that reaches `Campaign`, in a type (`CLAUDE.md`'s Gotchas). Change a character before a map
loads and its `PlayerSquad` spawns what it finds: equip it (`Campaign.equip(character, &"item_1",
item)`), wound it (`wounds`), and `Campaign.squad(count)` says who would fight. In battle
`squad.members` are the units, and `Campaign._server.battle.board.combatants` the battle's own: a hit is
on the character's `wounds` as soon as the battle tells of it, and as it is decided each survivor's
`experience` goes up by `Battle.SURVIVAL_EXPERIENCE`, a skill point for every 100; what it earned before
that came as it was earned (`battle._tally(unit).experience` is all of it). The Roster tab's clicks
have to be driven in a window (`CLAUDE.md`'s Gotchas, "Headless quirks").

## Decided without asking

The user's: 1 for a hit and 1 for an item (2026-12-27), and 10 in total for a kill (2026-12-28; it was 2 on top
of its hit). Not said: that a grenade's 1 comes on top of its kills, that a hit stopped by armor counts,
that a blast is an item used and not a hit, and that a borrowed medkit's 1 goes to its user.

Armor's numbers, price and weight are the user's (2026-12-29), and that Armor and Defense are two stats. Not said: that a move is an action spent walking, so a
long walk is several; that Chainmail, Half-Plate and Full-Plate share the heavy armor sounds; and their descriptions.

## Known gaps

- Nothing calls out experience on the battlefield as it is earned: it shows in Additional Info and the
  battle report. No item is ever used up, so gold goes on gear bought once.
- Armor is flat, so Full-Plate, or Half-Plate with a point of Defense, takes nothing from any hit of 4 that pierces none of it: a
  Pistol, a Light Machine Gun's rounds, but for a critical one, which does 2. A Rifle, at 4 to 6, does it 2 at most. The user knows, and would have
  its price balance it, not a change to how armor works (2027-01-01).
- The computer's units wear Light Armor at most (the user's, for now: `Docs/ENEMY_AI.md`, "What they bring").
- Dropped gear is only for show: it cannot be picked up, and a squad member's is back in the
  inventory already.
