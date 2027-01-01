## What the player has set for themselves, whatever roster they play: their
## name, the window, how battles look and how loud everything is. Kept in [constant FILE], in the
## [SaveFolder], from one launch to the next, read back as the game starts and written as each changes.
##
## An autoload. Whether there is blood, how lamps are lit and what the camera does of
## itself stay where the battle reads them ([member Blood.enabled],
## [member Lamps.area_lights], [member CameraDirector.targeting] and
## [member CameraDirector.often]); this sets and saves them.
##
## The resolution is the window's size. Full screen, Godot always fills the
## screen at the desktop's own resolution, so there it is how finely the battle
## is drawn instead, scaled up to fit; the HUD and menus stay sharp.
extends Node

const FILE := "settings.cfg"
const DEFAULT_RESOLUTION := Vector2i(1280, 720)
## Offered on the Settings page, those that fit the screen ([method resolutions]).
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1366, 768), Vector2i(1600, 900),
	Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1080), Vector2i(2560, 1440),
	Vector2i(2560, 1600), Vector2i(3440, 1440), Vector2i(3840, 2160),
]
const NAME_LENGTH := 20

## Empty until the player has given one, which the main menu asks for first.
var player_name := "":
	set(value):
		player_name = value.strip_edges().left(NAME_LENGTH)
		_save()
## Where the last match the player joined was, to be offered again.
var last_address := "":
	set(value):
		last_address = value
		_save()
var resolution := DEFAULT_RESOLUTION:
	set(value):
		resolution = value
		_apply_window()
		_save()
var fullscreen := false:
	set(value):
		fullscreen = value
		_apply_window()
		_save()
var blood: bool:
	get:
		return Blood.enabled
	set(value):
		Blood.enabled = value
		_save()
var area_lights: bool:
	get:
		return Lamps.area_lights
	set(value):
		Lamps.area_lights = value
		_save()

## Whether attacks are lined up from over the shoulder.
var targeting_camera: bool:
	get:
		return CameraDirector.targeting
	set(value):
		CameraDirector.targeting = value
		_save()
## How many attacks are filmed from close to.
var action_cameras: CameraDirector.Often:
	get:
		return CameraDirector.often
	set(value):
		CameraDirector.often = value
		_save()

## While reading the file, when nothing is to be written or applied yet.
var _loading := false


func _ready() -> void:
	for bus: StringName in SoundBuses.DEFAULTS:
		SoundBuses.set_volume(bus, SoundBuses.DEFAULTS[bus])
	_load()
	# Listening from the first page on.
	Sounds.start()
	# The window opens as the project has it, which is the default. One that did
	# not was given its size on the command line (Godot keeps --resolution out of
	# OS.get_cmdline_args()), and keeps it until the player changes a setting.
	if get_window().size == DEFAULT_RESOLUTION and (resolution != DEFAULT_RESOLUTION or fullscreen):
		_apply_window()


## Sets how loud [param bus], one of [SoundBuses]', is, from 0 to 1, and saves it.
func set_volume(bus: StringName, share: float) -> void:
	SoundBuses.set_volume(bus, share)
	_save()


## The resolutions to choose from: the usual ones that fit the screen the window
## is on, that screen's own, and the one set.
func resolutions() -> Array[Vector2i]:
	var screen := DisplayServer.screen_get_size(get_window().current_screen)
	var fitting: Array[Vector2i] = []
	for size in RESOLUTIONS:
		if size.x <= screen.x and size.y <= screen.y:
			fitting.append(size)
	for size: Vector2i in [screen, resolution]:
		if size not in fitting and size.x > 0:
			fitting.append(size)
	fitting.sort()
	return fitting


func _apply_window() -> void:
	if _loading or not _owns_window():
		return
	var window := get_window()
	window.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	var screen := DisplayServer.screen_get_size(window.current_screen)
	window.scaling_3d_scale = minf(float(resolution.y) / screen.y, 1.0) if fullscreen else 1.0
	if fullscreen:
		return
	window.size = resolution
	# In the middle of the screen, but never with its title bar off the top,
	# where a window as tall as the screen would have it.
	var room := DisplayServer.screen_get_usable_rect(window.current_screen)
	var bar := window.position - window.get_position_with_decorations()
	var at := room.position + (room.size - resolution) / 2
	window.position = at.max(room.position + bar)


## Whether the window is the player's to change: not a headless run's, nor one
## rendering a movie, which is to come out the size asked for, nor the one
## Godot's editor holds in its Game tab.
func _owns_window() -> bool:
	return (
		DisplayServer.get_name() != "headless"
		and Engine.get_write_movie_path().is_empty()
		and not Engine.is_embedded_in_editor()
	)


func _load() -> void:
	var file := ConfigFile.new()
	var error := file.load(SaveFolder.path_to(FILE))
	if error != OK:
		if error != ERR_FILE_NOT_FOUND:
			push_error("Settings: cannot read '%s' (%s)." % [SaveFolder.path_to(FILE), error_string(error)])
		return
	_loading = true
	player_name = str(file.get_value("player", "name", player_name))
	last_address = str(file.get_value("match", "last_address", last_address))
	var size: Variant = file.get_value("window", "resolution", resolution)
	if size is Vector2i and size.x > 0 and size.y > 0:
		resolution = size
	fullscreen = bool(file.get_value("window", "fullscreen", fullscreen))
	blood = bool(file.get_value("battle", "blood", blood))
	area_lights = bool(file.get_value("battle", "area_lights", area_lights))
	targeting_camera = bool(file.get_value("battle", "targeting_camera", targeting_camera))
	action_cameras = clampi(
		int(file.get_value("battle", "action_cameras", action_cameras)), 0, CameraDirector.Often.size() - 1
	) as CameraDirector.Often
	for bus: StringName in SoundBuses.DEFAULTS:
		SoundBuses.set_volume(bus, float(file.get_value("sound", bus.to_lower(), SoundBuses.DEFAULTS[bus])))
	_loading = false


func _save() -> void:
	if _loading:
		return
	var file := ConfigFile.new()
	file.set_value("player", "name", player_name)
	file.set_value("match", "last_address", last_address)
	file.set_value("window", "resolution", resolution)
	file.set_value("window", "fullscreen", fullscreen)
	file.set_value("battle", "blood", blood)
	file.set_value("battle", "area_lights", area_lights)
	file.set_value("battle", "targeting_camera", targeting_camera)
	file.set_value("battle", "action_cameras", action_cameras)
	for bus: StringName in SoundBuses.DEFAULTS:
		file.set_value("sound", bus.to_lower(), SoundBuses.volume(bus))
	var error := file.save(SaveFolder.path_to(FILE))
	if error != OK:
		push_error("Settings: cannot write '%s' (%s)." % [SaveFolder.path_to(FILE), error_string(error)])
