## A unit type's figure, standing by itself in a menu in the colours it would wear in a
## battle ([member livery]), or somebody's with all they have equipped ([method show_character]), to be turned and looked at all round: dragged with the
## mouse, with left and right while it has the keyboard, or with the right stick.
class_name FigurePreview
extends Control

## Radians a pixel dragged, and a second held.
const DRAG_TURN := 0.012
const TURN_SPEED := 2.6
## Which way it faces first: a little to one side of the camera.
const FIRST_TURN := 0.4
const FIELD_OF_VIEW := 22.0
## The middle of what is looked at, over the ground, and how much of the height over and
## under it has to be seen, and to each side: the widest figure's arms and horns, turned.
const LOOKED_AT := 1.0
const SEEN_UP := 1.25
const SEEN_ASIDE := 0.95
## Which way the camera is from there, and how much further off it stands than what is carried needs, as
## the figure stirs.
const LOOKED_FROM := Vector3(0.0, 0.22, 1.0)
const ROOM := 1.04
const BACKDROP := Color(0.27, 0.33, 0.42)
const GROUND := Color(0.33, 0.37, 0.41)

var livery: Dictionary[int, Color] = {}:
	set(value):
		livery = value
		if _figure != null:
			_figure.livery = value

var _view: SubViewport
var _camera: Camera3D
## What the figure stands on, and is turned by: a figure turns itself as its unit would
## have it.
var _stand: Node3D
var _figure: CharacterModel
## What the figure there carries, and the corners of it all as it stands, each as far from the middle of the
## stand (x) and as high over the ground (y) as it is, whichever way it is turned.
var _gear: Array[Item] = []
var _reach := PackedVector2Array()
## The figure that is to stand there once it is loaded, its livery, and who it is, as they would go
## into a battle; empty for none.
var _awaited := ""
var _awaited_livery: Dictionary[int, Color] = {}
var _awaited_as: Combatant


func _init() -> void:
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	tooltip_text = "Drag to turn"
	_view = SubViewport.new()
	add_child(_view)
	# Not in a SubViewportContainer, which would have it as many pixels as the menu has
	# units, and blurred in any window bigger than the smallest.
	var picture := TextureRect.new()
	picture.texture = _view.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.set_anchors_preset(PRESET_FULL_RECT)
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	picture.show_behind_parent = true
	add_child(picture)

	light(_view, BACKDROP)
	var ground := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.85
	disc.bottom_radius = 0.85
	disc.height = 0.1
	disc.radial_segments = 48
	ground.mesh = disc
	ground.position.y = -0.05
	ground.material_override = VoxelModel.plain_material(GROUND)
	_view.add_child(ground)
	_stand = Node3D.new()
	_stand.rotation.y = FIRST_TURN
	_view.add_child(_stand)
	_camera = make_camera(FIELD_OF_VIEW)
	_view.add_child(_camera)

	resized.connect(_frame)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	visibility_changed.connect(_rest)


## Gives [param view] a world of its own for a figure to be looked at in, before
## [param backdrop]: the sun and sky of a battle by day, toned down so that a face in the sun is
## about the colour that was chosen for it.
static func light(view: SubViewport, backdrop: Color) -> void:
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.gui_disable_input = true
	view.handle_input_locally = false
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = backdrop
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.78, 0.85, 0.95)
	world.environment.ambient_light_energy = 0.5
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 20.0
	sun.rotation_degrees = Vector3(-42.0, -38.0, 0.0)
	view.add_child(sun)


## A camera for such a world, seeing [param field] degrees up and down. A battle's fog of war, which
## every figure is drawn under by where it stands, is no part of what it sees.
static func make_camera(field: float) -> Camera3D:
	var camera := Camera3D.new()
	camera.fov = field
	camera.cull_mask |= FogOfWar.FREE_LAYER
	return camera


func _ready() -> void:
	get_viewport().size_changed.connect(_frame)
	_frame()
	_rest()


## Stands a figure of [param scene] there, turned as the last was, with nothing in its hands.
func show_figure(scene: PackedScene) -> void:
	if _figure != null:
		_stand.remove_child(_figure)
		_figure.queue_free()
	_figure = scene.instantiate() as CharacterModel
	_figure.livery = livery
	_gear = []
	_reach.clear()
	_stand.add_child(_figure)


## Has [param who]'s figure stand there in [param wearing], with all they have equipped where they would
## have it as a battle begins, as soon as it is loaded, a few frames from now: whoever is there stays till then.
func show_character(who: Character, wearing: Dictionary[int, Color]) -> void:
	_awaited = FigureScenes.path_of(who.figure)
	_awaited_livery = wearing
	_awaited_as = Combatant.new()
	_awaited_as.take_character(who)
	_awaited_as.ready_up()
	_stand_awaited()


## What the gamepad's d-pad does while this has the keyboard ([TabbedMenu]).
func gamepad_hint(_focused: Control) -> Array:
	return [[&"dpad_horizontal"], "Turn"]


func turn(by: float) -> void:
	_stand.rotation.y = wrapf(_stand.rotation.y + by, -PI, PI)


func _process(delta: float) -> void:
	_stand_awaited()
	# Nothing else on the page wants the stick; its keys may be being typed.
	if InputDevice.gamepad and OnScreenKeyboard.showing == null:
		turn(Input.get_axis(&"camera_rotate_left", &"camera_rotate_right") * TURN_SPEED * delta)
	if has_focus():
		turn(Input.get_axis(&"ui_left", &"ui_right") * TURN_SPEED * delta)


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		turn(motion.relative.x * DRAG_TURN)
		accept_event()
	elif event.is_action(&"ui_left") or event.is_action(&"ui_right"):
		# Held, they turn it: they are not to take the keyboard away.
		accept_event()


func _draw() -> void:
	if has_focus():
		draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), MenuStyle.ACCENT_COLOR, false, 2.0)


func _stand_awaited() -> void:
	if _awaited.is_empty():
		return
	# With anything else to carry it is another figure, or it would be seen changing what it holds.
	if _figure != null and _figure.scene_file_path == _awaited and _gear == _awaited_as.equipment:
		livery = _awaited_livery
	else:
		var scene := FigureScenes.of(_awaited)
		if scene == null:
			return
		livery = _awaited_livery
		show_figure(scene)
		_gear = _awaited_as.equipment
		_figure.carry(_awaited_as)
		_figure.take_up_pose()
		for corner in _figure.gear_corners():
			_reach.append(Vector2(Vector2(corner.x, corner.z).length(), corner.y))
		_frame()
	_figure.tint = _awaited_as.color
	_awaited = ""
	_awaited_as = null


## On a page that is not the one shown, the figure waits, and nothing is turned.
func _rest() -> void:
	var is_seen := is_visible_in_tree()
	set_process(is_seen)
	_view.process_mode = PROCESS_MODE_INHERIT if is_seen else PROCESS_MODE_DISABLED


## Draws it a pixel to each of the screen's, and stands the camera far enough back for the
## whole figure, whatever the shape it is seen in, and for all it carries, whichever way it is turned.
func _frame() -> void:
	if size.x <= 0.0 or size.y <= 0.0 or not is_inside_tree():
		return
	_view.size = Vector2i((size * get_viewport().get_stretch_transform().get_scale()).ceil())
	# How much is seen up, and aside, for each unit further off.
	var up := tan(deg_to_rad(FIELD_OF_VIEW * 0.5))
	var aside := up * size.x / size.y
	var back := maxf(SEEN_UP / up, SEEN_ASIDE / aside)
	var height := LOOKED_AT
	if not _reach.is_empty():
		# How far off the camera has to be to see a point over the middle of the view grows by
		# [code]over[/code] with each unit it is higher, and one under it by [code]under[/code] with each it is lower;
		# and with how far it is from the middle of the stand, at its worst as it is turned.
		var way := LOOKED_FROM.normalized()
		var over := way.z / up + way.y
		var under := way.z / up - way.y
		var top := (LOOKED_AT * over) + back
		var bottom := back - (LOOKED_AT * under)
		for point in _reach:
			top = maxf(top, (point.y * over + point.x * absf(way.z - way.y / up)) * ROOM)
			bottom = maxf(bottom, (point.x * (way.z + way.y / up) - point.y * under) * ROOM)
		# As high as has it need to be no further off for the one than for the other.
		height = (top - bottom) / (over + under)
		back = top - height * over
		for point in _reach:
			back = maxf(back, (point.x * Vector2(1.0 / aside, way.z).length() + (point.y - height) * way.y) * ROOM)
	var at := Vector3.UP * height
	_camera.look_at_from_position(at + LOOKED_FROM.normalized() * back, at)
