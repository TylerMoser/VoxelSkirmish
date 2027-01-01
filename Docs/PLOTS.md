# Plots and parcels

How the ground of a battle is put together, in full: `Scripts/Battlefield.gd`, `Scripts/Level/`'s `BattleLayout`,
`MapSet`, `Plot`, `Parcel` and `ParcelSlot`, `Resources/Maps/`, and the scenes and levels under `Plots/` and `Parcels/`.
What a level is made of is `Docs/LEVELS.md`'s, and painting one `Docs/LEVEL_EDITOR.md`'s. Built on 2027-01-01.

## In short

- A **plot** is a battlefield with holes in it: the corridors, what stands in them, the ring of trees round it all,
  and where both squads start. A **parcel** is a small piece of map that fills a hole: a house, a hill.
- Every battle draws a plot at random, and for each of its holes (its **slots**) a parcel at random, lying any way
  that fits. The same parcel may come up again and again.
- There are two plots, the **Village** and the **Abandoned** one, and three parcels: the **Large House**, the **Small
  Houses** and the **Knoll**. All are scenes painted with the level editor, and adding one takes no code.

## The plots

Both are laid out alike, after the user's sketch:

| | Cells |
|---|---|
| The battlefield | 44 wide (x 0 to 43), 60 deep (z 0 to 59) |
| A slot | 13 wide, 10 deep; eight, in two columns of four |
| Slots' least corners | x 6 and 25; z 4, 18, 32 and 46 |
| Corridors | 6 wide at the sides and down the middle, 4 deep at the ends and between slots |
| Starts, side 0 (south) | x 19 to 24, z 58 |
| Starts, side 1 (north) | x 19 to 24, z 1 |
| The ring of trees | one tree deep just outside (x -1 and 44, z -1 and 60), in the plot's level |
| The forest beyond it | 75 deep, the standard (`Docs/LEVELS.md`, "Scenery"): `Levels/PlotScenery.tres`, both plots' |

The ground is at y 0, and units stand at y 1, as on every map.

- **The Village** is kept up: 26 street lamps along the corridors, low stone walls across them as cover, a tree by each
  parcel in the outer lanes, a gate of wall two high in front of each start, and a screen two high halfway up the avenue.
- **The Abandoned plot** is overgrown: crates, some stacked, mounds of grass one and two blocks high, trees,
  and four of the same lamps. It had tall grass and six lamps without their lanterns, and the Small Houses a fence: the user
  had them taken out, the same day.

## The parcels

Each is 13 by 10 and brings its own ground.

- **Large House:** one building of 11 by 8 and three levels, with a hall and two rooms, four ways in, one on each side, and
  crates inside.
- **Small Houses:** two, of 4 by 6 and 5 by 4, each with two ways in and crates, and a bit of garden.
- **Knoll:** grass raised one and two blocks, with crates and trees on it.

Both parcels with houses can be cut away from height 4 (`VoxelLevel.cutaway_heights`, `Docs/CUTAWAY.md`). A battle has the
heights of every parcel in it, so one with no house has no floor selector.

## How a battle gets its ground

1. **It is rolled by whoever runs the battle.** `MatchServer._begin()`, for a battle against the computer and between two
   players alike, calls `BattleLayout.roll(rng)`: a plot, and for each slot a parcel and a **way** to lie, each as likely as
   any other.
2. **It is laid.** `BattleLayout.lay()` makes one `LevelData`: the plot's pieces in the order they were painted, but for any
   inside a slot, then each slot's parcel in the slots' order. `BattleMap.from_layout()` gives the battle that level.
3. **It is told.** The battle's `start` message has `layout` (`BattleLayout.facts()`): the plot's place in the map set,
   then a parcel's place and its way for each slot. That is 17 numbers, and empty for a map painted whole.
4. **Each game lays the same.** `Campaign._on_begun()` reads it back (`BattleLayout.from_facts()`, which is null for
   anything this game does not have) into `Battlefield.next` and opens `Scenes/Battle.tscn`. Its root, `Battlefield`, lays it
   out as it enters the tree, before any node under it is ready: the level's pieces, its floors, and a `SquadStart` for each start.

A battle knows pieces by their place in the level, so the order has to be the same everywhere: nothing in `lay()` may
draw a random number or depend on anything but the layout and the map set. Whoever comes back to a match is sent `start` again,
and so lays the same ground.

**Both players must have the same maps.** `MapSet.fingerprint()`, every piece, start and slot there is, is part of
`MatchServer.build()`, so a game with a parcel painted differently is turned away as another version. Painting a map
therefore needs no new `MatchServer.VERSION`, but both players need the new maps.

`Scenes/Battle.tscn` has everything else of a battle once: the HUD, the camera, the lights, the forest. `Scenes/TestMap.tscn`, the
map battles were fought on before, **inherits it** and gives it a level, enemies and starts of its own. It is kept for tests and
opens from the editor; the game no longer uses it. So a new HUD node or action goes in `Battle.tscn` alone.
`LineOfSightTest.tscn` is still a scene by itself.

### Ways to lie

A way is a number from 0 to 7: 0 to 3 are quarter turns, counterclockwise from above, and 4 to 7 the same after a flip left to
right. Only those that fill the slot are drawn (`BattleLayout.ways_to_fit()`). **A 13 by 10 parcel in a 13 by 10 slot has
four: as painted, turned half round, and each of those flipped.** A quarter turn would need a slot 10 by 13, or a square parcel.

Pieces can only be turned, never mirrored, so a flipped one gets the turn nearest to its reflection
(`BattleLayout.mirror_turn()`, worked out from its voxels). For every wall, window, gable, roof, fence, tree and lamp that is
exact in shape. Only a crate's boards and the blades of tall grass differ, by a few voxels nobody would notice.

## Who fights, and from where

- **Up to six a side** (`MatchServer.MOST_IN_SQUAD`, which `Campaign.SQUAD_SIZE` is): the user's, 2027-01-01. A roster of more
  chooses on the `SquadPage`.
- **Starts are only on plots.** Each side has six next to each other, filled in order. Between two players the ends are drawn by lot.
- **The computer starts on the far side's**, with as many units as the player brings and never fewer than four
  (`Campaign._enemies_for()`, `LEAST_ENEMIES`): one of each of its faction's types, and then again from the first.
- The view opens from behind the squad, looking up the map (`TurnManager._look_from_our_end()`), 5 tiles ahead of them
  (`LOOK_AHEAD`), or half of it would be forest.

## Making a parcel

1. Duplicate a scene in `Scenes/Parcels/` and open the copy. Its root is a `Parcel`, whose edge is drawn in light blue.
2. **Give it pieces of its own before painting:** on its `Level`, under **Data**, **Make Unique** or **New LevelData**, then **Save
   As** in `Levels/Parcels/`. Otherwise the strokes go into the parcel it was copied from.
3. Paint it from cell (0, 0, 0) on, as far as the edge drawn, its ground on floor 0 included: a plot leaves none under it.
4. Set the `Level`'s **Cutaway Heights**: the floors of its buildings, or nothing.
5. Add the scene to **Parcels** in `Resources/Maps/Grassland.tres`. **Add at the end**, or a probe's layouts mean something else.

**What a parcel has to keep to**, since any side of it may face any corridor:

- Units must be able to walk in from every side, and reach every tile of the ground in it.
- No fence or wall on the edge itself: that line is the plot's, and both would stand there.
- No squad starts and no units. Only the `Level` is read.

## Making a plot

1. Duplicate a scene in `Scenes/Plots/` and give its `Level` pieces of its own, in `Levels/Plots/`, as above.
2. Paint the corridors, leaving the ground out under the slots, whose edges and numbers are drawn in yellow. Anything painted
   inside one is left out of battles.
3. Move the `SquadStart`s and `ParcelSlot`s if they should be elsewhere. A slot's marker is its least corner, and its **Size** how
   many cells it covers.
4. Select the root and press **Show Random Parcels** in the Inspector to see it filled as a battle would be, as often as you
   like. **Hide Parcels** takes them away. None of it is saved.
5. Add the scene to **Plots** in `Resources/Maps/Grassland.tres`.

**What a plot has to keep to:**

- **Nothing a unit can climb on the outermost tiles** (x 0 and 43, z 0 and 59). From a block or a crate there a unit can step up
  on to the ring's treetops, and walk out of the map over them.
- Every corridor open to walk through without going into a parcel.
- Neither start in sight of the other, whatever the parcels: with the fog off, a squad could be shot on the first turn. That is
  what the gates and the screen halfway are for.
- **A plot of another size** needs more: the forest and its ground plane, in `Battle.tscn`, fit 44 by 60 from cell (0, 0, 0) and
  are every plot's. They would have to become the plot's own first.

Six parcels or a hundred cost a battle the same. What counts is how much ground there is.

## Probing it

Probes are not in the repo (`CLAUDE.md`, "Verification").

- **A battle on a chosen layout:** set `Battlefield.next = BattleLayout.from_facts(PackedInt32Array([plot, parcel, way, ...]))`
  before `Battle.tscn` is instantiated. Opened with none, as with F6, it rolls one on the global generator, so `seed()` first repeats it.
- **The ground with no scene:** `BattleLayout.roll(rng, plot).lay()`, then a `VoxelVolume`, `LevelRules` and a `Board` on it.
- **After painting a plot or a parcel,** check a few dozen layouts of each plot: every tile of the ground reached from a start
  (`Board.find_reachable()`), none of it outside the plot, the corridors reached with the parcels' tiles shut, and no
  start with a line to another (`LineOfSight`).

**Checked as it was built:**

| What | How it went |
|---|---|
| 200 random layouts, by the list above | all sound, every parcel seen every way round |
| 3,000 rolls | both plots and all three parcels come up as often as each other |
| Turned parcels, voxel by voxel | none off; flipped, only crates and tall grass differ |
| 82 battles of the computer against itself, 6 a side | no order refused, no rule broken; 12 to 90 turns, 39 won from the south and 43 from the north |
| Four battles through the real scene | 270 orders, none refused, the map and the server alike at all 28 comparisons |
| Two games in two processes | the same 5,533 pieces; the same again after a dropped line, and after the game was killed and opened again |
| A game with one crate more in a parcel | turned away |
| Random keys and clicks, 13 runs of about a minute | no two units on a tile, nobody off the map, no errors |

**What testing found, and was mended:** blocks beside the ring let units climb out of the map over the trees; a mound nobody could
get up on; an opening view that was half forest; a battle report with room for four rows; and a slow load.

**What it costs**, on the laptop it was made on (an RTX 3060): a battle takes about 4.2 s to come up, against 2.2 s for TestMap,
which is about two thirds as big. Most of that is building the voxels, for the battle and for the map, and their meshes. A frame takes
2.9 to 3.7 ms of the graphics card at 1280 by 720, as TestMap's does.

## Known gaps

- Parcels do not fit slots a quarter turned, since none is square.
- Nothing stops one parcel filling every slot: one battle in about 2,200 is all the same one.
- Nothing checks a plot or a parcel as it is painted. The list above is a probe's to check.
- Every plot is 44 by 60, with the one forest.
- There is one map set, `MapSet.IN_USE`, and nothing in the game chooses a plot.
- In a window much wider than 16:9 (2.39:1), zoomed all the way out at a corner, a sliver of sky shows past the forest. It does
  on TestMap too.
- The computer's units have a long walk: with the fog on, a battle may go some turns before anybody is seen.

## Decided by the user (2027-01-01)

Two plots of 44 by 60 with the ring of trees TestMap has, eight slots of 13 by 10, and the spacing between them; three parcels,
which may repeat, turn and flip; six starts next to each other at either end, on the plots alone; at most six characters a
side; one plot clean, with lamps along its corridors, and one abandoned, with crates, blocks and trees in them, every corridor open.

## Decided without asking

- How many units the computer brings, and that they start together at the far end. On TestMap they stood about the map.
- Keys `1` to `6` for reactions, and `7`, `8`, `9`, `-`, `=` and Backspace for the second of two (`Docs/HUD.md`): `5` and `6`
  were the second keys of the first two squad members.
- TestMap kept, for tests only.
- What exactly stands on each plot and parcel, and that the two share one forest.
- That a flipped piece is turned rather than mirrored, so that no piece needs a mirrored model.
