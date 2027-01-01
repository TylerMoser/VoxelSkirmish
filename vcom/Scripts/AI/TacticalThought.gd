## What a unit with a [TacticalAI] does next, being worked out.
##
## It plans the rest of its turn, as far as that can be told beforehand, and does the first thing in the plan. There are two
## kinds of plan, and it takes the best of either:
##
## - walk to some tile, or stay, and do there whatever there are actions left for;
## - do something from here first, and then walk to some tile and settle down there.
##
## What a plan is worth is what its tile is, by every [AIConsideration] there is, and what is done from it, by the
## [AIBehavior]s: at most one thing of each, and of all the ways of spending the actions there are, the best. Doing
## something, moving and doing something else comes of its thinking again each time.
##
## It is done a step at a time: looking round for those nobody sees, how far off everybody is, a glance at every tile in
## reach, a proper look at the most promising ([member TacticalAI.breadth]), and the choice. Everybody is only imagined anywhere for as long as a
## step takes, so the battle may be left alone in between.
class_name TacticalThought
extends AIThought

## How many tiles are looked round at, and glanced at, in a step.
const LOOKS := 60
const GLANCES := 30
## What an action costs, and a step of a walk, so that neither is taken for nothing.
const ACTION_COST := 0.15
const STEP_COST := 0.02


## A place it could end up, looked at properly.
class Place:
	var tile: Vector3i
	## The actions left once it is there, and what being there is worth.
	var left := 0
	var worth := 0.0
	## The best that can be done there with each number of actions, and for settling down only; and what it
	## begins with, for the tile it is on already.
	var whole: Array[Plan] = []
	var settling: Array[Plan] = []


## Some of the things to be done in one place, and what they are worth together.
class Plan:
	var worth := 0.0
	## What is done first, and its [member AIBehavior.order].
	var action: AIAction
	var order := 1 << 30

	## This and [param option], of [param behavior]'s, as well.
	func with(option: AIOption, behavior: AIBehavior) -> Plan:
		var more := Plan.new()
		more.worth = worth + option.worth - option.cost * ACTION_COST
		var first := behavior.order < order
		more.action = option.action if first else action
		more.order = behavior.order if first else order
		return more


var _tactics: Tactics
var _repertoire: Repertoire
var _breadth := 0
## What is left to do, each a step of it: one of its own methods with what it is for.
var _steps: Array[Callable] = []
## Every tile in reach that it can stop on, and what each is worth at a glance.
var _tiles: Array[Vector3i] = []
var _glances := {}
var _places: Array[Place] = []


func _init(tactics: Tactics, repertoire: Repertoire, breadth: int) -> void:
	super()
	_tactics = tactics
	_repertoire = repertoire
	_breadth = breadth
	if not tactics.intel.sees_anyone():
		# They have to be found, which goes by what has been looked at.
		var eyes := tactics.sight.eyes_of(tactics.unit)
		var ground := tactics.board.tiles()
		for from in range(0, ground.size(), LOOKS):
			_steps.append(_look_round.bind(eyes, ground.slice(from, from + LOOKS)))
	_steps.append(_guess_and_glance)


func is_done() -> bool:
	return _steps.is_empty()


func go_on(usec: int) -> void:
	var until := Time.get_ticks_usec() + usec
	while not _steps.is_empty():
		var step: Callable = _steps.pop_front()
		_tactics.imagine()
		step.call()
		_tactics.come_to()
		if Time.get_ticks_usec() >= until:
			return


func _look_round(eyes: LineOfSight.Eyes, tiles: Array[Vector3i]) -> void:
	_tactics.intel.look_over(eyes, tiles)


## Settles where everybody is taken to be, and sets out to glance at every tile.
func _guess_and_glance() -> void:
	_tactics.come_to()
	_tactics.intel.guess_again()
	_tactics.imagine()
	var taken := {}
	for contact in _tactics.contacts:
		taken[contact.tile] = true
	for tile: Vector3i in _tactics.reach.steps:
		if tile != _tactics.here and not taken.has(tile) and _tactics.reach.can_stop(tile):
			_tiles.append(tile)
	for contact in _tactics.contacts:
		_steps.append(_tactics.steps_from.bind(contact, _tactics.here))
	for from in range(0, _tiles.size(), GLANCES):
		_steps.append(_glance_at.bind(_tiles.slice(from, from + GLANCES)))
	_steps.append(_pick_places)


func _glance_at(tiles: Array[Vector3i]) -> void:
	for tile in tiles:
		_glances[tile] = _worth_of(tile, true)


## Sets out to look properly at the best of them at a glance, those that some behavior asks for, and where it is.
func _pick_places() -> void:
	_tiles.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return _glances[a] > _glances[b])
	var picked := {_tactics.here: true}
	for behavior in _repertoire.behaviors:
		var asked: Array[Vector3i] = []
		for tile in behavior.places(_tactics):
			if _glances.has(tile) and not asked.has(tile):
				asked.append(tile)
		asked.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return _glances[a] > _glances[b])
		@warning_ignore("integer_division")
		for tile in asked.slice(0, _breadth / 2):
			picked[tile] = true
	for tile in _tiles.slice(0, _breadth):
		picked[tile] = true
	for tile: Vector3i in picked:
		_steps.append(_look_at.bind(tile))
	_steps.append(_choose)


## What [param tile] is worth being on, by every consideration, or those alone that are quick.
func _worth_of(tile: Vector3i, at_a_glance := false) -> float:
	var worth := 0.0
	for consideration in _repertoire.considerations:
		if consideration.is_quick or not at_a_glance:
			worth += consideration.worth(_tactics, tile)
	return worth


func _look_at(tile: Vector3i) -> void:
	var unit := _tactics.unit
	var place := Place.new()
	place.tile = tile
	var cost := _tactics.cost_of_going_to(tile)
	place.left = unit.actions - cost
	if place.left < 0:
		return
	place.worth = _worth_of(tile) - cost * ACTION_COST - _tactics.reach.steps[tile] * STEP_COST
	place.whole = _best_of(tile, place.left, false)
	place.settling = _best_of(tile, place.left, true)
	_places.append(place)


## The best there is to do on [param tile] with every number of actions from none to [param actions], at most one thing
## of each behavior, those for settling down alone or all of them.
func _best_of(tile: Vector3i, actions: int, settling: bool) -> Array[Plan]:
	var best: Array[Plan] = []
	for spent in actions + 1:
		best.append(Plan.new())
	for behavior in _repertoire.behaviors:
		if settling and not behavior.is_for_staying:
			continue
		var found := behavior.options(_tactics, tile, actions)
		if found.is_empty():
			continue
		var more: Array[Plan] = []
		for spent in actions + 1:
			var plan := best[spent]
			for option in found:
				if option.cost > spent:
					continue
				var with := best[spent - option.cost].with(option, behavior)
				if with.worth > plan.worth:
					plan = with
			more.append(plan)
		best = more
	return best


## The best of everything it has looked at.
func _choose() -> void:
	var here: Place = null
	for place in _places:
		if place.tile == _tactics.here:
			here = place
	var actions := _tactics.unit.actions
	# What could be done from here first, and not only for staying.
	var before := _best_before_leaving(actions)
	var best := here.worth + here.whole[here.left].worth
	var first := here.whole[here.left].action
	var going: Place = null
	for place in _places:
		if place == here:
			continue
		var worth := place.worth + place.whole[place.left].worth
		if worth > best:
			best = worth
			going = place
		for spent in range(1, place.left + 1):
			if before[spent].action == null:
				continue
			worth = before[spent].worth + place.worth + place.settling[place.left - spent].worth
			if worth > best:
				best = worth
				going = null
				first = before[spent].action
	if going != null:
		first = _walk_to(going.tile)
	action = first if first != null else AIAction.end_turn()


func _best_before_leaving(actions: int) -> Array[Plan]:
	var best: Array[Plan] = []
	for spent in actions + 1:
		best.append(Plan.new())
	for behavior in _repertoire.behaviors:
		if behavior.is_for_staying:
			continue
		for option in behavior.options(_tactics, _tactics.here, actions):
			if option.action == null:
				continue
			var alone := Plan.new().with(option, behavior)
			for spent in range(option.cost, actions + 1):
				if alone.worth > best[spent].worth:
					best[spent] = alone
	return best


## The way to [param tile], or as far along it as one action goes while nobody is in sight, so that the unit thinks again
## should it come upon somebody.
func _walk_to(tile: Vector3i) -> AIAction:
	var path := _tactics.reach.path_to(tile)
	if not _tactics.intel.sees_anyone():
		var short := path.slice(0, maxi(_tactics.unit.move_tiles(), 1))
		while not short.is_empty() and not _tactics.reach.can_stop(short.back()):
			short.pop_back()
		if not short.is_empty():
			path = short
	return AIAction.move(path)
