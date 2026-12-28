## The fog of war as it is drawn: how far each cell of a battlefield's air is seen
## now, and how far it has ever been, kept in a texture a texel a cell, which every
## shader that draws the map dims it by (FogOfWar.gdshaderinc). [FogOfWar] says
## which tiles are seen ([method light]); this is only how that looks.
##
## A tile that is seen lights the air over it, up to whatever is overhead, and what
## that air touches: the ground under it, and the walls, trunks and crates beside it.
## Something nobody can stand on - a hedge, a tree, a roof - is lit to its top with
## its side: the camera looks down on it, and its top dark over bright ground would
## read as a hole. Where somebody can stand, only being seen lights it, so what looks
## seen is.
##
## A surface is dimmed by the cell of air in front of it, so either side of a wall is
## lit by its own. Whatever changes fades over [constant FADE_SECONDS].
class_name FogCells
extends RefCounted

## Seconds the fog takes to clear off somewhere as it is seen, or to close over it.
const FADE_SECONDS := 0.3
const BESIDE: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]

## What the shaders read: red, how far each cell is seen now; green, how far it has
## ever been. x across, z down, y deep.
var texture := ImageTexture3D.new()

var _board: Board
var _size: Vector3i
## The texture's bytes, two a cell, by [method Board.index_of].
var _bytes := PackedByteArray()
## Whether each cell has ever been lit, a byte each: what outlives the map being
## closed and opened again ([method remember]). And whether any has been for the first
## time since that was last asked for ([method memory]).
var _ever := PackedByteArray()
var _has_grown := false
## How many of the tiles seen now light each cell, and those tiles, as a set of their
## indices.
var _lit := PackedInt32Array()
var _seen := {}
## The cells each tile lights, once worked out ([method _cells_of]).
var _lights := {}
## The cells whose texel is still on its way to what it should be, as a set.
var _fading := {}
## The tiles nobody could walk to as the battle started, as a set: tops of things.
var _perches := {}
## The tiles, by index, that light other cells than they did, something solid having
## gone from beside them, as a set.
var _outdated := {}


## For the battlefield [param board] is of, everyone on it standing where they start.
func _init(board: Board) -> void:
	_board = board
	_size = board.sight_size()
	var cells := _size.x * _size.y * _size.z
	_bytes.resize(cells * 2)
	_ever.resize(cells)
	_lit.resize(cells)
	texture.create(Image.FORMAT_RG8, _size.x, _size.z, _size.y, false, _images())
	var walked := {}
	for unit in board.combatants:
		var from := board.tile_at(unit.position)
		if unit.is_alive() and not walked.has(from):
			walked.merge(board.find_reachable(from, _size.x * _size.z).steps)
	for tile in board.tiles():
		if not walked.has(tile):
			_perches[tile] = true


## Has the tiles [param tiles], a set of their indices ([method Board.index_of]),
## and no others, seen from now on.
func light(tiles: Dictionary) -> void:
	for tile: int in _seen:
		if not tiles.has(tile) or _outdated.has(tile):
			for cell in _cells_of(tile):
				_lit[cell] -= 1
				if _lit[cell] == 0:
					_fading[cell] = true
	for tile: int in _outdated:
		_lights.erase(tile)
	for tile: int in tiles:
		if not _seen.has(tile) or _outdated.has(tile):
			for cell in _cells_of(tile):
				_lit[cell] += 1
				if _lit[cell] == 1:
					_fading[cell] = true
					_note(cell)
	_outdated.clear()
	_seen = tiles


## Has the tiles [param tiles], by their indices, known to have been seen, though they
## are not now.
func recall(tiles: PackedInt32Array) -> void:
	for tile in tiles:
		for cell in _cells_of(tile):
			_note(cell)


## Notes that [param cell] has been seen.
func _note(cell: int) -> void:
	if _ever[cell] == 0:
		_ever[cell] = 1
		_fading[cell] = true
		_has_grown = true


## Something solid has gone from [param cell]: what the tiles in its column and in those
## beside it light is worked out again, the next time any is. Nothing further off looks
## at it ([method _cells_of]).
func open_up(cell: Vector3i) -> void:
	var lowest := _board.sight_corner().y
	for way in BESIDE + ([Vector3i.ZERO] as Array[Vector3i]):
		for y in range(lowest, lowest + _size.y):
			var index := _board.index_of(Vector3i(cell.x + way.x, y, cell.z + way.z))
			if _lights.has(index):
				_outdated[index] = true


## Fades whatever is changing by [param delta] seconds: all the way, for INF.
func fade(delta: float) -> void:
	if _fading.is_empty():
		return
	var step := 255 if is_inf(delta) else clampi(ceili(255.0 * delta / FADE_SECONDS), 1, 255)
	for cell: int in _fading.keys():
		var at := cell * 2
		var now := _bytes[at]
		var ever := _bytes[at + 1]
		var seen := 255 if _lit[cell] > 0 else 0
		now = mini(now + step, 255) if seen > 0 else maxi(now - step, 0)
		ever = mini(ever + step, 255)
		_bytes[at] = now
		_bytes[at + 1] = ever
		if now == seen and ever == 255:
			_fading.erase(cell)
	texture.update(_images())


## Whether anywhere is still fading.
func is_fading() -> bool:
	return not _fading.is_empty()


## Whether a tile of [param index] is seen now.
func is_lit(index: int) -> bool:
	return _seen.has(index)


## Whether anywhere has been seen for the first time since [method memory] was last asked.
func has_grown() -> bool:
	return _has_grown


## Every cell that has ever been seen, packed small, to be given back to
## [method remember] should the map be opened again.
func memory() -> PackedByteArray:
	_has_grown = false
	return _ever.compress(FileAccess.COMPRESSION_ZSTD)


## Takes every cell [param seen] before, as [method memory] gave them, to have been.
## Nothing, for a battle just begun.
func remember(seen: PackedByteArray) -> void:
	if seen.is_empty():
		return
	var ever := seen.decompress(_ever.size(), FileAccess.COMPRESSION_ZSTD)
	for cell in ever.size():
		if ever[cell] != 0:
			_note(cell)


## The texture's bytes as its images, a layer of cells each, the lowest first.
func _images() -> Array[Image]:
	var images: Array[Image] = []
	var layer := _size.x * _size.z * 2
	for y in _size.y:
		images.append(Image.create_from_data(_size.x, _size.z, false, Image.FORMAT_RG8, _bytes.slice(y * layer, (y + 1) * layer)))
	return images


## The cells a tile lights when it is seen, by its index and theirs.
func _cells_of(tile: int) -> PackedInt32Array:
	if _lights.has(tile):
		return _lights[tile]
	var found := {}
	var cell := _board.cell_of_index(tile)
	var ground := _board.index_of(cell + Vector3i.DOWN)
	if ground >= 0:
		found[ground] = true
	var index := tile
	while index >= 0 and not _board.is_solid(cell):
		found[index] = true
		for way in BESIDE:
			if _board.is_solid(cell + way):
				_climb(cell + way, found)
		cell += Vector3i.UP
		index = _board.index_of(cell)
	if index >= 0:
		_climb(cell, found)
	_lights[tile] = PackedInt32Array(found.keys())
	return _lights[tile]


## Adds to [param found] the solid cell [param cell], beside air that is seen, all
## that stands on it, and the air over that, so its top is lit with its side: up to
## anywhere somebody could stand, which has to be seen for itself.
func _climb(cell: Vector3i, found: Dictionary) -> void:
	var index := _board.index_of(cell)
	var on_top := false
	while index >= 0 and not found.has(index):
		if not on_top and not _board.is_solid(cell):
			if not _perches.has(cell):
				return
			on_top = true
		found[index] = true
		cell += Vector3i.UP
		index = _board.index_of(cell)
