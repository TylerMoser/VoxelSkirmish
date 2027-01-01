## Where everything kept from one launch to the next goes: rosters, settings and the
## ticket back to a match. An exported game keeps it beside its own executable, in a
## hidden folder, so that each copy of the game has rosters and settings of its own,
## however many there are on one PC (the user's, 2027-01-01).
##
## Run from Godot it is [code]user://[/code], as the executable is then Godot itself;
## so it is for a copy put where it may not write, which would otherwise lose
## everything.
class_name SaveFolder

const NAME := "save"
const SHARED := "user://"

static var _root := ""


## The full path of [param file], a file's or a folder's name, among what is saved.
static func path_to(file: String) -> String:
	if _root.is_empty():
		_root = _find()
	return _root.path_join(file)


static func _find() -> String:
	if not OS.has_feature("template"):
		return SHARED
	var folder := OS.get_executable_path().get_base_dir().path_join(NAME)
	DirAccess.make_dir_recursive_absolute(folder)
	if not _can_write(folder):
		push_error("SaveFolder: cannot write in '%s', so saves go to '%s', shared by every copy of the game that cannot." % [folder, OS.get_user_data_dir()])
		return SHARED
	# At every launch: a copy made of the folder does not always come out hidden.
	FileAccess.set_hidden_attribute(folder, true)
	return folder


## Whether files can be made in [param folder]: only making one tells.
static func _can_write(folder: String) -> bool:
	var trial := folder.path_join("trial.tmp")
	var file := FileAccess.open(trial, FileAccess.WRITE)
	if file == null:
		return false
	file.close()
	DirAccess.remove_absolute(trial)
	return true
