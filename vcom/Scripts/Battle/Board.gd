## The battlefield as the rules see it: tile queries and pathfinding over a
## level's pieces ([LevelRules]) and voxels ([VoxelVolume]), who stands where, and
## how pieces come down. It is no node and needs no scene, so a [Battle] can run
## anywhere, a server without a screen included; a [CombatGrid] puts one on the map
## for a player's game, which works out what it shows by the same rules.
##
## A tile is an empty cell a unit can stand in: solid ground below it and
## [constant UNIT_HEIGHT] empty cells of headroom. Every solid piece in the
## middle of a cell is ground, crates included. From a tile a unit can step to
## any of the eight neighbouring tiles, climbing at most [constant MAX_CLIMB]
## levels and dropping at most [constant MAX_DROP]. Diagonal steps cost the
## same as straight ones but may not cut a corner.
##
## A piece can also stand on the edge between two cells side by side: a fence
## or a wall ([LevelRules]). To the rules it stands across that edge, at its
## own level, until it breaks, and so it is cover to both sides of it
## ([LineOfSight]), it blocks a sight line crossing the edge at its level, and
## it stops a round or a throw there. A unit steps over one a level high or
## less, as it climbs a level, and never over one taller, nor diagonally past
## any: it vaults through the level above it, which must be open across the
## edge, but needs no more room than that, so it vaults through a window with
## wall above it into a room as low as itself.
##
## A window ([member PieceKind.window]) is decoration to the fight, as a piece
## on a corner is: the rules this reads never see it ([LevelRules]). A round
## traced voxel by voxel still meets its frame, as it meets any piece that
## wears away, and passes through glass wherever it is.
##
## Paths go over a walking graph, the steps from every tile, worked out once as
## the map loads and kept, rather than at every search. The steps from a tile
## read nothing but the rules close round it, so as a piece leaves the rules
## only the steps round it are worked out again ([method _on_piece_removed]).
class_name Board
extends RefCounted

const UNIT_HEIGHT := 2
const MAX_CLIMB := 1
const MAX_DROP := 2
## How many levels below a tile's own, and above it, the rules its steps are
## worked out from reach ([method _walkable_from]): down to the ground under
## the lowest tile it can drop to, up to the head of a unit that has climbed as
## high as it can. A change further from a tile than that leaves its steps as
## they were.
const STEP_READS_BELOW := MAX_DROP + 1
const STEP_READS_ABOVE := MAX_CLIMB + UNIT_HEIGHT - 1
## What a cell can have in the way of a sight line ([member _in_the_way]): a solid
## piece in it, or a piece across its edge with the next cell along x, or along z.
const IN_CELL := 1
const ACROSS_X := 2
const ACROSS_Z := 4
## Further along a line than it ever goes: where it crosses into another cell on an
## axis it does not move along.
const NEVER := 1 << 60
## No voxel: a ray that met a whole cell or a whole edge.
const NO_VOXEL := Vector3i(-2147483648, -2147483648, -2147483648)

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]


var data: LevelData
var library: PieceLibrary
var rules: LevelRules
var volume: VoxelVolume
## Where the level stands in the world, a cell a metre across, and back.
var frame := Transform3D.IDENTITY
var inverse := Transform3D.IDENTITY
## How the level's voxels wear, and which pieces that brings down.
var wear: VoxelWear
## Every unit fighting, whichever side it is on, the fallen included: nothing
## here counts those.
var combatants: Array[Combatant] = []
## Whether they fight in the fog of war, where a side knows only of those its own
## units see ([method LineOfSight.is_revealed]). The battle's choice, which every
## player's game is told as it starts and gives its map's board.
var fog := false

## Whether each of the level's kinds wears away, by its place in the level's
## kinds: what a round is traced through voxel by voxel.
var _wears := PackedByteArray()
## Whether any edge has a piece across it: none, and sight and paths skip
## looking.
var _has_edges := false
## The box, in cells, that every solid cell on the map lies within. Worked
## out once: cells only ever go from the map, so it never needs to grow.
var _bounds_min := Vector3i.ZERO
var _bounds_max := Vector3i.ZERO
## What is in the way of sight in every cell of that box, and of the few above it an
## eye can be in, a byte each ([constant IN_CELL], [constant ACROSS_X],
## [constant ACROSS_Z]), by [method index_of]: just what the rules say, kept flat
## because sight lines are traced by the thousand, for the fog of war most of all.
var _in_the_way := PackedByteArray()
var _box := Vector3i.ONE
## The walking graph: each tile -> the tiles one step from it, in
## [constant DIRECTIONS]' order ([method _walkable_from]). Worked out for every
## tile as the map loads, and kept: only what a piece leaving the rules could
## change is ever worked out again.
var _graph := {}
## The cells round the pieces gone from the rules since, as a set, whose steps
## are to be worked out again: at the end of the frame they went in, or first
## thing in the next search, whichever comes first ([method _catch_up]).
var _stale := {}


## Where a ray cast by [method cast] first runs into something solid.
class RayHit:
	## The cell it ran into, or, meeting a piece across an edge, the cell it
	## was about to enter; for a voxel, the cell the voxel is in.
	var cell: Vector3i
	## Where the ray met it, on the face it came in through: for a ray traced
	## voxel by voxel, where it met the voxel.
	var point: Vector3
	## The face it came in through, as the way that face looks out:
	## [code]Vector3i.UP[/code] for the top. For a voxel, the voxel's face.
	## Zero if the ray started inside.
	var face: Vector3i
	## Which way the ray was travelling, normalised.
	var direction: Vector3
	## How far the ray travelled to get there.
	var distance: float
	## For a ray traced voxel by voxel, the voxel it met, in the level
	## ([VoxelVolume]); [constant NO_VOXEL] for a whole cell or edge.
	var voxel := NO_VOXEL
	## The piece it met, by its index in the level's [LevelData]: the voxel's,
	## or the one standing on top in the cell, or across the edge. -1 if none.
	var piece := -1
	## Whether it met a piece across an edge, as a whole: the edge's slot
	## ([LevelData]) if so, else the cell's.
	var on_edge := false

	## Whether it met a voxel rather than a whole cell or edge.
	func has_voxel() -> bool:
		return voxel != NO_VOXEL

	## All of it as plain values, to send.
	func facts() -> Dictionary:
		return {
			"cell": cell, "point": point, "face": face, "direction": direction, "distance": distance,
			"voxel": voxel, "piece": piece, "on_edge": on_edge,
		}

	static func told(of: Dictionary) -> RayHit:
		var hit := RayHit.new()
		hit.cell = of.cell
		hit.point = of.point
		hit.face = of.face
		hit.direction = of.direction
		hit.distance = of.distance
		hit.voxel = of.voxel
		hit.piece = of.piece
		hit.on_edge = of.on_edge
		return hit


## Result of [method find_reachable]: every reachable tile, how many steps it
## takes, and the route there.
class Reach:
	## Tile -> number of steps from the start. The start itself is 0.
	var steps := {}
	## Tile -> the tile it was reached from.
	var came_from := {}
	## Those somebody lies on, a set: they can be walked over, but not stopped on.
	var bodies := {}

	## Whether [param tile] can be reached, and stopped on.
	func can_stop(tile: Vector3i) -> bool:
		return steps.has(tile) and not bodies.has(tile)

	## The tiles walked through to reach [param tile], ending with it and not
	## including the start. Empty if [param tile] is unreachable.
	func path_to(tile: Vector3i) -> Array[Vector3i]:
		var path: Array[Vector3i] = []
		while came_from.has(tile):
			path.push_front(tile)
			tile = came_from[tile]
		return path


## The battlefield [param level] is, of [param pieces]' kinds, standing at
## [param at] in the world. [param its_rules] and [param its_volume] are read and
## worn in place, so they are the level's own on a player's map and a server's own
## otherwise ([method of_level]).
func _init(
	level: LevelData, pieces: PieceLibrary, its_rules: LevelRules, its_volume: VoxelVolume,
	at := Transform3D.IDENTITY
) -> void:
	data = level
	library = pieces
	rules = its_rules
	volume = its_volume
	frame = at
	inverse = at.affine_inverse()
	_bounds_min = rules.bounds_min
	_bounds_max = rules.bounds_max
	_has_edges = not rules.edge_slots().is_empty()
	_lay_out_sight()
	_wears.resize(data.kinds.size())
	for kind in data.kinds.size():
		var piece_kind := library.find(StringName(data.kinds[kind]))
		_wears[kind] = 1 if piece_kind != null and piece_kind.destruction is VoxelDestruction else 0
	wear = VoxelWear.new(data, library, rules, volume, frame)
	_build_graph()
	rules.removed.connect(_on_piece_removed)


## A battlefield of its own for [param level], built fresh from its pieces: what
## a server fights on. It takes about half a second, nearly all of it the voxels.
static func of_level(level: LevelData, pieces: PieceLibrary, at := Transform3D.IDENTITY) -> Board:
	var its_volume := VoxelVolume.new(level, pieces)
	its_volume.build()
	# As it was drawn, not as anything has worn it ([method VoxelVolume.settle]).
	its_volume.dirty.clear()
	return Board.new(level, pieces, LevelRules.new(level, pieces), its_volume, at)


## Has [param unit] fight here.
func take_on(unit: Combatant) -> void:
	combatants.append(unit)
	unit.on = self


## The unit called [param id], up or down, or null once it is dead.
func combatant(id: int) -> Combatant:
	for each in combatants:
		if each.id == id and not each.is_dead():
			return each
	return null


func is_solid(cell: Vector3i) -> bool:
	return rules.is_solid(cell)


## Whether a piece stands across the edge of [param cell] toward
## [param direction], at the cell's own level.
func has_edge(cell: Vector3i, direction: Vector2i) -> bool:
	return _has_edges and rules.has_edge(cell, direction)


func is_tile(cell: Vector3i) -> bool:
	if not is_solid(cell + Vector3i.DOWN):
		return false
	for height in UNIT_HEIGHT:
		if is_solid(cell + Vector3i.UP * height):
			return false
	return true


## Every tile on the map.
func tiles() -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for cell in rules.solid_cells():
		var above := cell + Vector3i.UP
		if is_tile(above):
			result.append(above)
	return result


## World position of the centre of [param cell].
func cell_center(cell: Vector3i) -> Vector3:
	return frame * (Vector3(cell) + Vector3.ONE * 0.5)


## World position of the floor at the centre of [param tile].
func tile_position(tile: Vector3i) -> Vector3:
	return frame * (Vector3(tile.x + 0.5, tile.y, tile.z + 0.5))


## The tile whose floor is at, or just below, [param world_position].
func tile_at(world_position: Vector3) -> Vector3i:
	var lifted := inverse * world_position + Vector3(0.0, 0.5, 0.0)
	return Vector3i(lifted.floor())


## The first tile at or below [param cell], straight down: where anything
## falling from there comes to rest. Null if there is no ground below it.
func tile_under(cell: Vector3i) -> Variant:
	for y in range(cell.y, _bounds_min.y, -1):
		var below := Vector3i(cell.x, y, cell.z)
		if is_tile(below):
			return below
	return null


## The tiles nobody else can stop on, except [param except]'s own, as a set: those somebody stands on
## ([method standing_tiles]), and those somebody lies on ([method body_tiles]).
func occupied_tiles(except: Combatant = null) -> Dictionary:
	return standing_tiles(except).merged(body_tiles(except))


## The tiles somebody stands on, who is in everybody's way.
func standing_tiles(except: Combatant = null) -> Dictionary:
	return _tiles_of(func(each: Combatant) -> bool: return each != except and each.is_up())


## The tiles somebody lies on who has been downed: they can be walked over, but not stopped on.
func body_tiles(except: Combatant = null) -> Dictionary:
	return _tiles_of(func(each: Combatant) -> bool: return each != except and each.is_down())


func _tiles_of(which: Callable) -> Dictionary:
	var tiles := {}
	for each in combatants:
		if which.call(each):
			tiles[tile_at(each.position)] = true
	return tiles


## The tile nearest to [param tile] that nobody in [param taken], a set, is on: itself, or the fewest steps away
## somebody could walk; or, if there is none to walk to, as the crow flies. Null with none on the whole map.
func nearest_free(tile: Vector3i, taken: Dictionary) -> Variant:
	if is_tile(tile):
		var steps := find_reachable(tile, NEVER).steps
		# In the order they were come to, the nearest first.
		for near: Vector3i in steps:
			if not taken.has(near):
				return near
	var best: Variant = null
	for other in tiles():
		if not taken.has(other) and (
				best == null or tile.distance_squared_to(other) < tile.distance_squared_to(best as Vector3i)):
			best = other
	return best


## The cell something falling whole from [param cell] comes to rest in: the first
## at or below it with something solid under it. Null if it falls off the map.
func landing_under(cell: Vector3i) -> Variant:
	for y in range(cell.y, _bounds_min.y, -1):
		var at := Vector3i(cell.x, y, cell.z)
		if is_solid(at + Vector3i.DOWN):
			return at
	return null


## Tiles one step away from [param tile], from the walking graph. A copy, to
## do with as the caller likes.
func neighbours(tile: Vector3i) -> Array[Vector3i]:
	_catch_up()
	return _links(tile).duplicate()


## Whether [param to] is one step from [param from].
func steps_to(from: Vector3i, to: Vector3i) -> bool:
	_catch_up()
	return _links(from).has(to)


## The tile someone on [param tile] ends up on, pushed one step toward [param direction]:
## across on their own level, never up one, and down to whatever ground is under there,
## however far. Null if they cannot be: a wall, a fence, a sill or a block in the way, on
## the way past a corner too, somebody on the tile they would end up on ([param taken], a
## set), or no ground under there at all.
func shove(tile: Vector3i, direction: Vector2i, taken: Dictionary) -> Variant:
	var next := tile + Vector3i(direction.x, 0, direction.y)
	var into: Array[Vector3i] = [next]
	if direction.x != 0 and direction.y != 0:
		if _has_edges and _corner_blocked(tile, next, direction):
			return null
		into.append(tile + Vector3i(direction.x, 0, 0))
		into.append(tile + Vector3i(0, 0, direction.y))
	for height in UNIT_HEIGHT:
		if into.size() == 1 and has_edge(tile + Vector3i.UP * height, direction):
			return null
		for cell in into:
			if is_solid(cell + Vector3i.UP * height):
				return null
	var landing: Variant = tile_under(next)
	return null if landing == null or taken.has(landing) else landing


## Breadth-first search from [param start], up to [param max_steps] steps,
## over the walking graph. Tiles in [param blocked] (a set of Vector3i keys)
## cannot be entered; those in [param bodies], likewise, can, but not stopped on ([method Reach.can_stop]).
func find_reachable(start: Vector3i, max_steps: int, blocked: Dictionary = {}, bodies: Dictionary = {}) -> Reach:
	_catch_up()
	var reach := Reach.new()
	reach.bodies = bodies
	reach.steps[start] = 0
	var frontier: Array[Vector3i] = [start]
	while not frontier.is_empty():
		var tile: Vector3i = frontier.pop_front()
		var steps: int = reach.steps[tile]
		if steps >= max_steps:
			continue
		for next in _links(tile):
			if reach.steps.has(next) or blocked.has(next):
				continue
			reach.steps[next] = steps + 1
			reach.came_from[next] = tile
			frontier.append(next)
	return reach


## How high a unit stepping from [param from] to [param to], straight across
## the ground, has to step over the pieces standing across the edge between
## them: none (0), or a level for a piece a level high, which it climbs over.
## For the figure's hop over it ([method Unit.walk]).
func vault_height(from: Vector3i, to: Vector3i) -> int:
	var direction := Vector2i(to.x - from.x, to.z - from.z)
	if not _has_edges or absi(direction.x) + absi(direction.y) != 1:
		return 0
	return 1 if has_edge(Vector3i(from.x, maxi(from.y, to.y), from.z), direction) else 0


## How high each step of a walk from [param start] along [param path] steps
## over a piece across the edge on the way ([method vault_height]), a step at
## a time: for the figure to hop over a fence ([method Unit.walk]).
func vaults_along(start: Vector3i, path: Array[Vector3i]) -> PackedFloat32Array:
	var vaults := PackedFloat32Array()
	var at := start
	for tile in path:
		vaults.append(vault_height(at, tile))
		at = tile
	return vaults


## The box of cells a sight line can go through, everything on the map and room for
## an eye over the top of it: its least cell, and how many it is each way.
func sight_corner() -> Vector3i:
	return _bounds_min


func sight_size() -> Vector3i:
	return _box


## The place of [param cell] in anything kept a number a cell of that box: along x
## first, then z, then y. -1 outside it.
func index_of(cell: Vector3i) -> int:
	var at := cell - _bounds_min
	return at.x + (at.z + at.y * _box.z) * _box.x if _is_in_box(at) else -1


## The cell at [param index] ([method index_of]).
func cell_of_index(index: int) -> Vector3i:
	@warning_ignore("integer_division")
	var row := index / _box.x
	@warning_ignore("integer_division")
	return _bounds_min + Vector3i(index % _box.x, row / _box.z, row % _box.z)


## Whether nothing solid stands between the centres of cells [param from] and
## [param to]. Neither end is tested, so the cells a unit fills never block
## its own sight line.
##
## Where the line crosses two cell boundaries at once - what a shot straight
## down a diagonal does - it cuts the corner instead of clipping the cells to
## either side. Sight lines are therefore permissive where [method neighbours]
## is strict: a unit can see through a diagonal gap it cannot walk through. A
## piece across an edge blocks a line crossing that edge at its level; one
## crossing at a corner, where it could go either side of the pieces there, is
## blocked only if it would be whichever way round it went, so it slips past
## the end of a wall but not through the joint between two lengths of one.
func is_line_clear(from: Vector3i, to: Vector3i) -> bool:
	var way := to - from
	var start := from - _bounds_min
	var end := to - _bounds_min
	if not (_is_in_box(start) and _is_in_box(end)):
		# Nobody stands outside it to see or be seen.
		return false
	# How far along the line it next crosses into another cell on each axis, and how
	# far apart it does. Both ends are in the middle of a cell, so on an axis it goes
	# n cells along it crosses at 1, 3, 5 ... parts in 2n of its length. Every axis's
	# are multiplied through by the others', which keeps them whole numbers: two
	# crossed at once are exactly equal, and a line is the same traced from either end.
	var by_x := maxi(absi(way.x), 1)
	var by_y := maxi(absi(way.y), 1)
	var by_z := maxi(absi(way.z), 1)
	var next_x := by_y * by_z if way.x != 0 else NEVER
	var next_y := by_x * by_z if way.y != 0 else NEVER
	var next_z := by_x * by_y if way.z != 0 else NEVER
	var apart_x := 2 * by_y * by_z
	var apart_y := 2 * by_x * by_z
	var apart_z := 2 * by_x * by_y
	var layer := _box.x * _box.z
	var step_x := signi(way.x)
	var step_y := signi(way.y) * layer
	var step_z := signi(way.z) * _box.x
	var here := start.x + start.z * _box.x + start.y * layer
	var last := end.x + end.z * _box.x + end.y * layer

	while here != last:
		var next := mini(next_x, mini(next_y, next_z))
		var crosses_x := next_x == next
		var crosses_y := next_y == next
		var crosses_z := next_z == next
		if _has_edges and (crosses_x or crosses_z):
			if crosses_y or (crosses_x and crosses_z):
				var crossed := PackedInt32Array()
				if crosses_x:
					crossed.append(0)
				if crosses_y:
					crossed.append(1)
				if crosses_z:
					crossed.append(2)
				if _edges_block(cell_of_index(here), crossed, way.sign()):
					return false
			elif crosses_x:
				if _in_the_way[here if step_x > 0 else here - 1] & ACROSS_X != 0:
					return false
			elif _in_the_way[here if step_z > 0 else here - _box.x] & ACROSS_Z != 0:
				return false
		if crosses_x:
			here += step_x
			next_x += apart_x
		if crosses_y:
			here += step_y
			next_y += apart_y
		if crosses_z:
			here += step_z
			next_z += apart_z
		if here != last and _in_the_way[here] & IN_CELL != 0:
			return false
	return true


## The first solid thing a ray from [param origin] along [param direction]
## runs into, as a [RayHit], or null if it leaves the map or goes
## [param max_distance] cells without meeting one: a cell with a solid piece in
## it, or a piece standing across an edge it crosses, at the edge.
##
## The ray is traced cell by cell through the grid. It enters every cell it
## touches, so unlike [method is_line_clear] it never slips between two blocks
## that meet at a corner.
##
## With [param by_voxel], pieces that wear away are traced voxel by voxel
## through the level's voxels ([VoxelVolume]), and only stop the ray where it
## meets one of their voxels: one that crosses a cell beside them, or through a
## hole, goes on, and one passing a fence goes between its rails. Only a
## round's flight is traced so ([Ballistics]). To sight, cover and a throw's arc
## a piece is its whole cell, or its whole edge, however worn. With
## [param every_block] as well, every piece is traced so, a crate's slats and
## gaps included, and pieces that are only decoration too: only for blood
## ([Blood]), which stains the voxel it meets and touches no rule. A cell or an
## edge whose pieces are all in [param passing], a set of their indices, is
## passed by as if empty: only for the pointer ([method CombatGrid.cast_seen]).
func cast(
	origin: Vector3, direction: Vector3, max_distance := 500.0, by_voxel := false, every_block := false,
	passing := {}
) -> Variant:
	# Work in cell units, where cell c spans [c, c + 1) on each axis: the
	# level's own space, a cell a unit across.
	var from := inverse * origin
	var dir := inverse.basis * direction
	if dir.is_zero_approx():
		return null
	dir = dir.normalized()

	var cell := Vector3i(from.floor())
	var step := Vector3i.ZERO
	var t_max := Vector3(INF, INF, INF)
	var t_delta := Vector3(INF, INF, INF)
	for axis in 3:
		if is_zero_approx(dir[axis]):
			continue
		step[axis] = int(signf(dir[axis]))
		var boundary := cell[axis] + (1 if step[axis] > 0 else 0)
		t_max[axis] = (boundary - from[axis]) / dir[axis]
		t_delta[axis] = absf(1.0 / dir[axis])

	var entered_axis := -1
	var t := 0.0
	while t <= max_distance:
		# Crossing an edge with a piece standing across it.
		if _has_edges and entered_axis >= 0 and entered_axis != 1:
			var came := Vector2i.ZERO
			came[0 if entered_axis == 0 else 1] = step[entered_axis]
			var behind := cell
			behind[entered_axis] -= step[entered_axis]
			var across := rules.pieces_across(LevelData.edge_slot(behind, came))
			if (
				not across.is_empty() and not _all_passed(across, passing)
				and not (by_voxel and (every_block or _all_wear(across)))
			):
				var face := Vector3i.ZERO
				face[entered_axis] = -step[entered_axis]
				return _whole_hit(cell, face, across[across.size() - 1], from + dir * t, direction, origin, true)
		if is_solid(cell):
			var standing := rules.pieces_in(cell)
			var traced := by_voxel and (every_block or _all_wear(standing))
			if not traced and not _all_passed(standing, passing):
				var face := Vector3i.ZERO
				if entered_axis >= 0:
					face[entered_axis] = -step[entered_axis]
				return _whole_hit(cell, face, standing[standing.size() - 1], from + dir * t, direction, origin, false)
		if by_voxel and volume.cell_has_voxels(cell):
			var leave := minf(t_max.x, minf(t_max.y, t_max.z))
			var met: Variant = _trace_cell(cell, from, dir, t, leave, max_distance, every_block, origin, direction)
			if met != null:
				return met
		if _is_leaving_map(cell, step):
			return null
		entered_axis = t_max.min_axis_index()
		t = t_max[entered_axis]
		cell[entered_axis] += step[entered_axis]
		t_max[entered_axis] += t_delta[entered_axis]
	return null


## The box every cell on the map lies within, in world space.
func map_bounds() -> AABB:
	var cells := AABB(Vector3(_bounds_min), Vector3(_bounds_max - _bounds_min + Vector3i.ONE))
	return frame * cells


## How piece [param piece] comes apart, or null if it never does.
func destruction_of(piece: int) -> Destruction:
	if piece < 0 or piece >= data.count():
		return null
	var kind := library.find(data.kind_id(piece))
	return kind.destruction if kind != null else null


## Whether piece [param piece] wears away a few voxels at a time rather than
## breaking whole.
func wears_away(piece: int) -> bool:
	return piece >= 0 and piece < data.count() and _wears[data.kind_at(piece)] != 0


## Every piece a blast reaching [param cells] breaks whatever it is worth: those
## that break but do not wear away, in one of the cells, across an edge with a
## cell either side among them, or on a corner with any of its four cells among
## them, windows included.
func breakable_in(cells: Array[Vector3i]) -> PackedInt32Array:
	var breaking := PackedInt32Array()
	var inside := {}
	for cell in cells:
		inside[cell] = true
		for piece in rules.pieces_at(LevelData.centre_slot(cell)):
			if not wears_away(piece):
				breaking.append(piece)
	for slot in rules.edge_slots() + rules.corner_slots() + rules.window_slots():
		if LevelData.is_centre(slot):
			continue
		for cell in LevelData.cells_of(slot):
			if inside.has(cell):
				for piece in rules.pieces_at(slot):
					if not wears_away(piece):
						breaking.append(piece)
				break
	return breaking


## [param pieces], highest first, each once.
func top_down(pieces: PackedInt32Array) -> PackedInt32Array:
	var seen := {}
	var ordered: Array[int] = []
	for piece in pieces:
		if not seen.has(piece):
			seen[piece] = true
			ordered.append(piece)
	ordered.sort_custom(func(a: int, b: int) -> bool: return data.slot_at(a).y > data.slot_at(b).y)
	return PackedInt32Array(ordered)


## Takes out of the rules every breakable piece stacked on what stood in
## [param slot], up to the first that cannot break, and the pieces across edges
## and on corners left with nothing under them ([method LevelRules.is_unsupported]),
## and returns them in the order they went. They fall whole, to break where they
## land; the rules never wait for them to come down.
func bring_down(slot: Vector3i) -> PackedInt32Array:
	var fell := PackedInt32Array()
	var waiting: Array[Vector3i] = LevelRules.resting_on(slot)
	while not waiting.is_empty():
		var above: Vector3i = waiting.pop_front()
		if not rules.is_unsupported(above):
			continue
		# A copy: taking a piece out of the rules changes their own list.
		var standing := rules.pieces_at(above).duplicate()
		var went := false
		for piece in standing:
			if destruction_of(piece) == null:
				continue
			rules.remove(piece, above)
			fell.append(piece)
			went = true
		if went:
			waiting.append_array(LevelRules.resting_on(above))
	return fell


## Whether every piece in [param pieces] is in [param passing], a set; false
## with none passed.
func _all_passed(pieces: PackedInt32Array, passing: Dictionary) -> bool:
	if passing.is_empty():
		return false
	for piece in pieces:
		if not passing.has(piece):
			return false
	return true


## Whether every piece in [param pieces] wears away.
func _all_wear(pieces: PackedInt32Array) -> bool:
	for piece in pieces:
		if _wears[data.kind_at(piece)] == 0:
			return false
	return true


## A hit on a whole cell or edge: [param cell], entered through [param face],
## met at [param local] in the level's space, struck on [param piece].
func _whole_hit(cell: Vector3i, face: Vector3i, piece: int, local: Vector3, direction: Vector3, origin: Vector3, on_edge: bool) -> RayHit:
	var hit := RayHit.new()
	hit.cell = cell
	hit.face = face
	hit.piece = piece
	hit.on_edge = on_edge
	hit.point = frame * (local)
	hit.direction = direction.normalized()
	hit.distance = origin.distance_to(hit.point)
	return hit


## Where the ray from [param from], in the level's space, along [param dir]
## first meets a voxel in [param cell], between [param enter] and
## [param leave] along it, as a [RayHit]; null if it meets none, or one further
## than [param max_distance]. The voxels of a piece that does not wear away,
## and of one that is only decoration (not solid, or on a corner), are passed
## by, unless [param every_block]: the first is met whole, at its cell or edge,
## and the second stops nothing. Glass stops nothing but [param every_block]:
## a round passes through it (Docs/GLASS.md), and blood stains it.
func _trace_cell(
	cell: Vector3i, from: Vector3, dir: Vector3, enter: float, leave: float, max_distance: float,
	every_block: bool, origin: Vector3, direction: Vector3
) -> Variant:
	var size := float(VoxelVolume.BLOCK)
	# In voxels from here on.
	var start := (from + dir * enter) * size
	var voxel := Vector3i((start + dir * 1e-4).floor())
	var least := cell * VoxelVolume.BLOCK
	voxel = voxel.clamp(least, least + Vector3i.ONE * (VoxelVolume.BLOCK - 1))
	var step := Vector3i.ZERO
	var next_cross := Vector3(INF, INF, INF)
	var cross_spacing := Vector3(INF, INF, INF)
	var t := enter * size
	var end := leave * size
	for axis in 3:
		if is_zero_approx(dir[axis]):
			continue
		step[axis] = int(signf(dir[axis]))
		var boundary := voxel[axis] + (1 if step[axis] > 0 else 0)
		next_cross[axis] = (boundary - from[axis] * size) / dir[axis]
		cross_spacing[axis] = absf(1.0 / dir[axis])
	var entered_on := -1
	# The face the ray came into the cell by, if it did not start inside it.
	if enter > 0.0:
		var nearest := INF
		for axis in 3:
			if step[axis] == 0:
				continue
			var boundary := cell[axis] + (0 if step[axis] > 0 else 1)
			var gap := absf(from[axis] + dir[axis] * enter - boundary)
			if gap < nearest:
				nearest = gap
				entered_on = axis
	while true:
		if volume.is_solid(voxel):
			var piece := volume.owner_at(voxel)
			if every_block or (_stops_rounds(piece) and not volume.is_glass(voxel)):
				var hit := RayHit.new()
				hit.cell = cell
				hit.voxel = voxel
				hit.piece = piece
				hit.point = frame * (from + dir * (t / size))
				hit.direction = direction.normalized()
				hit.distance = origin.distance_to(hit.point)
				if entered_on >= 0:
					hit.face[entered_on] = -step[entered_on]
				if hit.distance > max_distance:
					return null
				return hit
		var axis := next_cross.min_axis_index()
		t = next_cross[axis]
		if t > end + 1e-4:
			return null
		voxel[axis] += step[axis]
		if voxel[axis] < least[axis] or voxel[axis] >= least[axis] + VoxelVolume.BLOCK:
			return null
		next_cross[axis] += cross_spacing[axis]
		entered_on = axis
	return null


## Whether a round stops on a voxel of [param piece]: a solid one that wears
## away. The voxels of one that does not are met whole, at its cell or edge,
## and those of a piece on a corner, only decoration to the fight, never.
func _stops_rounds(piece: int) -> bool:
	if piece < 0:
		return false
	var kind := data.kind_at(piece)
	if _wears[kind] == 0:
		return false
	return rules.is_standing(piece) and not LevelData.is_corner(data.slot_at(piece))


## Lays out what is in the way of sight in every cell ([member _in_the_way]), as the
## map loads.
func _lay_out_sight() -> void:
	# An eye is a unit's height up at most over the highest block there is.
	_box = _bounds_max - _bounds_min + Vector3i(1, 1 + UNIT_HEIGHT, 1)
	_in_the_way.resize(_box.x * _box.y * _box.z)
	_in_the_way.fill(0)
	for cell in rules.solid_cells():
		_set_in_the_way(cell, IN_CELL, true)
	for slot: Vector3i in rules.edge_slots():
		_set_in_the_way(LevelData.cell_of(slot), _side_of(slot), true)


func _set_in_the_way(cell: Vector3i, what: int, there: bool) -> void:
	var index := index_of(cell)
	if index < 0:
		return
	_in_the_way[index] = _in_the_way[index] | what if there else _in_the_way[index] & ~what


## Which of a cell's edges the piece across the edge in [param slot] stands on: that
## of the cell on its least side ([method LevelData.cell_of]) with the next one along.
static func _side_of(slot: Vector3i) -> int:
	return ACROSS_X if slot.x & 1 == 1 else ACROSS_Z


func _is_in_box(at: Vector3i) -> bool:
	return at.x >= 0 and at.y >= 0 and at.z >= 0 and at.x < _box.x and at.y < _box.y and at.z < _box.z


## Works out the steps from every tile on the map afresh: the walking graph, as
## the map loads.
func _build_graph() -> void:
	_graph.clear()
	_stale.clear()
	for tile in tiles():
		_graph[tile] = _walkable_from(tile)


## The steps from [param tile], from the walking graph: as they were last
## worked out, or, for a cell it has none for (one that is no tile, such as
## one a falling unit is in), worked out now and kept. The graph's own array,
## never to be changed.
func _links(tile: Vector3i) -> Array[Vector3i]:
	var links: Variant = _graph.get(tile)
	if links == null:
		links = _walkable_from(tile)
		_graph[tile] = links
	return links


## The tiles one step away from [param tile], worked out from the rules as they
## stand: what the walking graph keeps for it. A diagonal needs both of the
## straight steps beside it to be open, so units cannot squeeze between two
## blocks that touch at a corner, and nothing across any edge round the corner
## it passes.
##
## The graph is kept by what this reads: the cells of the nine columns round
## [param tile], its own and the eight beside it, from
## [constant STEP_READS_BELOW] levels below its own to
## [constant STEP_READS_ABOVE] above, and the edges between those columns from
## its own level to [constant STEP_READS_ABOVE] above. Make it read further and
## [method _on_piece_removed] has to forget further round a change.
func _walkable_from(tile: Vector3i) -> Array[Vector3i]:
	# Each step is worked out once, for a diagonal looks again at the straight
	# steps beside it.
	var steps := {}
	for direction in DIRECTIONS:
		steps[direction] = _step(tile, direction)
	var result: Array[Vector3i] = []
	for direction in DIRECTIONS:
		var next: Variant = steps[direction]
		if next == null:
			continue
		if direction.x != 0 and direction.y != 0:
			if steps[Vector2i(direction.x, 0)] == null or steps[Vector2i(0, direction.y)] == null:
				continue
			if _has_edges and _corner_blocked(tile, next, direction):
				continue
		result.append(next)
	return result


## Forgets the steps from every cell whose steps read [param slot], which a
## piece has just left ([signal LevelRules.removed]), to be worked out again
## ([method _catch_up]). While another piece still stands there, nothing has
## changed for them; and no step reads a corner, nor a window.
func _on_piece_removed(piece: int, slot: Vector3i) -> void:
	if LevelData.is_corner(slot) or rules.is_window(piece):
		return
	var cell := LevelData.cell_of(slot)
	if LevelData.is_centre(slot):
		if not rules.is_solid(cell):
			_set_in_the_way(cell, IN_CELL, false)
			_forget(cell, cell, cell.y - STEP_READS_ABOVE, cell.y + STEP_READS_BELOW)
	elif not rules.has_edge_slot(slot):
		_set_in_the_way(cell, _side_of(slot), false)
		# An edge is read from the columns round both of its sides, by the tiles
		# at its own level and up to STEP_READS_ABOVE below it.
		_forget(cell, LevelData.other_cell(slot), slot.y - STEP_READS_ABOVE, slot.y)


## Takes the steps from every cell of the columns within one of [param a] or
## [param b], from level [param low] to [param high], out of the walking graph,
## and marks them to be worked out again.
func _forget(a: Vector3i, b: Vector3i, low: int, high: int) -> void:
	if _stale.is_empty():
		_catch_up.call_deferred()
	for x in range(mini(a.x, b.x) - 1, maxi(a.x, b.x) + 2):
		for z in range(mini(a.z, b.z) - 1, maxi(a.z, b.z) + 2):
			for y in range(low, high + 1):
				var cell := Vector3i(x, y, z)
				_graph.erase(cell)
				_stale[cell] = true


## Works the steps out again from every tile among the cells forgotten since it
## last ran: at the end of the frame the pieces went in, or as the next search
## begins, so no search reads steps a change has made wrong.
func _catch_up() -> void:
	if _stale.is_empty():
		return
	for cell: Vector3i in _stale:
		if is_tile(cell):
			_graph[cell] = _walkable_from(cell)
	_stale.clear()


## The tile reached by stepping from [param from] toward [param direction],
## or null if the climb, drop, headroom or edge rules forbid it.
func _step(from: Vector3i, direction: Vector2i) -> Variant:
	for rise in range(MAX_CLIMB, -MAX_DROP - 1, -1):
		var to := from + Vector3i(direction.x, rise, direction.y)
		if not is_tile(to):
			continue
		var crossing: Variant = _crossing(from, to, direction)
		if crossing != null and _is_clear(from, to, (crossing as Vector2i).y):
			return to
	return null


## How a unit stepping from [param from] to [param to] crosses the edge
## between their columns, as [code]Vector2i(level, highest)[/code]: the level
## its feet cross at, and the highest level it fills while it does. It crosses
## at the higher of the two tiles, filling that level and the one above it, its
## height. Over a piece a level high standing across the edge there, which
## only one stepping no higher than [constant MAX_CLIMB] above where it stands
## can, it vaults, through the level above the piece: that level must be open
## across the edge, and it fills nothing higher, so it vaults through a window
## with wall above it. Null if the edge is blocked: anything else standing
## across it in the levels it fills. A diagonal crosses no single edge
## ([method _corner_blocked]).
func _crossing(from: Vector3i, to: Vector3i, direction: Vector2i) -> Variant:
	var top := maxi(from.y, to.y)
	if not _has_edges or (direction.x != 0 and direction.y != 0):
		return Vector2i(top, top + UNIT_HEIGHT - 1)
	var column := Vector3i(from.x, 0, from.z)
	if rules.has_edge(column + Vector3i.UP * top, direction):
		top += 1
		if top - from.y > MAX_CLIMB:
			return null
		if rules.has_edge(column + Vector3i.UP * top, direction):
			return null
		return Vector2i(top, top)
	for y in range(top, top + UNIT_HEIGHT):
		if rules.has_edge(column + Vector3i.UP * y, direction):
			return null
	return Vector2i(top, top + UNIT_HEIGHT - 1)


## Whether a diagonal step from [param from] to [param to] toward
## [param direction] would pass a piece standing across any of the four edges
## round the corner it passes through, at any level the unit fills crossing
## it: it never steps over one diagonally.
func _corner_blocked(from: Vector3i, to: Vector3i, direction: Vector2i) -> bool:
	var top := maxi(from.y, to.y)
	var along_x := Vector2i(direction.x, 0)
	var along_z := Vector2i(0, direction.y)
	for y in range(top, top + UNIT_HEIGHT):
		var here := Vector3i(from.x, y, from.z)
		if (
			rules.has_edge(here, along_x) or rules.has_edge(here, along_z)
			or rules.has_edge(here + Vector3i(direction.x, 0, 0), along_z)
			or rules.has_edge(here + Vector3i(0, 0, direction.y), along_x)
		):
			return true
	return false


## Whether pieces across edges block a sight line crossing the boundaries
## [param crossed] (axes, at once) out of [param before], each toward
## [param step]. Crossing several at once, it could have gone either side of
## the corner or edge it passed exactly through, so it is blocked only if it
## would be whichever order it crossed them in.
func _edges_block(before: Vector3i, crossed: PackedInt32Array, step: Vector3i) -> bool:
	if not (0 in crossed or 2 in crossed):
		return false
	for order in _orders(crossed):
		var cell := before
		var blocked := false
		for axis in order:
			if axis != 1:
				var way := Vector2i(step.x if axis == 0 else 0, step.z if axis == 2 else 0)
				if rules.has_edge(cell, way):
					blocked = true
					break
			cell[axis] += step[axis]
		if not blocked:
			return false
	return true


## Every order [param axes] can be taken in.
static func _orders(axes: PackedInt32Array) -> Array[PackedInt32Array]:
	var found: Array[PackedInt32Array] = []
	if axes.size() <= 1:
		found.append(axes)
		return found
	for place in axes.size():
		var rest := axes.duplicate()
		rest.remove_at(place)
		for tail in _orders(rest):
			var order := PackedInt32Array([axes[place]])
			order.append_array(tail)
			found.append(order)
	return found


## Whether a ray stepping [param step] through the grid from [param cell] is
## outside the map and heading away from it, and so can never meet a block.
func _is_leaving_map(cell: Vector3i, step: Vector3i) -> bool:
	for axis in 3:
		if cell[axis] < _bounds_min[axis] and step[axis] <= 0:
			return true
		if cell[axis] > _bounds_max[axis] and step[axis] >= 0:
			return true
	return false


## Whether both columns are open for the whole climb or drop between
## [param from] and [param to], up to [param highest], the highest level the
## unit fills crossing between them ([method _crossing]).
func _is_clear(from: Vector3i, to: Vector3i, highest: int) -> bool:
	for y in range(from.y, highest + 1):
		if is_solid(Vector3i(from.x, y, from.z)):
			return false
	for y in range(to.y, highest + 1):
		if is_solid(Vector3i(to.x, y, to.z)):
			return false
	return true