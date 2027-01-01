# The targeting camera and the action cameras

The camera down among the units: over the shoulder of whoever lines up a shot or a strike, and close on
attacks as they play out, as in XCOM 2. `CameraDirector` decides and moves it, `CameraScout` finds it a place,
`CameraShot` is a view, `SlowMotion` the pace of a battle. The tactical view above, which it takes the screen
from and gives it back to, is `CameraRig`'s (`Docs/CAMERA.md`); what the HUD shows of an attack lined up is
`Docs/HUD.md`'s, and the rules of shots are `Docs/SHOOTING.md`'s. A section named here that is not in this file
(Gotchas, Verification, another subsystem's notes) is `CLAUDE.md`'s.

## What the user decided (2026-12-28)

From a page of mock-ups and a list of questions, so not to be "fixed": attacks are lined up **over the
shoulder**, laid out **as XCOM 2 does**; a kill is shown by **cuts**; shots, strikes, grenades, reaction shots
and the enemies' attacks may be filmed, moves never; by default **every kill, and one other attack in four**;
the targeting camera and the action cameras are **switched off separately**, and how many attacks are filmed can
be turned down; the figure **steps out of its cover as it aims**; where something blocks the view another angle
is taken and squad mates close by are faded, and **if the view would still be blocked, or inside something, the
tactical view stays**; the fog of war at eye level is **haze**, and **there is none in a battle without the fog**;
**slow motion on kills and reaction shots** (a kill, here and all through this file and its code, is anybody going down, or dying: `Docs/DYING.md`); how many attacks are filmed is **told as a percentage**, never as a
word like "Some";
**any key skips** what is being filmed; nobody is shown **face on**, as they have no faces; nothing is done to make
targets easier to see at night. (Critical hits were to stay out of the rules too; they came in on 2026-12-29,
`Docs/MELEE.md`.) A strike that kills only somebody it cleaves through is a kill like any other.

## How it works

**There are two cameras, and the tactical one never stops.** `CameraDirector`, a node in each combat map after
`TimeOfDay`, has a `Camera3D` of its own (`camera()`) and makes it the current one for as long as there is
something to see from close to. `CameraRig` goes on out of sight meanwhile, gliding, following and framing as
ever, only deaf to the player (`held`). So whatever was asked of it is done by the time the view comes back, and
the view goes back to wherever the rig is by then. Nothing else in the game knows which camera has the screen,
but for what asks `is_close()` (over a shoulder or filming), `is_aiming()` or `is_filming()`, and hears `changed`.

`state` says what it is doing:

| | |
|---|---|
| `AWAY` | the tactical view has the screen |
| `LINED_UP` | over the shoulder of whoever is lining up an attack |
| `FILMING` | on an attack playing out, which any key skips |
| `COMING_BACK` | on its way up; the tactical view hears the player again already |

**Lining an attack up.** `ShootAction` and `StrikeAction` call `line_up_shot()` / `line_up_strike()` for each
target they line up, and `let_go()` as they are put away. Whichever way one is lined up, the player sees whom: from
above the camera goes to anyone out of view (`Docs/CAMERA.md`). It goes down to the shoulder in 0.65 s, across from one
target to the next in 0.4 (round the shooter, not through them: `CameraShot.about`) and back up in 0.6, passing
over a little higher than the straight way (`ARC`). If the way would take it through anything solid, or through
anybody (`CameraScout.is_way_open()`), it cuts there instead. It returns false, and the attack is lined up from
above as it was before there was this camera, with `targeting` off or with no place to see the target from.

**An attack playing out** is told to it a step at a time by whoever plays it, `TurnManager` and `Reactions` round
the whole of it, `Playback` and `ShotPlayback` inside:

1. `roll(event, reacting)`, before any of it is seen, settles how much of it is filmed.
2. `open_shot()`, `open_strike()` or `open_throw()` cuts to whoever makes it, if it is filmed from the start:
   from close behind their other shoulder or from beside them for the player's own shot, over the shoulder for
   anyone else's, beside the two of them for a blow, behind the arm for a throw.
3. `before_trigger()`, awaited, holds the attack until that has been looked at: 0.6 s for a shot the player lined
   up, 0.8 for anyone else's, 0.25 for a blow, 0.45 for a throw.
4. `flying()` hands it a grenade, which it goes after, behind and to one side, if that is open all along the arc
   (`can_chase()`), and else watches go; 0.25 s before it lands the view cuts to where it goes off.
5. `landing(hit, fatal, last)`, called for each round of a shot, as the harm is done and before any of it is seen, cuts to whoever was attacked, knocks
   the view, and starts what is given to looking at it.
   A machine gun's burst cuts there once, with its first round to land, or with the one that kills if the attack
   was not filmed from its start; a kill's slow motion starts with the round that kills.
6. `wrap()`, awaited once the attack is over, waits that out and starts back to the tactical view.

**The shots of an Unleash are filmed as one attack** (`Docs/SHOOTING.md`, "Emptying the magazine"): whether they are is rolled at the first, and `wrap(true)` after each but the last leaves the
view where it is, on whoever is being hit, for the next `roll()` to go on from. The slow motion of the kill comes at the shot that kills, with the rounds let off after it behind.

**How many are filmed** is `CameraDirector.often` (`Often`, its odds in `CHANCES`, what the player is shown in
`OFTEN_NAMES`):

| | Shown as | |
|---|---|---|
| `NEVER` | Off | nothing is filmed |
| `KILLS` | Downs Only | every kill, as it lands |
| `QUARTER` | Kills + 25% (the default) | those, and a quarter of all attacks from the start |
| `HALF` | Kills + 50% | those, and half |
| `ALL` | 100% | every attack from the start |

**The opening is rolled before anything is seen, on a generator of its own, and never
goes by what comes of the attack:** a close view from the start that only came with kills would give every kill
away. So a kill that was not rolled is played as any other attack up to the moment it lands, and only then cuts
to whoever is killed. A shot lined up over the shoulder stays there if it is not filmed, until it lands.

**The pace** is `SlowMotion.run_at()`, which goes through `Engine.time_scale`: figures, debris, tweens, timers and
the sounds of the battle all slow at once. Each kind of landing has its list of [pace, real seconds]:

| After | |
|---|---|
| a kill by a shot (`SHOT_KILL`) | 0.45 for 1.3 s, then 0.45 s at full pace |
| a kill by a blow (`BLOW_KILL`) | 0.12 for 0.5 s, 0.55 for 0.75, then 0.5 at full pace |
| a kill by a blast (`BLAST_KILL`) | 0.5 for 1.1 s, then 0.8 at full pace |
| a reaction's shot (`REACTION`), from the trigger on | 0.5 for 0.7 s, then 0.2 at full pace |
| a kill by one (`REACTION_KILL`) | 0.35 for 1.3 s, then 0.45 at full pace |
| filmed, nobody killed (`FILMED`) | 1.0 s at full pace |
| only watched from the shoulder (`WATCHED`) | 0.75 s at full pace |

A reaction's shot is slow wherever it is seen from, with any setting above Kills Only. With Kills Only one that
kills is any other kill, slow only once it lands: slow from the trigger on, it would tell of the kill first. A kill
with nowhere close to see it from is seen from above at full pace, unless it is a reaction's.

**Nothing about a match slows with it.** How long a player has to choose a reaction, how long a turn may take and
how long the server waits for anyone are real seconds, and may be another player's: whatever counts them takes
`SlowMotion.unslowed(delta)`, as `Campaign._process()` does for the server and the client and
`Reactions._count_down()` for the window. New code that counts anything of a match has to as well. Another
player's game may film an attack this one does not: the battle has settled it already, and the server waits for
each to say it has played it (`Docs/MULTIPLAYER.md`).

**Skipping.** Any key, mouse button or gamepad button pressed while an attack is filmed goes back to the tactical
view at once, at full pace; the attack plays on, and nothing else hears the press. The wheel, a key held and a
button let go are no presses. `finish()` gives the view back for good, as a battle is won, forfeited or left.

### Finding a place

`CameraScout` is given where the units stand and returns the cheapest `Found` (a `CameraShot`, which side of the
line it is on, its cost and whoever is in the way), or **null: no place, so the tactical view stays.** For each kind
of view it tries a list of places on both sides, nearer and further, lower and higher (`over_shoulder()`,
`over_blow()`, `on_shooter()`, `on_blow()`, `on_victim()`, `on_throw()`, `on_blast()`). A place will not do at all
unless

- nothing solid is within `ROOM` (0.2 m) of it, where it is and as far as it will push in;
- nothing on the level is between it and whoever it hangs on;
- the head of everyone it has to show is on the screen, and two of three points across it are in sight, voxel by
  voxel, wherever that head is now: a target down behind low cover is looked for down there;
- nobody else is within `ELBOW_ROOM` (0.75 m) of it.

Of those that do, each costs something for how far down its list it is, for a head part hidden or behind glass, for
anybody else in the way, for crowding (five feelers into the view, `FEELERS`), for being on the other side of the
line from the view before, and the most for looking somebody in the face (`COST_FACE`, within 52 degrees of straight
ahead). Closer than `POINT_BLANK` (1.9 m) a shot is seen from beside, as a blow is, or the shooter would be all there
is to see.

**Whoever else is in the way is faded** (`Found.in_way`, `Unit.set_see_through()`) if no other place is as good:
anybody who hides the head, chest or shins of whoever is shown or whom the view is past (`_is_in_way()`), or who
stands right before the camera, hiding nobody but filling the view (`_fills_view()`, within `NEAR_BY`, 1.7 m).

It reads the level as it is drawn, posts, lamps and glass included, and the units the player is shown. **Somebody
in the fog of war is never looked at, avoided or faded**, or the camera would give them away.

### What it shows

- **The level is whole.** The floor selector's cut is undone while the view is close (`VoxelLevel.show_whole()`),
  roofs coming back as the camera passes under them, and is as it was after. The selector hides.
- **What only the tactical view shows is on visual layer 18** (`CameraDirector.TACTICAL_LAYER`): the tile
  highlights, the gamepad's cursor, the markers over another player's units. Put anything like them on it. They go
  halfway down and are back halfway up, and nowhere else: going from one target to the next, chasing a grenade or
  turning round on the way leaves them as they were, or they would blink.
- **Haze** ends the view short of what the squad does not see: a copy of the map's environment with fog in it from
  12 m to 46, in a colour for day, dusk and night. It comes in as the camera comes down from 8 m over the ground to
  3.4. Whoever is shown must never be lost in it, and a shot may be 50 m long, so for anyone further than
  `HAZE_REACH` (20 m) it starts and ends as many times further. The ground nobody sees is dimmed as it is from
  above (`Docs/FOG.md`). **Only in the fog of war** (the user's): with none, `_ready()` leaves the camera without an
  environment of its own, so it sees by the map's, as the tactical one does, out to where the forest meets the sky.
  It asks `Board.fog`, which `PlayerSquad` sets, so the node has to come after that one.
- **The round is a streak in the world** (`Tracer`), hidden by whatever is in front of it; from above
  `ShotOverlay` still draws it flat.
- **The view is held as if by hand**: it sways a little while filming, pushes in slowly (`PUSH_MOST` 0.3 m; over a
  shoulder the lens closes instead) and is knocked by whatever lands (`JOLT_*`).
- **Sounds are heard from the tactical camera** (an `AudioListener3D` on it), or each cut would throw every sound
  to the other ear.
- **The figure has stepped out.** A shot that has to be taken from beside the shooter's cover has the figure
  standing there as it is lined up (`Unit.step_out()`), the unit still on its own tile to the rules
  (`Docs/ANIMATIONS.md`, 9.14).

### The settings

`CameraDirector.targeting` and `often` are statics, read as each attack comes, and `targeting` by the action that has
one lined up too, which goes over to the other view as it is switched (the pause menu opens over an aim on the
gamepad's Menu button: `_shown_with`); the `Settings` autoload sets and
saves them (`targeting_camera`, `action_cameras`). **Targeting Camera** and **Action Cameras** are on the main menu's
Settings page and, since nothing has to be loaded again for them, on the System tab over a battle.

**Before an attack somebody may fire first** (`Docs/SHOOTING.md`, "Firing first") `FirstFire` slows everything by the same `hold()` and `release()`, and if it is the player
who chooses lets go of the view over a shoulder, since who may fire is not to be seen from there. A shot fired first is filmed as any reaction's.

**An attack held for a shield** (`Docs/SHIELDS.md`) is stopped by `hold()` and goes on with `release()`: while the player
is choosing, presses are theirs and skip nothing, the view cuts to whoever is asked, or for a blast goes back to the
tactical one, and whether it kills is only known at `release()`.

## Adding to it

**An attack of a new kind** needs a branch in `roll()` (and in `_kills_anyone()`, for whom it can kill), an
`open_...()` called as it starts to be seen, `before_trigger()` awaited before it goes off, `landing()` just before
its harm is seen (each round's, for a burst), and its pace in `landing()`. `TurnManager._play_filmed()` does the rest. A view of its own is a
method of `CameraScout` that builds `Found`s and gives each to `_better()`.

**A new map** needs the `CameraDirector` node after `CameraRig`, `WorldEnvironment`, `PlayerSquad` and `TimeOfDay`.
Without one everything is seen from above, with an error for each node that looks for it.

## Its scripts

```
  Camera/
    CameraDirector.gd  map node: the second camera and when it has the screen (state, is_close(), changed);
                       line_up_shot(), line_up_strike(), let_go(); roll() ... wrap() round an attack; skip(),
                       finish(); the haze, the sway, the paces; static targeting, often
    CameraScout.gd     finds it a place, the cheapest of several, or null: over_shoulder(), over_blow(),
                       on_shooter(), on_blow(), on_victim(), on_throw(), on_blast(); can_chase(); is_way_open()
    CameraShot.gd      a view: at, look, lens, far (how far off whoever it shows is), about (what it swings round);
                       toward() (part of the way to another)
    SlowMotion.gd      static run_at(share), unslowed(delta)
  Combat/
    Tracer.gd          a round in the air, in the world, as seen from close to
```

## Probing it

**Set `CameraDirector.often` and `targeting` before driving an attack or rendering one**, or a quarter of them are
filmed: `Often.NEVER` for a probe of anything else, `ALL` for one of this. The director's `_rng.seed` settles the
rest. `state`, `_time` against `_seconds` (still moving or held), `_to` (the view), `_film` and `_moment` say what it
is doing, and `director.camera()` is what it sees by.

The check that found nearly every fault: hundreds of attacks from random tiles, four in five of them by cover and
the rest of the squad scattered near by, played through the real game, **with every frame looked at by code that
knows nothing of the scout.** Is the camera in a solid voxel, or in anybody? With the view held, are the head of
whoever it is about, on the screen and in sight, by rays against the level's collision? Giving every unit thousands
of health, on the map and in the battle, keeps them up for it. A kill can be filmed over and over by a director
whose `_kills_anyone()` always says so, a script extending this one put on the map's node before it enters the tree.
After each, `state` is `AWAY`, `Engine.time_scale` 1 and `rig.held` false, whatever happened.

- A probe that takes pictures has to run in a window. Shield it from the player's own mouse and keys (Gotchas), or
  their pressing anything skips what it is filming.
- Slow motion makes a frame's `delta` small, not the frames many: wait on what you are waiting for, not a number of
  frames. Where a count of frames has to stand for a time, run with `--fixed-fps 60`: a window otherwise draws as fast
  as the screen does, 165 a second on some.
- **Random input finds what a planned probe does not.** Seeded keys, clicks and gamepad buttons, held, let go and
  pressed at any moment, the settings changed and the window resized as well, with every frame checked: while `state`
  is `AWAY` the rig's camera has the screen, is not `held`, the level is not shown whole and nobody is faded; with no
  `_film` nothing is slow; the rest of the HUD is back a moment after a film; layer 18 never comes back on in a close
  view; on a quiet turn nobody is left stepped out, leaning or faded, the player can always do something, and the map
  and the battle agree. Two games in a match can each be given it.
- **What it does not find is what looks right to code and wrong to a player**, so ask as well, of every way there is
  to line somebody up (a key, a head in the row, a click, the cursor, the settings switched meanwhile, the player
  having scrolled away first): are they on the screen? And of everything that is no part of aiming, over a shoulder:
  does it do nothing? A click on a squad mate there dropped the aim, until it was asked.
- `CameraScout` alone, asked for views of units on random tiles, says quickly how often each kind is found and how
  long that takes.

**Measured** on TestMap: of 500 shots a view over the shoulder is found for 96%, of the shooter for 98%, of
whoever is hit for all; of blows 96 to 98%; of throws 85% and of blasts 97%. A search takes 1 to 3 ms, 21 at the
worst, and looking along a way for something solid 2. In over a thousand attacks played out by day, at dusk and at
night, the camera was never inside anything or anybody; at least 57 of every 60 shots and strikes were seen from close
to (51 of 60 with the targeting camera off), and about three throws in four. A view at eye level costs the graphics card a little less than the tactical one.

## Known gaps

- With no place to see a target from close to, that one is lined up from above and the next may not be: cycling
  through targets can go up and down. It is the user's rule (stay above rather than show a blocked view), but it can
  be a surprise.
- The view over a shoulder cannot be turned or zoomed by the player.
- A target behind low cover, seen at long range past a shooter behind theirs, may be no more than the top of a head.
- At night a target far from any lamp is hard to make out (the user's: leave it).
- The scout knows where units stand, not how their figures are posed, but for the head: a gun or an elbow can cross
  a corner of the view, and in about one attack in fifty whoever is hit beside cover flinches their head behind its
  edge for up to a fifth of a second.
- A block falling, or debris, can pass before the camera while it is filming: only what stands on the level is
  looked for.
- Medkits, hunkering, reloading and overwatch are not filmed, nor moves (the user's), nor a victory.
- Anybody faded is faded whole, their gear with them, and casts their shadow still.

## Decided without asking

How far each view is from what, and every number above. That the opening never goes by the result, so that a kill
not rolled gets only its cut to the victim. That a kill with no close view is not slowed. That reaction shots are
slow with any setting above Kills Only, close or not. That an enemy's shot is still framed from above first (`Docs/CAMERA.md`), and
then cut to. That a killing blow is seen from beside. That a shot whose victim has no view is seen past the shooter
again, and with neither from above. That what is heard is heard from above.
That after a shot or a strike the view and the action go back to Move, to see what came of it, where with the
targeting camera off the next target is lined up as it always was. That the camera's settings are on the System tab
as well.
