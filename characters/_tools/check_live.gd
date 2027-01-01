## Drives a figure through its own calls, as the game does, with a shield on its arm, and counts how
## many of its voxels are in that shield or have come out through its front, frame by frame, after
## everything that works on the pose while the game runs: the look, and what hangs swaying
## (HangModifier.gd). Also the furthest each hanging bone, and the head, turns from one frame to the next, in
## degrees, and in what: more than about 10 shows as a jerk, unless the head it hangs from turns as far. Run from vcom/, with --fixed-fps 60:
##
##   godot --headless --path . --fixed-fps 60 --script <repo>/characters/_tools/check_live.gd -- DwarfGuardian tower warhammer [out.png]
##
## The shield is steel or tower, and the other hand's a gun or a blade PreviewAnimations.gd knows.
## With a picture to write, which wants a window (no --headless), it is seen half way through each.
extends "res://Scripts/Characters/PreviewAnimations.gd"

const VOXEL := 0.0625
## How far ahead of a shield's front something still counts as having come through it, in metres.
const THROUGH := 0.5

var _doing := ""
var _inside := {}
var _jerk := {}
var _was := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_build_stage("three_quarter", 30.0)
	_model = (load("res://Scenes/%s.tscn" % args[0]) as PackedScene).instantiate()
	root.add_child(_model)
	await process_frame
	var guns: Array[Item] = []
	var blades: Array[Item] = []
	var none: Array[Item] = []
	var shields: Array[Item] = [load(SHIELDS[args[1]])]
	if GUNS.has(args[2]):
		guns.append(load(GUNS[args[2]]))
	else:
		blades.append(load(BLADES[args[2]]))
	_model.call(&"equip", guns, blades, none, none, shields)
	(_model.get_node(^"Skeleton3D") as Skeleton3D).skeleton_updated.connect(_look)
	var foe := Vector3(0, 1.4, 1)
	# What it is doing, for how many frames, and how that is begun.
	var steps := [
		["carry", 25, func() -> void: _model.shield_raised = false],
		["guard", 35, func() -> void: _model.shield_raised = true],
		["guard low", 30, func() -> void: _model.cover = LineOfSight.Cover.LOW],
		["hunker", 40, func() -> void: _model.hunkered = true],
		["guard again", 30, func() -> void:
			_model.hunkered = false
			_model.cover = LineOfSight.Cover.NONE],
		["block", 25, func() -> void: _model.block()],
		["flinch", 25, func() -> void: _model.flinch(foe * 3.0)],
	]
	if blades.is_empty():
		steps.append(["aim", 35, func() -> void: _model.aim_at(foe * 5.0)])
	else:
		steps.append(["ready", 35, func() -> void: _model.ready_strike(foe)])
		steps.append(["strike", 60, func() -> void: _model.strike(foe)])
		steps.append(["parry", 50, func() -> void:
			_model.stand_easy()
			_model.parry(foe)])
	steps.append(["easy", 30, func() -> void: _model.stand_easy()])
	steps.append(["cheer", 30, func() -> void: _model.celebrate()])
	var pictures := [[]]
	for step: Array in steps:
		_doing = step[0]
		(step[2] as Callable).call()
		for frame: int in step[1]:
			await process_frame
			if args.size() > 3 and frame == step[1] / 2:
				await RenderingServer.frame_post_draw
				pictures[0].append(root.get_texture().get_image())
	if args.size() > 3:
		_sheet(pictures).save_png(args[3])
	for what: String in _inside:
		if _inside[what] >= 2:
			print("%s: %d" % [what, _inside[what]])
	print("check_live: %s, %s, %s: most turned in a frame: %s" % [args[0], args[1], args[2], _jerk])
	quit()


## Looks at the pose as it is drawn: read any later, it is the one from before the modifiers.
func _look() -> void:
	var skeleton: Skeleton3D = _model.get_node(^"Skeleton3D")
	var hanging: Array = skeleton.find_children("Hang*", "SkeletonModifier3D", false, false).map(
		func(hang: Node) -> StringName: return hang.get(&"bone"))
	for bone: StringName in [&"Head"] + hanging:
		var chest := skeleton.get_bone_global_pose(skeleton.find_bone(&"Chest")).basis.orthonormalized()
		var now := (chest.inverse() * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).basis.orthonormalized()).get_rotation_quaternion()
		if _was.has(bone):
			var turned := snappedf(rad_to_deg(now.angle_to(_was[bone])), 0.1)
			if turned > (_jerk.get(bone, [0.0]) as Array)[0]:
				_jerk[bone] = [turned, _doing]
		_was[bone] = now
	var figure: Object = _model.call(&"voxels")
	if figure == null or figure.rig == null:
		return
	figure.set(&"_posed_at", -1)
	figure.call(&"_pose")
	for prop: Object in _model.call(&"gear"):
		if String(prop.get_parent().get_path()).contains("ShieldGrip"):
			_count(figure, prop)


func _count(figure: Object, shield: Object) -> void:
	var filled := {}
	var last := -9999
	for place: int in shield.voxels.size():
		if shield.voxels[place] != 0:
			var cell := Vector3i((shield.shape.center_of(place) / VOXEL).floor())
			filled[cell] = true
			last = maxi(last, cell.z)
	var into := (shield.frame() as Transform3D).affine_inverse()
	for bone: int in figure.rig.bones.size():
		var part := String(figure.rig.bones[bone])
		# The arm it is on is behind it by how it is worn.
		if figure.rig.parts[bone] == null or part in ["LeftUpperArm", "LeftLowerArm", "LeftHand", "LeftPauldron"]:
			continue
		var inside := 0
		var through := 0
		for at: Vector3 in into * (figure._frames[bone] as Transform3D) * (figure.rig.centers[bone] as PackedVector3Array):
			var cell := Vector3i((at / VOXEL).floor())
			if filled.has(cell):
				inside += 1
			elif cell.z > last and at.z < last * VOXEL + THROUGH and filled.has(Vector3i(cell.x, cell.y, last)):
				through += 1
		for found: Array in [["in", inside], ["through", through]]:
			var what := "%-12s %s %s the shield" % [_doing, part, found[0]]
			_inside[what] = maxi(_inside.get(what, 0), found[1])
