# Shields

Shields in full: the two there are, Raise Shield, hunkering down behind the Tower Shield, the battle holding an
attack for it, the map playing that out, and the figure's shield. `CLAUDE.md` keeps a summary and the rules that
must not drift. A section named here that is not in this file is `CLAUDE.md`'s.

## The two shields

| | Raised | Also | Price |
|---|---|---|---|
| **Steel Shield** (`SteelShield.tres`) | +1 Defense | | 40 |
| **Tower Shield** (`TowerShield.tres`) | +2 Defense | Hunker Down anywhere, as in full cover | 100 |

Each is a `Shield` (`Scripts/Items/Shield.gd`), which is a `Weapon` so that it goes in a weapon slot, tagged `shield`
and neither `gun` nor `melee`, so it gives no attack: `raised_defense`, `hunker_anywhere`, and of a weapon's own only
`hold` (which of the figure's shield poses it has: `steel`, `tower`) and `sound` (`shield_metal`). It goes with
anything in the other slot, two-handed weapons too. With two, the one that adds more is raised (`Combatant.shield()`).

## What it does

**Raise Shield is a reaction**, like overwatch's shot: one a unit (two with a Support's **Vigilant**), back at the start of its
turn, spent by either, and raising with the last of them ends any overwatch held (`Combatant.spend_reaction()`; the prompt says when it
would: `is_last_of_overwatch()`). It is offered when a hit is about to land, on whoever's
turn: a shot's first hit on its bearer, a strike's (those an axe cleaves through as well), or a blast's, their own
side's grenade included. Never for a miss, but for a sword's that grazes.
Whoever raises has the shield's defense against that hit and every later one until the turn ends, whosever turn it is
(`Combatant.damage_from()`; `Battle._begin_turn()` lowers everyone's). It is Defense and not Armor, so Armor Piercing
does nothing to it, and a raised shield is what turns a hammer's **Blunt** off (`Docs/MELEE.md`). The later rounds of a machine gun's burst are
later hits. It is not offered when it is raised already, when no reaction is left, or when the hit would down them even
so, whatever its damage is rolled at (`Battle._may_raise()`); it is offered when it changes nothing about that hit, since there may be others. Nor to
anyone who has made an **All Out Attack**, till their next turn starts: a shield gives them nothing, raised or planted, and one they had up comes down
(the user's: `Docs/SKILLS.md`, "The Heavy"). Each shot of an **Unleash** is an attack of its own, so one not raised for the first is offered again for the next.

**Two of a dwarven Guardian's skills are for shields** (`Docs/FACTIONS.md`). **Held Against Them** has a raised shield give 1 more against anyone
with Grudge Marks (`Combatant.defense_parts()`). **Never Lowered** has it up all the time: `Combatant.keeps_shield_up()`, seen to wherever a shield would come
down, so that `shield_raised` is true from the battle's start, no attack is held for it, no reaction is spent, and Blunt never counts. An All Out Attack takes it down
all the same, till their next turn starts. It needs a shield in a weapon slot.

**The Tower Shield's bearer may Hunker Down anywhere** (`Combatant.can_hunker_anywhere()`). While hunkered with one
(`is_behind_shield()`), in cover or not, every shot at them has `Shot.cover` `HIGH` and is never flanking
(`LineOfSight.find_shot()`), so **Cover** and **Hunkered** both come off it, from every side. It ends as hunkering
does. Melee counts no cover, so it does nothing against a strike.

## The battle holds the attack

Everything but how much damage it does is rolled first, then held as the hit would land (`Battle._hold()`, the `Held`): `_fire_rounds()` stops at
the round that hits (the rest of a burst is rolled after), `_land_held_swing()` and `_go_off()` wait whole. Until it lands
nothing else is taken from either side but what answers it:

| Order | What it says |
|---|---|
| `raise` {attack, unit} | This one raises theirs |
| `parry` {attack, unit, blade, chance} | This one parries a melee hit instead, and strikes back (`Docs/MELEE.md`, "Parry") |
| `take` {attack} | Nobody else of ours does |
| `choosing` {attack} | Our 5 seconds have started, for the other player's screen |

`attack` is the `seq` of the message that told of it, as its receiver has it. Having `played` that message is a
`take`. The attack lands as soon as everyone asked has said, or, between two players, after `reaction_seconds` and
`SHOT_GRACE` (17 s), or as whoever is asked drops out.

**The message told as it is held** is the usual `shot`, `strike` or `throw` with `held` (each unit asked, and the `Blow` that is
about to hit them, as `Blow.facts()`, with whether they may `raise` and may `parry`) and without what has yet to happen: the held round has no `toll` and 0 damage, a strike's `damage`
and a throw's `toll` are null, its `cleaved` or `caught` empty. Whether it is a critical one is told, and the prompt says so.
**How much it does is not rolled until it lands** (`Battle._hit()`), so the prompt has the least and the most it may take, raised
or not, and nothing sent says more (`Docs/MELEE.md`, "Spread"). **`landed`** then says it: `raised` (who did), and the held round
and those after it, or `damage` and the rest of what a strike did, or `caught` and `toll`; and all of the first message again, its kind as `of`, for a
player whose map opened in between. **The computer's units always raise theirs, at once**, so with only them to ask
nothing is held: the ordinary message has `raised`.

## The map plays it

`Reactions` owns a `ShieldReactions` (`Scripts/Combat/`), made in its `_init()`, which every `ShotPlayback` and the
`Playback` have. Whoever plays an attack stops it `Shield.AHEAD` (0.1 s) short of landing when `Shield.may_meet(event)`
says so, and awaits `meet(event, from, go_at)`:

1. Everything goes at `PACE` (0.12) and the attack itself all but stops: a round's tracer
   (`ShotOverlay.rounds_go_at`), a grenade (its tween), a blow (`CharacterModel.go_at()`, that figure alone).
2. The squad's prompts and the notice are the reaction window's (`ReactionPrompts`, `ReactionNotice`), with their own
   words: `1`-`6`, a click, or A / LB / RB raise or parry (`7`, `8`, `9`, `-`, `=` and Backspace raise the shield of whoever may do both); `0`, a click or B takes it. One clock for all of them, in real
   seconds, stopped by the pause menu. Between two players any menu is closed first. The other player sees the count.
3. `landed` is put into the event being played (`_take_in()`), so what plays it reads one whole message.
4. Everyone in `raised` puts theirs up (`Unit.raise_shield()`), and everyone in `parried` their weapon (`Unit.parry()`),
   awaited, and the attack goes on. Whoever parried strikes back in a message of its own.

The camera: a filmed shot or strike cuts to whoever is asked (`CameraDirector.hold()`), a blast goes back to the
tactical view, and neither can be skipped meanwhile; whether it kills is asked again as it lands (`release()`). From
above, whoever is asked is brought into view. `CameraRig` moves in real seconds, slow motion or not.

A `landed` that comes on its own, to a player back in the battle since, is played as the whole attack
(`Playback.whole()`).

`Unit.shield_raised` follows `Combatant`'s and emits `shield_changed`: a steel shield with its defense on the unit's
card, "Shield Raised" by an `EnemyStance`, on an attack lined up at them and in Additional Info. `AttackPanel` also
says what a hit would do if a target who still may raises theirs.

Sounds: `shield_raise` as it moves, `shield_metal_block` for a hit on it. The wooden blocks, `shield_bash` and the
breaks still wait for something to use them.

## The figure

The shield is on the left arm (`LeftHand/ShieldGrip`), or across the back (`Back/ShieldSlot`) whenever that hand is
wanted: with a gun or a two-handed melee weapon in hand and the shield not raised, aiming, throwing, using a medkit. `CharacterModel._held_shield()`
says how it is held and `_update_shield()` moves it there.

- **Over the left arm alone**, by a filtered blend, `shield`, between `upper` and `left` in the tree:
  `carry`, `carry_low`, `guard`, `guard_low` and `plant`, each `_steel` and `_tower`. Where each is held is the table
  `HumanoidAnimations.SHIELDS`. A model with horns or a beard has it held further out by as much as they would come through
  it (`_into_shield()`, at the bake), and its beard kept behind it as it moves (`HangModifier.gd`).
- **The body under a raised one**: `guard_<stance>` and `guard_low_<stance>`, a gun stood up at the right side.
- **Acts of the left arm**: `raise_shield` (`up` 0.18), `take_shield` off the back (`swap` 0.15, `up` 0.34),
  `stow_shield` (`swap` 0.26), the back going with each (`body_<act>`, `Docs/ANIMATIONS.md`, "The back, with the arms"). Raised off
  the arm it is punched out to meet what is coming, then drawn in to the guard. **A reaction**: `block`, in place of a flinch, the whole of
  them shoved back over their feet, or `block_low` on one knee, from the waist up alone.

A new shield is a `.tres` with a `hold` of those two, and its prop with the grip, the middle of its back, on the
origin and its face to +z; one of another size wants its own row in `SHIELDS`, and a bake. See them with
`PreviewAnimations.gd -- guard_tower take_shield --shield tower --over guard_rifle`.

The art: `MagicaVoxel/Items/SteelShield.vox` and `TowerShield.vox`, the user's, copied to `vcom/Items/`.

## Probing it

- **The rules**, with no map: a `Battle` of two sides on `BattleMap.from_scene()`'s board, `told` connected, an attacker
  with `aim` 300. After `shoot`, the `held` message, and `battle._held`; then `raise` or `take`.
- **On the map**, headless with `--fixed-fps 60`: `Campaign._server.battle._shoot(enemy, shot, estimate)` on the
  player's own turn, positions and stats set in both the battle and the map; wait for
  `reactions.shields.is_open()` and send `reaction_1` ... or `reaction_continue`.
- **Between two players**: `Docs/MULTIPLAYER.md`, "Probing it". Drop the line of whoever is asked, and of whoever waits.

## Known gaps

- The rest of a machine gun's burst leaves after the shield is up, but its sound is one recording of the whole burst.
- A player who comes back to a match while the other is still choosing can seem free to act for those seconds; their
  orders are refused until the attack has landed.
- The computer's units raise a shield at every hit it may be raised against, and never keep their reaction for later.
- A shield is not worn by the hits it takes, and has no attack of its own.

## Decided with the user (2026-12-29)

A raised shield counts against the hit it was raised for, the attack held in slow motion with 5 seconds to choose.
The prompt shows the range of damage, not what will be rolled.
Shields take a weapon slot and go with any weapon.

On 2027-01-01: their prices, 40 and 100 (they were 4 and 15); and that the computer's units have no Tower Shield and at most one Steel
Shield between them (`Docs/ENEMY_AI.md`, "What they bring").

## Decided without asking

That raising spends a reaction and, with the last, ends overwatch. That it lasts until the end of whosever turn it is.
That it is not offered against a hit that is sure to down them anyway. That one's own side's grenades may be met with it. That
the computer always raises. That behind the planted Tower Shield nobody is flanked.
