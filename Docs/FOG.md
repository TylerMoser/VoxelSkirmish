# Fog of war

What a side sees and what it does not, in full: who is revealed to whom, what that lets anyone do, how the map
shows it, how attacks and walks come out of the fog and go back into it, and turning it off. It is XCOM 2's,
wherever the two games are alike enough for it to be. `CLAUDE.md` keeps a summary and the rules a change must
keep; how a shot is lined up and seen is `Docs/SHOOTING.md`'s, and how a battle is told to a player
`Docs/MULTIPLAYER.md`'s. A section named here that is not in this file (Gotchas, Verification) is
`CLAUDE.md`'s.

## The two halves

| Half | Where | What it does |
|---|---|---|
| **The rule** | `LineOfSight`, asked by the battle and the map alike | Says who is revealed to a side, and so who can be shot, struck, reacted to and walked round |
| **The look** | `FogOfWar`, `FogCells` and the shaders, on the map | Hides whoever the rule says is not seen, and dims the ground nobody sees |

**One question, asked in one place.** `LineOfSight.is_revealed(target, side)` is the whole of the fog to the
rules, and with `Board.fog` false it is always true. That is what lets a battle be fought either way by the
same code: there is no other `if fog` in an action, a reaction or the AI, and there must not be one. What a
player is *shown* asks the same question (`FogOfWar`), so nobody is ever seen who cannot be shot at for want
of being seen, nor the other way about.

**Nothing is kept from anyone's game** (the user's: cheating is for dedicated servers, later). The battle
tells every player everything, seen or not, and each player's own game hides what their squad does not see. An
enemy in the fog is on the map all the while, moved and changed as the battle says, and only not drawn. So
what is seen can be worked out at once, with nothing to wait for from the server, and a unit coming into view
is already as it now is.

## The rule

**A unit sees** (`LineOfSight.sees()`) whoever is within its `sight_range`, 20 tiles across the ground from
the tile it stands on, and has nothing solid in the way: a clear line from any tile it could shoot from (its
own, or one it leans out to round its cover) to the tile they stand on, or to one *they* could lean out to.
Those are the lines a shot needs (`Docs/SHOOTING.md`), so sight and shots cannot disagree. With the same sight
range it runs both ways: whoever you see sees you.

**A tile a step away is always seen** (`_is_a_step_away()`), whatever is between, so nobody walks into someone
they could not have seen from the tile before.

**A side shares what it sees.** Whoever one of them sees is revealed to all of them, there and then, and is
lost again the moment none of them does. There is no memory of where an enemy was.

**Everyone has Squadsight** (the user's). A shot needs its target revealed and a clear line of the shooter's
own, and nothing else: how far off it is only costs aim, 5% for every 4 tiles (`HitChance`). So `sight_range`
limits who a unit finds and never who it shoots, and with no fog it counts for nothing. Reaction fire is the
same, which XCOM 2's is not (the user's), and `watched_tiles()`, the ground overwatch marks, is what the whole
side sees that the unit has a clear line to.

**What it changes, by what a unit does:**

- **Shoot, Overwatch.** Only at the revealed (`find_shot()`). The battle checks it again.
- **Strike.** Only at the revealed. Next to a unit that is nearly everyone, but not someone on the other side
  of a wall. An axe cleaves only through the revealed too. A hammer's push is stopped by whoever stands in its way, seen
  or not, so the preview, which goes by those seen, can be wrong.
- **Throw.** At any tile in reach, seen or not, as in XCOM 2. The preview marks nobody it catches who is not
  seen.
- **Move.** Round everyone the side sees (`known_obstacles()`), and straight through anyone else: a path that
  bent round them would give them away. The battle stops the walk on the tile before them, a step away and so
  seen, and charges it as a walk of that length: whole actions, at least one, as `Combatant.moves_for()` has it
  (`Battle._order_move()`, `_move()`). Nothing is refunded, and no action is ever part spent.
- **The computer's side** knows only whom its units see and where the others were last seen, and goes looking for them from there
  (the user's, 2027-01-01: `Intel`, `Docs/ENEMY_AI.md`). What it shoots at is held to the same rule as anyone's.

## The look

**`FogOfWar`**, a node in the map after `Lamps`, is the only thing that says who is shown: `shows(unit)`,
which everything else asks through `CombatGrid.shows(unit)` (true with no fog). `PlayerSquad` tells it whose
eyes to look through (`begin()`) before it is ready.

**Units** it hides with `Unit.set_fogged()`: figure, gear, the words over it, shadow and the body clicks land on.
`Cutaway` hides units too, so the unit keeps the two reasons apart and is seen once it has neither. It looks
for enemies on the frame anyone goes from one tile to another, goes down, gets up, dies or loses something solid in front of them,
so an enemy is there from the first frame a shot at them could be. They appear and vanish at once.

**Coins** on ground nobody sees are hidden: whether one is still there only looking tells. **Everything else
stays**: broken walls, craters, debris, blood and glass are where they are, only dimmed, so a hole shot in a
wall on the far side of the map shows. It has to: the odds and paths a player is shown are worked out on it.

**The ground has three looks** (`FogOfWar.gdshaderinc`, whose constants are the only place they are set):

| | |
|---|---|
| Seen now | as it always was |
| Seen before, not now | under a third of its light, bluer, and under half its colour (`FOG_REMEMBERED`, `FOG_REMEMBERED_COLOR`) |
| Never seen | nearly dark, grey, its shape only just there (`FOG_UNKNOWN`) |

What each squad member sees of the ground is a question asked of 1,270 tiles, 15 ms for one of them. It is
worked out over a few frames (`FogOfWar.Look`, at most `LOOK_SHARE`, a fifth, of each) and kept for whoever
stands there next, until something solid goes. So the ground lights a step behind their feet, but an enemy is
never shown on dark ground: the tile under every one shown is lit at once. A look its unit has walked on from
before it was done is finished after the rest (`_late`) and only remembered, so a slow computer forgets nothing
the squad ran past.

**`FogCells`** turns the tiles seen into light: a 3D texture with a texel for every cell of the battlefield,
red for how far it is seen now and green for how far it ever was, each fading over `FADE_SECONDS` (0.3). A
tile seen lights the air over it up to whatever is overhead, the ground under it, and the walls, trunks and
crates beside it to their tops: the camera looks down on them, and a dark top over bright ground reads as a
hole. Only tops nobody could walk to as the battle began are lit so (`_perches`). A roof or a crate a unit can
stand on has to be seen for itself.

**The shaders** dim a surface by the cell of air in front of it, half a cell out along the way it faces, so
the two sides of a wall are each lit by their own. What is one thing of its own, a figure, a prop or a loose
board (`fog_whole`), and a lump of debris or a shard of glass, is lit all alike by where it is. The edge
between seen and not is sharpened to fall where the wall stands (`FOG_EDGE_FROM`, `FOG_EDGE_TO`). The scenery
round the battlefield is never seen, and what is seen at its edge fades out over `FOG_SPILL` (7 m) of it.

**Drawn as bright as ever, in the fog or not:** tile highlights, the tile cursor, the sight line and panel, a
round, its flash, a grenade in flight and going off, and drops of blood in the air. They are there to be read.
A lamp's light falls in the fog as anywhere and is dimmed with what it falls on.

**Down among the units** (`Docs/ACTION_CAMERA.md`) the ground is dimmed just the same, but there is a horizon, and
past the few lit streets it would be a wall of dark: so there it ends in **haze** (the user's, 2026-12-28), which is
only a look, hides nobody the rule does not, and is there in the fog of war alone (the user's too). The camera is placed as if
whoever is hidden were not there at all: never turned to them, never keeping off them, never fading one who stands
in its way. A shot is seen from beside whoever fires it from the fog only once they have been brought out.

**A camera that is not looking at the map sees no fog.** A figure in a menu or having its portrait taken stands in a world of its own, but is
drawn by the same shaders, which would dim it by whatever stands at the same place on the map. So a camera with `FogOfWar.FREE_LAYER` in its
`cull_mask`, a layer beyond the twenty there are and that nothing is on, has them leave the fog out (`CAN_BE_IN_FOG`). `FigurePreview.make_camera()` makes one.

**The whole of it is off** while the global `fog_of_war` is 0, as it is in the menus, the editor and any
battle without fog: every shader skips it.

## Coming out of the fog

**Whoever has a part in an attack is shown while it plays out**, wherever they are, with the ground 2.5 tiles
round them (`LIT_ROUND`) lit: XCOM 2's rule, and the user's. `Playback.bring_out()` shows them before the
camera goes, so it goes to someone, and `let_back()` ends it once the shot has been looked at. They are the
shooter and the target of a shot, whoever strikes and is struck, cleaved through as well, and whoever throws; those a grenade catches
are shown as it goes off and no sooner (the user's), with the damage called over them. A reaction from the fog
is shown the same way, and the camera frames it if it is out of view. Then they are hidden again, unless
somebody sees them. **Nobody stays revealed for having fired** (the user's).

**Somebody down sees nothing, and is seen as anybody is** (`Docs/DYING.md`): an enemy lying in the fog is hidden, and dying there makes no sound and takes no time.

**An enemy's walk is watched where the squad sees it** (`Reactions.part_seen()`). Up to where it first comes
into view it is walked at once (`skip()`), after the last tile it is seen on it goes the rest of the way at
once, and a stretch out of sight between is walked at its own pace, unseen, the camera going on with it to
where it comes out. The camera follows it no further than the last tile it is seen on. A walk nobody sees
takes no time at all.

**Everything else an enemy does in the fog takes no time and is not shown**: reloading, hunkering, going on
overwatch, a medkit. A medkit used on someone who is seen is shown on them.

**The camera never sets off for someone the player is not shown**, or it would tell them someone is there
(`TurnManager._play_deed()`). For the same reason the floor is not changed for anyone unseen, `Additional
Info` closes over an enemy who is lost from sight, and a figure turns only to foes its side sees (`Postures`).

**When the battle is over the fog clears** (`lift()`, over 1.5 s): everyone left, and all the map. One given up
too, behind its report, which pauses the game: the node goes on through that.

**Walks and the rules.** Everything on the map has to take a walker to stand where the battle does, or it
would be shown, or a window opened, a frame too soon: on the tile of its walk it is nearest
(`Reactions._take_to_stand()`, `Combatant.pinned`), never the cell its feet are passing through halfway up a
step. A shooter stepping out stays on its own tile the same way. And the glass a walk passes is broken by its
tiles (`_pass_glass()`), not by watching the figure cross it, since the skipped part of a walk crosses
nothing.

## Turning it off

Fog is on unless whoever sets the battle up turns it off, with **Fog of War** on the host's page, over both of
its Start buttons (`FogSwitch`). Whoever joins is told which it is, and told again if it changes. On a server
nobody plays on, whoever leads the match has the switch. It goes back to on for every new match, and if
whoever leads leaves.

- **A match:** `MatchClient.set_fog()` -> `MatchServer.fog`, which only the leader changes and only in the
  lobby, told in `lobby`; then `Board.fog` as the battle is made.
- **Against the computer:** `Campaign.start_battle(map, chosen, fog)`, then `Campaign.battle_on()`.
- **Either way** the battle tells it as it starts (`start.fog`), and `PlayerSquad` gives it to the map's
  `Board` and its `FogOfWar`.

A map with no `FogOfWar` node, such as `LineOfSightTest`, has nothing to show it by, so a battle against the
computer there is always fought without.

## Coming back to a battle

**Whoever comes back to a match has all the ground their squad had seen** (the user's), whether only the line
had gone or their whole game had (`Docs/MULTIPLAYER.md`, "A line that drops"). What is lit is worked out anew
from where everyone stands. What was seen before is not the battle's to know, each player's own game having
worked it out, so it comes from two places:

- **The server keeps what they had seen.** Whenever any ground is seen for the first time, `FogOfWar` says so
  (`seen_more`), with every cell ever seen packed into some 600 bytes (`FogCells.memory()`), and
  `MatchClient.remember()` sends it on. The server keeps the last it was sent for each seat
  (`MatchServer.Seat.remembered`), never looking inside, and hands it to whoever comes back ahead of the battle
  itself. A game that only lost its line has its own still, which is no older, and goes by that.
- **The battle tells what they had yet to be shown.** It settles a walk as it is ordered, so a game that goes
  in the middle of one comes back to a soldier already at the end of it. `Battle.Team.looked` is what the
  side's units have looked with (`LineOfSight.Eyes.facts()`) from every tile walked to since its game last had
  nothing left to play. `start` carries it, and the new map works out what was seen from each.

A battle against the computer cannot be gone back to, and one without fog has nothing to keep.

## Its scripts

```
  Combat/
    LineOfSight.gd       the rule: sees(), sees_tile() (with one unit's Eyes), is_revealed(), known_obstacles(),
                         watched_tiles(), and find_shot(), which asks is_revealed()
    FogOfWar.gd          map node: who is shown, shows(), would_show(tile); what is lit; bring_out() / let_back();
                         lift(); seen_more, for whoever keeps what was seen
    FogCells.gd          the texture the fog is drawn from: light(tiles), fade(), open_up(cell); and what was ever
                         seen: recall(tiles), has_grown(), memory() / remember()
  Terrain/
    FogOfWar.gdshaderinc the three looks: fog_at(point), under_fog(color, fog), shine_under_fog(fog)
    PlainColor.gdshader  anything in plain colours of its own that is under the fog: VoxelModel.plain_material()
  UI/MainMenu/
    FogSwitch.gd         the button turning it on and off, on the host's page and the join page
  Battle/Board.gd        fog; is_line_clear(), traced through a flat box of cells: index_of(), sight_size()
  Reactions.gd           part_seen(), skip(); Combat/Playback.gd  bring_out(), let_back(linger)
```

## Recipes

- **Something new a unit can do** is hidden in the fog without being told to: `TurnManager` plays only what is
  seen. If it is an attack, add its `kind` to `Playback.bring_out()`, with everyone who has a part in it.
  Whatever it calls over someone's head needs `CombatGrid.shows(unit)` first.
- **Anything that picks units out for the player**, a target, a prompt, a marker: ask `LineOfSight` for what
  they can do and `CombatGrid.shows()` for what they can see, and never go through the `enemies` group without
  one.
- **Something new drawn on the map** needs the fog in its shader: include `FogOfWar.gdshaderinc` and pass its
  colour through `under_fog()`, or use `VoxelModel.plain_material()`. Godot's own materials know nothing of
  it, and shine out of the dark. An effect that is there to be read is left bright.
- **Something drawn apart from the map**, in a viewport of its own, needs a camera from `FigurePreview.make_camera()`, or it is all but black in a battle.
- **A unit that sees further, or a skill that does it:** `Combatant.sight_range`, each unit's own already, and
  not yet one of a character's stats. Sight then stops running both ways: whoever sees further finds someone
  who does not find them.
- **Someone harder to see:** in `LineOfSight._see()`, which everything above goes through.
- **Another map:** a `FogOfWar` node after its `CombatGrid`, `PlayerSquad` and `Coins`.

## What it costs

Measured in a window at 1280 x 720 while the squad ran across TestMap: 0.6 ms a frame on average and 3.7 ms at
most, of which finding the enemies seen is 0.8 ms, lighting the ground 0.4 and the texture 0.9, on the frames
that need them. A whole frame's median is the same with the fog as without (6.1 ms), and its 95th percentile
7.4 ms against 6.8. Something solid breaking costs 1.7 ms: only the tiles round it are worked out again
(`FogCells.open_up()`), as doing them all held the frame up by 16. Packing what has been seen takes a tenth of a
millisecond at most, on frames with new ground in them.

It rests on `Board.is_line_clear()` being quick. It is whole numbers through a flat byte a cell, checked
against the way it was before, whole and broken, on both maps, with not a line differing.

## Probing it

- **The rule** needs no map: `Board.of_level(level, library)`, `board.combatants`, `board.fog = true`, and
  `LineOfSight.new(board)`. Worth checking over thousands of random pairs after any change to sight:
  `find_shot()` is something exactly when it is without the fog *and* `is_revealed()`; `sees()` runs both
  ways; and `watched_tiles()` is every tile `find_shot(..., false)` finds a target on.
- **With or without it:** `Campaign.start_battle(map, chosen, false)`, or `Campaign._fog = false` before a map
  is opened on its own.
- **Who is shown:** `grid.fog.shows(unit)`, `unit.is_fogged()`. On any frame an enemy is shown exactly when
  `is_revealed()` of it or it is in `fog._brought_out`. That is the check worth making on every frame of a
  whole battle: it finds a unit moved by something the fog did not hear of.
- **What is lit:** `fog._cells.is_lit(board.index_of(tile))`. The headless renderer keeps no texture, so what
  it looks like has to be seen in a window, with `TimeOfDay.forced` set.
- **What is remembered:** `fog._cells._ever`, a byte a cell. Have a game in a match write it down and then kill
  itself (`OS.kill(OS.get_process_id())`), in the middle of a walk too, start another with the same `user://`
  and have it call `Campaign.rejoin_match()`: not a cell may be missing. Nor may any its squad could see from
  any tile it ever walked to, which the host's `Campaign._server.battle` can be asked for as it is told of each
  walk.
- **Setting something up:** move a unit in the battle and on the map alike (`Campaign._server.battle.board`
  and `grid.board`, by the same `id`), and give it a frame.
- **Both games agreeing:** as `Docs/MULTIPLAYER.md` has it, and fog changes nothing in it: every unit is told
  whole, so whole units can be compared, seen or not.

## Known gaps

- **The design of fog between two people is not begun** (put off by the user): first contact can be an ambush,
  a unit can fire out of the fog and be gone, and nothing makes two squads meet.
- **A player's own walk slows for someone on overwatch they cannot see.** The window tells them that somebody
  has a shot, though not who or where. It has to: the walk waits for them.
- If the line goes while an enemy is shown firing from the fog, and then the game goes as well before it is
  back, the few tiles lit round that enemy are forgotten. All the squad saw for itself is not.
- An enemy throwing from the fog has the camera on the thrower, not on where the grenade is going, as any
  enemy's throw does.
- A coin another player's unit takes on the unseen part of its walk stays on the map until the turn ends, so
  one that is gone could be glimpsed if that ground came into sight before then.
- A shot of over 45 tiles from the fog may have one end just off the screen, seen from some headings
  (`Docs/CAMERA.md` has how a long shot is framed).
- Nothing calls out an enemy coming into view off the screen, but a head more in the row of those the squad member
  selected can shoot (`TargetRow`, `Docs/HUD.md`), and only if they can.
- A reaction window opens for a shot with no chance of landing, as one from far enough off has none. Its prompt
  says 0%.
- The fog is drawn cell by cell, so its edge is as coarse as the tiles, softened over about half of one.

## Decided with the user (2026-12-28)

As XCOM 2 has it, its odd cases put right where that is simple; on by default, and turned off by the host,
against the computer too; Squadsight for everyone, overwatch included, with no limit on range; a sight range
of 20 tiles, which it was before (XCOM 2's is 18); whoever attacks shown while they do and then hidden again;
enemies caught by a grenade thrown blind shown as it hits them; the computer knowing where everyone is, until 2027-01-01;
nothing kept from the network or the host; and whoever comes back to a match, after a crash too, having all
the ground they had seen.

## Decided without asking

Someone a step away always seen; a walk into someone unseen stopping short, charged as a walk that long; an
enemy appearing at once and the ground fading; the three looks; coins hidden; everything broken staying in
view; what an enemy does unseen taking no time; an enemy's reaction shot framed by the camera, fog or not, and
a long shot from further back; a reaction's prompt kept on the screen; the fog clearing at the end; the camera
going to a target lined up from above out of view with the mouse, as it did with the gamepad (they can be a long
way off now), and back to the shooter after; the computer passing up a shot with no chance of landing, which having no
limit on range made possible; the joining player told whether the fog is on; the switch going back to on for
each match; the server keeping the ground a player had seen, not a file on their own computer, which could be
out of date or cut short; and ground passed on a walk that broke off remembered, though it was never shown.
