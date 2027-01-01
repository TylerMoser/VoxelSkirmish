## The battlefield on the map: the [Board] the rules read, over the map's level
## ([VoxelLevel]), and what only a player's game needs besides, picking tiles with
## the pointer and showing the floor a unit is on.
##
## Everything here that asks the rules a question only passes it on to
## [member board], which says how tiles, steps and rays go. A [Battle] has a board
## of its own and no grid: it needs no map.
class_name CombatGrid
extends Node

## Emitted when a round strikes a solid cell, with the environmental damage
## behind it, and what the battle says it broke, null where there is no battle.
## What a strike does to the cell is up to the terrain: the grid only reports it.
signal terrain_struck(hit: Board.RayHit, damage: int, toll: Toll)
## Emitted when a blast goes off at [param origin], with every cell it
## reaches, solid or not, the environmental damage behind it, how hard it
## throws debris about, as a [Blast] force, and what the battle says it broke. As
## with a strike, what it does to the cells is up to the terrain.
signal terrain_blasted(origin: Vector3, cells: Array[Vector3i], damage: int, force: float, toll: Toll)
## Emitted as every round lands, hit or miss, with the line it flew along and
## the environmental damage behind it, for what lies along that line that a
## round tears through and flies on past: never terrain, which only
## [signal terrain_struck] reports, but loose voxel models ([VoxelBody]) and glass,
## which is what the battle says broke if there is one.
signal round_flown(from: Vector3, to: Vector3, damage: int, toll: Toll)

## The board's, for everything that reads the grid.
const RayHit = Board.RayHit
const Reach = Board.Reach
const UNIT_HEIGHT := Board.UNIT_HEIGHT

@export var level_path: NodePath = ^"../Level"

## The rules of the battlefield, and who is on it.
var board: Board
## The voxels of everything that wears away, kept by the map's
## [TerrainDestruction], which gives it as it is ready.
var voxels: VoxelTerrain
## The level the grid reads.
var level: VoxelLevel
## The coins the battle says pieces now breaking leave, by piece, each as
## [code][id, tile][/code], for [Coins] to show as each is seen to break.
var coins_due := {}
## The fog of war over the battle, which the map's [FogOfWar] gives as it is ready.
## Null in a battle fought without.
var fog: FogOfWar
## The map's [CameraRig], which gives itself as it is ready: the floor is changed for the
## tactical view alone, whatever other camera has the screen.
var tactical_rig: CameraRig


func _ready() -> void:
	level = get_node_or_null(level_path) as VoxelLevel
	if level == null:
		push_error("CombatGrid: no VoxelLevel at '%s'." % level_path)
		return
	if level.rules == null:
		push_error("CombatGrid: the level at '%s' is scenery, or has no pieces." % level_path)
		return
	var before := board
	board = Board.new(level.data, level.library, level.rules, level.volume, level.global_transform)
	# Readied again (a probe taking up rules made afresh), it keeps who is on it.
	if before != null:
		for each in before.combatants:
			board.take_on(each)
		board.fog = before.fog


## The unit the battle calls [param id], or null once it is gone.
func unit(id: int) -> Unit:
	for each in board.combatants:
		if each.id == id:
			return Unit.of(each)
	return null


## Whether the player is shown [param unit], not hidden from them by the fog of war
## ([method FogOfWar.shows]).
func shows(unit: Unit) -> bool:
	return fog == null or fog.shows(unit)


func is_solid(cell: Vector3i) -> bool:
	return board.is_solid(cell)


func has_edge(cell: Vector3i, direction: Vector2i) -> bool:
	return board.has_edge(cell, direction)


func is_tile(cell: Vector3i) -> bool:
	return board.is_tile(cell)


## Every tile on the map.
func tiles() -> Array[Vector3i]:
	return board.tiles()


## World position of the centre of [param cell].
func cell_center(cell: Vector3i) -> Vector3:
	return board.cell_center(cell)


## World position of the floor at the centre of [param tile].
func tile_position(tile: Vector3i) -> Vector3:
	return board.tile_position(tile)


## The tile whose floor is at, or just below, [param world_position].
func tile_at(world_position: Vector3) -> Vector3i:
	return board.tile_at(world_position)


## The first tile at or below [param cell], or null ([method Board.tile_under]).
func tile_under(cell: Vector3i) -> Variant:
	return board.tile_under(cell)


## Tiles standing units occupy, except [param except]'s own, as a set.
func occupied_tiles(except: Unit = null) -> Dictionary:
	return board.occupied_tiles(except.state if except != null else null)


func neighbours(tile: Vector3i) -> Array[Vector3i]:
	return board.neighbours(tile)


func find_reachable(
	start: Vector3i, max_steps: int, blocked: Dictionary = {}, bodies: Dictionary = {}
) -> Board.Reach:
	return board.find_reachable(start, max_steps, blocked, bodies)


func vaults_along(start: Vector3i, path: Array[Vector3i]) -> PackedFloat32Array:
	return board.vaults_along(start, path)


func is_line_clear(from: Vector3i, to: Vector3i) -> bool:
	return board.is_line_clear(from, to)


## The box every cell on the map lies within, in world space.
func map_bounds() -> AABB:
	return board.map_bounds()


## The first solid thing a ray runs into ([method Board.cast]).
func cast(
	origin: Vector3, direction: Vector3, max_distance := 500.0, by_voxel := false, every_block := false,
	passing := {}
) -> Variant:
	return board.cast(origin, direction, max_distance, by_voxel, every_block, passing) if board != null else null


## The tile whose floor a ray first lands on, or null if the ray hits the side
## of a block or nothing at all. The pieces cut away from the view are passed
## by ([method cast_seen]): what is clicked is what is seen.
func pick_tile(origin: Vector3, direction: Vector3, max_distance := 500.0) -> Variant:
	var hit: Variant = cast_seen(origin, direction, max_distance)
	if hit == null:
		return null
	var landed := hit as Board.RayHit
	# Only a hit on the top face counts as clicking the floor above.
	if not landed.on_edge and landed.face == Vector3i.UP and is_tile(landed.cell + Vector3i.UP):
		return landed.cell + Vector3i.UP
	return null


## The first solid thing a ray runs into that the view shows, as [method cast]
## finds it, but passing by every piece cut away from the view
## ([method VoxelLevel.cut_away]), as if it were not there. Only for the
## pointer, a click or the camera taking hold of the ground: sight, shots,
## throws and blood still meet every piece.
func cast_seen(origin: Vector3, direction: Vector3, max_distance := 500.0) -> Variant:
	var passing: Dictionary = level.cutaway.pieces if level != null and level.cutaway != null else {}
	return cast(origin, direction, max_distance, false, false, passing)


## Changes the floor the view is cut away from, if it must, for the units
## standing with their feet at [param feet] to be seen, as the game gives them
## its focus: an enemy acting, a squad member selected, anyone lined up as a
## target. First none is left hidden with what is cut away
## ([method VoxelLevel.reveal]). Then each inside a building
## ([method VoxelLevel.is_under_building]) and out of the camera's sight
## ([method _is_seen]) has the view cut down to their floor, the lowest of the
## level's floors above the tile they stand on, or failing that the next floor
## down, and so on: the first that shows them and hides none of the others. A
## unit no floor shows, as one behind a tree, leaves it be. Only for show.
## Nothing is changed while the level is shown whole ([method VoxelLevel.show_whole]):
## there is no floor to see past from down among the units.
## Returns whether it changed the floor.
func show_floor_of(feet: Array[Vector3]) -> bool:
	if level == null or level.rules == null or level.cutaway_heights.is_empty() or level.is_shown_whole():
		return false
	var changed := false
	for at in feet:
		changed = level.reveal(at) or changed
	var camera := tactical_rig.camera() if tactical_rig != null else null
	if camera == null and is_inside_tree():
		camera = get_viewport().get_camera_3d()
	if camera == null:
		return changed
	var heights := level.floor_heights()
	for at in feet:
		var tile := tile_at(at)
		if not level.is_under_building(tile) or _is_seen(at, camera, level.cutaway):
			continue
		# Their floor first, then each below it.
		var tries: Array[int] = []
		for height in heights:
			if height > tile.y:
				tries.append(height)
				break
		for index in range(heights.size() - 1, -1, -1):
			if heights[index] <= tile.y:
				tries.append(heights[index])
		for height in tries:
			if height == level.cut_level():
				continue
			var cut := level.cutaway_from(height)
			if _hides_any(cut, feet) or not _is_seen(at, camera, cut):
				continue
			level.cut_away(height)
			changed = true
			break
	return changed


## Changes the floor, if it must, for both ends of [param shot] to be seen as
## [param shooter] takes it ([method show_floor_of]): the shooter where it
## stands and where it steps out to, and the target where it stands and where
## the shot sees it leaning out. Every shot fired asks it, the squad's, the
## enemies' and reactions'.
func show_shot(shooter: Unit, shot: LineOfSight.Shot) -> bool:
	var feet: Array[Vector3] = [
		shooter.global_position,
		tile_position(shot.from),
		shot.target.position,
		tile_position(shot.seen_at),
	]
	return show_floor_of(feet)


## Whether a unit standing with its feet at [param feet] is in sight of
## [param camera] with [param cut] cut away (null for nothing): whether a line
## from its feet, its middle or its head back along the camera's view, as far
## as the camera's height, meets no solid piece. The view's way, not the
## camera's place, as the camera is about to turn its focus there.
func _is_seen(feet: Vector3, camera: Camera3D, cut: LevelCutaway) -> bool:
	var passing: Dictionary = cut.pieces if cut != null else {}
	var toward := camera.global_basis.z
	# As high as it is, or as it will be: zoomed far in, it sits back for somebody high up.
	var top := camera.global_position.y
	if tactical_rig != null:
		top = maxf(top, tactical_rig.height_over(feet))
	for lift in [0.3, 1.0, 1.7]:
		var point: Vector3 = feet + Vector3.UP * lift
		var reach := 200.0
		if toward.y > 0.05:
			reach = maxf(top - point.y, 0.0) / toward.y
		if cast(point, toward, reach, false, false, passing) == null:
			return true
	return false


## Whether [param cut] would hide a unit standing at any of [param feet].
func _hides_any(cut: LevelCutaway, feet: Array[Vector3]) -> bool:
	for at in feet:
		if cut.covers_point(level.to_local(at)):
			return true
	return false


## Reports a round striking the solid cell [param hit] ran into, with
## [param damage] environmental damage behind it and [param toll] what it broke,
## as [signal terrain_struck]. Without a toll the terrain works out what breaks,
## as for a probe.
func strike(hit: Board.RayHit, damage: int, toll: Toll = null) -> void:
	_expect_coins(toll)
	terrain_struck.emit(hit, damage, toll)


## Reports a blast going off at [param origin] and reaching [param cells],
## with [param damage] environmental damage behind it, [param force] to throw
## debris about with and [param toll] what it broke, as [signal terrain_blasted].
func blast(origin: Vector3, cells: Array[Vector3i], damage: int, force: float, toll: Toll = null) -> void:
	_expect_coins(toll)
	terrain_blasted.emit(origin, cells, damage, force, toll)


## Reports a round flying from [param from] to [param to] with [param damage]
## environmental damage behind it and [param toll] what it broke, as
## [signal round_flown].
func fly(from: Vector3, to: Vector3, damage: int, toll: Toll = null) -> void:
	round_flown.emit(from, to, damage, toll)


func _expect_coins(toll: Toll) -> void:
	if toll == null:
		return
	for coin: Array in toll.coins:
		coins_due[coin[2]] = [coin[0], coin[1]]
