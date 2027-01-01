@tool
## Packs the .vox files as they are into an exported build. The game reads each
## model's voxels from its .vox as it runs ([VoxelShape], [FigureVoxels]), but an
## export keeps only what the importer made of one, and a preset's include filter
## does not bring back a file that has an importer. Without them a build starts,
## and draws next to nothing.
extends EditorExportPlugin


func _get_name() -> String:
	return "VoxExporter"


func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	_pack("res://")


## Packs every .vox in [param folder] and those under it, but for the addons'
## own, which are only the editor's.
func _pack(folder: String) -> void:
	for file in DirAccess.get_files_at(folder):
		if file.get_extension().to_lower() == "vox":
			var path := folder.path_join(file)
			add_file(path, FileAccess.get_file_as_bytes(path), false)
	for inner in DirAccess.get_directories_at(folder):
		if not inner.begins_with(".") and inner != "addons":
			_pack(folder.path_join(inner))
