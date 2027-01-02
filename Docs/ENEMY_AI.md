# The enemy AI

How the computer's units decide what they do, what they bring to a battle and how both are changed: `Scripts/AI/`,
`Resources/AI/`, `Resources/Enemies/`, `EnemyType` and `Loadout`. `CLAUDE.md` keeps a summary. A section named here
that is not in this file (Gotchas, Verification) is `CLAUDE.md`'s.

## How it works

**An AI only decides, and can do nothing a player could not.** On the computer's turn `Battle._play_computer()` takes its units
one by one and has each one's `EnemyAI` (`Combatant.ai`) think over what it does next, once for each thing it does. What it comes to is an
`AIAction`: an order, in the shape a player's game would send it, which `Battle._carry_out()` gives to the same `_act()`. So it is checked,
charged for, rolled, settled and told like anybody's, and the map shows it as it shows another player's. One that is refused is a
mistake in the AI: it says so with a warning, and the unit does nothing more that turn. None does more than `Battle.MOST_DEEDS` (12) things.

**It knows only what its side sees** (the user's). `Intel`, one for each of the computer's sides (`Battle.Team.intel`), has a
`Contact` for every enemy: where it is while it is seen (`LineOfSight.is_revealed()`, so with the fog off everyone is), where it was last
seen after that, and a guess once that place has been looked at and found empty: the nearest to it by foot that nobody has looked
at lately, a different one for each. It looks again after every message and on every tile of a walk, so somebody who crosses a gap is known to have gone that
way, and whoever attacks gives away where they are. Before anybody has been seen they are taken to be where they started. `trust_in()` says how
much a sighting is still worth, 1 while it lasts and less every turn after. Nothing in `Scripts/AI/` may ask an enemy's `position`: it asks the `Contact`'s `tile`.

**The rules answer every "what if".** `Tactics`, made for each decision, imagines the enemies where they are taken to be and the unit on some tile
(`Combatant.pinned`: `imagine()`, `stand_at()`), and asks `LineOfSight`, `HitChance` and `Blow` what comes of it. So cover, height, flanking, distance,
armor, shields, critical hits and bursts all count exactly as they will, and a change to a rule changes the AI with it. `Prospect` adds
an attack up, roll by roll: the damage to expect, and how likely it is to down them. Whoever imagines has to `come_to()` before anything else happens.

**Everything is weighed in points of health**: an attack is worth the damage it may be expected to do, a place costs what may be expected to be done
to the unit there next turn (`Tactics.threat_at()`). A `Temperament` says what else is worth how much.

**A turn is planned, and only the first thing in the plan is done** (`TacticalThought`). It glances at every tile in reach, by what is quick to work
out, and looks properly at the best 36 (`TacticalAI.breadth`), at those a behavior asks for and at where the unit is. Of two kinds of plan it takes the best: go
somewhere, or stay, and do there what there are actions left for; or do something here first and then go and settle down. After it has been done, it thinks again.

**It thinks a little each tick** (`Battle.THINKING_USEC`, 5 ms), about 45 ms for a decision, so the game never stops for it. Nothing happens in the battle
meanwhile, so what it decides is the same however it is cut up, and a seeded battle replays exactly.

### The pieces

| | |
| --- | --- |
| `EnemyAI` | The base: `think(tactics)`, or for one that needs no time `choose_action(tactics)`, and `choose_reaction(shots)` |
| `TacticalAI` | The one in use: a `Repertoire`, a `Temperament` and a breadth. Every `.tres` in `Resources/AI/` but `Repertoire` is one |
| `Repertoire` | The behaviors and considerations there are. All share `Resources/AI/Repertoire.tres` |
| `AIBehavior` | One thing it can do: what there is of it to do from a tile, each an `AIOption` with its cost, its worth and how it starts. `order` is its place in a turn, `is_for_staying` that it is lost by moving on |
| `AIConsideration` | One thing that speaks for or against a tile. `is_quick` ones are asked of every tile in reach |
| `Temperament` | The numbers they all go by |

The behaviors are `ThrowBehavior`, `TreatBehavior` (medkits, and getting the downed up), `StrikeBehavior`, `ShootBehavior`, `ReloadBehavior`, `HunkerBehavior` and
`OverwatchBehavior`, in that order; the considerations `DangerConsideration` (the threat there, and overwatch on the way), `CoverConsideration`,
`RangeConsideration` (as near as it likes, by what it carries; towards where somebody is thought to be, when nobody is seen) and `CompanyConsideration`.

### Overwatch

The computer's units go on overwatch and fire at a player's walk. Nobody waits for them: once no player has a word on the walk, `Battle._go_on_walking()` asks
each of them that is watching (`EnemyAI.choose_reaction()`), and the first to fire does so as a player's reaction would, through `_shoot_at_walk()`; then it is
asked again for what is left of the walk. The choice is handed the shots on the whole walk, but goes by no more than a player has:
it takes the first of at least `good_reaction_chance` (60%), or else the last before the walker goes out of sight or stops. They are left out of the `watch` players are
told of, so no window opens for them. Shields they raise at once, as before.

### Patience

Two sides waiting for each other round a corner would wait for good. So for every turn in which nobody has been hurt a unit makes less of danger and of lying in wait
(`Tactics.patience()`, by `Temperament.impatience`), until it comes out.

## What they bring

**Each unit type has an `EnemyType`** (`Resources/Enemies/<faction>/<type>.tres`, listed by `Faction.enemies`): the type, the AI it fights with and a few
`Loadout`s, of which every unit draws one. A loadout is edited in the inspector, slot by slot, with a `weight` for how often it comes up.
`Combatant.take_type()` puts it on, armor's penalty to Move included. They have learned nothing, so have no skills.

- **Worth about what the type costs to hire** (the user's), from 6 gold for a Cultist's to 37 for a Lord's. `Loadout.price()` says. They were cut to that when the prices changed
  (2027-01-01), by most of the Light Armor and grenades. A Breaker's go over, at up to 30 for a type of 20: that is what a heavy melee weapon alone costs. A shield is not counted: at 40 gold it is worth more than anybody who carries one costs.
- **No more than one shield between them, a Steel Shield, and never a Tower Shield** (the user's, 2027-01-01). `Campaign._field_faction()` counts them
  (`MOST_ENEMY_SHIELDS`): once somebody has drawn a loadout with one, the rest draw from those without (`Loadout.has_shield()`). So every type needs a loadout without a shield.
  Only the Guardian, the Freeknight and the Legionnaire have any with one.
- **Nobody wears more than Light Armor, an Armor of 1** (the user's, 2027-01-01, for now). Before that some wore Chainmail. A type's own Defense (2 for a Guardian and a Lord, 1 for a Chosen) and a raised shield
  come on top. Going heavier later, mind that a Rifle does 4 to 6: with Armor and Defense at 4 it hardly hurts anybody, and a new roster has little else.
- Nobody has a pistol as their only weapon but for a Cultist with grenades and a sword: it does nothing to anyone in armor with a shield.

| AI | For | In short |
| --- | --- | --- |
| `Steady` | Infantry, Initiate, Guildgunner, Legionnaire, and units a map places itself | Every number as `Temperament` has it |
| `Skirmisher` | Raider, Freeknight, Chosen, Lord | Bolder, and closes in |
| `Sharpshooter` | Marksman | Careful, keeps its distance, often on overwatch |
| `Brawler` | Breaker | Gets next to somebody |
| `Bulwark` | Guardian | Goes ahead, near the others, and helps them up |
| `Fanatic` | Cultist | Hardly minds being hurt, nor who its grenades catch |

## Recipes

**Making enemies harder or easier.** Change the numbers, not the code: `breadth` (fewer places looked at plays worse), `caution`, `watchfulness` and the loadouts do most. For levels of
difficulty, keep a set of `TacticalAI`s for each and have `Campaign._field_faction()` pick.

**A new kind of enemy.** A `TacticalAI` `.tres` with a `Temperament` of its own, set as an `EnemyType`'s `ai`.

**Something new for them to do**, such as a skill's action:
1. A script in `Scripts/AI/Behaviors/` extending `AIBehavior`. `options()` gives what there is of it from a tile with so many actions. It says what is done first only for `tactics.here`, and returns nothing that would be refused.
2. A constructor on `AIAction` for its order, if it has none.
3. A line in `Resources/AI/Repertoire.tres`, with its `order`.
4. If it can only be done from somewhere in particular, `places()`, or those tiles may never be looked at.

**Something new for them to think of.** The same with an `AIConsideration`. Tick `is_quick` only if it casts no lines: it is asked of some 300 tiles.

**A question several of them ask** goes on `Tactics`, worked out once and kept; something that is the same from every tile through `recall()`.

Everything in `Scripts/AI/` but `Tactics`, `Intel`, `Prospect`, `AIAction`, `AIOption` and the thoughts is a shared resource, and must stay stateless. It names no autoload and no node, as nothing the battle
is run by may. Anything random has to come from the battle's own generator.

## Probing it

A battle needs no map to be fought: `BattleMap.from_scene()`, `make_board()`, a `Battle` with two sides the computer plays (`add_side(name, true)`), `EnemyType.field()` for
each unit, and `tick()` until `is_over()`. Set `thinking_usec` high to have every decision made in one tick. A battle takes 2 to 3 seconds so, and many can be run side by side: that is how the numbers were settled, one
changed at a time over some 30 battles, each fought from both ends. Count refused orders (`_carry_out()` returning false) and battles that do not end: both should be none. `_thought._places` has what it made of every place it looked at.

In a map, `it.ai.think(Tactics.new(it, battle.board, intel))`, gone on with until it `is_done()`, plays the player's side as well, its orders given by `controller.carry_out()`.

## Decided with the user (2027-01-01)

Loadouts by unit type, drawn from a few; each worth about the type's hire cost; still no skills; knowing only what its side sees; one level of difficulty; and searching for the player from the first
turn, from cover to cover and together.

## Decided without asking

The loadouts themselves, but for their armor; which type fights how; every number; enemies fighting the same way in every faction; the computer's reactions needing no window, since it does not have to think; whoever is
looked for first being where they started; losing patience; grenades thrown at somebody last seen a turn ago; helping up the downed before most other things; and the assault AI being taken out (it is in git, at 237acfe9).

## Known gaps

- **It is hard on a new roster.** Four of a faction's cheapest type with about 20 gold of gear, played by this same AI from the player's start, lost 48 battles of 48 against the computer's four, in Light Armor at most, and 20 of 20 when
  those had only Rifles. Against the old assault AI with Rifles they won 13 of 20. So it is how it plays, with four of the better types, more than what it wears or carries (2027-01-01; no person's play was measured).
  Since the prices, stats and loadouts changed the same day, a new roster can afford one of each type with Rifles and a Medkit, and that squad, played the same way, won 28 of 63: 12 of 21 as Freemen, 9 as Dwarves, 7 as Dark Ones.
  All of it was measured with the Rifle a point weaker (3 to 5) and Guardians behind Tower Shields, both changed later that day.
- It uses no skill of its own, having none, and knows of the player's only what the odds and the damage say: it walks into Bladestorm, and does not fear Hair Trigger.
- Each unit decides for itself. They share what they know and keep together, and shooting at whoever is nearly down is worth the most to all of them, but nobody lays down fire for another, or waits for one.
- It takes cover as it stands: it does not shoot at it to be rid of it, though it throws grenades sooner at somebody in cover, and it breaks no glass for its own sake.
- It does not go after coins, which it cannot take, nor run away.
- A fast unit that only runs can keep a last few pursuers busy for a long time.
- A unit whose weapons cannot hurt anybody it sees still attacks them, which has them raise their shields.
