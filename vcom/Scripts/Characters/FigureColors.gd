## The colours one figure's model is drawn in, by their places in its palette: what
## there is to recolour on it ([RecolorPage]). Read from the model itself, once.
class_name FigureColors
extends RefCounted

## The scene of the figure ([member Character.figure]).
var scene: PackedScene
## Every place some voxel of it has, in order.
var places := PackedInt32Array()
## The model's own colour for every place of its palette, worn or not.
var colors := PackedColorArray()

static var _read := {}


## Those of the figure of the scene at [param path]. Null for no path, for a figure
## painted all in its unit's colour ([member CharacterModel.own_colors]), and for one that
## cannot be read.
static func of(path: String) -> FigureColors:
	if not _read.has(path):
		_read[path] = _of(path)
	return _read[path]


static func _of(path: String) -> FigureColors:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var made := FigureColors.new()
	made.scene = load(path) as PackedScene
	var figure := made.scene.instantiate() as CharacterModel if made.scene != null else null
	if figure == null:
		return null
	var shape := FigureVoxels.shape_of(figure.voxel_model) if figure.own_colors else null
	figure.free()
	if shape == null:
		return null
	made.colors = shape.colors
	for place in range(Livery.FIRST_PLACE, Livery.LAST_PLACE + 1):
		if shape.voxels.has(place):
			made.places.append(place)
	return made
