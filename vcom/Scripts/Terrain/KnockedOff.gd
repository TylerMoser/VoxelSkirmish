## The chunks knocked off one figure as it went down ([method TerrainDestruction.knock_off]). While it lies there they are lumps
## of [VoxelDebris] like any others. As it is brought up again they are called back ([method call_back]): each lifts off the
## ground, turning, and flies to where it came from, and once the last is in place the figure is whole again
## ([method FigureVoxels.mend]), and this goes. One that has gone meanwhile, worn away or fallen off the map, comes from where it
## was knocked off. Drawn while they fly as the debris is, a MultiMesh of voxels.
##
## Only for show, like the holes: nothing in the rules reads either.
class_name KnockedOff
extends MultiMeshInstance3D

## How long a chunk is on its way back, and how much later than the first the last sets off, in seconds.
const FLIES_FOR := 0.5
const SETS_OFF_WITHIN := 0.28
## How high over a straight line it goes at the middle, in cells, and how far it turns over on the way, in radians.
const ARC := Vector2(0.35, 0.9)
const TURNS := 2.5


## One of them: its lump, by number; what it is of the figure; and, once it is called back, how it lay and how it goes.
class Flight:
	var lump := -1
	var chunk: FigureVoxels.Chunk
	var lay := Transform3D.IDENTITY
	var after := 0.0
	var arc := 0.0
	var about := Vector3.UP


var _figure: FigureVoxels
var _debris: VoxelDebris
var _flights: Array[Flight] = []
var _flown := -1.0


## Of [param chunks], knocked off [param figure], which are now the lumps of [param debris] with [param bodies], in the same order: any the
## debris had no room for have none.
func _init(
	figure: FigureVoxels, chunks: Array[FigureVoxels.Chunk], debris: VoxelDebris, bodies: Array[RID],
	rng: RandomNumberGenerator
) -> void:
	name = &"KnockedOff"
	_figure = figure
	_debris = debris
	for index in chunks.size():
		var flight := Flight.new()
		flight.chunk = chunks[index]
		if index < bodies.size():
			flight.lump = debris.lump_of(bodies[index])
		flight.lay = chunks[index].piece.transform
		flight.after = rng.randf_range(0.0, SETS_OFF_WITHIN)
		flight.arc = rng.randf_range(ARC.x, ARC.y)
		flight.about = Vector3(rng.randfn(), rng.randfn(), rng.randfn() + 0.001).normalized()
		_flights.append(flight)


func _ready() -> void:
	set_process(false)


## Has them all fly back to the figure, from wherever they lie.
func call_back() -> void:
	if _flown >= 0.0:
		return
	_flown = 0.0
	var voxels := 0
	for flight in _flights:
		var lay: Variant = _debris.take_back(flight.lump)
		if lay != null:
			flight.lay = lay
		voxels += flight.chunk.piece.voxels.size()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _debris.voxel_mesh()
	multimesh.instance_count = voxels
	custom_aabb = AABB(-Vector3.ONE * VoxelDebris.REACH, Vector3.ONE * VoxelDebris.REACH * 2.0)
	var at := 0
	for flight in _flights:
		for color in flight.chunk.piece.colors:
			multimesh.set_instance_color(at, color)
			at += 1
	set_process(true)
	_process(0.0)


func _process(delta: float) -> void:
	_flown += delta
	# Struck down again, or killed, before they were all back.
	if not _figure.is_valid():
		queue_free()
		return
	var at := 0
	var done := true
	for flight in _flights:
		var along := clampf((_flown - flight.after) / FLIES_FOR, 0.0, 1.0)
		done = done and along >= 1.0
		# Slow off the ground, and fast as it goes home.
		var share := lerpf(smoothstep(0.0, 1.0, along), along * along * along, 0.4)
		var frame := _figure.frame_of(flight.chunk.bone)
		var home := frame * flight.chunk.middle
		var origin := flight.lay.origin.lerp(home, share) + Vector3.UP * flight.arc * 4.0 * along * (1.0 - along)
		var turn := flight.lay.basis.get_rotation_quaternion().slerp(
			frame.basis.orthonormalized().get_rotation_quaternion(), share)
		var basis := Basis(Quaternion(flight.about, sin(PI * along) * TURNS) * turn)
		for voxel in flight.chunk.piece.voxels:
			multimesh.set_instance_transform(at, Transform3D(basis, origin + basis * voxel))
			at += 1
	if done:
		_figure.mend()
		queue_free()
