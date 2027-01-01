# Shooting

Shots and strikes in full: how a target is seen (on its own tile, or on one it could lean out to),
how a shot or a strike is lined up and confirmed, how it is settled as it is fired and lands as it
arrives, and where its round goes: `LineOfSight`, `HitChance`, `Ballistics`, `ShotPlayback`,
`ShootAction`, `StrikeAction`, and `Unit.shoot_at()` and `strike()`. It was split out of
`CLAUDE.md`, which keeps a summary, the rules that must not drift (sight, cover, flanking, the hit
chance, where rounds go) and the harness they are checked on (`Scenes/LineOfSightTest.tscn`,
Verification). The figure's side of it, aiming, leaning out and stepping out, is `Docs/ANIMATIONS.md`'s (9.13,
9.14); what the camera does with it `Docs/ACTION_CAMERA.md`'s, and what the HUD shows of it `Docs/HUD.md`'s ("An
attack lined up"); reaction fire, which takes the same path once the odds are worked out, is `Reactions`'. A
section named here
that is not in this file (Gotchas, Verification, Known gaps, another subsystem's notes) is
`CLAUDE.md`'s.

## How it works

A shot goes through four hands. `LineOfSight` finds it (`find_shots()`: from where the shooter can
fire, a step out of its cover included, to where the target can be seen) as a `Shot`;
`HitChance.for_shot()` works out its odds, once, as it is lined up (what the two of them are and have learned comes in lists of named
parts, `accuracy_parts()` and `evasion_parts()`, which a strike's odds are made of too); the player confirms it; and
`Battle._fire()` settles it, `Ballistics` deciding where the round goes. The battle finds the shot and its
odds again before it does, and refuses one that does not match (`Docs/MULTIPLAYER.md`). Every shot is then
shown by `ShotPlayback` (aim, step out, `Unit.shoot_at()`, step back). A strike is a shot at arm's length,
with nothing flying and no terrain touched.

### Whom a unit can shoot at

**Anyone its side sees whom it has a clear line to itself, at any range** (the user's, 2026-12-28). In the fog
of war a target has to be revealed to the shooter's side, which any one of them seeing it does
(`LineOfSight.is_revealed()`, `Docs/FOG.md`), so a soldier can shoot far past where they see themselves: XCOM
2's Squadsight, for everyone. `sight_range` is only how far a unit finds people. With no fog everyone is
revealed, and the clear line is all there is. All that tells against a long shot is the distance's 5% for every
4 tiles. From far enough off (40 tiles, at someone in full cover) there is no chance left in one: the player is
offered it all the same, and the computer passes it up (`ShootBehavior`).

### Seen where it leans out

**A target is seen where it leans out, too.** XCOM 2's rule (its visibility record traces "5 source
locations (default + 4 peeks) to 5 target locations (default + 4 peeks)"): the tiles a unit behind
cover can lean out to shoot from (`LineOfSight.lean_tiles()`, which `firing_positions()` adds to its
own tile) are also tiles it can be seen on. `find_shot()` first looks for a firing position that sees
the target's own tile, as it always did, so every shot there was before is unchanged. Only when none
does, it takes the first firing position (the shooter's own tile first) that sees one of the target's
lean tiles, and of those the nearest to it. Such a shot has `Shot.seen_at` on that tile and
`Shot.leaning` true; its cover, flanking, distance and height are still the target's own tile's
against `Shot.from`, so a unit behind a pillar is shot at through Full Cover. Sight therefore runs
both ways: whoever can lean out and shoot can be shot back at. A reaction passes `leans` false
(`Reactions._find_offers`), since a target on the move leans nowhere (XCOM 2's
`bDisablePeeksOnMovement`), and `watched_tiles()` is as it was for the same reason. XCOM 2's other
exceptions (unalerted enemies, units that cannot take cover) have nothing to apply to here.

### Lined up and confirmed

**A shot or a strike is made by Enter / Space or A, a click on the target or on its head in the row of them, or
the button under it**, and gone back from by a right-click, Esc or B (the user's, 2026-12-28; a right-click fired
before). `ShootAction` and `StrikeAction` read a left click on a unit (`UnitAction.clicked_unit()`), which reaches
them through `handle_input()` once `ActionController` has let clicks on the squad go to `PlayerSquad`; over a
shoulder the squad is not there to be clicked, or the shooter, who fills half the view, would be in the way of
their own target. A click on the target lined up fires or strikes; a click on another target only lines it up
(`_click()`), so nothing is ever taken at odds the player has not been shown; a click on anything else is left
alone, but over a shoulder, where `ActionController` keeps it from the squad: one that just misses would drop the aim
for whoever is behind. The heads do just the same (`pick()`), but that from above the camera goes to whoever's head
was clicked, where it stays put for a click on the map; and the button (`AttackPanel.confirmed`, passed on as
`ShotOverlay.confirmed`, which both actions listen to) makes the attack of whichever is active and not busy. While
either is up, the cursor is a hand over any of its targets (`UnitAction.hovered_unit()`, `point_at_target()`,
checked every frame, as the camera moves under a still mouse): `Input.set_default_cursor_shape()` is set only
when it changes, since setting it sends a mouse motion of its own, and is put back to the arrow as the
action ends, as the tree pauses and as it leaves the tree.

**Each target lined up is seen past the shooter's shoulder** (`CameraDirector.line_up_shot()`,
`line_up_strike()`), and the shooter's figure steps out of its cover there and then if that is where the shot is to
be taken from (`Unit.step_out()`); only the figure, so what the shot is, and its odds, are what they were. When
that view is switched off, or nowhere shows the target, it is lined up from above: the floor is changed to show both
of them, and one out of view has the camera go to it, as it may be a long way off, and back to the shooter once
Shoot is put away (`Docs/CAMERA.md`). After the attack the action is put away for Move, and the view goes back up;
with the targeting camera off the next target is lined up at once instead, as it was before there was one
(`stays_up()`).

`TargetPanel`, the small panel over a unit, is only a reaction's shot called, a medkit's and a mark's now. A click on another
target lining it up rather than firing, and the hand cursor, were decided without asking the user.

### Guns

**A shot is found for one gun** (`Shot.gun`, its place in `Combatant.guns`): `find_shot(..., gun)` and
`watched_tiles(unit, gun)` take the one in hand unless told, and `Battle._fire()` draws the shot's. With two guns there
is a Shoot for each (`Docs/HUD.md`, "The action bar"), and a Strike for each of two unlike melee weapons.

**What a shot costs, how many rounds are in it and what distance does to it are the gun's** (`Weapon`; the
numbers are the user's, 2026-12-28, and `README.md` has them in a table):

| | |
|---|---|
| `shoot` | the actions a shot takes (`Combatant.shoot_cost()`), and the fewest that must be left to go on overwatch (`overwatch_cost()`) |
| `additional_attack_actions` | on top of that for every shot after the turn's first with it: 1 for the Rifle, the Shotgun and the Sniper Rifle, 0 for the rest. Melee weapons have it too |
| `aim_drop` | percentage points off the hit chance for every whole `Weapon.DISTANCE_STEP` (4) tiles. It was a stat of the unit's, `distance_penalty`, which is gone |
| `damage_drop` | damage off for the same steps, 0 for most guns: `damage_at(distance)` is what a hit does before armor and defense |
| `spread` | how far off its damage a hit may be rolled, to either side: 1 for every weapon, for now (`Docs/MELEE.md`, "Spread") |
| `rounds` | rounds a shot fires: 1, or 5 for a machine gun |
| `crit_chance` | the chance of each round that hits to be a critical one, half as much damage again: 10 for every gun, for now, and what Opportunist and a mark add (`Docs/MELEE.md`, "Critical hits"; `Docs/SKILLS.md`) |
| `armor_piercing` | the points of a target's Armor a hit goes through: 0 for every gun |
| `two_handed` | whether it takes both hands, as every gun but the Pistol does: nobody carries two such weapons without Giant's Grip (`Docs/ROSTER.md`, "Equipment"), and a Heavy's **Firepower** does more with them |
| `pace` | seconds between those as they are seen and heard; only for show |

**Attacks after the first** (the user's, 2026-12-29). `Weapon.additional_attack_actions` is every weapon's, a gun's or a
melee weapon's, and flat: a third attack costs what the second did. What has been done this turn is the unit's:
`Combatant.fired` and `struck` count its shots by gun and its strikes by blade, each by its place in `guns` or `blades`,
emptied by `start_turn()`, told with `actions` (`Battle._standing_of()`) and taken in `Unit.take_actions()` before anyone
hears that the actions have changed. Only `shoot_cost(which)` and `strike_cost(which)` read them, and the battle's
check and charge, the buttons, the odds over heads and the AI all ask those. The caption says both costs before the
first attack (`UnitAction.attack_cost_text()`). Decided without asking the user: each weapon is counted apart, two alike
too, so changing guns gets another first shot; overwatch takes what a first shot does however many went before,
as it did; and a reaction, being outside the unit's turn, is not counted.

**Out of range.** `Weapon.reach()` is where the drop leaves a hit no damage to do (16 tiles for the Shotgun and
the Light Machine Gun, infinite with no drop), and **a target there is no shot at all**. `LineOfSight._within_reach()`
leaves out every firing position that far from it, in `find_shot()` and `watched_tiles()`, so the actions, the row of
targets, overwatch, reactions, the AI and the battle's own check all follow with nothing of their own. A unit
may step out into range. Only the drop counts: a hit that the target's defense would stop is a shot like any
other. With nobody else to shoot, Shoot's caption says who is out of range (`LineOfSight.is_only_too_far()`).
So with two guns of different reach `find_shot(a, b)` can find a shot where `find_shot(b, a)` does not; `sees()`
knows nothing of guns, and still runs both ways.

**Sure to hit** (some Freemen's shots: `Estimate.guarantee()`) is 100 for the first round, whatever the sum, and a burst's others are taken off that: 100, 75, 50, 50, 50.

**A burst.** `HitChance.Estimate.odds` has the chance of each round, `chance` being the first's: each is the sum,
held to 0 to 100, less `HitChance.BURST` (0, 25, 50, 50, 50), and never under `BURST_LEAST` (10). The least is a
burst's alone. A reaction's penalty (`HitChance.reaction_penalty()`: 15, or less near a Support with **Covering Fire**) is in
the sum, so it is off every round. `Battle._fire()` rolls and
settles them in order, each `Path` traced on the ground the rounds before it have left. All of them are fired: once
the target is down the rest are not rolled, and fly as misses. Each that hits rolls its own critical.
**What skills add to the damage is the first round's alone**, hit or miss (the user's, 2027-01-01: `Blow.of_shot()` with `is_later` adds nothing), Flanker, Firepower, Inspire, Crossfire and
the rest: on all five it came to five times what it does for any other gun. The panel, the assists and the AI ask the same. A burst is one shot to the magazine, and one
hit to experience however many of it land, and one chance to stun (`Docs/SKILLS.md`, "The Support"). The order says all the odds the player was shown (`odds`), and is refused
unless they are all the battle's.

**Seen,** a burst is one coroutine (`Unit.shoot_at()`): a round leaves every `pace` seconds with a kick, a flash and a
tracer of its own, whatever has landed of those before it, and lands when its tracer does. The damage called over
the target grows with each hit, and at the last says how many landed ("12 (3 of 5 hit)"), after "CRITICAL" if any was one. It is heard as one
sound, of all five, whose shots are `pace` apart: change one and the other has to follow.

**Adding a gun** is a `Weapon` `.tres` in `Resources/Items/` tagged `gun`, with these set, its `sound` (a family in
`SoundCues`) and `hold` (`Docs/ANIMATIONS.md`, "The other guns"), its prop scene, and a stack in `Resources/ShopStock.tres`.

Decided without asking the user: that the least of 10% is only for machine guns; that the penalties are percentage
points; that every round is fired; that overwatch needs the shot's actions; and that defense does not count
towards what is out of range.

### Emptying the magazine

**Unleash** (a Heavy's skill, `Docs/SKILLS.md`) fires at one enemy until the magazine is empty, for `Battle.UNLEASH_COST` (3) actions, whatever the gun and however many shots are
left in it: a Rifle's five, a Pistol's seven, three bursts of a Heavy Machine Gun. It needs a gun with a magazine and a round in it.
**It is done once a battle** (the user's, 2027-01-01), whichever gun it was with: `Combatant.unleashed`, set as its actions are paid, so one called off before its first shot (next) can still be done.

- **Every shot is an attack of its own** (the user's). `Battle._unleash()` fires one with `_fire()`, as any other, and `_go_on_unleashing()` the next once that is over: each spends its
  round, is rolled, may be critical, has its own chance to stun, is held for a shield, earns its experience, and is a `Deed` that may be **fired first at** (next). If whoever is
  firing is killed so in the middle, the rest is never fired. The actions are paid before the first and never given back after it.
- **All of them at the odds the player was shown**, as a burst's rounds are: the estimate is the first shot's and is not worked out again.
- **It empties the magazine though the target fall** (the user's). The rest of it then goes off past where they stood in the message of the shot that killed them, as a burst's
  rounds do, with nothing to roll but where each goes: they hit nobody, and break what they strike.
- **A target still up that can no longer be seen**, its ground gone or its cover, ends it there with the rounds that are left.

`UnleashAction` is a `ShootAction` that sends `unleash` for `shoot`, and the panel says what all of it would do (`Docs/HUD.md`). Its messages are `shot`s with
`unleashed`, `shots` (how many of the magazine's this one is: more than one for the last, with a target already down) and, but for the last, `goes_on`. `ShotPlayback` keeps whoever is firing out of
cover with the gun up from the first to the last, and the target leaning out, with `between_seconds` (0.3) between two; anything that comes between
them, such as a shot fired first, has both stand back (`break_off()`), and the next shot starts as if it were the first. The camera's part is in `Docs/ACTION_CAMERA.md`.

### Firing first

**Overwatch may be for more than walks** (Hair Trigger, `Docs/SKILLS.md`, "The Sharpshooter"): whoever is about to shoot, throw a grenade, use a
medkit or strike can be shot at **before** they do it (the user's, 2026-12-30), and if they are downed it never happens. A Stabilize (`Docs/DYING.md`) can be shot at before it wherever a medkit's use can. It is the
battle's to stop, so everything a unit does with one of those goes through it, whoever does it:

1. What is about to be done is a `Battle.Deed`: who, what, whom to, the method that does it (`does`) and the one that says whether it still can be
   (`can_still`). `_about_to(deed)` puts it on `_deeds`. **Nothing has been paid for it yet, nor rolled**, but the reaction of one that is
   itself a reaction.
2. `_who_may_fire_first()` finds the other side's units on overwatch with a round, a shot at the doer and a skill for that kind of deed (`Combatant.reacts_to()`). None: it
   is done there and then, as if there were no such thing. The computer's side is never asked, and nobody in the middle of something of their own is.
3. Otherwise `about` is told, and the battle waits (`_is_waiting()`) for `interrupt`, with the odds shown, or `pass`.
4. `interrupt` spends the reaction and is a shot like any overwatch shot, with its penalty, and **a `Deed` itself**: it may be fired before in its turn. So
   `_deeds` is a stack, the last on it the one being asked about. After it whoever is left is asked again, about what it was fired before.
5. Once nobody may, or wants to, the deed is done (`_go_ahead()`), at the odds it was ordered at. If it cannot be any more, the doer or
   the target down (dead, for a medkit or a Stabilize) or moved, or the ground it needed gone, it is called off (`_call_off()`, `undone`): nothing is spent, a reaction is given back, and a
   charge has cost its move alone.

**It can only end**: each shot fired first spends a reaction, and Clean Kill gives one back only for a kill.

**On the map** `FirstFire`, a child of `Reactions`, plays `about`, `undone` and shots that `interrupts` (`FirstFire.is_for()`): the figure gets ready to do it, everything
goes at `PACE` (0.25), and the prompts, the notice and the 5 seconds are a walk's (`Docs/HUD.md`). In the middle of a walk (`along`), about a reaction to it,
`Reactions` has it played with the walk held; otherwise `TurnManager` does. The notice names nobody the player is not shown.

**An order may be stopped like this**, so its action goes on waiting through all of it: `ActionController` counts it as played only at the message that
answers *it* (`awaits()`), and never at one that answers what its own player said in between, about a shot fired before theirs. That once left the
controls shut for good. **Anything new that a unit does to another**, if overwatch should be able to stop it, is a `Deed` with a kind in `Combatant.TRIGGERS`, a level of the skill, and words in
`FirstFire` and `OverwatchAction.DEEDS`.

Decided without asking the user: only these four kinds (not reloading, marking, aiming, hunkering or overwatch itself); the odds being
an overwatch shot's; whoever is about to act being seen leaning out of their cover, but not in the middle of a walk; Lightning Reflexes making the first
of them miss too; the slower pace; and the words.

### Assists

A Freeman may ask others to shoot at the same target after them (**Assist**, `Docs/FACTIONS.md`, which has the rules). `ShootAction` looks for everybody who could
as a target is lined up (`Assist.all()`, `_look_for_assists()`), the panel lists them with their odds (`AssistList`), and the order names those picked,
`assists`: `[id, odds]` each, in the order they fire. The battle works the same list out (`Assist.read()`) and refuses an order that has anything else in it.

Each is an overwatch shot that takes no overwatch: `_go_on_assisting()` has it as a `Deed` (so Hair Trigger may stop it), a reaction, by `_fire_reaction()`, once the one before
is over, a shield, a second shot and all. A target that is down by then is shot at all the same, where it stood: `Shot.target` is then
nobody on the map, so **anything that plays a shot has to do without a target** (`Playback.shot_of()`, `ShotPlayback`, `CameraDirector.open_shot()`).

### Shooting again

**Second Barrel**, a Guildgunner's (`Docs/FACTIONS.md`): having missed somebody with Grudge Marks, every round of it, they may shoot again there and then, for a reaction and a round
(the user's: asked, never by itself, and at full odds). Whatever the shot was, one on their own turn, on overwatch, an assist or one fired first, but for one
of an Unleash.

1. As a shot is over, `Battle._shot_again()` works out whether there may be another, afresh, and at what odds. Never for the computer's, nor for a player who is away.
2. If so `_ask_again()` tells `again`, and nothing else goes on (`_is_waiting()`) until its player says `again` or `pass`, or `reaction_seconds` and `SHOT_GRACE` are up.
3. `again` spends the reaction and fires, as a `Deed`; `pass` tells `undone`. Either way what the first shot led to goes on after: the walk it was fired at, the next assist, the deed it was
   fired before. A miss may be asked about again, with another reaction.

On the map `ShootAgain`, a child of `Reactions`, plays it, for whichever of `TurnManager`, `Reactions` and `FirstFire` has the shot that missed: the shooter keeps the gun up, everything goes at `PACE` (0.35), and
the prompt, the notice and the 5 seconds are a reaction's. The order that began it all is answered only once the last of it has been seen.

### Settled as it is fired, landing as it arrives

**A shot is settled when it is ordered and seen to land when it arrives.** `Battle._fire()` rolls, then
asks `Ballistics` for the `Path` of each round, one but for a machine gun's: the sight line for a hit; for a miss, XCOM 2's placement, an aim
point on a ring around the target's body (or, `COVER_SHARE` of the time, on the target's cover) traced
with `Board.cast()` until something stops it or it leaves the map; takes the damage off and breaks what is
struck; and tells everyone. `Unit.shoot_at(shot, outcome, grid, fired, landing)` then shows it: first the
shooter's figure takes aim at the target's eye (turned to it, gun up: at once if the shot was lined up
with `aim_at()`, as `ShootAction` and `ShotPlayback` both do before anything else). The figure kicks and
flashes, and the `Round.muzzle` says where its muzzle was, which `ShotOverlay` draws the tracer from (from close to
it is a `Tracer` in the world): only the drawing, as every path is still flown from the eye. For a hit the target's figure then picks where the
round is seen to land (`Path.wound`, `Docs/BLOOD.md`), which the tracer is drawn to (`Path.drawn_to()`).
It then calls `fired` (`ShotOverlay.show_round()`, which draws the tracer and says how many seconds it takes),
and once they are up `landing`, and only then damages the target (or has it duck a miss), the muzzle as where the hit came from and the
wound as where it landed, and reports any terrain the round struck through `CombatGrid.strike()` as
`terrain_struck`. `shoot_at` is a coroutine; always `await` it. A step out walks with `keep_facing`, so
the shooter sidesteps out and back with its gun on the target.

`Ballistics` shoots at a leaning target where it leans to: a hit flies to the eye over `Shot.seen_at`,
which is the sight line, and a miss is aimed round the body there and kept clear of the target both
where it stands and where it leans; the cover a miss can be aimed at is still the cover beside its own
tile. The rest is for show. The target's figure leans out for as long as the shot is lined up, and
through the shot, as XCOM 2's targeted units hold their peek until the shooter is back in cover:
`Unit.lean_out(tile, watch, grid)`, called by `ShootAction` as the target is lined up, by
`ShotPlayback` as the shooter turns to it, and by `Unit.shoot_at()` itself, which waits until the
target `has_leaned_out()` before it fires and, for a shot nobody lined up, has it lean back once the
round has landed. It leans from the cover standing square to the way it leans (of two, the one more
toward the shooter), turned to face that cover: `wall_lean_*` at high cover, `crouch_lean_*` on one
knee at low, its head turned to the shooter. `lean_back()` waits for any flinch or duck to play out,
so the hit is seen landing on it out there, and is called off if it is leaned out again first, so it
never bobs back between two shots; walking, falling or readying anything stands it back at once.
`Unit.lean()` is how far out its head is (the lean's `reach` toward the tile), which `aim_point()`
adds, so the shooter's aim, the sight line, the reticle and the called result all follow the leaning
figure, and `Blood` looks for the figure there. A hit on it is drawn landing on the part of it that is
out (`Unit._wound_on()`: a wound its cover hides from the muzzle is picked again, on the figure's own
generator). Only the figure moves: the unit never leaves its tile, so coins, reactions and everything
else that reads `tile_at()` see nothing.

### Through a window

**A window is no obstacle to a shot.** A kind with `PieceKind.window` is no cell or edge to the rules
(`Docs/GLASS.md`, the user's 2026-10-27), so `LineOfSight` sees through one, both ways, and a target
behind it is lined up as one in the open would be, but for its cover: the piece under the window, its
sill, a cell high, is half cover to both sides, as a fence is, and the window adds none. A round traced
voxel by voxel meets the window's frame and passes its glass, so a miss can bite the frame or fly on
through a pane; a miss is never aimed at a window (`Ballistics._cover_faces()` reads edges), only at
its sill. Every round's line, hit or miss, shatters the panes of any window it crosses, once it has
landed (`round_flown` -> `VoxelTerrain.shatter_along()`): nothing the shot rolled, nor anything the
rules read, changes.

### A strike

**Strike is a shot at arm's length.** `StrikeAction` is laid out as `ShootAction`: its targets are the
enemies up next to the unit, as `Tactics.is_next_to()` has it (the AI's point-blank range, so the
two cannot drift), nearest first; Tab / Shift+Tab cycle them, Enter / Space strikes (or a click, as
above), and `ShotOverlay.show_strike()` draws the same reticle and panel ("On the next tile" where a shot says
the cover). It costs `Combatant.strike_cost()` (the weapon's `strike`, and its `additional_attack_actions` after the
first) and is dimmed without the actions or an enemy next to the unit. The odds are
`HitChance.for_strike()`, Melee Accuracy with the weapon's `strike_bonus`, worked out once as the target is lined up;
`Battle._order_strike()` rolls them. **What a hit then does, and a miss with a sword, are `Docs/MELEE.md`'s**: the
nine weapons, their rules, critical hits and stunning. Nothing flies, and the blow touches no
terrain. Lining a target up has the figure square up to it with its weapon out (`Unit.ready_strike()`;
a rifleman draws it off his back), and `Unit.strike()` is a coroutine: it plays the swing and shows all that
comes of it at the swing's `impact` moment (its `strike_<hold>` clip's metadata), and returns then, so the
result is called as the blow lands; `Playback._strike()` then awaits `Unit.recover()`, the follow-through,
before the action completes. **With the Scout's Charge** a move comes with it, always lined up from above, on whichever tile next to
the target the player points at (`Docs/MELEE.md`, "Charge"). It is busy throughout, so a kill that wins the battle finds the action mid-play
and leaves it to be put away as it completes.

## Its scripts

`CLAUDE.md`'s Layout lists every script in a line or two; here are this subsystem's in full.

```
  Combat/
    LineOfSight.gd     cover, step-out (firing_positions(), lean_tiles()), find_shots() -> Shot (from / stepped_out:
                       where the shooter fires from; seen_at / leaning: where the target is seen, its own tile or
                       one it leans out to); find_shot(..., leans false) for a reaction; watched_tiles(); sees(),
                       is_revealed() (whom a side sees in the fog of war, and so may shoot: Docs/FOG.md)
    HitChance.gd       the to-hit sum (Estimate + Term, and critical, the chance of a critical hit): for_shot(), for_strike()
                       (melee); terms of skills' own (Elusive, Target Rich); rule_out() (sure to miss: Lightning Reflexes); roll();
                       hunker_penalty() (HUNKER, 20, off a shot at a hunkered target its cover counts against)
    Ballistics.gd      where a round goes: hits along the sight line, XCOM 2 misses -> Path (wound: where on the
                       target a hit is drawn landing, for show; drawn_to()); a target seen leaning out is shot at
                       where it leans to
    ShotPlayback.gd    every shot as it is seen: aim, step out, show, shoot_at(), step back, each part told to the
                       CameraDirector as it comes; the target leaning out meanwhile if that is where the shot sees it.
                       One the player lined up has had its aim and its step already, and goes straight off
    FirstFire.gd       Reactions' child: asks whether to fire at somebody before they do something, plays that shot, and what
                       is called off for it ("Firing first")
    Assist.gd          who could shoot at a target as well as the unit asking, with which shot and at what odds ("Assists")
    ShootAgain.gd      Reactions' child: asks whether to shoot again after a miss ("Shooting again")
    Tracer.gd          the round in the air, in the world, as seen from close to (ShotOverlay's streak from above)
```

## Probing it

The sight and shot rules are checked on `Scenes/LineOfSightTest.tscn`, the harness `CLAUDE.md`'s
Verification describes: its lanes, and how its crates break as a probe shoots there. It is always without the
fog of war, having no `FogOfWar` node.

The pillar and wall lanes show a target seen leaning out, from the other side: Enemy1 to Enemy5 see
Player3, and Enemy2 to Enemy4 see Player4, only where they lean out, through Full Cover (35 to 40%),
and Player5 sees Enemy2 only leaning out of its half cover, past the wall lane. To watch a squad
member take such a shot, swap Player3 and Enemy3's positions in a probe (`global_position`), select
Player3, activate Shoot and cycle to Enemy3 (`ShootAction._cycle()`): `current_shot()` has `leaning`
and `seen_at`, `Enemy3.is_leaning()` and `model._base` say what its figure is doing
(`wall_lean_right_rifle`), and `ShotPlayback.new(grid, overlay).play(enemy, shot, outcome)` plays one the
other way, on the map only. The rule itself is cheap to check exhaustively: teleport two units to random
pairs of tiles and compare `find_shot(a, b)` with `find_shot(b, a)` and with `find_shot(a, b, false)`,
which is the rule as it was before a target could be seen leaning.

Set `CameraDirector.targeting` to false and `often` to `NEVER` first, unless the close views are what is being
looked at (`Docs/ACTION_CAMERA.md`). A shot from the action bar is driven as the player takes it: select the shooter
(`squad.select(unit)`), `controller.activate()` the `Shoot` action, cycle its targets
(`_cycle(1)`) until `current_shot()` is the one wanted, and `_fire()`; its `_estimate` is the
`HitChance.Estimate` it was shown at (`terms`, `chance`), and the battle refuses any other, so to be sure of
a hit raise the shooter's aim, on the map's unit and the battle's `Combatant` alike. A
strike is the same through `StrikeAction` (`_strike()`), with its target next to the striker and a
melee weapon equipped on its character before the map loads. `Docs/ANIMATIONS.md` (14.3) has a
probe that renders both as they play.

Firing first is probed with somebody on overwatch on each side, their characters having the skill before the map loads
(`Character.learned`), and the computer's side made a player's (`battle.sides[1].ai = false`), as only a player is asked. `battle._deeds` is what is waited on. Try it one inside the other, with the player's own order at the bottom, and
check that `controller.busy` and `controller.interrupted` are false once all is quiet.

## Known gaps

- A target leans out of its cover only for a shot that sees it leaning, while that shot is lined up or
  played. XCOM 2 has more: a unit in cover leans out for a look every few seconds while it has enemies
  in sight, and one that is targeted holds its peek even when it is seen where it stands. Neither is
  here. Nothing but the figure says a target is leaning: the panel under it reads its cover alone, and
  the tile it leans out to is not marked as the shooter's step-out tile is. Nor does the panel say the shooter has
  stepped out: the figure does, and from above the tile.
- The lean is the base pose cross-fading (0.22 s), so the figure slides along its cover to the edge
  rather than stepping there, and its head keeps the tilt of its chest. It leans out about three
  quarters of a tile, which from straight in front of its cover at long range shows its head, a
  shoulder and half its chest past the edge and no more; a hit is drawn landing on what shows. The
  debris capsule stays on its tile; the click body goes out with the figure.
- The enemy AI counts a shot at somebody seen leaning out, and being seen so itself, as any other (`Tactics.threat_at()`).
