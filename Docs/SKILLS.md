# Skills

Skills in full: `Scripts/Skills/`, the trees a `Character` holds and learns from, and the Skills
page (`SkillsPage`, `SkillTreeView`, `SkillButton`, `SkillTooltip`). It was split out of
`CLAUDE.md`, which keeps a summary; how a unit takes its character's stats is
`Docs/ROSTER.md`'s. A section named here that is not in this file (Gotchas, Verification, Known
gaps, another subsystem's notes) is `CLAUDE.md`'s.

## How they work

**Skill trees are data, and any shape.** A `Skill` (`Resources/Skills/`) is a stateless `.tres` like
an `Item`: a name, a line of flavour text, an icon and its levels, each with its words and what it
gives. A `SkillTree` places skills as
`SkillTreeNode`s, each with an `id` unique in its tree, a `cell` on the tree's grid (column, row,
from 0 at the top left) and `requires`, the ids of nodes in the same tree that must all be learned
before it can be (`SkillTree.is_open()`). A tree's shape is nothing more than where its nodes sit and what
they require: a column of nodes each requiring the one above is a path, two requiring one node a
fork, one requiring two a join. A skill is kept apart from where it sits so one can sit in several
trees (decided with the user), though no skill sits in two yet. A node's `id` is what a character's
progress keys on, in saves too, so never rename one once in play.

A tree belongs to a `SkillSource`, the base of `Species` (`Resources/Species/`), `SubSpecies`
(`Resources/SubSpecies/`) and `CharacterClass`, each with its tree as a sub-resource in its `.tres`.
A sub-species is a kind of exactly one species (`SubSpecies.species`; decided with the user); a class
has one tree, shown the same whether it is the Main Class or the Multi-Class (also decided). A
`Character` holds one of each, `species`, `sub_species`, `main_class` and `multi_class`, any of them
unset, listed with their titles in `Character.TREES`. Every character is a Human Minor Noble, and
nobody has a class until the player gives them one ("Classes" below). Nothing checks that a character's sub-species is one of their species' kinds: keep
them agreeing.

**Skills are learned by holding a node.** What a character has learned is theirs, like their wounds:
`Character.learned`, the node ids of each tree in the order learned, keyed by the `SkillSource`
resource (not by the column, so a tree's progress follows the species or class, wherever it shows).
It only changes through `Character.learn()`, which spends one skill point a node, every node the
same, and refuses, changing nothing, unless `can_learn()`: the tree is one of the character's own
(`TREES`), the node is in it and not yet taken as often as it can be, everything it requires is
learned, and there is a point to spend. The page learns through `Campaign.learn()`, which refuses
first during a mission, as `equip()` does: a unit will take what its character has learned when the
map loads.

**A skill has a level for each time it can be taken.** `Skill.levels` is a list of `SkillLevel`s
(sub-resources of the skill's `.tres`) in the order they are taken: the first is what learning the
skill gives, each after it what taking it again adds, for more or different benefits each time. A
level has its `description`, the words its tooltip shows, and its `effects`. How often a skill can
be taken is how many levels it has (`Skill.takes()`: at least once, with none, and at most
`Skill.MOST_LEVELS`, 5, the first and four more), so there is no separate count to disagree with
them: a level is added by adding one. They are the skill's, so the
same in every tree that places it, and `SkillTreeNode.takes()` is its node's count. Every take is a
`learn()` of its own, a skill point each, and
`Character.learned` lists the node's id once for each (`times_learned()` counts them), so the list is
still the order things were learned in. A requirement is met by taking the node once, however often
it can be taken (`is_open()` only asks whether the id is there): assumed, not asked of the user, as
is a press of the button taking it once at most, as every hold does. `Ambition.tres` (five levels)
is the Human tree's first node, `ambition`, and `Hardiness.tres` (one level, so no rings: +1
`defense`, which Armor Piercing does nothing to) its second, `hardiness`, which requires it, and `Dexterity.tres` (one level with two
effects, +1 `move_range` and +5 `evasion`) its third, `dexterity`, which requires that, and
`Adaptability.tres` (one level, a `SkillPointGrant` of 5) its last, `adaptability`. That is the whole
Human tree. The Minor Noble tree starts with `MoneyGrubbing.tres` (five levels, each a `CombatGold`:
1, 1, 3, 5 and 5, 15 in all), `money_grubbing`, then `BallisticsSkill.tres` (one level, +10 `aim`),
`ballistics_skill`, which requires it, and `WeaponSkill.tres` (two levels, so one ring: +10
`melee_accuracy`, then +1 `strength`, a level giving a different stat from the one before it),
`weapon_skill`, its last. (VCOM's had one more, Rich Blood, for its markets' rare goods: it did nothing
yet and went with the markets.) Hardiness, Dexterity, Ballistics Skill and Weapon Skill took no code: a
skill of a kind of effect that exists is its `.tres` and its node in the tree. With every node a real skill, the
`Placeholder.tres` they started as is gone.

**What a skill gives is its levels' effects, and a character has those of every level taken.** An
effect is a `SkillEffect` resource in a level's `effects`, and a kind of effect is a subclass, as a
kind of enemy is an `EnemyAI` subclass: `StatBonus` (a `stat` from its list, an `amount`),
`CombatGold` and `SkillPointGrant` (an `amount` each) so far. Levels add up: a character has the
effects of each level they have taken, the earlier
with the later, so a level holds only what it adds (Ambition's five are +1, +1, +1, +2 and +5
`max_health`, +10 in all, as their words say: "An additional +2 HP (for a total of +5 HP)").
`Character.skill_effects()` gathers them, from every node of the character's own trees (`TREES`) by
how often `learned` has it; what was learned of a tree no longer theirs gives nothing.

An effect is one of two sorts, and `SkillEffect` has a method for each, doing nothing unless a kind
overrides it. One sort lasts for as long as the level is had. For it nothing is applied when the
skill is learned, and nothing stored but `learned`: the rules ask the effects when they need an
answer. So far the one question is `bonus_to(stat)`, asked by `Character.total(stat)`:
the character's own stat (the exported property, never changed by a skill or by gear) plus every
effect's bonus to it, less what armor takes off `move_range`. Everything that wants a character's stat reads
`total()`: `Combatant.take_character()` for all seven, so a bonus goes into battle with the unit;
`Character.health` (`total(&"max_health")` less `wounds`), so a level of Ambition raises the most
health and what is left alike, and a wounded character stays as wounded; and the Details page, which
refreshes as it comes into view. A unit copies its stats as the map loads, which is why learning is
refused during a mission.

The next question is `gold_after_combat()`, which `CombatGold` answers with its `amount` and
`Character.combat_gold()` adds up. `Battle._end()` asks it of each unit's character as the battle is
decided, beside their experience, and pays it into their side's purse, which `Campaign` puts in the
roster's gold. Who it asks is the whole rule, decided with the user: only those who fought, so a
character left out of the battle finds nothing however many levels they have, and only those still
standing, so the character must come through the battle. A defeat leaves nobody standing, so
it only ever pays on a win, and it is on top of `Battle.VICTORY_GOLD` and the coins. It reads the character
as the battle ends rather than a copy on the unit: nothing can be learned in between.

The third is `gives_ability(ability)`, which `AbilityGrant` answers for the one it names, and with it
`ability_amount(ability)`, which only an `AbilityBonus` does: "Abilities" below.

The other sort happens once, as the level is taken: `Character.learn()`, having spent the point and
recorded the take, calls `when_taken(character)` on each effect of that level, and what it does is
the character's from then on, with nothing to ask later. `SkillPointGrant` is it: Adaptability's
`skill_points += 5`, so learning it with one point left leaves five (the page's sub-tab count follows,
since it shows progress again after every skill learned). It is not done for a level a character
starts out with in their `.tres`, which goes through no `learn()`: set what it would have given there
too. Nothing undoes it, as nothing unlearns a skill.

A new skill of a kind that exists is only a `.tres`. A new kind of effect is a `SkillEffect` subclass and, if
no method fits it, a new method on the base class
asking what the rules need to know of it, and a call where they need it, over `skill_effects()`.

## Classes

There are four, each a `CharacterClass` in `Resources/Classes/`: **Scout**, **Support**, **Sharpshooter** and
**Heavy**: a name, a line on what it is about (`description`, for whoever is choosing) and a tree, all four of them
filled (a section each below). The rules for having one are the user's (2026-12-29):

- **The Main Class can be changed until a skill of it is learned**, for nothing and as often as wanted. From then
  on it is theirs for good.
- **The Multi-Class opens once a skill of the Main Class is learned**, and can be changed until a skill of its own is.
- It is any class but the Main Class (not said by the user, but a tree cannot be learned twice). Nor is a class ever given
  up for none: also not asked.

`Character` has all of it. `CLASS_SLOTS` names the two properties, `can_change_class(slot)` says whether one is
still the player's to choose, `can_take_class(slot, trained)` whether it may be that one, and `take_class()` takes it.
A species' skill counts for neither. A page goes through `Campaign.take_class()`, which refuses in a mission, as
`learn()` does, and saves. `RosterStore` writes both classes by their paths, so never move or rename one; a roster
saved before there were any reads as having none. A match is sent them with the squad, and `SquadWire` refuses a class
that is none, one that cannot be had yet (`has_fair_classes()`), and skills of a class the character does not have.

**On the Skills page** a class column shows one of:

| | |
|---|---|
| No class, one to be chosen | The `ClassPicker`: a button for each class that can be taken, its line under it |
| A class that can be changed | **Change** beside its heading, and its tree under it. Change puts the picker in the tree's place, the class they have in the accent, and reads **Cancel** meanwhile |
| A class learned from | Its heading and its tree |
| A Multi-Class that is not open yet | A line saying which class a skill has to be learned of first |
| A class with no skills | A line saying so |

Nothing can be chosen, and nothing says so, on a page that is `read_only` or during a mission. Choosing asks
nothing, since it can be undone. Learning a class's first skill builds the columns afresh, as Change has to go and the Multi-Class's
picker to come (`_on_held()`), with the keyboard and the scroll put back; any other only restyles
them. The picker is kept low enough for four classes to be seen at once at 1280x720: a fifth would have to be scrolled to.
The Details page has a **Class** row once there is one, "Scout / Heavy".

### Filling a class's tree

1. Make each skill in `Resources/Skills/`: a `Skill`, a `SkillLevel` for each time it can be taken, and in each level
   its words and its `effects`. A stat is a `StatBonus`; an ability, next.
2. Make the class in `Resources/Classes/`, with a `tree`, and put it in `ClassPicker.CLASSES`: add a `SkillTreeNode` to its `nodes` for each
   skill, with an `id` for good, its `cell` and what it `requires`. All four have the same shape (the user's), three
   across and four down: a base skill at `(1, 0)`, and a path of three under each of `(0, 1)`, `(1, 1)` and
   `(2, 1)`, all three requiring the base. The page draws that as it is, with room for four rings on every node.
   `Scout.tres`, `Support.tres`, `Sharpshooter.tres` and `Heavy.tres` are ones to go by.
3. `README.md` ("Battles") says what each skill does.

As soon as a class has one skill, whoever learns it is settled in that class, for good, in rosters already saved too.

### Abilities

Something new a character can do, or a rule bent for them, is an ability: a name (`StringName`) that a skill's
level gives with an `AbilityGrant`. What it does is written where it happens, which asks for it by that name, a constant
in `Abilities`:

- **How good it is** is how many levels they have of it: give the same ability in every level that betters it, and
  `Character.ability_level(ability)`, and so `Combatant.ability_level()` and `Unit.ability_level()`, count them. 0 is
  not having it.
- **One that comes in amounts** (+2 Evasion for each enemy in sight) is an `AbilityBonus`, an `AbilityGrant` with an
  `amount`, added up over the levels as a `StatBonus` is: `Combatant.ability_amount(ability)`. So the numbers are the
  skill's, in its `.tres`, and a level holds only what it adds: 2 and then 3 for the 5 its words say.
- **A rule bent** asks the `Combatant` in the rules (`HitChance`, `Battle`, `Combatant.move_tiles()`, ...), which the
  battle and the map both run, so what the player is shown and what happens agree.
- **An action given** is a `UnitAction` (`CLAUDE.md`, "Actions are nodes") with `required_ability` set in its
  `_init()`: it is on the bar only for units that have it. Its order is a method of `Battle`'s and a word in
  `Battle.ORDERS`, and that method has to ask `ability_level()` again, since an order may come from anyone. A state it leaves on
  the unit (aiming, spotted) goes on the `Combatant`, in `facts()`, `take_facts()` and `_standing_of()`
  (`Docs/MULTIPLAYER.md`).
- **One that helps whoever is near** its character asks `LineOfSight.help_near(unit, ability)` for the unit helped: the
  most anyone on its side within `NEAR` (4) tiles gives, itself among them. It needs an amount (`AbilityBonus`).
- Raise `MatchServer.VERSION` for any of them.

The computer's units have no character, and so no abilities.

## The Scout

The first class filled, in the user's words (2026-12-30). Each skill is a `.tres` in `Resources/Skills/` and an ability
in `Abilities`:

| Path | Skill | Levels | What it gives |
|---|---|---|---|
| Base | **Mobility** | 4 | +1 / +2 / +3 Move on the first move of a turn; then +1 Move, and +2 on the first move |
| Left | **Elusive** | 2 | +2 / +5 Evasion for each enemy its character sees |
| | **Lightning Reflexes** | 1 | The first overwatch shot at them each turn misses |
| | **Hit and Run** | 1 | A free move for every kill on their own turn |
| Middle | **Flanker** | 4 | +1 / +2 / +5 / +10 damage with a gun against flanked targets |
| | **Target Rich** | 2 | +2 / +5 Aim for each enemy they see |
| | **Opportunist** | 2 | +2 / +5% chance of a critical hit with a gun for each enemy they see |
| Right | **Bladestorm** | 1 | A strike, as a reaction, at an enemy walking next to them |
| | **Parry** | 1 | Ignores a melee hit, as a reaction, and strikes back |
| | **Charge** | 1 | A free move as part of a strike |

- **Mobility** is `Combatant.move_tiles()`'s, whose first move of a turn (`moves` 0) has `ability_amount()` more, and so
  every reach, price and preview has it. The last level's -1 of the ability and +1 `move_range` make +1 always and +2 on the
  first out of the +3 before it. A move is an action spent walking, so only the first action's worth of a long walk has it
  (`Docs/ROSTER.md`, "Armor"), and the Details page writes it "6, then 4".
- **Enemies seen** are those the character sees with their own eyes (the user's): alive, within `sight_range` and with a
  clear line, `LineOfSight.enemies_seen()`, fog of war or not. What the rest of the squad sees counts for nothing. The odds
  have a term of the skill's name, worked out from where the character is as the attack is made: at the tile a
  Charge ends on, or a walker has got to.
- **Elusive** comes off shots and strikes alike, as Evasion does. **Target Rich, Opportunist and Flanker are for guns
  alone** (the user's); a melee weapon keeps its own chance of a critical hit. That chance is worked out with the odds,
  `HitChance.Estimate.critical`, and is what is rolled.
- **Flanker** is part of the weapon's own damage as far as a `Blow` goes: added after the roll, half as much again when
  critical, before armor. It has a row of its own on the attack panel. Flanked is `Shot.flanked`: a target in the open is not.
- **Lightning Reflexes**: the prompt of whoever holds overwatch says 0% and names it (the user's), by
  `Estimate.rule_out()`, for every round of a machine gun's burst, `BURST_LEAST` or not. One shot a turn, whosever turn: `Combatant.slipped`
  is set as the first is fired, and cleared as any turn begins. A Bladestorm is no shot.
- **Hit and Run**: `Combatant.free_moves`, one for every kill on their own turn by whatever means, a grenade's two being
  two, but not by a reaction (a riposte on their own turn). They go before actions as a walk is paid for (`spend_moves()`),
  so `moves_left()` says whether there is any walking left, not `actions`, and are lost as the turn ends. The tiles they
  reach are green, and a green arrowhead (`FreeMoveBadge`) is on the card for each.
- **Bladestorm, Parry and Charge** are `Docs/MELEE.md`'s.

**Decided with the user** (2026-12-30): Bladestorm being always ready, and not an action to take; whom "visible" goes by;
a free move for every kill, on their own turn; 0% shown, and why; the middle path for guns only; no -15 on Bladestorm's strike or a
riposte; and the computer's units not being taught to strike or go on overwatch yet.

**Decided without asking:** every name but Mobility's and Bladestorm's, and every flavor line; that what is lost with the
turn is the free move, not kept; and everything under "Decided without asking the user" in `Docs/MELEE.md`.

## The Support

The second class filled, in the user's words (2026-12-30), in the same shape and made the same way:

| Path | Skill | Levels | What it gives |
|---|---|---|---|
| Base | **Stopping Power** | 4 | Shots and strikes that hit have a 5 / 10 / 15 / 20% chance to stun whoever they hit |
| Left | **Field Medic** | 4 | Medkits they carry, or are healed with, heal 1 / 2 / 3 / 5 more HP |
| | **Well Stocked** | 4 | Each medkit they carry, or are healed with, can be used 2 / 3 / 4 / 5 times a battle |
| | **Long Toss** | 4 | Medkits they carry, or are healed with, can be used on any ally in sight within 4 / 8 / 12 / 16 tiles |
| Middle | **Mark** | 4 | An action: until their side's next turn, everyone on it attacks the enemy marked at +5 / 10 / 15 / 20 to hit |
| | **Weak Points** | 4 | Their marks also give +5 / 10 / 15 / 20% chance of a critical hit |
| | **Tracer Rounds** | 2 | The first enemy they shoot at each turn is marked before the shot is fired; then every one is |
| Right | **Covering Fire** | 3 | Overwatch shots by them, and by allies within 4 tiles, are at -10 / -5 / 0 to hit instead of -15 |
| | **Crossfire** | 4 | The same shots do +1 / 2 / 3 / 4 damage |
| | **Vigilant** | 1 | A second reaction every turn |

- **Stopping Power** is one roll an attack (the user's), once it is over, if any of it hit: `Battle._rolls_stun()`, of
  `Combatant.stun_chance()`. So a machine gun's burst has no better a chance than one round, and a hit that armor or a
  shield stopped can still stun. It is for shots and strikes, reactions among them, never a grenade (the user's). **Everyone an axe
  cleaves through may be stunned too** (the user's, 2026-12-30), each by a roll of their own (`Battle._stun()`); nobody grazed. Without the
  skill nothing is rolled. A critical strike stuns as ever, and being stunned twice is no worse than once (`Docs/MELEE.md`).
- **Field Medic, Well Stocked and Long Toss** go by whoever carries the medkit and whoever is healed with it, the better of the two and only
  once (the user's, 2026-12-30): `Combatant.medkit_skill()`. The rest is `Docs/MEDKIT.md`'s ("With a Support's skills").
- **A mark is a state on whoever is marked**, `Combatant.marks`: for each side that marked them, what its attacks on them gain, to hit
  in `x` and critical in `y`, worked out as the mark is placed (`mark_of_its()`). `HitChance` reads it for shots and
  strikes alike (the user's), as a term named **Marked** and in `Estimate.critical`, whoever on that side attacks (the user's, the
  critical chance too). A grenade, never rolled, gains nothing. Marked by two, they are worth the best of each number, never both
  added up (`take_mark()`; the user's), and marking somebody for no gain is refused (`would_gain_from()`). A side's marks are over
  as its own next turn begins, so they last through the other's, for reactions (`Battle._begin_turn()`, `lose_marks_of()`), whether or
  not whoever placed them still stands.
- **Whom they can mark** is anyone they could shoot at with any gun they carry, `LineOfSight.could_shoot()`: seen by their side, a
  clear line, and in the gun's reach. It needs a gun, but no round in it and no actions but its own
  (`Battle.MARK_COST`, 1). The action is `MarkAction` (`Docs/HUD.md`, "Marking").
- **Tracer Rounds** marks before the shot (the user's), hit or miss, so that shot has the bonus, and the odds shown count it
  (`HitChance.for_shot()` asks `Combatant.marks_by_shooting()`); the attack panel says "Marks them as it is fired". The first of
  a turn goes by `has_shot`, which any shot sets and every turn's start clears, whoever's it is, so a reaction can be
  the first shot of the enemy's turn. A strike marks nobody.
- **Covering Fire and Crossfire** go by `LineOfSight.help_near()`: the best that anyone living on the shooter's side
  within `NEAR` (4) tiles has, themself among them (the user's), measured across the ground as sight range is, with whatever
  is in between. Two never add up (the user's). It is worked out where the shooter stands as the shot is taken, and only for a shot
  on overwatch: Bladestorm and Parry have no penalty to take off. Crossfire's damage goes on every round that hits, as Flanker's does, so
  a machine gun's five can each have it, and is half as much again when critical. Overwatch's caption says the penalty and the damage there.
- **Vigilant**: `Combatant.reactions`, refilled to `reactions_per_turn()` at the start of each of their turns. Overwatch holds all that are
  left, and lasts until the last is spent, on whatever: both shots may be at one enemy's walk (the user's), or one may go on Raise Shield,
  Bladestorm or Parry. With nothing left to fire, it ends at once. More reactions from elsewhere are another
  `AbilityBonus` of `vigilant`, or a term in `reactions_per_turn()`, and nothing else: the card draws as many as there are.

**Decided with the user** (2026-12-30): one stun roll an attack; grenades never stunning; marks for strikes too, and
their critical chance for everyone on the side; the mark before the shot; two overwatch shots from one overwatch, at the same
enemy if wanted; the overwatch skills helping their own character; the best of two Supports counting, not both; and, once it was
played, the medkit skills going by carrier and healed, and stuns reaching those cleaved.

**Decided without asking:** every name but Mark's, and every flavor line; +20 as Mark's last level, as their message had it,
where their notes (`Skills.txt`) say +25; what a mark is worth being fixed as it is placed; needing a gun to mark, but no round;
and everything under "Decided without asking" in `Docs/MEDKIT.md`, "With a Support's skills".

## The Sharpshooter

The third class filled, in the user's words (2026-12-30), in the same shape and made the same way:

| Path | Skill | Levels | What it gives |
|---|---|---|---|
| Base | **Aim** | 3 | An action: their shots are at +10 / 20 / 30 to hit until they move |
| Left | **High Ground** | 4 | With a sniper rifle, +1 / 2 / 3 / 4 to hit for every level they are above their target, over what everyone has |
| | **Plunging Fire** | 4 | With a sniper rifle, shots do +1 damage for every 2 levels above / 1 a level / 3 for every 2 / 2 a level |
| | **Keen Eye** | 4 | Shots ignore 5 / 10 / 20 / 30 of what cover and hunkering down take off |
| Middle | **Hair Trigger** | 4 | Overwatch is also for an enemy about to shoot / throw a grenade / use a medkit / strike |
| | **Clean Kill** | 2 | A kill on their own turn gives back an action; then one by a reaction gives that back, and overwatch goes on |
| | **Quickdraw** | 2 | The first shot each turn costs 1 action less; then none |
| Right | **Low Profile** | 1 | Half cover is full cover to them |
| | **Go to Ground** | 1 | Hunkers down for nothing at the end of a turn they attacked nobody in, if in cover |
| | **Dug In** | 1 | The same after any turn |

- **Aim** is a state on the unit, `Combatant.aiming`, worth `aim_bonus()`, a term named **Aiming** in every shot of its, by either gun and
  in reactions. Whatever moves the unit ends it, as hunkering (`Combatant.lose_footing()`: a walk, a push, a fall; stepping out to shoot is
  no move), and nothing else does: it goes on from turn to turn. Being for shots, it needs a gun, and a unit that is aiming is not offered it
  again. `AimAction`, `Battle.AIM_COST` (1); the card's badge is `AimBadge`.
- **High Ground and Plunging Fire** are for sniper rifles alone (the user's, 2026-12-30), guns tagged `Item.SNIPER`: Height itself is any
  gun's. They go by `Shot.levels_above()`, from the tile the shot is taken from to the target's own, and never below 0, so
  shooting uphill costs what it always did. Plunging Fire is an amount in **half points a level** (1, 2, 3, 4), the sum rounded down
  (`Blow.plunging_on()`): 1 for every 2 levels is 0 at one level, and 3 for every 2 is 4 at three. It is in what a critical adds half to.
- **Keen Eye** is points off the penalty and not a share of it (the user's), at most what the cover takes off with **Hunkered**, which is part of
  the cover (the user's, 2026-12-30): at 30, half cover's 20 is gone and full cover is 10, or 10 and 30 hunkered.
- **Hair Trigger** is "Firing first" in `Docs/SHOOTING.md`. The levels' order is `Combatant.TRIGGERS`.
- **Clean Kill** counts every kill, by any weapon or a grenade: `Battle._reward_kill()`. An action comes back up to the turn's number
  (the setter of `Combatant.actions`), and only on the unit's own turn for a kill that was no reaction. A reaction comes back by `regain_reaction()`, on
  whoever's turn, with overwatch if it was on it and has a round left. The message that tells of the kill has it in `regained`, so the
  card shows it spent, and then back as the kill is seen.
- **Quickdraw** is in `Combatant.shoot_cost()`, and is for the first shot of the turn with *any* gun, where `additional_attack_actions` counts each gun apart. With a cost of 0
  Shoot is offered with no actions left, and `Battle._after_action()` ends no turn while anyone has such a shot at somebody
  (`_has_free_shot()`), as the user has it. Overwatch costs what it did and counts as that shot (`count_shot()`).
- **Low Profile** is `Shot.low_profile`: `Shot.cover` is `HIGH` though what is there is low, so flanking, hunkering and all else go
  by full cover, and the panel says why the number is what it is (**Cover** −20, **Low Profile** −20). It does nothing to sight: low cover hides nobody.
- **Go to Ground and Dug In** are `Combatant.digs_in()`, asked of the side whose turn ends (`Battle._dig_in()`), which the next `turn` message
  tells (`dug_in`). It takes what Hunker Down would, cover or a Tower Shield, and no actions. `Combatant.attacked` is set by a shot, a strike or a throw,
  and cleared as every turn starts, anyone's, so a reaction in the enemy's turn is no attack in the unit's own.

**Decided with the user** (2026-12-30): firing before the enemy acts, whose action never happens if they die; enemies' reactions setting
it off too, on anyone's turn, so two Sharpshooters may go on until one side has no reactions; Keen Eye in points; and a free shot needing no
action, holding the turn open, and given up by overwatch.

**Decided without asking:** every name but Aim's, and every flavor line; Aim being for guns, and lasting over turns; a grenade counting as an attack for Go to
Ground; a Tower Shield counting as cover for it; the first shot of a turn being any gun's; and a kill by
grenade or blade counting for Clean Kill.

## The Heavy

The last of the four, in the user's words (2026-12-30):

| Path | Skill | Levels | What it gives |
|---|---|---|---|
| Base | **Strong Arm** | 4 | Grenades thrown 1 / 2 / 3 / 5 tiles further |
| Left | **Vigor** | 4 | +1 / +2 / +3 / +5 HP, in all |
| | **Unburdened** | 1 | Armor takes nothing off Move |
| | **Stalwart** | 4 | +1 / +2 / +3 / +4 Defense |
| Middle | **Bandolier** | 2 | Each grenade equipped can be thrown 2 / 3 times a battle |
| | **Firepower** | 4 | +1 damage with grenades; and with every round of a machine gun; and with every other two-handed gun; then +2 with all of them |
| | **Unleash** | 1 | An action: fire at one enemy until the magazine is empty, for 3 actions |
| Right | **Brute Strength** | 4 | +1 / +2 / +3 / +4 Strength |
| | **All Out Attack** | 1 | An action: strikes do double damage this turn; until the next no Armor, Defense, Evasion or cover |
| | **Giant's Grip** | 2 | Carry two two-handed melee weapons; then any two two-handed weapons |

- **Strong Arm** is `Combatant.throw_range()`: `Throwing.RANGE` and the amount. The arc, the tint, the check in `Battle._order_throw()` and
  Additional Info all ask it, never the constant (`Docs/GRENADES.md`).
- **Vigor, Stalwart and Brute Strength** are `StatBonus`es, and took no code. What each level says is the total (the user's), so it holds the
  difference: 1, 1, 1 and 2 for the +5. Vigor raises what is left as well as the most, as Ambition does.
- **Unburdened**: `slowing_armor()`, `Character`'s and `Combatant`'s, is the armor worn or none with the skill, and is what every sum of
  tiles reads. The armor's Armor is as it was.
- **Bandolier** is the number of throws in each grenade, `Combatant.grenade_uses()` (`Docs/GRENADES.md`).
- **Firepower** is `Combatant.firepower(item)`, asked by `Blow.of_shot()` and `of_blast()`, after the roll as Flanker is: half as much again of it when
  critical, before armor, and a row of its own on the panel. **Each source counts once**: a machine gun is two-handed too, and has 1, not 2, at the third
  level. A Pistol never has any. It is on every round of a burst.
- **Unleash** is `Docs/SHOOTING.md`'s, "Emptying the magazine".
- **All Out Attack** is two states on the `Combatant`, set by `go_all_out()`. `doubling`, till its side's turn ends, is what `Blow.of_blade()` reads: the
  whole hit twice over, before a critical hit's half (`Docs/MELEE.md`, "One hit, in order"). `all_out`, till its own next turn starts, takes the rest away wherever
  it is asked for: `armor_value()`, `defense_value()`, `evasion_value()` (Elusive with it, which is Evasion), `can_raise_shield()`, hunkering in every
  way there is, and the cover in `LineOfSight.find_shot()`, which finds them in the open and so never flanked. Whoever was hunkered gets up, and a shield already
  up comes down. It needs a melee weapon.
- **Giant's Grip** is asked by `Character.two_hander_barring()` alone (`Docs/ROSTER.md`, "Equipment"), so the level has to be learned before the second
  weapon is put on, and a squad sent to a match has its skills read before its gear is judged.

**Decided with the user** (2026-12-30): every grenade staying with its character between battles, everybody's, with or without the class; Unleash emptying
the magazine though its target fall, and every shot of it being an attack of its own, to stun with and to be fired first at; and shields and hunkering giving
nothing after an All Out Attack, a Tower Shield's either.

**Decided without asking:** every name but Unleash's and All Out Attack's, and every flavor line; a machine gun counting once for Firepower; the doubling being of all the hit
(Strength, Puncture, Blunt and the +2 of a slam) and before a critical, of grazes and cleaves too; its ending with the turn, so not for a Bladestorm on the enemy's; that a target
all out is In the Open rather than flanked; what Unleash does when the target can no longer be seen; and that Quickdraw does not make it cheaper.

## The Skills page

The Skills page has a column per `Character.TREES` entry, its share of the width from
`SkillsPage.SHARES`, and is rebuilt for every character, a column headed by its source's
`display_name` ("Human"), or by its plain title ("Species") with no tree under it while the
character has none. A new kind of tree is a `SkillSource` subclass, a `Character` property and a
row in `TREES` (and in `SHARES`, unless 1 will do). Each tree is a `SkillTreeView`,
which places its `SkillButton`s itself by their cells (`GAP` apart) rather than in containers, and
draws every link as an elbow: down from the node required, across just above the row of the node
requiring it, and down into it, so a path is a straight line; lit once the node required is learned.
A button with rings is bigger (`SkillButton.size_of()`: `RING_GAP` + `RING_WIDTH` more each side a
ring, 84 across with four against 44), so cells are not all one size: a column is as wide as its
widest button, and a row as tall as its tallest button in any tree on the page
(`SkillTreeView.row_heights()`, which the page works out over every tree it is about to show and
hands to each view), so the trees' rows stay level across the columns. Each button sits in the
middle of its cell, and a link runs from the bottom of one button to the top of the other, outside
their rings.
A link to a node on the same row or higher, which a tree should not need, is a straight line between
them. It warns of two nodes with one id, and of a requirement the tree lacks; nothing stops two
nodes sharing a cell. A button is a circle (it takes the mouse only inside it, `_has_point()`) that
draws itself, its theme's boxes all empty, so the fill can go under its face: its skill's icon,
dimmed while locked, or its rank (its row, from 1). The arrow keys are pointed from a button as
it takes focus, once the trees are laid out, at the nearest button that way (`_nearest()`): up and
down within its own column, left and right on across the columns, the buttons for choosing a class among them. With none to the left or right it stays
put; with none above or below, the key is left to Godot, which takes up back to the sub-tabs and down
to whatever lies under the page: the buttons along the bottom of the main menu's Characters tab, and in
the pause menu nothing.
Down from the sub-tabs goes back to the selected node.

**The trees scroll under their headings** (asked for by the user, for VCOM's squad menu, whose footer left
them too little room). The headings are a row of their own (`_headings`), and the trees another
(`_columns`) in a `ScrollContainer` (`_scroll`) under it, which scrolls once they run past the
bottom of the page: with the mouse wheel over them, by the bar beside them, and, being
`follow_focus`, to bring the node the keyboard or the d-pad moves on to into sight, so every node
can be reached without a mouse. The bar's room is kept clear beside the trees whether it shows or
not (`SCROLL_MODE_RESERVE`), and the headings are kept as clear of it, so nothing shifts as it comes
and goes. The two rows are laid out apart, so each column's heading and tree are both made as wide as
the wider of the two (`_add_column()`), and the rows then share the width out alike; the gap under a
heading is part of it (its label's bottom margin), so the dividers between the columns run unbroken
from the headings down through the trees. A new character's trees start at the top. Decided without
asking the user: the headings staying put rather than scrolling away, and the bar's look, Godot's
own.

A node is learned by holding it down, with the mouse or Enter / Space
(`SkillButton.HOLD_TIME`, 2 s, decided with the user): it fills like a
clock's face, from the top round clockwise, a sector drawn under its face. That is the first time it
is taken. A skill that can be taken again has a ring round the circle for each further time, drawn
dim from the start, and once it is taken a hold draws the innermost ring not yet lit round instead,
the same way, from the top clockwise (decided with the user: the circle first, then the rings from
the inside out); `SkillButton.taken`, which `show_learned()` sets, says which. The rings are part of
the button, so a press on them counts. Let go early it drains;
full, it emits `held`, empties and stays empty until let go, so a press learns one skill at most. It
fills only while the page has set it `learnable`, which `_show_progress()` sets for every node from
`can_learn()`, and never in a mission; any other node can still be pressed and selected,
and nothing happens. On `held` the page calls `Campaign.learn()` and `_show_progress()` again, which
restyles every tree (`SkillTreeView.show_learned()`: learned, open or locked, links lit) in place,
rather than rebuilding, so the selection and the keyboard stay where they were. Nothing on the page
says how to learn, or why a node will not fill (a mission, no points): a help line under the trees
was taken out at the user's request, for now.

A button is not a toggle: holding a toggle button reads as pressed whether it is held or not
(`get_draw_mode()`), which the fill depends on. So the page keeps the selection itself, `_selected`,
moved as a button takes focus (a click or the arrow keys), and sets the button's `selected`, which
fills its circle a shade lighter: blended toward `SELECTED_COLOR`, a near white, by `SELECTED_BLEND`
on a dark circle and by `SELECTED_LEARNED_BLEND` on a learned one's gold, where as little would not
show. That fill is all that shows where the keyboard is (asked for by the user in place of a white
ring round the node, which they had taken out), and it is not the accent, which is kept for what is
learned and being learned. It stays on the selected node while the keyboard is up on the tabs, as a
selected character's frame does, since Down comes back to it. Changing character clears
it. The page also titles its own sub-tab, "Skills (2)" from
`Character.skill_points`, again after every skill learned. It reads `Campaign` only once a character
is shown: the pause menu builds its pages before that autoload exists.

**A skill's tooltip is the page's own panel, not Godot's.** A built-in tooltip only follows the mouse,
and a skill's has to show for the keyboard too, so `SkillsPage` owns one `SkillTooltip`, a child added
after the columns so it draws over the trees, and a `SkillButton` has no `tooltip_text`. Its parts,
from the top, are the user's: the skill's name; its `flavor`; "Current:" and `Skill.describe(taken)`,
once the character has taken it; "Next:" and `Skill.describe(taken + 1)`, while a level is left to take,
whether or not it can be taken now (locked, or no points). A part with nothing to say is left out.
It is `WIDTH` (300) wide and as tall as its text: every label has its wrap width as its minimum
width, so it knows its height the moment its text is set and `reset_size()` fits the panel there and
then, with no frame's wait for a container. It never takes the mouse, so a node under it can still
be hovered and held.

Whose it is: the node with the keyboard (`_focused`, kept from the buttons' `focus_entered` /
`focus_exited`) when a key was pressed more recently than the mouse did anything, else the node under
the mouse (`_hovered`), else nobody and it hides. The page's `_input()` notes which was used last
(`_by_keyboard`), before either moves anything, so arrowing about with the mouse left lying on a node
shows the keyboard's node, and a nudge of the mouse hands it back. It hides once the keyboard goes up
to the tabs, though the node stays selected, and while its node is scrolled out of sight, as the wheel
can scroll the one under the mouse. `_show_tooltip()` places it to the node's right, top to
top, `TOOLTIP_GAP` off, or to its left where that would run off the page, and never below the page's
bottom; `_show_progress()` calls it again, since a level just taken changes what it says, and so
does every move of the trees (`_columns.item_rect_changed`), so it follows its node as they scroll.
It is a child of the page, not of the scroll, which would cut it off at its edges.

## Its scripts

`CLAUDE.md`'s Layout lists every script in a line or two; here are `Skills/`'s in full, and the
Skills page's.

```
  Skills/
    Skill.gd           Resource: one ability, display_name, flavor, icon, levels (a SkillLevel for each time
                       it can be taken, at most MOST_LEVELS, 5), takes(), level(), describe(); shared by every
                       tree placing it
    SkillLevel.gd      Resource: one level of a skill: description (its words), effects (what it adds)
    SkillEffect.gd     Resource base: one thing a level gives; bonus_to(stat), gold_after_combat() and gives_ability() (asked
                       while the level is had), when_taken(character) (done once, as it is learned); nothing
                       unless a kind says
    StatBonus.gd       SkillEffect: amount added to one stat (max_health, defense, move_range, aim, ...)
    CombatGold.gd      SkillEffect: amount of gold for the party after a combat fought in and survived
    AbilityGrant.gd    SkillEffect: an ability, by its name; gives_ability()
    AbilityBonus.gd    AbilityGrant: one that comes in amounts, added up over the levels; ability_amount()
    Abilities.gd       the abilities' names, a constant each
    SkillPointGrant.gd SkillEffect: amount of skill points handed over as the level is taken
    SkillTreeNode.gd   a place in a tree: id, skill, cell (column, row), requires (ids in the same tree); takes()
    SkillTree.gd       Resource: nodes; find(), extent(), is_open() (everything it requires learned, once)
    SkillSource.gd     Resource base for whatever gives a character a tree: display_name, tree
  UI/
    SkillsPage.gd      a column per Character.TREES entry (SHARES: widths 1:1:3:3), headed by the character's
                       SkillSource or the plain title, rebuilt per character; the trees scroll under the
                       headings, following the keyboard; learns a node once it is held;
                       the selection; arrow keys to the nearest node; the SkillTooltip beside the node under
                       the mouse or the keyboard, whichever was used last; titles its sub-tab "Skills (N)"
                       with the character's skill points
    SkillTreeView.gd   one SkillSource's tree: a SkillButton on each node's cell (columns as wide as their
                       widest, rows as tall as row_heights() says), elbow links to the nodes each requires;
                       show_learned() restyles both
    SkillButton.gd     a circle styled locked / available / learned, a ring round it for each time its skill
                       can be taken again (size_of()); its skill's icon or its rank; held for HOLD_TIME while
                       learnable, the circle fills like a clock, or once taken the next ring out, and it emits
                       held; selected (its circle filled a shade lighter)
    ClassPicker.gd     the classes a character can take in one of their slots, a button and a line each; chosen;
                       CLASSES, every class there is, in order
    SkillTooltip.gd    the panel beside a node: the skill's name, its flavor, "Current:" the level taken,
                       "Next:" the level to come; show_skill(skill, taken)
```

## Known gaps

- Every unit type has the same two trees, a Human's and a Minor Noble's, dwarves and Dark Ones among them.
- Every take costs one skill point, and nothing unlearns one.
- **Parry and Lightning Reflexes do nothing against the computer yet**: its units never strike nor go on overwatch. They
  come up between two players. All of the Support's work against it, as it walks into overwatch and can be marked and stunned, and all
  of the Sharpshooter's but the last three levels of Hair Trigger: its units shoot, and never throw, heal or strike. All of the Heavy's works against it.
- A character given Giant's Grip's second weapon by hand, in a unit type's `.tres`, has to be given the skill too: nothing checks it there.
- Nothing shows where a stat's total comes from: the Details page gives the total alone. A level's
  words and its effects are written separately, so nothing keeps them agreeing.
- A pie's straight edges are not antialiased. A skill's tooltip lies over whatever is beside its
  node, the next tree's nodes among them, for as long as the keyboard is on the node.
- The trees scroll only up and down: trees wider than the page's width, which no character's are,
  would run off its side. The wheel scrolls them only with the mouse over them, not over their
  headings, and no stick scrolls them on the gamepad: they follow the d-pad's focus alone.
