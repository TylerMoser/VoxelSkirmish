## Who can see whom, and what they have to hide behind. XCOM's rules, read
## off the voxel grid.
##
## A unit fills two cells, the tile it stands on and the one above, and it
## sights from the centre of that upper cell. Cover is whatever is solid
## beside a tile: a solid cell, or a piece standing across the edge between
## them, a fence or a wall, which is cover to both sides of it. One cell tall
## and it is low cover, which a sight line passes clean over; two cells or more
## and it is high cover, which stops the line dead.
##
## A unit behind cover leans out to either side of it to shoot around it, so
## high cover only denies a shot when the step out does not clear it either.
## A unit caught in the open has nothing to lean out from and fires from
## where it stands.
##
## The same leaning gives a unit away, as it does in XCOM 2: a target is seen
## on its own tile or on any tile it could lean out to, so whoever can shoot
## round their cover can be shot back at round it. That is what makes sight
## run both ways. A target on the move leans nowhere, so a reaction has to see
## it where it stands.
##
## Other units are ignored throughout: soldiers do not block line of sight,
## only terrain does.
##
## In the fog of war ([member Board.fog]) a side sees only what its units see, each
## as far as its own sight range and past nothing in the way ([method sees]), and
## shares all of it: whoever one of them sees is revealed to every one of them
## ([method is_revealed]). A shot needs its target revealed and a clear line of the
## shooter's own, and nothing else, so anyone may shoot whoever a squad member has
## found for them, however far off, as XCOM's Squadsight has it, but for a gun whose
## damage drops with distance, which has no shot where there is none left of it
## ([method Weapon.reach]). With no fog
## everyone is revealed to everyone and only the clear line is left to ask: how far
## a unit sees counts for nothing. Docs/FOG.md has the whole of it.
class_name LineOfSight
extends RefCounted

enum Cover { NONE, LOW, HIGH }

## The four sides a tile can have cover on, as offsets across the ground.
const COVER_DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
]
## Cells above its own tile that a unit sights from.
const EYE_HEIGHT := 1
## How many tiles off somebody still has the help of those whose skills help whoever is near them
## ([method help_near]).
const NEAR := 4


## One unit's shot at another: where it is taken from, and what the target
## has going for it.
class Shot:
	var target: Combatant
	var target_tile: Vector3i
	## The tile the shot is taken from: the shooter's own, or the one it
	## leans out to.
	var from: Vector3i
	## True when [member from] is not the tile the shooter stands on.
	var stepped_out: bool
	## The tile the target is seen on: its own, or, when the shooter cannot see
	## that, one it leans out to round its own cover. The sight line runs here.
	var seen_at: Vector3i
	## True when [member seen_at] is not the tile the target stands on: the
	## shot catches it leaning out.
	var leaning: bool
	## The cover the target has against this shot: its own tile's, wherever it
	## is seen.
	var cover: Cover
	## True when that is only half cover, which its skill has count as full
	## ([constant Abilities.LOW_PROFILE]).
	var low_profile: bool
	## True when the target is in cover, but none of it faces this shot.
	## Catching a target in the open is not flanking it: there was nothing to
	## get around.
	var flanked: bool
	## Distance from [member from] to the tile the target stands on, in tiles.
	var distance: float
	## Which of the shooter's guns it is taken with ([member Combatant.guns]).
	var gun := 0

	## How many levels higher than its target it is fired from, or 0 for one from below.
	func levels_above() -> int:
		return maxi(from.y - target_tile.y, 0)

	## All of it as plain values, to send, the target by its id.
	func facts() -> Dictionary:
		return {
			"target": target.id, "target_tile": target_tile, "from": from, "stepped_out": stepped_out,
			"seen_at": seen_at, "leaning": leaning, "cover": cover, "low_profile": low_profile, "flanked": flanked,
			"distance": distance, "gun": gun,
		}

	## The shot [param told], another's [method facts], tells of, at
	## [param at].
	static func told(told: Dictionary, at: Combatant) -> Shot:
		var shot := Shot.new()
		shot.target = at
		shot.target_tile = told.target_tile
		shot.from = told.from
		shot.stepped_out = told.stepped_out
		shot.seen_at = told.seen_at
		shot.leaning = told.leaning
		shot.cover = told.cover
		shot.low_profile = told.low_profile
		shot.flanked = told.flanked
		shot.distance = told.distance
		shot.gun = told.gun
		return shot


## What one unit looks with, as it stands: its tile, every tile it sights from,
## its own first ([method firing_positions]), and how far it sees from its own.
class Eyes:
	var tile: Vector3i
	var positions: Array[Vector3i] = []
	var sight_range := 0

	## Whether [param other] is near enough for them, whatever is in the way.
	func reaches(other: Vector3i) -> bool:
		return LineOfSight._tile_distance(tile, other) <= sight_range

	## All of it as plain values, to send, or to know the same look by.
	func facts() -> Array:
		return [tile, positions, sight_range]

	## What another's [method facts] tell of.
	static func told(facts: Array) -> Eyes:
		var eyes := Eyes.new()
		eyes.tile = facts[0]
		eyes.positions.assign(facts[1])
		eyes.sight_range = facts[2]
		return eyes


var _board: Board


func _init(board: Board) -> void:
	_board = board


## The tile [param unit] stands on.
func tile_of(unit: Combatant) -> Vector3i:
	return _board.tile_at(unit.position)


## The cell a unit standing on [param tile] sights from.
static func eye_cell(tile: Vector3i) -> Vector3i:
	return tile + Vector3i.UP * EYE_HEIGHT


## What to call a target's standing on screen: what it is hiding behind, or
## why it is not.
static func cover_name(cover: Cover, flanked := false) -> String:
	match cover:
		Cover.HIGH:
			return "Full Cover"
		Cover.LOW:
			return "Half Cover"
		_:
			return "Flanked" if flanked else "In the Open"


## The cover on each side of [param tile], as a dictionary of ground
## direction (Vector2i) -> [enum Cover]. Sides with nothing to hide behind
## are left out.
func cover_at(tile: Vector3i) -> Dictionary:
	var sides := {}
	for direction in COVER_DIRECTIONS:
		var beside := tile + Vector3i(direction.x, 0, direction.y)
		if not (_board.is_solid(beside) or _board.has_edge(tile, direction)):
			continue
		var high := _board.is_solid(beside + Vector3i.UP) or _board.has_edge(tile + Vector3i.UP, direction)
		sides[direction] = Cover.HIGH if high else Cover.LOW
	return sides


## The cover a unit on [param tile] has against a shot from [param from]: the
## best of the sides facing the shooter. Flanking falls out of this - come at
## a unit from a side its cover does not face and it has none.
func cover_against(tile: Vector3i, from: Vector3i) -> Cover:
	var toward_shooter := Vector2i(from.x - tile.x, from.z - tile.z)
	var best := Cover.NONE
	var sides := cover_at(tile)
	for direction: Vector2i in sides:
		var side: Cover = sides[direction]
		var faces_shooter := direction.x * toward_shooter.x + direction.y * toward_shooter.y > 0
		if faces_shooter and side > best:
			best = side
	return best


## The tiles [param unit] can shoot from: the one it stands on first, then
## the tiles beside its cover it can lean out to ([method lean_tiles]), so a
## unit in the open only ever shoots from where it is.
func firing_positions(unit: Combatant) -> Array[Vector3i]:
	var positions: Array[Vector3i] = [_board.tile_at(unit.position)]
	positions.append_array(lean_tiles(unit))
	return positions


## The tiles beside its cover that [param unit] can lean out to: where it
## shoots round its cover from, and where it can be seen and shot at in turn.
## Cover is what makes the lean possible, so a unit in the open has none, and
## it never leans out across a piece standing on the edge it would lean
## through. Somebody lying there is in nobody's way, and whoever is down leans nowhere themselves.
func lean_tiles(unit: Combatant) -> Array[Vector3i]:
	var tile := _board.tile_at(unit.position)
	var leans: Array[Vector3i] = []
	if not unit.is_up():
		return leans
	var occupied := _board.standing_tiles(unit)
	for direction: Vector2i in cover_at(tile):
		# Lean out along the cover, to one side of it and then the other.
		for side: Vector2i in [
			Vector2i(-direction.y, direction.x), Vector2i(direction.y, -direction.x)
		]:
			var peek := tile + Vector3i(side.x, 0, side.y)
			if peek in leans or occupied.has(peek) or not _board.is_tile(peek):
				continue
			if _board.has_edge(tile, side) or _board.has_edge(tile + Vector3i.UP, side):
				continue
			leans.append(peek)
	return leans


## What [param unit] looks with where it stands now.
func eyes_of(unit: Combatant) -> Eyes:
	var eyes := Eyes.new()
	eyes.tile = _board.tile_at(unit.position)
	eyes.positions = firing_positions(unit)
	eyes.sight_range = unit.sight_range
	return eyes


## What everyone still standing on [param side] looks with.
func eyes_of_side(side: int) -> Array[Eyes]:
	var eyes: Array[Eyes] = []
	for unit in _board.combatants:
		if unit.side == side and unit.is_up():
			eyes.append(eyes_of(unit))
	return eyes


## Whether someone standing on [param tile] would be seen by whoever looks with
## [param eyes]: near enough, and with a clear sight line from any tile they sight
## from. A tile either could step to from the other's needs no clear line, so nobody
## ever walks into someone they could not have seen from the tile before.
func sees_tile(eyes: Eyes, tile: Vector3i) -> bool:
	if not eyes.reaches(tile):
		return false
	return _is_a_step_away(eyes.tile, tile) or _first_in_sight(eyes.positions, tile) != null


## Whether [param viewer] sees [param target] for itself: where it stands, or, with
## [param leans], on a tile it leans out to round its cover, as [method find_shot]
## sees one. With the same sight range it runs both ways.
func sees(viewer: Combatant, target: Combatant, leans := true) -> bool:
	return _see(eyes_of(viewer), target, leans)


func _see(eyes: Eyes, target: Combatant, leans: bool) -> bool:
	var tile := _board.tile_at(target.position)
	if sees_tile(eyes, tile):
		return true
	return leans and eyes.reaches(tile) and _find_leaning(eyes.positions, target) != null


## Whether [param side] knows where [param target] is: it is their own, one of them
## sees it ([method sees]), or there is no fog of war. The one question the fog asks,
## of the rules and of what a player is shown alike.
func is_revealed(target: Combatant, side: int, leans := true) -> bool:
	if not _board.fog or target.side == side:
		return true
	for unit in _board.combatants:
		if unit.side == side and unit.is_up() and sees(unit, target, leans):
			return true
	return false


## How many enemies [param unit] sees for itself, from where it stands ([method sees]), for the skills
## that go by that. What the rest of its side sees is no part of it, nor is the fog of war: those
## it sees are revealed to it, fog or none.
func enemies_seen(unit: Combatant) -> int:
	var eyes := eyes_of(unit)
	var seen := 0
	for other in _board.combatants:
		if other.side != unit.side and other.is_up() and _see(eyes, other, true):
			seen += 1
	return seen


## Whether [param viewer] sees [param other], whichever side they are on, for itself and no further off than
## [param reach] tiles across the ground: with a clear line from anywhere it could shoot from, to where they stand or lean
## out to. It is what everything with a reach of its own goes by, a call for help or an aura, and not how far
## [param viewer] sees at all: a reach may be further than that. But in the fog of war an enemy that far off has to be
## seen by somebody on its side ([method is_revealed]).
func makes_out(viewer: Combatant, other: Combatant, reach: int) -> bool:
	var eyes := eyes_of(viewer)
	var tile := _board.tile_at(other.position)
	if _tile_distance(eyes.tile, tile) > reach:
		return false
	if not (
		_is_a_step_away(eyes.tile, tile) or _first_in_sight(eyes.positions, tile) != null
		or _find_leaning(eyes.positions, other) != null
	):
		return false
	return other.side == viewer.side or eyes.reaches(tile) or is_revealed(other, viewer.side)


## The ground [param viewer] sees for itself within [param reach] tiles, wherever somebody would have to stand to be made
## out there ([method makes_out]), as a set.
func tiles_within(viewer: Combatant, reach: int) -> Dictionary:
	var eyes := eyes_of(viewer)
	var seen := {}
	for tile in _board.tiles():
		if tile != eyes.tile and _tile_distance(eyes.tile, tile) <= reach and (
				_is_a_step_away(eyes.tile, tile) or _first_in_sight(eyes.positions, tile) != null):
			seen[tile] = true
	return seen


## Everyone on [param unit]'s side it makes out within [param reach] tiles ([method makes_out]), itself left out.
func allies_within(unit: Combatant, reach: int) -> Array[Combatant]:
	return _board.combatants.filter(func(other: Combatant) -> bool:
		return (
			other != unit and other.side == unit.side and other.is_up() and makes_out(unit, other, reach)))


## How many living units of [param unit]'s side, itself left out, are next to somebody on [param tile], as somebody has to
## be to be struck.
func allies_next_to(unit: Combatant, tile: Vector3i) -> int:
	return _board.combatants.reduce(func(count: int, other: Combatant) -> int:
		var is_there := (
			other != unit and other.side == unit.side and other.is_up()
			and Tactics.is_next_to(tile, _board.tile_at(other.position)))
		return count + int(is_there), 0)


## Whether [param unit] is next to anybody on its side.
func has_company(unit: Combatant) -> bool:
	return allies_next_to(unit, _board.tile_at(unit.position)) > 0


## What [param unit] loses, where it stands, of its Evasion and its chance to hit for fear of an enemy near it
## ([constant Abilities.FEARSOME]). Of two it is the worse.
func fear_on(unit: Combatant) -> int:
	var worst := 0
	for other in _board.combatants:
		if other.side != unit.side and other.is_up() and other.fearsome() > worst and (
				makes_out(other, unit, other.fear_reach())):
			worst = other.fearsome()
	return worst


## Whether [param unit] has no Strength where it stands, for an enemy near it ([constant Abilities.SAPPING_PRESENCE]), and
## whether every move of its is a tile short ([constant Abilities.DRAGGING_PRESENCE]).
func is_sapped(unit: Combatant) -> bool:
	return _board.combatants.any(func(other: Combatant) -> bool:
		return (
			other.side != unit.side and other.is_up() and other.saps()
			and makes_out(other, unit, Combatant.FACTION_REACH)))


func is_dragged(unit: Combatant) -> bool:
	return _board.combatants.any(func(other: Combatant) -> bool:
		return (
			other.side != unit.side and other.is_up() and other.drags()
			and makes_out(other, unit, Combatant.FACTION_REACH)))


## Whether the target of [param shot], one of [param shooter]'s, is flanked by it and by somebody else on the shooter's side
## as well ([constant Abilities.PINCER]): anyone with a clear line to them, however far off and with a gun or without, from
## somewhere their cover does not face either.
func is_pincered(shooter: Combatant, shot: Shot) -> bool:
	if not shot.flanked:
		return false
	var leans := lean_tiles(shot.target)
	return _board.combatants.any(func(other: Combatant) -> bool:
		return (
			other != shooter and other.side == shooter.side and other.is_up()
			and firing_positions(other).any(func(from: Vector3i) -> bool:
				return cover_against(shot.target_tile, from) == Cover.NONE and (
					_board.is_line_clear(eye_cell(from), eye_cell(shot.target_tile))
					or _nearest_in_sight(from, leans) != null))))


## The most of [param ability], which helps whoever is near its character, that anyone on [param unit]'s
## side gives it where it stands: anyone within [constant NEAR] tiles, itself among them, whatever is
## between the two. Two who could help do not add up: the better one does.
func help_near(unit: Combatant, ability: StringName) -> int:
	var tile := _board.tile_at(unit.position)
	var most := 0
	for other in _board.combatants:
		if other.side != unit.side or not other.is_up():
			continue
		var amount := other.ability_amount(ability)
		if amount > most and _tile_distance(tile, _board.tile_at(other.position)) <= NEAR:
			most = amount
	return most


## Whether [param unit] could use a medkit of [param carrier]'s on [param target], from where the two stand:
## on itself, on somebody next to it, or with the skill for it ([constant Abilities.LONG_TOSS]), the
## carrier's or the target's own ([method Combatant.medkit_skill]), on anyone it sees for itself, no further off than
## that says.
func can_treat(unit: Combatant, target: Combatant, carrier: Combatant) -> bool:
	var from := _board.tile_at(unit.position)
	var to := _board.tile_at(target.position)
	if unit == target or Tactics.is_next_to(from, to):
		return true
	var reach := carrier.medkit_skill(Abilities.LONG_TOSS, target)
	return reach > 0 and _tile_distance(from, to) <= reach and sees(unit, target)


## Whether [param unit] could shoot at [param target] with any of its guns, were there a round in it
## and the actions to fire it ([method find_shot]): what it takes to mark somebody.
func could_shoot(unit: Combatant, target: Combatant) -> bool:
	return range(unit.guns.size()).any(func(gun: int) -> bool: return find_shot(unit, target, true, gun) != null)


## The tiles [param unit] has to walk round, as far as its side knows, as a set:
## everyone else's it sees. Someone it does not see may be in the way all the same,
## and is only found by walking up to them ([method Battle._order_move]).
func known_obstacles(unit: Combatant) -> Dictionary:
	return _known_tiles(unit, func(other: Combatant) -> bool: return other.is_up())


## The tiles [param unit] can walk over but not stop on, as far as its side knows, likewise: those somebody lies on who has
## been downed.
func known_bodies(unit: Combatant) -> Dictionary:
	return _known_tiles(unit, func(other: Combatant) -> bool: return other.is_down())


func _known_tiles(unit: Combatant, which: Callable) -> Dictionary:
	var tiles := {}
	for other in _board.combatants:
		if other != unit and which.call(other) and is_revealed(other, unit.side):
			tiles[_board.tile_at(other.position)] = true
	return tiles


## The shot [param shooter] has at [param target], or null if there is none: it
## has no clear line to it, in the fog of war nobody on its side sees it
## ([method is_revealed]), or its gun does no damage that far off
## ([method Weapon.reach]), counted from the tile it fires from: it may step out into
## range. Firing from where it stands beats leaning out, so a unit only steps
## out when it has to.
##
## The target is seen on its own tile wherever any of the shooter's positions
## sees that. Only when none does is it seen leaning out
## ([member Shot.leaning]): on the nearest of its own [method lean_tiles] to
## the first of the shooter's positions that sees one. Its cover, and the
## shot's distance and height, are still its own tile's. [param leans] false
## leaves its leans out, for a target on the move, which leans nowhere: a
## reaction has to see it where it stands. [param gun] is which of the shooter's guns it
## is to be taken with, the one in its hands unless said.
func find_shot(shooter: Combatant, target: Combatant, leans := true, gun := Combatant.IN_HAND) -> Variant:
	var shooter_tile := _board.tile_at(shooter.position)
	var target_tile := _board.tile_at(target.position)
	var positions := _within_reach(shooter.gun(gun), firing_positions(shooter), target_tile)
	var seen_at := target_tile
	var sighted: Variant = _first_in_sight(positions, target_tile)
	if sighted == null and leans:
		var leaning: Variant = _find_leaning(positions, target)
		if leaning != null:
			sighted = leaning[0]
			seen_at = leaning[1]
	if sighted == null or not is_revealed(target, shooter.side, leans):
		return null

	var from: Vector3i = sighted
	var shot := Shot.new()
	shot.target = target
	shot.target_tile = target_tile
	shot.from = from
	shot.stepped_out = from != shooter_tile
	shot.seen_at = seen_at
	shot.leaning = seen_at != target_tile
	# Somebody throwing everything into their attacks takes no cover, wherever they are: they are in the open.
	shot.cover = cover_against(target_tile, from) if not target.all_out else Cover.NONE
	shot.low_profile = (
		shot.cover == Cover.LOW and target.ability_level(Abilities.LOW_PROFILE) > 0
		and not target.is_behind_shield())
	if shot.low_profile or target.is_behind_shield():
		# Turned to whoever shoots at it, from whichever side.
		shot.cover = Cover.HIGH
	shot.flanked = shot.cover == Cover.NONE and not target.all_out and not cover_at(target_tile).is_empty()
	shot.distance = _tile_distance(from, target_tile)
	shot.gun = shooter.drawn if gun == Combatant.IN_HAND else gun
	return shot


## Every tile [param unit] could shoot someone standing on, as a set. This is
## the ground a unit on overwatch covers: a reaction's target is on the move,
## so where it could lean out to from there counts for nothing. In the fog of war
## it covers what its whole side sees, wherever it has a clear line itself, as
## [method find_shot] with no leans finds, and as far as [param gun] of its reaches.
func watched_tiles(unit: Combatant, gun := Combatant.IN_HAND) -> Dictionary:
	var own := eyes_of(unit)
	var squad: Array[Eyes] = []
	if _board.fog:
		squad = eyes_of_side(unit.side)
	var watched := {}
	for tile in _board.tiles():
		if tile == own.tile or (_board.fog and not _any_reaches(squad, tile)):
			continue
		if _first_in_sight(_within_reach(unit.gun(gun), own.positions, tile), tile) == null:
			continue
		if not _board.fog or own.reaches(tile) or _any_sees(squad, tile):
			watched[tile] = true
	return watched


## Whether [param target] is out of range of [param gun] of [param shooter]'s and nothing
## else keeps it from a shot: for telling a player why there is none.
func is_only_too_far(shooter: Combatant, target: Combatant, gun := Combatant.IN_HAND) -> bool:
	var tile := _board.tile_at(target.position)
	var positions := firing_positions(shooter)
	if not _within_reach(shooter.gun(gun), positions, tile).is_empty() or not is_revealed(target, shooter.side):
		return false
	return _first_in_sight(positions, tile) != null or _find_leaning(positions, target) != null


## Those of [param positions] that [param gun] would do any damage from to
## someone on [param tile], in the same order.
static func _within_reach(gun: Weapon, positions: Array[Vector3i], tile: Vector3i) -> Array[Vector3i]:
	var reach := gun.reach() if gun != null else INF
	if reach == INF:
		return positions
	return positions.filter(func(from: Vector3i) -> bool: return _tile_distance(from, tile) < reach)


## Every shot [param shooter] has at the living units in [param targets],
## nearest first, with [param gun] of its guns.
func find_shots(shooter: Combatant, targets: Array[Combatant], gun := Combatant.IN_HAND) -> Array[Shot]:
	var shots: Array[Shot] = []
	for target in targets:
		if not target.is_up():
			continue
		var shot: Variant = find_shot(shooter, target, true, gun)
		if shot != null:
			shots.append(shot)
	shots.sort_custom(func(a: Shot, b: Shot) -> bool: return a.distance < b.distance)
	return shots


static func _any_reaches(watchers: Array[Eyes], tile: Vector3i) -> bool:
	for eyes in watchers:
		if eyes.reaches(tile):
			return true
	return false


func _any_sees(watchers: Array[Eyes], tile: Vector3i) -> bool:
	for eyes in watchers:
		if sees_tile(eyes, tile):
			return true
	return false


## The first of [param positions] with a clear sight line to someone on
## [param tile], or null if none has one.
func _first_in_sight(positions: Array[Vector3i], tile: Vector3i) -> Variant:
	for from in positions:
		if _board.is_line_clear(eye_cell(from), eye_cell(tile)):
			return from
	return null


## The first of [param positions] with a clear sight line to a tile
## [param target] leans out to, and the nearest such tile to it, as
## [code][position, tile][/code], or null if none has one.
func _find_leaning(positions: Array[Vector3i], target: Combatant) -> Variant:
	var leans_out := lean_tiles(target)
	if leans_out.is_empty():
		return null
	for position in positions:
		var lean: Variant = _nearest_in_sight(position, leans_out)
		if lean != null:
			return [position, lean]
	return null


## Whether a unit could step from [param a] to [param b], or from [param b] to
## [param a]: dropping two levels it cannot climb back.
func _is_a_step_away(a: Vector3i, b: Vector3i) -> bool:
	if maxi(absi(a.x - b.x), absi(a.z - b.z)) != 1:
		return false
	return _board.steps_to(a, b) or _board.steps_to(b, a)


## The nearest of [param tiles] to [param from] that it has a clear sight line
## to, or null if it has one to none of them.
func _nearest_in_sight(from: Vector3i, tiles: Array[Vector3i]) -> Variant:
	var nearest: Variant = null
	for tile in tiles:
		if not _board.is_line_clear(eye_cell(from), eye_cell(tile)):
			continue
		if nearest == null or _tile_distance(from, tile) < _tile_distance(from, nearest as Vector3i):
			nearest = tile
	return nearest


## How far apart two tiles are across the ground, in tiles. Height is left
## out, the same way the grid treats a climb as one step like any other.
static func _tile_distance(a: Vector3i, b: Vector3i) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
