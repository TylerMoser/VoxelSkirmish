## A battle, from its first turn to its last: the one place its rules are carried
## out. It keeps the only true state of the fight ([Board], [Combatant],
## [BattleTerrain]), checks every order it is given, rolls every die, plays the
## computer's sides ([EnemyAI]) and tells each player what happened.
##
## It is not on any map. It needs no scene, camera, sound or autoload, so it runs
## the same inside a player's game, for a battle against the computer or one they
## host, and on a server with no screen. Whoever runs it ([MatchServer]) passes on
## the players' [method order]s and the messages it [signal told] them, and calls
## [method tick].
##
## [b]Orders[/b] are dictionaries with a [code]kind[/code] ([constant ORDERS]).
## Each is checked against the rules as if whoever sent it might be cheating or
## behind, and refused with a reason if it does not hold. A shot, strike or
## reaction carries the odds its player was shown and is refused unless they are
## what the battle works out itself, so nothing is ever rolled at odds nobody saw.
## Each says which turn it was given in ([code]turn[/code]), and a reaction which walk
## it is to: one held up on the way, until the other player's turn has come and gone,
## must not be taken for an order of the turn after.
##
## [b]Messages[/b] are dictionaries with a [code]kind[/code] and a
## [code]seq[/code], counted for each player on their own. Each player's game
## plays them out one after another and says as it finishes each
## ([code]played[/code]). The battle itself never waits to be seen, only for the
## next thing to start: the computer's next action, and a player's clock, wait
## until what came before has been played. Every message has how each unit that has
## changed now stands, never the difference ([code]changed[/code]), and everyone is
## told as much of the other side's as of their own, seen or not: in the fog of war
## ([member Board.fog]) it is each player's own game that hides what their side does
## not see ([FogOfWar]). [method _tell] is the one place that decides who is told
## what, and so where a server that trusted nobody would hold it back.
##
## [b]Walks[/b] are told whole as they start, with who may react to it on each tile
## ([ReactionWatch]). If anyone on overwatch will see one, the battle waits for their
## game to say how it went: at which point of the walk they fired ([code]react[/code]),
## or let it pass ([code]pass[/code]), as their game says for them once their
## [constant REACTION_SECONDS] are up, or that the walk is over ([code]played[/code]);
## and as each time to choose starts ([code]choosing[/code]). Each of them is checked,
## and all of it within the time the walk and every choice on it may take, so nobody can
## hold one up. Nothing about it goes by whose turn it is: a unit walking on the turn of
## whoever is watching it is reacted to just the same.
class_name Battle
extends RefCounted

## [param side], a player's, is to be told [param message].
signal told(side: int, message: Dictionary)
## It is over, and everyone has been told.
signal ended

enum Outcome { UNDECIDED, WON, LOST, DRAWN, FORFEITED }

## Every kind of order.
const ORDERS: Array[String] = [
	"move", "shoot", "strike", "throw", "medkit", "reload", "overwatch", "hunker", "end_turn", "react", "pass",
	"choosing", "played",
]
## What each action costs, in actions.
const SHOOT_COST := 1
const STRIKE_COST := 1
const THROW_COST := 1
const MEDKIT_COST := 1
const HUNKER_COST := 1
## Gold a side earns for winning, and for each coin.
const VICTORY_GOLD := 10
const COIN_GOLD := 1
## Experience a unit that is someone's character earns ([method _earn]). As it does
## it: for each shot, reaction or strike that hits an enemy and does not kill,
## whatever defense left of it; for each enemy killed, by whatever means, the hit that
## did it included; and for each item used, a grenade thrown or a medkit, whoever's
## medkit it was, whatever it went on to do. And as
## the battle is decided, for still standing. Docs/ROSTER.md lists every way there is.
const HIT_EXPERIENCE := 1
const KILL_EXPERIENCE := 10
const ITEM_EXPERIENCE := 1
const SURVIVAL_EXPERIENCE := 50
## How long a tile of a walk takes, in seconds, and how much of its pace a walk
## keeps while someone may react to it.
const STEP_SECONDS := 0.2
const SLOW := 0.1
## Seconds a player has to choose at every trigger for a reaction, whoever's turn it
## is and whoever they are up against. Not choosing in time lets it go by. The one
## place it is set: every game is told it by the server ([code]start[/code]).
const REACTION_SECONDS := 5.0
## While [member hurried], how much longer than a walk and each shot at it could
## take someone may be before their reactions to it are over; and how long
## anything else may take to be played before it is no longer waited for.
const WALK_GRACE := 5.0
const SHOT_GRACE := 12.0
const PATIENCE := 20.0
const LOADING_PATIENCE := 60.0
## Seconds of a turn between telling the players how long is left of it.
const CLOCK_TOLD_EVERY := 10.0


## One side of the battle.
class Team:
	var name := ""
	## Whether the computer plays it. Only players are told anything.
	var ai := false
	## What the battle has earned it so far, all told.
	var purse := 0
	var report := BattleReport.new()
	## The number of the last message it was told, and those yet to be played.
	var seq := 0
	var unplayed := {}
	## Seconds since it was last heard from with something yet to play.
	var waited := 0.0
	## The number of the message that last told it everything, which its game has to
	## open the map to play.
	var told_whole := 0
	## What it is told of how the battle ended, once it has.
	var over := {}
	## Whether its player is gone for now.
	var away := false
	## What it was last told of each unit ([method Battle._standing_of]), by id.
	var known := {}
	## What its units have looked with on each tile they have walked to since its game last
	## said it had played everything it was told ([method LineOfSight.Eyes.facts]). A game
	## gone in the middle of a walk never shows the rest of it, and has to be told what the
	## squad saw on the way ([method Battle._tell_state]).
	var looked := []


## A unit on its way along a path.
class Walk:
	var unit: Combatant
	## The tiles it walks through, and where it set off from.
	var path: Array[Vector3i] = []
	var from: Vector3i
	## Which walk of the battle it is, counted from 1.
	var number := 0
	## How far it has got, in tiles: 0 where it set off, 1 on the first of
	## [member path]; and up to which tile what it passes has been dealt with.
	var along := 0.0
	var reached := 0
	## Whoever on overwatch would see it on each tile, by how many along it that
	## tile is: their ids; and who of them have yet to say whether they react.
	var seen := {}
	var watch := ReactionWatch.new()
	## Whoever has let it pass and has seen it ever since, as a set of ids.
	var passed := {}
	## The sides whose word on it is waited for, with the number of the message
	## that told them of it.
	var deciding := {}
	## How long that may take, and has.
	var limit := 0.0
	var waited := 0.0

	func tile(index: int) -> Vector3i:
		return from if index <= 0 else path[mini(index, path.size()) - 1]


var board: Board
var terrain: BattleTerrain
var sides: Array[Team] = []
## Whose turn it is, how many turns have begun, and how long is left of this one.
var turn := -1
var turns := 0
var time_left := 0.0
## Seconds a player's turn may take; 0 for as long as they like.
var turn_seconds := 0.0
## Whether players are held to a reasonable time to play things out and to react,
## as they are with someone waiting for them. A battle against the computer can be
## paused for a week.
var hurried := false
var outcomes: Array[Outcome] = []
## Seconds a player has to choose at every trigger: [constant REACTION_SECONDS], but
## for a probe in a hurry.
var reaction_seconds := REACTION_SECONDS
## The time of day, as a point in it from 0 to 1, for every player's game to show
## the same ([TimeOfDay]). Nothing here reads it.
var hour := 0.0
## The map's scene, for the players' games to open.
var map_path := ""

var _rng := RandomNumberGenerator.new()
## Each unit's part of its side's report, by its id.
var _tallies := {}
var _walk: Walk
var _walks := 0
## The computer's units yet to finish acting this turn, and whether the first of
## them has done anything.
var _waiting: Array[Combatant] = []
var _acted := false
## The side whose order is being carried out, and the number its answer goes by.
var _answering := -1
var _answer := 0
var _clock_running := false
## Whether anyone has died since it was last looked at who is left.
var _someone_fell := false


## A battle fought on [param on], every roll in it following from [param seed].
func _init(on: Board, seed: int) -> void:
	board = on
	_rng.seed = seed
	terrain = BattleTerrain.new(board, _rng)
	hour = _rng.randf()


## Adds a side called [param name], [param ai] for the computer to play, and
## returns its number.
func add_side(name: String, ai := false) -> int:
	var side := Team.new()
	side.name = name
	side.ai = ai
	sides.append(side)
	outcomes.append(Outcome.UNDECIDED)
	return sides.size() - 1


## Has [param unit] fight for side [param side], where it stands.
func add_unit(unit: Combatant, side: int) -> void:
	unit.id = board.combatants.size() + 1
	unit.side = side
	board.combatants.append(unit)
	var tally := BattleReport.Fighter.new()
	tally.display_name = unit.display_name
	tally.color = unit.color
	tally.take_character(unit.who)
	_tallies[unit.id] = tally
	sides[side].report.fighters.append(tally)


## Spawns [param squad] for side [param side], one to each of [param starts], in
## the world, in order.
func add_squad(squad: Array[Character], side: int, starts: PackedVector3Array) -> void:
	for at in mini(squad.size(), starts.size()):
		var unit := Combatant.of(squad[at])
		var tile := board.tile_at(starts[at])
		if not board.is_tile(tile):
			push_warning("Battle: start %d of side %d is not over a tile anyone can stand on." % [at + 1, side])
		unit.position = board.tile_position(tile)
		add_unit(unit, side)


## Starts it with side [param first]'s turn, or whoever's the toss of a coin says.
func start(first := -1) -> void:
	for side in sides:
		for other in sides:
			if other != side:
				side.report.enemies += other.report.fighters.size()
	for side in sides.size():
		_tell_state(side)
	_begin_turn(first if first >= 0 else _rng.randi_range(0, sides.size() - 1))


func is_over() -> bool:
	return outcomes.any(func(outcome: Outcome) -> bool: return outcome != Outcome.UNDECIDED)


## Moves the battle on by [param delta] seconds: ends a walk nobody has a word on
## any more, has the computer act, and runs down a player's clock.
func tick(delta: float) -> void:
	if is_over() or turn < 0 or is_held():
		return
	_lose_patience(delta)
	if _walk != null:
		if _clock_running:
			# However long is spent on reactions, it is not the turn's.
			_clock_running = false
			_tell_clock()
		_wait_for_walk(delta)
		return
	if sides[turn].ai:
		if _everyone_has_played():
			_play_computer()
		return
	if turn_seconds <= 0.0:
		return
	var running := sides[turn].unplayed.is_empty()
	if running != _clock_running:
		_clock_running = running
		_tell_clock()
	if running:
		var before := time_left
		time_left -= delta
		if time_left <= 0.0:
			_next_turn()
		elif floori(before / CLOCK_TOLD_EVERY) != floori(time_left / CLOCK_TOLD_EVERY):
			# Their games count for themselves in between, and may have strayed.
			_tell_clock()


## Carries out [param what] for [param side] and returns nothing, or refuses it and
## returns why. [param what]'s [code]n[/code], if any, comes back as
## [code]answers[/code] in the first message it leads to.
func order(side: int, what: Dictionary) -> String:
	if side < 0 or side >= sides.size() or sides[side].ai:
		return "nobody's order"
	var kind: Variant = what.get("kind")
	if not (kind is String) or not ORDERS.has(kind):
		return "not an order"
	if kind == "played":
		return _on_played(side, what)
	if is_over():
		return "the battle is over"
	if is_held():
		return "someone is away"
	if not (what.get("turn") is int) or what.turn != turns:
		return "it was given in another turn"
	_answering = side
	_answer = what.n if what.get("n") is int else 0
	var refused := _react(side, what) if kind in ["react", "pass", "choosing"] else _act(side, kind, what)
	_answering = -1
	return refused


## [param side]'s player gives the battle up: whoever else is in it wins.
func forfeit(side: int) -> void:
	if is_over():
		return
	if _walk != null:
		_finish_walk()
	var results: Array[Outcome] = []
	for at in sides.size():
		results.append(Outcome.FORFEITED if at == side else Outcome.WON)
	_end(results)


## [param side]'s player has gone: everything stops until [method welcome_back].
func leave(side: int) -> void:
	if sides[side].away:
		return
	sides[side].away = true
	sides[side].unplayed.clear()
	# Nobody is there to react to a walk any more: it is walked.
	if _walk != null and not is_over():
		_walk.deciding.erase(side)
		if _walk.deciding.is_empty():
			_finish_walk()
			_after_action()


## [param side]'s player is there again, their game knowing nothing of the battle:
## they are told how everything stands, and how it ended if it did while they were
## gone.
func welcome_back(side: int) -> void:
	sides[side].away = false
	sides[side].unplayed.clear()
	sides[side].waited = 0.0
	_clock_running = false
	_tell_state(side)
	if _walk != null:
		# It has yet to be reacted to, and whoever may has been held up as well: their
		# time starts again.
		_set_limit()
		_tell(side, _walk_facts())
	if is_over():
		_tell(side, sides[side].over.duplicate())


## Whether everything is stopped, waiting for a player to come back.
func is_held() -> bool:
	return sides.any(func(side: Team) -> bool: return side.away)


# --- Orders ----------------------------------------------------------------


func _act(side: int, kind: String, what: Dictionary) -> String:
	if side != turn or _walk != null:
		return "it is not your turn"
	if kind == "end_turn":
		_next_turn()
		return ""
	var unit := _unit_of(side, what.get("unit"))
	if unit == null:
		return "no such unit"
	var refused := ""
	match kind:
		"move":
			refused = _order_move(unit, what.get("path"))
		"shoot":
			refused = _order_shot(unit, what.get("target"), what.get("chance"))
		"strike":
			refused = _order_strike(unit, what.get("target"), what.get("chance"))
		"throw":
			refused = _order_throw(unit, what.get("tile"))
		"medkit":
			refused = _order_medkit(unit, what.get("target"), what.get("from"))
		"reload":
			refused = _order_reload(unit)
		"overwatch":
			refused = _order_overwatch(unit)
		"hunker":
			refused = _order_hunker(unit)
	if refused.is_empty():
		_after_action()
	return refused


## Walks [param unit] along [param tiles], round everyone its side sees. Someone it
## does not see, in the fog of war, may be standing in the way all the same: it stops
## short of them, charged as a walk that long, in whole actions, and by then sees them. It
## always gets a tile at least ([method LineOfSight.sees_tile]).
func _order_move(unit: Combatant, tiles: Variant) -> String:
	if not (tiles is Array) or tiles.is_empty() or tiles.size() > unit.move_range * unit.actions:
		return "too far"
	var path: Array[Vector3i] = []
	var blocked := LineOfSight.new(board).known_obstacles(unit)
	var occupied := board.occupied_tiles(unit)
	var at := board.tile_at(unit.position)
	var stopped := false
	for tile: Variant in tiles:
		if not (tile is Vector3i) or blocked.has(tile) or not board.steps_to(at, tile):
			return "no way through"
		stopped = stopped or occupied.has(tile)
		if not stopped:
			path.append(tile)
		at = tile
	if path.is_empty():
		return "someone is in the way"
	_move(unit, path)
	return ""


func _order_shot(unit: Combatant, at: Variant, chance: Variant) -> String:
	var target := _enemy_of(unit, at)
	if target == null or unit.actions < SHOOT_COST or not unit.carries(Item.GUN) or not unit.can_fire():
		return "no shot"
	var shot: Variant = LineOfSight.new(board).find_shot(unit, target)
	if shot == null:
		return "no line of sight"
	var estimate := HitChance.for_shot(unit, shot)
	if not (chance is int) or estimate.chance != chance:
		return "the odds have changed"
	_shoot(unit, shot, estimate)
	return ""


func _order_strike(unit: Combatant, at: Variant, chance: Variant) -> String:
	var target := _enemy_of(unit, at)
	if target == null or unit.actions < STRIKE_COST or unit.melee_weapon == null or not _next_to(unit, target):
		return "out of reach"
	if not LineOfSight.new(board).is_revealed(target, unit.side):
		return "out of sight"
	var estimate := HitChance.for_strike(unit, target)
	if not (chance is int) or estimate.chance != chance:
		return "the odds have changed"
	unit.actions -= STRIKE_COST
	var damage: Variant = null
	if HitChance.roll(estimate.chance, _rng):
		damage = _land(unit, target, unit.melee_weapon.damage + unit.strength)
	_tell_all({"kind": "strike", "unit": unit.id, "target": target.id, "damage": damage})
	return ""


func _order_throw(unit: Combatant, at: Variant) -> String:
	var grenade := unit.grenade
	if grenade == null or unit.actions < THROW_COST:
		return "no grenade"
	var from := board.tile_at(unit.position)
	if not (at is Vector3i) or not Throwing.is_in_range(from, at) or not board.is_tile(at):
		return "out of reach"
	var throwing := Throwing.new(board)
	var throw := throwing.plan(from, at)
	if not throw.is_clear():
		return "something is in the way"
	unit.actions -= THROW_COST
	unit.use_up(grenade)
	_tally(unit).used_up.append(grenade)
	_earn(unit, ITEM_EXPERIENCE)
	var landed := []
	for caught in throwing.caught(throw.target, grenade.blast_size):
		landed.append([caught.id, _hit(unit, caught, grenade.damage)])
	var cells := Throwing.blast_cells(throw.target, grenade.blast_size)
	var toll := terrain.blast(throw.points, throw.end, cells, grenade.environment_damage)
	_drop_stranded()
	_tell_all({
		"kind": "throw", "unit": unit.id, "tile": at, "grenade": Combatant.path_of(grenade), "caught": landed,
		"toll": toll.facts(),
	})
	return ""


func _order_medkit(unit: Combatant, at: Variant, lent_by: Variant) -> String:
	var target := _unit_of(unit.side, at)
	var from := _unit_of(unit.side, lent_by)
	if target == null or from == null or unit.actions < MEDKIT_COST or not target.is_wounded():
		return "nobody to heal"
	if (target != unit and not _next_to(unit, target)) or (from != unit and not _next_to(unit, from)):
		return "out of reach"
	# Its own first, before anyone else's.
	if from.medkits.is_empty() or (from != unit and not unit.medkits.is_empty()):
		return "no medkit"
	unit.actions -= MEDKIT_COST
	var kit: Medkit = from.medkits.pop_front()
	var gained := target.heal(kit.heal)
	_earn(unit, ITEM_EXPERIENCE)
	_tell_all({
		"kind": "heal", "unit": unit.id, "target": target.id, "from": from.id, "kit": Combatant.path_of(kit),
		"gained": gained,
	})
	return ""


func _order_reload(unit: Combatant) -> String:
	if not unit.can_reload() or unit.actions < unit.reload_cost():
		return "nothing to reload"
	_reload(unit)
	return ""


func _order_overwatch(unit: Combatant) -> String:
	if unit.actions <= 0 or not unit.reaction_available or unit.overwatching:
		return "no reaction to hold"
	if not unit.carries(Item.GUN) or not unit.can_fire():
		return "nothing to fire"
	unit.actions = 0
	unit.overwatching = true
	_tell_all({"kind": "overwatch", "unit": unit.id})
	return ""


func _order_hunker(unit: Combatant) -> String:
	if unit.actions < HUNKER_COST or unit.hunkered:
		return "nothing to do"
	if LineOfSight.new(board).cover_at(board.tile_at(unit.position)).is_empty():
		return "no cover"
	unit.actions -= HUNKER_COST
	unit.hunkered = true
	_tell_all({"kind": "hunker", "unit": unit.id})
	return ""


## The living unit of [param side]'s called [param id], or null.
func _unit_of(side: int, id: Variant) -> Combatant:
	var unit := board.combatant(id) if id is int else null
	return unit if unit != null and unit.side == side else null


## The living enemy of [param unit]'s called [param id], or null.
func _enemy_of(unit: Combatant, id: Variant) -> Combatant:
	var other := board.combatant(id) if id is int else null
	return other if other != null and other.side != unit.side else null


func _next_to(unit: Combatant, other: Combatant) -> bool:
	return Tactics.is_next_to(board.tile_at(unit.position), board.tile_at(other.position))


# --- What units do ---------------------------------------------------------


func _shoot(unit: Combatant, shot: LineOfSight.Shot, estimate: HitChance.Estimate) -> void:
	unit.actions -= SHOOT_COST
	_fire(unit, shot, estimate, {})


## [param unit] fires: the roll, where the round goes, whom it hurts and what it
## breaks. [param more] goes in the message, as for a reaction.
func _fire(unit: Combatant, shot: LineOfSight.Shot, estimate: HitChance.Estimate, more: Dictionary) -> void:
	if shot.stepped_out:
		terrain.pass_through(board.tile_at(unit.position), shot.from)
		_take_coins(unit, shot.from)
	if unit.has_magazine():
		unit.rounds -= 1
	var hit := HitChance.roll(estimate.chance, _rng)
	var path := Ballistics.new(board, _rng).path_for(unit, shot, hit)
	var damage := _land(unit, shot.target, unit.weapon.damage) if hit else 0
	var toll := terrain.shoot(path, unit.weapon.environment_damage)
	_drop_stranded()
	var message := {
		"kind": "shot", "unit": unit.id, "shot": shot.facts(), "hit": hit, "damage": damage, "path": path.facts(),
		"toll": toll.facts(), "chance": estimate.chance,
	}
	message.merge(more)
	_tell_all(message)


func _reload(unit: Combatant) -> void:
	unit.actions -= unit.reload_cost()
	unit.rounds = unit.magazine_size()
	_tell_all({"kind": "reload", "unit": unit.id})


## A shot or a strike that hit, and what [param from] earns for it: a kill's
## experience is the whole of it ([method _hit]). Returns what the hit was worth.
func _land(from: Combatant, target: Combatant, amount: int) -> int:
	var taken := _hit(from, target, amount)
	if target.is_alive():
		_earn(from, HIT_EXPERIENCE)
	return taken


## Every hit, whoever's and whatever with. Returns what it was worth, defense off,
## which may be more than [param target] had left to lose.
func _hit(from: Combatant, target: Combatant, amount: int) -> int:
	var before := target.health
	var taken := target.take_damage(amount)
	var lost := before - target.health
	_tally(target).damage_taken += lost
	if target.side != from.side:
		_tally(from).damage_dealt += lost
	if not target.is_alive():
		_someone_fell = true
		_tally(target).killed = true
		_tally(target).left_gear = target.who != null and not target.equipment.is_empty()
		if target.side != from.side:
			_tally(from).kills += 1
			_earn(from, KILL_EXPERIENCE)
	return taken


## Notes [param amount] of experience for [param unit], if it is anyone's character.
## Everyone is told what it has earned so far ([method _standing_of]), and its
## roster is given it from that, at once, whatever comes of the battle.
func _earn(unit: Combatant, amount: int) -> void:
	if unit.who != null:
		_tally(unit).earn(amount)


func _tally(unit: Combatant) -> BattleReport.Fighter:
	return _tallies[unit.id]


## Drops everyone left standing on nothing to the ground below, but whoever is on
## their way somewhere, who gets there first. Falling is moving: it stands a
## hunkered unit up. Whoever is under a falling coin takes it.
func _drop_stranded() -> void:
	for unit in board.combatants:
		if not unit.is_alive() or (_walk != null and unit == _walk.unit):
			continue
		var tile := board.tile_at(unit.position)
		if not board.is_solid(tile + Vector3i.DOWN):
			var landing: Variant = board.tile_under(tile)
			if landing == null:
				continue
			tile = landing
			unit.hunkered = false
			unit.position = board.tile_position(tile)
		_take_coins(unit, tile)


## Pays [param unit]'s side for every coin on [param tile], if a player's: the
## computer passes coins by.
func _take_coins(unit: Combatant, tile: Vector3i) -> void:
	if not sides[unit.side].ai:
		_pay_for(unit.side, terrain.take_coins(tile))


func _pay_for(side: int, coins: int) -> void:
	sides[side].purse += coins * COIN_GOLD
	sides[side].report.coin_gold += coins * COIN_GOLD


# --- Walking, and reacting to it -------------------------------------------


func _move(unit: Combatant, path: Array[Vector3i]) -> void:
	unit.actions -= maxi(ceili(float(path.size()) / unit.move_range), 1)
	if path.is_empty():
		return
	unit.hunkered = false
	_walk = Walk.new()
	_walks += 1
	_walk.number = _walks
	_walk.unit = unit
	_walk.path = path
	_walk.from = board.tile_at(unit.position)
	_find_watchers()
	_set_limit()
	_tell_all(_walk_facts())
	for id: int in _walk.watch.still_to_come(0):
		var side := board.combatant(id).side
		if not sides[side].away:
			_walk.deciding[side] = sides[side].seq
	if _walk.deciding.is_empty():
		_finish_walk()


## What the players are told of the walk as it starts, or as one of them is back in the
## middle of it: every tile of it, the one it set off from first, how many of them it
## has done, and who may yet react to it on which.
func _walk_facts() -> Dictionary:
	return {
		"kind": "walk", "unit": _walk.unit.id, "from": _walk.from, "path": _walk.path, "along": _walk.reached,
		"watch": _walk.watch.tiles, "number": _walk.number,
	}


## Gives whoever is watching the walk the time that what is left of it could take them,
## from now: every tile, all the time to choose at every trigger, and [param more].
func _set_limit(more := 0.0) -> void:
	_walk.limit = (
		_walk.waited + (_walk.path.size() - _walk.reached) * STEP_SECONDS
		+ _walk.watch.triggers(_walk.reached) * reaction_seconds + WALK_GRACE + more
	)


## Works out who on overwatch would see the walk on each tile left of it, the one
## it is on included, and so who may react there: all but those who have let it pass
## and see it still. They have to see it where it stands: it is on the move, not
## leaning out of anything.
func _find_watchers() -> void:
	_walk.seen.clear()
	var line_of_sight := LineOfSight.new(board)
	for unit in board.combatants:
		if not _could_react(unit):
			continue
		for at in range(_walk.reached, _walk.path.size() + 1):
			_walk.unit.pinned = board.tile_position(_walk.tile(at))
			if line_of_sight.find_shot(unit, _walk.unit, false) != null:
				var seen_by: Array = _walk.seen.get_or_add(at, [])
				seen_by.append(unit.id)
	_walk.unit.pinned = null
	_walk.watch = ReactionWatch.new(_walk.seen, _walk.path.size())
	_walk.watch.let_pass(_walk.reached, _walk.passed.keys())


func _could_react(unit: Combatant) -> bool:
	return (
		unit.is_alive() and unit.side != _walk.unit.side and not sides[unit.side].ai
		and unit.overwatching and unit.reaction_available and unit.can_fire()
	)


## A player's word on a walk their units are watching: one of them fires at it
## where it has got to, or all who may there let it pass, for as long as they go on
## seeing it.
func _react(side: int, what: Dictionary) -> String:
	if _walk == null or not (what.get("walk") is int) or _walk.deciding.get(side, -1) != what.walk:
		return "nothing to react to"
	if what.kind == "choosing":
		return _pass_on_choosing(side, what.get("trigger"), what.get("shots"))
	var along: Variant = what.get("along")
	if not (along is float) or not is_finite(along):
		return "nowhere"
	# Never back to somewhere it has been.
	var at := clampf(along, _walk.along, _walk.path.size())
	var index := floori(at + 0.5)
	var waiting := _walk.watch.waiting(index).filter(func(id: int) -> bool: return board.combatant(id).side == side)
	if what.kind == "pass":
		if waiting.is_empty():
			return "nobody to let it pass"
		_walk.along = at
		_walk_to(index)
		for id: int in waiting:
			_walk.passed[id] = true
		_walk.watch.let_pass(index, waiting)
		_set_limit()
		_tell_all({"kind": "pace", "watch": _walk.watch.tiles})
		return ""

	var watcher := _unit_of(side, what.get("unit"))
	if watcher == null or not _could_react(watcher) or not waiting.has(watcher.id):
		return "no reaction"
	var mover := _walk.unit
	mover.pinned = board.tile_position(_walk.tile(index))
	var shot: Variant = LineOfSight.new(board).find_shot(watcher, mover, false)
	mover.pinned = null
	if shot == null:
		return "no line of sight"
	var estimate := HitChance.for_shot(watcher, shot, true)
	if not (what.get("chance") is int) or estimate.chance != what.chance:
		return "the odds have changed"

	_walk.along = at
	_walk_to(index)
	# Shot at where it is, between two tiles.
	var behind := floori(at)
	mover.position = board.tile_position(_walk.tile(behind)).lerp(
		board.tile_position(_walk.tile(behind + 1)), at - behind)
	watcher.reaction_available = false
	watcher.overwatching = false
	_fire(watcher, shot, estimate, {"along": at})
	if not mover.is_alive():
		_finish_walk()
		_after_action()
		return ""
	mover.position = board.tile_position(_walk.tile(index))
	# Who sees it now: whoever fired has done, and cover may have been shot away.
	_find_watchers()
	_set_limit(SHOT_GRACE)
	_tell_all({"kind": "pace", "watch": _walk.watch.tiles})
	return ""


## [param side]'s game says that its player's time to choose has started: whoever is
## walking is told, to count the same seconds. It changes nothing, and is nothing to
## play out, so it has no [code]seq[/code].
func _pass_on_choosing(side: int, trigger: Variant, shots: Variant) -> String:
	if not (trigger is int) or not (shots is int):
		return "nothing to choose"
	for other in sides.size():
		if other != side and not sides[other].ai and not sides[other].away:
			told.emit(other, {"kind": "choosing", "window": [_walk.number, trigger, shots]})
	return ""


## Brings the walk on to its [param index]th tile: through any window on the way,
## over any coins. Whoever let it pass and no longer sees it may react if they see it
## again.
func _walk_to(index: int) -> void:
	while _walk.reached < index:
		var before := _walk.tile(_walk.reached)
		_walk.reached += 1
		var tile := _walk.tile(_walk.reached)
		_walk.unit.position = board.tile_position(tile)
		if not sides[_walk.unit.side].ai:
			sides[_walk.unit.side].looked.append(LineOfSight.new(board).eyes_of(_walk.unit).facts())
		terrain.pass_through(before, tile)
		_take_coins(_walk.unit, tile)
		for id: int in _walk.passed.keys():
			if not (_walk.seen.get(_walk.reached, []) as Array).has(id):
				_walk.passed.erase(id)


## Ends a walk whose watchers have had all the time it could take them to say what
## they make of it, counted from when they had seen everything before it.
func _wait_for_walk(delta: float) -> void:
	if not hurried:
		return
	for side: int in _walk.deciding:
		for seq: int in sides[side].unplayed:
			if seq < _walk.deciding[side]:
				return
	_walk.waited += delta
	if _walk.waited >= _walk.limit:
		_finish_walk()
		_after_action()


## Walks what is left of the walk, and says it is over.
func _finish_walk() -> void:
	var unit := _walk.unit
	if unit.is_alive():
		_walk_to(_walk.path.size())
	_walk = null
	# The ground may have gone from where it was going.
	_drop_stranded()
	_tell_all({"kind": "walked", "unit": unit.id})


# --- Turns -----------------------------------------------------------------


func _begin_turn(side: int) -> void:
	turn = side
	turns += 1
	time_left = turn_seconds
	_clock_running = false
	sides[side].report.turns += 1
	_waiting.clear()
	_acted = false
	for unit in board.combatants:
		if unit.side == side and unit.is_alive():
			unit.start_turn()
			if sides[side].ai:
				_waiting.append(unit)
	_tell_all({"kind": "turn", "side": side, "number": turns, "coins": terrain.coin_list()})


func _next_turn() -> void:
	for step in range(1, sides.size() + 1):
		var next := (turn + step) % sides.size()
		if board.combatants.any(func(unit: Combatant) -> bool: return unit.side == next and unit.is_alive()):
			_begin_turn(next)
			return


## Once an action is over: ends the battle if it decided it, or the turn if a
## player's side has no action left.
func _after_action() -> void:
	if _walk != null or is_over():
		return
	if _someone_fell:
		_someone_fell = false
		_decide()
		if is_over():
			return
	if sides[turn].ai:
		return
	for unit in board.combatants:
		if unit.side == turn and unit.is_alive() and unit.actions > 0:
			return
	_next_turn()


## Has the computer's next unit take its next action: one at a time, each played
## out by everyone before the next is chosen.
func _play_computer() -> void:
	while not _waiting.is_empty():
		var unit := _waiting[0]
		var action: AIAction = null
		if unit.is_alive() and unit.actions > 0 and unit.ai != null:
			action = unit.ai.choose_action(Tactics.new(unit, board, _foes_of(unit)))
		if action == null or action.kind == AIAction.Kind.END_TURN:
			var idle := not _acted and unit.is_alive() and unit.ai != null
			_waiting.pop_front()
			_acted = false
			if idle:
				_tell_all({"kind": "idle", "unit": unit.id})
				return
			continue
		_acted = true
		match action.kind:
			AIAction.Kind.MOVE:
				# Cut to what it can pay for. One going nowhere still pays, so its
				# turn always runs out.
				_move(unit, action.path.slice(0, unit.actions * unit.move_range))
				if action.path.is_empty():
					continue
			AIAction.Kind.SHOOT:
				_shoot(unit, action.shot, action.estimate)
			AIAction.Kind.RELOAD:
				_reload(unit)
		_after_action()
		return
	_next_turn()


func _foes_of(unit: Combatant) -> Array[Combatant]:
	var foes: Array[Combatant] = []
	for other in board.combatants:
		if other.is_alive() and other.side != unit.side:
			foes.append(other)
	return foes


## Ends the battle if no more than one side is left standing. With none, whoever
## fought the computer has beaten it, and two players have beaten each other.
func _decide() -> void:
	var standing := {}
	for unit in board.combatants:
		if unit.is_alive():
			standing[unit.side] = true
	if standing.size() > 1:
		return
	var computer := sides.any(func(side: Team) -> bool: return side.ai)
	var results: Array[Outcome] = []
	for side in sides.size():
		if not standing.is_empty():
			results.append(Outcome.WON if standing.has(side) else Outcome.LOST)
		elif computer:
			results.append(Outcome.LOST if sides[side].ai else Outcome.WON)
		else:
			results.append(Outcome.DRAWN)
	_end(results)


## Pays out and tells everyone how it went. Whoever is left of a side that did not
## give up earns the experience for it and the gold their skills find; a win earns the
## victory's gold and every coin still on the map.
func _end(results: Array[Outcome]) -> void:
	outcomes = results
	var gave_up := range(sides.size()).filter(func(side: int) -> bool: return results[side] == Outcome.FORFEITED)
	for side in sides.size():
		var result := results[side]
		var report := sides[side].report
		var found := {}
		for unit in board.combatants:
			if unit.side != side:
				report.enemies_killed += 0 if unit.is_alive() else 1
				continue
			_tally(unit).health = unit.health
			_tally(unit).max_health = unit.max_health
			if result == Outcome.FORFEITED or unit.who == null or not unit.is_alive():
				continue
			_earn(unit, SURVIVAL_EXPERIENCE)
			var gold := unit.who.combat_gold()
			if gold > 0:
				found[unit.id] = gold
				report.skill_gold += gold
				sides[side].purse += gold
		var swept := []
		if result == Outcome.WON:
			swept = terrain.coin_list()
			_pay_for(side, swept.size())
			report.victory_gold = VICTORY_GOLD
			sides[side].purse += VICTORY_GOLD
		sides[side].over = {
			"kind": "over", "outcome": result, "swept": swept, "found": found,
			"report": report.facts(), "gave_up": gave_up,
		}
		_tell(side, sides[side].over.duplicate())
	ended.emit()


# --- Telling the players ---------------------------------------------------


## Notes that [param side]'s game has played what it says it has. A walk its units
## were watching is over once it has seen the end of it.
func _on_played(side: int, what: Dictionary) -> String:
	var seq: Variant = what.get("seq")
	if not (seq is int):
		return "played nothing"
	sides[side].unplayed.erase(seq)
	sides[side].waited = 0.0
	if sides[side].unplayed.is_empty():
		sides[side].looked.clear()
	if _walk != null and _walk.deciding.get(side, -1) == seq:
		_walk.deciding.erase(side)
		if _walk.deciding.is_empty():
			_finish_walk()
			_after_action()
	return ""


func _everyone_has_played() -> bool:
	return sides.all(func(side: Team) -> bool: return side.unplayed.is_empty())


## Stops waiting for a player who has been too long playing something out. A walk
## they have a word on has its own limit ([method _wait_for_walk]).
func _lose_patience(delta: float) -> void:
	if not hurried:
		return
	for side in sides.size():
		var player := sides[side]
		player.waited = 0.0 if player.unplayed.is_empty() else player.waited + delta
		var most := LOADING_PATIENCE if player.unplayed.has(player.told_whole) else PATIENCE
		if player.waited < most:
			continue
		player.waited = 0.0
		for seq: int in player.unplayed.keys():
			if _walk == null or not _walk.deciding.has(side) or seq < _walk.deciding[side]:
				player.unplayed.erase(seq)


## Tells every player [param message].
func _tell_all(message: Dictionary) -> void:
	for side in sides.size():
		_tell(side, message.duplicate())


## Tells [param side]'s player [param message], with how every unit stands that has
## changed since they were last told anything, whoever's it is. Everything a player is
## told comes through here, or [method _tell_state].
func _tell(side: int, message: Dictionary) -> void:
	var to := sides[side]
	if to.ai or to.away:
		return
	var changed := {}
	for unit in board.combatants:
		var standing := _standing_of(unit)
		if to.known.get(unit.id) != standing:
			to.known[unit.id] = standing
			changed[unit.id] = standing
	message["changed"] = changed
	message["purse"] = to.purse
	if side == _answering and _answer != 0:
		message["answers"] = _answer
		_answer = 0
	_send(side, message)


func _send(side: int, message: Dictionary) -> void:
	var to := sides[side]
	to.seq += 1
	message["seq"] = to.seq
	to.unplayed[to.seq] = true
	told.emit(side, message)


## What of [param unit] changes in a battle, as it now is.
func _standing_of(unit: Combatant) -> Dictionary:
	var tally := _tally(unit)
	return {
		"position": unit.position, "health": unit.health, "hunkered": unit.hunkered,
		"overwatching": unit.overwatching, "actions": unit.actions, "rounds": unit.rounds,
		"reaction": unit.reaction_available, "medkits": unit.medkits.size(),
		"equipment": unit.equipment.map(Combatant.path_of),
		"tally": [tally.damage_taken, tally.damage_dealt, tally.kills], "experience": tally.experience,
	}


## Tells [param side]'s player everything, as the battle starts or as they come back
## to it.
func _tell_state(side: int) -> void:
	var to := sides[side]
	if to.ai or to.away:
		return
	var units := []
	var fallen := []
	for unit in board.combatants:
		to.known[unit.id] = _standing_of(unit)
		if unit.is_alive():
			var facts := unit.facts(unit.side == side)
			facts.merge(to.known[unit.id])
			units.append(facts)
		elif unit.side == side:
			fallen.append(unit.character)
	_send(side, {
		"kind": "start", "map": map_path, "side": side, "hour": hour, "units": units, "fallen": fallen,
		"sides": sides.map(func(each: Team) -> Dictionary: return {"name": each.name, "ai": each.ai}),
		"coins": terrain.coin_list(), "gone": terrain.gone, "remains": board.volume.remains(),
		"purse": to.purse, "turn": turn, "number": turns, "time_left": time_left, "turn_seconds": turn_seconds,
		"reaction_seconds": reaction_seconds, "fog": board.fog, "looked": to.looked,
	})
	to.told_whole = to.seq


## Tells every player how long is left of this turn and whether it is running out,
## for their games to count down themselves. It is nothing to play out, so it has
## no [code]seq[/code].
func _tell_clock() -> void:
	for side in sides.size():
		if not sides[side].ai and not sides[side].away:
			told.emit(side, {"kind": "clock", "side": turn, "left": time_left, "running": _clock_running})
