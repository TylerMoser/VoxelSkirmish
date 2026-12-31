# Grenades

Throwing a grenade in full: `ThrowGrenadeAction`, `Throwing` (the arc and the blast), `Unit.throw_at()`,
`ThrownGrenade` and `Explosion`. It was split out of `CLAUDE.md`, which keeps a summary and the rules
that must not drift ("A throw is never rolled, and a blocked arc is never thrown", "The blast is
what the preview shows", "A grenade is thrown so many times a battle and never lost"). What a blast breaks and throws about is `Docs/DESTRUCTION.md`'s, and the
throw's clips `Docs/ANIMATIONS.md`'s. A section named here that is not in this file (Gotchas,
Verification, Known gaps, another subsystem's notes) is `CLAUDE.md`'s.

## How it works

**A throw is planned, then flown.** `ThrowGrenadeAction` aims with the mouse, as Move previews: it follows
the tile under the cursor every frame (`ActionController.pointed_tile()`, the tile cursor's with the
gamepad, where A throws), and a click with either button (`UnitAction.is_click()`, as a shot's target is
clicked; the left as well as the right at the user's request) or Enter / Space throws there; there are no
targets to Tab through. A left click on a squad member's figure is the one click it never sees:
`ActionController` hands it to `PlayerSquad`, which selects them, as during any action, so a throw at a tile
a squad member stands on is a right click or the keys. `begin()` works out every throw the unit can make
(`Throwing.throws_for()`: tiles within its `Combatant.throw_range()`, `Throwing.RANGE` (10) and what Strong Arm adds, whose arc is clear, about 16 ms on a map of
TestMap's size) and tints them (`throw_range`); the tile under the cursor gets the `throw_blast` layer and
`ShotOverlay.show_throw()`: the arc's points, a cross where a blocked arc stops, and an outlined bracket
with the damage (`Combatant.damage_range()`, the least and the most: each of them has a roll of their own, `Docs/MELEE.md`, "Spread") on everyone `Throwing.caught()` names, gold on the squad, leaving out
anyone the player is not shown (`CombatGrid.shows()`): a throw may be at ground nobody sees, and the preview
gives nobody away. A `Throwing.Throw` is a parabola from `RELEASE_HEIGHT` over the thrower's floor to the
centre of the target tile's lower cell, rising `ARC_RISE` per tile (at least `ARC_MIN_HEIGHT`) above the
straight line, cut into `TRACE_STEP` pieces each cast through the grid with `CombatGrid.cast()`; the first
solid cell any piece meets blocks it, and `points` then ends there. Those constants decide what a throw gets
over (half cover in front of the target from the full range, the thrower's own full cover; never the tile
right behind full cover), so check them with a probe if they change. The throw costs `Battle.THROW_COST`
(1): `Battle._order_throw()` plans it again, spends a use of the grenade and settles the blast, and
`Playback._throw()` shows it through `Unit.throw_at()`. While the action is up the figure holds a grenade
ready, turned to the tile under the cursor (`Unit.ready_throw()`). The throw winds up and lets go at its
`release` moment, where a use is seen to be spent as it leaves the hand, and the grenade is off the belt if that was its last; `Playback`'s flight gets
where the hand was and shows a `ThrownGrenade` from there, easing on to the arc in its first `EASE_IN` of
the flight (timed as a fall under `ThrownGrenade.GRAVITY`), and an `Explosion` where it goes off, with
whoever it catches in the fog of war shown from then until the throw is over (`Docs/FOG.md`), and the blast
lands as the grenade arrives: `Unit.take_hit()` on everyone caught, then `CombatGrid.blast()` with the
cube's cells. Results are called together (`ShotOverlay.flash_results()`, over the heads). The action stays
busy `Playback.AFTERMATH_SECONDS` and until no unit is moving, so anyone the blast dropped has landed before
the next throw is worked out. The 3D effects go under the map root. A throw may be filmed from close to
(`Docs/ACTION_CAMERA.md`): the thrower's arm, then the grenade followed or watched go, then where it lands, all of
it told to the `CameraDirector` by `Playback._throw()`. It is always aimed from above, where the ground is.

**A grenade is thrown once a battle and never lost** (the user's, 2026-12-30: until then a thrown one was gone from its character for good). It
stays equipped, and can be thrown again in the next battle. Each one carried can be thrown `Combatant.grenade_uses()` times, once or, with a Heavy's **Bandolier**, 2 or
3 (`Docs/SKILLS.md`), so two of them are two throws, or up to six. What has been thrown is the battle's to remember, as a medkit's uses are:
`Combatant.grenades_used`, a count for each of `grenades()`, all none as it begins, told in `Battle._standing_of()`. `grenade`, the one it would throw next, is the
first with any left, Item 1 before Item 2 before Item 3, so one is thrown out before the next is begun. With none left Throw Grenade stays on the bar, dimmed, and says so
(`throws_left()`); its corner counts them. The belt shows only those that can still be thrown (`Unit._dress()`). Nothing about it is kept on the character or
in a saved roster.

**Windows are thrown through, and a blast shatters glass round it** (`Docs/GLASS.md`). A window
(`PieceKind.window`) is no cell or edge to the rules, so an arc's casts pass it, and only the wall
round it can stop one: a throw through a window under a lintel clears only where the arc crosses at
the window's height, coming down steeply from across a room. The grenade in flight shatters every pane
it passes through (`ThrownGrenade.GROUP`, traced each frame by `TerrainDestruction._shatter_passing()`),
and its blast every pane within `VoxelTerrain.GLASS_BLAST_REACH` (3) cells of where it goes off,
whatever stands between (XCOM 2's three tiles), besides breaking any window with a side in its cells.
None of it changes what the blast catches.

A grenade is a `Grenade` (`Items/Grenade.gd`, a `BattleItem`): its `damage`, `spread`, `blast_size` (odd, tiles
across), `environment_damage` and `blast_force`. `FragGrenade.tres` is the one there is: 5 damage with a spread of 1, 3
tiles across. What it does is a `Blow`, `Blow.of_blast(grenade, thrower)`, with the thrower's **Firepower** in it.

## Its scripts

`CLAUDE.md`'s Layout lists every script in a line or two; here are this subsystem's in full.

```
  Combat/
    Throwing.gd        RANGE (10, before any skill); is_in_range(from, target, reach); plan() -> Throw (the arc, blocked or not), throws_for(unit);
                       the blast: blast_cells(), is_caught(), caught(), blast_tiles()
    ThrownGrenade.gd   a grenade in flight along a Throw's arc, from the thrower's hand, as the grenade's
                       model tumbling about its middle; for show; frees itself as it arrives
    Explosion.gd       a grenade going off: fireball, flash, smoke, for show; go_off(), frees itself
```

## Probing it

A throw is probed headless, as the rest is (`CLAUDE.md`'s Verification). The rules need no action:
`Throwing.new(grid)` plans a throw from one tile at another (`plan(from, target)`, a `Throw`: its
arc's `points`, `is_clear()`, and `blocked`, the `Board.RayHit` that stops it), lists every throw a unit
can make by the tile it is thrown at (`throws_for(unit)`), and says whom a blast catches (`caught(target,
size)`); `Throwing.blast_cells(target, size)` is the cells it takes. To throw, give the character a
grenade before the map loads (`Docs/ROSTER.md`, "Probing it"), activate `ThrowGrenade`, stop its
`_process` (it follows the real cursor), then `_aim(tile)` (within its `throw_range()`) and
`_throw_lined_up()`: the blast lands as the grenade arrives, and the action stays busy until nobody is
moving. After changing `RELEASE_HEIGHT`, `ARC_RISE`, `ARC_MIN_HEIGHT` or `TRACE_STEP`, plan throws over
half cover from the full range, out of the thrower's own full cover, and at the tile right behind full
cover, which must stay out of reach.

## Known gaps

- There is one kind of grenade, and a unit throws the first it carries: with several kinds there is no
  way yet to pick which, and every one of them is thrown out before the next is begun. Grenades do not bounce or roll, and a blocked arc is simply not thrown; walls
  inside a blast shelter nobody. Only Hair Trigger reacts to a throw. From above, no camera move follows one either.
- `Throwing.throws_for()` plans every tile in range each time Throw Grenade begins, about 16 ms on
  a map of TestMap's size; a bigger range or map may want it spread over frames.
