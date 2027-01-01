## The voxels of a [CharacterModel]'s figure, as drawing it, blood and
## breaking apart need them: their colours, where each one is now, which are knocked off it, the figure
## posed as it is, and what its gear is made of. Its body is drawn as a
## [VoxelModel] ([member body]), its baked mesh coloured by the voxel shader
## from a texture of these voxels, painted in its unit's colour. [Blood] traces
## its drops against them ([method march]), wounds them ([method pick_wound],
## [method bleed]), and lets blood spread over them, recolouring each voxel it
## reaches; as its unit goes down, chunks of them are knocked off ([method knock_off]), leaving holes until it is
## brought up ([method mend]); and as its unit dies, the figure breaks apart into lumps of them
## ([method crumble]), in their colours.
##
## The figure is rigid, one bone to a voxel ([code]VoxelRig.gd[/code]), so a
## voxel is wherever its bone has put it: each bone's voxels are a little model
## of their own, a part, standing in the bone's frame ([member _frames]). Blood
## spreads over the figure as it was drawn, standing, every bone's voxels side
## by side ([member Rig.shape]), so it can cross from the chest on to the hips
## as it would on a body, however the bones have turned since; which way is
## down is still the world's, through each voxel's bone. On a figure this small
## the even splash round a wound ([constant WOUND_SPLAT]) takes most of the
## blood, so a wound leans a little downward rather than running down.
##
## Gear is a [VoxelModel] of its own, in its socket ([method CharacterModel.gear]),
## and keeps its blood when it is dropped.
##
## Like the figure itself, only for show: the rules never read it.
class_name FigureVoxels
extends RefCounted

const VoxelRig := preload("res://Scripts/Characters/VoxelRig.gd")

## How likely a wound is to land on each bone, before the shot is traced to the
## nearest voxel facing it: mostly the torso.
const WOUND_WEIGHTS := {
	&"Chest": 30.0, &"Spine": 20.0, &"Hips": 12.0, &"Head": 8.0,
	&"LeftUpperArm": 4.0, &"RightUpperArm": 4.0, &"LeftLowerArm": 2.0, &"RightLowerArm": 2.0,
	&"LeftUpperLeg": 5.0, &"RightUpperLeg": 5.0, &"LeftLowerLeg": 3.0, &"RightLowerLeg": 3.0,
}
## How many tries picking a wound gets, each a voxel chosen afresh, before it
## gives up: a line to the voxel chosen may pass the figure by at its edge.
const WOUND_TRIES := 6
## How far round a wound, in voxels, blood spreads every way alike before
## downhill costs it less ([member BloodFlow.splat]). On a torso 5 voxels wide
## and 2 deep this wraps round to the back and takes most of a wound.
const WOUND_SPLAT := 2.0
## How far past a figure, in metres, a line through it is traced back from to
## find where it comes out.
const THROUGH := 2.0
## What is knocked off somebody going down ([method knock_off]), beside the wound: how many voxels in all, for a figure of
## [constant PLAIN], and the share of those a bigger one has past that, which so loses more but stays as whole; in how
## many clumps; the biggest lump they come off in, in voxels across; and where from, and how likely.
const PLAIN := 944.0
const KNOCKED_OFF := 115.0
const KNOCKED_OFF_MORE := 0.035
const CLUMPS := 5
const CHUNK := 3
const CLUMP_WEIGHTS := {
	&"Head": 3.0, &"Chest": 3.0, &"Spine": 2.0, &"Hips": 1.5, &"LeftUpperArm": 1.5, &"RightUpperArm": 1.5,
	&"LeftUpperLeg": 1.5, &"RightUpperLeg": 1.5,
}
## How big the hole at the wound is, and the others, in voxels from the middle; and the most of a slice across a limb
## that may go, and of how deep it is, so that nothing is cut through.
const WOUND_HOLE := 2.5
const CLUMP_HOLE := Vector2(1.3, 2.1)
const MOST_OF_SLICE := 0.6
## A bit of a bone left hanging on nothing by the holes goes too, if it is of fewer voxels than this.
const LEAST_BIT := 12
## How long the figure's mesh with the holes in it is worked on a frame, in microseconds: a big one's takes a few.
const MESHING_USEC := 5000


## A figure model's voxels, read once from its .vox and shared by every figure
## of it.
class Rig:
	## The figure as drawn, standing, as one voxel model: each voxel holds the
	## place of its colour ([method VoxelRig.make_shape]).
	var shape: VoxelShape
	## Each voxel's bone's number, 1 up, laid out as [member shape]'s array.
	var bones_of := PackedByteArray()
	## Every bone, by number, in [member VoxelRig.bones]' order: the humanoid's,
	## then any of the model's own.
	var bones: Array[StringName] = []
	## Each bone's voxels alone, cut to their box, each holding 1 (null for a
	## bone with none); where that box starts in [member shape]; and each one's
	## voxels by place, to pick one at random.
	var parts: Array[VoxelShape] = []
	var offsets: Array[Vector3i] = []
	var places: Array[PackedInt32Array] = []
	## The same voxels, in the same order, as cells of their part, as their
	## middles in its frame, and by their places in [member shape]: what
	## breaking the figure apart reads ([method FigureVoxels.crumble]), worked
	## out once.
	var cells: Array = []
	var centers: Array[PackedVector3Array] = []
	var wholes: Array[PackedInt32Array] = []
	## Each bone's joint, in metres in the figure's space.
	var joints: Array[Vector3] = []
	## The middle of each bone's part, in its shape's frame, and how far from it
	## its farthest corner is, in metres: a line passing further off misses it.
	var middles := PackedVector3Array()
	var radii := PackedFloat32Array()
	## The figure's voxel size over a block's: its space is the shape's grown
	## by this.
	var scale := 1.0
	## Each bone's share of [constant WOUND_WEIGHTS], adding up to 1.
	var weights := PackedFloat32Array()
	## What the figure's mesh was made from, for making one with holes in it, and each bone's faces whole, worked out as
	## one is first made ([method VoxelRig.bone_faces]).
	var source: VoxelRig
	var faces := {}


## A lump of the figure: as debris, and which bone's it was, by number, and where in that one's frame its middle is.
class Chunk:
	var piece: VoxelDebris.Piece
	var bone := 0
	var middle := Vector3.ZERO


## Where a line first meets the figure: the point and the way the face it met
## looks, in the world, and how far along the line it is; the voxel and face,
## by number. On the body, the voxel is counted in [member Rig.shape] and
## [member bone] is its bone's number; on gear, [member gear] is the prop's
## model, and the voxel is counted in its shape.
class Hit:
	var point := Vector3.ZERO
	var normal := Vector3.ZERO
	var distance := 0.0
	var voxel := Vector3i.ZERO
	var face := 0
	var bone := -1
	var gear: VoxelModel


## A figure as blood runs over it: standing as drawn, which way is down taken
## from each voxel's bone as it is posed now. Blood recolours its voxels, as on
## any voxel model.
class FigureSurface extends BloodFlow.ModelSurface:
	var figure: FigureVoxels

	func _init(on: FigureVoxels) -> void:
		super(on.body)
		figure = on

	func refresh() -> void:
		figure._pose()

	func height(voxel: Vector3i, face: int) -> float:
		var shape := model.shape
		var frame := figure._frames[figure.rig.bones_of[shape.index_of(voxel)] - 1]
		return (frame * (shape.corner + (Vector3(voxel) + BloodFlow.HALF + Vector3(BloodFlow.FACES[face]) * 0.5) * VoxelShape.SCALE)).y

	func slope(voxel: Vector3i, face: int) -> float:
		var frame := figure._frames[figure.rig.bones_of[model.shape.index_of(voxel)] - 1]
		return (frame.basis * Vector3(BloodFlow.FACES[face])).normalized().y

	func voxel_size() -> float:
		return figure.rig.scale * VoxelShape.SCALE


## Every figure model's rig, by the path of its .vox.
static var _rigs := {}

## The figure's model's voxels.
var rig: Rig
## Its body as it is drawn and coloured, on its baked mesh.
var body: VoxelModel
## The voxels knocked off it, by their places in [member Rig.shape], until it is mended.
var missing := {}

var _model: CharacterModel
var _skeleton: Skeleton3D
## Its baked mesh, whole, while it is drawn with holes in it.
var _whole: Mesh
## The skeleton's index of each bone, by number.
var _bone_index := PackedInt32Array()
## Each bone's part's frame in the world, as the figure was posed when last
## asked, and when that was; and where each part's middle is in the world.
var _frames: Array[Transform3D] = []
var _middles := PackedVector3Array()
var _posed_at := -1
## The gear it carries, as posed when last asked: each prop's model, its
## frame in the world, and the middle and reach of the ball round it.
var _gear: Array[VoxelModel] = []
var _gear_frames: Array[Transform3D] = []
var _gear_middles := PackedVector3Array()
var _gear_radii := PackedFloat32Array()


## The voxels of [param model], whose figure is drawn from the .vox at
## [param path], and its body drawn as them. Check [member rig]: null if the
## model has no layout, or its voxels cannot be read.
func _init(model: CharacterModel, path: String) -> void:
	_model = model
	_skeleton = model.get_node_or_null(^"Skeleton3D") as Skeleton3D
	var drawn := model.get_node_or_null(^"Skeleton3D/Body") as MeshInstance3D
	rig = _rig_of(path)
	if rig == null or _skeleton == null or drawn == null:
		rig = null
		return
	for bone in rig.bones:
		_bone_index.append(_skeleton.find_bone(bone))
	_frames.resize(rig.bones.size())
	_middles.resize(rig.bones.size())
	# Its mesh is baked from the same voxels, skinned to the skeleton.
	body = VoxelModel.new(rig.shape)
	body.show_on(drawn, true)


## Whether the figure is still there to bleed: it is gone once it has broken
## apart.
func is_valid() -> bool:
	return is_instance_valid(_model) and not _model.dead and is_instance_valid(_skeleton)


## Where a line from [param origin] along [param heading], normalised, first
## meets the figure within [param max_distance], or null if it does not; its
## gear too if [param with_gear].
func march(origin: Vector3, heading: Vector3, max_distance: float, with_gear := true) -> Hit:
	_pose()
	var best: Hit = null
	var reach := max_distance
	for bone in rig.parts.size():
		var part := rig.parts[bone]
		if part == null or not _passes_near(origin, heading, reach, _middles[bone], rig.radii[bone]):
			continue
		var met := VoxelTerrain.march(part, part.voxels, _frames[bone], origin, heading, reach)
		if met == null or met.face == Vector3i.ZERO:
			continue
		reach = met.distance
		best = _hit(met)
		best.bone = bone
		best.voxel = part.voxel_at(met.index) + rig.offsets[bone]
	if with_gear:
		for item in _gear.size():
			if not _passes_near(origin, heading, reach, _gear_middles[item], _gear_radii[item]):
				continue
			var prop := _gear[item]
			var met := VoxelTerrain.march(prop.shape, prop.voxels, _gear_frames[item], origin, heading, reach)
			if met == null or met.face == Vector3i.ZERO:
				continue
			reach = met.distance
			best = _hit(met)
			best.gear = prop
			best.voxel = prop.shape.voxel_at(met.index)
	return best


## Where a blow from [param from] lands on the figure, on the side facing it:
## a voxel picked at random, mostly on the torso ([constant WOUND_WEIGHTS]),
## and the first one the line from [param from] to it meets. Null if no line
## tried meets the figure.
func pick_wound(from: Vector3, rng: RandomNumberGenerator) -> Hit:
	_pose()
	for attempt in WOUND_TRIES:
		var bone := rng.rand_weighted(rig.weights)
		var places := rig.places[bone]
		if places.is_empty():
			continue
		var target := _frames[bone] * rig.parts[bone].center_of(places[rng.randi() % places.size()])
		var toward := target - from
		if toward.is_zero_approx():
			continue
		var hit := march(from, toward.normalized(), toward.length() + VoxelShape.SCALE, false)
		if hit != null:
			return hit
	return null


## Where a blow from [param from] that was seen to land at [param at] lands on
## the figure as it stands now, which may have moved a little since: on the
## line from one to the other, or failing that, anywhere facing [param from].
func hit_near(at: Vector3, from: Vector3, rng: RandomNumberGenerator) -> Hit:
	var toward := at - from
	if not toward.is_zero_approx():
		var hit := march(from, toward.normalized(), toward.length() + 0.5, false)
		if hit != null:
			return hit
	return pick_wound(from, rng)


## Where a line going in at [param entry] along [param heading] comes out of
## the figure: the last of its voxels on the line, met tracing back from beyond
## it. Null if there is none.
func exit(entry: Vector3, heading: Vector3) -> Hit:
	return march(entry + heading * THROUGH, -heading, THROUGH, false)


## Lets [param volume] of blood run from where [param hit] landed on the
## figure, or the gear it met, leaning downward, recolouring each voxel it
## reaches. [param rng] roughens it.
func bleed(hit: Hit, volume: int, rng: RandomNumberGenerator) -> void:
	var surface: BloodFlow.Surface
	if hit.gear != null:
		if not is_instance_valid(hit.gear):
			return
		surface = BloodFlow.ModelSurface.new(hit.gear)
	else:
		surface = FigureSurface.new(self)
	BloodFlow.new(surface, hit.voxel, hit.face, volume, rng, WOUND_SPLAT).spread(volume)


## The figure as it stands now, broken up into lumps at most [param size]
## voxels across, as [VoxelDebris.Piece]s not yet moving: as a block crumbles,
## each bone's voxels cut on a grid set at random by [param rng], so a lump is
## always the voxels of one bone, standing as that bone is posed. A voxel is
## the colour it is drawn: its unit's, or blood's where blood recoloured it.
## Its glass is left out: it shatters ([method glass_points]). So is whatever has been knocked off it already.
func crumble(size: int, rng: RandomNumberGenerator) -> Array[VoxelDebris.Piece]:
	var pieces: Array[VoxelDebris.Piece] = []
	for chunk in _cut_up(size, rng, false):
		pieces.append(chunk.piece)
	return pieces


## Knocks chunks off the figure as it stands now, struck at [param at] by something from [param from] (either infinite if
## unknown), and returns them, not yet moving. The biggest hole is at the wound and the rest where [param rng] has them, mostly on the side it was hit on, and
## none goes deep enough to cut anything through. The figure is drawn with them out of it a frame or two later, red
## inside, until [method mend].
func knock_off(from: Vector3, at: Vector3, rng: RandomNumberGenerator) -> Array[Chunk]:
	mend()
	var none: Array[Chunk] = []
	var hit := hit_near(at, from, rng) if at.is_finite() else pick_wound(from, rng)
	if hit == null:
		return none
	var shape := rig.shape
	var most := KNOCKED_OFF + maxf(shape.count - PLAIN, 0.0) * KNOCKED_OFF_MORE
	var size := pow(shape.count / PLAIN, 1.0 / 6.0)
	_hollow(hit.voxel, WOUND_HOLE * size, BloodFlow.FACES[hit.face], rng)
	var likely := PackedFloat32Array()
	for bone in rig.bones.size():
		likely.append(CLUMP_WEIGHTS.get(rig.bones[bone], 0.0) if not rig.wholes[bone].is_empty() else 0.0)
	var clumps := 0
	for attempt in CLUMPS * 8:
		if clumps >= CLUMPS or missing.size() >= most:
			break
		var wholes := rig.wholes[rng.rand_weighted(likely)]
		var place := wholes[rng.randi() % wholes.size()]
		var middle := shape.voxel_at(place)
		if missing.has(place) or Vector3(middle - hit.voxel).length() < 3.0 * size:
			continue
		# On its skin, the side that was hit rather than another.
		var out := Vector3i.ZERO
		for face: Vector3i in BloodFlow.FACES:
			if _is_open(shape, middle + face) and (out == Vector3i.ZERO or face == BloodFlow.FACES[hit.face]):
				out = face
		if out == Vector3i.ZERO:
			continue
		_hollow(middle, rng.randf_range(CLUMP_HOLE.x, CLUMP_HOLE.y) * size, out, rng)
		clumps += 1
	_drop_bits()
	var chunks := _cut_up(CHUNK, rng, true)
	for place: int in missing:
		var cell := shape.voxel_at(place)
		for face: Vector3i in BloodFlow.FACES:
			if not _is_open(shape, cell + face) and not missing.has(shape.index_of(cell + face)):
				body.recolor(shape.index_of(cell + face), VoxelShape.BLOOD)
	_draw_holes()
	return chunks


## Has the figure whole again: everything knocked off it is back in place.
func mend() -> void:
	# A new one, not this one emptied: whoever is still drawing the holes sees it is over.
	missing = {}
	if _whole != null and is_instance_valid(body.drawn):
		_draw_as(_whole)
	_whole = null


## Where the bone numbered [param bone] has its voxels now: their frame, in the world.
func frame_of(bone: int) -> Transform3D:
	_pose()
	return _frames[bone]


## What the figure is made of as it stands now, or, if [param knocked_off], what is [member missing] from it where that
## would be, in lumps as [method crumble] has them.
func _cut_up(size: int, rng: RandomNumberGenerator, knocked_off: bool) -> Array[Chunk]:
	_pose()
	var chunks: Array[Chunk] = []
	for bone in rig.parts.size():
		var part := rig.parts[bone]
		if part == null:
			continue
		var frame := _frames[bone]
		# A body cannot be scaled: a lump is turned as its bone is, and drawn a
		# block's voxels across, a shade smaller than the figure's.
		var turn := frame.basis.orthonormalized()
		var cells: Array[Vector3i] = rig.cells[bone]
		var centers := rig.centers[bone]
		var wholes := rig.wholes[bone]
		var shift := Vector3i(rng.randi_range(0, size - 1), rng.randi_range(0, size - 1), rng.randi_range(0, size - 1))
		var clumps := {}
		for voxel in cells.size():
			if body.is_glass(wholes[voxel]) or missing.has(wholes[voxel]) != knocked_off:
				continue
			var clump: Array = clumps.get_or_add((cells[voxel] + shift) / size, [])
			clump.append(voxel)
		for clump: Array in clumps.values():
			var least := Vector3i.MAX
			var most := Vector3i.MIN
			for voxel: int in clump:
				least = least.min(cells[voxel])
				most = most.max(cells[voxel])
			var chunk := Chunk.new()
			chunk.bone = bone
			chunk.middle = part.corner + (Vector3(least) + Vector3(most + Vector3i.ONE)) * 0.5 * VoxelShape.SCALE
			var piece := VoxelDebris.Piece.new()
			piece.transform = Transform3D(turn, frame * chunk.middle)
			piece.size = Vector3(most - least + Vector3i.ONE) * VoxelShape.SCALE
			piece.voxels = PackedVector3Array()
			piece.colors = PackedColorArray()
			piece.voxels.resize(clump.size())
			piece.colors.resize(clump.size())
			for at in clump.size():
				var voxel: int = clump[at]
				piece.voxels[at] = centers[voxel] - chunk.middle
				piece.colors[at] = body.color_of(wholes[voxel])
				if knocked_off and _is_inside(wholes[voxel]):
					piece.colors[at] = VoxelShape.BLOOD_COLOR
			chunk.piece = piece
			chunks.append(chunk)
	return chunks


## Whether there is nothing of the figure as it was drawn at [param cell] of [param shape].
static func _is_open(shape: VoxelShape, cell: Vector3i) -> bool:
	return not shape.holds(cell) or shape.voxels[shape.index_of(cell)] == 0


## Whether the voxel at [param place] is under the figure's skin, not seen until it comes off.
func _is_inside(place: int) -> bool:
	var cell := rig.shape.voxel_at(place)
	for face: Vector3i in BloodFlow.FACES:
		if _is_open(rig.shape, cell + face):
			return false
	return true


## Takes a ball of voxels round [param middle] out of the figure, ragged at its edge, from the side [param out] looks: never
## out of a hand or a foot, nor deep or wide enough to cut through what it is in.
func _hollow(middle: Vector3i, radius: float, out: Vector3i, rng: RandomNumberGenerator) -> void:
	var shape := rig.shape
	var reach := ceili(radius + 1.0)
	# By bone, each [how far from the middle, place].
	var found := {}
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			for z in range(-reach, reach + 1):
				var cell := middle + Vector3i(x, y, z)
				if _is_open(shape, cell) or missing.has(shape.index_of(cell)) or body.is_glass(shape.index_of(cell)):
					continue
				var far := Vector3(x, y, z).length() + rng.randf_range(-0.45, 0.45)
				if far <= radius:
					var of_bone: Array = found.get_or_add(rig.bones_of[shape.index_of(cell)] - 1, [])
					of_bone.append([far, shape.index_of(cell)])
	for bone: int in found:
		var called := String(rig.bones[bone])
		if called.contains("Hand") or called.contains("Foot"):
			continue
		var size := rig.parts[bone].size
		var deepest := maxi(ceili(absi(size.x * out.x + size.y * out.y + size.z * out.z) * MOST_OF_SLICE), 1)
		# The way it runs: an arm lies out to its side, everything else stands.
		var along := Vector3i.AXIS_X if called.contains("Arm") else Vector3i.AXIS_Y
		var there := {}
		for place in rig.wholes[bone]:
			var slice := shape.voxel_at(place)[along]
			var count: Vector2i = there.get(slice, Vector2i.ZERO)
			there[slice] = count + Vector2i(1, 1 if missing.has(place) else 0)
		var nearest_first: Array = found[bone]
		nearest_first.sort_custom(func(one: Array, other: Array) -> bool: return one[0] < other[0])
		for entry: Array in nearest_first:
			var cell := shape.voxel_at(entry[1])
			var local := cell - rig.offsets[bone]
			var inward := 0
			for axis in 3:
				if out[axis] > 0:
					inward = size[axis] - 1 - local[axis]
				elif out[axis] < 0:
					inward = local[axis]
			var count: Vector2i = there[cell[along]]
			if inward >= deepest or count.y >= floori(count.x * MOST_OF_SLICE):
				continue
			there[cell[along]] = count + Vector2i(0, 1)
			missing[entry[1]] = true


## Takes out as well whatever little the holes have left hanging on nothing.
func _drop_bits() -> void:
	var shape := rig.shape
	for bone in rig.wholes.size():
		var left := {}
		var holed := false
		for place in rig.wholes[bone]:
			if missing.has(place):
				holed = true
			else:
				left[place] = true
		if not holed:
			continue
		while not left.is_empty():
			var bit: Array[int] = [left.keys()[0]]
			left.erase(bit[0])
			var next := 0
			while next < bit.size():
				var cell := shape.voxel_at(bit[next])
				next += 1
				for face: Vector3i in BloodFlow.FACES:
					if shape.holds(cell + face) and left.erase(shape.index_of(cell + face)):
						bit.append(shape.index_of(cell + face))
			if bit.size() < mini(LEAST_BIT, rig.wholes[bone].size()):
				for place in bit:
					if not body.is_glass(place):
						missing[place] = true


## Makes the figure's mesh over again with what is [member missing] out of it, over as many frames as it takes, and has it
## drawn as that.
func _draw_holes() -> void:
	var out := missing
	var parts := []
	var since := Time.get_ticks_usec()
	for bone in rig.bones.size():
		var called := rig.bones[bone]
		var holed := false
		for place in rig.wholes[bone]:
			if out.has(place):
				holed = true
				break
		if holed:
			parts.append(rig.source.bone_faces(called, _bone_index[bone], rig.shape, out))
		else:
			if not rig.faces.has(called):
				rig.faces[called] = rig.source.bone_faces(called, _bone_index[bone], rig.shape)
			parts.append(rig.faces[called])
		if Time.get_ticks_usec() - since > MESHING_USEC:
			await Engine.get_main_loop().process_frame
			# Brought up, or broken apart, before it was done.
			if not is_same(out, missing) or not is_valid():
				return
			since = Time.get_ticks_usec()
	if _whole == null:
		_whole = body.drawn.mesh
	_draw_as(VoxelRig.join(parts))


func _draw_as(mesh: Mesh) -> void:
	body.drawn.mesh = mesh
	body.redress()


## The figure's glass, a visor, posed as it is now, to shatter as the figure
## breaks apart ([GlassShards]): [code][the middle of each voxel of glass in
## the world, its colour (sRGB), its clarity][/code]. Empty lists for a figure
## with none.
func glass_points() -> Array:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var clarities := PackedFloat32Array()
	if body.glass_count > 0:
		_pose()
		for bone in rig.parts.size():
			if rig.parts[bone] == null:
				continue
			var frame := _frames[bone]
			var centers := rig.centers[bone]
			var wholes := rig.wholes[bone]
			for voxel in wholes.size():
				var whole := wholes[voxel]
				if not body.is_glass(whole):
					continue
				points.append(frame * centers[voxel])
				colors.append(body.color_of(whole))
				clarities.append(VoxelShape.clarity_of(rig.shape.flags[body.voxels[whole]]))
	return [points, colors, clarities]


## Works out where each bone's voxels are now, and its gear's, once a frame.
func _pose() -> void:
	var now := Engine.get_process_frames() * 4096 + Engine.get_physics_frames()
	if now == _posed_at:
		return
	_posed_at = now
	var skeleton_frame := _skeleton.global_transform
	var grow := Transform3D(Basis.from_scale(Vector3.ONE * rig.scale), Vector3.ZERO)
	for bone in rig.bones.size():
		var pose := _skeleton.get_bone_global_pose(_bone_index[bone])
		# Bones rest unrotated at their joints, so a voxel's place in the
		# figure's space, less its joint, is its place in its bone.
		_frames[bone] = skeleton_frame * pose * Transform3D(Basis.IDENTITY, -rig.joints[bone]) * grow
		_middles[bone] = _frames[bone] * rig.middles[bone]
	_gear.clear()
	_gear_frames.clear()
	_gear_middles.clear()
	_gear_radii.clear()
	for prop: VoxelModel in _model.gear():
		var shape := prop.shape
		var frame := prop.frame()
		var span := Vector3(shape.size) * VoxelShape.SCALE
		_gear.append(prop)
		_gear_frames.append(frame)
		_gear_middles.append(frame * (shape.corner + span * 0.5))
		_gear_radii.append((frame.basis * span).length() * 0.5 + VoxelShape.SCALE)


## The corners of the boxes its head's voxels fill, and those of everything its head carries with it
## (a helmet, horns, a beard), each bone's its own, in the world, as it is posed now.
func head_corners() -> PackedVector3Array:
	_pose()
	var head := _skeleton.find_bone(&"Head")
	var corners := PackedVector3Array()
	for bone in rig.bones.size():
		var over := _bone_index[bone]
		while over >= 0 and over != head:
			over = _skeleton.get_bone_parent(over)
		if over < 0 or rig.parts[bone] == null:
			continue
		var box := AABB(rig.parts[bone].corner, Vector3(rig.parts[bone].size) * VoxelShape.SCALE)
		for corner in 8:
			corners.append(_frames[bone] * box.get_endpoint(corner))
	return corners


## Whether a line from [param from] along [param heading], [param length]
## long, passes within [param radius] of [param point].
static func _passes_near(from: Vector3, heading: Vector3, length: float, point: Vector3, radius: float) -> bool:
	var along := clampf((point - from).dot(heading), 0.0, length)
	return (from + heading * along).distance_squared_to(point) <= radius * radius


func _hit(met: VoxelTerrain.Met) -> Hit:
	var hit := Hit.new()
	hit.point = met.point
	hit.normal = met.normal
	hit.distance = met.distance
	hit.face = BloodFlow.FACES.find(met.face)
	return hit


## The voxels of the figure model at [param path] as drawn, standing, with no figure of
## it there. Null, with an error, as [method _rig_of] is.
static func shape_of(path: String) -> VoxelShape:
	var found := _rig_of(path)
	return found.shape if found != null else null


## The rig of the figure model at [param path], read the first time it is asked
## for. Null, with an error, if it has no layout or cannot be read.
static func _rig_of(path: String) -> Rig:
	if _rigs.has(path):
		return _rigs[path]
	var rig: Rig = null
	if not VoxelRig.LAYOUTS.has(path):
		push_error("FigureVoxels: no layout for '%s' in VoxelRig.LAYOUTS, so it is drawn in its baked colours and never bleeds." % path)
	else:
		var source := VoxelRig.new()
		if source.load_vox(path, VoxelRig.LAYOUTS[path]):
			rig = _read(source)
	_rigs[path] = rig
	return rig


## The rig [param source] has shared its model's voxels out by.
static func _read(source: VoxelRig) -> Rig:
	var rig := Rig.new()
	rig.source = source
	rig.scale = source.scale / VoxelShape.SCALE
	var least := source.least
	rig.shape = source.make_shape()
	rig.bones_of.resize(rig.shape.length)
	# A part's frame is the figure's space shrunk by its scale.
	var to_shape := VoxelShape.SCALE / source.scale
	var total := 0.0
	for entry: Array in source.bones:
		var bone: StringName = entry[0]
		var number := rig.bones.size()
		rig.bones.append(bone)
		rig.joints.append(source.joint(bone))
		var weight: float = WOUND_WEIGHTS.get(bone, 0.0)
		var cells: Dictionary = source.cells.get(bone, {})
		if cells.is_empty():
			rig.parts.append(null)
			rig.offsets.append(Vector3i.ZERO)
			rig.places.append(PackedInt32Array())
			rig.cells.append([] as Array[Vector3i])
			rig.centers.append(PackedVector3Array())
			rig.wholes.append(PackedInt32Array())
			rig.weights.append(0.0)
			rig.middles.append(Vector3.ZERO)
			rig.radii.append(0.0)
			continue
		var low := Vector3i.MAX
		var high := Vector3i.MIN
		for cell: Vector3i in cells:
			low = low.min(cell)
			high = high.max(cell)
		var part := VoxelShape.new(high - low + Vector3i.ONE, source.voxel_corner(low) * to_shape)
		var places := PackedInt32Array()
		var at: Array[Vector3i] = []
		var centers := PackedVector3Array()
		var wholes := PackedInt32Array()
		for cell: Vector3i in cells:
			var place := part.index_of(cell - low)
			part.voxels[place] = 1
			part.count += 1
			places.append(place)
			at.append(cell - low)
			centers.append(part.center_of(place))
			var whole := rig.shape.index_of(cell - least)
			wholes.append(whole)
			rig.bones_of[whole] = number + 1
		rig.cells.append(at)
		rig.centers.append(centers)
		rig.wholes.append(wholes)
		part.rows = part.rows_of(part.voxels)
		var span := Vector3(part.size) * VoxelShape.SCALE
		rig.middles.append(part.corner + span * 0.5)
		rig.radii.append(span.length() * 0.5 * rig.scale + VoxelShape.SCALE)
		rig.parts.append(part)
		rig.offsets.append(low - least)
		rig.places.append(places)
		rig.weights.append(weight)
		total += weight
	if total > 0.0:
		for bone in rig.weights.size():
			rig.weights[bone] /= total
	return rig
