# Factions

The three factions, their twelve unit types and every skill of theirs: what each gives, where it is worked out, and
how the actions they bring are played. The rules are the user's (2026-12-30), in full in `Skills.txt` at the git root, where a
line marked `[mine]` is one they left to be filled in. How skills work at all is `Docs/SKILLS.md`'s, hiring and the menus
`Docs/MENUS.md`'s. A section named here that is not in this file is `CLAUDE.md`'s.

## What a faction is

| | | |
|---|---|---|
| `Faction` | `Resources/Factions/` | Its name, its description, its `recruits` and what it `teaches` |
| `FactionTree` | `Resources/FactionTrees/` | The tree all of its characters have, the first column of the Skills page |
| `Character` | `Resources/Recruits/<Faction>/` | A unit type: a name, stats, `hire_cost`, `faction_tree` and `unit_tree` |
| `UnitTree` | `Resources/UnitTrees/<Faction>/` | The type's own tree, the second column |

Both trees are a `SkillSource`, headed by its name, and a single path four nodes long, each requiring the one above. **A unit
type cannot point at its `Faction`**, which points at it: Godot loads no such circle. That is why a faction's tree is a resource of its
own, which both point at. Saves name every one of these by its path, and a node by its `id`: never rename one.
`Campaign.FACTIONS` is every faction there is, in the order the menu lists them.

| | HP | Def. | Move | Aim | Melee | Str. | Eva. | Actions | Gold |
|---|---|---|---|---|---|---|---|---|---|
| **Freemen** Infantry | 14 | 0 | 4 | 65 | 65 | 0 | 0 | 3 | 15 |
| Raider | 15 | 0 | 4 | 75 | 75 | 0 | 10 | 3 | 20 |
| Marksman | 15 | 0 | 4 | 85 | 65 | 0 | 0 | 3 | 20 |
| Freeknight | 20 | 0 | 4 | 90 | 90 | 0 | 10 | 3 | 30 |
| **Dwarven Guilds** Initiate | 17 | 0 | 3 | 65 | 65 | 0 | 0 | 3 | 15 |
| Guildgunner | 18 | 0 | 3 | 80 | 70 | 1 | 0 | 3 | 20 |
| Breaker | 18 | 0 | 3 | 70 | 85 | 2 | 0 | 3 | 20 |
| Guardian | 24 | 2 | 3 | 65 | 65 | 1 | 0 | 3 | 30 |
| **Dark Ones** Cultist | 6 | 0 | 4 | 50 | 50 | 0 | 0 | 2 | 10 |
| Legionnaire | 15 | 0 | 4 | 75 | 75 | 1 | 0 | 3 | 20 |
| Chosen | 20 | 0 | 4 | 75 | 75 | 1 | 0 | 3 | 20 |
| Lord | 22 | 1 | 4 | 85 | 90 | 2 | 0 | 3 | 35 |

**Actions per turn is a stat of the character's** (`Character.actions_per_turn`, on the Details page), as any other is: a skill may
add to it, `Combatant.start_turn()` gives that many, and nothing gives more than that.

**The computer fields a faction** (`Campaign._field_faction()`): one at random, the player's own too, as many units as the
player brings and never fewer than four (`_enemies_for()`), on the far side's starts: one of each of its four types, then again from the first, shuffled.
TestMap, which has enemies of its own, has them on those places. They have the type's name and stats, one of the loadouts and the AI its `EnemyType` has for it
(`Faction.enemies`, `Docs/ENEMY_AI.md`), and no skills (`Combatant.take_type()`). `Campaign.enemy_faction` pins which, for a probe. A map with no `SquadStart`s keeps its own.

## Words the rules use

Everything below goes by these, all of them `LineOfSight`'s:

- **Seen, or visible**, is by a character's own eyes, never their side's: `makes_out(viewer, other, reach)`. A clear line from
  anywhere they could shoot from, to where the other stands or leans out to.
- **Within N tiles** is across the ground. It starts at `Combatant.FACTION_REACH` (4) and the skill for it adds to that.
  **Unlimited** is a skill adding 1000: any distance, though never without a clear line. Past the 20 tiles anyone sees, an enemy has to be
  revealed to the side as well, in the fog of war.
- **Next to** is `Tactics.is_next_to()`, as for a strike. `has_company(unit)` is whether anybody on its side is, and counts once.
- **Two who could give the same give the better of the two**, never both: Inspires, Fearsomes, Chosen.

## The Freemen

| | Skill | Levels | What it gives |
|---|---|---|---|
| Faction | **Unmatched Greed** | 3 | Coins they walk on to are worth 2 gold; then 2 gold for every enemy they down, once a battle each; then 5 gold after a combat they are up at the end of |
| | **Assist** | 3 | An ally they see within 4 tiles shoots at their target after them, as an overwatch shot; then without the -15; then sure to hit |
| | **Carrying Voice** | 4 | Assists from 8 / 12 / 16 tiles, then any distance |
| | **Concentrated Fire** | 4 | Assists do +1 / 2 / 3 / 4 damage |
| Infantry | **Rifle Drill** | 1 | +5 Aim |
| | **Bayonet Drill** | 1 | +5 Melee Accuracy |
| | **Shoulder to Shoulder** | 2 | +10 / 20 Evasion next to an ally |
| | **Lend a Hand** | 4 | An action: hands one of theirs to an ally within 4 / 8 / 12 / 16 tiles |
| Raider | **Head Start** | 3 | +1 / 2 / 3 Move on the first move of a turn |
| | **Hard to Pin** | 4 | +5 / 10 / 15 / 20 Evasion |
| | **Gang Up** | 4 | For each ally next to whoever they strike, +15 / 30 / 45 / 60 Melee Accuracy and +1 / 2 / 3 / 4 Strength |
| | **Pincer** | 2 | +40 Aim at somebody they flank and an ally does too; then sure to hit |
| Marksman | **Spotter** | 4 | +5 / 10 / 15 / 20 Aim next to an ally |
| | **Pincer** | 2 | The Raider's |
| | **Standing Orders** | 1 | Assists they ask for take no reaction |
| | **Firing Line** | 2 | Two assists for one shot, then three |
| Freeknight | **Inspire** | 3 | An action: allies they see within 4 tiles have +2 / 5 / 10 Evasion, Aim and Melee Accuracy |
| | **Rallying Cry** | 4 | Inspire from 8 / 12 / 16 tiles, then any distance |
| | **Battle Fervor** | 3 | Inspire gives +1 / 2 / 3 Strength and damage with guns |
| | **Second Wind** | 4 | Inspire heals 1 / 2 / 3 / 5 HP |

**Unmatched Greed.** `Combatant.coin_gold()` is what each coin somebody walks on to pays, for `Battle._take_coins()` and `Coins` alike; those a
win sweeps up pay 1, nobody having picked them up. A kill, which is anybody downed (`Docs/DYING.md`), is paid in `Battle._loot()`, once a battle for each enemy, there and then and by whatever means, a
reaction too, into the purse and `BattleReport.kill_gold`; the message after it says so (`looted`, gold by the killer's id), which
`Playback` calls over them. The last level is a `CombatGold`, as any is.

**Assist** (`Assist`, asked for by `ShootAction`) is for the Shoot action alone: not Unleash, nor a reaction. Whoever may be asked is worked out by
`Assist.all()`, for the panel and the battle alike: an ally in reach, with a shot of their own at the target, a round in the gun in their
hands, and a reaction to spend. They need not be on overwatch, and need no skill: reach, odds and damage go by the asker's. The order to shoot
names them in the order they fire, each with the odds shown (`assists`), and is refused whole if any of it is not so.

- The asker's shot is first, all of it, and then each ally's, `Battle._go_on_assisting()`. **Their reaction and their round are spent whatever has
  become of the target** (the user's): once it is down they fire at where it stood. `Playback.shot_of()` has a shot at nobody for that, and
  whatever plays one has to do without a target.
- It is an overwatch shot in every other way: Covering Fire and Crossfire help it, Hair Trigger may come before it, Lightning
  Reflexes slips it. Only the first of a turn is slipped, so with two asked the second is shown its real odds.
- What it hits and kills is the ally's, for experience and skills. One that cannot be fired any more, the ground having gone from under
  somebody, is not, and costs nothing. An asker who falls before they fire has asked for nothing.
- **Standing Orders** is `Combatant.asks_for_nothing()`: allies are asked whether or not they have a reaction, and keep it.
- The order is not answered until the last has been seen: each message but that has `goes_on`.

**Sure to hit** is `Estimate.guarantee()`: 100 for the first round, whatever counts against it, and a machine gun's others lose their usual 25 and
50 from that: 100, 75, 50, 50, 50. Lightning Reflexes still beats it.

**Pincer** asks `LineOfSight.is_pincered()`: the shot is flanked, as the game has it (a target in the open is not), and somebody else on the side has a
clear line to the target from where its cover does not face either. They need no gun, action or reaction. It counts for every shot, reactions
and assists too. **Gang Up** is `Blow.ganging_up()`, in the odds and the Strength, for every strike there is.

**Lend a Hand** (`LendAction`, order `lend`) only ever fills an ally up: `Combatant.wants_action()`. As often as there are actions for it.

**Inspire** (`InspireAction`, order `inspire`), once a turn, is for allies alone, **never whoever does it** (the user's), and cannot be used with
nobody in reach. `Combatant.inspired` is what somebody has of it: to hit and Evasion in `x`, Strength and damage in `y`, the healing offered them in `z`, until
their side's next turn starts, wherever they go, so in the enemy's turn too. `be_inspired()` keeps the better of each of two, and heals only what the second has over the
first.

## The Dwarven Guilds

| | Skill | Levels | What it gives |
|---|---|---|---|
| Faction | **Stoneblood** | 4 | +1 / 2 / 3 HP; then +1 Defense too |
| | **Long Memory** | 1 | Whoever lands a critical hit on them is given a Grudge Mark |
| | **Every Slight** | 1 | Whoever lands any hit on them is given a Grudge Mark |
| | **Name the Debt** | 4 | An action: a Grudge Mark for an enemy they see within 4 / 8 / 12 / 16 tiles |
| Initiate | **Eager Apprentice** | 1 | +1 Move on the first move of a turn |
| | **Settle the Score** | 1 | +1 Strength against anyone with Grudge Marks |
| | **Grudge-Hardened** | 1 | Attacks by anyone with Grudge Marks have 1 less Armor Piercing |
| | **Unbowed** | 1 | +1 Defense against them |
| Guildgunner | **Ledger Sights** | 4 | +1 / 2 / 3 / 4 Aim for each Grudge Mark on the target |
| | **Paid in Lead** | 3 | +1 / 2 / 3 damage with guns against anyone with Grudge Marks |
| | **Double Entry** | 1 | Their critical hits on them do double, not half as much again |
| | **Second Barrel** | 1 | Having missed one of them, may shoot again for a reaction |
| Breaker | **Rolling Start** | 2 | +1 / 2 Move on the first move of a turn |
| | **Mounting Anger** | 4 | +1 Strength for each Grudge Mark on whoever they strike, up to 1 / 2 / 3 / 4 |
| | **Crack the Shell** | 1 | Strikes at anyone with Grudge Marks shred 1 more Armor, whatever the weapon |
| | **Unburdened** | 1 | The Heavy's |
| Guardian | **Master Fitting** | 1 | Armor they wear is worth 1 more |
| | **Grudge-Hardened** | 1 | The Initiate's |
| | **Held Against Them** | 1 | Their shield gives 1 more Defense against anyone with Grudge Marks |
| | **Never Lowered** | 1 | Their shield is always raised |

**A Grudge Mark is on the enemy, for a side** (`Combatant.grudges`), as a Support's mark is, and is nothing else like one: it lasts the battle,
there is no limit to them, and both count. An attack's are given once it is over (`Battle._give_grudges()`), so none counts for the attack
that brought it: `_hit()` notes who was hit in `_slights`, `Combatant.marks_for_hit()` says what for. One for a hit, two for a critical with
both skills, once an attack however many rounds of it hit; a cleave, a graze and a grenade are hits, one that armor stops too, and one that
kills. A strike that was parried is none. The message has how many (`resented`).

**What a hit does goes by who it comes from**, so `Blow.resented` is the sides that hold any grudge against its dealer, and `Combatant.damage_from(blow)`,
`piercing_of(blow)` and `defense_parts(blow)` read it for the skills of whoever it lands on. A sword's Puncture goes by the Armor
Piercing that is left. `Blow.ruthless` is Double Entry's.

**Second Barrel** is asked, never automatic. After a miss, every round of it, with a reaction and a round left, the battle works the shot out afresh
at full odds and tells `again`; the player answers `again`, or `pass`, in the usual 5 seconds (`ShootAgain`; `Docs/SHOOTING.md`, "Shooting again").
Not in the middle of an Unleash. With a second reaction, a second miss is asked about too.

**Never Lowered** is `Combatant.keeps_shield_up()`: `shield_raised` from the first turn on, no prompt, no reaction spent. Only All Out Attack
takes it away, until their next turn starts. **Master Fitting** is in `Character.fitted()`: that point is shredded and pierced like the rest.

## The Dark Ones

| | Skill | Levels | What it gives |
|---|---|---|---|
| Faction | **Devotion to Blood** | 3 | +1 / 2 / 3 Strength |
| | **Devotion to Change** | 3 | +1 / 2 / 3 Move on the first move of a turn |
| | **Devotion to Survival** | 3 | +1 / 2 / 3 Defense, and no Evasion at all |
| | **Devotion to Perfection** | 3 | +2 / 5 / 10 Aim and Melee Accuracy |
| Cultist | **Eager** | 1 | +1 Move on the first move of a turn |
| | **Restless** | 1 | +1 Move on every other move |
| | **Twitchy** | 2 | +5 / 10 Evasion |
| | **Frenzied** | 1 | 3 actions a turn |
| Legionnaire | **Blood Rite** | 3 | Devoted to blood: +5 / 10 / 15 Melee Accuracy |
| | **Warped Stride** | 1 | Devoted to change: +1 Move on every move |
| | **Hardened Shell** | 1 | Devoted to survival: attacks on them have 1 less Armor Piercing |
| | **Flawless Guard** | 1 | Devoted to perfection: +1 Defense |
| Chosen | **Sapping Presence** | 1 | Devoted to blood: enemies they see within 4 tiles have no Strength |
| | **Dragging Presence** | 1 | Devoted to change: every move of enemies they see within 4 tiles is a tile shorter |
| | **Uncanny Survival** | 1 | Devoted to survival: they keep their Evasion, and have 20 more |
| | **Beyond Perfection** | 1 | Devoted to perfection: 5 more Aim and Melee Accuracy |
| Lord | **Fearsome** | 3 | Devoted: enemies they see within 4 tiles have -2 / 5 / 10 Evasion, Aim and Melee Accuracy |
| | **Long Shadow** | 4 | Fearsome from 8 / 12 / 16 tiles, then any distance |
| | **Fed by Pain** | 1 | Devoted: +1 Strength for each attack that takes any of their health |
| | **Refuse to Die** | 1 | Devoted: the first time they would go down, they are left on 1 HP |

**A Devotion** (`DevotionAction`, order `devote`) is one of `Combatant.DEVOTIONS`, taken up once a battle, for nothing, on the character's own turn, and had till
the battle ends (`Combatant.devotion`). It is one button however many are learned, which goes once one is: the choice is in the caption over
the bar, each with what it would give this unit (`UnitAction.choices()`). It keeps no turn from ending by itself. Whatever counts only while devoted
asks `devoted_amount()` or `is_devoted_with()`.

**Auras are live**: worked out from where everybody is, whenever one matters, and never kept. `LineOfSight.fear_on()`, `is_sapped()` and `is_dragged()`, of whoever is
in one, are asked as an attack's odds and damage are worked out and as a walk's reach is: a walk keeps the reach it set out with. Fear never takes
Evasion under 0, nor Dragging Presence a move under a tile. Sapping Presence takes all Strength, wherever it is from, and is a line of its own among what makes it up
(`Blow.strength_of()`). `Unit.auras` is only for show, brought up to date after everything played (`Playback.look_about()`).

**What counts once an attack** is `Combatant.lose()`'s and `take_damage()`'s, and is reset as the next begins (`attack_over()`): Fed by Pain's 1, however many rounds
hurt, and being left on 1 HP through all the rest of what would have downed them. Each shot of an Unleash is an attack. A grenade of their own side's feeds them too.

## On screen

| | |
|---|---|
| Over a squad card | `FactionBadges`: Inspired, the Devotion's letter, how many Grudge Marks, a skull in an enemy's aura; the card's tooltip has the words |
| Over an enemy | The same in words, over its stance (`EnemyStance.faction_words()`) |
| Beside the health over a unit | Grudge Marks and their number (`GrudgeBadge`), the skull too for anyone in an aura |
| Additional Info | All of it in words, under This Battle |
| A shot lined up | `AssistList`, at the foot of the panel: a chip for everyone who could assist, their odds, and what makes them up once asked |
| The ground | What Inspire, Lend a Hand and Name the Debt reach while they are up; how far an aura tells, with its Lord or Chosen pointed at |

`unit.faction_changed` says any of it has changed. Every bonus and penalty is a named line of the odds or the damage. One that is the target's, and not the
attacker's, says so: "Inspired Target", "Fearful Target". The controls are in `README.md` and the Controls tab: `R` / `X` for assists, Tab / `LB` `RB` for Devotions, `\` for
a fourteenth action.

Devotion has a clip of its own, `devote`: the hand on the heart, then thrown up to the sky, when the Devotion is theirs. The other three new actions wear the figure's existing ones: pointing (Lend a Hand, Name the Debt) and cheering (Inspire). All four have
sounds there were (`mark`, `all_out`, `medkit_heal`). They earn no experience, and Hair Trigger does not come before them, as with Mark.

## Orders and messages

`Docs/MULTIPLAYER.md` has how these work at all; `MatchServer.VERSION` went to 22 for them.

| Order | | Message |
|---|---|---|
| `lend` | `unit`, `target` | `lend`: the same; the action given is in `regained` |
| `inspire` | `unit` | `inspire`: `unit`, `reached` (`[id, health gained]` each) |
| `devote` | `unit`, `to` | `devote`: the same |
| `debt` | `unit`, `target` | `debt`: the same |
| `shoot` | with `assists`, `[id, odds]` each | `shot`, and one for each with `assists`, the asker's id |
| `again` / `pass` | `asked` (the message's `seq`), and for `again` its `odds` | `shot` with `again`, or `undone` with `deed` `again` |

Any message may have `looted`. What a unit has of all this is in its facts (`Combatant.take_faction_facts()`), so whoever comes back to a match has it, and is asked anew
if a second shot was theirs to choose.

## Recipes

- **A skill of a kind there is** (a stat, or an ability that exists) is its `.tres` and its node in the tree.
- **One that bends a rule** needs a name in `Abilities`, an `AbilityGrant` or `AbilityBonus` in its levels, and the asking of it where the rule is. Something in the
  odds goes in `HitChance.accuracy_parts()` or `evasion_parts()`, in a gun's damage in `Blow.added_to_shot()`, in Strength in `Blow.strength_of()`, in Defense in
  `Combatant.defense_parts()`: each is a list of named parts, which the panel shows and the rules add up, so the two cannot differ.
- **A unit type:** its `UnitTree`, its `Character` with both trees and its stats, and its place in the faction's `recruits`. The computer fields each in turn, whichever they are.
- **A faction:** its `FactionTree`, its unit types, its `Faction`, and a place in `Campaign.FACTIONS`.
- Then `MatchServer.VERSION`, the tables here, and `README.md` ("Factions").

## Probing it

- **A rule**: a `Battle` on a flat field, `add_side()` twice, `add_unit()` with a `Combatant` whose `take_character()` has had a character with whatever learned
  (`Character.learned` can be written directly), then `order()`. No map is needed, and hundreds of cases run in seconds. Work what is expected out from the tables above, not by
  the game's own methods. `Combatant` caches what its skills give (`ability_level()`), so teach a character before giving it one.
- **On the map**: `Campaign.enemy_faction`, then `start_battle()`; `CLAUDE.md`'s Verification has the rest. The computer's units have no skills: for
  another side's Devotions and auras, play two games.
- **A miss for Second Barrel** is only a matter of time with `aim` at 1, set in the battle's `Combatant` and the map's both.
- **Two games against each other**, playing at random with everything learned, comparing `facts()` of every unit in the battle and on both maps each turn, is what finds a rule run on only
  one side. It has to be run for all three factions, with a line dropped now and then.

## Decided with the user (2026-12-30)

An assist going off after the shot and always being spent; its levels being the asker's; a Marksman's assists taking no reaction, on every shot; a
guarantee being for a machine gun's first round; Lend a Hand never going above a turn's actions; Gang Up's level being for each ally; Pincer going by the game's flanking for both; Inspire once a turn,
and never for whoever does it; unlimited reach needing a clear line; one button for all Devotions; auras being live; all Strength gone in Sapping Presence; 1 Strength an attack for
Fed by Pain; Refuse to Die holding for the rest of the attack; Evasion stopping at 0; Grudge Marks lasting, without limit; 1 for a hit and 2 for a critical, whatever the hit; Second Barrel being asked, at full odds;
Crack the Shell and Double Entry for every weapon; All Out Attack lowering even a shield that never is; and one of each of a faction's types for the computer. Every name and flavor line but Assist's,
Inspire's and the Devotions' was proposed and left to stand, "Unmatched Greed" being the user's own.

## Decided without asking

Beyond the lines marked `[mine]` in `Skills.txt`:

- Whoever fires an assist at somebody already down is shown doing it, once each, and it may wear the ground as any miss does.
- `R` goes through every choice of whom to ask, the most first; a click on a chip is for any others and any order. Whoever is
  asked stays asked as another target is lined up, if they can shoot at that one.
- An aura's reach is shown for the furthest it has, not one for each.

## Known gaps

- The new actions borrow sounds, and but for Devotion clips. Every unit type has a voxel model of its own (`MagicaVoxel/Characters/README.md`).
- **The computer's units have no skills**, so against it nobody is inspired, devoted or in an aura but the player's own side, and its attacks are what Grudge Marks come from.
- **A Cultist cannot fire a Heavy Machine Gun** until Frenzied: it takes 3 actions and they have 2.
- One of each type costs 85 gold in every faction (2027-01-01), so a new roster's 100 buys all four, a Rifle each (8) and a Medkit (5), with 2 left: no armor, and nothing better to shoot with.
- **The Freemen may now be the strongest.** One of each type with Rifles and no skills, the computer's AI playing both sides, 18 battles a pair (so give or take 20 points): Freemen beat the Dark Ones 72% of the time and the Dwarves 75%,
  and Dwarves the Dark Ones 61%. With the loadouts the computer brings it was 83%, 89% and 56%. By the stats before 2027-01-01 the Dark Ones won nearly every battle. A faction's skills were not tested,
  and the Rifle did 3 to 5 then, a point less than now.
- **An aura past 20 tiles may come from a Lord nobody on the side can see.** The odds, the badge and Additional Info still say "Fearsome", as nothing is rolled at odds that are
  not explained, and so give away that there is one with a clear line.
- With `Gang Up` at its last level two allies are worth +120 and +8, and a Marksman's allies fire on every shot of the turn: both as asked for, to be watched in balancing.
