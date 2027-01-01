@tool
## Which ground a battle is fought on: a plot of the map set, and for each of its slots a
## parcel and which way round that lies ([MapSet], Docs/PLOTS.md). Whoever runs the battle
## rolls it ([method roll]), its players' games are sent it as a few numbers
## ([method facts]), and each lays the same level out of it ([method lay]), to the last
## piece and in the same order, since a battle knows pieces by their place in it.
##
## A parcel may lie any way that fills its slot: as it was painted, turned, or flipped as in
## a mirror. Pieces only ever turn, so a flipped one is given the turn that comes nearest to
## its reflection ([method mirror_turn]): for a wall, a roof or a gable that is exact.
class_name BattleLayout
extends RefCounted

## The ways a parcel can lie: quarter turns about up, counterclockwise seen from above, from
## 0 to 3, and [constant FLIPPED] more for one flipped left to right before it is turned.
const FLIPPED := 4
const WAYS := 8

## The plot, by its place in [member MapSet.plots].
var plot := 0
## The parcel in each of the plot's slots, by its place in [member MapSet.parcels], and the
## way each lies.
var parcels := PackedInt32Array()
var ways := PackedInt32Array()

## How a kind's reflection is turned to look most like the kind, by [member PieceKind.id].
static var _mirrors := {}


## The level a battle is fought on, put together, and what goes with it.
class Ground:
	var level: LevelData
	var library: PieceLibrary
	## Every height any of its buildings can be cut away from, lowest first.
	var heights := PackedInt32Array()
	## For each side, where its units start, in order, in the world.
	var starts: Array[PackedVector3Array] = []


## One drawn with [param rng]: any plot, as likely as any other, and in each slot any parcel
## that fits it, the same one again as likely as another, lying any way that fits. With
## [param on_plot] it is that plot, for a probe.
static func roll(rng: RandomNumberGenerator, on_plot := -1) -> BattleLayout:
	var maps := MapSet.current()
	var layout := BattleLayout.new()
	if maps.plots.is_empty():
		push_error("BattleLayout: the map set has no plots.")
		return layout
	layout.plot = on_plot if on_plot >= 0 else rng.randi_range(0, maps.plots.size() - 1)
	layout._fill(maps.plot_plans()[layout.plot], maps.parcel_plans(), rng)
	return layout


## Just the parcels of a layout of [param plan] drawn with [param rng], where they would
## lie, as a level of their own: to look at in the editor.
static func fill(plan: Plot.Plan, parcel_plans: Array[Parcel.Plan], rng: RandomNumberGenerator) -> LevelData:
	var layout := BattleLayout.new()
	layout._fill(plan, parcel_plans, rng)
	var data := LevelData.new()
	for at in plan.slots.size():
		_lay_parcel(data, parcel_plans[layout.parcels[at]], plan.slots[at], layout.ways[at])
	return data


func _fill(plan: Plot.Plan, parcel_plans: Array[Parcel.Plan], rng: RandomNumberGenerator) -> void:
	for slot in plan.slots:
		var fitting := range(parcel_plans.size()).filter(func(at: int) -> bool:
			return not ways_to_fit(parcel_plans[at].size, slot.size).is_empty())
		if fitting.is_empty():
			push_error("BattleLayout: no parcel is %s cells, as a slot of '%s' is." % [slot.size, plan.name])
			parcels.append(-1)
			ways.append(0)
			continue
		var parcel: int = fitting[rng.randi_range(0, fitting.size() - 1)]
		var fits := ways_to_fit(parcel_plans[parcel].size, slot.size)
		parcels.append(parcel)
		ways.append(fits[rng.randi_range(0, fits.size() - 1)])


## Every way ground [param size] cells across can lie to fill a slot [param into] across.
static func ways_to_fit(size: Vector2i, into: Vector2i) -> PackedInt32Array:
	var fits := PackedInt32Array()
	for way in WAYS:
		if (Vector2i(size.y, size.x) if way & 1 == 1 else size) == into:
			fits.append(way)
	return fits


## It in numbers, for a message: the plot, then each slot's parcel and the way it lies.
func facts() -> PackedInt32Array:
	var told := PackedInt32Array([plot])
	for at in parcels.size():
		told.append_array([parcels[at], ways[at]])
	return told


## The layout [param told] says ([method facts]), or null if this game has no such ground.
static func from_facts(told: Variant) -> BattleLayout:
	var maps := MapSet.current()
	if not (told is PackedInt32Array) or told.is_empty() or told[0] < 0 or told[0] >= maps.plots.size():
		return null
	var layout := BattleLayout.new()
	layout.plot = told[0]
	var plan := maps.plot_plans()[layout.plot]
	if plan == null or told.size() != 1 + plan.slots.size() * 2:
		return null
	for at in plan.slots.size():
		var parcel: int = told[1 + at * 2]
		var way: int = told[2 + at * 2]
		if parcel < 0 or parcel >= maps.parcels.size():
			return null
		if not ways_to_fit(maps.parcel_plans()[parcel].size, plan.slots[at].size).has(way):
			return null
		layout.parcels.append(parcel)
		layout.ways.append(way)
	return layout


## Puts its level together: the plot's pieces, in the order they were painted, but for
## any inside a slot, and then each slot's parcel, in the slots' order.
func lay() -> Ground:
	var maps := MapSet.current()
	var plan := maps.plot_plans()[plot]
	var ground := Ground.new()
	ground.library = plan.library
	ground.starts = plan.starts
	ground.level = LevelData.new()
	var under := _ground_under(plan.slots)
	for index in plan.level.count():
		var slot := plan.level.slot_at(index)
		var low := LevelData.cell_of(slot)
		var high := LevelData.other_cell(slot)
		# A piece on the very edge of a slot stands half outside it, and stays.
		var in_slot: int = under.get(Vector2i(low.x, low.z), -1)
		if in_slot >= 0 and in_slot == under.get(Vector2i(high.x, high.z), -1):
			continue
		ground.level.add(plan.level.kind_id(index), slot, plan.level.turn_at(index))
	var heights := {}
	for height in plan.heights:
		heights[height] = true
	for at in plan.slots.size():
		if parcels[at] < 0:
			continue
		var parcel := maps.parcel_plans()[parcels[at]]
		_lay_parcel(ground.level, parcel, plan.slots[at], ways[at])
		for height in parcel.heights:
			heights[height + plan.slots[at].cell.y] = true
	ground.heights = PackedInt32Array(heights.keys())
	ground.heights.sort()
	return ground


## Which of [param slots] each column of cells is in, by its x and z; the rest are left out.
static func _ground_under(slots: Array[Plot.Slot]) -> Dictionary:
	var under := {}
	for at in slots.size():
		for x in slots[at].size.x:
			for z in slots[at].size.y:
				under[Vector2i(slots[at].cell.x + x, slots[at].cell.z + z)] = at
	return under


## Adds [param parcel]'s pieces to [param level], lying [param way] in [param into].
static func _lay_parcel(level: LevelData, parcel: Parcel.Plan, into: Plot.Slot, way: int) -> void:
	var data := parcel.level
	var moved := LevelData.centre_slot(into.cell)
	# Each kind's reflection, worked out only for a parcel flipped.
	var mirrors := PackedInt32Array()
	if way >= FLIPPED:
		for id in data.kinds:
			mirrors.append(mirror_turn(parcel.library, StringName(id)))
	for index in data.count():
		var turn := data.turn_at(index)
		if way >= FLIPPED:
			turn = mirrors[data.kind_at(index)] - turn
		level.add(data.kind_id(index), slot_laid(data.slot_at(index), parcel.size, way) + moved, turn + (way & 3))


## Where a piece in [param slot] of a parcel [param size] cells across comes to stand with it
## lying [param way], from the least corner of the ground it then covers.
static func slot_laid(slot: Vector3i, size: Vector2i, way: int) -> Vector3i:
	var x := slot.x
	var z := slot.z
	var across := size
	if way >= FLIPPED:
		x = 2 * (across.x - 1) - x
	for step in way & 3:
		# As VoxelVolume.turned() turns a piece's voxels.
		var was := x
		x = z
		z = 2 * (across.x - 1) - was
		across = Vector2i(across.y, across.x)
	return Vector3i(x, slot.y, z)


## How many quarter turns bring the kind [param id] nearest to its own reflection, left to
## right, as it is painted unturned: 0 for one alike on both sides of that, as a wall across
## the way is, 2 for one alike front and back, as a gable's triangle is. Found by its voxels:
## the turn that puts the most of them where the reflection has one, and then the
## most of them in its colours.
static func mirror_turn(library: PieceLibrary, id: StringName) -> int:
	if _mirrors.has(id):
		return _mirrors[id]
	var kind := library.find(id)
	var shape := VoxelShape.read(kind.model, kind.model_transform) if kind != null else null
	var best := 0
	if shape != null:
		var best_missed := -1
		for turn in 4:
			var missed := 0
			for y in VoxelVolume.BLOCK:
				for z in VoxelVolume.BLOCK:
					for x in VoxelVolume.BLOCK:
						var mirrored := shape.voxels[shape.index_of(Vector3i(VoxelVolume.BLOCK - 1 - x, y, z))]
						# Where turning takes each voxel to, so the kind turned is asked backwards.
						var turned := shape.voxels[shape.index_of(VoxelVolume.turned(Vector3i(x, y, z), 4 - turn))]
						if (mirrored == 0) != (turned == 0):
							missed += 1000
						elif mirrored != turned:
							missed += 1
			if best_missed < 0 or missed < best_missed:
				best_missed = missed
				best = turn
	_mirrors[id] = best
	return best
