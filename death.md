# Going down and dying: the plan

Today a character at 0 HP breaks apart and is gone for good. After this change they go **down** instead: they
collapse on their tile, a few chunks knocked off them, and an ally can bring them back up. They only shatter, and
are only lost, once their **dying value** passes 5.

**Built on 2026-12-31.** This is the plan it was built from, kept for its reasons. `Docs/DYING.md` says how the game works now, and is the one
to go by where the two differ: 16 clips were made in place of about 13, one set for all three figures, and on the Details page what a dying value means is beside the list, not in it.

**Contents:** [1. The rules](#1-the-rules) · [2. Please check](#2-please-check) ·
[3. The three states](#3-the-three-states) · [4. The battle](#4-the-battle) ·
[5. Between battles](#5-between-battles) · [6. What it looks like](#6-what-it-looks-like) ·
[7. The map and its code](#7-the-map-and-its-code) · [8. HUD, menus and controls](#8-hud-menus-and-controls) ·
[9. Every text that changes](#9-every-text-that-changes) · [10. Computer players](#10-computer-players) ·
[11. Documentation](#11-documentation) · [12. Build order](#12-build-order) · [13. Testing](#13-testing) ·
[14. Risks](#14-risks)

---

## 1. The rules

These are your 15 points with everything agreed since. They are the same for every side, computer or human.

**Going down**
1. Every character has a dying value. It starts at 0.
2. At 0 HP a character goes down, and their dying value goes up by 1.
3. At the start of their own player's turn, each downed character's dying value goes up by 1.
4. A character whose dying value is ever above **5** is dead and gone for good. So someone already at 5 who goes
   down dies at once, with no special rule for it.
5. There is no overkill, and a downed character cannot be attacked, hurt or targeted.

**Getting up**

6. Every character has a **Stabilize** action: 1 action, on a downed ally next to them, who gets up with 1 HP. It is
   on the action bar only while it can be used.
7. A medkit also brings a downed ally up, with the HP it heals. Those next to a downed character can use the medkits
   that character carries, on them or on anyone else in reach.
8. Whoever is brought up has 1 action that turn, and no reactions until their next turn starts.
9. The dying value goes back to 0 only when the character is at full HP, in a battle or between battles.

**While down**

10. Others can walk over a downed character but not stop on their tile.
11. They see nothing for their side and have no auras, overwatch or reactions. They fall if the ground under them
    breaks.

**Rewards**

12. Downing an enemy counts as a kill for every rule in the game.
13. The 10 experience and any gold for it are paid **once per character per battle**. Downing the same one again
    earns the ordinary 1 for a hit.
14. Clean Kill and Hit and Run work on **every** down.
15. The 50 experience for surviving, and the gold survivors' skills find, go only to those standing at the end.

**The end of a battle**

16. A battle ends when everyone on one side is down or dead. Those down keep their dying value.
17. Everyone on the roster then heals **half their maximum HP, rounded up**, whether or not they fought.
18. Forfeiting loses the battle and keeps the current dying values. Everyone heals after it as after any other battle.
19. Wounds carry over: a character starts a battle with the HP they have on the roster.
20. A character who **starts** a battle with a dying value above 0 has -15 Aim, Melee Accuracy and Evasion, none going
    below 0. It lasts that whole battle, even if they are healed to full during it.

**What it looks like**

21. Going down is a dramatic collapse with chunks knocked off and a lot of blood. The body stays mostly whole, on its
    own tile.
22. Getting up, the chunks fly back and the figure is whole again. Nobody who is up ever has a hole in them,
    including those who start a battle dying.
23. Dying shatters the figure as today, a little more dramatically, wherever they are lying.

### The numbers

Each is one constant, so each can be tuned in one place.

| Constant | Value | Where |
|---|---|---|
| `DYING_LIMIT` | 5 | `Character` |
| `WEAKENED` (the penalty) | 15 | `Combatant` |
| `STABILIZE_COST` | 1 action | `Battle` |
| `STABILIZED_HEALTH` | 1 HP | `Combatant` |
| `ACTIONS_ON_RISING` | 1 | `Combatant` |
| `HEALED_AFTER_BATTLE` | half | `Character` |

### How long you have to save someone

| Dying value before the fall | After it | Your turns to reach them, if they fall on the enemy's turn |
|---|---|---|
| 0 | 1 | 4 |
| 1 | 2 | 3 |
| 2 | 3 | 2 |
| 3 | 4 | 1 |
| 4 | 5 | 0: they die as your next turn starts |
| 5 | 6 | Dead at once |

Someone who falls on your own turn, to overwatch for example, can also be saved in what is left of that turn.

---

## 2. Please check

**A correction.** I told you a fresh character "has five turns". You get **four** turns to act: they die as the fifth
one starts. If you want five full turns, set `DYING_LIMIT` to 6.

**Your four answers, as I have used them**

| Question | Your answer | In the plan |
|---|---|---|
| Do computer units rescue each other? | Never, for now | [Section 10](#10-computer-players) |
| When does the -15 end? | It lasts the whole battle | Rule 20 |
| Do Clean Kill and Hit and Run work on a second down? | Yes, on every down | Rule 14 |
| Rename Clean Kill and Refuse to Die? | Keep both names | [Section 9](#9-every-text-that-changes) |

**What I decided without asking.** Each is small and easy to change, so tell me if any is wrong.

| | Decision |
|---|---|
| Stabilize | It earns no experience. Using a medkit still earns 1. |
| Stabilize | An enemy whose Hair Trigger lets them fire before a heal can fire before a Stabilize too. |
| Stabilize | Its button comes last on the bar, so no other action's number changes as it appears and goes. |
| Marks and stances | Going down ends marks, stuns, aiming, hunkering, overwatch, inspiration and a raised shield. |
| Kept while down | Grudge Marks, a Devotion taken up, shredded armor, rounds left, and grenades and medkits used. |
| Closing the game | Mid-battle, it counts as forfeiting, as now. |
| The penalty's name | The game calls it **Weakened**, so it does not read as "dying" on someone healed to full. |
| Blood | Someone brought back up is whole, but keeps the blood on them, as anyone wounded does now. |

**One effect to expect.** Shattering will be much rarer than it is now. Most battles will end before anyone's dying
value passes 5, so the fall itself has to carry the drama. That is why the look comes first in the
[build order](#12-build-order).

---

## 3. The three states

The code asks one question today, `Combatant.is_alive()`, meaning "health above 0". It will ask one of three:

| State | Test | Meaning |
|---|---|---|
| Up | `is_up()`: `health > 0` | Can act, see, be attacked |
| Down | `is_down()`: `health == 0` and `dying <= DYING_LIMIT` | On their tile, out of the fight, can be saved |
| Dead | `is_dead()`: `dying > DYING_LIMIT` | Gone |

"Dead" is worked out from the dying value and never stored apart, so the two cannot disagree.

**New on `Combatant`:** `dying`, and `weakened` (set once, as the battle begins). Both go in `facts()` and
`take_facts()`; `dying` goes in `Battle._standing_of()` as well, since it changes. `Battle` keeps the list of who has
already been paid for.

**`is_alive()` is removed, not redefined.** It and its written-out forms (`health <= 0`, `health > 0`) are in 28
scripts, and nearly every one means "up". With the old name gone, a call nobody looked at is an error rather than a
quiet bug. These are the ones that must **not** simply become `is_up()`:

| Where | Becomes | Why |
|---|---|---|
| `Battle._drop_stranded()` | not dead | Bodies fall when the ground goes |
| `Battle._tell_state()` | not dead | Someone rejoining must be told of the downed |
| `Battle._can_still_do()` | target not dead, for a heal or Stabilize | **As written, it would cancel every rescue** |
| `Battle._why_no_medkit()`, `Combatant.is_wounded()` | patient: wounded or down; carrier: not dead | Medkits revive, a downed carrier's too |
| `Battle._hit()`, `BattleReport.Fighter.killed` | down and dead told apart | |
| `Board.occupied_tiles()` | not dead | Nobody stops on a body |
| `FogOfWar._has_anyone_moved()`, `_look_for_enemies()` | enemies not dead; those who look, up | A body is shown when it is seen, but sees nothing |
| `TerrainDestruction._drop_if_stranded()` | not dead | The figure falls too |
| `TileCursor`, `ActionController`, `UnitInfoPrompt` | not dead | You can point at a body |
| `UseMedkitAction._allies()`, `_sources()` | not dead, as patients and as lenders | The downed can be healed, and their medkits used by whoever is next to them |
| `HealthBars` | both, drawn differently | |
| `MatchClient._on_start()` | those not told of are marked dead, not only 0 HP | Or the dead would come back as downed |

---

## 4. The battle

All in `Scripts/Battle/`, where every rule is. `MatchServer.VERSION` goes from 23 to 24, so a player with an older
copy is turned away.

### Falling and dying

- `Battle._hit()` is the one place anyone reaches 0 HP. It calls a new `Combatant.go_down()`, which adds 1 to `dying`
  and clears what a fall ends (section 2). If that takes them past the limit, they are dead there and then.
- **The rewards** split there. Experience, gold and the report's count go through a "first time this battle" check.
  `_reward_kill()`, for Clean Kill and Hit and Run, runs every time.
- **Refuse to Die** works as now: once a battle, whatever would take them to 0 HP leaves them on 1. It also saves
  someone at dying 5.
- **The rest of an attack:** later rounds of a burst, or shots of an Unleash, fly on past the body as they do past a
  dead target today. Nothing more hits it. A strike does not stun, push or shred someone it has just downed.
- `keeps_shield_up()` must ask `is_up()`, or a Guardian with Never Lowered would raise their shield while down.

### The start of a turn

`_begin_turn(side)` adds 1 to the dying value of each of that side's downed. Whoever passes the limit dies. The `turn`
message gains the list of who died, so the map can show it before the turn's banner. Downed units skip
`start_turn()`, and a side whose actions are spent still ends its turn by itself.

Bleeding out can never decide a battle: the downed already count as not standing. If both sides fall at the same moment,
that is settled as now: you win against the computer, and two players draw.

### Stabilize

- A new order, `"stabilize"`: the unit is up with 1 action, and the target is a downed ally next to it, by the same
  `Tactics.is_next_to()` that strikes and medkits use.
- It goes through `_about_to()`, as a heal does, so Hair Trigger can answer it. It counts as `"heal"` in `TRIGGERS`,
  so no skill's levels shift.
- If the rescuer is downed first, or the downed ally falls out of reach, it is called off and costs nothing.
- `Combatant.get_up(health)` is the one way up, for Stabilize and medkits alike. A computer unit brought up on its own
  turn is put back into `_waiting`, so it gets to use its action.

### Medkits

`_order_medkit()` and `_treat()` take a downed ally as a patient. Every medkit skill keeps working: Field Medic heals
more, Well Stocked gives more uses, and Long Toss revives from a distance. Healing anyone to full resets `dying`, in
`Combatant.heal()`.

**A downed character's medkits can be used by any ally next to them**, as those of one who is up can today. That
includes using a character's own medkit to bring them back up. Whose is used first stays as now: the user's own, then
those of allies beside them. It spends the carrier's use, and the carrier's medkit skills count while they are down.

### Moving over bodies

Today "in the way" is one thing. It becomes two: tiles you cannot enter, and tiles you cannot **stop** on.

- `Board.find_reachable()` takes a second set, for bodies. `Reach` can then say whether a tile may be stopped on, and
  `MoveAction`, `StrikeAction` (Charge) and `Tactics` all ask it.
- `LineOfSight.known_obstacles()` holds only those who are up.
- `Battle._find_way()` allows a path over a body and refuses one that ends on one. An unseen body at the end of a path
  is treated as an unseen unit is now: the walk stops a tile short.
- `LineOfSight.lean_tiles()` ignores bodies. Otherwise a body beside your cover would change whom you can shoot.
- Pushing someone on to a body's tile is not possible, so a hammer does its +2 damage instead, as against a wall.

**Edge cases, each needing a test**

| Case | What happens |
|---|---|
| A walker is downed while passing over a body | They fall on the last free tile they walked through |
| A walk is cut short on a body's tile | They stop on the last free tile before it |
| The floor breaks and someone lands where another unit is | They land on the nearest free tile |

The third can already happen today between two standing units, since `_drop_stranded()` does not check who is below.
One helper, `Board.nearest_free()`, fixes all three.

### The penalty

`HitChance.accuracy_parts()` and `evasion_parts()` each gain a named part, **Weakened**. That puts it in the odds, the
attack panel, reaction prompts and Additional Info at once. For Evasion it takes away at most the character's own, so
one with 0 loses nothing and a skill's bonus still counts in full.

### Skills and actions that look at other units

All of these ignore the downed, which follows from `is_up()`: auras, Elusive, Pincer, Shoulder to Shoulder, Spotter,
Assist, Lend a Hand, Inspire, Mark, Name the Debt, Bladestorm, Parry, Second Barrel, Cleave, and grenades through
`Throwing.caught()`. `Battle._give_grudges()` stays as it is: those just downed still hold their grudge.

---

## 5. Between battles

### Healing and dying values

- `Character` gains `dying` beside `wounds`, and `heal_after_battle()`: half the maximum rounded up, then `dying` back
  to 0 if they are whole.
- `Campaign.settle_battle()` calls it for the whole roster in place of today's full heal, however the battle ended: won,
  lost, forfeited, or left with no result because the window was closed, which counts as a forfeit.
- `Combatant.take_character()` takes the roster's HP, and sets `weakened` if `dying` is above 0.

| Max HP | Downed, after that battle | After one more |
|---|---|---|
| 6 (Cultist) | 3 | 6, dying reset |
| 15 (Raider) | 8 | 15, dying reset |
| 25 (Lord) | 13 | 25, dying reset |

So a character who went down and then sits out one battle is always back to full.

### Saving

`RosterStore` never writes wounds today, because everyone is mended before a save. It now writes `wounds` and `dying`.
Its `VERSION` stays at 1, since raising it would make the game ignore every roster you already have. An old roster
simply reads as unhurt.

### Online

- **`Campaign._record()`** puts `dying` on the roster as each message arrives, and calls `lose()` only for the dead. A
  fall now counts as something lasting, so it is saved at once and closing the game undoes nothing.
- **`SquadWire`** sends wounds and dying values with a squad, and the server checks them: HP from 1 to the maximum,
  dying from 0 to the limit, and nobody dying at full HP.
- **Rejoining** shows the downed lying where they are.
- **A match never finished.** A crash can leave a roster saved with someone at 0 HP, and the player has 15 minutes to
  rejoin. When that runs out, or they start another match instead, it is settled as a forfeit, so everyone heals half.
  The same is done for any roster found with someone at 0 HP and no match to rejoin.
- **`claim_battle()`**, the win you get when the host vanishes, tells the downed from the dead.

### Choosing who fights

**The menu skips the choosing page when a roster has four characters or fewer**
(`MainMenu._show_pick()`). That was harmless when everyone was healed. Now it would send a dying character into battle
with no way to leave them behind. The page will also show whenever anyone on the roster is hurt or dying.

---

## 6. What it looks like

### Going down

In order, as the blow lands:

1. The hit is seen as now, with a much heavier spray of blood.
2. Up to six clumps of voxels, about a tenth of the body, are knocked off, the biggest at the wound, and thrown out of
   it and on the way the blow went. They are ordinary debris. An eighth was tried first, and the
   Guardian looked shattered already.
3. The figure is left with real holes there, red inside.
4. It collapses, in about a second, into its down pose. Someone hit between two tiles slides to the middle of the one
   the battle says they are on.
5. Blood pools under them.

The action camera and slow motion treat a down as they treat a kill today.

**The pose has to fit the tile.** A figure is 1.75 m tall and a tile is 1 m, so a body lying flat would stick out into
the next tile or through a wall. It has to be crumpled. There are four to choose from, made as a prototype outside the
game in `characters/Down/`: `Down.png` (side by side), `DownMoving.png` (step by step), `DownClose.mp4` and
`DownGame.mp4` (in motion, from close to and from the game's camera). **Option 1, slumped on the knees, was chosen.**

| | Pose | Reads as downed | Fits its tile |
|---|---|---|---|
| 1 | Slumped on the knees, head down | Standard figure: yes. The Guardian is hidden under his shield | Nearly |
| 2 | Sitting collapsed, legs out in front | Least: it is tall, and from above looks like kneeling in cover | Best |
| 3 | Curled on one side | Yes, for both figures | Yes, once turned |
| 4 | On the back, arms flung out | Yes: the wound shows best | Least, even turned |

Every pose reaches past its tile somewhere, so **the body turns as it falls to lie clear of whatever stands next to
it**: the least turn that puts the least of it into a solid tile (`clear_turn()` in the prototype). Beside a crate,
options 2 and 3 cleared it completely on both figures, 2 without turning; 1 and 4 left about 1% of the Guardian's voxels in it. The prototype was
tried against one crate at a time, not yet in a corner, between two walls or against a fence on a tile's edge.

The weapon stays in the figure's hand, flat on the ground, and a shield goes on its back.

### Holes in the body

This was the uncertain part, so I tested it without changing the project. The figures' own mesh builder can make a body
with voxels missing, still attached to its skeleton:

| Figure | Voxels | Knocked out | Time to rebuild |
|---|---|---|---|
| Standard figure | 944 | 127 | 12.5 ms |
| Dwarven Guardian | 2,494 | 291 | 38.1 ms |

38 ms is more than two frames, so it is spread over the frames while the attack plays. The battle has already said
who goes down by then. The prototype shows them on screen, on both figures, and they look right, so the fallback of
throwing chunks without holes is not needed.

- The mesh builder moves out of `VoxelRig.make_mesh()` so the game can use it, not only the baking tool.
- `FigureVoxels` picks the clumps: nearest the wound, never cutting a limb through, and leaving no loose bits.
- `TerrainDestruction.knock_off()` throws them, by the numbers `break_figure()` already uses.

### Getting up

1. The rescuer kneels and reaches down (Stabilize), or uses the medkit as they do now.
2. The chunks lift, fly back and slot into place, over about 0.7 seconds.
3. The figure stands up, over about 0.8 seconds.

`VoxelDebris` gains a way to hand lumps back. Any that have gone missing are made up from the body's own voxels. At the
end the figure goes back to its original mesh, so nobody who is up can have a hole. Blood on them stays, as it does on
anyone wounded now.

### Dying

- **From a hit at dying 5:** the figure shatters as now, with a harder knock, more blood and more spread. These are
  constants to tune with you.
- **From bleeding out:** the body shatters where it lies, at the start of its player's turn, the camera going to it
  first. If several die together they go together, so a turn never waits long.
- The break starts from the body as it is, in its pose and without the pieces already gone. Gear drops then, not when
  the character goes down.
- **In the fog of war**, a death you cannot see is silent and the camera stays put. The remains lie there, dimmed like
  all debris.

### Animations

About 13 new clips a figure: a down pose for each of the 9 ways of holding a weapon, falling forward, falling back,
getting up, and Stabilize. They have to be baked for all three figures: the standard one, `DwarfGuardian` and
`DwarfC`. The dwarf's beard and shield need checking in every one.

### Sound

A fall uses the hurt voice and `body_fall`. The death voice is kept for real deaths. Stabilize and the chunks coming
back need two new cues, from public domain files, listed in `Docs/SOUND.md` as every sound is.

---

## 7. The map and its code

**The biggest change on this side:** a unit at 0 HP used to be deleted, and now it stays. Much of the code asks "is this
unit still there?" when it means "can it still act?".

| Script | Change |
|---|---|
| `Unit` | `go_down()`, `get_up()` and signals for each. `take_hit()` and `settle()` choose between down and dead. Going down stops its walk. The click area and body shrink to the height of the body. |
| `PlayerSquad` | The downed stay in `members`, so cards and keys 1 to 4 do not shift. They cannot be selected; the selection moves on. |
| `Reactions` | Its checks on the walker (about ten) must treat "down" as "stopped". |
| `FirstFire`, `ShootAgain`, `ShieldReactions` | No prompts for the downed. `FirstFire` learns the words for Stabilize. |
| `Playback`, `ShotPlayback` | Show Stabilize, a revival by medkit, and a body falling with its ground. |
| `TurnManager` | Shows the dying count over each body it may show, then deaths, then the banner. The downed do not celebrate. |
| `CharacterModel` | The down pose comes before every other. The aiming bend is off while down. |
| `Postures` | Figures face the nearest enemy who is up. |
| `Blood` | A heavier spray for a fall. The pool comes with the fall, so a later death adds only spray. |
| `TerrainDestruction` | `knock_off()`; `break_figure()` starts from a body with holes. |
| `Cutaway`, `FogOfWar`, `EnemyMarker` | Bodies hide and show as units do. The marker says "Down 2 / 5". |
| `CameraRig`, `CameraScout` | A body is low: it needs less room and blocks no view. |
| `Coins` | A body takes no coins. |

Every loop over the `units`, `players` and `enemies` groups gets checked too, since the downed stay in them. There are
19, in 15 scripts.

**The new action** is `StabilizeAction.gd`, modelled on `UseMedkitAction`. It is added to the `ActionController` in
`TestMap.tscn` and `LineOfSightTest.tscn`, with a new icon drawn to match the others. Its button is hidden, not dimmed,
whenever it cannot be used: `is_granted()` gives the same answer as `is_available()`, which needs an action left and a
downed ally next to the unit. It is the last child, so nothing else on the bar is renumbered.

---

## 8. HUD, menus and controls

### In battle

| Where | Change |
|---|---|
| Squad cards | A downed member's card goes grey, with "Down" and their dying value as five pips. Weakened has a small badge. |
| Over the unit | The dying pips show over a body in place of its health, for both sides. |
| Stabilize and medkits | The panel says "Down → 1 HP" or "Down → 4 HP", and the button says **Stabilize** or **Revive**. |
| Attack panel | "Downs if it hits". It says "Kills if it hits" only when the target is at dying 5. |
| Additional Info | Works on the downed. Shows the dying value, and Weakened with its numbers. |
| Turn start | "Dying 3 / 5" is called over each downed character. |

### In the menus

| Where | Change |
|---|---|
| Character strip | Everyone hurt has a small health bar; anyone dying has their pips. |
| Details page | HP as now, and a **Dying** row: "3 / 5: -15 Aim, Melee Accuracy and Evasion in the next battle". |
| Choosing the squad | The same marks, and a note when someone ticked is dying. |
| Battle report | The outcome is **Survived**, **Down (dying 2 / 5)** or **Killed**, with the HP each will have next battle. |

### Controls

Stabilize is used like the medkit: click the downed ally, or `Tab` and `Enter`, or `A` on a gamepad. It adds no key of
its own. It needs a row in the README's controls and in the Controls tab, for keyboard and gamepad.

---

## 9. Every text that changes

### Skills and factions

| File | Now | Becomes |
|---|---|---|
| `CleanKill.tres`, level 1 | Every kill on your own turn gives this character back 1 action | Every enemy downed on your own turn gives this character back 1 action |
| `CleanKill.tres`, level 2 | A kill made with a reaction gives that reaction back, and overwatch goes on | Downing an enemy with a reaction gives that reaction back, and overwatch goes on |
| `HitAndRun.tres` | Every kill on this character's own turn gives them a free move, to use before the turn ends | Every enemy this character downs on their own turn gives them a free move, to use before the turn ends |
| `RefuseToDie.tres` | ...the first attack of the battle that would kill them leaves them on 1 HP | ...the first attack of the battle that would down them leaves them on 1 HP |
| `UnmatchedGreed.tres`, level 2 | ...and every enemy they kill is worth 2 gold | ...and every enemy they down is worth 2 gold, once each a battle |
| `UnmatchedGreed.tres`, level 3 | ...after every combat this character fights in and survives | ...after every combat this character is still standing at the end of |
| `Freemen.tres` | ...coins, kills and coming home alive are all worth more to them... | ...coins, downed enemies and coming home on their own feet are all worth more to them... |
| `Medkit.tres` | ...heal yourself or a wounded ally... | Adds that it brings up a downed ally |

Names and flavor lines stay, and so do file names and skill ids, since saved rosters refer to them.

### In the interface

| File | Now | Becomes |
|---|---|---|
| `AttackPanel` | "Kills if it hits", "May kill, or leave 3 health", "May kill with 2 of 5 hits", "Kills with 2 of 5 hits", "Kills, but for their shield" | "Downs if it hits", and so on; "Kills" only at dying 5 |
| `BattleReportScreen` | "Kills" (column and gold), "Enemies Killed" | "Downed", "Enemies Downed" |
| `BattleReportScreen` | "Wounds are healed before the next battle." | "Everyone heals half their HP before the next battle." |
| `UnitStatsPage` | "Kills" | "Downed" |
| `CameraDirector` setting | "Kills Only", "Kills + 25%", "Kills + 50%", and its description | "Downs Only", "Downs + 25%", "Downs + 50%" |
| `DevotionAction` | "left on 1 HP, once, by what would kill it" | "...by what would down it" |

---

## 10. Computer players

- Computer units go down, bleed out and die by the same rules as yours. **They never rescue anyone**, as you asked.
- The rules already let them: `Battle` accepts a Stabilize for any side, and a unit brought up gets its turn. Teaching
  the AI to do it later means a new kind of `AIAction` and a choice in `AssaultAI`, with no rule changes.
- One AI change is needed now. `Tactics` has to walk over bodies without stopping on them, or a body in a doorway
  would shut the computer out.
- Computer units belong to no roster, so they start every battle fresh and are never Weakened.

---

## 11. Documentation

- **New:** `Docs/DYING.md`, covering the rules, the code, how to probe it, and your decisions.
- **`README.md`:** battles, what happens to a character, the experience table, medkits, skills, controls, the report.
- **`CLAUDE.md`:** a summary, the changed rules under "Combat rules that must not drift", and the new files. It is 387
  characters short of its 150,000 limit, so something has to move into `Docs/` first.
- **Existing docs:** ACTION_CAMERA, ANIMATIONS, BLOOD, DESTRUCTION, FACTIONS, FOG, GAMEPAD, GRENADES, HUD, HUNKER,
  MEDKIT, MELEE, MENUS, MULTIPLAYER, ROSTER, SHIELDS, SHOOTING, SKILLS, SOUND, and `characters/RIG.md` for the new
  clips.
- `todo.txt` is yours, so I will leave it alone. This covers most of its "Injuries and recovery".

---

## 12. Build order

Each step is checked before the next one starts.

1. **The look, as a prototype.** Made: four down poses with holes and blood, on the standard figure and the Guardian,
   the chunks flying back, and dying on the ground (`characters/Down/`). Option 1 was chosen.
2. **The rules.** Section 4, run without graphics. Computer battles are played start to finish as a check.
3. **The roster.** Section 5: healing, saving, sending squads, unfinished matches, choosing who fights.
4. **The map.** Section 7, with a plain collapse in place of the final animation, so the whole game can be played.
5. **The final look.** Animations for all three figures, holes, chunks returning, shattering, sound and camera.
6. **HUD, menus and text.** Sections 8 and 9.
7. **Documentation.**
8. **A full test pass**, before anything else is built on top.

Steps 2 to 4 have to go in together: the game is not playable between them.

---

## 13. Testing

**Rules, each checked by a script**

- Every row of the table in section 1, for both sides.
- A burst, an Unleash, a grenade and a cleave that each down someone partway through.
- Experience and gold paid once, and Clean Kill paid twice, for an enemy downed twice.
- Stabilize and medkits: next to them, out of reach, with Long Toss, interrupted by Hair Trigger, the rescuer downed
  first.
- A downed character's medkit, used by an ally next to them: on that character, on the user, and on a third ally; and
  refused once its uses are spent, or its carrier is dead.
- Healing to full in battle: dying goes to 0 and Weakened stays.
- The three edge cases in section 4, and a Charge over a body.
- Both sides falling at once, against the computer and between two players.
- Never Lowered, Refuse to Die, Parry, Second Barrel and Assist, each with someone going down.

**Rosters**

- Healing for every maximum HP from 6 to 25, after a win, a loss, a forfeit and the window closed mid-battle.
- A roster saved before this change still opens.
- A tampered squad is turned away by the server.
- Rejoining with someone down; a match never rejoined.

**The whole game**

- Many seeded battles of random orders, checking after every message that the map and the battle agree, that no two
  units share a tile, and that nobody who is up has a hole.
- Two copies of the game playing each other online, with a dropped line while someone is down.
- Fog of war: no name, sound or camera move for a death that is not seen.
- Whole battles with the mouse alone, the keyboard alone and a gamepad alone.
- Pictures of every down pose for all three figures, on open ground and against every kind of cover.

---

## 14. Risks

| Risk | What I will do |
|---|---|
| Poses look wrong, or lie into walls | Prototyped, with you choosing. Corners, narrow gaps and fences are still to be tried. |
| Code that treats a downed unit as active | `is_alive()` is removed so nothing is missed, and random battles hunt for the rest. |
| Losing streaks: a weak roster keeps getting weaker | Nothing yet. It needs real play; half healing and the penalty are the numbers to change first. |
| Leaving someone down is often safer than bringing them up on 1 HP | Same: play first. `STABILIZED_HEALTH` and `ACTIONS_ON_RISING` are the numbers to try. |
| A winning player leaves one enemy up while the others bleed out | Forfeiting saves those still down, as agreed. |

**Not in this plan:** computer units rescuing each other, injuries beyond the dying value, paying gold to heal, any
change to the figures of characters who start a battle dying, and any rule against forfeiting early to heal: that
loophole is minor, and left as it is.
