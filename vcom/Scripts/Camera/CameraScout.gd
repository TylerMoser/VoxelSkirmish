## Finds a place for a camera down among the units, for a [CameraDirector]: over a
## shooter's shoulder, beside a blow, close on whoever is hit, over a blast. Only for
## show: it reads the battlefield as it is seen and changes nothing.
##
## As XCOM 2's does, it has several places to try for each kind of view, on either side,
## nearer and further, and gives each a cost: the one that costs least is the view. A
## place where what is to be shown is hidden, or where the camera would be in something or
## round a corner from it, is no place at all, and with none left there is no view
## ([code]null[/code]): the battle is seen from above, as ever.
##
## It looks voxel by voxel at everything standing on the level, posts and lamps with it,
## which the fight looks past, and through glass, if there is no way round it. Somebody is
## seen when most of their head is, wherever it is now: down behind low cover, a place
## higher up may see them where one at eye level does not. A unit in the way of any of
## them, or right in front of the camera, costs a place something, so another is taken if
## it is as good; if not, they are faded while the camera is there ([member Found.in_way]).
class_name CameraScout
extends RefCounted

## How much room the camera needs round it, in metres, and how near to a unit it may be.
const ROOM := 0.2
const ELBOW_ROOM := 0.75
## How far to either side of the middle of a unit's head the rest of it is looked for, how
## high its head and its chest are as it stands, how low its head can be, and how far under
## that its chest is at least.
const HEAD_HALF := 0.2
const HEAD := 1.45
const CHEST := 0.95
const LOWEST_HEAD := 0.6
const NECK := 0.35
## A unit whose middle is nearer the camera's line than this is in its way, and one nearer
## the camera on its way somewhere than this has it pass through them.
const IN_WAY := 0.5
const IN_BODY := 0.4
const TALL := 1.85
## How high up somebody they must not be in the way of: their head, their chest and their
## shins.
const PARTS: Array[float] = [1.45, 0.95, 0.25]
## A unit nearer the camera than this across the ground, and no further under it than that,
## fills much of the view if it is within so many degrees of the way the camera looks,
## whoever it hides.
const NEAR_BY := 1.7
const NEAR_UNDER := 2.9
const NEAR_ANGLE := 52.0
## How much of a view past somebody their own head and body take up, to either side of
## their middle.
const BODY_HALF := 0.27
## Someone nearer than this, in metres across the ground, is shot at from too close for a
## view over the shoulder: the one shooting would be in front of them.
const POINT_BLANK := 1.9
## Whoever is as near as this to where a grenade goes off is what is to be seen there, and
## never in the way of it.
const BLAST_REACH := 2.6
## The panes of glass seen through at most.
const PANES := 4
## What a voxel is across, in metres.
const VOXEL := 1.0 / 16.0
## Rays sent out into the view from the camera, across and up, as shares of the way to
## its edges, and how far: how many meet something is how much of the view is a wall.
const FEELERS: Array[Vector2] = [
	Vector2(-0.7, 0.0), Vector2(0.7, 0.0), Vector2(-0.45, 0.6), Vector2(0.45, 0.6), Vector2(0.0, -0.7),
]
const FEELER_REACH := 2.2
## What a place costs for each of those, for each unit in the way or only filling the view,
## for a head only partly seen or seen through glass, for being on the other side from the
## view before, and for looking somebody in the face: they have none.
const COST_CROWDED := 1.1
const COST_IN_WAY := 2.0
const COST_NEAR_BY := 1.0
const COST_PART_HIDDEN := 1.8
const COST_GLASS := 1.0
const COST_OTHER_SIDE := 1.5
const COST_FACE := 5.0
## How far round from straight in front of a unit a camera close to it has to be, in
## degrees, not to be looking it in the face.
const FACE_ANGLE := 52.0
## In how many steps the way from one view to another is looked along for something
## solid, and every how many of them for somebody.
const WAY_STEPS := 240
const WAY_STEPS_A_BODY := 6

## Over the shoulder, and from higher up and further back where that is blocked: how far
## behind the shooter, to the side and up, the lens (0 for one to suit the distance), and
## the cost. Each is tried at [constant ARMS] too, the camera drawn in toward the head.
const SHOULDERS := [
	[2.5, 1.05, 2.2, 0.0, 0.0],
	[2.3, 0.65, 2.15, 0.0, 1.0],
	[1.6, 1.6, 2.0, 0.0, 2.4],
	[1.4, 0.6, 3.4, 0.0, 5.0],
	[4.4, 1.2, 4.2, 50.0, 6.0],
	[4.4, 0.0, 4.6, 50.0, 7.0],
]
const ARMS := [[1.0, 0.0], [0.8, 0.8], [0.62, 1.8]]


## A view that will do, which side of the line it is on, 1 the right, and whoever is to
## be faded for it.
class Found:
	var shot: CameraShot
	var side := 1.0
	var cost := INF
	var in_way: Array[Unit] = []


var _board: Board
var _volume: VoxelVolume
## Every way out from a point, along the axes and between them, a metre long.
var _all_round: Array[Vector3] = []
## How wide the screen is for its height, for what a view takes in.
var _aspect := 16.0 / 9.0


func _init(board: Board) -> void:
	_board = board
	_volume = board.volume
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in range(-1, 2):
				if x != 0 or y != 0 or z != 0:
					_all_round.append(Vector3(x, y, z).normalized())


## Says the shape of the screen: how wide for its height.
func set_aspect(aspect: float) -> void:
	_aspect = aspect


## The view past the shoulder of whoever stands at [param stand] to someone at
## [param target], both their feet. [param party] are those two, who are never in the way.
## [param side], here and for every view that takes it, is the side the view before was on,
## kept if it can be, or 0 with nothing to keep to. Somebody right in front of them is seen
## as for a blow. Null if there is none.
func over_shoulder(stand: Vector3, target: Vector3, party: Array[Unit], side := 0.0) -> Found:
	if Vector2(target.x - stand.x, target.z - stand.z).length() < POINT_BLANK:
		var beside := over_blow(stand, target, party, side)
		if beside != null:
			return beside
	var way := flat(target - stand)
	var right := way.cross(Vector3.UP)
	var best: Found = null
	for place: Array in SHOULDERS:
		if best != null and best.cost <= place[4]:
			break
		for on: float in ([1.0, -1.0] if place[1] > 0.0 else [1.0]):
			for arm: Array in ARMS:
				var found := Found.new()
				found.side = on
				found.cost = place[4] + arm[1] + (COST_OTHER_SIDE if side != 0.0 and on != side else 0.0)
				if best != null and found.cost >= best.cost:
					continue
				var at: Vector3 = (
					stand - way * place[0] * arm[0] + right * on * place[1] * maxf(arm[0], 0.75)
					+ Vector3.UP * lerpf(1.7, place[2], arm[0])
				)
				var look := target + Vector3.UP * 0.35 + right * on * 0.5
				if place[3] > 0.0:
					look = stand.lerp(target, 0.62) + Vector3.UP * 0.5
				found.shot = CameraShot.new(at, look, place[3] if place[3] > 0.0 else _lens_for(stand, target), stand)
				found.shot.far = at.distance_to(target)
				best = _better(best, found, stand + Vector3.UP * HEAD, [target], party, false, stand)
	return best


## The view of a blow about to be struck by whoever stands at [param stand] at
## [param target] beside them: past the striker, far enough to one side that they do not
## hide the target as they lunge. Null if there is none.
func over_blow(stand: Vector3, target: Vector3, party: Array[Unit], side := 0.0) -> Found:
	return _beside(stand, target, party, side, 1.25, 2.45, 1.85, 0.7, 54.0)


## The view of the blow itself, from beside the two of them.
func on_blow(stand: Vector3, target: Vector3, party: Array[Unit], side := 0.0) -> Found:
	return _beside(stand, target, party, side, -0.15, 2.35, 1.2, 0.55, 58.0)


func _beside(
	stand: Vector3, target: Vector3, party: Array[Unit], side: float, back: float, out: float, up: float,
	along: float, lens: float
) -> Found:
	var way := flat(target - stand)
	var right := way.cross(Vector3.UP)
	var best: Found = null
	for on: float in [1.0, -1.0]:
		for arm: Array in [[1.0, 0.0], [0.82, 0.8], [1.25, 1.2]]:
			for lift: Array in [[0.0, 0.0], [0.8, 0.7]]:
				var found := Found.new()
				found.side = on
				found.cost = arm[1] + lift[1] + (COST_OTHER_SIDE if side != 0.0 and on != side else 0.0)
				var at: Vector3 = (
					stand - way * back * arm[0] + right * on * out * arm[0] + Vector3.UP * (up + lift[0])
				)
				found.shot = CameraShot.new(at, stand.lerp(target, along) + Vector3.UP * 0.92, lens, stand)
				best = _better(best, found, stand.lerp(target, 0.5) + Vector3.UP * HEAD, [stand, target], party)
	return best


## The view of whoever stands at [param stand] as they are about to fire at
## [param target], for a moment, from close behind their other shoulder or from beside
## them: never their face. [param pick], from 0 to 1, chooses between the two where both
## will do.
func on_shooter(stand: Vector3, target: Vector3, party: Array[Unit], side := 0.0, pick := 0.0) -> Found:
	if side == 0.0:
		side = 1.0
	var way := flat(target - stand)
	var right := way.cross(Vector3.UP)
	var head := stand + Vector3.UP * HEAD
	var behind: Found = null
	var beside: Found = null
	for on: float in [-side, side]:
		var past := Found.new()
		past.side = on
		past.cost = 0.0 if on == -side else 0.5
		past.shot = CameraShot.new(
			stand - way * 1.5 + right * on * 0.95 + Vector3.UP * 1.75, target + Vector3.UP * 0.9, 40.0, stand)
		behind = _better(behind, past, head, [target], party, false, stand)
		var across := Found.new()
		across.side = on
		across.cost = 0.0 if on == side else 0.5
		across.shot = CameraShot.new(
			stand + right * on * 2.5 + way * 0.35 + Vector3.UP * 1.45, stand + way * 0.55 + Vector3.UP * 1.25, 46.0)
		beside = _better(beside, across, head, [stand], party)
	if behind == null or beside == null:
		return behind if behind != null else beside
	return behind if pick < 0.5 else beside


## The view of whoever stands at [param at], hit from [param from] and facing
## [param facing]: close, from one side of the line of fire, never full in the face. Null
## if there is none.
func on_victim(from: Vector3, at: Vector3, facing: Vector3, party: Array[Unit], side := 0.0) -> Found:
	var way := flat(at - from)
	var right := way.cross(Vector3.UP)
	var best: Found = null
	for on: float in _sides(side):
		for round: Array in [[64.0, 0.0], [82.0, 0.3], [50.0, 0.6], [104.0, 1.0], [130.0, 1.6]]:
			for reach: Array in [[3.6, 0.0], [2.9, 0.4], [4.6, 0.8]]:
				for up: Array in [[1.05, 0.0], [1.9, 0.3], [2.8, 0.9]]:
					var found := Found.new()
					found.side = on
					found.cost = (
						round[1] + reach[1] + up[1] + (COST_OTHER_SIDE if side != 0.0 and on != side else 0.0))
					if best != null and found.cost >= best.cost:
						continue
					var angle := deg_to_rad(round[0])
					var out: Vector3 = -way * cos(angle) + right * on * sin(angle)
					if facing != Vector3.ZERO and rad_to_deg(out.angle_to(flat(facing))) < FACE_ANGLE:
						found.cost += COST_FACE
					found.shot = CameraShot.new(
						at + out * reach[0] + Vector3.UP * up[0], at + Vector3.UP * 0.82 + way * 0.3, 46.0)
					best = _better(best, found, at + Vector3.UP * CHEST, [at], party, true)
	return best


## The view from behind whoever stands at [param stand] as they throw at [param target].
func on_throw(stand: Vector3, target: Vector3, party: Array[Unit]) -> Found:
	var way := flat(target - stand)
	var right := way.cross(Vector3.UP)
	var best: Found = null
	for on: float in [-1.0, 1.0]:
		for arm: Array in ARMS:
			var found := Found.new()
			found.side = -on
			found.cost = arm[1] + (0.0 if on < 0.0 else 0.6)
			var at: Vector3 = (
				stand - way * 2.3 * arm[0] + right * on * 1.35 * arm[0] + Vector3.UP * lerpf(1.6, 1.35, arm[0])
			)
			found.shot = CameraShot.new(at, stand.lerp(target, 0.35) + Vector3.UP * 1.9, 58.0, stand)
			best = _better(best, found, stand + Vector3.UP * HEAD, [stand], party)
	return best


## The view of a blast about to go off at [param at], thrown from [param from].
func on_blast(from: Vector3, at: Vector3, side := 0.0) -> Found:
	var way := flat(at - from)
	var right := way.cross(Vector3.UP)
	var near: Array[Unit] = []
	for each in _board.combatants:
		var unit := Unit.of(each)
		if unit != null and unit.is_up() and unit.global_position.distance_to(at) < BLAST_REACH:
			near.append(unit)
	var best: Found = null
	for on: float in _sides(side):
		for round: Array in [[48.0, 0.0], [24.0, 0.5], [80.0, 0.6], [115.0, 1.4]]:
			for reach: Array in [[6.9, 0.0], [5.6, 0.6]]:
				for up: Array in [[3.3, 0.0], [5.2, 0.5]]:
					var found := Found.new()
					found.side = on
					found.cost = (
						round[1] + reach[1] + up[1] + (COST_OTHER_SIDE if side != 0.0 and on != side else 0.0))
					if best != null and found.cost >= best.cost:
						continue
					var angle := deg_to_rad(round[0])
					var out: Vector3 = -way * cos(angle) + right * on * sin(angle)
					found.shot = CameraShot.new(
						at + out * reach[0] + Vector3.UP * up[0], at + Vector3.UP * 0.7, 50.0)
					# Not from behind the brow of a hill, if it can be helped.
					if not is_clear(found.shot.at, at + Vector3.UP * 0.3):
						found.cost += COST_PART_HIDDEN
					best = _better(best, found, at + Vector3.UP * CHEST, [at], near, true)
	return best


## Which side a camera could go after a grenade on, all along [param throw]'s arc, with
## nothing in its way: 1 its right, -1 its left, 0 for neither.
func can_chase(throw: Throwing.Throw) -> float:
	for on: float in [1.0, -1.0]:
		var open := true
		for step in range(1, 11):
			var spot := throw.point_at(step / 11.0)
			var from := behind(throw, spot, on).at
			if not has_room(from) or not is_clear(from, spot) or _is_in_somebody(from, ELBOW_ROOM):
				open = false
				break
		if open:
			return on
	return 0.0


## The view of a grenade at [param spot] on its way along [param throw], from behind it and
## to one [param side].
static func behind(throw: Throwing.Throw, spot: Vector3, side: float) -> CameraShot:
	var way := flat(throw.end - throw.start)
	var right := way.cross(Vector3.UP)
	return CameraShot.new(
		spot - way * 3.0 + right * side * 0.9 + Vector3.UP, spot + way * 1.4 + Vector3.DOWN * 0.4, 56.0)


## Whether a camera could be at [param at]: with nothing solid within [constant ROOM],
## looked for all round, that far away and half as far.
func has_room(at: Vector3) -> bool:
	var local := _board.inverse * at
	if _volume.is_solid(VoxelVolume.voxel_under(local)):
		return false
	for way in _all_round:
		if (
			_volume.is_solid(VoxelVolume.voxel_under(local + way * ROOM))
			or _volume.is_solid(VoxelVolume.voxel_under(local + way * ROOM * 0.5))
		):
			return false
	return true


## Whether a camera going from [param from] to [param to] passes through nothing solid on
## its way, but for the pieces in [param unseen], which are cut away from the view, and
## through nobody.
func is_way_open(from: CameraShot, to: CameraShot, unseen: Dictionary) -> bool:
	for step in range(1, WAY_STEPS):
		var at := from.toward(to, float(step) / WAY_STEPS).at
		var voxel := VoxelVolume.voxel_under(_board.inverse * at)
		if _volume.is_solid(voxel) and not unseen.has(_volume.owner_at(voxel)):
			return false
		if step % WAY_STEPS_A_BODY == 0 and _is_in_somebody(at, IN_BODY):
			return false
	return true


## Whether nothing on the level is seen between two points, glass aside.
func is_clear(from: Vector3, to: Vector3) -> bool:
	return _panes_between(from, to) >= 0


## How many panes of glass are between two points; -1 with anything else there.
func _panes_between(from: Vector3, to: Vector3) -> int:
	var way := to - from
	var left := way.length()
	if left < 0.01:
		return 0
	way /= left
	var at := from
	for pane in PANES:
		var met: Variant = _board.cast(at, way, left, true, true)
		if met == null:
			return pane
		var hit := met as Board.RayHit
		if not hit.has_voxel() or not _volume.is_glass(hit.voxel):
			return -1
		var passed := hit.distance + VOXEL * 1.5
		if passed >= left:
			return pane + 1
		at += way * passed
		left -= passed
	return -1


## The two sides to try, the one to be kept to first.
static func _sides(side: float) -> Array[float]:
	return [side, -side] if side != 0.0 else [1.0, -1.0]


## [param way] across the ground, a metre long.
static func flat(way: Vector3) -> Vector3:
	var across := Vector3(way.x, 0.0, way.z)
	return across.normalized() if across.length_squared() > 1e-6 else Vector3.FORWARD


## [param found], if it will do and costs less than [param best]; else [param best]. The
## camera has to have room, where it is and as far as it closes in on what it is held on, a
## clear line to [param anchor], whatever it is hung round, and to show everyone standing at
## [param shown], down to the chest if [param whole], past whoever it is behind, at
## [param before].
func _better(
	best: Found, found: Found, anchor: Vector3, shown: Array[Vector3], party: Array[Unit], whole := false,
	before := Vector3.INF
) -> Found:
	var most := best.cost if best != null else INF
	if found.cost >= most:
		return best
	var at := found.shot.at
	var closest := at + at.direction_to(found.shot.look) * CameraDirector.PUSH_MOST
	if not has_room(at) or not has_room(closest) or not is_clear(anchor, at):
		return best
	for feet in shown:
		found.cost += _cost_of_sight(found.shot, feet, _head_over(feet, party), whole, before)
	if found.cost >= most:
		return best
	for each in _board.combatants:
		var unit := Unit.of(each)
		if unit == null or unit in party or not unit.visible or unit.health <= 0:
			continue
		if minf(_off_line(at, at, unit.global_position), _off_line(closest, closest, unit.global_position)) < ELBOW_ROOM:
			return best
		if _is_in_way(at, unit.global_position, shown, before):
			found.cost += COST_IN_WAY
		elif _fills_view(found.shot, unit.global_position):
			found.cost += COST_NEAR_BY
		else:
			continue
		found.in_way.append(unit)
		if found.cost >= most:
			return best
	found.cost += _crowding(found.shot) * COST_CROWDED
	return found if found.cost < most else best


## What it costs [param shot] to show someone standing at [param feet], their head
## [param high] over them: nothing for all of their head on the screen with nothing on the
## level in front of it, more for most of it or for glass, and [constant INF] for less, or,
## with [param whole], for their chest hidden. Whoever stands at [param before] hides them
## as the level does.
func _cost_of_sight(shot: CameraShot, feet: Vector3, high: float, whole: bool, before: Vector3) -> float:
	var head := feet + Vector3.UP * high
	if not _is_in_frame(shot, head):
		return INF
	if whole and not is_clear(shot.at, feet + Vector3.UP * minf(CHEST, high - NECK)):
		return INF
	var across := flat(feet - shot.at).cross(Vector3.UP) * HEAD_HALF
	var hidden := 0
	var glass := false
	for off: Vector3 in [Vector3.ZERO, across, -across]:
		var panes := _panes_between(shot.at, head + off)
		if panes < 0 or (before.is_finite() and _off_line(shot.at, head + off, before) < BODY_HALF):
			hidden += 1
			if hidden == 2:
				return INF
		glass = glass or panes > 0
	return hidden * COST_PART_HIDDEN + (COST_GLASS if glass else 0.0)


## Whether somebody standing at [param feet] hides any of those standing at [param shown],
## or of whoever the view is past, at [param before], from a camera at [param at].
static func _is_in_way(at: Vector3, feet: Vector3, shown: Array[Vector3], before: Vector3) -> bool:
	for high in PARTS:
		for whom in shown:
			if _off_line(at, whom + Vector3.UP * high, feet) < IN_WAY:
				return true
		if before.is_finite() and _off_line(at, before + Vector3.UP * high, feet) < IN_WAY:
			return true
	return false


## Whether somebody standing at [param feet] is so close in front of the camera of
## [param shot] that they take up much of the view, whether they hide anybody or not.
static func _fills_view(shot: CameraShot, feet: Vector3) -> bool:
	var under := shot.at.y - feet.y
	var toward := Vector2(feet.x - shot.at.x, feet.z - shot.at.z)
	if under < 0.0 or under > NEAR_UNDER or toward.length() > NEAR_BY:
		return false
	var ahead := Vector2(shot.look.x - shot.at.x, shot.look.z - shot.at.z)
	return absf(rad_to_deg(ahead.angle_to(toward))) < NEAR_ANGLE


## How high the head of whoever of [param party] is at [param feet] is over them: where
## their figure has it, if it is standing about or down behind its cover, or as if they
## stood, about to act or acting as they are.
static func _head_over(feet: Vector3, party: Array[Unit]) -> float:
	for unit in party:
		if unit.model != null and unit.model.is_idle() and unit.global_position.distance_to(feet) < 0.4:
			return clampf(unit.head().y - feet.y, LOWEST_HEAD, HEAD)
	return HEAD


## Whether a camera at [param at] would be within [param reach] of the middle of anybody.
func _is_in_somebody(at: Vector3, reach: float) -> bool:
	for each in _board.combatants:
		var unit := Unit.of(each)
		if (
			unit != null and unit.visible and unit.health > 0
			and _off_line(at, at, unit.global_position) < reach
		):
			return true
	return false


## Whether [param point] is well within what [param shot] takes in.
func _is_in_frame(shot: CameraShot, point: Vector3) -> bool:
	var view := Transform3D(Basis.looking_at(shot.look - shot.at, Vector3.UP), shot.at).affine_inverse()
	var seen := view * point
	if seen.z >= -0.1:
		return false
	var half := tan(deg_to_rad(shot.lens * 0.5))
	var up := seen.y / -seen.z / half
	return absf(seen.x) / -seen.z / (half * _aspect) < 0.86 and up < 0.86 and up > -0.55


## How much of the view from [param shot] is taken up by something right in front of it, as
## how many of [constant FEELERS] meet anything.
func _crowding(shot: CameraShot) -> int:
	var view := Basis.looking_at(shot.look - shot.at, Vector3.UP)
	var half := tan(deg_to_rad(shot.lens * 0.5))
	var met := 0
	for feeler in FEELERS:
		var way := (view * Vector3(feeler.x * half * _aspect, feeler.y * half, -1.0)).normalized()
		if not is_clear(shot.at, shot.at + way * FEELER_REACH):
			met += 1
	return met


## How far the middle of a unit standing at [param feet] is from the line from
## [param from] to [param to], across the ground, where that passes it no higher than its
## head and no lower than its feet; infinite where it does not.
static func _off_line(from: Vector3, to: Vector3, feet: Vector3) -> float:
	var line := Vector2(to.x - from.x, to.z - from.z)
	var toward := Vector2(feet.x - from.x, feet.z - from.z)
	var along := clampf(toward.dot(line) / line.length_squared(), 0.0, 1.0) if line.length_squared() > 1e-6 else 0.0
	var high := lerpf(from.y, to.y, along)
	if high > feet.y + TALL or high < feet.y:
		return INF
	return (toward - line * along).length()


## The lens for a shot from one to the other: longer the further it is, so whoever is
## aimed at is never lost in the distance.
static func _lens_for(stand: Vector3, target: Vector3) -> float:
	var far := Vector2(target.x - stand.x, target.z - stand.z).length()
	return clampf(remap(far, 4.0, 24.0, 52.0, 28.0), 28.0, 52.0)
