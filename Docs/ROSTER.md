# Roster

The squad between battles and in them, in full: who the characters are (`Character`, `Roster`), how
each becomes a unit for a battle and what the battle writes back, experience and the gold a battle
pays, the six equipment slots, and items and the inventory: `Campaign.roster` and `inventory`,
`PlayerSquad`, and the Roster tab. The player's rosters themselves, saving, hiring, the shop and the
menus over them are `Docs/MENUS.md`'s. It was split out of `CLAUDE.md`, which keeps a summary and the
rules a change must keep (the rules read the unit, never the character; every item in the inventory
or in one slot). The skills a character learns are `Docs/SKILLS.md`'s. A section named here that is not in this file (Gotchas, Verification,
Known gaps, another subsystem's notes) is `CLAUDE.md`'s.

## How it works

### Characters, and the units they become

**Squad units are roster characters, spawned for each battle.** A `Character`
is who someone is between battles: a copy of the unit type they were hired as, on one of the player's
rosters, of which `Campaign.roster` is the open one. A combat map opened on its own has a copy of
`Resources/StartingRoster.tres` instead, never saved, whose list is its own but whose characters are
the loaded `.tres` (`Resources/Characters/`). A
combat map has no squad of its own: it has `SquadStart` markers, each for one `side`, and the `Battle`
puts a `Combatant` on the tile under each of a side's (`Battle.add_squad()`), for each character
`Campaign.squad()` sends: those chosen for the battle, or with nobody chosen the first that many of the
roster, in its order. `PlayerSquad` then puts a `Scenes/SquadUnit.tscn` (a `Unit` with a `Model`) on the
map for every unit the battle tells of, its own in `players`, another player's in `enemies` with an
`EnemyMarker` over them, so the squad panel, the reaction keys and everything else reading
`PlayerSquad.members` follow roster order. It does this in its own `_ready`, which runs after
`CombatGrid`'s and before anything that reads the members. A marker's order among its side's is its
number; in the editor it draws a square on the tile it counts as over, and nothing in game. So they are
linked: a `Combatant` takes its `display_name`, colour and the character's stats (`max_health`, `defense`,
`move_range`, `aim`, `melee_accuracy`, `strength`, `evasion`) from its character as it is made
(`Combatant.take_character()`), and the `Unit` is told them. Each is `Character.total(stat)`, not the
character's own property: their own with what their learned skills add (`Docs/SKILLS.md`) and, for
defense, their armor's (`Character.total_defense` is `total(&"defense")`). They are copied once, when the
unit enters the battle: the rules read the `Combatant`, never the character. The unit's other stats
(actions, sight, height bonus, distance penalty) are still its own, set in `SquadUnit.tscn`. A stat that
should differ per character moves to `Character`, gets copied in `Combatant.take_character()` through
`total()`, gets a row in `DetailsPage.STATS`, and a name in `StatBonus`'s list, so a skill can add to it.
`Character.experience` (out of `Character.EXPERIENCE_TO_LEVEL`, 100) is the character's alone and never
copied to the unit. It only goes up through `Character.gain_experience()`, where every 100 becomes a
`skill_points` and the rest carries over (97 + 10 is 7 and a point; a big award gives several); any new
way to earn experience calls that (see "Experience" below). As a battle ends, `Battle._end()` pays whatever
gold each one's skills find after a combat (`Character.combat_gold()`, `Docs/SKILLS.md`), which
`TurnManager` calls as "+N Gold" over that unit's head as a coin it picked up would be
(`ShotOverlay.flash_pickup()`). A win also pays `Battle.VICTORY_GOLD` (10), and for every coin still lying
on the map, which `Coins.sweep()` shows (`CLAUDE.md`, "Coins are rolled as blocks break and go by tiles").
`Campaign._record()` adds the experience and the gold to the roster as the battle says so.

### Experience

Every way there is to earn it, each a constant of `Battle`'s and a call to `Battle._earn()`:

| What earns it | How much | Constant | Where |
|---|---|---|---|
| Hitting an enemy with a shot, reaction fire included, short of killing | 1 | `HIT_EXPERIENCE` | `_land()`, from `_fire()` |
| Hitting an enemy with a melee strike, short of killing | 1 | `HIT_EXPERIENCE` | `_land()`, from `_order_strike()` |
| Killing an enemy, by any means, for each one | 10 | `KILL_EXPERIENCE` | `_hit()` |
| Throwing a grenade | 1 | `ITEM_EXPERIENCE` | `_order_throw()` |
| Healing with a medkit | 1 | `ITEM_EXPERIENCE` | `_order_medkit()` |
| Standing at the end of a battle one's side did not forfeit | 50 | `SURVIVAL_EXPERIENCE` | `_end()` |

- **A kill is worth 10 in all**, its hit included: a shot or strike that kills earns 10, not 11. The item's 1
  is for using it, whatever it goes on to do, so a grenade that kills two earns 1 + 2 × 10 = 21.
- A hit counts even if defense stops all of it. A miss earns nothing.
- A grenade's blast is no "hit": one that only hurts earns the 1 for the item.
- Whoever *uses* a medkit earns for it, not whoever lent it. Reloading, overwatch and hunkering earn nothing.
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
left), and a unit starts at its character's `health`. A grenade a member throws is gone for good: once the
battle says a unit has less than its character carries, `Campaign.use_up()` empties the first slot holding
it and puts nothing back in the inventory. (Characters are found by their `uid`, theirs for good, not by
name.) A member who dies is taken off the roster by `Campaign.lose()`, which returns everything they still
had equipped to the inventory (dismissing someone between battles does the same, `Campaign.dismiss()`).
Those two are the only ways gear leaves a character mid-battle. The gear a dying member is seen to drop on
the map (`Docs/ANIMATIONS.md`, 9.8) is only for show: it is in the inventory already. As the map goes,
`Campaign.settle_battle()` mends everyone left and saves the roster. Unlike an `Item`, a character is
state and changes in play, so what a new property of one holds has to be written and read by `RosterStore`
too. Enemies and `LineOfSightTest`'s units have no character and keep the scene's name and tint; the
harness has no `SquadStart`s, so its eight fixed units are its squad and nothing is spawned.

### Items and the inventory

**Items are shared resources, the inventory is state.** An `Item` (`Weapon`, `BattleItem`) is a
stateless `.tres`: the same `Rifle.tres` is what units shoot with and what the inventory lists. Its
`tags` (`StringName`s, the ones the rules read as constants on `Item`) say what sort of thing it is,
finer than its class: `Rifle.tres` is tagged `gun`, `FragGrenade.tres` (a `Grenade`, the `BattleItem`
that carries its blast: 5 damage, 3 tiles across) `grenade`, `Shortsword.tres` `melee` (a `Weapon`
that is not a gun, so it gives Strike rather than Shoot), `Medkit.tres` (a `Medkit`, the `BattleItem`
that carries its `heal`) `medkit`. A new gun is a `Weapon` `.tres` tagged `gun`, and gets Shoot and
Overwatch with no code. How many the party holds lives in `ItemStack`s in an `Inventory`, and the live
one is `Campaign.inventory`, the open roster's (for the starting roster a `duplicate_deep()` of
`Resources/StartingInventory.tres`: change that copy, never the `.tres`). `Item.price` is what the
shop asks. A new kind of item is an `Item`
subclass plus an `ItemBrowser` sub-tab over `inventory.stacks_of(ThatKind)` in `InventoryTab`.

### Equipment

**Equipment is on the character, the spares in the inventory.** A character has six typed slots
(`armor`, `weapon_1`, `weapon_2`, `item_1`..`item_3`), listed with their titles and kinds in
`Character.slots` (a `static var`: a `const` cannot hold a class). Every item is either in
`Campaign.inventory` or in one slot, never both, so equipment only changes through `Campaign.equip()`
/ `unequip()`, which move one copy across and put a swapped-out item back. A new hire
has whatever their unit type's `.tres` holds, which is nothing. What is equipped decides a
squad unit's actions by its tags (`CLAUDE.md`, "An action can need an item"): with no gun it has only
Move. It shoots with the first gun in its slots, Weapon 1 before Weapon 2 (`Unit.weapon`, null with
none), and strikes with the first melee weapon, the same way (`Unit.melee_weapon`), which gives it
Strike. A grenade in any item slot gives it Throw Grenade, which throws the first one, Item 1 before
Item 2 before Item 3 (`Unit.grenade`), and uses it up. A medkit in any item slot gives it Use Medkit,
a use a battle for each, and is never used up. Armor adds its `Armor.defense` to the wearer's
(`Character.total_defense`), which the unit copies as its own; the Details page shows that total and
refreshes as it comes into view, since the Equipment page may have changed the armor. During a battle
`Campaign.in_mission` is true (the `TurnManager` sets it while in the tree) and both calls refuse,
since a unit took its gear when the map loaded; the Equipment page greys its buttons and says why.
Learning a skill is locked the same way (`Docs/SKILLS.md`), and so are hiring and the shop.
`Campaign.use_up()` and `lose()`
do not refuse: they follow what the battle did.

The Roster tab is a `CharacterBrowser`, whose sub-tabs are `CharacterPage`s. Whenever the selection in
the strip changes, every page (not just the open one) gets `show_character(character)`, so a page is
never left showing someone else; a page with content overrides `_refresh()`, and `focus_selection()`
if Down from the sub-tabs should land somewhere in it. Changing character keeps the open page; opening
the menu goes back to Details.

## Its scripts

`CLAUDE.md`'s Layout lists every script in a line or two; here are `Roster/`'s in full. The Roster
tab's widgets are listed there in full already.

```
  Roster/
    Character.gd       Resource: display_name, color, portrait, species / sub_species / main_class / multi_class
                       (TREES), learned (node ids by SkillSource, one for each time taken), learned_of() /
                       times_learned() / can_learn() / learn(), skill_effects(), its own stats and total(stat)
                       (with its skills' bonuses, and armor for defense), combat_gold() (what its skills find
                       after a battle), wounds / health, total_defense,
                       experience, skill_points, gain_experience(), equipment slots
    Roster.gd          characters in display order; its name, faction, inventory, gold and id
    Faction.gd         Resource: name, description, the unit types it can hire
    RosterStore.gd     rosters to and from user://rosters (Docs/MENUS.md)
    Species.gd         SkillSource: what someone is born (Human)
    SubSpecies.gd      SkillSource: a kind of one Species (Minor Noble), its species
    CharacterClass.gd  SkillSource: what someone trained as; one tree, as Main Class or Multi-Class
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
of its hit). Not said: that a grenade's 1 comes on top of its kills, that a hit stopped by defense counts,
that a blast is an item used and not a hit, and that a borrowed medkit's 1 goes to its user.

## Known gaps

- Nothing calls out experience on the battlefield as it is earned: it shows in Additional Info and the
  battle report. There are no classes. Grenades are the only items used up in
  battle.
- Dropped gear is only for show: it cannot be picked up, and a squad member's is back in the
  inventory already.
