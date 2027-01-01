# Melee

The melee weapons and their rules in full, with what came in beside them: critical hits, stunning, Armor Piercing,
and Armor as a stat apart from Defense. The user's spec (2026-12-29), written after a comparison of how nine other
games tell swords, axes and hammers apart. `CLAUDE.md` keeps a summary and the rules that must not drift. How a
strike is lined up and confirmed is `Docs/SHOOTING.md`'s ("A strike"), and the clips `Docs/ANIMATIONS.md`'s ("The
melee weapons").

## The weapons

| | To hit | AP | Damage | Actions, first / later | Critical | Rules | Hands | Price |
|---|---|---|---|---|---|---|---|---|
| **Shortsword** | 0 | 2 | 3 | 1 / 2 | 5% | Graze, Puncture 1 | 1 | 4 |
| **Longsword** | +10 | 3 | 4 | 1 / 2 | 10% | Graze, Puncture 2 | 1 | 12 |
| **Greatsword** | +25 | 4 | 8 | 1 / 3 | 20% | Graze, Puncture 3 | 2 | 30 |
| **Handaxe** | −10 | 1 | 4 | 1 / 2 | 5% | Cleave, Shred 1 | 1 | 4 |
| **Battle Axe** | −5 | 2 | 6 | 1 / 2 | 10% | Cleave, Shred 2 | 1 | 12 |
| **Great Axe** | 0 | 3 | 12 | 1 / 3 | 20% | Cleave, Shred 3 | 2 | 30 |
| **Light Hammer** | −15 | 0 | 5 | 1 / 2 | 5% | Push, Blunt 2 | 1 | 4 |
| **Warhammer** | −15 | 0 | 8 | 1 / 2 | 10% | Push, Blunt 4 | 1 | 12 |
| **Great Hammer** | −5 | 0 | 12 | 1 / 3 | 20% | Push, Blunt 6 | 2 | 30 |

**Damage** is the middle of what a hit may do: every weapon has a Spread of 1 ("Spread" below).

Swords do best against armor, axes against several at once and for whoever hits the same target next, hammers against
no armor and for where they send somebody. A turn holds two strikes with a light or a medium one and a single
harder one with a heavy, which still takes 1 action: at 2, with one move left to reach anybody in, the heavy ones won the computer none of 48
battles (2027-01-01). The heavy ones are two-handed: nobody carries two such weapons, guns included, without a Heavy's Giant's Grip (`Docs/ROSTER.md`,
"Equipment").

| Rule | What it does |
|---|---|
| **Graze** | A strike that misses does half its damage: the weapon's and the striker's Strength, no more |
| **Puncture N** | +N damage to a target wearing armor, if the weapon's AP equals or exceeds the Armor left of it |
| **Cleave** | A hit does half its damage to every other enemy next to both the target and the striker, corners included |
| **Shred N** | A hit takes N off the target's Armor for the rest of the battle |
| **Push** | A hit sends the target back a tile, straight on from the striker, or does +2 if it cannot |
| **Blunt N** | +N damage to a target with no armor equipped that does not have a shield raised against the hit |
| **Stun** | Every melee weapon's critical hit takes an action off the target's next turn. Two are one |

Each is a property of the `Weapon` (`graze`, `puncture`, `cleave`, `shred`, `push`, `blunt`; `strike`, `strike_bonus`,
`armor_piercing`, `crit_chance`), read by nothing that asks which weapon it is, so **another one is a `.tres`** with
any mix of them ("Adding a melee weapon" below). `Weapon.rules()` has their names and words, for every place that
says them.

## Spread

**What a hit does is rolled** (the user's, 2026-12-29, as XCOM 2 does): any whole number from the weapon's damage less its
`Weapon.spread` to its damage and that much more, each as likely. Every weapon's is 1, "for now", and so is
`Grenade.spread`. So a Rifle does 3, 4 or 5.

- **Only the weapon's own damage** spreads, after what distance takes off it. Strength, Puncture, Blunt and a slam's +2 are
  added to the roll, and doubling, a critical hit and a graze go by what that comes to: a Rifle's critical hits do 4, 6 or 7.
- **A roll of less than 1 counts as 1**, before armor (the user's). Only the Light Machine Gun meets it, from 12 tiles
  off: 1, 1 or 2.
- **Everyone hit has a roll of their own** (the user's): each round of a burst, everyone in a blast, everyone cleaved.
- **It is rolled last of all**, in `Battle._hit()`, once any shield has been raised or not. The prompt says the least and
  the most it may take either way (the user's), and the message the attack is held with has no roll in it to find.

`Blow.least()`, `most()` and `rolled(rng)` give the same hit with a roll, `Combatant.damage_range()` the least and the most
it may take off somebody, and `Blow.words()` the two as "3–5". Out of range is still where the damage before the roll is none.

## Critical hits

**Rolled once a hit has landed**, at the weapon's `crit_chance`, for each round of a burst on its own: 10% of hits,
not of shots. It does half as much again as the whole hit, before anything is taken off, rounded down; or twice the hit, from a Guildgunner with
**Double Entry** at somebody with Grudge Marks (`Blow.ruthless`), with a gun or a blade. Every gun has
10% (the user's, "for now"), and what a skill or a mark adds. A melee weapon's also stuns; a gun's does not. Grenades, grazes and falls are never
critical, and a cleave's share of one is half of the greater damage.

The player is shown the chance and what it would do as the attack is lined up (the panel's **Critical (10%)** row),
and `CRITICAL 13` over the target as it lands.

## Armor and Defense

Two stats with one effect, damage off every hit, down to 0 (the user's):

| | From | Armor Piercing |
|---|---|---|
| **Armor** | The armor worn (`Armor.armor_value`), less what axes have shredded | goes through this much of it |
| **Defense** | Unit types, skills (Stoneblood, Stalwart, Unbowed, Devotion to Survival, ...), and a raised shield | does nothing to it |

`Combatant.armor_value()` is the Armor left, `defense_value()` the Defense, both none after an All Out Attack, and `damage_from(blow, shield_up)` the whole sum. **Whether a target
"wears armor" is what is in its Armor slot, not how much is left of it**: with all of it shredded, Puncture still
adds and Blunt still does not (the user's).

## One hit, in order

A **`Blow`** (`Scripts/Battle/Blow.gd`) is one hit about to land. Every hit there is goes by one, a round's, a
grenade's and a graze too, and the panel, the shield prompt and the battle make them by the same methods, so none
can say other than what happens.

1. The weapon's damage, rolled within its Spread, and for a gun what skills add to it (`Blow.added_to_shot()`); for a strike the striker's Strength,
   which is their stat and everything `Blow.strength_of()` adds: Inspire, a Devotion, Fed by Pain, Gang Up, Grudge Marks. It is none at all in an enemy Chosen's Sapping Presence.
2. Puncture, or +2 for a push with nowhere to go.
3. Blunt, unless a shield is up. It is kept apart (`Blow.blunt`) until then, as a shield is raised after the roll.
4. **All Out Attack**: twice all that (`Blow.doubled`), for a strike by whoever has made one this turn. A graze and a cleave are half of what it comes to.
5. A critical hit: half as much again, or with Double Entry twice as much.
6. For anyone it cleaves through instead: half of that, from a roll of their own.
7. Less their Armor, but for the AP (`Combatant.piercing_of(blow)`: 1 less against Hardened Shell or Grudge-Hardened, and Puncture goes by what is left);
   less their Defense, the raised shield's and what they have against that enemy with it (`defense_parts(blow)`).

Then, to a target still standing: its Armor is shredded (so never for the hit that did it; a point more, and by any weapon, with a Breaker's **Crack the Shell** at
somebody with Grudge Marks), it is stunned, and it is
pushed. `Battle._swing()` rolls and works all of it out, `_land_swing()` settles it.

**Halves are rounded down**, all of them.

## Cleave

`Striking.cleaved()` says who: every enemy still up of the striker's next to both, as `Tactics.is_next_to()` has it (a
level up or down, corners included), and revealed to its side. Each takes the hit through their own Armor and Defense,
may raise a shield of their own, and is neither shredded nor pushed. **They are stunned as the target is** (the user's, 2026-12-30): by a
critical strike, all of them, and by Stopping Power on a roll each (`Battle._stun()`). Each one killed is worth a kill's
experience; hitting them is not worth more than the one hit.

## Push

`Board.shove()` says where to: one tile on, in one of eight directions, across on their own level and then down to
whatever ground is under there.

- **Never up a level.** A block, a wall, a fence or a sill in the way stops it, a level up as well (a body is two
  cells). Past a corner, either tile beside the way stops it, and any edge there. A window at floor level does not, and
  its glass breaks.
- **Off a ledge**, however high: they land below, and a fall does no damage, as no fall in the game does.
- **Somebody on the tile they would land on** stops it, and is not hurt.
- **No ground at all** stops it: nobody is pushed out of the map.

Stopped, it does +2 (`Battle.SLAM_DAMAGE`), which is part of the hit: a critical one half as much again. Pushed, they
lose their hunkering, keep overwatch, take up coins on the tile (a player's), and **nobody reacts**, as nobody is
walking. A push happens however little the hit did, and is behind a raised shield too. Someone downed or killed goes nowhere.

As it is lined up the tile they would land on is tinted (`strike_push`), or the panel says **Nowhere to Go +2**. A
player is told only by what they are shown: somebody standing there in the fog of war makes the preview wrong, and
stops the push.

## Strikes that skills give

A Scout's (`Docs/SKILLS.md`, "The Scout"), and for anyone with the ability. Each needs a melee weapon equipped, and is a strike like
any other: rolled at the odds shown, critical, grazing, cleaving and pushing, and met by shields.

### Bladestorm

**A strike as a reaction, at an enemy walking next to them.** Always ready, as Raise Shield is: `Combatant.can_bladestorm()`
is having the skill, a blade and an unspent reaction, and there is nothing to set up. It is offered in the window a walk
opens for overwatch (`Docs/MULTIPLAYER.md`, "Reactions"), on every tile of the walk from which the walker is in reach, the one
it sets off from included, so arriving, passing and leaving all count; and only of somebody their side sees. Full melee
odds, with no -15. It spends a reaction, and with the last of them any overwatch: a Support with **Vigilant** has two.

- **In the watch it is the unit's id below zero**, and a shot the id itself: each is waited for, and let pass, on its own.
  Whoever is on overwatch with a blade is offered both, two prompts one under the other.
- The walker is struck as if standing on the tile they are nearest (`Battle._bladestorm()`), and goes on from there, stunned
  or not. **A push ends the walk where it sends them** (`Walk.cut_short`), paid for in full.
- The weapon is the one in hand (`drawn_blade`); nothing asks which.

### Parry

**Ignores a melee hit and strikes back.** Offered as a hit lands (`Docs/SHIELDS.md`: the attack is held the same way), a graze
too, to the target and to anyone cleaved through, if they have a reaction, a blade and whoever struck next to them:
`Combatant.can_parry()`. `parry` {attack, unit, blade, chance}, with the odds of the riposte the prompt showed. Whoever parries takes
nothing at all of it: no damage, stun, shred or push. It is offered even when the hit would down them, unlike a shield.

**The riposte is a strike of its own**, told after, at full odds and for nothing. It may be parried in its turn, each
parry spending a reaction, so it always ends. `Swing.answered` is the strike it is back at, and `_end_swing()` goes through
them all before whatever comes next (a walk going on, say). There is none if either has fallen or been
sent out of reach meanwhile.

**`goes_on`** in a `strike`, `landed` or `walked` says another strike of the same order is still to come. The order is
answered at the last (`TurnManager`), so the action that began it stays busy until all of them have been seen.

**A walker who parries a Bladestorm with a hammer may knock the attacker on to the rest of their own way.** They then stop on
the tile before (`_stop_walk_short_of()`), and the message says so: `walk_ends`, how many tiles the walk now has. Without it two units ended
up on one tile (found by random play).

### Charge

**A move as part of the strike, for nothing**, as XCOM 2's melee has. `StrikeAction` finds how far one move goes (`_reach_of()`:
Mobility's tiles too, if it is the turn's first) and offers every enemy with a tile next to them in that; the tiles are
marked, the way to the one lined up drawn, and it is changed by pointing. The odds, the push and whom an axe would cleave
through are all worked out as if standing there (`_from()`, by `Combatant.pinned`).

`strike` {..., path} with the tiles, none for a strike on the spot. `Battle._order_charge()` checks it as a move and as a strike, takes
the strike's price, and counts a move made. It is walked as any walk is, overwatch and Bladestorm included, and `_finish_walk()`
strikes at its end, with `goes_on` in the `walked`. **If they cannot strike from where it ends** (somebody unseen in the way, a
push, their target gone), it was only a move: it costs one, the strike's price comes back, and the weapon has not been used.

It is always lined up from above, whatever Targeting Camera says, since there is a tile to choose.

## Stun

A critical strike does it, to everyone it cleaves through as well, and any shot or strike that hits, by the chance a Support's **Stopping Power** gives it
(`Docs/SKILLS.md`, "The Support"). The message says so (`stunned`, in a `strike`, a `shot` or their `landed`), so whatever
shows one goes by that and never by `critical`.

`Combatant.stunned`, taken off as its side's next turn starts (`start_turn()`): one action fewer
(`Battle.STUN_ACTIONS`), and the flag is gone. Stunned twice is once. It loses nothing else: its reactions come back,
and overwatch held already is kept. A gold star on its card (`StunBadge`), "Stunned" by an `EnemyStance` and in
Additional Info, and "Stunned: -1 Action" over it as the turn starts.

## What a strike costs

`Combatant.strike_cost(which)`: the weapon's `strike`, and `additional_attack_actions` more for every strike after a
turn's first with it. Each weapon is counted apart, guns too (the user's), so a shot makes no strike dearer.

## The message

`strike` {unit, blade, target, hit, critical, damage, cleaved [[id, damage, stunned]...], shredded, pushed (a tile or null),
slammed, stunned, raised, parried (ids), chance, reaction, goes_on}, with `along` when it is at a walker and `walk_ends` when it
cuts their walk short. **`hit` false with a `damage` is a graze**; null is a clean miss, a parried one, or one still `held` for a shield or a parry
(`Docs/SHIELDS.md`). Where everyone stands and what state they are in is in the message's standings, as ever:
`stunned` and `shredded` are among a unit's.

## How it is seen

`Unit.strike()` plays the weapon's own clip and, at its `impact`, lands all of it (`_land_blow()`):

- **Who is struck** takes the hit along the weapon's `sweep`, and is rocked that way (`rocked_left`, `_right`, `_down`), and those
  cleaved through with them. A blow armor stopped only makes them flinch.
- **The blow bites**: whoever struck all but stops for 0.06 s as it meets a body, a shield or a weapon
  (`CharacterModel.bite()`), and goes on through. Nothing else stops, and nothing waits for it.
- **Missed**: they sway back out of its way (`sway`), or duck one from behind.
- **Pushed**: `Unit.be_pushed()` slides them over in `PUSH_SECONDS`, folded over it (`shove`), and drops them off a
  ledge if there is one. `Playback` waits for them to stand still.
- **Slammed**: `be_slammed()`, a short jolt that way and back, with a body's thud.
- **Stunned**: they reel (`stagger`).
- **Parried**: `CharacterModel.parry()` brings their weapon up across the blow, `PARRIED` is called over them, and they
  strike back from there.
- **A charge** is a run with the weapon out, and a strike at the end of it.
- **Called** over them (`Playback.results_of()`): `7`, `GRAZE 2`, `CRITICAL 13`, and on a line under it "Stunned,
  -2 Armor, Slammed", with each one cleaved given a number of their own, and "Stunned" under it.

`Docs/HUD.md` has the attack panel's rows, `Docs/SOUND.md` the families and the two cues `critical` and `stun`.

The art: the user's `Longsword.vox` and `Greatsword.vox`, and `Shortsword2.vox` from before; the axes and hammers are
made by `MagicaVoxel/Items/make_melee_weapons.py`, in the colours of those, and the icons by
`Icons/make_melee_icons.py`. Redraw any of them in MagicaVoxel: the scripts are only run by hand.

## Adding a melee weapon

1. Its `.vox` in `MagicaVoxel/Items/`, copied to `vcom/Items/` and imported at 0.063 as the others are; a prop scene in
   `Scenes/Props/` with the grip on the origin, the weapon along +z and its edge or face to +y.
2. A `hold`: one of `HumanoidAnimations.BLADES`, or a new row there and a bake (`Docs/ANIMATIONS.md`).
3. A `Weapon` `.tres` in `Resources/Items/` tagged `melee`, its numbers and rules, `sound` (a family in `SoundCues`),
   `action_icon`, `price`, `two_handed` if it is (`Docs/ROSTER.md`, "Equipment"), and a `description` that says its numbers, as the others' do.
4. A stack in `Resources/ShopStock.tres`, and a row here and in `README.md`.

A new **rule** is a property of `Weapon` and its line in `rules()`, what it does in `Blow` or `Battle._swing()` /
`_land_swing()`, a row or a note in `AttackPanel`, and `MatchServer.VERSION` raised.

## Its scripts

```
  Battle/Blow.gd         one hit about to land: damage, spread, roll, added, piercing, blunt, doubled, critical, half; of_shot(),
                         of_blade(), of_strike(), of_graze(), of_blast(); least(), most(), rolled(), span(), words();
                         halved(), worth(shield_up); facts() / told() to send it
  Battle/Battle.gd       _order_strike(), _strike(), _swing() -> Swing, _land_swing(), _push(); SLAM_DAMAGE, STUN_ACTIONS;
                         _order_charge() -> Charge, _bladestorm(), _parry() -> Riposte, _end_swing()
  Battle/Board.gd        shove(tile, direction, taken): where a push ends, or null
  Battle/Combatant.gd    armor(), armor_value(), shredded, shred(), stunned, raised_defense(), damage_from(), damage_range(),
                         take_damage(), strike_cost()
  Combat/Striking.gd     cleaved(), pushed_to(): what a strike does to more than its target's health
  Combat/HitChance.gd    for_strike(sight, striker, target, which): Melee Accuracy, the weapon's bonus, Evasion, Elusive
  Combat/Weapon.gd       the properties, rules(), rule_names()
  UI/StunBadge.gd        the star on the card of whoever is stunned
```

## Probing it

Headless, through the battle: put two `Combatant`s next to each other, order `{"kind": "strike", "unit", "blade",
"target", "odds"}` with `HitChance.for_strike()`'s chance, and read the message (`Battle.told`) and what is left of
them. Set `crit_chance` and `strike_bonus` on a `duplicate()` of the weapon to make sure of a hit, a miss or a critical
one. A probe that puts units back for the next case must clear `side.known`, or the next standings leave out what
looks unchanged.

Spread was checked 87,000 times over (2026-12-29): every weapon at every kind of hit, and every gun at six distances, against
the spec's sums written apart from the code, with the share of each number rolled; a blast's two rolls against each other;
and a shield offered at each health, with what its message gives away.

What was checked as the rest was made (2026-12-29): every weapon's damage against every armor, with a point of Defense and a shield
raised or not, hit, critical and grazing, against sums written apart from the code (11,884); a push from every tile of
TestMap in all eight directions against a second reckoning (10,160); 4,000 strikes a weapon size for the critical
rate; and battles played by a bot at random, against the computer and between two games, the maps compared with the
battle turn by turn.

The skills' strikes were checked (2026-12-30) the same ways: each rule by itself on a flat field; 640 battles of random orders with
every skill, 39,500 orders, for what must always hold (nobody on another's tile, no reaction spent twice); and battles
between two games, both played at random, the maps compared with the battle every turn. A probe wanting any of the three has
to give both sides the skill: the computer has none.

## Decided without asking the user

- Bladestorm and Parry use the melee weapon in hand, and Parry is offered first, before Raise, to whoever may do either (keys `1`-`6`;
  `7`, `8`, `9`, `-`, `=` and Backspace for the second of two).
- A charge is the turn's first move if there has been none, so it has Mobility's tiles and uses them up. It spends no free
  move of Hit and Run's.
- A walk cut short by a push is paid for in full, and a charge that never strikes costs one move.
- A kill by Bladestorm, a riposte or overwatch gives no free move, whosever turn it is.
- Halves round down, and no hit does at least 1: armor can still stop all of it.
- A critical hit is half again of everything, Puncture, Blunt and the +2 included.
- A graze is half of damage and Strength; AP goes for it; it is never critical, may be met with a shield, and earns
  nothing unless it kills.
- Cleaved enemies are not shredded, and must be revealed. Stopping Power rolls for each apart.
- A raised shield turns Blunt off if it is up at all, raised for this hit or before it in the turn.
- Everything under "Push" above but the tile and the +2.
- Stun leaves reactions alone. (Earlier in the talk it did; the final spec has only the action.)
- The Strike button shows its weapon, though there be only the one.
- A shield goes on the back while a two-handed weapon is carried, and comes round to be raised.

## Known gaps

- The computer's units strike, but have none of these, having no skills, and `Battle._hold()` passes them by: none would parry.
- Somebody slammed against something in the middle of a walk is hurt there, but not seen to jolt.
- A heavy weapon takes one slot like any other, so it goes with a one-handed gun or a shield (the user's, for now).
- Armor of 4 with a point of Defense stops a Shortsword, a Handaxe and a Rifle almost entirely, as before.
- A pushed unit slides, and falls off a ledge with the fall every fall has. What it hits, stopped, is not marked, nor
  worn.
- Nothing warns that a push would take somebody into cover, or out of your own side's sight.
