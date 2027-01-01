## Checks that every voxel of a model lands on the bone its generator drew it for: the
## generator's --bones file against the model's layout in VoxelRig. Run from vcom/:
##
##   godot --headless --path . --script <repo>/characters/_tools/check_bones.gd -- res://Characters/DwarfGuardian.vox <bones.json>
##
## Prints how many voxels each bone has and every mismatch (the first 20), then the count of them.
extends SceneTree

const VoxelRig := preload("res://Scripts/Characters/VoxelRig.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var rig := VoxelRig.new()
	if args.size() < 2 or not VoxelRig.LAYOUTS.has(args[0]) or not rig.load_vox(args[0], VoxelRig.LAYOUTS[args[0]]):
		push_error("check_bones: name a model with a layout, and its bones file.")
		quit(1)
		return
	var meant: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	var wrong := 0
	var seen := 0
	for bone: StringName in rig.cells:
		if rig.voxel_count(bone) > 0:
			print("  %-16s %d" % [bone, rig.voxel_count(bone)])
		for cell: Vector3i in rig.cells[bone]:
			seen += 1
			# A rig cell is the model's voxel turned on to Godot's axes: (x, z, -y).
			var key := "%d,%d,%d" % [cell.x, -cell.z, cell.y]
			if meant.get(key, "") != String(bone):
				wrong += 1
				if wrong <= 20:
					print("  voxel %s is drawn for %s, but the layout gives it to %s" % [key, meant.get(key, "no bone"), bone])
	print("check_bones: %s: %d voxels, %d drawn, %d on the wrong bone" % [args[0], seen, meant.size(), wrong])
	quit(0 if wrong == 0 and seen == meant.size() else 1)
