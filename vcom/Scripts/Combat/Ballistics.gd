## Where a shot's round goes, once the roll has said whether it lands: XCOM 2's
## rules, traced through the voxel grid.
##
## A hit flies along the sight line, eye to eye, so it never passes through
## anything the sight line did not. A miss is aimed at a point near the target
## and flies on until something solid stops it or it leaves the map: any other
## block's cell, or a voxel of a block that wears away ([VoxelTerrain]), which
## it is traced through voxel by voxel, so it flies on past a thin trunk or
## through a hole. Most
## misses are aimed at a ring around the target's body, square to the line of
## fire. When the target has cover facing the shot, a share of them are aimed
## at that cover instead, which is how a missed shot chews up the wall an
## enemy is hiding behind. Either way it is the trace, not the aim point, that
## decides where the round stops.
##
## A target a shot catches leaning out of its cover
## ([member LineOfSight.Shot.leaning]) is shot at where it leans out to, the
## tile the sight line runs to: a hit flies to its eye there, and a miss is
## aimed round its body there. The cover a miss can be aimed at is still the
## cover beside the tile it stands on, which it is leaning out from.
##
## A miss must not read as something else, so every one keeps two rules. It
## never passes through a unit, friend or foe, and a stray round wounds nobody.
## The one exception is a unit standing in the line of fire itself, which any
## round passes through, since units never block sight. And a miss never
## stops on terrain well short of the target, which would look like a shot
## into the ground. An aim point that breaks either rule is drawn again.
##
## A machine gun fires several rounds a shot, and each has a path of its own, worked out
## on the ground the ones before it have left. Those fired once the target is down are
## misses like any other, past where it stood.
##
## The path is worked out once, as the shot is fired, and nothing afterwards
## second-guesses it: the tracer draws it, and the terrain it ends on is the
## terrain that is struck. A hit's tracer is drawn to where the round is seen
## to land on the target's figure ([member Path.wound]) rather than to its
## eye: only the drawing moves, as it does to start at the muzzle.
class_name Ballistics
extends RefCounted

## Height above a unit's feet that misses are aimed around: the middle of its
## body.
const BODY_CENTER := Board.UNIT_HEIGHT * 0.5
## How far a unit's body is taken to reach out from its middle, for keeping
## stray rounds clear of it: the whole of its cell.
const BODY_RADIUS := 0.5
## The ring around the target that misses are aimed at, in cells. Its inside
## edge clears the body, so a miss never looks like it went through.
const MISS_RING_MIN := 0.55
const MISS_RING_MAX := 1.2
## The ring's outside edge for a target nearer than [constant CLOSE_RANGE]
## tiles, where a wide miss would fly off at a silly angle.
const MISS_RING_MAX_CLOSE := 0.8
const CLOSE_RANGE := 2.0
## How far round the ring from straight up a miss can be aimed, either way, in
## degrees. The wedge left out is straight down, through the target's legs.
const MISS_HALF_ANGLE := 150.0
## Share of misses aimed at the target's cover, when it has cover facing the
## shot. Misses aimed at the ring still strike that cover now and then.
const COVER_SHARE := 0.35
## How many aim points a miss may draw before it gives up on chance and works
## its way round the target instead. A miss aimed at the cover spends the
## first half on it.
const MISS_ATTEMPTS := 8
## The marks a miss works round the target through when no aim point it drew
## would do, in degrees from straight up, and how far each is nudged off its
## mark so the round does not run exactly along the grid.
const FALLBACK_ANGLES: Array[float] = [0.0, 45.0, -45.0, 90.0, -90.0, 135.0, -135.0]
const FALLBACK_JITTER := 10.0
## How far short of the target, in cells, a miss may stop on terrain.
const SHORT_OF_TARGET := 2.0
## How far a round flies at most, in cells: far enough to cross any map.
const MAX_FLIGHT := 100.0
## How far past the target, in cells, a round that strikes nothing is flown:
## on to the edge of the map, but at least the first, so it is seen to pass
## the target where the map ends right behind it, and at most the second, so
## a round sent skyward does not hold up the shot.
const FLY_PAST := 3.0
const FLY_PAST_MAX := 8.0
## How far in from the edges of a face of the cover a miss aimed at it is aimed,
## as a share of the face, so it strikes the face and not the corner between
## two.
const FACE_MARGIN := 0.1
## How far behind a face of the cover, in cells, a miss aimed at it is aimed.
## Just past the surface, so the round has come in through that face by the
## time it gets there.
const FACE_DEPTH := 0.001
## The six faces of a cell, as the way each looks out.
const FACES: Array[Vector3i] = [
	Vector3i.UP, Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK,
]


## The flight of one round: where it was fired from and where it stopped.
class Path:
	## The eye the round was fired from.
	var from: Vector3
	## Where the round stopped: in the target, on terrain, or where it left the
	## map.
	var to: Vector3
	## The terrain the round struck, or null if it stopped in the target or
	## flew off the map.
	var struck: Board.RayHit
	## For a hit, where on the target's figure the round is seen to land: a
	## point on the side facing the gun, chosen as it is fired
	## ([method CharacterModel.pick_wound]); null without one. Only for show,
	## as the muzzle is: the round still flies to the eye, and the tracer is
	## drawn here instead.
	var wound: Variant = null

	## Where the round's tracer ends: the wound, for a hit that has one, else
	## where the round stopped.
	func drawn_to() -> Vector3:
		return wound if wound != null else to

	## All of it as plain values, to send.
	func facts() -> Dictionary:
		return {"from": from, "to": to, "struck": struck.facts() if struck != null else null}

	static func told(of: Dictionary) -> Path:
		var path := Path.new()
		path.from = of.from
		path.to = of.to
		path.struck = Board.RayHit.told(of.struck) if of.struck != null else null
		return path


## One round of a shot, once it is fired.
class Round:
	## Whether its roll said it lands. A round fired at someone the ones before it have
	## killed is never rolled, and never does.
	var hit: bool
	## What the target took as it landed: the weapon's damage at that distance less the
	## target's armor and defense ([method Combatant.damage_from]). 0 for a miss, and for a
	## hit those stopped.
	var damage := 0
	## Whether it was a critical hit.
	var critical := false
	## Where it went.
	var path: Path
	## What it broke, by the battle's word.
	var toll: Toll
	## Whether it stops just short of the target, for a shield to be raised against it
	## ([ShieldReactions]).
	var is_met := false
	## Where the muzzle of the shooter's gun was as it was fired, which is where its
	## tracer is drawn from; null without a figure holding a gun. Only for show: the
	## path is still flown from the shooter's eye.
	var muzzle: Variant = null

	## Where its tracer starts.
	func drawn_from() -> Vector3:
		return muzzle if muzzle != null else path.from


## A shot once it is fired: its rounds in the order they were, one but for a machine
## gun's, and what they came to between them. As in XCOM 2 a single round decides what
## any other gun's shot does.
class Outcome:
	var rounds: Array[Round] = []

	## Whether any of it landed.
	func hit() -> bool:
		return hits() > 0

	## How many rounds did.
	func hits() -> int:
		return rounds.reduce(func(count: int, fired: Round) -> int: return count + int(fired.hit), 0)

	## What the target took, all told.
	func damage() -> int:
		return rounds.reduce(func(sum: int, fired: Round) -> int: return sum + fired.damage, 0)

	## The message it was told by. What comes of a shot that is held as it lands is in it only
	## once it has been met ([method go_on]).
	var message := {}

	## What [param message], a battle's, says a shot came to.
	static func told(message: Dictionary) -> Outcome:
		var outcome := Outcome.new()
		outcome.message = message
		for entry: Dictionary in message.rounds:
			outcome.rounds.append(_round_of(entry))
		if not message.has("held") and Shield.may_meet(message):
			for fired in outcome.rounds:
				if fired.hit:
					fired.is_met = true
					break
		return outcome

	## Takes up what the message says by now of the round it was held at, the last it had, and
	## the rest.
	func go_on() -> void:
		var held := rounds.back() as Round
		var entries: Array = message.rounds
		var landed := _round_of(entries[rounds.size() - 1])
		held.damage = landed.damage
		held.toll = landed.toll
		for entry: Dictionary in entries.slice(rounds.size()):
			rounds.append(_round_of(entry))

	static func _round_of(entry: Dictionary) -> Round:
		var fired := Round.new()
		fired.hit = entry.hit
		fired.damage = entry.damage
		fired.critical = entry.get("critical", false)
		fired.path = Path.told(entry.path)
		# Held, it has yet to do anything.
		fired.toll = Toll.told(entry.toll) if entry.has("toll") else Toll.none()
		fired.is_met = entry.has("held")
		return fired


var _board: Board
var _rng: RandomNumberGenerator


## Misses draw their aim points from [param rng], the [Battle]'s own.
func _init(board: Board, rng: RandomNumberGenerator) -> void:
	_board = board
	_rng = rng


## The flight of a round [param shooter] fires at [param shot]'s target: into
## it along the sight line if the shot [param hit], somewhere near it if not.
func path_for(shooter: Combatant, shot: LineOfSight.Shot, hit: bool) -> Path:
	var from := _board.cell_center(LineOfSight.eye_cell(shot.from))
	# Where the target is shot at: wherever it actually stands, since a reaction
	# shot can catch it between tiles, or as far out of its tile as the one it
	# is caught leaning out to.
	var feet := shot.target.position + (_board.tile_position(shot.seen_at) - _board.tile_position(shot.target_tile))
	var eye := feet + (_board.cell_center(LineOfSight.eye_cell(shot.target_tile)) - _board.tile_position(shot.target_tile))
	if not hit:
		return _miss(shooter, shot, from, eye, feet)
	var path := Path.new()
	path.from = from
	path.to = eye
	return path


## A miss by [param shooter], fired from [param from] at a target shot at with
## its feet at [param feet] and its eye at [param eye]. See the class
## description for the rules it keeps.
func _miss(shooter: Combatant, shot: LineOfSight.Shot, from: Vector3, eye: Vector3, feet: Vector3) -> Path:
	var body := feet + Vector3.UP * BODY_CENTER
	var others := _bystanders(shooter, shot.target, from, eye)
	# The ring's axes, square to the line of fire: up, as near as the line
	# allows, and across.
	var toward := from.direction_to(body)
	var up := Vector3.UP - toward * toward.dot(Vector3.UP)
	if up.is_zero_approx():
		up = toward.cross(Vector3.RIGHT)
	up = up.normalized()
	var across := toward.cross(up).normalized()
	var outer := MISS_RING_MAX_CLOSE if shot.distance < CLOSE_RANGE else MISS_RING_MAX

	var cover_faces := []
	if shot.cover != LineOfSight.Cover.NONE and _rng.randf() < COVER_SHARE:
		cover_faces = _cover_faces(shot, from)
	# What a miss aimed at the cover must strike: the cells beside the target,
	# or a piece standing across one of its edges.
	var cover_cells := {}
	var cover_pieces := {}
	for pick: Array in cover_faces:
		if pick.size() > 2:
			cover_pieces[pick[2]] = true
		else:
			cover_cells[pick[0]] = true

	for attempt in MISS_ATTEMPTS:
		var at_cover := not cover_faces.is_empty() and attempt * 2 < MISS_ATTEMPTS
		var aim := _cover_point(cover_faces) if at_cover else _ring_point(body, up, across, outer)
		var path := _trace(from, aim, body)
		# Aimed at the cover, it has to be the cover that stops it.
		if at_cover and (path.struck == null or not (cover_cells.has(path.struck.cell) or cover_pieces.has(path.struck.piece))):
			continue
		if _is_fair(path, feet, others):
			return path

	# Nothing drawn would do, so the target must be hemmed in. Work round it
	# from over its head, further out each time round, and take the first fair
	# miss. Should none be, go over its head as high as that went.
	var farthest := outer
	for lift: float in [0.0, 1.0, 2.0, 4.0]:
		farthest = outer + lift
		for mark in FALLBACK_ANGLES:
			var angle := mark + _rng.randf_range(-FALLBACK_JITTER, FALLBACK_JITTER)
			var path := _trace(from, _around(body, up, across, angle, farthest), body)
			if _is_fair(path, feet, others):
				return path
	var over := _rng.randf_range(-FALLBACK_JITTER, FALLBACK_JITTER)
	return _trace(from, _around(body, up, across, over, farthest), body)


## A round fired from [param from] through [param aim], at a target whose
## body is centred on [param body], flown until it strikes something or
## leaves the map.
func _trace(from: Vector3, aim: Vector3, body: Vector3) -> Path:
	var direction := from.direction_to(aim)
	var path := Path.new()
	path.from = from
	# Voxel by voxel, so a round strikes the voxel it meets, not the air round a
	# trunk, and flies on through a hole.
	path.struck = _board.cast(from, direction, MAX_FLIGHT, true)
	if path.struck != null:
		path.to = path.struck.point
	else:
		path.to = _fly_off(from, direction, from.distance_to(body))
	return path


## Whether [param path] is a fair miss at a target shot at with its feet at
## [param feet]: clear of everyone in [param others], the target included, where
## they stand, clear of the target where it is shot at, which is further out
## when it is caught leaning, and not stopped on terrain well short of it.
func _is_fair(path: Path, feet: Vector3, others: Array[Combatant]) -> bool:
	var body := feet + Vector3.UP * BODY_CENTER
	if path.struck != null and path.struck.distance < path.from.distance_to(body) - SHORT_OF_TARGET:
		return false
	if passes_through_body(feet, path.from, path.to):
		return false
	for unit in others:
		if passes_through(unit, path.from, path.to):
			return false
	return true


## Whether the line from [param from] to [param to] passes through
## [param unit]'s body, taken as a capsule filling its two cells.
static func passes_through(unit: Combatant, from: Vector3, to: Vector3) -> bool:
	return passes_through_body(unit.position, from, to)


## Whether the line from [param from] to [param to] passes through a unit's
## body standing with its feet at [param feet], taken as a capsule filling its
## two cells.
static func passes_through_body(feet: Vector3, from: Vector3, to: Vector3) -> bool:
	var closest := Geometry3D.get_closest_points_between_segments(
		from,
		to,
		feet + Vector3.UP * BODY_RADIUS,
		feet + Vector3.UP * (Board.UNIT_HEIGHT - BODY_RADIUS),
	)
	return closest[0].distance_to(closest[1]) < BODY_RADIUS


## Where a round from [param from] heading [param direction], at a target
## [param target_distance] away, is last seen having struck nothing: where it
## passes the edge of the ground, however high it is by then, held to between
## [constant FLY_PAST] and [constant FLY_PAST_MAX] past the target.
func _fly_off(from: Vector3, direction: Vector3, target_distance: float) -> Vector3:
	var bounds := _board.map_bounds()
	var distance := MAX_FLIGHT
	for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
		if is_zero_approx(direction[axis]):
			continue
		var edge := bounds.end[axis] if direction[axis] > 0.0 else bounds.position[axis]
		distance = minf(distance, (edge - from[axis]) / direction[axis])
	distance = clampf(distance, target_distance + FLY_PAST, target_distance + FLY_PAST_MAX)
	return from + direction * distance


## A point drawn at random on the ring around [param body] that misses are
## aimed at, out to [param outer] cells. [param up] and [param across] are the
## ring's axes.
func _ring_point(body: Vector3, up: Vector3, across: Vector3, outer: float) -> Vector3:
	var angle := _rng.randf_range(-MISS_HALF_ANGLE, MISS_HALF_ANGLE)
	return _around(body, up, across, angle, _rng.randf_range(MISS_RING_MIN, outer))


## The point [param radius] cells from [param body], [param degrees] round
## from [param up] toward [param across].
static func _around(body: Vector3, up: Vector3, across: Vector3, degrees: float, radius: float) -> Vector3:
	var angle := deg_to_rad(degrees)
	return body + (up * cos(angle) + across * sin(angle)) * radius


## The faces of [param shot]'s target's cover that a round from [param from]
## could strike, as [code][cell, face][/code] pairs: every face open to the air
## and turned toward the shooter, of every solid cell beside the target on the
## shooter's side, up to the top of its body. That takes in the wall either
## side of the cover proper, which is what a shot along a wall meets first.
## A piece standing across an edge of the target's tile on the shooter's side
## is cover too, as [code][cell, way, piece][/code]: the edge of that cell
## looking that way, and the piece across it, which is what must stop the
## round.
func _cover_faces(shot: LineOfSight.Shot, from: Vector3) -> Array:
	var faces := []
	var toward_shooter := Vector2i(shot.from.x - shot.target_tile.x, shot.from.z - shot.target_tile.z)
	for way: Vector2i in LineOfSight.COVER_DIRECTIONS:
		if way.x * toward_shooter.x + way.y * toward_shooter.y <= 0:
			continue
		for height in Board.UNIT_HEIGHT:
			var cell := shot.target_tile + Vector3i.UP * height
			if not _board.has_edge(cell, way):
				continue
			var across := _board.rules.pieces_across(LevelData.edge_slot(cell, way))
			for piece in across:
				faces.append([cell, Vector3i(way.x, 0, way.y), piece])
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			if dx * toward_shooter.x + dz * toward_shooter.y <= 0:
				continue
			for height in Board.UNIT_HEIGHT:
				var cell := shot.target_tile + Vector3i(dx, height, dz)
				if not _board.is_solid(cell):
					continue
				var center := _board.cell_center(cell)
				for face in FACES:
					if _board.is_solid(cell + face):
						continue
					var outward := _board.cell_center(cell + face) - center
					if outward.dot(from - (center + outward * 0.5)) > 0.0:
						faces.append([cell, face])
	return faces


## A point just behind one of [param faces], picked at random, for a miss
## aimed at the cover to be aimed through.
func _cover_point(faces: Array) -> Vector3:
	var pick: Array = faces[_rng.randi_range(0, faces.size() - 1)]
	var cell: Vector3i = pick[0]
	var face: Vector3i = pick[1]
	var center := _board.cell_center(cell)
	var outward := _board.cell_center(cell + face) - center
	# A piece across an edge stands on the edge itself: aimed at the edge, the
	# round meets its voxels about it.
	var depth := 0.0 if pick.size() > 2 else FACE_DEPTH
	var point := center + outward * (0.5 - depth)
	for axis in 3:
		if face[axis] != 0:
			continue
		var along := Vector3i.ZERO
		along[axis] = 1
		var half := (_board.cell_center(cell + along) - center) * 0.5
		point += half * _rng.randf_range(-1.0, 1.0) * (1.0 - 2.0 * FACE_MARGIN)
	return point


## The units a miss by [param shooter] at [param target] must keep clear of:
## everyone but the shooter, less anyone standing in the line of fire from
## [param from] to the target's [param eye]. Any round passes through them,
## hit or miss, since units never block sight. The target is always kept
## clear of.
func _bystanders(shooter: Combatant, target: Combatant, from: Vector3, eye: Vector3) -> Array[Combatant]:
	var units: Array[Combatant] = []
	for unit in _board.combatants:
		if not unit.is_alive() or unit == shooter or (unit != target and passes_through(unit, from, eye)):
			continue
		units.append(unit)
	return units
