## The scenes of figures, for whatever shows one apart from the map ([PortraitStudio],
## [FigurePreview]). Each takes some tenth of a second to load, which goes on beside the game, so
## that no menu stops for it; the last few are kept, for going back and forth between them.
class_name FigureScenes
extends RefCounted

## What is worn by whoever has no figure of their own unit type's, painted their colour.
const PLAIN := "res://Scenes/Character_Bigger.tscn"
## As many as a faction has unit types. One the map shows costs nothing more to keep.
const MOST_KEPT := 4

## The last asked for, the one asked for longest ago first.
static var _kept: Array[PackedScene] = []
static var _loading: Dictionary[String, bool] = {}


## Where the figure [member Character.figure] says is, [param figure], or the plain one's for
## none, or for what is no figure at all: another player's game may have said it.
static func path_of(figure: String) -> String:
	return figure if figure.begins_with(Unit.FIGURES) and ResourceLoader.exists(figure, "PackedScene") else PLAIN


## The scene at [param path], one [method path_of] gave. Null while it loads: ask again the next
## frame.
static func of(path: String) -> PackedScene:
	for scene in _kept:
		if scene.resource_path == path:
			_keep(scene)
			return scene
	if not _loading.has(path) and not ResourceLoader.has_cached(path):
		_loading[path] = true
		ResourceLoader.load_threaded_request(path, "PackedScene")
	if _loading.has(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return null
	var loaded := (ResourceLoader.load_threaded_get(path) if _loading.erase(path) else load(path)) as PackedScene
	if loaded == null:
		push_error("FigureScenes: no figure at '%s'." % path)
		loaded = load(PLAIN) as PackedScene
	_keep(loaded)
	return loaded


static func _keep(scene: PackedScene) -> void:
	_kept.erase(scene)
	_kept.append(scene)
	if _kept.size() > MOST_KEPT:
		_kept.pop_front()
