## The ways of lying downed there are to choose from (death.md, section 6), written as the game's
## animations are: poses in code, worked out from each figure's own joints, so they fit any figure.
## Only the prototype's: the one chosen goes into HumanoidAnimations.gd when the real thing is built.
##
##   1  Slumped forward on the knees, head down.
##   2  Sitting collapsed, legs out in front.
##   3  Curled on one side.
##   4  On the back, arms flung out.
##
## Each is laid out by which way its bones point over the ground, the figure having faced +z before it
## fell, then put down on the ground and over the middle of its tile, and its limbs reached to the ground.
extends "res://Scripts/Characters/HumanoidAnimations.gd"

const NAMES := ["", "Slumped on the knees", "Sitting collapsed", "Curled on one side", "On the back"]
## What lies on the ground: cloth and beards may sink in a little.
const SOFT := ["Flap", "Hem", "Beard"]

var _made := {}


## The pose of option [param which], holding [param weapon] ("gun", "blade" or "") on the ground.
func down(which: int, weapon: String) -> Pose:
	var key := "%d %s" % [which, weapon]
	if not _made.has(key):
		var pose := _pose()
		match which:
			1: _slumped(pose, weapon)
			2: _sitting(pose, weapon)
			3: _curled(pose, weapon)
			4: _on_back(pose, weapon)
		dress_down(pose)
		center(pose)
		_made[key] = pose
	return _made[key]


## Everything the model has of its own (beard, flaps, plates) in place, the beard along the chest
## rather than hanging as it does on somebody upright.
func dress_down(pose: Pose) -> void:
	_dress(pose)
	for bone: StringName in _hang:
		var chest := pose.at(&"Chest").basis
		var parent := pose.at(_parent[bone]).basis
		var along := Quaternion((parent.inverse() * chest).orthonormalized())
		pose.hold(bone, Quaternion.IDENTITY.slerp(along, 0.8))


# --- Measuring ---------------------------------------------------------------

## The box the voxels of [param bones] fill, in the rig's voxels; of all of them with none given.
func extent(pose: Pose, bones := [], without: Array = []) -> AABB:
	var low := Vector3.INF
	var high := -Vector3.INF
	for bone: StringName in rig.cells:
		if (not bones.is_empty() and not bone in bones) or without.any(func(part: String) -> bool: return String(bone).contains(part)):
			continue
		var middles := _middles_of(bone)
		if middles.is_empty():
			continue
		var frame := pose.at(bone)
		var half := (frame.basis.x.abs() + frame.basis.y.abs() + frame.basis.z.abs()) * 0.5
		for at in frame * middles:
			low = low.min(at - half)
			high = high.max(at + half)
	return AABB(low, high - low)


## Moves the whole of it up or down until the lowest of [param bones] is on the ground.
func _put_down(pose: Pose, bones: Array) -> void:
	pose.move(pose.root - Vector3.UP * extent(pose, bones, SOFT).position.y, pose.hips)


## Puts it over the middle of its tile, arms and what they hold not counted.
func center(pose: Pose) -> void:
	var middle := extent(pose, [], ["Arm", "Hand"]).get_center()
	pose.move(pose.root - Vector3(middle.x, 0, middle.z), pose.hips)


# --- Placing bones -------------------------------------------------------------

## The way [param degrees] round from straight ahead, over the ground.
static func _way(degrees: float) -> Vector3:
	return Vector3(sin(deg_to_rad(degrees)), 0, cos(deg_to_rad(degrees)))


## Turns [param bone] so its top points [param up] and its front as near [param front] as it can.
func _point(pose: Pose, bone: StringName, up: Vector3, front: Vector3) -> void:
	var y := up.normalized()
	var z := (front - y * y.dot(front)).normalized()
	pose.face(bone, Basis(y.cross(z), y, z))


## Turns a leg: the thigh and the shin pointing [param thigh] and [param shin], the toes [param toes].
## [param cap] is the way the kneecap faces, when the leg is too straight to say.
func _leg(pose: Pose, side: StringName, thigh: Vector3, shin: Vector3, toes: Vector3, cap := Vector3.UP) -> void:
	# The shin folds back from the thigh, so the kneecap is on the other side.
	var front := thigh.normalized() - shin.normalized()
	if front.length() < 0.3:
		front = cap
	_point(pose, StringName(side + "UpperLeg"), -thigh, front)
	_point(pose, StringName(side + "LowerLeg"), -shin, front if front.cross(shin).length() > 0.1 else cap)
	var sole := shin - toes.normalized() * shin.dot(toes.normalized())
	_point(pose, StringName(side + "Foot"), -(sole if sole.length() > 0.2 else Vector3.DOWN), toes)


## The point on the ground at [param at], a hand's thickness up.
func _ground(at: Vector3, up := 1.1) -> Vector3:
	return Vector3(at.x, up, at.z)


## The right hand on the ground at [param at], with what it holds lying flat, pointing [param forward].
func _lay(pose: Pose, weapon: String, at: Vector3, forward: Vector3, pole: Vector3) -> void:
	match weapon:
		"gun":
			_hold(pose, &"Right", _item(at, forward, Vector3.UP.cross(forward)), rifle_grip, pole)
		"blade":
			_hold(pose, &"Right", _item(at, forward, Vector3.UP.cross(forward)), sword_grip, pole)
		_:
			_hand(pose, &"Right", at, pole)


## How far from the middle of the body its shoulders are.
func _wide() -> float:
	return rig.joints[&"LeftUpperArm"].x


## Half as thick as a leg is, front to back.
func _shin_thick() -> float:
	return rig.bone_box(&"LeftLowerLeg").size.z / scale * 0.5


# --- 1: slumped forward on the knees -----------------------------------------

func _slumped(pose: Pose, weapon: String) -> void:
	var ahead := _way(38)
	var left := _way(38 + 90)
	# Folded over as far as it takes for the head to come down on the ground.
	var least := 0.4
	var most := 1.5
	for turn in 14:
		var fold := (least + most) * 0.5
		_fold(pose, ahead, left, fold)
		_legs_under(pose, ahead, left)
		if extent(pose, [&"Head", &"LeftOrnament", &"RightOrnament"]).position.y > 0.0:
			least = fold
		else:
			most = fold
	var chest := pose.at(&"Chest").origin
	var hips := pose.at(&"Hips").origin
	# One arm trails back beside it, the other is flung out ahead with the weapon.
	_hand(pose, &"Left", _ground(chest + left * (_wide() + 4.0) - ahead * 4.5), Vector3.UP + left * 0.6)
	_lay(pose, weapon, _ground(chest - left * (_wide() + 4.0) + ahead * 3.0), ahead + left * 0.25, Vector3.UP - left)


func _fold(pose: Pose, ahead: Vector3, left: Vector3, fold: float) -> void:
	pose.move(Vector3.ZERO, Vector3.ZERO)
	for bone: Array in [[&"Hips", 42.0, 0.04], [&"Spine", 62.0, 0.1], [&"Chest", 80.0, 0.16], [&"Neck", 96.0, 0.16]]:
		var lean := deg_to_rad(float(bone[1]) * fold)
		var up: Vector3 = Vector3.UP * cos(lean) + ahead * sin(lean) + left * float(bone[2])
		_point(pose, bone[0], up, ahead * cos(lean) - Vector3.UP * sin(lean))
	# The head on its side, the face turned out from under it.
	var bow := deg_to_rad(108.0 * fold)
	_point(pose, &"Head", Vector3.UP * cos(bow) + ahead * sin(bow) + left * 0.3, left * 0.75 + ahead * cos(bow) - Vector3.UP * sin(bow))


func _legs_under(pose: Pose, ahead: Vector3, left: Vector3) -> void:
	for side: Array in [[&"Left", 1.0], [&"Right", -1.0]]:
		var out: Vector3 = left * float(side[1])
		_leg(pose, side[0], ahead + out * 0.28 - Vector3.UP * 0.45, -ahead - out * 0.12 - Vector3.UP * 0.02, -ahead)
	_put_down(pose, [&"LeftLowerLeg", &"RightLowerLeg", &"LeftUpperLeg", &"RightUpperLeg"])


# --- 2: sitting collapsed ----------------------------------------------------

func _sitting(pose: Pose, weapon: String) -> void:
	var ahead := _way(10)
	var left := _way(100)
	_point(pose, &"Hips", Vector3.UP - ahead * 0.34 + left * 0.06, ahead)
	_point(pose, &"Spine", Vector3.UP + ahead * 0.02 + left * 0.2, ahead)
	_point(pose, &"Chest", Vector3.UP + ahead * 0.24 + left * 0.34, ahead + left * 0.1)
	_point(pose, &"Neck", Vector3.UP + ahead * 0.6 + left * 0.5, ahead)
	_point(pose, &"Head", Vector3.UP * 0.8 + ahead * 0.5 + left * 0.75, ahead + left * 0.1)
	# One leg straight out, the other fallen open, its foot tucked in to the first.
	_leg(pose, &"Left", ahead + left * 0.42, ahead + left * 0.36, Vector3.UP + left * 0.7)
	_leg(pose, &"Right", ahead * 0.62 - left * 0.9, ahead * 0.75 + left * 0.62, Vector3.UP * 0.2 - left + ahead * 0.4)
	_put_down(pose, [&"Hips", &"LeftUpperLeg", &"RightUpperLeg", &"LeftLowerLeg", &"RightLowerLeg"])
	var hips := pose.at(&"Hips").origin
	_hand(pose, &"Left", _ground(hips + left * (_wide() + 5.0) + ahead * 0.5), -ahead + left)
	_lay(pose, weapon, _ground(hips - left * (_wide() + 3.5) - ahead * 0.5), ahead * 0.9 - left * 0.3, -ahead - left)


# --- 3: curled on one side ---------------------------------------------------

func _curled(pose: Pose, weapon: String) -> void:
	# On its left side along the tile's diagonal, rolled a little on to its front.
	var top := _way(-45)
	var front := _way(45)
	var over := -Vector3.UP * 0.25
	_point(pose, &"Hips", top - front * 0.12, front + over)
	_point(pose, &"Spine", top + front * 0.12 + Vector3.UP * 0.12, front + over)
	_point(pose, &"Chest", top + front * 0.36 + Vector3.UP * 0.14, front + over)
	_point(pose, &"Neck", top + front * 0.6 + Vector3.UP * 0.1, front)
	_point(pose, &"Head", top + front * 0.7, front * 0.6 + Vector3.UP * 0.8)
	# The leg underneath drawn up, the other over it and further.
	_leg(pose, &"Left", front * 0.75 - top * 0.6, -front * 0.55 - top * 0.8, -top * 0.4 + front)
	_leg(pose, &"Right", front * 1.0 - top * 0.15 - Vector3.UP * 0.65, -front * 0.3 - top * 1.0 - Vector3.UP * 0.55, front - top * 0.3)
	_put_down(pose, [&"Hips", &"Spine", &"Chest", &"Head", &"LeftUpperLeg", &"LeftLowerLeg"])
	var chest := pose.at(&"Chest").origin
	_hand(pose, &"Left", _ground(chest + front * 6.5 + top * 5.0), top)
	_lay(pose, weapon, _ground(chest + front * 7.0 - top * 1.5), front * 0.35 - top, Vector3.UP + front)


# --- 4: on the back ----------------------------------------------------------

func _on_back(pose: Pose, weapon: String) -> void:
	# Along the tile's diagonal, the head away from what felled it.
	var top := _way(-140)
	var left := top.cross(Vector3.UP)
	_point(pose, &"Hips", top, Vector3.UP + left * 0.3)
	_point(pose, &"Spine", top + Vector3.UP * 0.16, Vector3.UP + left * 0.16)
	_point(pose, &"Chest", top + Vector3.UP * 0.2 - left * 0.08, Vector3.UP)
	_point(pose, &"Neck", top + Vector3.UP * 0.22 - left * 0.15, Vector3.UP)
	_point(pose, &"Head", top + Vector3.UP * 0.12 - left * 0.22, Vector3.UP - left * 0.45)
	_put_down(pose, [&"Hips", &"Spine", &"Chest", &"Head"])
	# One knee fallen out flat, the other still up, its foot on the ground.
	var hip := pose.at(&"LeftUpperLeg").origin
	_leg(pose, &"Left", -top * 0.62 + left * 0.85 - Vector3.UP * 0.1, -top * 0.85 - left * 0.62 - Vector3.UP * 0.1, left - top * 0.5)
	hip = pose.at(&"RightUpperLeg").origin
	var long: float = rig.joints[&"RightUpperLeg"].y - rig.joints[&"RightFoot"].y
	var ankle := _ground(hip - top * long * 0.62 - left * 1.2, rig.joints[&"RightFoot"].y)
	pose.reach(&"RightUpperLeg", &"RightLowerLeg", &"RightFoot", ankle, Vector3.UP - left * 0.5, KNEE,
		Vector3.ZERO, Basis(-left * -1.0, Vector3.UP, (-left * -1.0).cross(Vector3.UP)))
	var chest := pose.at(&"Chest").origin
	_hand(pose, &"Left", _ground(chest + left * (_wide() + 6.0) + top * 5.0), Vector3.UP - top)
	_lay(pose, weapon, _ground(chest - left * (_wide() + 5.5) + top * 1.0), -top - left * 0.15, Vector3.UP + top)
