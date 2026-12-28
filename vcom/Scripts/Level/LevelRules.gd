@tool
## What the rules see of a level: which cells are solid and which edges have
## something standing across them, read off its pieces, never their voxels.
##
## A solid piece ([member PieceKind.solid]) in the middle of a cell fills that
## cell, whatever its shape, and one on the edge between two cells stands
## across that edge, until it breaks: then it is gone from here at once
## ([method remove]), so sight, cover and paths change the moment it goes,
## however much of it is still to be seen falling. How worn a piece looks
## changes nothing here. Pieces that are not solid are left out altogether.
##
## A solid piece on a corner, where four cells meet, is kept apart, and only
## what holds pieces up and what breaks them reads it ([method is_unsupported],
## [VoxelWear]): to the fight it is decoration, which no sight line, step,
## cover, throw or round meets. [method is_solid] and [method has_edge], which
## the rest of the rules ask, never see it. A window ([member PieceKind.window])
## is kept apart the same way, wherever it stands: [method has_slot] and
## [method pieces_at], which what holds pieces up and breaks them asks, see it;
## the fight never does.
##
## The [Board] asks this. A level keeps one for the battle, made fresh from its
## [LevelData] as it loads, and so does whatever server runs the battle.
class_name LevelRules
extends RefCounted

## Emitted as piece [param index] leaves the rules from [param slot]
## ([method remove]), for whatever keeps something worked out from them: the
## board's walking graph ([Board]).
signal removed(index: int, slot: Vector3i)

## The pieces standing in each cell, across each edge and on each corner, by
## slot ([LevelData]), in the order placed.
var _cells := {}
var _edges := {}
var _corners := {}
## The windows standing, by slot, whatever kind of slot, in the order placed;
## and whether each piece is a window, by index.
var _windows := {}
var _is_window := PackedByteArray()
## Whether each piece of the level still stands to the rules, by index: one
## that is not solid never does.
var standing := PackedByteArray()
## The box, in cells, round every cell any piece was placed in, and round the
## cells of edges and corners too.
var bounds_min := Vector3i.ZERO
var bounds_max := Vector3i.ZERO
## The level's lowest layer of cells: its floor, which never breaks.
var bottom := 0


## The rules of [param data], built of [param library]'s kinds.
func _init(data: LevelData = null, library: PieceLibrary = null) -> void:
	if data == null or library == null:
		return
	var count := data.count()
	standing.resize(count)
	_is_window.resize(count)
	var kinds: Array[PieceKind] = []
	for id in data.kinds:
		kinds.append(library.find(StringName(id)))
	var first := true
	for index in count:
		var slot := data.slot_at(index)
		var low := LevelData.cell_of(slot)
		var high := LevelData.other_cell(slot)
		if first:
			bounds_min = low
			bounds_max = high
			first = false
		else:
			bounds_min = bounds_min.min(low)
			bounds_max = bounds_max.max(high)
		var kind := kinds[data.kind_at(index)]
		if kind == null or not kind.solid:
			continue
		standing[index] = 1
		if kind.window:
			_is_window[index] = 1
		var table := _table_for(index, slot)
		var here: PackedInt32Array = table.get(slot, PackedInt32Array())
		here.append(index)
		table[slot] = here
	bottom = bounds_min.y


## Whether a solid piece stands in [param cell].
func is_solid(cell: Vector3i) -> bool:
	return _cells.has(LevelData.centre_slot(cell))


## Whether a solid piece stands across the edge of [param cell] toward
## [param direction], one of the four ways across the ground, at the cell's
## own level.
func has_edge(cell: Vector3i, direction: Vector2i) -> bool:
	return _edges.has(LevelData.edge_slot(cell, direction))


## Whether a solid piece stands across the edge in [param slot].
func has_edge_slot(slot: Vector3i) -> bool:
	return _edges.has(slot)


## The pieces standing in [param cell], in the order placed: the last is the
## one on top, which is what a round striking the cell strikes.
func pieces_in(cell: Vector3i) -> PackedInt32Array:
	return _cells.get(LevelData.centre_slot(cell), PackedInt32Array())


## The pieces standing across the edge in [param slot], in the order placed.
func pieces_across(slot: Vector3i) -> PackedInt32Array:
	return _edges.get(slot, PackedInt32Array())


## Whether a solid piece stands on the corner in [param slot].
func has_corner_slot(slot: Vector3i) -> bool:
	return _corners.has(slot)


## The pieces standing on the corner in [param slot], in the order placed.
func pieces_on_corner(slot: Vector3i) -> PackedInt32Array:
	return _corners.get(slot, PackedInt32Array())


## The pieces standing in [param slot], whatever kind of slot it is, in the
## order placed: [method pieces_in], [method pieces_across] or
## [method pieces_on_corner], and the windows there too. For what holds pieces
## up and breaks them, not the fight.
func pieces_at(slot: Vector3i) -> PackedInt32Array:
	var here: PackedInt32Array = _table_of(slot).get(slot, PackedInt32Array())
	var windows: PackedInt32Array = _windows.get(slot, PackedInt32Array())
	if windows.is_empty():
		return here
	if here.is_empty():
		return windows
	var both := here.duplicate()
	both.append_array(windows)
	both.sort()
	return both


## Whether anything solid stands in [param slot], whatever kind of slot it is,
## a window too: what holds up whatever rests on the slot, not the fight.
func has_slot(slot: Vector3i) -> bool:
	return _table_of(slot).has(slot) or _windows.has(slot)


## Whether piece [param index] is a window ([member PieceKind.window]).
func is_window(index: int) -> bool:
	return index >= 0 and index < _is_window.size() and _is_window[index] != 0


## Every slot a window stands in.
func window_slots() -> Array[Vector3i]:
	var slots: Array[Vector3i] = []
	slots.assign(_windows.keys())
	return slots


## Every cell a solid piece stands in.
func solid_cells() -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	for slot: Vector3i in _cells:
		cells.append(LevelData.cell_of(slot))
	return cells


## Every edge a solid piece stands across, by slot.
func edge_slots() -> Array[Vector3i]:
	var slots: Array[Vector3i] = []
	slots.assign(_edges.keys())
	return slots


## Every corner a solid piece stands on, by slot.
func corner_slots() -> Array[Vector3i]:
	var slots: Array[Vector3i] = []
	slots.assign(_corners.keys())
	return slots


## Whether piece [param index] still stands.
func is_standing(index: int) -> bool:
	return index >= 0 and index < standing.size() and standing[index] != 0


## Takes piece [param index], standing in [param slot], out of the rules: it
## has broken, or fallen with what it stood on. Says so ([signal removed]) if
## it stood, and returns whether it did.
func remove(index: int, slot: Vector3i) -> bool:
	if not is_standing(index):
		return false
	standing[index] = 0
	var table := _table_for(index, slot)
	var here: PackedInt32Array = table.get(slot, PackedInt32Array())
	var at := here.find(index)
	if at >= 0:
		here.remove_at(at)
	if here.is_empty():
		table.erase(slot)
	else:
		table[slot] = here
	removed.emit(index, slot)
	return true


## The slots resting on the one at [param slot]: for a cell's middle, the
## middle of the cell above and the four edges and four corners round it; for
## an edge, the edge above and the corners at its ends; for a corner, the
## corner above and the four edges meeting there, whose ends it holds up.
static func resting_on(slot: Vector3i) -> Array[Vector3i]:
	var up := slot + Vector3i.UP
	var found: Array[Vector3i] = [up]
	if LevelData.is_centre(slot):
		var cell := LevelData.cell_of(up)
		for way: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			found.append(LevelData.edge_slot(cell, way))
		for way: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			found.append(LevelData.corner_slot(cell, way))
	elif LevelData.is_corner(slot):
		found.append_array(LevelData.edges_at(up))
	else:
		found.append_array(LevelData.ends_of(up))
	return found


## Whether whatever stands in [param slot] has nothing under it any more: for
## a cell's middle, no solid piece in the cell below; for an edge, none in the
## cells below it on either side, no piece across the edge below it and none
## on the corner below either end of it; for a corner, none in the four cells
## below it, across the four edges meeting below it, or on the corner below. A
## window holds up what rests on it as any piece does.
func is_unsupported(slot: Vector3i) -> bool:
	var below := slot + Vector3i.DOWN
	if LevelData.is_centre(slot):
		return not has_slot(below)
	if has_slot(below):
		return false
	for cell in LevelData.cells_of(below):
		if has_slot(LevelData.centre_slot(cell)):
			return false
	if LevelData.is_corner(slot):
		for edge in LevelData.edges_at(below):
			if has_slot(edge):
				return false
	else:
		for end in LevelData.ends_of(below):
			if has_slot(end):
				return false
	return true


## The table of whatever stands in slots like [param slot], but windows.
func _table_of(slot: Vector3i) -> Dictionary:
	if LevelData.is_centre(slot):
		return _cells
	return _corners if LevelData.is_corner(slot) else _edges


## The table piece [param index], standing in [param slot], is kept in.
func _table_for(index: int, slot: Vector3i) -> Dictionary:
	return _windows if is_window(index) else _table_of(slot)
