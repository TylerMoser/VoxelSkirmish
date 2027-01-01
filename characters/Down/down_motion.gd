## How each way of lying downed is come to and got up from: a fall, from whatever the figure was doing,
## through a few poses written for it, and a rise back to its feet. Only the prototype's.
extends "down_poses.gd"

## How long each fall takes, and when it is heard to land, in seconds.
const FALL_FOR := [0.0, 1.3, 1.1, 1.05, 1.1]
const LANDS := [0.0, 0.42, 0.5, 0.58, 0.52]
const RISE_FOR := 1.15
## When, rising, it is on one knee.
const KNEELS := 0.6

var _corners := {}
## Each fall's and rise's key poses, worked out once for each pose they start from or end in.
var _keys := {}


## What the figure's skeleton is doing now, as a pose.
func from_skeleton(skeleton: Skeleton3D) -> Pose:
	var pose := _pose()
	for bone: StringName in _parent:
		pose.hold(bone, skeleton.get_bone_pose_rotation(skeleton.find_bone(bone)))
	pose.move(skeleton.get_bone_pose_position(skeleton.find_bone(&"Root")) / scale - (_rest[&"Root"] as Vector3),
		skeleton.get_bone_pose_position(skeleton.find_bone(&"Hips")) / scale - (_rest[&"Hips"] as Vector3))
	return pose


## Has [param skeleton] stand as [param pose].
func show(pose: Pose, skeleton: Skeleton3D) -> void:
	for bone: StringName in _parent:
		var index := skeleton.find_bone(bone)
		skeleton.set_bone_pose_rotation(index, pose.rotations[bone])
		if bone == &"Root" or bone == &"Hips":
			skeleton.set_bone_pose_position(index, (_rest[bone] + (pose.root if bone == &"Root" else pose.hips)) * scale)


## [param along] of the way from [param from] to [param to]; a little past it for a bounce.
func mix(from: Pose, to: Pose, along: float) -> Pose:
	var pose := _pose()
	for bone: StringName in _parent:
		pose.rotations[bone] = (from.rotations[bone] as Quaternion).slerp(to.rotations[bone], along).normalized()
	return pose.move(from.root.lerp(to.root, along), from.hips.lerp(to.hips, along))


## The fall to option [param which], [param time] seconds in, from [param start].
func fall(which: int, weapon: String, start: Pose, time: float) -> Pose:
	var known := [which, start]
	if _keys.has(known):
		return _on_the_ground(_at(_keys[known], time))
	var end := down(which, weapon)
	var keys: Array = []
	# Each key: when, the pose, and how it is come to: over 1 speeding up, as something falling does,
	# under 1 slowing down.
	match which:
		1: keys = [[0.0, start, 1.0], [0.13, _reel(0.7), 0.6], [0.42, _on_knees(-0.35), 1.7], [0.72, _on_knees(0.25), 1.0],
			[1.05, end, 2.0], [1.13, mix(_on_knees(0.25), end, 0.94), 0.6], [1.24, end, 1.6]]
		2: keys = [[0.0, start, 1.0], [0.12, _reel(1.0), 0.6], [0.5, _dropping(), 1.6], [0.62, _landed_sitting(weapon), 0.7],
			[0.98, end, 1.0]]
		3: keys = [[0.0, start, 1.0], [0.12, _reel(0.8), 0.6], [0.36, _spinning(), 1.0], [0.58, end, 1.8],
			[0.68, _bounced(end, 1.3), 0.6], [0.8, end, 1.7]]
		4: keys = [[0.0, start, 1.0], [0.1, _reel(1.2), 0.6], [0.3, _thrown(), 0.8], [0.52, end, 1.7],
			[0.64, _bounced(end, 1.8), 0.6], [0.78, end, 1.8]]
	_keys[known] = keys
	return _on_the_ground(_at(keys, time))


## The way back up from option [param which], [param time] seconds in, to [param up], as it stood before.
func rise(which: int, weapon: String, up: Pose, time: float) -> Pose:
	var known := ["up", which, up]
	if _keys.has(known):
		return _on_the_ground(_at(_keys[known], time))
	var knee := _crouch(0.0, &"rifle" if weapon == "gun" else &"unarmed", false)
	knee.move(knee.root + Vector3(0, 0, 2.0), knee.hips)
	_dress(knee)
	_keys[known] = [[0.0, down(which, weapon), 1.0], [KNEELS, knee, 0.0], [RISE_FOR, up, 0.0]]
	return _on_the_ground(_at(_keys[known], time))


func _at(keys: Array, time: float) -> Pose:
	for index in range(1, keys.size()):
		if time <= keys[index][0]:
			var from: Array = keys[index - 1]
			var to: Array = keys[index]
			var along: float = clampf((time - float(from[0])) / (float(to[0]) - float(from[0])), 0.0, 1.0)
			var ease_by: float = to[2]
			return mix(from[1], to[1], smoothstep(0.0, 1.0, along) if ease_by == 0.0 else pow(along, ease_by) if ease_by >= 1.0 else 1.0 - pow(1.0 - along, 1.0 / ease_by))
	return mix(keys[-1][1], keys[-1][1], 1.0)


## [param pose], lifted if any of the body has gone into the ground.
func _on_the_ground(pose: Pose) -> Pose:
	var low := 0.0
	for bone: StringName in rig.cells:
		if rig.voxel_count(bone) == 0 or SOFT.any(func(part: String) -> bool: return String(bone).contains(part)):
			continue
		if not _corners.has(bone):
			var box := rig.bone_box(bone)
			var points := PackedVector3Array()
			for corner in 8:
				points.append(box.get_endpoint(corner) / scale)
			_corners[bone] = points
		for at in pose.at(bone) * (_corners[bone] as PackedVector3Array):
			low = minf(low, at.y)
	# A box's corners reach further than what is in it, so a little under is let be.
	low = minf(low + 0.8, 0.0)
	return pose.move(pose.root - Vector3.UP * low, pose.hips)


func _bounced(end: Pose, by: float) -> Pose:
	var pose := mix(end, end, 1.0)
	return pose.move(end.root + Vector3.UP * by, end.hips)


## Both hands [param out] to the sides of the chest, [param up] and [param ahead] of it.
func _arms(pose: Pose, out: float, up: float, ahead: float, front := Vector3(0, 0, 1)) -> void:
	var chest := pose.at(&"Chest").origin
	var left := Vector3.UP.cross(front)
	for side: Array in [[&"Left", 1.0], [&"Right", -1.0]]:
		_hand(pose, side[0], chest + left * float(side[1]) * (_wide() + out) + Vector3.UP * up + front * ahead,
			left * float(side[1]) - Vector3.UP * 0.6 - front * 0.4)


## Driven back by the hit, [param hard]: the chest and the head thrown back, the arms left behind.
func _reel(hard: float) -> Pose:
	var pose := _pose()
	pose.move(Vector3(0, 0, -1.2 * hard), Vector3(0, -1.4 * hard, -1.0 * hard))
	_point(pose, &"Hips", Vector3(0.05, 1, -0.12 * hard), Vector3(0.1, 0, 1))
	_point(pose, &"Spine", Vector3(0.1, 1, -0.32 * hard), Vector3(0.2, 0, 1))
	_point(pose, &"Chest", Vector3(0.16, 1, -0.5 * hard), Vector3(0.34 * hard, 0, 1))
	_point(pose, &"Neck", Vector3(0.1, 1, -0.4 * hard), Vector3(0.3 * hard, 0, 1))
	_point(pose, &"Head", Vector3(0.2, 1, -0.75 * hard), Vector3(0.4 * hard, 0.2, 1))
	_foot(pose, &"Left", _ankle(Vector3(2.2, 0, 1.6)), 8.0, -12.0 * hard)
	_foot(pose, &"Right", _ankle(Vector3(-2.2, 0, -2.6)), -16.0)
	_arms(pose, 3.5, 1.0, 4.5)
	_dress(pose)
	return pose


## Dropped to the knees, the body upright for a moment and swaying [param ahead].
func _on_knees(ahead: float) -> Pose:
	var pose := _pose()
	var front := _way(38 if ahead > 0.0 else 24)
	var left := Vector3.UP.cross(front)
	_point(pose, &"Hips", Vector3.UP + front * ahead * 0.3, front)
	_point(pose, &"Spine", Vector3.UP + front * ahead * 0.8 + left * 0.1, front)
	_point(pose, &"Chest", Vector3.UP + front * ahead * 1.3 + left * 0.16, front)
	_point(pose, &"Neck", Vector3.UP + front * ahead * 1.6 + left * 0.2, front)
	_point(pose, &"Head", Vector3.UP + front * ahead * 2.4 + left * 0.35, front)
	_legs_under(pose, front, left)
	_arms(pose, 1.5, -7.0, 1.0 + ahead * 6.0, front)
	_dress(pose)
	return pose


## The legs gone from under it, sitting down on nothing.
func _dropping() -> Pose:
	var pose := _pose()
	var high: float = rig.joints[&"Hips"].y
	pose.move(Vector3(0, 0, -3.0), Vector3(0, -high * 0.72, -1.0))
	_point(pose, &"Hips", Vector3(0, 1, -0.45), Vector3(0.1, 0, 1))
	_point(pose, &"Spine", Vector3(0, 1, -0.2), Vector3(0.1, 0, 1))
	_point(pose, &"Chest", Vector3(-0.1, 1, 0.1), Vector3(0.1, 0, 1))
	_point(pose, &"Neck", Vector3(-0.1, 1, 0.2), Vector3(0, 0, 1))
	_point(pose, &"Head", Vector3(-0.2, 1, 0.1), Vector3(0, 0, 1))
	_leg(pose, &"Left", Vector3(0.35, 0.35, 1), Vector3(0.3, -0.5, 1), Vector3(0.2, 1, 0.3))
	_leg(pose, &"Right", Vector3(-0.5, 0.4, 1), Vector3(-0.2, -0.7, 0.7), Vector3(-0.2, 1, 0.4))
	_arms(pose, 4.0, 3.0, 5.0)
	_dress(pose)
	return pose


## Landed sitting, the body thrown forward over its legs by it.
func _landed_sitting(weapon: String) -> Pose:
	var pose := mix(down(2, weapon), down(2, weapon), 1.0)
	var ahead := _way(10)
	_point(pose, &"Spine", Vector3.UP + ahead * 0.3, ahead)
	_point(pose, &"Chest", Vector3.UP + ahead * 0.9, ahead)
	_point(pose, &"Neck", Vector3.UP + ahead * 1.2, ahead)
	_point(pose, &"Head", Vector3.UP * 0.6 + ahead * 1.2, ahead)
	_dress(pose)
	return pose


## Spun round by the hit, its knees gone, on its way over on to its side.
func _spinning() -> Pose:
	var pose := _pose()
	var top := _way(-45)
	var front := _way(62)
	var high: float = rig.joints[&"Hips"].y
	pose.move(top * -2.0, Vector3(0, -high * 0.42, 0))
	_point(pose, &"Hips", Vector3.UP + top * 0.45, front)
	_point(pose, &"Spine", Vector3.UP + top * 0.7, front)
	_point(pose, &"Chest", Vector3.UP + top * 0.95 - front * 0.2, front)
	_point(pose, &"Neck", Vector3.UP + top * 1.0 - front * 0.3, front)
	_point(pose, &"Head", Vector3.UP + top * 0.9 - front * 0.6, front)
	_leg(pose, &"Left", -Vector3.UP * 0.8 + front * 0.8, -Vector3.UP - front * 0.7, front)
	_leg(pose, &"Right", -Vector3.UP * 0.7 + front - top * 0.5, -Vector3.UP - front * 0.4 - top * 0.4, front)
	_arms(pose, 5.0, 3.0, 2.0, front)
	_dress(pose)
	return pose


## Knocked clean off its feet, on its way over on to its back.
func _thrown() -> Pose:
	var pose := _pose()
	var top := _way(-140)
	var front := -top
	var high: float = rig.joints[&"Hips"].y
	pose.move(front * 1.5, Vector3(0, -high * 0.3, 0))
	_point(pose, &"Hips", Vector3.UP * 0.7 + top * 0.8, front + Vector3.UP)
	_point(pose, &"Spine", Vector3.UP * 0.7 + top * 0.9, front + Vector3.UP)
	_point(pose, &"Chest", Vector3.UP * 0.75 + top * 0.8, front + Vector3.UP)
	_point(pose, &"Neck", Vector3.UP + top * 0.5, front)
	_point(pose, &"Head", Vector3.UP + top * 0.35, front)
	_leg(pose, &"Left", front - Vector3.UP * 0.15, front * 0.8 - Vector3.UP * 0.7, front + Vector3.UP)
	_leg(pose, &"Right", front * 0.8 - Vector3.UP * 0.6, front * 0.5 - Vector3.UP, front + Vector3.UP * 0.6)
	_arms(pose, 3.0, 5.0, 6.0, front)
	_dress(pose)
	return pose


## How far to turn while falling, in radians, for option [param which] to lie clear of what stands next to its
## tile, facing [param facing] until then: the least turn with the least of the body in the way.
## [param blocked] says whether the tile so many across and along from its own is.
func clear_turn(which: int, weapon: String, facing: float, blocked: Callable) -> float:
	var pose := down(which, weapon)
	var body := PackedVector3Array()
	for bone: StringName in rig.cells:
		if not String(bone).contains("Arm") and not String(bone).contains("Hand"):
			body.append_array(pose.at(bone) * _middles_of(bone))
	var best := 0.0
	var least := INF
	for step in 24:
		# 0, 15, -15, 30, ...
		var turn := deg_to_rad(15.0 * ceili(step / 2.0) * (1.0 if step % 2 == 1 else -1.0))
		var into := 0
		var by := Basis(Vector3.UP, facing + turn)
		for at in body:
			var on := by * at * scale
			var tile := Vector2i(floori(on.x + 0.5), floori(on.z + 0.5))
			if tile != Vector2i.ZERO and blocked.call(tile):
				into += 1
		if into < least:
			least = into
			best = turn
	print("option %d %s: turned %d degrees, %d of %d voxels in the way" % [which, weapon, roundi(rad_to_deg(best)), least, body.size()])
	return best
