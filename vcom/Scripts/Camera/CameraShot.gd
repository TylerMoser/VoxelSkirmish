## One view a camera can take: where it is, the point it looks at, and its lens. What a
## [CameraScout] finds and a [CameraDirector] puts its camera to, and how the camera goes
## from one to the next ([method toward]).
class_name CameraShot
extends RefCounted

## How much higher than the straight way a camera going down from the tactical view, or
## back up to it, passes, as a share of how far it climbs: over the treetops and roofs
## between, not through them.
const ARC := 0.16

var at := Vector3.ZERO
var look := Vector3.FORWARD
## Its field of view up and down, in degrees.
var lens := 50.0
## How far off whoever it shows is, in metres, which the haze leaves clear
## ([constant CameraDirector.HAZE_REACH]): as far as the point it looks at, unless it is said.
var far := 0.0
## What it was found round, the shooter's feet for a view over their shoulder: from one
## view to another round the same feet the camera swings about them, where the straight
## way would take it through them. Infinite for none.
var about := Vector3.INF


func _init(from: Vector3, toward_point: Vector3, field_of_view: float, round_feet := Vector3.INF) -> void:
	at = from
	look = toward_point
	lens = field_of_view
	far = from.distance_to(toward_point)
	about = round_feet


## The view [param camera] has now, looking at the point [param depth] in front of it, and
## showing nobody.
static func of(camera: Camera3D, depth: float) -> CameraShot:
	var shot := CameraShot.new(
		camera.global_position, camera.global_position - camera.global_basis.z * depth, camera.fov)
	shot.far = 0.0
	return shot


## The view [param share] of the way from this one to [param other], 0 to 1.
func toward(other: CameraShot, share: float) -> CameraShot:
	var between := CameraShot.new(at, look, lerpf(lens, other.lens, share), other.about)
	between.far = lerpf(far, other.far, share)
	if about.is_finite() and other.about.is_finite() and about.distance_to(other.about) < 1.5:
		var middle := about.lerp(other.about, share)
		var turn := angle_difference(_heading(look - about), _heading(other.look - other.about))
		between.look = middle + _swung(look - about, other.look - other.about, turn, share)
		between.at = middle + _swung(at - about, other.at - other.about, turn, share)
		return between
	between.look = look.lerp(other.look, share)
	between.at = at.lerp(other.at, share)
	between.at.y += absf(other.at.y - at.y) * ARC * 4.0 * share * (1.0 - share)
	return between


## Puts [param camera] to this view.
func put(camera: Camera3D) -> void:
	camera.fov = lens
	if at.distance_squared_to(look) > 1e-6:
		camera.look_at_from_position(at, look, Vector3.UP)
	else:
		camera.global_position = at


## [param from] turned about the vertical to [param to], [param share] of the way, going
## round the way [param turn] goes, in radians.
static func _swung(from: Vector3, to: Vector3, turn: float, share: float) -> Vector3:
	var start := _heading(from)
	var whole := turn + angle_difference(start + turn, _heading(to))
	var heading := start + whole * share
	var reach := lerpf(Vector2(from.x, from.z).length(), Vector2(to.x, to.z).length(), share)
	return Vector3(sin(heading) * reach, lerpf(from.y, to.y, share), cos(heading) * reach)


static func _heading(way: Vector3) -> float:
	return atan2(way.x, way.z)
