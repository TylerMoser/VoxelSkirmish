## How far a figure's parts go through each other in every clip that poses the whole body: its
## horns, hat, hair and beard, shoulders, arms, what it holds, and its legs and skirt. The worst clip of each
## pair, and how many clips have it at two voxels or more. Run from vcom/:
##
##   godot --headless --path . --script <repo>/characters/_tools/check_overlaps.gd -- DwarfGuardian [<share> <shares>]
##
## Most of a minute whole. With a share (0 up) of so many it looks at only those clips, to run
## several side by side. A few voxels cannot be seen, nor can what goes on inside a hood or a sleeve:
## look at the clips it names (PreviewAnimations.gd) before changing anything. It knows no look and
## no sway, which check_live.gd does.
extends "res://Scripts/Characters/PreviewAnimations.gd"

const Measures := preload("measure_clips.gd")
const VOXEL := 0.0625
const MOMENTS := 9
## What is looked for in what, by any part of the bones' names; "held" is what it holds.
const PAIRS := [
	[["Pauldron", "Arm", "Hand", "held"], ["Ornament", "Head", "Beard", "Hat", "Tail"]],
	[["Ornament"], ["Chest", "Neck", "Pauldron"]],
	[["Hat", "Tail"], ["Chest", "Spine", "Neck", "Pauldron"]],
	[["Beard"], ["Chest", "Spine", "Hips", "Flap", "Hem", "Leg", "Foot", "Pauldron"]],
	[["Leg", "Foot"], ["FrontLeftHem", "FrontRightHem", "FrontLeftFlap", "FrontRightFlap"]],
]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var share := int(args[1]) if args.size() > 2 else 0
	var shares := int(args[2]) if args.size() > 2 else 1
	_model = (load("res://Scenes/%s.tscn" % args[0]) as PackedScene).instantiate()
	root.add_child(_model)
	await process_frame
	await process_frame
	_tree = _model.get_node(^"AnimationTree")
	_tree.active = false
	_model.set_process(false)
	var player: AnimationPlayer = _model.get_node(^"AnimationPlayer")
	var worst := {}
	var index := -1
	for clip in player.get_animation_list():
		var animation := player.get_animation(clip)
		if animation.find_track(^"Skeleton3D:Root", Animation.TYPE_POSITION_3D) < 0 \
				or animation.find_track(^"Skeleton3D:LeftFoot", Animation.TYPE_ROTATION_3D) < 0:
			continue
		index += 1
		if index % shares != share:
			continue
		_dress(clip)
		await process_frame
		var most := {}
		for moment in MOMENTS:
			player.play(clip)
			player.seek(animation.length * moment / (MOMENTS - 1), true)
			player.pause()
			var now := _overlaps()
			for pair: String in now:
				most[pair] = maxi(most.get(pair, 0), now[pair])
		for pair: String in most:
			var sofar: Array = worst.get(pair, [0, "", 0])
			if most[pair] > sofar[0]:
				sofar = [most[pair], clip, sofar[2]]
			worst[pair] = [sofar[0], sofar[1], sofar[2] + (1 if most[pair] >= 2 else 0)]
	var pairs := worst.keys()
	pairs.sort_custom(func(a: String, b: String) -> bool: return worst[a][0] > worst[b][0])
	for pair: String in pairs:
		if worst[pair][0] >= 2:
			print("%-34s %3d in %-26s %d clips" % [pair, worst[pair][0], worst[pair][1], worst[pair][2]])
	print("check_overlaps: %s, %d of %d" % [args[0], share, shares])
	quit()


## "part in part" -> how many of the level's voxels both have something in, as it is posed now.
func _overlaps() -> Dictionary:
	var cells := {}
	for part: Array in Measures.voxels_of(_model):
		for at: Vector3 in part[1]:
			(cells.get_or_add(Vector3i((at / VOXEL).floor()), {}) as Dictionary)[part[0]] = true
	var hits := {}
	for cell: Vector3i in cells:
		var here: Dictionary = cells[cell]
		if here.size() < 2:
			continue
		for pair: Array in PAIRS:
			for one: String in here:
				if not _is(one, pair[0]):
					continue
				for other: String in here:
					if other != one and _is(other, pair[1]):
						var name := "%s in %s" % [one, other]
						hits[name] = hits.get(name, 0) + 1
	return hits


static func _is(part: String, kinds: Array) -> bool:
	return kinds.any(func(kind: String) -> bool: return part.contains(kind))
