# Multiplayer

Battles between two players, in full: the server that runs every battle, the line to it, what the two
say to each other, the lobby, turns against the clock, reactions across a network, dropped lines, what
is saved when, and running a server on its own. `CLAUDE.md` keeps a summary and the rules a change must
keep. The menus' pages are `Docs/MENUS.md`'s; a section named here that is not in this file (Gotchas,
Verification) is `CLAUDE.md`'s.

## The three parts

| Part | Where | What it does |
|---|---|---|
| **The battle** | `Scripts/Battle/` | The rules and the one true state of a fight. Checks every order, rolls every die, plays the computer's sides, tells each player what came of it |
| **The match** | `Scripts/Net/` | Players: who is here, starting, passing orders and messages on, waiting for whoever drops out |
| **The map** | the combat scene's nodes | Shows a player what they are told, and sends what they ask for |

**Every battle goes through a server, those against the computer too.** `Campaign.battle_on()` makes a
`MatchServer` in the same game for one of those, so there is one set of rules and one way of playing
them out, and whatever is tested against the AI is tested for a match. The first two parts use no
scene, input, sound or autoload: that is what lets them run on a machine with no screen, and it has to
stay so. Nothing in `Scripts/Battle/` or `Scripts/Net/` may name `Campaign`, `Settings` or `PauseMenu`,
or read the map's nodes.

**The host has no say the other player has not.** Their game runs the server and is joined to it by a
`LocalLink`, which turns every message into bytes and back, so nothing is shared by accident and they
are sent just what a player across a network would be. (Someone with a debugger on their own machine
can read what the server knows. Only a server on another machine settles that.)

## Its scripts

```
  Battle/
    Battle.gd          the battle: sides (Team), turns and their clock, order() -> "" or why not, tick(), forfeit(),
                       leave() / welcome_back(); told(side, message); Outcome; what each action costs (*_COST)
                       and what a battle pays
    Combatant.gd       a unit to the rules: where it stands, health, actions, rounds, gear; facts() / take_facts();
                       view, the Unit showing it on a map, if any
    Board.gd           the ground to the rules: tiles, pathfinding, edges, sight lines, cast(), what is held up
    BattleTerrain.gd   what shots and blasts do to a Board: breaks, falls, wear, glass, coins -> a Toll
    VoxelWear.gd       which voxels go: bites, craters, what is cut loose, rims, shattered glass
    ReactionWatch.gd   who has yet to say whether they react to a walk, tile by tile: its triggers, where it stops
    Toll.gd            what a shot or blast did to the ground: the pieces that went, coins, and the seeds wear drew
    BattleMap.gd       what a battle needs of a map's scene, read without opening it: level, starts, placed units
  Net/
    MatchServer.gd     a match: seats, lobby, starting, orders to the Battle and its messages back, waiting
    MatchClient.gd     a player's end: joining, the messages waiting to be played, making a dropped line again
    DedicatedServer.gd Scenes/DedicatedServer.tscn: a server nobody plays on, one match after another
    Link.gd            a line to one other machine: send(), poll(), received, closed; LocalLink (in the same game),
                       PeerLink (over a PeerHub)
    PeerHub.gd         every line a machine has over one Godot MultiplayerPeer
    Transport.gd       how two machines find each other: listen(), reach(), parse(), own_addresses()
    Lingering.gd       lines let go of that still have something to deliver
    Wire.gd            messages as bytes, packed when long; never an object
    SquadWire.gd       a squad sent to a server, and checked there
```

On the map: `Playback` (one message shown), `Reactions` (walks), `TurnManager` (the order things are
shown in), `EnemyStance` and `MatchStatus`. `Campaign` owns the client and any server run here, and
writes what the battle says happened on to the roster.

## How it works

### Asking and being told

An **action** never does anything itself. It sends an order (`ActionController.carry_out()`), such as
`{"kind": "shoot", "unit": 3, "gun": 0, "target": 6, "odds": [65]}` (its gun's place in `Combatant.guns`, as a `reload`
and an `overwatch` say too, and a `strike` its `blade`; a chance for each round it fires), and waits until what came of it has been
played, or it is refused. `Battle.order()` checks each as if whoever sent it might be cheating or
behind. A shot, strike or reaction carries the odds its player was shown, and is refused unless the
battle works out the same ones, so nothing is ever rolled at odds nobody saw.

**Every order says which turn it was given in** (`MatchClient.turn`, the turn its player is being shown),
and a reaction which walk it is to; the battle refuses one from another. On a bad line an order can be
held up for seconds, and without that an "end turn" given as the time ran out could arrive after the other
player's whole turn and end the next one, leaving its sender's game waiting for an answer that came after
the turn it was waiting to show. That happened, one match in a few with a tenth of all packets lost.

A **message** says what happened. `Battle._tell()` is the one place deciding who is told what:

- `changed`: how every unit now stands that has changed since that player was last told, by id, whoever's
  it is (`_standing_of()`): where it is, health, stances, actions, whether it is stunned, armor shredded, moves made, rounds, reactions left, how often each medkit has been used and each grenade thrown,
  its tally and the experience it has earned; and of what skills give, free moves left, whether it has slipped an overwatch shot this turn, whether it
  has shot at anyone in it, or attacked anyone, whether it has taken aim, whether it is all out and doubles its strikes, and its marks (by side: what they add to a hit, and to a critical one); and of what factions' skills do, its Devotion, what it is inspired with and whether it has inspired anyone this turn,
  the times pain has fed it, whether it has refused to die, and its Grudge Marks by side (`Combatant.take_faction_facts()`).
- `dying` and `weakened`, of every unit (`Docs/DYING.md`, which has what `stabilize`, `heal` and `turn` say of the downed). Whoever comes back is told of the downed as of anybody.
- `looted`, only when a kill has just paid somebody's side (Unmatched Greed): how much gold, by the killer's id. `purse` has it already.
- `regained`, only when a kill has just given somebody an action or a reaction back (Clean Kill), or an ally has lent one: how many of each, by id, so that a game can
  show it spent and then had back. `changed` has how it stands after.
- `purse`: what the battle has earned that player so far.
- `seq`: its number, counted for each player apart. `answers`: the order it is the first answer to.

Everything is told as it now stands, never as a difference, so a message heard twice, or a whole battle
told anew, comes out the same.

**Everyone is told as much of the other side as of their own** (the user's, 2026-12-28, reversing the day
before's: only stances shown, and nothing else sent). As a battle starts, or is told anew, each unit comes
whole (`Combatant.facts()`), and another player's with its character's sheet (`RosterStore.write_character()`),
which the game reads as the server reads a squad (`SquadWire`). Only a character's `uid` stays with its own
side: it is what a roster finds them by, and two copies of one roster would answer to the same. For the
same reason `Campaign._record()` goes by a unit's side before it looks anyone up.

**The fog of war holds nothing back** (the user's, 2026-12-28: cheating is for dedicated servers, later). Each
player is told of every unit, seen or not, and their own game hides those their squad does not see
(`Docs/FOG.md`). A server that trusted nobody would leave them out in `_tell()` and `_tell_state()`, and the
messages about them. The battle does hold orders to the fog, as to any rule: a shot or a strike at someone the
side does not see is refused, and a walk into them is cut short rather than refused, which would give them away
without a step taken.

A game plays its messages one after another (`TurnManager._play_next()`) and says `played` as each ends.
The battle has settled everything already and waits for nobody to have *seen* it, only for the next
thing to start: the computer's next action, and a player's clock.

**Voxels are never sent, only seeds.** Which voxels a bite or a crater takes follows from the piece, the
damage and a seed (`Toll`), and both ends run the same `VoxelWear` on the same volume. The volumes stay
the same to the last voxel, which is what lets a player's game work out the odds, paths and reactions
itself, at once, and have the server agree. Someone joining again is sent what is left of every worn
piece instead (`VoxelVolume.remains()`). So anything that takes voxels out of the level has to be in
`VoxelWear`, and draw only on the seed it is given.

How debris flies and where blood runs is each game's own, and differs between two screens.

### The lobby

The host's page calls `Campaign.host_match()`: a `MatchServer`, listening on UDP port 27333 or the first
free one of the next nine, with the host in its first seat. (`Transport.listen()` first lets a match just
left finish with its port, so hosting again gets the same one: a router forwards only that.) Another
player types the address (`Campaign.join_match()`), and their game says `hello` with its version, its
build, a name and a squad. A server turns away another version, another map (`MatchServer.build()`: the
rules' `VERSION` and every plot and parcel there is, `MapSet.fingerprint()`), a full or started match, and a squad that could not be:
`SquadWire` accepts only unit types there are for hire, items in slots that take them, no two of them two-handed weapons but for whoever has the skill, classes they
could have chosen, and skills in an order they can be learned. Each comes in the colours it wears, its roster's and its own together
(`livery`: `Docs/MENUS.md`, "Recolouring"), each for a place of the palette or the squad is turned away; the rules never read them, and both players
are told them with the unit (`Combatant.facts()`). **Raise `MatchServer.VERSION` whenever a rule or a message changes**, or two
versions will disagree in the middle of a battle instead of at the door.

Whoever leads says whether it is fought in the fog of war (`fog`, before it starts; on, until they do), and
everyone is told in `lobby`.

The host sees who has joined and starts, or turns them away. If someone leaves, even in the moment the map
is loading, the match goes back to waiting for a player, on the same port. `_begin()` then draws a plot and its
parcels (`BattleLayout.roll()`, `BattleMap.from_layout()`: `Docs/PLOTS.md`), draws lots for who starts at which end and who goes first, and each game
lays out the same ground from `start`'s `layout` and opens it with what else `start` says on it. A game that has no
such ground leaves the match.

### The clock

A player's turn is two minutes (`MatchServer.turn_seconds`). The battle counts it down only while that
player has nothing left to play out, so actions and reactions cost no time, and then ends the turn. Each
game counts for itself between the server's `clock` messages, and `MatchStatus` shows the last 30
seconds of either player's turn.

A game that never says it has played something is waited for `Battle.PATIENCE` (20 s), and a walk only
as long as the walk itself could take (`Walk.limit`), so nobody can stop the clock by keeping quiet. A
game opening the map, as the battle begins or as it comes back to it, is given a minute
(`LOADING_PATIENCE`).

**All of it is in real seconds.** A player's own game may show a kill in slow motion, or stay close on an attack the
other's does not (`Docs/ACTION_CAMERA.md`): that is theirs alone, and slows no clock, theirs or anyone's.
`Campaign._process()` gives the server and the client `SlowMotion.unslowed(delta)`, and `Reactions` counts a window
down by it. What it does cost is a second or so before that game says it has played the attack, which the turn's
clock already stands still for.

### Reactions

**There are `Battle.REACTION_SECONDS` (5) to choose at every trigger** (the user's, 2026-12-28): always all of
them, and never more. That constant is the only place it is set; the server tells it to each game
(`start.reaction_seconds`), so two copies of the game with different ones still agree, by the host's.

A walk is told whole as it starts, with its `watch`: the ids of whoever may react to it on each tile, by how
many along it is (0 where it set off from). Both games make a `ReactionWatch` of it, as the server has, and
everything about a window follows from that, so both open the same ones in the same places:

- **A window is open** on every tile someone is waiting on. The walk goes at `Battle.SLOW` there.
- **A trigger** is a tile someone waits on who did not on the one before. The time to choose starts there, or
  starts again for whoever was choosing already: there is one clock for everyone with a shot.
- **The walk stops** on the last tile anyone waits on (`stops_at()`), `Reactions.STOP_SHORT` (0.01 of a tile)
  before the next is nearer, or before its end, until they have said or their time is up. So a glimpse of one
  tile still gives all 5 seconds.
- **Letting it go by**, with `0` or because time ran out, takes whoever was waiting off every tile they go on
  seeing it from without a break (`let_pass()`). If it leaves their sight and comes back, that is a new trigger.
- **After a reaction**, the server works out again who sees what, since cover may be gone, and whoever is left
  waiting has all their time again.

The game of whoever may react works out the prompts and their odds itself, and sends `react` with how far
along the walk is and the odds shown, or `pass`; it counts the time, and sends the `pass` as it runs out. The
server puts the walker there, checks it and rolls, and tells everyone who may still react (`pace`). It refuses
a `react` from anyone who has let the walk go by.

The walker's game shows "... is choosing" (`ReactionNotice`) and never lets a walk past a stop on its own
say: only `pace` or the end of the walk moves it on. The other game is often a second or two behind, having
to bring the walker into view first, so it says as each of its windows opens (`choosing`), which the server
passes on without a `seq`; until then the walker's count stays full, and after that the two agree to within
the time a message takes. In the fog of war it may be ahead instead: each game passes at once over what its
player does not see of another's walk, up to the first tile they do and from the last, and nobody waits on a
tile they do not see. A window is known to both by the walk's `number`, its trigger's tile (-1 for whoever
is left after a shot) and how many shots there have been at it. Should the two ever not match, the count
stays full, which is only for show.

**The server has the last word on time** (`Battle._set_limit()`): what is left of the walk at full speed, all the
time to choose at every trigger left, and `WALK_GRACE`. A game that has hung, or keeps quiet, has its chance
taken away when that is up. Against the computer nobody is hurried but by the 5 seconds, which stop while the
game is paused. The turn's clock stops for the whole of a walk.

If the walker's player drops out in the middle, the walk stops where it is (`Reactions._hold()`) and goes
on, with whatever shots there were at it and all the time to choose again, once they are back: leaving is no
way past overwatch. They are told what is left of the walk anew (`walk` with `along`), after the battle, so they
see who is choosing as they would have. If it is whoever may react who drops out, the walk is walked.

**A window opens over whatever the player has up.** In a battle with another player the pause menu and Additional
Info close as one does, since nothing stops for them and the time would run out unseen.

**Nothing goes by whose turn it is** (the user's, 2026-12-28: groundwork for reactions on a player's own turn).
Nothing in the rules yet has an enemy walk on the turn of whoever is watching it, but if anything does, the same
window opens: `TurnManager._cuts_in()` sees that it is not the player's doing and sets
`ActionController.interrupted`, which puts what they were lining up away, holds every order and the end of the
turn, and gives it all back after.

**Another trigger, or another reaction** has these to keep to: the battle
says who may react and waits (`Walk.deciding`), with a limit; it takes `react` or `pass` whoever's turn it is;
both games show the notice for as long as it is open; and what set it off is held until everyone has said. The
clock, the notice and `interrupted` can be used as they are. `ReactionWatch` is about tiles, so something with
none is a watch of one tile, which stops at once.

**Bladestorm opens the same windows** (`Docs/MELEE.md`): in the `watch`, the id of whoever would strike is below zero, and a
shot's is the id itself, so one unit may be waited for twice on one tile, and lets each pass on its own. `react` has
`blade` and `chance` in place of `odds`, and the `strike` told of it `along`. A strike that knocks the walker away
ends the walk; one parried by the walker with a hammer may send the attacker on to the rest of the way, and then the message says where
the walk now ends (`walk_ends`).

**One order may lead to several messages.** A charge is a walk and then a strike, and a parried strike is followed by the
one back at it; an `unleash` is a `shot` for every one in the magazine. All but the last have `goes_on`, and the order counts as played out only at one without it: `TurnManager` answers
the action that sent it there.

**Something about to be done is stopped as well**, for Hair Trigger (`Docs/SHOOTING.md`, "Firing first"), by `Battle._about_to()`:

| | |
|---|---|
| `about` | Told to everyone: `unit` is about to do `deed` (`shot`, `throw`, `heal`, `strike`), with its `arm`, to `target` or on `tile`; `watch` is who may fire first. `along` in the middle of a walk |
| `interrupt` | The order that fires: `about` (that message's `seq`), `unit`, `odds` |
| `pass`, `choosing` with `about` | Nobody fires; a player's prompts are up, which starts the count on the other's screen |
| `shot` with `interrupts` | The shot fired first. It may be `held` for a shield, and then `landed`, or have an `about` of its own |
| `undone` | What was about to be done is not. If it is done, its own message comes instead |

All of them but the last `undone` have `goes_on`. An order that is stopped is **answered** by the `about`, and what its own player says meanwhile
are orders with numbers of their own, whose answers are not its answer: `ActionController.awaits()`. The battle waits
`reaction_seconds` and `SHOT_GRACE` for each word (`_wait_for_word()`), and the turn's clock stands still. If whoever may fire drops out, or a side gives up, it
goes ahead at once; if the other player does, the one asked is told it again once they are back, with all their time.

**Whoever has just missed may be asked whether to shoot again**, with Second Barrel (`Docs/SHOOTING.md`, "Shooting again"): `again` (`unit`, `target`, `shot`, `odds`, and the `along`, `assists` or `interrupts` of the
shot that missed) is answered with `again` (`asked`, that message's `seq`, and the `odds`) or `pass` (`asked`), and `choosing` with `asked` starts the other screen's count. What follows is a `shot` with `again`, or an `undone` whose `deed` is `again`. The
wait is as long as for an `about`. A side whose player is away is not asked, and one asked who drops out is asked again once back.

**A shot others were asked to join** is followed by a `shot` for each, with `assists`, the asker's id (`Docs/FACTIONS.md` has all the factions' orders and messages).

### An attack held for a shield

A hit about to land on someone who may raise a shield is held the same way, by `Battle._hold()`: the `shot`, `strike`
or `throw` is told with `held`, and once every player asked has said (`raise`, `parry`, `take`), or after `reaction_seconds`
and `SHOT_GRACE`, `landed` tells what came of it. `choosing` with an `attack` starts the count on the other player's
screen. All of it is in `Docs/SHIELDS.md`.

### A line that drops

`PeerHub` gives a silent machine 8 to 15 seconds, and a minute while either game is loading the map
(`Link.be_patient()`): loading holds a whole game up, and on a slow PC would be taken for a dropped line,
over and over as each way back loads it again. The battle then stops for everyone, and:

- **The player cut off** keeps trying (`MatchClient._try_again()`), up to six seconds a try and two apart,
  showing its token. The server tells it the battle whole, and the map is opened again as it stands, with all
  the ground its squad had seen (`Docs/FOG.md`, "Coming back to a battle").
- **The one left** sees who is waited for and for how long: three minutes in all for the whole battle
  (`patience`), not for each drop. Then the battle is given up for whoever is gone.
- **If the battle ends while someone is away**, the server keeps how it ended for them (`Battle.Team.over`),
  and tells them if they are back before it goes: the host's goes as they leave the report, a dedicated
  one once both have left or after two minutes.
- **If it is the server that has gone**, there is nobody to say who won. The game left waits out the
  same three minutes and takes the win itself (`Campaign.claim_battle()`). If only the line between two
  running games failed, both take it: the user chose that knowingly.

**A game that crashed can come back too.** Whoever joined has a ticket, `match.cfg` in the `SaveFolder`: address,
token, roster, and the gold and experience already given. The main menu offers **Rejoin Match** first while it is less
than 15 minutes old. The ground its squad had seen is there again too: the server keeps it for each seat. There
is no ticket for the host, whose server went with the game.

### What is saved, and when

`Campaign._record()` puts every message on the roster as it *arrives*, before it is seen: wounds, deaths,
coins and experience. (No gear: nothing is used up for good, `Docs/ROSTER.md`.) In a battle with another player it saves each time
something lasting changed, so killing the game undoes nothing. Against the computer it saves as the
battle is left, as before. Wounds are never written to disk.

### Menus do not stop an online battle

`TabbedMenu._stops_game()` is false for the pause menu, Additional Info and the battle report over one. Pausing the tree
would stop the server for both players. `InputDevice.menu_up` is set instead, and:

- `TabbedMenu` takes every key in `_shortcut_input()`, before the battle's nodes can.
- Whatever *polls* input for the battle (`Input.is_action_pressed()`, `get_axis()`, the mouse's place)
  has to ask `menu_up` first: `CameraRig`, `TileCursor`, `TurnManager`, `UnitAction.hovered_unit()`,
  `UnitInfoPrompt` and `ShotOverlay` do. So must anything new that polls.

## A dedicated server

```bash
godot --headless --path vcom res://Scenes/DedicatedServer.tscn -- --port=27333
```

It is the same `MatchServer` with nobody playing on the machine. Whoever joins first leads: their
`JoinPage` has the **Start Battle** and **Turn Them Away** a host's page has. When the match is over and
both have left (`MatchServer.is_done()`) it opens for the next. A game joins it as it joins a host, by
address. What it does not have yet: more than one match at a time, a list of matches, accounts, or
rosters kept on the server, without which it can tell an impossible squad but not an unearned one.

## Epic's services, later

Two machines find each other by address for now (the user's call, 2026-12-27: "Skip Epic for now. We
will come back to this"). What waits for it:

- `Transport` is the only script that knows how. Epic's relays come to Godot as another
  `MultiplayerPeer`, which is all a `PeerHub` asks for, so nothing above it changes.
- `MatchCode` makes and tidies the six-character codes. Nothing uses it now. The host's page would show
  one in place of the address, and the join page take one.
- `PeerHub` sets ENet's timeouts and lets go of lines ENet's way, each behind a check that the peer is
  ENet's; another kind needs its own there if its defaults do not do.
- Epic counts one Windows login as one player, so both ends of a match cannot be tried on one account.

## Recipes

- **A new action.** An order in `Battle.ORDERS` with an `_order_...()` that checks everything it is sent,
  changes the `Combatant`s and tells everyone; a branch in `Playback.play()` that shows it from the
  message alone; and a `UnitAction` whose confirm calls `controller.carry_out()`. Raise `VERSION`.
- **Something new about a unit.** On `Combatant`, then in `Combatant.facts()` and `take_facts()`; if it changes in
  a battle, in `Battle._standing_of()` and `Unit.settle()` too. Everyone is told it. Raise `VERSION`.
- **Another way a battle pays.** Into the side's `purse` and its `BattleReport`; the client pays the
  roster the difference.
- **Another map.** A plot or a parcel more, in the map set (`Docs/PLOTS.md`): every battle is on one of those. A plot needs
  `SquadStart`s with `side` 0 and `side` 1, `MatchServer.MOST_IN_SQUAD` (6) each, out of each other's sight.

## Probing it

- **Two games on one PC** run from Godot share `user://`, and so rosters: give each its own `APPDATA`. Exported
  ones share only if they are the same copy, whose saves are beside it. From one roster,
  both would save over it.
- **Two processes, headless:** call `Campaign.host_match(chosen)` in one and
  `Campaign.join_match("127.0.0.1", chosen)` in the other, then `Campaign.client.begin()` in the host's
  once `client.names.size()` is 2. The squads have to be hired (`Campaign.create_roster()`, `open_roster()`,
  `hire()`): `StartingRoster.tres`'s characters were never hired, and are refused. Never with `--fixed-fps`: its
  frames run far ahead of the line between the two, which each then gives up on. `Engine.time_scale` speeds
  both up, clocks and all, slow motion included (`SlowMotion` takes its share of whatever it is). With
  `CameraDirector.often` at `ALL` in one and `NEVER` in the other, the two fall as far apart as they can.
- **Whether the two agree:** at each `turn`, compare the server's `battle.board` with the map's
  `grid.board`: every unit's facts, `rules.is_standing(piece)` for each piece, `volume.counts` and each
  chunk's `rows_x`. This is the test that finds a rule run on only one side.
- **A dropped line:** `client._link._hub._peer.close()`, then `_link._hub.poll()`. Set `client._reach` to a
  callable returning null to keep it from coming straight back. A crash is a killed process. The map opened again has
  to start from above, at the usual pace, whatever was lined up or filmed as the line went: look in its first frame,
  since a reaction's shot can be playing in slow motion there a moment later.
- **A slow line:** a `Link` round the one `client._reach` gives, holding each message a while.
- **A bad line** is worth more than a slow one: a UDP proxy between the two, a page of Python, that loses,
  delays and reorders packets, and goes dark for a while. One packet in ten lost, with 60 to 140 ms each
  way, is what found an order arriving a turn late.
- **The server on its own**, with no map and in one process: a `MatchServer` with `Transport.listen()`, and
  `MatchClient`s polled beside it. Joining, leaving and being turned away over and over, malformed packets,
  and orders made of junk all run in seconds this way; compare the state before and after each refusal.
- **A reaction on the player's own turn:** `Campaign._server.battle._move(enemy, path)` on it, after putting a
  squad member on overwatch and the enemy at the start of the path in both the battle and the map. A path with a
  chosen pattern of sight (a glimpse, a gap) is found by trying tiles with
  `LineOfSight.find_shot(watcher, enemy, false)`, the enemy `pinned` on each. `reactions._left`, `_along`, `_open`
  and `_watch.tiles` say the rest, and with `--fixed-fps 60` a window nobody answers is 5 s to the frame.
- **Whether two games keep step:** log each change of `reactions._open` with the time, `_along`, `_left` and
  `_number` in both. The walker's must never shut a window before the other player has chosen, or run out of time;
  after a shot it may shut it a little sooner, having seen the shot played out first. `battle.reaction_seconds` can be set before a battle starts.
- **Every wait has to have an end:** watch for a game whose `TurnManager._playing` and next message have
  stayed the same for some seconds, and print what it is waiting for.
- **Who starts where** is drawn by lot and cannot be seeded: a probe wanting one end runs until it has it.
- `server.turn_seconds` and `patience` (on the server and the client both) can be set before it starts.

## Known gaps

- Joining across the internet needs the host's router to forward the UDP port, until Epic's services
  (`README.md`, "Playing over the internet", has the setup and what to try when it fails). Windows may
  also ask the host to let the game through its firewall.
- Two separate PCs, a real internet connection and the firewall's question have yet to be tried: it has all
  been tested between games on one PC, over lines made slow, lossy or dead.
- One player's roster is taken on trust, short of being impossible: it is a file on their own PC.
- Whoever loses the line with the host gone waits the whole three minutes before the win is theirs,
  unless they forfeit. That goes for a battle lost in its last moments too, if the line went before the
  result came and the host left before it was back.
- A player told the battle anew sees it as it stands: worn, broken and bloodless. Blood, debris and
  dropped gear from before are not sent.
- Closing the game's window mid-battle forfeits at once. Only a crash or a dropped line is waited for.
- A walk with several triggers can take several times 5 seconds: four squad members coming to see it one after
  another, and each firing, start the clock seven times (a squad may have six since 2027-01-01), and more if the walk is lost sight of and seen again.
- The server does not time each window, only the walk: a game altered to answer late could take all the time the
  walk's other triggers would have had, and no more.

## Decided with the user (2026-12-27)

The same stakes as against the AI for both players; three minutes or so to come back, and then a win for
whoever is left; losses saved as they happen; any size of squad against any other, with only the other
player's name shown; who goes first drawn by lot; a plain two-minute turn, shown for its last 30 seconds,
its clock stopped while things play out; reactions as they are, the walk slowed on both screens (and since
2026-12-28 no more than 5 seconds to choose at each trigger, one clock for everyone with a shot, asked again
only if the walk is seen again); everyone visible, until the fog of war (2026-12-28, `Docs/FOG.md`);
opponents in their own colours with a red marker over them (taken out 2027-01-01, the user's: the words under it stay), showing only their stances (all the rest of them
is Additional Info's to show, and is sent, since 2026-12-28); the second squad's starts at the map's north
edge, the ends drawn by lot; Windows only; joining by address until Epic; and no rematch, chat or pings for
now.

## Decided without asking

The same 5 seconds against the computer as against a player; the notice, its words and where it is; the walker
seeing the count too; a window closing any menu over it; whoever let a walk go by not being offered it again when
someone else's shot opens the window anew; and the turn's clock standing still for reactions. From before that:

Both squads can pick up coins, and a win sweeps up the rest; two squads that fall together draw; the
three minutes are for the whole battle, so dropping again and again gains nothing; how the strip and the
words over enemies look; that the game says when the other player has left, so a sudden "Victory" is explained; the
camera starting behind one's own squad, looking down the map from either end; and the last address
joined being remembered.
