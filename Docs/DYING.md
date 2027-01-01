# Going down and dying

What happens when somebody's health is gone, in full: the rules, where each is in the code, how it is shown, what it does to a roster, how to
probe it, its gaps, and what was decided. `CLAUDE.md` keeps a summary and the rules that must not drift. Read this before touching
anything that asks whether a unit is there, can act, or can be hit. It took the place of dying at 0 health on 2026-12-31. A section named
here that is not in this file is `CLAUDE.md`'s.

## The three states

`Combatant` is asked one of three things, and there is no `is_alive()` any more, so that nothing could be left asking it:

| Asked | Means | For |
|---|---|---|
| `is_up()` | health over 0 | whoever acts, sees, reacts, is shot at, counts toward the battle going on |
| `is_down()` | health 0, `dying` within `Character.DYING_LIMIT` | whoever can be stabilized or healed, and lies on a tile |
| `is_dead()` | `dying` over the limit | whoever is gone: off the map, off the roster |

**Which to ask of something new:** nearly always `is_up()`. A list of `board.combatants` has the downed in it, and the dead. `Unit` has `is_up()` and
`is_down()` too, and its groups (`units`, `players`, `enemies`) keep the downed: only the dead leave them.

## The rules

- **Going down.** At 0 health `Combatant.go_down()` adds 1 to `dying`; over the limit they are dead there and then, with no rule of its own for it. A
  hit takes no more than there was to lose. It ends what they were doing: marks on them, being stunned, aim, hunkering, overwatch, being inspired, a raised
  shield, their actions and reactions. It leaves Grudge Marks, their Devotion, shredded armor, rounds, and what of their grenades and medkits is used.
- **Each turn down.** As a side's turn starts each of its downed takes another step (`lie_through_turn()`, in `Battle`'s start of a turn); those who
  go over are in the `turn` message's `died`. So a first fall leaves four of one's own turns to be reached in.
- **Nothing can be aimed at the downed**, nor does a blast, a cleave or a graze hurt them. The rest of a burst, or of an Unleash, at somebody who goes down flies past.
- **Getting up.** `Battle._bring_up()` is the only way, through `Combatant.get_up()`: by **Stabilize** (`_order_stabilize()`: every unit's, `STABILIZE_COST` 1, next to
  them as `Tactics.is_next_to()` has it, `STABILIZED_HEALTH` 1) or by a medkit (`_order_medkit()`, with what it heals). They have `ACTIONS_ON_RISING` (1) if it is their side's turn,
  no reactions until their next, and `dying` as it was.
- **Medkits of the downed** can be drawn on by whoever is next to them, on anybody in reach, them included (`Docs/MEDKIT.md`). Not of the dead.
- **`dying` goes back to 0 only at full health**, by `Combatant.heal()` in a battle or `Character.heal_after_battle()` after one.
- **Weakened.** Whoever goes *into* a battle with `dying` over 0 has `weakened` set, till it is over and whatever becomes of `dying`: `WEAKENED` (15) off Aim,
  Melee Accuracy and Evasion, none under 0 (`weakened_by(stat)`). It is a term of its own in the odds, **Weakened** or **Weakened Target**.
- **Bodies on tiles.** They can be walked over and not stopped on: `Board.Reach.bodies` and `can_stop()`, from `LineOfSight.known_bodies()`, which leaves out those the
  side does not see (a walk that would end on one stops short, as before anybody unseen). They fall if their ground goes. They are nobody's cover and block nothing.
- **They see nothing**, have no auras, help nobody within 4 tiles, and assist with nothing.
- **A battle ends** when nobody on a side is up. Both at once is a draw.
- **Downing is a kill** to every rule: `Battle._bring_down()` and `_reward_kill()`. Experience and gold for it are paid once a battle for each unit (`_paid_for`): the
  next time they are worth the 1 of any hit. Clean Kill and Hit and Run work every time. The 50 for surviving and `CombatGold` go to those up at the end.
- **Hair Trigger** may fire before a Stabilize wherever it may before a medkit: its `Deed` is `stabilize`, on the same level of the skill.
- **The computer's units go down by the same rules**, but its AI helps nobody up (the user's, for now) and goes past bodies.

### The numbers

| Constant | Is | In |
|---|---|---|
| `DYING_LIMIT` | 5 | `Character` |
| `HEALED_AFTER_BATTLE` | half | `Character` |
| `WEAKENED` | 15 | `Combatant` |
| `STABILIZED_HEALTH`, `ACTIONS_ON_RISING` | 1, 1 | `Combatant` |
| `STABILIZE_COST` | 1 | `Battle` |

`DYING_LIMIT` at 6 would give five turns to be reached in. Raise `MatchServer.VERSION` with any of them.

## Between battles

`Character.dying` and `wounds` are saved (`RosterStore`), and sent (`SquadWire`, which turns away anybody with no health left, over the limit, or dying at full health).
`Campaign._record()` writes both as each message arrives. As a battle's map goes, `Campaign.settle_battle()` has **everyone on the roster** `heal_after_battle()`, those who stayed at
home too: half their most, rounded up. That is so after a win, a loss, a forfeit or the window closed.

A match a game was closed in the middle of heals nobody until it is over. Once there is no going back to it, `_settle_unfinished()` does: as another match is
started, as the server turns the player away, or, with no ticket left for it, as the rosters are loaded or that one is opened.

The page to choose who fights opens for a roster of any size with anybody hurt on it (`Character.is_hurt()`), so that they can be left at home.

## How it looks

**Going down** (`Unit.go_down()` -> `CharacterModel.go_down(from, at)`): a clip of its own, thrown back by a hit from the front, forward by one from behind, or straight over for somebody
kneeling (`fall_back_`, `fall_forward_`, `fall_low_`, each with `gun`, `blade` or `unarmed` on the end). It ends in `down_<with>`: slumped on the knees, the head to the ground (the user's choice of four, `characters/Down/`).
Anything held stays in the right hand. At the clip's `lands` it is heard. A figure reaches a little past its tile in any pose, so as it falls it turns to whichever of 24 ways
round has the most room for it (`_clear_way()`, by rays from the clip's `lies`, the outline it leaves). Struck down while stepped out of its tile, it slides back on to it.

**The chunks** (`FigureVoxels.knock_off()`): about a tenth of the figure's voxels, in clumps near the wound, leave it with holes in it, hollow and red inside. Only the bones that lost any are meshed
again, over a few frames. `TerrainDestruction.knock_off()` makes `VoxelDebris` lumps of them, and `Blood` sprays from the wound and pools beneath.

**Getting up** (`Unit.get_up()`, `rise()`): `KnockedOff` takes the lumps back out of the debris, wherever they have got to (any that wore away or fell off the map set out from the wound), and flies them home. As the last arrives the figure has its whole mesh back
(`FigureVoxels.mend()`), and it rises (`get_up_<with>`, on one knee at its `kneels`). Nobody who is up ever has a hole in them. The blood stays, as on anyone wounded.

**Dying** is `TerrainDestruction.break_figure()`, as it was and a little stronger, where they stand or lie; whatever was knocked off already stays where it fell. Those a turn's start takes are played one at a time by
`TurnManager._play_deaths()`, the camera on each the player is shown, and nothing for the rest.

**Coming back to a match** (`CharacterModel.lie_down()`), the downed lie where they are, whole and with no blood: what a map had on it is not sent (`Docs/MULTIPLAYER.md`).

**On the screen** (`Docs/HUD.md`): `DyingPips`, round and red, over a body in place of health, on a card (grey, with "Down"), and in the roster's strip; `WeakenedBadge`; the panel over whoever is stabilized or healed says "Down → 1 HP". An attack says that it
**downs**, and that it kills only of somebody whose `dying` is at the limit.

## Map and battle

The map's `Combatant`s go through the same methods as the battle's, so most of it needs no telling. `Unit.settle(told)` puts right the rest from each message's `changed`, and takes away anybody it says is dead.
What a message is about to show may change what may be asked of a unit before it is seen, so `Playback.foretell(event, grid)` sets that first.

| Message | Has |
|---|---|
| `stabilize` | `unit`, `target`, `gained` |
| `heal` | `revived`, true for somebody who was down |
| `turn` | `died`, the ids of those the turn's start took |

## Probing it

- **The rules with no map:** a `Battle` and its orders, as `Docs/MULTIPLAYER.md` has it. Put health at 1 and shoot, or call `lose(health)` and `go_down()` on a `Combatant`.
- **On the map**, do the same to both: `battle.board.combatants`' one, and `unit.take_hit(health, from, false, at)` on the unit. `unit.come_nearer_to_dying(n)`, `unit.get_up(with)` and `unit.bleed_out()` show the rest.
- **Whether the map agrees with the battle:** when all is quiet compare `health`, `dying`, `weakened`, the tile, `model.down` and `model.voxels().missing` (empty for whoever is up) of every unit. Whole battles of random orders, some of them starting at 3 to 5 of dying on both sides, are what found the mistakes.
- **Two games:** at each message number, the server's combatants against each map's, with a line dropped, and a game killed, while somebody is down.
- **The look:** set the time of day, `CameraDirector.often` to `NEVER`, and a camera of your own; go down in corners, between walls and by fences.

## Known gaps

- The computer never stabilizes anybody (the user's: its AI comes later), so its downed bleed out or lie there.
- A winning side can leave one enemy up while the other side's downed die. Forfeiting saves them.
- Forfeiting early heals a roster at no cost but the battle (the user's: left as it is).
- Nothing is done yet for a roster that keeps losing: half healing and Weakened make each battle harder than the last.
- A body may still touch a lamp's post, which is decoration and no part of what it looks for room round, and lies on a worn block as anyone stands on one, over the hole.

## Decided with the user (2026-12-30 and 31)

The limit of 5, as a constant; one step for each fall and each turn; no overkill and nothing aimed at the downed; the same for computer and player, nobody breaking apart at once; everyone healed by half, rounded up, after every battle; wounds carried over;
Weakened only for those who go in dying, and for the whole battle; Stabilize for 1 action and 1 HP, hidden unless it can be used; medkits get people up, and a downed carrier's can be used by those next to them; downing counted as a kill, paid once a battle for each, Clean Kill
and Hit and Run every time; the names of skills kept; forfeiting allowed, and no rule against doing it early; chunks knocked off and flying back, never a hole in anyone who is up; the pose.

**Decided without asking:** no experience for a Stabilize; Hair Trigger before one; its button last on the bar, so no other's number moves; what going down ends and what it leaves; the name Weakened; blood staying on whoever gets up; one action on getting up; the
sounds (`stabilize`, `put_together`).
