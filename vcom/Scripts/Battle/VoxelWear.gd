## How the level's voxels wear: which of them a round's bite ([method chip]), a
## blast's crater ([method crater]) or a breaking piece ([method take_piece],
## [method roughen_hole]) takes, what that cuts loose, and which pieces it leaves
## worn past standing. It takes them out of the [VoxelVolume] and says what went;
## it draws nothing and makes no debris, so a server wears its level by it exactly
## as a player's game does ([VoxelTerrain], which shows what went as lumps).
##
## The level's voxels are one grid, whatever the cells and chunks they are
## kept in, so a bite or a crater is one round shape across however many
## pieces and chunks it reaches, and what it cuts loose is found across them
## too: a lump hanging off one piece, held only by another that is itself cut
## off, drops with it.
##
## To the rules a piece is whole until it is worn past standing: less than its
## destruction's [member VoxelDestruction.collapse_below] of its voxels left,
## or, holding something up, nothing joining its bottom to its top any more,
## as a tree's trunk shot through ([method holds_up]). Which pieces those are is
## in what each of these returns ([member Loss.broken]); breaking them is the
## caller's. The edges of the hole a broken piece leaves are worn a little into
## the pieces round it ([method roughen_hole]), so it leaves a ragged hole, not a
## clean cube. The level's bottom layer never breaks, and is only ever worn
## [constant FLOOR_DEPTH] voxels deep, since a unit stands on the top of its
## tile whatever is under its feet.
##
## Nothing is drawn at random here but by the seed each call is given, so the
## same calls on the same level take the same voxels wherever they are made.
## Which pieces break is still only ever the [Battle]'s to say: every player's
## game breaks those it is told of, whatever its own voxels say.
##
## Glass ([member VoxelVolume.glass_counts]) holds nothing up: a piece's glass
## never counts toward keeping it standing, and no search for what holds a voxel
## on passes through glass. Once a piece loses a voxel of its glass all of it goes
## at once ([member Loss.panes]). A round flying through it, a blast near it or a
## unit passing through a window shatter it too ([method glass_along],
## [method glass_near], [method glass_passing]). A window is the same to the rules
## whole or broken, but its glass takes its share of a bite while it is there, so
## a server shatters it when a player's game does.
class_name VoxelWear
extends RefCounted

const VOXEL := VoxelShape.SCALE
const HALF := Vector3(0.5, 0.5, 0.5)

## How deep, in voxels from its top, the level's bottom layer can be worn. Its
## tiles' floor stays at the top of the layer, where a unit stands, so a deep
## crater would leave the unit standing on air.
const FLOOR_DEPTH := 4
## How far from where a round strikes the voxels it breaks off can be, as many
## times as far as its bite would reach into a solid block, and never further
## than [constant BITE_REACH] cells: a round striking a thin trunk takes a
## slice of it, not the whole trunk from top to bottom.
const BITE_SPREAD := 2.0
const BITE_REACH := 0.5
## How far round its edge a bite or a crater wanders in and out, as a share of
## its size, and how many bumps it has across its size: so it is not a perfect
## ball.
const ROUGHNESS := 0.2
const BUMPS := 2.5
## How many voxels a search for what a voxel holds on to looks through before
## it takes the voxel to be held: a quarter of a block. Anything bigger cut off
## is a piece, or part of one, that the rules bring down whole, as a tree's
## crown falls with its trunk shot through.
const HOLD_SEARCH := 1024
## How far into the pieces round it, in voxels, the edges of the hole a
## breaking piece leaves are worn, and how far that wanders in and out, so
## the hole is ragged rather than a clean cube; and how close together the
## wanderings are, in cells.
const RIM_DEPTH := 1.5
const RIM_WANDER := 1.2
const RIM_BUMPS := 4.0
## How far from where a blast goes off, in cells, it shatters every pane of
## glass, beyond what its cells reach: XCOM 2's three tiles.
const GLASS_BLAST_REACH := 3.0


## What a bite, a crater or a hole's rim took of the level.
class Loss:
	## The pieces now worn past standing, which must break, by index.
	var broken := PackedInt32Array()
	## What was broken off, but glass; what that left holding on to nothing,
	## which drops; the glass broken off; and the rest of the panes it was of,
	## which shatter whole.
	var taken := Taken.new()
	var loose := Taken.new()
	var glass := Taken.new()
	var panes := Taken.new()

	func is_empty() -> bool:
		return taken.size() == 0 and glass.size() == 0

	## The box round what was broken off, in the level's space.
	func box() -> AABB:
		var least := Vector3i.MAX
		var most := Vector3i.MIN
		for list: PackedInt32Array in [taken.voxels, glass.voxels]:
			for index in range(0, list.size(), 3):
				var at := Vector3i(list[index], list[index + 1], list[index + 2])
				least = least.min(at)
				most = most.max(at)
		return AABB(Vector3(least) * VOXEL, Vector3(most - least + Vector3i.ONE) * VOXEL)


## Voxels of the level found near a point, as places in its grid, three
## numbers each, and how near each is, roughened, as a score.
class Found:
	var voxels := PackedInt32Array()
	var scores := PackedFloat32Array()

	func add(at: Vector3i, score: float) -> void:
		voxels.append(at.x)
		voxels.append(at.y)
		voxels.append(at.z)
		scores.append(score)

	func voxel(pick: int) -> Vector3i:
		return Vector3i(voxels[pick * 3], voxels[pick * 3 + 1], voxels[pick * 3 + 2])

	## The [param count] voxels scoring least, by place in the lists.
	func least(count: int) -> PackedInt32Array:
		var picks := PackedInt32Array()
		if scores.is_empty() or count <= 0:
			return picks
		var sorted := scores.duplicate()
		sorted.sort()
		var limit := sorted[mini(count, sorted.size()) - 1]
		for index in scores.size():
			if scores[index] <= limit and picks.size() < count:
				picks.append(index)
		return picks

	## Every voxel scoring under [param limit], by place in the lists.
	func under(limit: float) -> PackedInt32Array:
		var picks := PackedInt32Array()
		for index in scores.size():
			if scores[index] < limit:
				picks.append(index)
		return picks


## Voxels gone from the level: each by its place in the grid, three numbers each,
## with the place of its colour in the level's palette, the piece it was of and
## whether it was glass.
class Taken:
	var voxels := PackedInt32Array()
	var places := PackedByteArray()
	var glass := PackedByteArray()
	## The piece each was of.
	var owners := PackedInt32Array()

	func add(at: Vector3i, place: int, owner: int, is_pane := false) -> void:
		voxels.append(at.x)
		voxels.append(at.y)
		voxels.append(at.z)
		places.append(place)
		owners.append(owner)
		glass.append(1 if is_pane else 0)

	func size() -> int:
		return places.size()

	func voxel(index: int) -> Vector3i:
		return Vector3i(voxels[index * 3], voxels[index * 3 + 1], voxels[index * 3 + 2])

	func is_glass(index: int) -> bool:
		return index < glass.size() and glass[index] != 0


## Where the level's voxels are in the world: a voxel's place, counted in
## voxels, to the world.
var voxel_frame := Transform3D.IDENTITY
## How far the edge last roughened wanders in and out, in cells ([method roughen]).
var bump_size := 0.0

var _data: LevelData
var _rules: LevelRules
var _volume: VoxelVolume
## Where the level stands in the world, and back.
var _frame := Transform3D.IDENTITY
var _inverse := Transform3D.IDENTITY
## Voxels lower than this in the level's grid are never worn: the bottom
## layer's, below [constant FLOOR_DEPTH] of its top.
var _floor_limit := 0
## The top of the bottom layer, in voxels.
var _floor_top := 0
## How each of the level's kinds wears away, by its place in the level's
## kinds; null for one that does not.
var _kind_wear: Array[VoxelDestruction] = []
## What roughens bites and craters, reseeded for each.
var _noise := FastNoiseLite.new()
var _bump_scale := 1.0


func _init(data: LevelData, library: PieceLibrary, rules: LevelRules, volume: VoxelVolume, frame: Transform3D) -> void:
	_data = data
	_rules = rules
	_volume = volume
	_frame = frame
	_inverse = frame.affine_inverse()
	voxel_frame = frame * Transform3D(Basis.from_scale(Vector3.ONE * VOXEL), Vector3.ZERO)
	_floor_top = (_rules.bottom + 1) * VoxelVolume.BLOCK
	_floor_limit = _floor_top - FLOOR_DEPTH
	for id in data.kinds:
		var kind := library.find(StringName(id))
		_kind_wear.append(kind.destruction as VoxelDestruction if kind != null else null)
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0


## How piece [param piece] wears away, or null if it does not, or is no piece.
func destruction_of(piece: int) -> VoxelDestruction:
	if piece < 0 or piece >= _data.count():
		return null
	return _kind_wear[_data.kind_at(piece)]


## Breaks off the voxels nearest where [param hit] struck a piece that wears
## away, so many for each point of [param damage] (the struck piece's
## [member VoxelDestruction.voxels_per_damage]), from whichever pieces they are
## in, out to [constant BITE_SPREAD] times as far as the bite would go into a
## solid block, roughened by [param seed].
func chip(hit: Board.RayHit, damage: int, seed: int) -> Loss:
	var destruction := destruction_of(hit.piece)
	var budget := roundi(damage * destruction.voxels_per_damage) if destruction != null else 0
	if budget <= 0:
		return Loss.new()
	# Half a voxel in, so the voxel struck is the nearest. Into a solid block the
	# bite would be a half ball of budget voxels, which sets how far it reaches
	# and how much its edge is roughened.
	var center := _inverse * (hit.point + hit.direction * VOXEL * 0.5)
	var radius := bite_radius(budget)
	roughen(radius, seed)
	var found := Found.new()
	_gather(center, minf(radius * BITE_SPREAD, BITE_REACH), 1.0, found)
	return _wear_away(found, found.least(budget))


## Blows a crater round [param origin], in the world, where a blast doing
## [param damage] environmental damage goes off, in every piece that wears away
## within [param cells], the cells the blast reaches: every voxel within its
## piece's [method VoxelDestruction.crater_radius] of it, roughened by
## [param seed].
##
## The bottom of the map, only ever worn [constant FLOOR_DEPTH] deep, is blown
## into a bowl instead: as wide as the ball is where it meets the ground, and
## [constant FLOOR_DEPTH] deep in the middle, under where the blast went off.
func crater(origin: Vector3, cells: Array[Vector3i], damage: int, seed: int) -> Loss:
	var largest := crater_radius(damage)
	if largest <= 0.0 or cells.is_empty():
		return Loss.new()
	roughen(largest, seed)
	var inside := cell_box(cells)
	var local := _inverse * origin
	var found := Found.new()
	# Above the floor, a ball; each voxel goes by its own piece's crater.
	_gather(local, largest + bump_size, largest, found, 1.0, -INF, inside, -1, damage)
	var ground := float(_floor_top) * VOXEL
	var across := sqrt(maxf(largest * largest - pow(local.y - ground, 2.0), 0.0))
	if across > 0.0:
		var under := Vector3(local.x, ground, local.z)
		_gather(under, across + bump_size, across, found, across / (FLOOR_DEPTH * VOXEL), across - bump_size, inside, 1, damage)
	return _wear_away(found, found.under(1.0))


## How far the crater of a blast doing [param damage] reaches into the piece of
## this level it reaches furthest into.
func crater_radius(damage: int) -> float:
	var largest := 0.0
	for destruction in _kind_wear:
		if destruction != null:
			largest = maxf(largest, destruction.crater_radius(damage))
	return largest


## Takes piece [param piece] out of the level's voxels, all it has left, as it
## breaks or falls, and returns that.
func take_piece(piece: int) -> Taken:
	var taken := Taken.new()
	var voxels := _volume.voxels_of(piece)
	var wanted := PackedInt32Array()
	wanted.resize(voxels.size() * 3)
	for at in voxels.size():
		wanted[at * 3] = int(voxels[at].x)
		wanted[at * 3 + 1] = int(voxels[at].y)
		wanted[at * 3 + 2] = int(voxels[at].z)
	var places := PackedByteArray()
	var owners := PackedInt32Array()
	var glass := PackedByteArray()
	_volume.remove_many(wanted, places, owners, glass)
	# Glass buries nothing, so nothing it touched is laid bare by its going.
	var bare := PackedInt32Array()
	for at in places.size():
		if places[at] == 0:
			continue
		var voxel := Vector3i(wanted[at * 3], wanted[at * 3 + 1], wanted[at * 3 + 2])
		taken.add(voxel, places[at], owners[at], glass[at] != 0)
		if glass[at] == 0:
			bare.append(voxel.x)
			bare.append(voxel.y)
			bare.append(voxel.z)
	_volume.lay_bare_box(_data.slot_at(piece), bare)
	return taken


## Wears a ragged rim round the hole the piece in [param slot] left as it
## broke: up to [constant RIM_DEPTH] voxels into every piece round it that
## wears away, wandering in and out by [param seed], so the hole a block leaves
## is not a clean cube. What it wears off drops away; nothing it wears is worn
## past standing by it, as the rules decide that only as a round or blast lands.
func roughen_hole(slot: Vector3i, seed: int) -> Loss:
	var loss := Loss.new()
	var origin := LevelData.voxel_origin(slot)
	var reach := ceili(RIM_DEPTH + RIM_WANDER)
	var least := origin - Vector3i.ONE * reach
	var most := origin + Vector3i.ONE * (VoxelVolume.BLOCK - 1 + reach)
	least.y = maxi(least.y, _floor_limit)
	_noise.seed = seed
	var hole := AABB(Vector3(origin), Vector3.ONE * VoxelVolume.BLOCK)
	for x in range(least.x, most.x + 1):
		for z in range(least.z, most.z + 1):
			for y in range(least.y, most.y + 1):
				var voxel := Vector3i(x, y, z)
				var middle := Vector3(voxel) + HALF
				if hole.has_point(middle):
					continue
				var distance := middle.distance_to(middle.clamp(hole.position, hole.end))
				if distance > RIM_DEPTH + RIM_WANDER:
					continue
				# Glass is never worn ragged: it holds nothing to be roughened.
				if not _volume.is_opaque(voxel):
					continue
				var piece := _volume.owner_at(voxel)
				if destruction_of(piece) == null:
					continue
				var wander := _noise.get_noise_3dv(middle * VOXEL * RIM_BUMPS) * RIM_WANDER
				if distance + wander >= RIM_DEPTH:
					continue
				var place := _volume.remove(voxel)
				if place != 0:
					loss.taken.add(voxel, place, piece)
	if loss.taken.size() > 0:
		_volume.lay_bare(loss.taken.voxels)
		_drop_loose(loss.taken.voxels, loss.loose)
	return loss


## Whether what is left of piece [param piece] can still hold up whatever
## stands on it: nothing does, or some run of its own voxels, never glass,
## still joins the bottom of its box to the top. A tree's trunk shot through holds up its crown
## no longer, however much of the rest of it is left. Searched from every voxel
## along the bottom, upward first, until one reaches the top. What stands on a
## piece in a cell's middle is the cell above; on an edge, the edge above; on a
## corner, the corner above or an edge above whose end rests on it.
func holds_up(piece: int) -> bool:
	var slot := _data.slot_at(piece)
	var above := slot + Vector3i.UP
	if not _rules.has_slot(above) and not _holds_edge_end(slot):
		return true
	var origin := LevelData.voxel_origin(slot)
	var top := origin.y + VoxelVolume.BLOCK - 1
	var box := AABB(Vector3(origin), Vector3.ONE * VoxelVolume.BLOCK)
	var seen := {}
	var stack: Array[Vector3i] = []
	for at in _volume.voxels_of(piece):
		var voxel := Vector3i(at)
		if voxel.y == origin.y and not _volume.is_glass(voxel):
			stack.append(voxel)
			seen[voxel] = true
	# Up is pushed last, so it is searched first.
	var steps: Array[Vector3i] = [Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK, Vector3i.UP]
	while not stack.is_empty():
		var at: Vector3i = stack.pop_back()
		if at.y == top:
			return true
		for step in steps:
			var next := at + step
			if seen.has(next) or not box.has_point(Vector3(next) + HALF):
				continue
			if _volume.owner_at(next) != piece or _volume.is_glass(next):
				continue
			seen[next] = true
			stack.append(next)
	return false


## Takes every voxel of glass the pieces among [param pieces] have left out of
## the level, and returns them.
func shatter(pieces: PackedInt32Array) -> Taken:
	var taken := Taken.new()
	var wanted := PackedInt32Array()
	for piece in pieces:
		if piece < 0 or piece >= _volume.glass_counts.size() or _volume.glass_counts[piece] <= 0:
			continue
		for at in _volume.glass_of(piece):
			wanted.append(int(at.x))
			wanted.append(int(at.y))
			wanted.append(int(at.z))
	if wanted.is_empty():
		return taken
	var places := PackedByteArray()
	var owners := PackedInt32Array()
	_volume.remove_many(wanted, places, owners)
	for at in places.size():
		if places[at] != 0:
			taken.add(Vector3i(wanted[at * 3], wanted[at * 3 + 1], wanted[at * 3 + 2]), places[at], owners[at], true)
	return taken


## Every piece with glass left that a line from [param from] to [param to], in
## the world, passes, as a round's flight does and a grenade's: every window
## ([member PieceKind.window]) it crosses, across the edge or through the cell it
## stands in at the window's own level, and every other piece whose glass it goes
## through, voxel by voxel.
func glass_along(from: Vector3, to: Vector3) -> PackedInt32Array:
	if from.is_equal_approx(to):
		return PackedInt32Array()
	return _glass_along(_inverse * from, _inverse * to)


## Every piece with glass left within [param reach] cells of [param origin], in
## the world, whatever stands between: what a blast going off there shatters.
func glass_near(origin: Vector3, reach: float) -> PackedInt32Array:
	var local := _inverse * origin
	var pieces := PackedInt32Array()
	for piece in _volume.pieces_with_glass():
		var box := AABB(Vector3(LevelData.voxel_origin(_data.slot_at(piece))) * VOXEL, Vector3.ONE)
		if local.distance_to(local.clamp(box.position, box.end)) <= reach:
			pieces.append(piece)
	return pieces


## Every window with glass left that a unit stepping from tile [param from] to
## tile [param to] passes through: those across the edge between their columns,
## or round the corner a diagonal step passes, from the lower tile's level up to a
## level over the higher one's head, as a vault goes; and one standing in a cell
## of [param to]'s column it walks into.
func glass_passing(from: Vector3i, to: Vector3i) -> PackedInt32Array:
	var pieces := PackedInt32Array()
	var dx := to.x - from.x
	var dz := to.z - from.z
	if (dx == 0 and dz == 0) or absi(dx) > 1 or absi(dz) > 1 or _volume.pieces_with_glass().is_empty():
		return pieces
	var slots: Array[Vector3i] = []
	for y in range(mini(from.y, to.y), maxi(from.y, to.y) + Board.UNIT_HEIGHT + 1):
		var here := Vector3i(from.x, y, from.z)
		if dx != 0 and dz != 0:
			slots.append(LevelData.edge_slot(here, Vector2i(dx, 0)))
			slots.append(LevelData.edge_slot(here, Vector2i(0, dz)))
			slots.append(LevelData.edge_slot(here + Vector3i(dx, 0, 0), Vector2i(0, dz)))
			slots.append(LevelData.edge_slot(here + Vector3i(0, 0, dz), Vector2i(dx, 0)))
		else:
			slots.append(LevelData.edge_slot(here, Vector2i(dx, dz)))
	for height in Board.UNIT_HEIGHT:
		slots.append(LevelData.centre_slot(to + Vector3i.UP * height))
	for slot in slots:
		for piece in _rules.pieces_at(slot):
			if _rules.is_window(piece) and _volume.glass_counts[piece] > 0 and not pieces.has(piece):
				pieces.append(piece)
	return pieces


## Sets bites and craters roughening afresh, from [param seed], for one
## [param size] cells across.
func roughen(size: float, seed: int) -> void:
	_noise.seed = seed
	bump_size = size * ROUGHNESS
	_bump_scale = BUMPS / maxf(size, VOXEL)


## How far the edge of the bite or crater being made wanders in or out at
## [param point], in cells.
func bump(point: Vector3) -> float:
	return _noise.get_noise_3dv(point * _bump_scale) * bump_size


## How far a bite of [param budget] voxels reaches into a solid model, as a
## half ball, in cells.
static func bite_radius(budget: int) -> float:
	return pow(3.0 * budget / TAU, 1.0 / 3.0) * VOXEL


## The box, in the level's space, that [param cells] fill.
static func cell_box(cells: Array[Vector3i]) -> AABB:
	var box := AABB(Vector3(cells[0]), Vector3.ONE)
	for cell in cells:
		box = box.merge(AABB(Vector3(cell), Vector3.ONE))
	return box


## Whether a piece on the corner in [param slot] has the end of an edge piece
## resting on it: one across any of the four edges meeting over it, a window
## among them.
func _holds_edge_end(slot: Vector3i) -> bool:
	for edge in LevelData.edges_at(slot + Vector3i.UP):
		if _rules.has_slot(edge):
			return true
	return false


## Adds to [param found] every voxel of the level within [param reach] cells
## of [param center] (in the level's space) that may be worn: a voxel of a
## piece that wears away, above the floor's [constant FLOOR_DEPTH], each scored
## by how far it is, roughened, over [param scale]. Distance up and down counts
## [param squash] times over, for a crater flatter than a ball. One nearer
## than [param certain] scores nothing at all, however the edge is roughened.
## One outside [param inside], if it has volume, in the level's space, is left
## out; and those above the bottom layer if [param layer] is 1, or in it if -1.
## Given [param damage], a voxel is only worn within its own piece's crater of
## that damage, as pieces of different kinds blast differently.
##
## Only the voxels inside the ball are looked at: each row of a chunk is cut to
## the run of it inside the ball, and only the voxels there are visited.
func _gather(
	center: Vector3, reach: float, scale: float, found: Found, squash := 1.0, certain := -INF,
	inside := AABB(), layer := 0, damage := -1
) -> void:
	var size := float(VoxelVolume.BLOCK)
	var middle := center * size
	var far := reach * size
	var least := Vector3i((middle - Vector3.ONE * far).floor())
	var most := Vector3i((middle + Vector3.ONE * far).floor())
	least.y = maxi(least.y, _floor_limit)
	if layer == 1:
		most.y = mini(most.y, _floor_top - 1)
	elif layer == -1:
		least.y = maxi(least.y, _floor_top)
	if least.y > most.y:
		return
	var limited := inside.has_volume()
	var flatten := squash * squash
	var frame := voxel_frame
	for key in _volume.chunks_in(least, most):
		var chunk: VoxelVolume.Chunk = _volume.chunks[key]
		# Which of the chunk's pieces wear, and how far their craters reach.
		var wears := PackedByteArray()
		var radii := PackedFloat32Array()
		wears.resize(chunk.owners.size() + 1)
		radii.resize(chunk.owners.size() + 1)
		for place in chunk.owners.size():
			var how := destruction_of(chunk.owners[place])
			if how != null:
				wears[place + 1] = 1
				radii[place + 1] = how.crater_radius(damage) if damage >= 0 else reach
		var origin := chunk.origin
		var low := (least - origin).clamp(Vector3i.ZERO, Vector3i.ONE * VoxelVolume.MASK)
		var high := (most - origin).clamp(Vector3i.ZERO, Vector3i.ONE * VoxelVolume.MASK)
		var rows := chunk.rows_x
		var slots := chunk.slots
		for y in range(low.y, high.y + 1):
			var across_y := origin.y + y + 0.5 - middle.y
			for z in range(low.z, high.z + 1):
				var row := rows[z + (y << VoxelVolume.SHIFT)]
				if row == 0:
					continue
				var across_z := origin.z + z + 0.5 - middle.z
				var left := far * far - across_z * across_z - across_y * across_y * flatten
				if left < 0.0:
					continue
				var half_run := sqrt(left)
				var first := maxi(ceili(middle.x - half_run - 0.5) - origin.x, low.x)
				var last := mini(floori(middle.x + half_run - 0.5) - origin.x, high.x)
				if first > last:
					continue
				var run := row & ((1 << (last + 1)) - 1) & ~((1 << first) - 1)
				var row_at := (z << VoxelVolume.SHIFT) + (y << (VoxelVolume.SHIFT * 2))
				while run != 0:
					var low_bit := run & -run
					run ^= low_bit
					var x: int = ChunkMesher.BIT[low_bit % 67]
					var slot := slots[row_at + x]
					if slot == 0 or wears[slot] == 0:
						continue
					var across_x := origin.x + x + 0.5 - middle.x
					var distance := sqrt(across_x * across_x + across_z * across_z + across_y * across_y * flatten) / size
					if distance > reach:
						continue
					var voxel := origin + Vector3i(x, y, z)
					if limited and not inside.has_point((Vector3(voxel) + HALF) / size):
						continue
					var score := 0.0
					if damage >= 0:
						# Each piece is cratered as far as its own kind blasts.
						var own := radii[slot]
						if distance > own + bump_size:
							continue
						if distance >= own - bump_size:
							score = (distance + bump(frame * (Vector3(voxel) + HALF))) / own
					elif distance >= certain:
						score = (distance + bump(frame * (Vector3(voxel) + HALF))) / scale
					found.add(voxel, score)


## Takes the voxels of [param found] at [param picks], then everything those
## leave holding on to nothing ([method _drop_loose]) and the rest of any pane it
## took glass of, and says which pieces that leaves worn past standing.
func _wear_away(found: Found, picks: PackedInt32Array) -> Loss:
	var loss := Loss.new()
	var wanted := PackedInt32Array()
	wanted.resize(picks.size() * 3)
	for at in picks.size():
		var pick := picks[at]
		wanted[at * 3] = found.voxels[pick * 3]
		wanted[at * 3 + 1] = found.voxels[pick * 3 + 1]
		wanted[at * 3 + 2] = found.voxels[pick * 3 + 2]
	var places := PackedByteArray()
	var owners := PackedInt32Array()
	var glass := PackedByteArray()
	_volume.remove_many(wanted, places, owners, glass)
	var lost := {}
	var shattered := {}
	for at in places.size():
		if places[at] == 0:
			continue
		var voxel := Vector3i(wanted[at * 3], wanted[at * 3 + 1], wanted[at * 3 + 2])
		if glass[at] != 0:
			loss.glass.add(voxel, places[at], owners[at], true)
			shattered[owners[at]] = true
			continue
		loss.taken.add(voxel, places[at], owners[at])
		lost[owners[at]] = true
	_volume.lay_bare(loss.taken.voxels)
	_drop_loose(loss.taken.voxels, loss.loose)
	for piece in loss.loose.owners:
		lost[piece] = true
	if not shattered.is_empty():
		loss.panes = shatter(PackedInt32Array(shattered.keys()))
	for piece: int in lost:
		if piece < 0 or not _rules.is_standing(piece) or _never_breaks(piece):
			continue
		var destruction := destruction_of(piece)
		if destruction == null:
			continue
		# Glass holds nothing up: only the rest of it counts.
		if _volume.held_count(piece) < destruction.collapse_below * _volume.held_whole(piece) or not holds_up(piece):
			loss.broken.append(piece)
	return loss


## Takes every voxel of the level the voxels at [param removed] (three numbers
## each) leave holding on to nothing into [param dropped].
##
## Each voxel left next to one gone is searched from, through every voxel
## joined to it face to face, whatever piece, cell or chunk it is in, until the
## search reaches one that holds on: the floor below its
## [constant FLOOR_DEPTH], which is never worn, or a piece that does not wear
## away. A search that grows past [constant HOLD_SEARCH] voxels is taken to be
## held: what is bigger is a piece the rules bring down whole. Glass is never
## searched from or through: it holds nothing on, and goes only by shattering
## ([method shatter]).
func _drop_loose(removed: PackedInt32Array, dropped: Taken) -> void:
	if removed.is_empty():
		return
	# 1 held, 2 being searched, 3 loose.
	var known := {}
	# Each chunk's pieces that hold whatever touches them, by slot, worked out
	# once a search first comes into the chunk.
	var anchors := {}
	# Down is taken last, so it is searched first: most voxels are held by the
	# ground under them. Each way's step, and how far it is in a chunk's
	# arrays; a voxel on a chunk's face asks the volume instead.
	var steps: Array[Vector3i] = [Vector3i.UP, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK, Vector3i.DOWN]
	var offsets := PackedInt32Array([VoxelVolume.AREA, -1, 1, -VoxelVolume.SIZE, VoxelVolume.SIZE, -VoxelVolume.AREA])
	var loose: Array[Vector3i] = []
	var stack: Array[Vector3i] = []
	var searched: Array[Vector3i] = []
	var last := VoxelVolume.MASK
	for index in range(0, removed.size(), 3):
		var gone := Vector3i(removed[index], removed[index + 1], removed[index + 2])
		var chunk := _volume.chunk_of(gone)
		var lx := gone.x & last
		var ly := gone.y & last
		var lz := gone.z & last
		var at_index := lx + (lz << VoxelVolume.SHIFT) + (ly << (VoxelVolume.SHIFT * 2))
		var inside := lx > 0 and lx < last and ly > 0 and ly < last and lz > 0 and lz < last
		for way in 6:
			var start := gone + steps[way]
			var solid := false
			if inside:
				solid = chunk.colors[at_index + offsets[way]] != 0
				if solid and chunk.has_glass():
					solid = not chunk.is_glass_at(Vector3i(lx, ly, lz) + steps[way])
			else:
				solid = _volume.is_opaque(start)
			if not solid or known.has(start):
				continue
			stack.clear()
			searched.clear()
			stack.append(start)
			searched.append(start)
			known[start] = 2
			var held := false
			while not stack.is_empty():
				var at: Vector3i = stack.pop_back()
				if at.y < _floor_limit or searched.size() > HOLD_SEARCH or _anchored(at, anchors):
					held = true
					break
				var here := _volume.chunk_of(at)
				var hx := at.x & last
				var hy := at.y & last
				var hz := at.z & last
				var here_index := hx + (hz << VoxelVolume.SHIFT) + (hy << (VoxelVolume.SHIFT * 2))
				var within := hx > 0 and hx < last and hy > 0 and hy < last and hz > 0 and hz < last
				var here_glass := here.has_glass()
				for step in 6:
					var next := at + steps[step]
					var state: int = known.get(next, 0)
					if state == 1:
						held = true
						break
					if state != 0:
						continue
					var next_solid := false
					if within:
						next_solid = here.colors[here_index + offsets[step]] != 0
						if next_solid and here_glass:
							next_solid = not here.is_glass_at(Vector3i(hx, hy, hz) + steps[step])
					else:
						next_solid = _volume.is_opaque(next)
					if not next_solid:
						continue
					known[next] = 2
					stack.append(next)
					searched.append(next)
				if held:
					break
			var mark := 1 if held else 3
			for voxel in searched:
				known[voxel] = mark
			if not held:
				loose.append_array(searched)
	if loose.is_empty():
		return
	var wanted := PackedInt32Array()
	wanted.resize(loose.size() * 3)
	for at in loose.size():
		wanted[at * 3] = loose[at].x
		wanted[at * 3 + 1] = loose[at].y
		wanted[at * 3 + 2] = loose[at].z
	var places := PackedByteArray()
	var owners := PackedInt32Array()
	_volume.remove_many(wanted, places, owners)
	_volume.lay_bare(wanted)
	for at in loose.size():
		if places[at] != 0:
			dropped.add(loose[at], places[at], owners[at])


## Whether [param voxel] is of a piece that holds whatever touches it: one
## standing that does not wear away, which the rules keep whole. Each chunk's
## such pieces are worked out once into [param anchors], by the chunk's key, as
## a flag a slot.
func _anchored(voxel: Vector3i, anchors: Dictionary) -> bool:
	var chunk := _volume.chunk_of(voxel)
	if chunk == null:
		return false
	var flags: PackedByteArray = anchors.get(chunk.key, PackedByteArray())
	if flags.is_empty():
		flags.resize(chunk.owners.size() + 1)
		for place in chunk.owners.size():
			var piece := chunk.owners[place]
			if piece >= 0 and destruction_of(piece) == null and _rules.is_standing(piece):
				flags[place + 1] = 1
		anchors[chunk.key] = flags
	return flags[chunk.slots[VoxelVolume.index_of(voxel)]] == 1


## Whether piece [param piece] never breaks however worn: a solid piece in the
## middle of a cell of the bottom layer.
func _never_breaks(piece: int) -> bool:
	var slot := _data.slot_at(piece)
	return LevelData.is_centre(slot) and slot.y == _rules.bottom


## Every piece of the level with glass left that a line from [param from] to
## [param to], in the level's space, passes: a window whose edge or cell it
## crosses at the window's level, or any piece whose glass voxels it goes
## through.
func _glass_along(from: Vector3, to: Vector3) -> PackedInt32Array:
	var found := PackedInt32Array()
	var data := _data
	for piece in _volume.pieces_with_glass():
		var slot := data.slot_at(piece)
		var box := AABB(Vector3(LevelData.voxel_origin(slot)) * VOXEL, Vector3.ONE)
		if not _segment_meets(from, to, box):
			continue
		if _rules.is_window(piece) and _crosses_slot(from, to, slot):
			found.append(piece)
		elif _meets_glass(from, to, piece, box):
			found.append(piece)
	return found


## Whether a line from [param from] to [param to], in the level's space,
## crosses [param slot] where a piece in it stands to the rules: the face
## between the two cells of an edge, at its level, or into the cell of a
## middle. A corner is never crossed.
static func _crosses_slot(from: Vector3, to: Vector3, slot: Vector3i) -> bool:
	if LevelData.is_corner(slot):
		return false
	var cell := LevelData.cell_of(slot)
	if LevelData.is_centre(slot):
		return _segment_meets(from, to, AABB(Vector3(cell), Vector3.ONE))
	# The face between the edge's two cells, a level high.
	var axis := 0 if slot.x & 1 == 1 else 2
	var plane := float(cell[axis] + 1)
	var along := to[axis] - from[axis]
	if is_zero_approx(along):
		return false
	var t := (plane - from[axis]) / along
	if t < 0.0 or t > 1.0:
		return false
	var at := from.lerp(to, t)
	var other := 2 if axis == 0 else 0
	return at.y >= cell.y and at.y <= cell.y + 1 and at[other] >= cell[other] and at[other] <= cell[other] + 1


## Whether a line from [param from] to [param to] meets [param box].
static func _segment_meets(from: Vector3, to: Vector3, box: AABB) -> bool:
	if box.has_point(from) or box.has_point(to):
		return true
	return box.intersects_segment(from, to) != null


## Whether a line from [param from] to [param to], in the level's space, goes
## through a voxel of glass of [param piece], whose box is [param box]:
## traced voxel by voxel across the box.
func _meets_glass(from: Vector3, to: Vector3, piece: int, box: AABB) -> bool:
	var size := float(VoxelVolume.BLOCK)
	var start := from * size
	var end := to * size
	var direction := end - start
	var length := direction.length()
	if length < 1e-6:
		return false
	direction /= length
	# Only the part of the line inside the box.
	var least := box.position * size
	var most := box.end * size
	var enter := 0.0
	var leave := length
	for axis in 3:
		if is_zero_approx(direction[axis]):
			if start[axis] < least[axis] or start[axis] > most[axis]:
				return false
			continue
		var near := (least[axis] - start[axis]) / direction[axis]
		var far := (most[axis] - start[axis]) / direction[axis]
		if near > far:
			var swap := near
			near = far
			far = swap
		enter = maxf(enter, near)
		leave = minf(leave, far)
	if enter > leave:
		return false
	var voxel := Vector3i((start + direction * (enter + 1e-4)).floor())
	var step := Vector3i.ZERO
	var next_cross := Vector3(INF, INF, INF)
	var cross_spacing := Vector3(INF, INF, INF)
	for axis in 3:
		if is_zero_approx(direction[axis]):
			continue
		step[axis] = int(signf(direction[axis]))
		var boundary := voxel[axis] + (1 if step[axis] > 0 else 0)
		next_cross[axis] = (boundary - start[axis]) / direction[axis]
		cross_spacing[axis] = absf(1.0 / direction[axis])
	var t := enter
	while t <= leave:
		if _volume.is_glass(voxel) and _volume.owner_at(voxel) == piece:
			return true
		var axis := next_cross.min_axis_index()
		t = next_cross[axis]
		voxel[axis] += step[axis]
		next_cross[axis] += cross_spacing[axis]
	return false
