## Takes the pictures in every [Portrait]: a figure's head and shoulders, from the very
## model its unit wears in battle and in the colours it wears there, so there is nothing to
## draw, and nothing to draw again when a model or its colours change.
##
## [method picture] gives a texture at once, the plain backdrop, which becomes the
## picture a few frames later wherever it is shown. Each look, a figure in its
## [Livery] before its character's own colour, is taken once and kept.
##
## A node of its own under the root, made the first time it is asked for anything, as
## [Sounds] is. It has nothing to do with the map: each figure stands in a world of its
## own, for as long as it takes.
class_name PortraitStudio
extends Node

## Pixels along each side: more than any is shown at, in the biggest window there is.
const SIZE := 256
## Looks kept, the last asked for. One no longer kept is still there for whoever shows it.
const MOST_KEPT := 96
## How many figures stand for theirs at once.
const AT_ONCE := 3
## Frames a figure has to take up its pose, and for what hangs from it to settle.
const POSE_FRAMES := 4
const FIELD_OF_VIEW := 20.0
## Which way they look, a little to one side, and where the camera looks from, a little over them.
const TURN := 0.45
const LOOKED_FROM := Vector3(0.0, 0.16, 1.0)
## How far is seen of them from the middle of the picture to its edges, in metres: as little as what they wear on
## their heads leaves, for their faces to be as big as can be, but for a margin round it. And how far
## the middle of the picture may be over or under the middle of the head, to have that under its top.
const SEEN_LEAST := 0.57
const SEEN_MOST := 0.8
const MARGIN := 0.05
const LOWEST := -0.16
const HIGHEST := 0.06
## How much of its strength their colour keeps as the backdrop, and how bright that is for one of
## no more than half the brightness there can be, and for one of all of it. Muted, or it would be all there
## was to see of them, and no darker than lets a dark figure stand out.
const BACKDROP_SATURATION := 0.5
const BACKDROP_DARKEST := 0.33
const BACKDROP_BRIGHTEST := 0.55


## A figure having its picture taken.
class Sitting:
	var texture: ImageTexture
	var figure: String
	var livery: Dictionary[int, Color]
	var color: Color
	var view: SubViewport
	var camera: Camera3D
	var model: CharacterModel
	## Frames it has stood there.
	var stood := 0


static var _one: PortraitStudio

## The pictures, by what they are of, the one asked for longest ago first.
var _kept: Dictionary[String, ImageTexture] = {}
var _waiting: Array[Sitting] = []
var _sitting: Array[Sitting] = []


## The head and shoulders of the figure of the scene at [param figure], as
## [member Character.figure] has it, in [param livery], for somebody told apart by
## [param color]. With no figure, the plain one's, painted that colour.
static func picture(figure: String, livery: Dictionary[int, Color], color: Color) -> Texture2D:
	if not is_instance_valid(_one):
		_one = PortraitStudio.new()
		# Deferred: the root may be busy adding the very scene that asked.
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_one)
	return _one._picture(figure, livery, color)


## What is behind somebody told apart by [param color].
static func backdrop(color: Color) -> Color:
	return Color.from_hsv(color.h, color.s * BACKDROP_SATURATION,
		clampf(remap(color.v, 0.5, 1.0, BACKDROP_DARKEST, BACKDROP_BRIGHTEST), BACKDROP_DARKEST, BACKDROP_BRIGHTEST))


func _init() -> void:
	name = "PortraitStudio"
	# For the menus, which stop the game under them.
	process_mode = PROCESS_MODE_ALWAYS
	set_process(false)
	RenderingServer.frame_post_draw.connect(_on_drawn)


func _picture(figure: String, livery: Dictionary[int, Color], color: Color) -> Texture2D:
	figure = FigureScenes.path_of(figure)
	var look := "%s %s %s" % [figure, color.to_html(false), _spelled(livery)]
	var texture: ImageTexture = _kept.get(look)
	if texture == null:
		texture = ImageTexture.create_from_image(_blank(backdrop(color)))
		# With nothing drawn at all there is nothing to take a picture of.
		if DisplayServer.get_name() != "headless":
			var sitting := Sitting.new()
			sitting.texture = texture
			sitting.figure = figure
			sitting.livery = livery.duplicate()
			sitting.color = color
			_waiting.append(sitting)
			set_process(true)
	# Last of them again.
	_kept.erase(look)
	_kept[look] = texture
	while _kept.size() > MOST_KEPT:
		_kept.erase(_kept.keys()[0])
	return texture


func _process(_delta: float) -> void:
	for sitting in _sitting:
		sitting.stood += 1
		if sitting.stood == POSE_FRAMES:
			_aim(sitting)
			sitting.view.render_target_update_mode = SubViewport.UPDATE_ONCE
	# One a frame: the first of its kind has its voxels read.
	if _sitting.size() < AT_ONCE:
		for sitting: Sitting in _waiting.slice(0, AT_ONCE):
			var scene := FigureScenes.of(sitting.figure)
			if scene != null:
				_waiting.erase(sitting)
				_seat(sitting, scene)
				break
	if _waiting.is_empty() and _sitting.is_empty():
		set_process(false)


## Stands [param sitting]'s figure, of [param scene], in a world of its own.
func _seat(sitting: Sitting, scene: PackedScene) -> void:
	sitting.model = scene.instantiate() as CharacterModel
	if sitting.model == null:
		push_error("PortraitStudio: no figure at '%s'." % sitting.figure)
		return
	sitting.view = SubViewport.new()
	sitting.view.size = Vector2i(SIZE, SIZE)
	sitting.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	FigurePreview.light(sitting.view, backdrop(sitting.color))
	sitting.camera = FigurePreview.make_camera(FIELD_OF_VIEW)
	sitting.view.add_child(sitting.camera)
	sitting.model.livery = sitting.livery
	sitting.model.tint = sitting.color
	# Turned by what it stands on: it turns itself as its unit would have it.
	var stand := Node3D.new()
	stand.rotation.y = TURN
	stand.add_child(sitting.model)
	sitting.view.add_child(stand)
	add_child(sitting.view)
	_sitting.append(sitting)


## Points the camera at the head, wherever the figure's is, and whatever is on it.
func _aim(sitting: Sitting) -> void:
	var head := sitting.model.head()
	var view := Basis.looking_at(-LOOKED_FROM)
	var aside := 0.0
	var top := 0.0
	var figure := sitting.model.voxels()
	for corner in figure.head_corners() if figure != null else PackedVector3Array():
		var seen_at := (corner - head) * view
		# A beard may hang out of the bottom.
		if seen_at.y > 0.0:
			aside = maxf(aside, absf(seen_at.x))
			top = maxf(top, seen_at.y)
	var seen := clampf(maxf(aside, (top - LOWEST) * 0.5) + MARGIN, SEEN_LEAST, SEEN_MOST)
	var at := head + view.y * clampf(top + MARGIN - seen, LOWEST, HIGHEST)
	sitting.camera.look_at_from_position(at + view.z * seen / tan(deg_to_rad(FIELD_OF_VIEW * 0.5)), at)


## The frame is on the screen, and so are the pictures asked for in it: none is drawn while the
## window is down in the taskbar, which then wait for it.
func _on_drawn() -> void:
	for sitting: Sitting in _sitting.duplicate():
		if sitting.stood < POSE_FRAMES:
			continue
		_sitting.erase(sitting)
		var image := sitting.view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		image.generate_mipmaps()
		sitting.texture.update(image)
		sitting.view.queue_free()


static func _blank(color: Color) -> Image:
	var image := Image.create_empty(SIZE, SIZE, true, Image.FORMAT_RGBA8)
	image.fill(color)
	image.generate_mipmaps()
	return image


## [param livery] in a word, the same whatever order its places were changed in.
static func _spelled(livery: Dictionary[int, Color]) -> String:
	var places := livery.keys()
	places.sort()
	return ",".join(places.map(func(place: int) -> String: return "%d:%s" % [place, livery[place].to_html(false)]))
