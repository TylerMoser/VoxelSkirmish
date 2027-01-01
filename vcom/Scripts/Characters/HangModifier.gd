## Has what hangs from a figure's head, a beard or a helmet's horsehair, hang as it should while the game runs,
## whichever way [code]AimModifier.gd[/code], just before this, has turned the head to look: down
## from the chin, clear of the chest, and swaying a little behind whatever the head does. A
## [SkeletonModifier3D], so it works on the pose the animations leave each frame and never builds
## up. [code]BakeCharacter.gd[/code] adds one for each bone the model's layout says hangs
## ([code]"hang"[/code] in [code]VoxelRig.gd[/code]).
##
## The animations have it hanging too, but know nothing of a look, which is worked out as the
## game goes: turned with a head looking over its shoulder, a long beard would be inside the
## shoulder. So it turns only part of the way with the head, is brought out in front of the
## chest where it would be in it, and lies on a belly that is in its way. Nor do they know of a
## shield held in front of him, which it is kept behind.
##
## What hangs behind the head goes all the way round with it, and is kept out of the head as that
## bows and off the back instead ([method _off_the_head], [method _off_the_back]).
##
## Only for show, as the whole figure is.
extends SkeletonModifier3D

## How much of the way to either side that the head turns from the chest it turns with it.
const TURNED := 0.45
## How much of the way that the head tips back, looking up, it is lifted off the chest with it, so
## it does not come away from the chin.
const LIFTED := 0.4
## The furthest it is brought forward from the chin to clear the chest, in metres: any more would
## show as a gap.
const MOST_OUT := 0.14
## How it sways: how hard its end is drawn back to where it should hang, a second squared, and
## how fast that settles, as a share of not swinging past at all. About two swings a second,
## gone in two or three.
const DRAWN := 170.0
const SETTLES := 0.38
## The furthest it sways, in degrees.
const MOST_SWAY := 24.0
## The longest step the sway is worked out in, and the longest frame it takes in at all, in
## seconds; and how far its end may be from where it should be, in metres, before it is taken to
## have been put somewhere else and starts again hanging still.
const STEP := 1.0 / 60.0
const LONGEST := 0.1
const PUT_ELSEWHERE := 1.0
## Where a shield on the left arm is, from the skeleton, and how far past its edges what hangs is
## still kept behind it, in metres.
const SHIELD_GRIP := ^"LeftHand/ShieldGrip"
const EDGE := 0.06
## How fast it is swung out of a shield's way, and how fast it comes back once that is gone, in
## degrees a second: a shield can be put away between one frame and the next.
const PUSHED := 420.0
const LET_GO := 120.0

## The bone that hangs, and the one it hangs straight down as.
@export var bone := &"Beard"
@export var plumb := &"Hips"
## Its voxels and those of what hangs from it, in its own space at rest.
@export var box := AABB()
## The body's it lies against, in the chest's space at rest.
@export var body_box := AABB()

var _bone := -1
var _plumb := -1
var _head := -1
var _chest := -1
var _offset := Vector3.ZERO
## Whether it hangs behind the head rather than in front of the chest.
var _behind := false
## Where its end is, and is going, in the world, and where it should have been last frame.
var _end := Vector3.ZERO
var _speed := Vector3.ZERO
var _end_was := Vector3.ZERO
var _swaying := false
## The shield it was last kept behind, and that one's box as it is held, in the grip's space.
var _shield: Node3D
var _shield_box := AABB()
## How far it is swung back for one, in radians, and about which axis of the skeleton's.
var _back := 0.0
var _back_about := Vector3.RIGHT


func _skeleton_changed(_old: Skeleton3D, new: Skeleton3D) -> void:
	_bone = -1
	if new == null:
		return
	_bone = new.find_bone(bone)
	_plumb = new.find_bone(plumb)
	_chest = new.find_bone(&"Chest")
	if _bone >= 0:
		_head = new.get_bone_parent(_bone)
		_offset = new.get_bone_rest(_bone).origin
		_behind = _offset.z < 0.0


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	if _bone < 0:
		_skeleton_changed(null, skeleton)
		if _bone < 0:
			return
	var head := skeleton.get_bone_global_pose(_head)
	var chest := skeleton.get_bone_global_pose(_chest).orthonormalized()
	var up := skeleton.get_bone_global_pose(_plumb).basis.y.normalized()
	if _behind:
		var back := _across(head.basis.z, up)
		var root := head * _offset
		var at := Transform3D(_swayed(skeleton, root, Basis(up.cross(back), up, back), delta), root)
		skeleton.set_bone_global_pose(_bone, _off_the_back(_off_the_head(at, head), chest))
		return
	var ahead := _across(chest.basis.z, up)
	var turned := ahead.signed_angle_to(_across(head.basis.z, up), up) * TURNED
	var tipped := asin(clampf(-head.basis.y.normalized().dot(_across(head.basis.z, up)), 0.0, 1.0)) * LIFTED
	var hanging := Basis(up, turned) * Basis(up.cross(ahead), up, ahead) * Basis(Vector3.RIGHT, -tipped)
	var chin := head * _offset
	hanging = _swayed(skeleton, chin, hanging, delta)
	skeleton.set_bone_global_pose(_bone, _behind_shield(skeleton, _clear(Transform3D(hanging, chin), chest), delta))


## [param way] with none of [param up] in it, and as long as 1.
static func _across(way: Vector3, up: Vector3) -> Vector3:
	var across := way - up * way.dot(up)
	return across.normalized() if across.length_squared() > 1e-6 else up.cross(Vector3.RIGHT).normalized()


## [param hanging], its turn as it would hang still from [param chin], swung to where its end has
## got to: drawn to where that would be, but late, so it swings on as the head stops.
func _swayed(skeleton: Skeleton3D, chin: Vector3, hanging: Basis, delta: float) -> Basis:
	var long := -box.position.y
	if long <= 0.0:
		return hanging
	var frame := skeleton.global_transform
	var still := frame * (chin - hanging.y * long)
	if not _swaying or still.distance_to(_end_was) > PUT_ELSEWHERE or delta > LONGEST:
		_swaying = true
		_end = still
		_end_was = still
		_speed = Vector3.ZERO
		return hanging
	if delta > 0.0:
		var going := (still - _end_was) / delta
		var steps := ceili(delta / STEP)
		var step := delta / steps
		for index in steps:
			var to := _end_was + going * step * (index + 1)
			_speed += ((to - _end) * DRAWN - (_speed - going) * 2.0 * SETTLES * sqrt(DRAWN)) * step
			_end += _speed * step
		_end_was = still
	var down := (frame.affine_inverse() * _end - chin).normalized()
	var swing := Quaternion(-hanging.y, down)
	var angle := swing.get_angle()
	# Its axis is worth nothing when it has all but none.
	if angle < 1e-3:
		return hanging
	return Basis(Quaternion(swing.get_axis().normalized(), minf(angle, deg_to_rad(MOST_SWAY)))) * hanging


## [param at] brought clear of the front of the body, [param chest] being the chest: out from
## the chin by as much as its top is in it, and swung forward off it by as much as its end still is.
func _clear(at: Transform3D, chest: Transform3D) -> Transform3D:
	var out := minf(_into(at, chest, box.end.y), MOST_OUT)
	if out > 0.0:
		at.origin += chest.basis.z * out
	var long := -box.position.y
	var into := _into(at, chest, box.position.y)
	if into > 0.0 and long > 0.0:
		var side := at.basis.y.cross(chest.basis.z)
		if side.length_squared() > 1e-6:
			at.basis = Basis(side.normalized(), -asin(minf(into / long, 0.9))) * at.basis
	return at


## [param at], what hangs behind [param head], laid along that where it would swing into it: as the
## head bows, or it sways forward.
static func _off_the_head(at: Transform3D, head: Transform3D) -> Transform3D:
	var frame := head.basis.orthonormalized()
	var up := frame.inverse() * at.basis.y
	if up.z < 0.0 and Vector2(up.x, up.y).length_squared() > 1e-6:
		at.basis = Basis(Quaternion(at.basis.y, frame * Vector3(up.x, up.y, 0.0).normalized())) * at.basis
	return at


## [param at], what hangs behind the head, swung back off the body by as much as its end is in it.
## Where that is barely below the shoulders it is swung by no more than it is below them, so it never
## jumps as it comes down past them.
func _off_the_back(at: Transform3D, chest: Transform3D) -> Transform3D:
	var into := 0.0
	for x: float in [box.position.x, 0.0, box.end.x]:
		var corner := chest.affine_inverse() * (at * Vector3(x, box.position.y, box.end.z))
		if corner.x > body_box.position.x and corner.x < body_box.end.x:
			into = maxf(into, minf(corner.z - body_box.position.z, body_box.end.y - corner.y))
	var side := at.basis.y.cross(-chest.basis.z)
	if into > 0.0 and side.length_squared() > 1e-6:
		at.basis = Basis(side.normalized(), -asin(minf(into / -box.position.y, 0.9))) * at.basis
	return at


## [param at] swung back from a shield on the left arm by as much as it would be in it or through
## it, though that takes it into the chest, where it is not seen.
func _behind_shield(skeleton: Skeleton3D, at: Transform3D, delta: float) -> Transform3D:
	var wanted := 0.0
	var grip := skeleton.get_node_or_null(SHIELD_GRIP) as Node3D
	if grip != null and grip.get_child_count() > 0:
		var shield := grip.get_child(0) as Node3D
		if shield != _shield:
			_shield = shield
			_shield_box = _box_of(shield)
		# The bone's own pose: what is attached to it follows only once every modifier is done.
		var held := skeleton.get_bone_global_pose((grip.get_parent() as BoneAttachment3D).bone_idx) * grip.transform
		wanted = _into_shield(held.affine_inverse() * at)
		var side := at.basis.y.cross(held.basis.z)
		if wanted > 0.0 and side.length_squared() > 1e-6:
			_back_about = side.normalized()
	_back = move_toward(_back, wanted, deg_to_rad(PUSHED if wanted > _back else LET_GO) * delta)
	if _back > 0.0:
		at.basis = Basis(_back_about, _back) * at.basis
	return at


## How far it has to swing, in radians, to be behind the shield, [param at] being where it hangs in
## the shield's grip; 0 clear of it or beside it.
func _into_shield(at: Transform3D) -> float:
	var angle := 0.0
	for down: float in [0.4, 0.6, 0.8, 1.0]:
		var y := box.position.y * down
		for x: float in [box.position.x, 0.0, box.end.x]:
			var corner := at * Vector3(x, y, box.end.z)
			if corner.x > _shield_box.position.x - EDGE and corner.x < _shield_box.end.x + EDGE \
					and corner.y > _shield_box.position.y - EDGE and corner.y < _shield_box.end.y + EDGE:
				angle = maxf(angle, asin(clampf((corner.z - _shield_box.position.z) / -y, 0.0, 0.9)))
	return angle


## The box [param prop]'s mesh fills, in the space of what it is put in.
static func _box_of(prop: Node3D) -> AABB:
	for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh != null:
			var frame := mesh.transform
			var on := mesh.get_parent() as Node3D
			while on != prop and on != null:
				frame = on.transform * frame
				on = on.get_parent() as Node3D
			return prop.transform * frame * mesh.mesh.get_aabb()
	return AABB()


## How far its back is behind the front of the body [param high] up it, in metres, wherever
## across it that is the most; 0 or less clear of it, or beside it.
func _into(at: Transform3D, chest: Transform3D, high: float) -> float:
	var most := 0.0
	for x: float in [box.position.x, 0.0, box.end.x]:
		var corner := chest.affine_inverse() * (at * Vector3(x, high, box.position.z))
		if corner.x > body_box.position.x and corner.x < body_box.end.x:
			most = maxf(most, body_box.end.z - corner.z)
	return most
