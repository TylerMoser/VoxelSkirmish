## One figure going down and coming back: the chunks knocked off it and the holes they leave, red inside;
## the chunks flying back; and shattering from where it lies, what is gone left out. Only the prototype's:
## the real thing puts these in FigureVoxels, TerrainDestruction and VoxelDebris (death.md, section 6).
extends Node

const VoxelRig := preload("res://Scripts/Characters/VoxelRig.gd")

## How much of the body is knocked off: this many voxels, and this share of those it has past the plain
## figure's 944, so a bigger one loses more but stays as whole; and in how many clumps besides the wound's.
const KNOCKED_OFF := 115
const OF_THE_REST := 0.035
const MORE_CLUMPS := 5
## The biggest lump a clump comes off in, in voxels across.
const LUMP := 3
## Where the clumps come off, besides the wound, and how likely.
const WHERE := {&"Head": 3.0, &"Chest": 3.0, &"Spine": 2.0, &"Hips": 1.5, &"LeftUpperArm": 1.5, &"RightUpperArm": 1.5,
	&"LeftUpperLeg": 1.5, &"RightUpperLeg": 1.5}
## The most of any slice across a limb that may go, so nothing is cut through.
const MOST_OF_SLICE := 0.6
const BACK_FOR := 0.5
const BACK_APART := 0.28

var model: CharacterModel
var destruction: TerrainDestruction
var blood: Node
var motion

var gone := {}
var _rig
var _figure: FigureVoxels
var _whole_mesh: Mesh
var _lumps: Array = []
var _rng := RandomNumberGenerator.new()
var _back: MultiMeshInstance3D
var _back_since := -1.0
var _lying := false


func _init(on: CharacterModel, breaks: TerrainDestruction, bleeds: Node, moves, seed_by: int) -> void:
	model = on
	destruction = breaks
	blood = bleeds
	motion = moves
	_rig = moves.rig
	_figure = on.voxels()
	_rng.seed = seed_by
	_whole_mesh = _figure.body.drawn.mesh


## Knocks the chunks off, hit at [param at] from [param from], and leaves the holes.
func knock_off(from: Vector3, at: Vector3) -> void:
	var shape: VoxelShape = _figure.rig.shape
	var hit: FigureVoxels.Hit = _figure.hit_near(at, from, _rng)
	if hit == null:
		return
	var voxels: PackedByteArray = _figure.body.voxels
	var total := shape.count
	var most := KNOCKED_OFF + roundi(maxf(total - 944.0, 0.0) * OF_THE_REST)
	var size := pow(total / 944.0, 1.0 / 6.0)
	var wound := hit.voxel
	_take(shape, voxels, Vector3(wound), 2.5 * size, Vector3i(BloodFlow.FACES[hit.face]))
	var weights := PackedFloat32Array()
	for bone in _figure.rig.bones:
		weights.append(WHERE.get(bone, 0.0))
	var clumps := 0
	for attempt in 40:
		if clumps >= MORE_CLUMPS or gone.size() >= most:
			break
		var bone := _rng.rand_weighted(weights)
		var whole: PackedInt32Array = _figure.rig.wholes[bone]
		if whole.is_empty():
			continue
		var place := whole[_rng.randi() % whole.size()]
		var middle := shape.voxel_at(place)
		# On the skin, and mostly on the side that was hit.
		var out := Vector3i.ZERO
		for face: Vector3i in BloodFlow.FACES:
			if not shape.holds(middle + face) or shape.voxels[shape.index_of(middle + face)] == 0:
				if out == Vector3i.ZERO or face == Vector3i(BloodFlow.FACES[hit.face]):
					out = face
		if out == Vector3i.ZERO or gone.has(place) or Vector3(middle - wound).length() < 3.0 * size:
			continue
		_take(shape, voxels, Vector3(middle), _rng.randf_range(1.3, 2.1) * size, out)
		clumps += 1
	_leave_no_bits(shape)
	print("knocked off %d of %d voxels" % [gone.size(), total])
	_figure._pose()
	_throw(shape, from, hit.point)
	# What shows in the holes is red.
	for place: int in gone:
		var cell := shape.voxel_at(place)
		for face: Vector3i in BloodFlow.FACES:
			var next := cell + face
			if shape.holds(next):
				var beside := shape.index_of(next)
				if shape.voxels[beside] != 0 and not gone.has(beside):
					_figure.body.recolor(beside, VoxelShape.BLOOD)
	_show_mesh(_holed_mesh(shape))


## A ball of voxels round [param middle], ragged at its edge, no deeper than two thirds of what it is in.
func _take(shape: VoxelShape, _voxels: PackedByteArray, middle: Vector3, radius: float, out: Vector3i) -> void:
	var reach := ceili(radius + 1.0)
	var found := {}
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			for z in range(-reach, reach + 1):
				var cell := Vector3i(middle) + Vector3i(x, y, z)
				if not shape.holds(cell):
					continue
				var place := shape.index_of(cell)
				if shape.voxels[place] == 0 or gone.has(place):
					continue
				var off := Vector3(x, y, z).length() + _rng.randf_range(-0.45, 0.45)
				if off > radius:
					continue
				var bone: int = _figure.rig.bones_of[place]
				(found.get_or_add(bone, []) as Array).append([off, place, cell])
	for bone: int in found:
		var name_of := String(_figure.rig.bones[bone - 1])
		if name_of.contains("Hand") or name_of.contains("Foot"):
			continue
		var part: VoxelShape = _figure.rig.parts[bone - 1]
		var start: Vector3i = _figure.rig.offsets[bone - 1]
		var thick := absi(part.size.x * out.x + part.size.y * out.y + part.size.z * out.z)
		var deepest := maxi(ceili(thick * 0.6), 1)
		var along := 0 if name_of.contains("Arm") else 1
		var slices := {}
		(found[bone] as Array).sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for entry: Array in found[bone]:
			var cell: Vector3i = entry[2]
			var local := cell - start
			var inward := 0
			for axis in 3:
				if out[axis] > 0:
					inward = part.size[axis] - 1 - local[axis]
				elif out[axis] < 0:
					inward = local[axis]
			if inward >= deepest:
				continue
			var slice: int = local[along]
			if not slices.has(slice):
				var there := 0
				var out_already := 0
				for at: int in _figure.rig.wholes[bone - 1]:
					if shape.voxel_at(at)[along] == cell[along]:
						there += 1
						out_already += 1 if gone.has(at) else 0
				slices[slice] = floori(there * MOST_OF_SLICE) - out_already
			if slices[slice] <= 0:
				continue
			slices[slice] -= 1
			gone[entry[1]] = true


## Takes out as well whatever has been left hanging on nothing.
func _leave_no_bits(shape: VoxelShape) -> void:
	for bone in _figure.rig.wholes.size():
		var left := {}
		for place: int in _figure.rig.wholes[bone]:
			if not gone.has(place):
				left[place] = true
		var parts: Array = []
		while not left.is_empty():
			var first: int = left.keys()[0]
			left.erase(first)
			var part := [first]
			var next := 0
			while next < part.size():
				var cell := shape.voxel_at(part[next])
				next += 1
				for face: Vector3i in BloodFlow.FACES:
					if shape.holds(cell + face):
						var beside := shape.index_of(cell + face)
						if left.has(beside):
							left.erase(beside)
							part.append(beside)
			parts.append(part)
		parts.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
		for index in range(1, parts.size()):
			if parts[index].size() < 12:
				for place: int in parts[index]:
					gone[place] = true


## The body's mesh with [member gone] out of it, on the same skeleton.
func _holed_mesh(shape: VoxelShape) -> ArrayMesh:
	var whole: Dictionary = _rig.cells
	var holed := {}
	for bone: StringName in whole:
		var kept := {}
		for cell: Vector3i in whole[bone]:
			if not gone.has(shape.index_of(cell - _rig.least)):
				kept[cell] = whole[bone][cell]
		holed[bone] = kept
	_rig.cells = holed
	var mesh: ArrayMesh = _rig.make_mesh(model.get_node(^"Skeleton3D"))
	_rig.cells = whole
	return mesh


func _show_mesh(mesh: Mesh) -> void:
	_figure.body.drawn.mesh = mesh
	_figure.body._apply_materials()


## The lumps [param places] of the figure come apart in, as it is posed now: each
## [code][VoxelDebris.Piece, bone, its middle in the bone][/code].
func _lumps_of(wanted: Callable, size: int) -> Array:
	var made: Array = []
	var shape: VoxelShape = _figure.rig.shape
	for bone in _figure.rig.parts.size():
		var part: VoxelShape = _figure.rig.parts[bone]
		if part == null:
			continue
		var frame: Transform3D = _figure._frames[bone]
		var cells: Array[Vector3i] = _figure.rig.cells[bone]
		var centers: PackedVector3Array = _figure.rig.centers[bone]
		var wholes: PackedInt32Array = _figure.rig.wholes[bone]
		var shift := Vector3i(_rng.randi_range(0, size - 1), _rng.randi_range(0, size - 1), _rng.randi_range(0, size - 1))
		var clumps := {}
		for voxel in cells.size():
			if wanted.call(wholes[voxel]):
				(clumps.get_or_add((cells[voxel] + shift) / size, []) as Array).append(voxel)
		for clump: Array in clumps.values():
			var least := Vector3i.MAX
			var most := Vector3i.MIN
			for voxel: int in clump:
				least = least.min(cells[voxel])
				most = most.max(cells[voxel])
			var middle := part.corner + (Vector3(least) + Vector3(most + Vector3i.ONE)) * 0.5 * VoxelShape.SCALE
			var piece := VoxelDebris.Piece.new()
			piece.transform = Transform3D(frame.basis.orthonormalized(), frame * middle)
			piece.size = Vector3(most - least + Vector3i.ONE) * VoxelShape.SCALE
			piece.voxels = PackedVector3Array()
			piece.colors = PackedColorArray()
			for voxel: int in clump:
				piece.voxels.append(centers[voxel] - middle)
				# Its skin is the colour it was; what was inside is red.
				var cell := shape.voxel_at(wholes[voxel])
				var skin := false
				for face: Vector3i in BloodFlow.FACES:
					if not shape.holds(cell + face) or shape.voxels[shape.index_of(cell + face)] == 0:
						skin = true
				piece.colors.append(_figure.body.color_of(wholes[voxel]) if skin else _figure.body.palette[VoxelShape.BLOOD])
			made.append([piece, bone, middle])
	return made


## Sends the chunks flying: out of the wound and on the way the blow went.
func _throw(_shape: VoxelShape, from: Vector3, at: Vector3) -> void:
	var made := _lumps_of(func(place: int) -> bool: return gone.has(place), LUMP)
	var way := at - from
	way.y = 0.0
	way = way.normalized()
	var middle := model.global_position + Vector3.UP * 0.9
	var pieces: Array[VoxelDebris.Piece] = []
	for entry: Array in made:
		var piece: VoxelDebris.Piece = entry[0]
		var out := (piece.transform.origin - middle)
		out.y *= 0.4
		out = out.normalized()
		var side := way.cross(Vector3.UP) * _rng.randf_range(-1.5, 1.5)
		piece.velocity = way * _rng.randf_range(-0.6, 1.9) + out * _rng.randf_range(0.6, 1.8) + side \
			+ Vector3.UP * _rng.randf_range(1.2, 3.4)
		piece.spin = _ball() * 16.0
		pieces.append(piece)
	var bodies := destruction.voxel_debris.add(pieces, model.crumbles_as)
	_lumps.clear()
	for index in mini(bodies.size(), made.size()):
		_lumps.append({"body": bodies[index], "piece": pieces[index], "bone": made[index][1], "middle": made[index][2],
			"after": _rng.randf_range(0.0, BACK_APART), "arc": _rng.randf_range(0.35, 0.9), "turn": _ball()})


## Calls the chunks back: they lift off the ground and fly to where they came from.
func call_back() -> void:
	var debris := destruction.voxel_debris
	var voxels := 0
	for lump: Dictionary in _lumps:
		var piece: VoxelDebris.Piece = lump.piece
		voxels += piece.voxels.size()
		lump.lay = piece.transform
		var index: int = debris._by_body.get(lump.body, -1)
		if index >= 0:
			lump.lay = PhysicsServer3D.body_get_state(lump.body, PhysicsServer3D.BODY_STATE_TRANSFORM)
			debris._remove(index)
	var drawn := MultiMesh.new()
	drawn.transform_format = MultiMesh.TRANSFORM_3D
	drawn.use_colors = true
	drawn.mesh = debris._cube
	drawn.instance_count = voxels
	var at := 0
	for lump: Dictionary in _lumps:
		for color: Color in (lump.piece as VoxelDebris.Piece).colors:
			drawn.set_instance_color(at, color)
			at += 1
	_back = MultiMeshInstance3D.new()
	_back.multimesh = drawn
	_back.custom_aabb = AABB(-Vector3.ONE * 500.0, Vector3.ONE * 1000.0)
	destruction.add_child(_back)
	_back_since = 0.0
	fly_back(0.0)


## [param delta] seconds more of it. True once all of them are in place.
func fly_back(delta: float) -> bool:
	if _back_since < 0.0:
		return true
	_back_since += delta
	_figure._posed_at = -1
	_figure._pose()
	var at := 0
	var done := true
	for lump: Dictionary in _lumps:
		var along := clampf((_back_since - float(lump.after)) / BACK_FOR, 0.0, 1.0)
		done = done and along >= 1.0
		var eased := along * along * (3.0 - 2.0 * along)
		eased = lerpf(eased, along * along * along, 0.4)
		var frame: Transform3D = _figure._frames[lump.bone]
		var home := Transform3D(frame.basis.orthonormalized(), frame * (lump.middle as Vector3))
		var lay: Transform3D = lump.lay
		var origin := lay.origin.lerp(home.origin, eased) + Vector3.UP * float(lump.arc) * 4.0 * along * (1.0 - along)
		var turn := lay.basis.orthonormalized().get_rotation_quaternion().slerp(home.basis.get_rotation_quaternion(), eased)
		turn = Quaternion((lump.turn as Vector3).normalized(), sin(PI * along) * 2.5) * turn
		var placed := Transform3D(Basis(turn), origin)
		for voxel: Vector3 in (lump.piece as VoxelDebris.Piece).voxels:
			_back.multimesh.set_instance_transform(at, Transform3D(placed.basis, placed * voxel))
			at += 1
	if done:
		_back.queue_free()
		_back = null
		_back_since = -1.0
		_lumps.clear()
		gone.clear()
		_show_mesh(_whole_mesh)
	return done


## Dead for good: what is left of the body goes to pieces where it lies.
func shatter(from: Vector3) -> void:
	_figure._posed_at = -1
	_figure._pose()
	var made := _lumps_of(func(place: int) -> bool: return not gone.has(place), LUMP)
	var middle := Vector3.ZERO
	for entry: Array in made:
		middle += (entry[0] as VoxelDebris.Piece).transform.origin / made.size()
	var way := middle - from
	way.y = 0.0
	way = way.normalized()
	var pieces: Array[VoxelDebris.Piece] = []
	var knock := func(point: Vector3) -> Vector3:
		var out := point - Vector3(middle.x, model.global_position.y - 0.15, middle.z)
		return out.normalized() * _rng.randf_range(1.6, 3.6) + way * 0.5 + Vector3.UP * _rng.randf_range(0.6, 2.4) + _ball() * 0.6
	for entry: Array in made:
		var piece: VoxelDebris.Piece = entry[0]
		piece.velocity = knock.call(piece.transform.origin)
		piece.spin = _ball() * 14.0
		pieces.append(piece)
	var bodies := destruction.voxel_debris.add(pieces, model.crumbles_as)
	destruction._drop_gear(model, knock, pieces, bodies)
	blood._spray(middle, Vector3.UP, 130, Vector2(1.5, 5.0), 0.9, null)
	model.break_apart()


func _ball() -> Vector3:
	var point := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
	return point.normalized() * sqrt(_rng.randf()) if not point.is_zero_approx() else Vector3.UP
