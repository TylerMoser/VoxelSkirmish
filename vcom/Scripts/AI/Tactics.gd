## What a computer-controlled unit can find out about the fight, for an
## [EnemyAI] to choose its next action with: who it is up against, which of
## them are next to it, the shots it has and their odds, and the way to the
## nearest of them.
##
## These are the building blocks every kind of enemy shares. Where a query is
## really a candidate action it answers with a ready-made [AIAction], so an AI
## reads as a list of priorities. A new one is made for every decision, so it
## always sees the board as it stands.
class_name Tactics
extends RefCounted

## How many steps a search for the way to a foe looks ahead: enough to cross
## any map.
const SEARCH_STEPS := 200

## The unit deciding.
var unit: Combatant
## The living units it is fighting.
var foes: Array[Combatant] = []

var _board: Board
var _line_of_sight: LineOfSight
var _tile: Vector3i
## Everywhere the unit can walk, found the first time it is needed.
var _reach: Board.Reach


func _init(deciding: Combatant, board: Board, against: Array[Combatant]) -> void:
	unit = deciding
	_board = board
	_line_of_sight = LineOfSight.new(board)
	_tile = board.tile_at(deciding.position)
	for foe in against:
		if foe.is_up():
			foes.append(foe)


## Whether units on [param a] and [param b] stand next to each other: one tile
## apart across the ground in any of the eight directions, and no more than a
## level up or down.
static func is_next_to(a: Vector3i, b: Vector3i) -> bool:
	var across := maxi(absi(a.x - b.x), absi(a.z - b.z))
	return across == 1 and absi(a.y - b.y) <= 1


## The foes standing next to the unit.
func adjacent_foes() -> Array[Combatant]:
	var adjacent: Array[Combatant] = []
	for foe in foes:
		if is_next_to(_tile, _board.tile_at(foe.position)):
			adjacent.append(foe)
	return adjacent


## Every shot the unit has at [param targets], each as an action with its
## odds, nearest target first. None with its magazine empty
## ([method Combatant.can_fire]) or without the actions its gun's shot takes.
func shots_at(targets: Array[Combatant]) -> Array[AIAction]:
	var shots: Array[AIAction] = []
	if not unit.can_fire() or unit.actions < unit.shoot_cost():
		return shots
	for shot in _line_of_sight.find_shots(unit, targets):
		shots.append(AIAction.shoot(shot, HitChance.for_shot(_line_of_sight, unit, shot)))
	return shots


## The shot with the best odds at any of [param targets], or null if the unit
## has none with any chance of landing: a target may be shot at from any distance,
## and from far enough off there is none left. Even odds go to the nearer target.
func best_shot(targets: Array[Combatant]) -> Variant:
	var best: AIAction = null
	for option in shots_at(targets):
		if option.estimate.chance > (0 if best == null else best.estimate.chance):
			best = option
	return best


## A reload, if the unit's magazine is short of full and it has the actions
## its gun's reload costs; null otherwise. [param only_when_empty] asks for
## one only once there is nothing left to fire.
func reload(only_when_empty := false) -> Variant:
	if not unit.can_reload() or unit.actions < unit.reload_cost():
		return null
	if only_when_empty and unit.can_fire():
		return null
	return AIAction.reload_gun()


## A move of up to [param max_steps] tiles along the shortest way to the
## nearest foe, stopping next to them if they are that close, and never on anybody lying in the way. If no foe can
## be walked to at all, it gets as near to one as the ground allows. Null if
## the unit cannot get any closer.
func advance(max_steps: int) -> Variant:
	var path := path_to_nearest_foe()
	if path.is_empty() and adjacent_foes().is_empty():
		path = _path_closer_as_the_crow_flies(max_steps)
	path = path.slice(0, max_steps)
	while not path.is_empty() and not _reachable().can_stop(path.back()):
		path.pop_back()
	return AIAction.move(path) if not path.is_empty() else null


## The shortest walk to a tile next to the nearest foe, nearest counted in
## steps rather than as the crow flies. Empty if the unit is already next to
## a foe, or cannot walk to any of them.
func path_to_nearest_foe() -> Array[Vector3i]:
	var reach := _reachable()
	var goal: Variant = null
	for foe in foes:
		for tile in _tiles_next_to(_board.tile_at(foe.position)):
			if not reach.can_stop(tile):
				continue
			if goal == null or reach.steps[tile] < reach.steps[goal]:
				goal = tile
	if goal == null:
		return []
	return reach.path_to(goal)


## The walk, of at most [param max_steps] tiles, to wherever is nearest a foe
## as the crow flies. For when no foe can be walked to. Empty if nowhere in
## reach is any nearer than where the unit stands.
func _path_closer_as_the_crow_flies(max_steps: int) -> Array[Vector3i]:
	var reach := _reachable()
	var best := _tile
	var best_distance := _distance_to_nearest_foe(_tile)
	for tile: Vector3i in reach.steps:
		if reach.steps[tile] > max_steps or not reach.can_stop(tile):
			continue
		var distance := _distance_to_nearest_foe(tile)
		if distance < best_distance:
			best = tile
			best_distance = distance
	return reach.path_to(best)


func _distance_to_nearest_foe(tile: Vector3i) -> float:
	var nearest := INF
	for foe in foes:
		var foe_tile := _board.tile_at(foe.position)
		nearest = minf(nearest, Vector2(tile.x - foe_tile.x, tile.z - foe_tile.z).length())
	return nearest


## Everywhere the unit can walk to, around the other units in the way, and over those who are down.
func _reachable() -> Board.Reach:
	if _reach == null:
		_reach = _board.find_reachable(
			_tile, SEARCH_STEPS, _board.standing_tiles(unit), _board.body_tiles(unit))
	return _reach


## The tiles a unit would be next to one on [param center] from, whether or
## not anyone can stand there.
static func _tiles_next_to(center: Vector3i) -> Array[Vector3i]:
	var tiles: Array[Vector3i] = []
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			if dx == 0 and dz == 0:
				continue
			for dy in [-1, 0, 1]:
				tiles.append(center + Vector3i(dx, dy, dz))
	return tiles
