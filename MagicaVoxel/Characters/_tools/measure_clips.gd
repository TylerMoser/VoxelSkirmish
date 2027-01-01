## Measures baked figures through every clip that poses the whole body, voxel by voxel, holding what
## each clip holds: how far they go into the cover they are behind, how far out of the back of their
## tile, and how far into the floor. Always measure Character_Bigger as well: what matters is how much
## worse than it a new model is. Run from vcom/:
##
##   godot --headless --path . --script <repo>/characters/_tools/measure_clips.gd -- Character_Bigger DwarfGuardian [--all]
##
## The covers are the game's: low, a stone wall or a fence on the tile's edge, whose face is 6 voxels
## ahead of the middle of the tile and whose top is 16 up; high, a building's wall, 7 ahead and any
## height. A lean is measured only as far as the cover reaches, 8 to either side. In voxels of the
## level's, 16 a tile. With --all, every clip that goes into cover is listed, not the worst alone.
extends "res://Scripts/Characters/PreviewAnimations.gd"

const VOXEL := 0.0625
const LOW := 6.0
const LOW_TOP := 16.0
const HIGH := 7.0
const HALF_TILE := 8.0
const STEPS := 4
const SHOWN := 5


func _initialize() -> void:
	var names := OS.get_cmdline_user_args()
	var everything := names.has("--all")
	for name in names:
		if name != "--all":
			await _measure(name, everything)
	quit()


func _measure(name: String, everything: bool) -> void:
	_model = (load("res://Scenes/%s.tscn" % name) as PackedScene).instantiate()
	root.add_child(_model)
	await process_frame
	await process_frame
	_tree = _model.get_node(^"AnimationTree")
	_tree.active = false
	var player: AnimationPlayer = _model.get_node(^"AnimationPlayer")
	var under := {}
	var ahead := {}
	var behind := {}
	var clips := 0
	for clip in player.get_animation_list():
		var animation := player.get_animation(clip)
		if animation.find_track(^"Skeleton3D:Root", Animation.TYPE_POSITION_3D) < 0 \
				or animation.find_track(^"Skeleton3D:LeftFoot", Animation.TYPE_ROTATION_3D) < 0:
			continue
		clips += 1
		_dress(clip)
		player.play(clip)
		var low := clip.begins_with("crouch_") or clip.begins_with("hunker_") or clip.begins_with("overwatch_crouch_")
		var high := clip.begins_with("wall_") or clip.begins_with("hunker_")
		# What it holds is only measured against cover.
		if low or high:
			await _gear_in_place()
		else:
			await process_frame
		for step in STEPS + 1:
			player.play(clip)
			player.seek(animation.length * step / STEPS, true)
			player.pause()
			for part: Array in voxels_of(_model):
				for at: Vector3 in part[1]:
					if not part[0].begins_with("held"):
						_note(under, clip, -at.y / VOXEL, part[0])
					if not low and not high or absf(at.x) > HALF_TILE * VOXEL:
						continue
					var z := at.z / VOXEL
					if low and at.y < LOW_TOP * VOXEL:
						_note(ahead, clip, z - LOW, part[0])
					if high:
						_note(ahead, clip, z - HIGH, part[0])
					if not part[0].begins_with("held"):
						_note(behind, clip, -z - HALF_TILE, part[0])
	print("%s: %d clips" % [name, clips])
	print("  into the cover (below 0, short of it):")
	_list(ahead, everything)
	print("  out of the back of its tile, behind cover:")
	_list(behind, false)
	print("  into the floor:")
	_list(under, false)
	_model.free()


## Waits for what it was just given to be in its hands: the figure takes a few frames to put it there.
func _gear_in_place() -> void:
	var before := []
	var still := 0
	for frame in 60:
		await process_frame
		var now: Array = (_model.call(&"gear") as Array).map(func(prop: Object) -> Transform3D:
			return (_model.get_node(^"Skeleton3D/RightHand") as Node3D).global_transform.affine_inverse() * prop.frame())
		still = still + 1 if now == before else 0
		before = now
		if still >= 4:
			return


## Every bone's and prop's voxels of [param model] as posed now: [what, the middles of its voxels' far faces].
static func voxels_of(model: Node3D) -> Array:
	var figure: Object = model.call(&"voxels")
	figure.set(&"_posed_at", -1)
	figure.call(&"_pose")
	var parts := []
	for bone in figure.rig.bones.size():
		if figure.rig.parts[bone] != null:
			parts.append([String(figure.rig.bones[bone]), (figure._frames[bone] as Transform3D) * (figure.rig.centers[bone] as PackedVector3Array)])
	for prop: Object in model.call(&"gear"):
		var middles := PackedVector3Array()
		for place in prop.voxels.size():
			if prop.voxels[place] != 0:
				middles.append(prop.shape.center_of(place))
		parts.append(["held", prop.frame() * middles])
	return parts


## A voxel's middle is half a voxel short of its face.
func _note(most: Dictionary, clip: StringName, much: float, what: String) -> void:
	much += 0.5
	if not most.has(clip) or much > most[clip][0]:
		most[clip] = [much, what]


func _list(most: Dictionary, everything: bool) -> void:
	var clips := most.keys()
	clips.sort_custom(func(a, b): return most[a][0] > most[b][0])
	for at in clips.size():
		if at < SHOWN or everything and most[clips[at]][0] > 0.0:
			print("    %6.2f  %-28s %s" % [most[clips[at]][0], clips[at], most[clips[at]][1]])
