## A character's body on the combat map: the rigged voxel figure a [Unit]
## wears, the gear it is seen carrying, and what it is seen doing.
## [code]BakeCharacter.gd[/code] builds it from the model's voxels as
## [code]Scenes/Character_Bigger.tscn[/code].
##
## It is only for show, like debris: the rules read the unit, never its body.
## Most of what it does follows from watching its unit move. It runs while the
## unit walks, as fast as the unit goes, so its feet keep up with a reaction's
## slow motion and stop dead while a walk is held. It faces the way it goes, or
## keeps facing its target while it steps out to shoot. It hops on to and off
## ledges, and flails while the floor drops away under it. The rest the unit
## asks for: aiming while a shot is lined up, the kick of a shot, a sword
## drawn and swung, a grenade wound back and thrown, a flinch, a duck, a
## cheer. Between actions [Postures] says which way it faces and whether it
## kneels behind low cover or braces against high; hunkered down, it ducks
## low behind either ([member hunkered]). While someone has a shot lined up
## that sees it only where it leans out round that cover, it leans out there,
## hunkered or not, and draws back once the shot is over ([method lean_out]).
##
## Its gear is its unit's, each item shown as its [member Item.model]: a gun
## in its hands, a sword or a second gun it carries as well slung across its back until it
## is drawn or changed to ([method hold]), and its grenades and medkits on its belt, three at most. A
## shield is on its left arm, but on its back while that hand is on a gun or busy with
## something else: it brings it round in front to raise it ([method raise_shield]) or to
## hunker down behind it. It takes a
## medkit in its left hand to use it on an ally or itself ([method use_medkit]).
##
## When the unit dies the figure breaks apart, as a block crumbles: its voxels
## become lumps of debris in its colour, knocked the way the killing blow went,
## and its gear falls as loose props ([method TerrainDestruction.break_figure],
## [member crumbles_as]). Then it hides, and goes with its unit
## ([method break_apart]).
##
## Its body and every prop it carries are voxel models ([VoxelModel]), drawn
## by the voxel shader from their voxels' colours, as the level is: the body
## painted its unit's colour ([member tint]), each prop in its own. It bleeds:
## [Blood] reads its voxels as they are posed ([method voxels]), asks it where
## a blow lands ([method pick_wound]) and which way its own blade sweeps
## ([method swing]), and recolours the voxels of its body and its gear, which
## stay red in the lumps it breaks into. None of that changes what the figure
## does.
class_name CharacterModel
extends Node3D

## As it sets about one of the things it is asked to do, having turned to it: a
## [code]strike[/code], [code]throw[/code], [code]reload[/code] or [code]medkit[/code],
## the clip on its first frame; works the [code]pump[/code] of the gun it has fired; or
## goes to [code]change[/code] weapons, or for its [code]shield[/code]. For what is heard of
## it.
signal began(what: StringName)

## What the figure has made ready, which decides the pose it holds.
enum Readiness { NONE, AIM, MELEE, THROW, CHEER }

## How fast it turns on the spot, in degrees a second, and while it walks, in
## degrees a tile walked, so a slowed walk turns slowly too.
const TURN_SPEED := 600.0
const TURN_PER_TILE := 600.0
## Within this many degrees of facing what it turns to, it counts as facing it.
const FACING_TOLERANCE := 12.0
## Seconds the base pose takes to cross-fade, which is how long raising a gun
## to aim takes. Matches the tree's [code]stance[/code] transition.
const RAISE_SECONDS := 0.22
## Seconds a call that turns the body first waits at most for it to come round.
const TURN_TIMEOUT := 0.5
## How high a hop up on to a ledge rises above the straight climb at its
## middle, and a hop down off one above the drop, in cells. Up has to clear the
## edge of the block it climbs.
const HOP_UP := 0.35
const HOP_DOWN := 0.15
## Faster than this across the ground, in cells a second, counts as running.
const MOVING_SPEED := 0.05
## How fast the blends between standing, running and falling follow, a second; and how fast a run
## gives way to standing, a little slower for it to be seen to stop.
const BLEND_RATE := 12.0
const STOP_RATE := 8.0
## Going at least this fast across the ground, in cells a second, it pulls up as it stops ([method _pull_up]).
const PULLS_UP_FROM := 2.5
## The seconds over which the figures of a side that has won start cheering, each when it likes.
const CHEERS_WITHIN := 0.5
## What [member crumbles_as] and [member gear_wears_as] are unless set: loaded
## as it readies, not preloaded, as what breaks it apart
## ([TerrainDestruction]) reads them, and a preload here would compile that
## first.
const FIGURE_DESTRUCTION := "res://Resources/Destruction/Figure.tres"
const GEAR_DESTRUCTION := "res://Resources/Destruction/Gear.tres"
## Grenades and medkits shown on the belt at most: one to each of its slots.
const BELT := 3
## The clip it changes weapons with ([method hold]).
const CHANGE := &"change_weapon"
## How far out of the middle of its tile a lean out of cover takes its head,
## in cells, unless the lean's clip says ([code]reach[/code] in its metadata,
## which the bake measures off the pose).
const LEAN_REACH := 0.7
## How far over the head's joint its middle is, and over its feet for a figure with no
## such bone ([method head]).
const HEAD_MIDDLE := 0.25
const HEAD_HEIGHT := 1.5
## Seconds it takes to step a tile out of its cover to aim, and back ([method step_out]).
const STEP_OUT_SECONDS := 0.25
## Going down ([method go_down]). How fast it comes back on to its tile, in cells a second, for one struck down while stepped
## out of it or in the middle of a hop; and how it finds which way to lie: how many ways it looks round it, how far, in
## cells, and how high off the ground, and how far down there has to be ground to lie on.
const COLLAPSE_SLIDE := 3.0
const WAYS_ROUND := 24
const LOOKS_ROUND := 1.4
const LOOKS_AT: Array[float] = [0.2, 0.5]
const EDGE_OF_TILE := 0.55
const LEDGE := 0.4
## The physics layer the level is on, as [constant TerrainDestruction.TERRAIN_LAYER] has it.
const TERRAIN := 1 << 0
## Seconds from being brought up ([method get_up]) to starting to rise, the chunks knocked off it already on their way
## back; and from the start of the rise to anything that hangs from it hanging by itself again.
const CHUNKS_FIRST := 0.3
const HANGS_AFTER := 0.35
## A medkit in the left hand, turned in the grenade's grip so it is held up
## with its cross to the front, toward whoever it is held out to.
const MEDKIT_IN_HAND := Basis(Vector3.UP, -PI / 2.0)
## Where it looks attending to itself ([method attend]): how far ahead of its
## feet (x) and how high (y), in metres, about where a medkit pressed to its
## middle is held.
const SELF_LOOK := Vector2(0.6, 0.7)
## Where it looks with its hand held up to the sky ([method devote]), likewise.
const SKY_LOOK := Vector2(1.6, 4.0)
## How high over the ground they stand on whoever it has its melee weapon up at is looked in the
## face, in Godot units: at their feet, it would fight with its head hung.
const FACE_HEIGHT := 1.3
## How long its weapon stays where it met something, in real seconds, and how fast it goes
## meanwhile, as a share of its speed ([method bite]).
const BITE_SECONDS := 0.06
const BITE_SHARE := 0.05

## The .vox the figure was baked from, which its voxels are read from while
## the game runs, for blood to land on them and for it to break apart
## ([method voxels]).
@export var voxel_model := "res://Characters/Character_Bigger.vox"
## How it breaks apart as its unit dies: how big its lumps are
## ([member VoxelDestruction.crumble_size]), and how heavy, rough and bouncy.
## [constant FIGURE_DESTRUCTION] unless set.
@export var crumbles_as: VoxelDestruction
## How the gear it drops then wears away, once a round or a blast reaches it,
## as a crate's boards do: how heavy and rough it is, how much a point of
## damage breaks off, and how small what is left gets before it crumbles.
## [constant GEAR_DESTRUCTION] unless set.
@export var gear_wears_as: VoxelDestruction

## Whether its body is drawn in the colours it was made in, whoever wears it, and not painted
## its unit's: what a model of its own unit type is. The bake sets it, from the model's layout.
@export var own_colors := false
## Its unit's colour (see [member Unit.color]), the one its body is painted unless it has
## [member own_colors]; left clear, the default, the body is drawn in its model's own
## colours all the same ([method paint]).
@export var tint := Color.TRANSPARENT:
	set(value):
		tint = value
		_paint_body()
## The colours its player has given its model in place of its own, by their places in its
## palette ([Livery]). Only a figure in its [member own_colors] wears them.
var livery: Dictionary[int, Color] = {}:
	set(value):
		livery = value
		_paint_body()

## What it has ready. Set through [method aim_at], [method ready_strike],
## [method ready_throw], [method celebrate] and [method stand_easy].
var readiness := Readiness.NONE
## The cover it holds between actions, from [Postures]: crouched behind low
## cover, braced against high.
var cover := LineOfSight.Cover.NONE
## Whether its unit is on overwatch, which raises its gun.
var overwatching := false
## Whether its unit has hunkered down, which has it duck low behind its cover,
## whichever height it is, its weapon hugged close: but for a lean out of it
## ([member leaning]), which shows where a shot sees it.
var hunkered := false
## Whether it stands where it is though its unit is on its way somewhere, stopped for a blow of its own or at
## it: set by [method Unit.halt].
var halted := false
## Whether its unit has its shield raised, which it holds in front of it ([method raise_shield]).
var shield_raised := false
## Which way it is leaning out of its cover: 1 to its left, -1 to its right,
## 0 while it is behind it. Set through [method lean_out] and
## [method lean_back].
var leaning := 0
## Whether its unit has died, and it has broken apart ([method break_apart]).
var dead := false
## Whether it is down ([method go_down]): fallen, and lying where it fell until it is brought up or breaks apart.
var down := false

var _skeleton: Skeleton3D
var _body: MeshInstance3D
var _tree: AnimationTree
var _aim: Node

## The stance its hands are in: with a gun, how that is held ([member Weapon.hold]), else
## that of its melee weapon ([method _blade_stance]), else [code]unarmed[/code].
var _stance := &"unarmed"
## Whether it carries a gun, which is what its stance is of then.
var _armed := false
## Whether a gun carrier has drawn its melee weapon, its gun slung on its back.
var _drawn := false
## Its guns and its melee weapons as it carries them, null for one with nothing to show,
## and which of each is the one it uses: in hand, if any is, the rest on its back.
var _guns: Array[Node3D] = []
var _swords: Array[Node3D] = []
var _held := 0
var _held_sword := 0
## What it is to change to, and whether it is on its way there ([method hold]).
var _to_hold := 0
var _to_hold_sword := 0
var _changing := false
## How each of its guns, and of its melee weapons, is held ([member Weapon.hold]).
var _holds: Array[StringName] = []
var _blade_holds: Array[StringName] = []
## The gun, and the melee weapon, it uses; null without one to show.
var _gun: Node3D:
	get:
		return _guns[_held] if _held < _guns.size() else null
var _sword: Node3D:
	get:
		return _swords[_held_sword] if _held_sword < _swords.size() else null
## Grenade props, one for each grenade the unit carries (the first
## [constant BELT] shown), and whether the first is in the left hand.
var _grenades: Array[Node3D] = []
var _holding_grenade := false
## Medkit props, one for each medkit the unit carries, on the belt after the
## grenades, and whether the first is in the left hand.
var _medkits: Array[Node3D] = []
var _holding_medkit := false
## Its shields, the one it raises first, and that one's [member Weapon.hold]; whether it is
## on its arm, off its back; whether it is on its way from one to the other; and how it was
## last asked to be held, a clip of the tree's [code]shield_pick[/code].
var _shields: Array[Node3D] = []
var _shield_hold := &""
var _plants := false
var _shield_out := false
var _shifting := false
var _shield_pose := &""
## A medkit borrowed from a squad member beside it, in its hand while it uses
## it, one of [member _medkits] until then ([method use_medkit]).
var _borrowed: Node3D

## The way it is turning to face, as a yaw about the vertical (0 faces +z).
var _yaw_target := 0.0
## What it aims or looks at, in the world, while it has something ready; and
## what [Postures] says it should keep an eye on otherwise.
var _aim_point: Variant = null
var _watch_point: Variant = null
## The seconds since its readiness last changed.
var _readied_for := 0.0
## Set while putting its things away waits for the end of the frame: an
## action that ends and begins again at once, as a shot does between shots,
## readies them again before then and calls it off, so the gun never drops.
var _easing := false
## The cover it is leaning out from, which says whether it leans out standing
## or on one knee; the seconds since it began to; and whether it has been told
## to draw back, which it does once it is done flinching ([method lean_back]).
var _lean_cover := LineOfSight.Cover.HIGH
var _leaned_for := 0.0
var _drawing_back := false
## Seconds left of the reaction (a flinch, a duck) playing on top of its pose, and which it is.
var _reacting := 0.0
var _reaction := &""

## Whether it goes down on one knee to whoever it attends to ([method attend]), and whether its left hand is on them.
var _kneeling := false
var _tending := false
## Down: what it has hold of still, a clip's ending; the seconds since it was struck; the way it faced then, and how far
## round from there it lies, clear of what is next to it.
var _down_with := &"unarmed"
var _down_for := INF
var _faced := 0.0
var _lies_round := 0.0
## The seconds since it was brought up, until it is on its feet again; less than none otherwise.
var _rising := -1.0
## Whatever hangs from it (a beard), kept hanging by a modifier of its own, and whatever stirs by itself, by another: each
## leaves it be while it lies there.
var _hangs: Array[SkeletonModifier3D] = []

## Watching the unit move: where it was last frame, and how fast and which
## way it went across the ground since, in cells a second.
var _last_position := Vector3.ZERO
var _speed := 0.0
var _velocity := Vector3.ZERO
## How fast it was running until now, which it has yet to pull up from ([method _pull_up]); none once it has.
var _running := 0.0
## The walk it is on: the points, and how far along it is, and whether it
## keeps its facing as it goes (stepping out to shoot); and how high it steps
## over a piece standing across the edge on the way to each point, in levels,
## none if it steps over nothing.
var _walk: Array[Vector3] = []
## How far from where its unit stands it has stepped to aim, across the ground in the
## world, and how far it is to step ([method step_out]).
var _stepped := Vector3.ZERO
var _step_to := Vector3.ZERO
var _walk_from := Vector3.ZERO
var _walk_index := 0
var _strafe := false
var _vaults := PackedFloat32Array()
var _falling := false
## Whether it is being knocked off its tile ([method shove]): carried along as it stands,
## not running, for as long as its unit is on the move.
var _shoved := false
var _blends := {&"move": 0.0, &"air": 0.0, &"shield": 0.0}
## The base pose and run last asked of the tree, to ask only on a change.
var _base := &""
var _run := &""
## How fast it goes about what it is doing, as a share of its usual speed
## ([method go_at]).
var _share := 1.0
## Seconds left of the act (a strike, throw or draw) playing over the base.
var _acting := 0.0
## The last act it was given: its clip.
var _act_name := &""
## The speed the run cycles were made for, in cells a second, from their
## metadata: what a speed of 1 plays them at.
var _run_speed := 5.0
## Its voxels, which its body is drawn by and blood lands on: read as it
## readies.
var _voxels: FigureVoxels
## What picks where a blow lands on it: only for show, so never the global
## generator, which the rules draw on.
var _show := RandomNumberGenerator.new()


func _ready() -> void:
	_show.randomize()
	_skeleton = get_node_or_null(^"Skeleton3D") as Skeleton3D
	_body = get_node_or_null(^"Skeleton3D/Body") as MeshInstance3D
	_tree = get_node_or_null(^"AnimationTree") as AnimationTree
	_aim = get_node_or_null(^"Skeleton3D/Aim")
	if crumbles_as == null:
		crumbles_as = load(FIGURE_DESTRUCTION)
	if gear_wears_as == null:
		gear_wears_as = load(GEAR_DESTRUCTION)
	if _skeleton == null or _body == null or _tree == null:
		push_error("CharacterModel: '%s' is missing its Skeleton3D, Body or AnimationTree; rebake it." % name)
		set_process(false)
		return
	# Now, as the map loads, rather than on the first hit: about 10 ms the
	# first time for the base figure, then shared by every figure of it.
	voxels()
	_paint_body()
	var run := _tree.get_animation(&"run_rifle")
	if run != null:
		_run_speed = run.get_meta(&"speed", _run_speed)
	for node in _skeleton.get_children():
		if node is SkeletonModifier3D and node != _aim:
			_hangs.append(node)
	_yaw_target = rotation.y
	_last_position = _ground()
	_update_tree(0.0)


func _process(delta: float) -> void:
	if dead:
		return
	if _share < 1.0:
		delta *= _share
		_tree.advance(delta)
	_readied_for += delta
	_leaned_for += delta
	_acting = maxf(_acting - delta, 0.0)
	_reacting = maxf(_reacting - delta, 0.0)
	if _tending and _acting <= 0.0:
		_tending = false
	if down or is_rising():
		_lie(delta)
		return
	if _drawing_back and _reacting <= 0.0:
		_stop_leaning()
	var unit := get_parent() as Unit
	var stepping := _take_step(delta)
	if _shoved and not (unit != null and unit.is_moving()):
		_shoved = false
	var walking := stepping or (unit != null and unit.is_moving() and not _shoved and not halted)
	var strafing := stepping or _strafe

	var now := _ground()
	var moved := now - _last_position
	_last_position = now
	var across := Vector2(moved.x, moved.z)
	_speed = across.length() / delta if delta > 0.0 else 0.0
	_velocity = Vector3(moved.x, 0.0, moved.z) / delta if delta > 0.0 else Vector3.ZERO
	if walking and not strafing and not _falling:
		_running = maxf(_speed, _running * 0.8)
	elif not walking:
		if not halted and not _falling:
			_pull_up()
		_running = 0.0
	if not walking and not halted:
		_walk.clear()
		_strafe = false
		if _falling:
			_falling = false
			_react(_standing_or_low(&"land"))

	var turning_to := _yaw_target
	if walking and not strafing and not _falling and _speed > MOVING_SPEED:
		turning_to = atan2(across.x, across.y)
		_yaw_target = turning_to
	elif _aim_point != null:
		var toward: Vector3 = (_aim_point as Vector3) - global_position
		if Vector2(toward.x, toward.z).length() > 0.05:
			turning_to = atan2(toward.x, toward.z)
			_yaw_target = turning_to
	var turn := TURN_PER_TILE * across.length() if walking and not strafing else TURN_SPEED * delta
	rotation.y = rotate_toward(rotation.y, turning_to, deg_to_rad(maxf(turn, TURN_SPEED * delta * 0.25)))

	var hop := _hop(now) if walking else Vector2.ZERO
	position = Vector3(_stepped.x, hop.x, _stepped.z)
	_tree.set(&"parameters/hop/blend_amount", hop.y)
	_blend(&"move", 1.0 if walking and not _falling else 0.0, delta)
	_blend(&"air", 1.0 if _falling else 0.0, delta)
	_update_shield(delta)
	_update_tree(delta)


## Starts the unit's walk through [param points]. Facing the way it goes,
## unless [param keep_facing], as a unit stepping out to shoot keeps facing its
## target.
func begin_walk(points: Array[Vector3], keep_facing := false, vaults := PackedFloat32Array()) -> void:
	_stop_leaning()
	_walk = points.duplicate()
	_walk_from = _ground()
	_walk_index = 0
	_strafe = keep_facing
	_vaults = vaults


## The floor under it is gone: it falls until its unit lands, and lands with
## its knees giving.
func fall() -> void:
	if down:
		return
	_stop_leaning()
	_shoved = false
	_falling = true


## Turns to face [param point] in the world, and keeps facing it while it
## stands.
func face(point: Vector3) -> void:
	var toward := point - global_position
	if Vector2(toward.x, toward.z).length() > 0.05:
		_yaw_target = atan2(toward.x, toward.z)


## Turns to face [param yaw], from [Postures], and settles into [param held]
## cover there, with an eye on [param watch] if given. [param at_once] faces
## that way straight off, as a battle begins, rather than turning to it.
func settle(held: LineOfSight.Cover, yaw: float, watch: Variant, at_once := false) -> void:
	cover = held
	_yaw_target = yaw
	_watch_point = watch
	if at_once:
		rotation.y = yaw


## Whether it is standing about with nothing to do: not moving, falling,
## leaning out or broken apart, nothing ready, nothing it attends to
## ([method attend]) and nothing playing. [Postures] only moves it then.
func is_idle() -> bool:
	return (
		not dead and not down and not is_rising()
		and readiness == Readiness.NONE and _aim_point == null and leaning == 0
		and _walk.is_empty() and not _falling and _acting <= 0.0
		and _stepped == Vector3.ZERO and _step_to == Vector3.ZERO
	)


## Steps out of its cover by [param by], across the ground in the world, keeping the way it
## faces, as its unit lines up a shot it can only take from there; from one side of its
## cover to another by way of the middle. Only the figure goes: its unit stays where it is
## until it takes the shot ([method take_up_step]). It stays out until [method step_back].
func step_out(by: Vector3) -> void:
	_step_to = Vector3(by.x, 0.0, by.z)


## Steps back behind its cover, the shot being off.
func step_back() -> void:
	_step_to = Vector3.ZERO


## How far from where its unit stands it has stepped out so far.
func stepped() -> Vector3:
	return _stepped


## Whether it is on its way out or back.
func is_stepping() -> bool:
	return _stepped != _step_to


## Its unit goes to where it has stepped out to, by what this returns: the figure stays
## where it is, with its unit there now.
func take_up_step() -> Vector3:
	var by := _stepped
	_stepped = Vector3.ZERO
	_step_to = Vector3.ZERO
	position.x = 0.0
	position.z = 0.0
	return by


## Leans out round the end of the cover it is behind, to its left
## ([param side] 1) or its right (-1), as a unit does for as long as a shot is
## lined up at it that sees it only there ([member LineOfSight.Shot.leaning]).
## It turns to face that cover, [param yaw], which is [param held] high, leaning
## out from low cover on one knee, and looks round it at [param watch] in the
## world: whoever has it in their sights. Asked again while it leans, it changes
## sides or what it watches. It leans only while it has nothing else to do: not
## with anything ready, nor walking or falling.
func lean_out(side: int, held: LineOfSight.Cover, yaw: float, watch: Vector3) -> void:
	if dead or down or side == 0 or readiness != Readiness.NONE or not _walk.is_empty() or _falling:
		return
	_drawing_back = false
	side = signi(side)
	if leaning != side or _lean_cover != held:
		_leaned_for = 0.0
	leaning = side
	_lean_cover = held
	_yaw_target = yaw
	_watch_point = watch


## Draws back behind its cover: on its next frame, or once the flinch or duck
## it is playing is over, so that a shot which catches it leaning out is seen
## to land on it out there. Asked to lean out again before then, as it is when
## the shot it leans out for is lined up again the moment it is over, it stays
## out, and never bobs back between two shots.
func lean_back() -> void:
	if leaning != 0:
		_drawing_back = true


## Whether it has leaned out as far as it is going to: the lean faded in, which
## takes [constant RAISE_SECONDS] as any base pose does, and turned to its
## cover, or given [constant TURN_TIMEOUT] to. True while it is not leaning.
func has_leaned_out() -> bool:
	if leaning == 0 or dead:
		return true
	return _leaned_for >= TURN_TIMEOUT or (_leaned_for >= RAISE_SECONDS and _is_facing())


## How far out of the middle of its tile leaning out to [param side] of
## [param held] cover takes the middle of its head, in cells: what the lean was
## made to reach, which its clip carries.
func lean_reach(side: int, held: LineOfSight.Cover) -> float:
	var animation := _tree.get_animation(_lean_pose(side, held)) if _tree != null else null
	return animation.get_meta(&"reach", LEAN_REACH) if animation != null else LEAN_REACH


## Raises its gun at [param point], turning to it. Lined up on a new point,
## it turns to that one. Without a gun it just faces it.
func aim_at(point: Vector3) -> void:
	_easing = false
	_kneeling = false
	_aim_point = point
	if _armed:
		_set_readiness(Readiness.AIM)
	face(point)


## Draws its melee weapon, if it carries one slung, and squares up to [param point].
func ready_strike(point: Vector3) -> void:
	_easing = false
	_kneeling = false
	_aim_point = point
	_set_readiness(Readiness.MELEE)
	face(point)


## Takes a grenade off its belt into its left hand, ready to throw at
## [param point] in the world, and turns to it; or, with none yet, ready to
## throw the way it faces.
func ready_throw(point: Variant = null) -> void:
	_easing = false
	_kneeling = false
	if point == null:
		point = global_position + global_basis.z * 3.0
	_aim_point = point
	_set_readiness(Readiness.THROW)
	if not _holding_grenade and not _grenades.is_empty():
		_holding_grenade = true
		_place_gear()
	face(point)


## Turns to [param point] in the world and looks at it, with nothing readied,
## and keeps facing it until it stands easy ([method stand_easy]), whatever
## [Postures] would have it face meanwhile: an ally a medkit is lined up on, the
## chest of the unit at [param point]. Given null, it attends to itself: it
## keeps the way it faces and looks down in front of its own middle, where a
## medkit used on itself is held ([constant SELF_LOOK]). [param kneeling] has it down on one knee as well, to somebody
## lying there.
func attend(point: Variant = null, kneeling := false) -> void:
	_easing = false
	_kneeling = kneeling
	_set_readiness(Readiness.NONE)
	if point == null:
		# Ahead the way it is turning to, not the way it happens to face, so a
		# turn under way finishes.
		var ahead := Vector3(sin(_yaw_target), 0.0, cos(_yaw_target))
		_aim_point = global_position + ahead * SELF_LOOK.x + Vector3.UP * SELF_LOOK.y
		_watch_point = _aim_point
		return
	_aim_point = point
	_watch_point = point
	face(point)


## Raises its weapon to cheer a victory, for as long as it stands.
func celebrate() -> void:
	_easing = false
	_kneeling = false
	_aim_point = null
	# Not all of them as one.
	await _after(_show.randf() * CHEERS_WITHIN)
	if not dead and not down:
		_set_readiness(Readiness.CHEER)


## Puts away whatever it had ready: lowers its gun, slings its melee weapon, hooks
## an unthrown grenade back on its belt. At the end of the frame, unless
## something is readied again before then.
func stand_easy() -> void:
	if readiness == Readiness.NONE:
		_aim_point = null
		return
	_easing = true
	_stand_easy_now.call_deferred()


func _stand_easy_now() -> void:
	if not _easing or dead or down:
		return
	_easing = false
	_aim_point = null
	_set_readiness(Readiness.NONE)


## Raises its gun at [param point] and returns once it is aimed: turned to it,
## and the gun up. At once if it already was.
func take_aim(point: Vector3) -> void:
	aim_at(point)
	# Changing guns, it raises the new one once it has it.
	if _changing or (_acting > 0.0 and _act_name == CHANGE):
		await _hands_free()
	var already := readiness == Readiness.AIM and _readied_for >= RAISE_SECONDS
	aim_at(point)
	if already and _is_facing():
		return
	await _turned(RAISE_SECONDS)


## The kick of a round, and its flash at the muzzle. Returns where the muzzle
## is, which is where the round's tracer is drawn from. A gun worked by hand between shots
## is, once it has kicked, if the figure has a clip for it (the shotgun's
## [code]pump_shotgun[/code]): [signal began] says [code]pump[/code] at its
## [code]rack[/code], and [method recover] waits for it.
func fire() -> Vector3:
	if _armed:
		_react(StringName("fire_%s" % _stance))
	_work_gun(StringName("pump_%s" % _stance))
	var muzzle := muzzle_point()
	if _gun != null:
		var flash := MuzzleFlash.new()
		var marker := _gun.get_node_or_null(^"Muzzle") as Node3D
		(marker if marker != null else _gun).add_child(flash)
	return muzzle


func _work_gun(clip: StringName) -> void:
	if not _tree.has_animation(clip) or not _armed:
		return
	_act_left(clip)
	await _after(_moment(clip, &"rack"))
	if not dead:
		began.emit(&"pump")


## Where its gun's muzzle is in the world, or its eyes without a gun.
func muzzle_point() -> Vector3:
	if _gun != null:
		var marker := _gun.get_node_or_null(^"Muzzle") as Node3D
		if marker != null:
			return marker.global_position
	return global_position + Vector3.UP * 1.3


## Swings at [param point], squaring up to it first, and returns the moment
## the blow lands, or [param ahead] seconds before that. The follow-through plays on after;
## [method recover] waits for it.
func strike(point: Vector3, ahead := 0.0) -> void:
	ready_strike(point)
	await _turned(0.0)
	await _hands_free()
	var clip := _strike_clip()
	_act(clip)
	began.emit(&"strike")
	await _after(maxf(_moment(clip, &"impact") - ahead, 0.0))


## Turns to a blow coming from [param from] in the world and brings its melee weapon up across it, and
## returns once it is there. The blow is taken to land the moment after: it gives with that and throws it off
## by itself, in the guard again at the end.
func parry(from: Vector3) -> void:
	if dead:
		return
	ready_strike(from)
	await _hands_free()
	if dead or down:
		return
	var clip := StringName("parry_%s" % _of_blade(&"guard", &"sword"))
	_act(clip)
	began.emit(&"parry")
	await _after(_moment(clip, &"up"))


## The clip it strikes with what it has in hand by, whose metadata says the rest of how that is
## held ([code]HumanoidAnimations.BLADES[/code]); a shortsword's for one with none of its own.
func _strike_clip() -> StringName:
	var hold: StringName = _blade_holds[_held_sword] if _held_sword < _blade_holds.size() else &"shortsword"
	var clip := StringName("strike_%s" % hold)
	return clip if _tree.has_animation(clip) else &"strike_shortsword"


## What the clip it strikes by says of [param what]: the [code]guard[/code] it readies its melee
## weapon in, the [code]stance[/code] it carries it in, the way it [code]sweep[/code]s.
func _of_blade(what: StringName, otherwise: Variant) -> Variant:
	var animation := _tree.get_animation(_strike_clip()) if _tree != null else null
	return animation.get_meta(what, otherwise) if animation != null else otherwise


func _blade_stance() -> StringName:
	return _of_blade(&"stance", &"melee")


## Seconds after [signal began] says [code]strike[/code] that the blow is heard coming round.
func swing_heard_after() -> float:
	return _moment(_strike_clip(), &"swing")


## Has it alone go about what it is doing at [param share] of its usual speed, 1 for that
## again: a blow hangs in the air while whoever it is about to land on raises a shield.
func go_at(share: float) -> void:
	_share = share
	# [method _process] takes the tree along meanwhile. Not by its callback mode, which would start all it
	# is playing over as it is changed: a blow held for a shield went back to its guard, and landed from there.
	_tree.process_mode = Node.PROCESS_MODE_DISABLED if share < 1.0 else Node.PROCESS_MODE_INHERIT


## Its blow has met something, a body, a shield or another weapon: its weapon stops there for an instant before it
## goes on through, and the whole of it with that. Nobody need wait for it: [method recover] does.
## [constant BITE_SECONDS] are real ones, so that a kill in slow motion does not hang on them.
func bite() -> void:
	if dead or down or _acting <= 0.0 or _share < 1.0:
		return
	go_at(BITE_SHARE)
	await get_tree().create_timer(BITE_SECONDS, false, false, true).timeout
	# Unless a shield is being raised against the next by now, and holds it.
	if _share == BITE_SHARE:
		go_at(1.0)


## Winds up and throws its grenade toward [param point], turning to it first,
## and returns the moment it lets go, with where its hand is then: where the
## grenade starts its flight. The follow-through plays on after.
func throw_toward(point: Vector3) -> Vector3:
	ready_throw(point)
	await _turned(0.0)
	await _hands_free()
	var clip := StringName("throw_%s" % _hands())
	_act(clip)
	began.emit(&"throw")
	await _after(_moment(clip, &"release"))
	var hand := _socket(^"LeftHand/GrenadeGrip")
	var release := hand.global_position if hand != null else global_position + Vector3.UP * 1.6
	# It has left the hand: what flies now is the thrown grenade. The next one
	# comes off the belt only when another throw is readied.
	if _holding_grenade and not _grenades.is_empty():
		_grenades[0].visible = false
	_holding_grenade = false
	return release


## Loads a fresh magazine into its gun, played over its arms and head so it
## stays as it stands, kneels or hunkers, and returns the moment the new one is
## seated (the clip's [code]seat[/code]). The rest plays on after;
## [method recover] waits for it. Puts away anything it had ready first. At once
## without a gun in its hands.
func reload() -> void:
	_easing = false
	_aim_point = null
	_set_readiness(Readiness.NONE)
	await _hands_free()
	if dead or down or not _armed or _drawn:
		return
	var clip := StringName("reload_%s" % _stance)
	_act_upper(clip)
	began.emit(&"reload")
	await _after(_moment(clip, &"seat"))


## Takes a medkit off its belt in its left hand and holds it out to the ally
## whose chest is at [param point] in the world, next to it, turning to face
## them first, and returns the moment the ally is seen to be treated (the
## clip's [code]apply[/code]). The medkit goes back on the belt as the clip
## ends; [method recover] waits for that. Played over the left arm alone, so it
## stays as it stands, kneels or hunkers, the right hand keeping its weapon,
## and it looks at the ally throughout. Puts away anything it had ready
## first. Given null, it treats itself: it presses the medkit to its own
## middle instead ([code]use_medkit_self[/code]), looking down at it, at the
## same moments. [param borrowed] is a medkit it uses from a squad member beside
## it: with none of its own on its belt it appears in the hand at the clip's
## [code]take[/code] and goes at its [code]stow[/code]; with one, its own is
## shown, a medkit being a medkit. [param kneeling] says the ally is down, for it to go down on one knee to them.
func use_medkit(point: Variant = null, borrowed: Item = null, kneeling := false) -> void:
	attend(point, kneeling)
	await _turned(RAISE_SECONDS if kneeling else 0.0)
	await _hands_free()
	if dead or down:
		return
	var clip := &"use_medkit" if point != null else &"use_medkit_self"
	_act_left(clip)
	began.emit(&"medkit")
	_carry_medkit(clip, borrowed)
	await _after(_moment(clip, &"apply"))


## Goes down on one knee to an ally lying at [param point] in the world, next to it, and presses its left hand on to
## them, and returns the moment they come round (the clip's [code]apply[/code]); [method recover] waits for the rest.
## Played over the left arm, so the right hand keeps its weapon; a shield on the left goes on its back for it.
func stabilize(point: Vector3) -> void:
	attend(point, true)
	await _turned(RAISE_SECONDS)
	await _hands_free()
	if dead or down:
		return
	_tending = true
	_act_left(&"stabilize")
	began.emit(&"stabilize")
	await _after(_moment(&"stabilize", &"apply"))


## Takes a medkit off its belt as [method use_medkit] does and tosses it, underhand, to the ally whose
## chest is at [param point] in the world, out of its reach. Returns the moment it lets go, with where its hand
## is then: what flies from there is the thrown one. A medkit being never used up, its own is back on
## the belt once the arm is down; [method recover] waits for that. [param borrowed] is as there.
func toss_medkit(point: Vector3, borrowed: Item = null) -> Vector3:
	attend(point)
	await _turned(0.0)
	await _hands_free()
	if dead or down:
		return global_position
	_act_left(&"toss_medkit")
	began.emit(&"medkit")
	_toss_from_belt(borrowed)
	await _after(_moment(&"toss_medkit", &"release"))
	var hand := _socket(^"LeftHand/GrenadeGrip")
	return hand.global_position if hand != null else global_position + Vector3.UP * 1.3


func _toss_from_belt(borrowed: Item) -> void:
	var take := _moment(&"toss_medkit", &"take")
	var release := _moment(&"toss_medkit", &"release")
	await _after(take)
	if dead or down:
		return
	_take_medkit(borrowed)
	await _after(release - take)
	if dead or down or _medkits.is_empty() or not is_instance_valid(_medkits[0]):
		return
	_medkits[0].visible = false
	await _hands_free()
	if not dead:
		_let_go_of_medkit()


## Flings its left arm out at whoever's chest is at [param point] in the world, turning to them first, and
## returns the moment it is there (the clip's [code]up[/code]): an enemy pointed out to the squad. Played over
## the left arm alone, so it stays as it stands or kneels; [method recover] waits for the arm to drop.
func point_out(point: Vector3) -> void:
	attend(point)
	await _turned(0.0)
	await _hands_free()
	if dead or down:
		return
	_act_left(&"point_out")
	await _after(_moment(&"point_out", &"up"))


## Gives itself over to a Devotion: lays its left hand on its heart, its head bowed, then throws it up open
## to the sky and looks up after it, and returns the moment it is there (the clip's [code]raised[/code]). Played
## over the left arm alone, facing as it was, so it stays as it stands or kneels; [method recover] waits for the arm to drop.
func devote() -> void:
	attend()
	await _hands_free()
	if dead or down:
		return
	_act_left(&"devote")
	var rises := _moment(&"devote", &"rises")
	var raised := _moment(&"devote", &"raised")
	await _after(rises)
	var bowed: Vector3 = _watch_point
	# Its eyes go up with its hand, not all at once.
	while _act_name == &"devote" and _acting > 0.0 and not dead and not down and readiness == Readiness.NONE:
		var into := _length(&"devote") - _acting
		var ahead := Vector3(sin(_yaw_target), 0.0, cos(_yaw_target))
		var sky := global_position + ahead * SKY_LOOK.x + Vector3.UP * SKY_LOOK.y
		_watch_point = bowed.lerp(sky, smoothstep(rises, raised, into))
		if into >= raised:
			return
		await get_tree().process_frame


## Moves the first medkit from the belt to the left hand at [param clip]'s
## [code]take[/code] and back at its [code]stow[/code]; with none on the belt,
## [param borrowed] is made to show in the hand meanwhile, then let go.
func _carry_medkit(clip: StringName, borrowed: Item) -> void:
	var take := _moment(clip, &"take")
	var stow := _moment(clip, &"stow")
	await _after(take)
	if dead or down:
		return
	_take_medkit(borrowed)
	await _after(stow - take)
	if not dead and _holding_medkit:
		_let_go_of_medkit()


## Has a medkit in its left hand: the first on its belt, or with none there [param borrowed].
func _take_medkit(borrowed: Item) -> void:
	if _medkits.is_empty() and borrowed != null:
		_borrowed = _make_prop(borrowed)
		if _borrowed != null:
			_medkits.append(_borrowed)
	_holding_medkit = true
	_place_gear()


## Has it back on its belt, or a borrowed one gone.
func _let_go_of_medkit() -> void:
	_holding_medkit = false
	if _borrowed != null:
		_medkits.erase(_borrowed)
		# Freed already if the belt was rebuilt meanwhile ([method equip]).
		if is_instance_valid(_borrowed):
			_borrowed.queue_free()
		_borrowed = null
	_place_gear()


## Brings its shield up in front of it against something coming from [param from] in the
## world, turning to that, and returns once it is up. It holds it there, over whatever else
## it does, for as long as [member shield_raised]. At once without a shield.
func raise_shield(from := Vector3.INF) -> void:
	shield_raised = true
	if dead or down or _shields.is_empty() or _shields[0] == null:
		return
	if from.is_finite() and _aim_point == null:
		face(from)
	if _shifting:
		return
	_shifting = true
	var clip := &"raise_shield" if _shield_out else &"take_shield"
	_act_left(clip)
	began.emit(&"shield")
	await _after(_moment(clip, &"swap"))
	if not dead and not down and not _shield_out:
		_shield_out = true
		_place_gear()
	await _after(_moment(clip, &"up") - _moment(clip, &"swap"))
	_shifting = false


## How its shield is to be held now, a clip of the tree's [code]shield_pick[/code], or none
## for on its back: whenever its left hand is wanted for something else, or it is down.
func _held_shield() -> StringName:
	if _shields.is_empty() or _shields[0] == null or _holding_medkit or _tending or down or is_rising():
		return &""
	if readiness == Readiness.THROW or (readiness == Readiness.AIM and _armed):
		return &""
	# A weapon for both hands is out: the shield waits on its back, but while it is raised.
	var two_handed := _hands() == &"great"
	if two_handed and (readiness == Readiness.MELEE or not (shield_raised or hunkered)):
		return &""
	var behind := hunkered and leaning == 0 and readiness == Readiness.NONE and _walk.is_empty()
	if behind and (_plants or shield_raised or not _armed):
		return StringName("plant_%s" % _shield_hold)
	if _armed and not shield_raised:
		return &""
	var what := "guard" if shield_raised else "carry"
	var kneeling := cover == LineOfSight.Cover.LOW if leaning == 0 else _lean_cover == LineOfSight.Cover.LOW
	if (kneeling or _is_kneeling()) and _walk.is_empty() and readiness == Readiness.NONE:
		what += "_low"
	return StringName("%s_%s" % [what, _shield_hold])


## Moves its shield between its arm and its back, and holds it as it is to be held. Off its
## back it is taken with the hand that had the gun, and put there again; before anything
## that hand is wanted for at once, it is just there.
func _update_shield(delta: float) -> void:
	var pose := _held_shield()
	if not _shifting:
		if pose != &"" and not _shield_out:
			_shift_shield(true)
		elif pose == &"" and _shield_out:
			_shift_shield(false)
	if pose != &"" and pose != _shield_pose:
		_shield_pose = pose
		_tree.set(&"parameters/shield_pick/transition_request", String(pose))
	_blend(&"shield", 1.0 if _shield_out and pose != &"" else 0.0, delta)
	_tree.set(&"parameters/shield/blend_amount", _blends[&"shield"])


func _shift_shield(out: bool) -> void:
	if _armed and readiness == Readiness.NONE and _acting <= 0.0 and not _holding_medkit:
		_shifting = true
		var clip := &"take_shield" if out else &"stow_shield"
		_act_left(clip)
		began.emit(&"shield")
		await _after(_moment(clip, &"swap"))
		_shifting = false
		if dead or down:
			return
	_shield_out = out
	_place_gear()


## Waits for the blow, throw, reload, medkit or change of weapon it is playing to finish.
func recover() -> void:
	await _hands_free()


## Waits until nothing it was asked to do with its hands is playing, or waiting to.
func _hands_free() -> void:
	while (_acting > 0.0 or _changing) and not dead:
		await get_tree().process_frame


## Changes to the gun at [param gun] of those it was given ([method equip]), and to the melee
## weapon at [param blade], if it is not using them yet; -1 for either leaves it. The one in
## its hands goes over its shoulder on to its back and the other comes off it, over its arms
## and head alone, at the clip's [code]swap[/code]; whatever it does next waits for it. Asked for
## another before it has got to that, it takes that one. [param at_once] has it in hand there
## and then, as it enters the map.
func hold(gun: int, blade: int, at_once := false) -> void:
	if gun >= 0 and gun < _guns.size():
		_to_hold = gun
	if blade >= 0 and blade < _swords.size():
		_to_hold_sword = blade
	if at_once or down:
		_take_up_held()
	elif not _changing and _is_to_change():
		_change()


func _is_to_change() -> bool:
	return _to_hold != _held or _to_hold_sword != _held_sword


func _change() -> void:
	_changing = true
	while _acting > 0.0 and not dead:
		await get_tree().process_frame
	# It may have been asked back to what it has meanwhile.
	if not dead and not down and _is_to_change():
		_act_upper(CHANGE)
		began.emit(&"change")
		await _after(_moment(CHANGE, &"swap"))
		if not dead:
			_take_up_held()
	_changing = false


func _take_up_held() -> void:
	_held = _to_hold
	_held_sword = _to_hold_sword
	_stance = _holds[_held] if _armed else _blade_stance() if not _swords.is_empty() else &"unarmed"
	_place_gear()


## Flinches from a hit that came from [param from] in the world. One from a melee weapon,
## going [param sweep] as it landed ([method swing]), rocks it the way that went: to one side or down.
func flinch(from: Vector3, sweep := Vector3.ZERO) -> void:
	if sweep != Vector3.ZERO:
		var went := global_basis.orthonormalized().inverse() * sweep
		_react(&"rocked_down" if -went.y > maxf(absf(went.x), 0.6) else &"rocked_left" if went.x > 0.0 else &"rocked_right")
		return
	var toward := from - global_position
	var front := global_basis.z
	var ahead := Vector2(toward.x, toward.z).dot(Vector2(front.x, front.z)) >= 0.0
	_react(_standing_or_low(&"hit_front" if ahead else &"hit_back"))


## Takes a hit on its raised shield.
func block() -> void:
	_react(_standing_or_low(&"block"))


## Reels, stunned by a blow.
func stagger() -> void:
	_react(&"stagger")


## Knocked back by a blow, as its unit is moved.
func shove() -> void:
	_stop_leaning()
	_shoved = true
	_react(&"shove")


## Ducks a round that went wide.
func dodge() -> void:
	_react(_standing_or_low(&"dodge"))


## Sways back out of the way of a blow from [param from] in the world that missed it, or ducks
## one from behind, which that would take it into.
func sway(from: Vector3) -> void:
	_react(&"sway" if (from - global_position).dot(global_basis.z) > 0.0 else _standing_or_low(&"dodge"))


## Struck down, by a hit from [param from] in the world (unknown, infinite, it falls backward): it collapses, whatever it was
## doing, on to its knees and over, what it has in its right hand still in it, and lies there until [method get_up] or
## [method break_apart]. [param at] is the middle of the ground it comes to lie on, for it to turn as it falls so that it
## lies clear of what stands round there ([method _clear_way]).
func go_down(from: Vector3, at: Vector3) -> void:
	if dead or _tree == null:
		return
	var pose := String(_base)
	var crouched := _walk.is_empty() and _acting <= 0.0 \
		and (pose.contains("crouch") or pose.contains("hunker") or pose.contains("guard_low"))
	_let_go_of_everything()
	down = true
	_rising = -1.0
	_down_for = 0.0
	_faced = rotation.y
	_down_with = _in_hand()
	_lies_round = _clear_way(at)
	var toward := from - global_position
	var behind := from.is_finite() and Vector2(toward.x, toward.z).dot(Vector2(global_basis.z.x, global_basis.z.z)) < 0.0
	var falls := StringName("%s_%s" % ["fall_low" if crouched else "fall_forward" if behind else "fall_back", _down_with])
	_act(falls)
	await _after(_moment(falls, &"lands"))
	if down and not dead:
		began.emit(&"collapse")


## Lies down where it is there and then: on a map opened again with its unit down already.
func lie_down() -> void:
	_let_go_of_everything()
	down = true
	_rising = -1.0
	_down_for = INF
	_faced = rotation.y
	_down_with = _in_hand()
	# The level is not there to be bumped into for a moment yet.
	await _after(0.5)
	if down and not dead:
		_lies_round = _clear_way(global_position)


## Brought up again: once the chunks knocked off it are on their way back to it it rises, on to one knee and then its
## feet, turning back the way it faced. [method is_rising] until it is there.
func get_up() -> void:
	if dead or not down:
		return
	_rising = 0.0


## Whether it is on its way back to its feet ([method get_up]).
func is_rising() -> bool:
	return _rising >= 0.0


## Lets go of everything it was about: nothing ready, nothing it steps, leans or looks out for, nothing in its left hand,
## and no clip playing.
func _let_go_of_everything() -> void:
	_easing = false
	_aim_point = null
	_watch_point = null
	_kneeling = false
	_tending = false
	readiness = Readiness.NONE
	_readied_for = 0.0
	_stop_leaning()
	_stepped = Vector3.ZERO
	_step_to = Vector3.ZERO
	_walk.clear()
	_strafe = false
	_falling = false
	_shoved = false
	halted = false
	_holding_grenade = false
	_shield_out = false
	if _is_to_change():
		_take_up_held()
	if _holding_medkit:
		_let_go_of_medkit()
	else:
		_place_gear()
	for shot: String in ["upper", "left", "body", "react"]:
		_tree.set(StringName("parameters/%s/request" % shot), AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


## What it has in its right hand, as [code]HumanoidAnimations.DOWN_WITH[/code] has it.
func _in_hand() -> StringName:
	if _armed and not _drawn:
		return &"gun" if _gun != null else &"unarmed"
	return &"blade" if _sword != null else &"unarmed"


## A frame of being down, or of getting up from it.
func _lie(delta: float) -> void:
	_down_for += delta
	position = position.move_toward(Vector3.ZERO, COLLAPSE_SLIDE * delta)
	if is_rising():
		_rising += delta
		var rise := StringName("get_up_%s" % _down_with)
		if down and _rising >= CHUNKS_FIRST:
			down = false
			_act(rise)
		var takes := _length(rise)
		# Behind low cover it gets no further than its knee.
		var stays_low := cover == LineOfSight.Cover.LOW
		if stays_low:
			takes = _moment(rise, &"kneels")
		var risen := _rising - CHUNKS_FIRST
		rotation.y = _faced + _lies_round * (1.0 - smoothstep(0.1, takes, risen))
		if risen >= takes:
			_rising = -1.0
			_yaw_target = _faced
			_last_position = _ground()
			if stays_low:
				_acting = 0.0
				_tree.set(&"parameters/act/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
			if _drawn:
				_draw_or_stow(false)
	else:
		rotation.y = _faced + _lies_round * smoothstep(0.05, 0.5, _down_for)
	for hang in _hangs:
		var hangs := not down and _rising < 0.0 or _rising > CHUNKS_FIRST + HANGS_AFTER
		hang.influence = move_toward(hang.influence, 1.0 if hangs else 0.0, delta / 0.25) if is_rising() or down else 1.0
	_speed = 0.0
	_velocity = Vector3.ZERO
	_tree.set(&"parameters/hop/blend_amount", 0.0)
	_blend(&"move", 0.0, delta)
	_blend(&"air", 0.0, delta)
	_update_shield(delta)
	_update_tree(delta)


## How far round to turn from the way it faces so that as little of it as can be lies in whatever stands about
## [param at] in the world, or over the edge of a drop there: the least turn of those as good. It looks for that in the
## level's collision, so a wall, a crate and a fence on the edge of its tile are all one, however worn. Only for show:
## its unit is on its tile, whichever way it lies.
func _clear_way(at: Vector3) -> float:
	var clip := _tree.get_animation(StringName("down_%s" % _down_with))
	if clip == null or not clip.has_meta(&"lies") or not is_inside_tree():
		return 0.0
	var space := get_world_3d().direct_space_state
	var free := PackedFloat32Array()
	for way in WAYS_ROUND:
		var out := Vector3.BACK.rotated(Vector3.UP, TAU * way / WAYS_ROUND)
		var clear := LOOKS_ROUND
		for height in LOOKS_AT:
			var from := at + Vector3.UP * height
			var met := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + out * LOOKS_ROUND, TERRAIN))
			if not met.is_empty():
				clear = minf(clear, from.distance_to(met.position))
		if clear > EDGE_OF_TILE:
			var over := at + out * (EDGE_OF_TILE + 0.15) + Vector3.UP * 0.1
			var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * LEDGE, TERRAIN))
			if ground.is_empty():
				clear = EDGE_OF_TILE
		free.append(clear)
	var ways := PackedInt32Array()
	var reaches := PackedFloat32Array()
	for point: Vector2 in clip.get_meta(&"lies"):
		ways.append(roundi((atan2(point.x, point.y) + _faced) / TAU * WAYS_ROUND))
		reaches.append(point.length())
	var best := 0
	var least := ways.size() + 1
	for step in WAYS_ROUND:
		# 0, 1, -1, 2, -2...
		@warning_ignore("integer_division")
		var turn := (step + 1) / 2 * (1 if step % 2 == 1 else -1)
		var into := 0
		for index in ways.size():
			if reaches[index] > free[posmod(ways[index] + turn, WAYS_ROUND)]:
				into += 1
		if into < least:
			least = into
			best = turn
	return TAU * best / WAYS_ROUND


## Shows what [param state] carries, as a unit on the map or somebody in a menu would be seen with it: its guns and
## melee weapons, one of them in hand and the rest on its back, its shields, and on the belt every grenade it has a
## throw of left, the next to be thrown first, and every medkit, used or not.
func carry(state: Combatant) -> void:
	var guns: Array[Item] = []
	guns.assign(state.guns)
	var blades: Array[Item] = []
	blades.assign(state.blades)
	var grenades: Array[Item] = []
	var carried := state.grenades()
	for which in carried.size():
		if state.throws_left_of(which) > 0:
			grenades.append(carried[which])
	var kits: Array[Item] = []
	kits.assign(state.medkits())
	var shields: Array[Item] = []
	if state.shield() != null:
		shields.append(state.shield())
		for item in state.equipment:
			if item is Shield and item != shields[0]:
				shields.append(item)
	equip(guns, blades, grenades, kits, shields)


## Shows what its unit carries: one of [param guns] in its hands, or of [param melee]
## if it has no gun, the first until it is told which ([method hold]), whatever else there is
## of them slung on its back, and a grenade for each
## of [param grenades] and a medkit for each of [param kits] on its belt. The first of
## [param shields] is the one it raises.
## Called again as the unit uses something up.
func equip(
	guns: Array[Item], melee: Array[Item], grenades: Array[Item], kits: Array[Item] = [], shields: Array[Item] = []
) -> void:
	_armed = not guns.is_empty()
	if not _armed or melee.is_empty():
		_drawn = false
	_holds.assign(guns.map(func(gun: Item) -> StringName:
		return (gun as Weapon).hold if gun is Weapon else &"rifle"))
	_blade_holds.assign(melee.map(func(blade: Item) -> StringName:
		return (blade as Weapon).hold if blade is Weapon else &"shortsword"))
	_guns = _swap_props(_guns, guns)
	_swords = _swap_props(_swords, melee)
	_shields = _swap_props(_shields, shields)
	_shield_hold = (shields[0] as Weapon).hold if not shields.is_empty() else &""
	_plants = not shields.is_empty() and shields[0] is Shield and (shields[0] as Shield).hunker_anywhere
	if shields.is_empty():
		_shield_out = false
	elif not _armed and readiness == Readiness.NONE and not _holding_medkit and not down and not is_rising():
		_shield_out = true
	_held = clampi(_held, 0, maxi(_guns.size() - 1, 0))
	_held_sword = clampi(_held_sword, 0, maxi(_swords.size() - 1, 0))
	_to_hold = clampi(_to_hold, 0, maxi(_guns.size() - 1, 0))
	_to_hold_sword = clampi(_to_hold_sword, 0, maxi(_swords.size() - 1, 0))
	_stance = _holds[_held] if _armed else _blade_stance() if not melee.is_empty() else &"unarmed"
	for prop in _grenades:
		prop.queue_free()
	_grenades.clear()
	for item in grenades:
		var prop := _make_prop(item)
		if prop != null:
			_grenades.append(prop)
	if _holding_grenade and _grenades.is_empty():
		_holding_grenade = false
	for prop in _medkits:
		prop.queue_free()
	_medkits.clear()
	for item in kits:
		var prop := _make_prop(item)
		if prop != null:
			_medkits.append(prop)
	if _holding_medkit and _medkits.is_empty():
		_holding_medkit = false
	_place_gear()


## Has it stand there and then as it is to stand, its shield where it goes, rather than be seen easing into that from
## another pose: for one that is looked at from its first frame, in a menu.
func take_up_pose() -> void:
	if _tree == null:
		return
	_update_shield(1.0)
	_update_tree(1.0)
	# Once to hear what it is to do, and once to be done changing to it.
	_tree.advance(0.0)
	_tree.advance(1.0)


## The middle of its head in the world, as it is posed: kneeling, leaning out or stepped
## out of its cover, wherever that has taken it.
func head() -> Vector3:
	var bone := _skeleton.find_bone(&"Head") if _skeleton != null else -1
	if bone < 0:
		return global_position + Vector3.UP * HEAD_HEIGHT
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(bone) * (Vector3.UP * HEAD_MIDDLE))


## The box the figure fills standing, in its own space: the rest pose's, arms
## out. What its unit shapes its bodies by.
func body_box() -> AABB:
	if _body == null or _body.mesh == null:
		return AABB()
	return _body.mesh.get_aabb()


## Paints its body [param color], all of it, as its [member tint]; blood stays
## blood. Every figure draws its body with a material of its own, so another
## figure is left alone.
func paint(color: Color) -> void:
	tint = color


## Paints its body its [member tint], once it has one and its voxels are read, or, if it is
## to be seen in its [member own_colors], in those with its [member livery] over them.
func _paint_body() -> void:
	if _voxels == null or _voxels.rig == null:
		return
	if own_colors:
		_voxels.body.dress(livery)
	elif tint.a > 0.0:
		_voxels.body.paint(tint)


## Its voxels as drawing it, blood and breaking apart need them: their
## colours, and where each is now. Null if they cannot be read.
func voxels() -> FigureVoxels:
	if _voxels == null:
		_voxels = FigureVoxels.new(self, voxel_model)
	return _voxels if _voxels.rig != null else null


## Where a round or a blow coming from [param from] is seen to land on the
## figure: a point on the side facing it, mostly on the torso. Infinite if
## there is none to be found.
func pick_wound(from: Vector3) -> Vector3:
	var figure := voxels()
	var hit: FigureVoxels.Hit = figure.pick_wound(from, _show) if figure != null else null
	return hit.point if hit != null else Vector3.INF


## The way its melee weapon is going as a strike lands, in the world: across the front of it from
## its right to its left for a sword or an axe, down for a hammer.
func swing() -> Vector3:
	return (global_basis * (_of_blade(&"sweep", Vector3(0.75, -0.45, 0.3)) as Vector3)).normalized()


## The voxel model of each thing it carries, those shown on the figure
## ([method _is_shown_on_figure]): what blood can land on, and what it drops as
## it breaks apart.
func gear() -> Array[VoxelModel]:
	var models: Array[VoxelModel] = []
	var props: Array = []
	props.append_array(_guns)
	props.append_array(_swords)
	props.append_array(_shields)
	props.append_array(_grenades)
	props.append_array(_medkits)
	for held in props:
		if held == null or not is_instance_valid(held) or not _is_shown_on_figure(held as Node3D):
			continue
		for node in (held as Node3D).find_children("*", "MeshInstance3D", true, false):
			var model := VoxelModel.of(node)
			if model != null:
				models.append(model)
	return models


## The corners of everything it carries that is shown on it, in its own space, as it is posed now: by its bones, as
## what hangs from them goes where they are only as the frame ends.
func gear_corners() -> PackedVector3Array:
	var corners := PackedVector3Array()
	for model in gear():
		var holder: Node = model.drawn
		while holder.get_parent() != _skeleton:
			holder = holder.get_parent()
		var socket := holder as BoneAttachment3D
		var held := socket.global_transform.affine_inverse() * model.drawn.global_transform
		var at := _skeleton.transform * _skeleton.get_bone_global_pose(socket.bone_idx) * held
		var box := model.drawn.get_aabb()
		for corner in 8:
			corners.append(at * box.get_endpoint(corner))
	return corners


## Whether [param prop] is shown on the figure: it, everything between it and
## the figure, and the figure itself visible. What is above the figure does not
## count, so a unit hidden with a floor cut away over it
## ([method Unit.set_cut_away]) still has its gear to drop and to bleed on.
func _is_shown_on_figure(prop: Node3D) -> bool:
	var at: Node = prop
	while at != null:
		if at is Node3D and not (at as Node3D).visible:
			return false
		if at == self:
			return true
		at = at.get_parent()
	return true


## Goes to pieces as its unit dies, once whatever breaks it apart has taken
## its voxels and its gear ([method TerrainDestruction.break_figure]): it stops
## and hides, and goes when its unit does. Nothing of it is left standing.
func break_apart() -> void:
	dead = true
	visible = false
	set_process(false)
	if _tree != null:
		_tree.active = false
	if _aim != null:
		_aim.set(&"active", false)


func _set_readiness(value: Readiness) -> void:
	if readiness == value or down:
		return
	var was := readiness
	readiness = value
	_readied_for = 0.0
	if value != Readiness.NONE:
		_stop_leaning()
	if _armed and _sword != null:
		if value == Readiness.MELEE and not _drawn:
			_draw_or_stow(true)
		elif was == Readiness.MELEE and _drawn:
			_draw_or_stow(false)
	if was == Readiness.THROW:
		_holding_grenade = false
	_place_gear()


## Plays drawing (or slinging) its melee weapon, swapping it with the gun at the
## moment the hand is over the shoulder.
func _draw_or_stow(drawing: bool) -> void:
	var clip := StringName(("draw_%s" if drawing else "stow_%s") % _of_blade(&"guard", &"sword"))
	_act(clip)
	await _after(_moment(clip, &"swap"))
	if dead or down:
		return
	_drawn = drawing
	_place_gear()


## Puts every prop in its socket for how the figure stands now. The belt's
## slots go to the grenades first, then the medkits.
func _place_gear() -> void:
	for index in _guns.size():
		if _guns[index] != null:
			var in_hand := index == _held and not _drawn
			_put(_guns[index], ^"RightHand/RifleGrip" if in_hand else ^"Back/RifleSlot")
	for index in _swords.size():
		if _swords[index] != null:
			var in_hand := index == _held_sword and (not _armed or _drawn)
			_put(_swords[index], ^"RightHand/SwordGrip" if in_hand else _slot_of(index))
	for index in _shields.size():
		if _shields[index] != null:
			_put(_shields[index], ^"LeftHand/ShieldGrip" if index == 0 and _shield_out else ^"Back/ShieldSlot")
	var on_belt := 0
	for index in _grenades.size():
		var prop := _grenades[index]
		if index == 0 and _holding_grenade:
			_put(prop, ^"LeftHand/GrenadeGrip")
			prop.visible = true
			continue
		prop.visible = on_belt < BELT
		if on_belt < BELT:
			_put(prop, NodePath("Belt/Grenade%d" % (on_belt + 1)))
		on_belt += 1
	for index in _medkits.size():
		var prop := _medkits[index]
		if index == 0 and _holding_medkit:
			_put(prop, ^"LeftHand/GrenadeGrip")
			prop.basis = MEDKIT_IN_HAND
			prop.visible = true
			continue
		prop.visible = on_belt < BELT
		if on_belt < BELT:
			_put(prop, NodePath("Belt/Grenade%d" % (on_belt + 1)))
		on_belt += 1


## Where on its back the melee weapon at [param index] hangs.
func _slot_of(index: int) -> NodePath:
	var clip := _tree.get_animation(StringName("strike_%s" % _blade_holds[index]))
	return ^"Back/GreatSlot" if clip != null and clip.get_meta(&"stance", &"melee") == &"great" else ^"Back/SwordSlot"


func _put(prop: Node3D, socket: NodePath) -> void:
	var holder := _socket(socket)
	if holder == null:
		return
	if prop.get_parent() != holder:
		if prop.get_parent() != null:
			prop.get_parent().remove_child(prop)
		holder.add_child(prop)
	prop.transform = Transform3D.IDENTITY


func _socket(path: NodePath) -> Node3D:
	return _skeleton.get_node_or_null(path) as Node3D if _skeleton != null else null


## The props for [param items], in the same order, those of [param old] kept where they
## show the same item in the same place.
func _swap_props(old: Array[Node3D], items: Array[Item]) -> Array[Node3D]:
	var props: Array[Node3D] = []
	for index in maxi(old.size(), items.size()):
		var prop := _swap_prop(
			old[index] if index < old.size() else null, items[index] if index < items.size() else null)
		if index < items.size():
			props.append(prop)
	return props


## [param old], the prop shown for an item, replaced by one for [param item],
## or kept if it already shows it.
func _swap_prop(old: Node3D, item: Item) -> Node3D:
	if old != null and item != null and old.get_meta(&"item", null) == item:
		return old
	if old != null:
		old.queue_free()
	return _make_prop(item)


## A prop showing [param item], its voxel models drawn as such
## ([method VoxelModel.take_over_all]), so blood can recolour them.
func _make_prop(item: Item) -> Node3D:
	if item == null or item.model == null:
		return null
	var prop := item.model.instantiate() as Node3D
	if prop == null:
		return null
	prop.set_meta(&"item", item)
	VoxelModel.take_over_all(prop)
	return prop


## The stance the hands are in for the base poses: a gun carrier with its melee weapon out
## holds it as one without a gun does.
func _hands() -> StringName:
	return _blade_stance() if _drawn else _stance


## Whether it is down on one knee to whoever it attends to ([method attend]).
func _is_kneeling() -> bool:
	return _kneeling and _aim_point != null and readiness == Readiness.NONE


func _base_pose() -> StringName:
	if down:
		return StringName("down_%s" % _down_with)
	var hands := _hands()
	match readiness:
		Readiness.CHEER:
			return StringName("cheer_%s" % hands)
		Readiness.AIM:
			if _armed:
				return StringName("aim_%s" % _stance)
		Readiness.MELEE:
			return StringName("ready_%s" % _of_blade(&"guard", &"sword"))
		Readiness.THROW:
			return StringName("ready_throw_%s" % hands)
	if _is_kneeling():
		return StringName("crouch_%s" % hands)
	# Leaning out comes before hunkering down: it shows where a shot that sees
	# it only there is aimed, which the cover would hide it from ducked down.
	if leaning != 0:
		return _lean_pose(leaning, _lean_cover)
	if hunkered:
		return StringName("hunker_%s" % hands)
	if shield_raised and _shield_out:
		return StringName(("guard_low_%s" if cover == LineOfSight.Cover.LOW else "guard_%s") % hands)
	if overwatching and _armed and not _drawn:
		match cover:
			LineOfSight.Cover.LOW:
				return StringName("overwatch_crouch_%s" % hands)
			LineOfSight.Cover.HIGH:
				return StringName("wall_%s" % hands)
			_:
				return StringName("overwatch_%s" % hands)
	match cover:
		LineOfSight.Cover.LOW:
			return StringName("crouch_%s" % hands)
		LineOfSight.Cover.HIGH:
			return StringName("wall_%s" % hands)
	return StringName("stand_%s" % hands)


## The pose of a lean out to [param side] of [param held] cover, for the hands
## as they are: standing at the end of high cover, on one knee at the end of
## low.
func _lean_pose(side: int, held: LineOfSight.Cover) -> StringName:
	return StringName("%s_lean_%s_%s" % [
		"crouch" if held == LineOfSight.Cover.LOW else "wall", "left" if side > 0 else "right", _hands(),
	])


## Stands it back behind its cover, there and then.
func _stop_leaning() -> void:
	leaning = 0
	_drawing_back = false


func _update_tree(delta: float) -> void:
	var base := _base_pose()
	if base != _base:
		_base = base
		_tree.set(&"parameters/stance/transition_request", String(base))
	var run := StringName("run_%s" % _hands())
	if run != _run:
		_run = run
		_tree.set(&"parameters/run/transition_request", String(run))
	# Which way it runs, in its own space (+y forward): forward, unless it
	# keeps facing its target as it steps, when it may go back or to a side.
	var heading := Vector2(0.0, 1.0)
	if _strafe and _speed > MOVING_SPEED:
		var local := global_basis.orthonormalized().inverse() * _velocity
		heading = Vector2(local.x, local.z).normalized()
	if _armed:
		_tree.set(StringName("parameters/run_%s/blend_position" % _stance), heading)
	_tree.set(&"parameters/run_scale/scale", _speed / _run_speed)
	_tree.set(&"parameters/move/blend_amount", _blends[&"move"])
	_tree.set(&"parameters/air/blend_amount", _blends[&"air"])

	if _aim != null:
		var aiming := readiness in [Readiness.AIM, Readiness.MELEE, Readiness.THROW] and _aim_point != null
		var target_weight := 1.0 if aiming and readiness == Readiness.AIM else 0.0
		_aim.set(&"aim_weight", move_toward(float(_aim.get(&"aim_weight")), target_weight, delta / RAISE_SECONDS))
		if aiming:
			var toward: Vector3 = (_aim_point as Vector3) - (global_position + Vector3.UP * 1.25)
			_aim.set(&"aim_pitch", atan2(toward.y, Vector2(toward.x, toward.z).length()))
		var look: Variant = _aim_point if aiming else _watch_point
		if aiming and readiness == Readiness.MELEE:
			look = (_aim_point as Vector3) + Vector3.UP * FACE_HEIGHT
		# Leaning out, it has its eyes on whoever it leans out to look at.
		# Hunkered down with nothing to attend to, it keeps its head down, as
		# the pose bows it, rather than watching its foe: lifted toward a foe
		# the head would rise over its cover and into it.
		var ducked := String(_base).begins_with("hunker_") and _aim_point == null
		var look_weight := 0.0 if look == null or ducked else (1.0 if aiming or leaning != 0 else 0.6)
		if look != null:
			_aim.set(&"look_point", look)
		_aim.set(&"look_weight", move_toward(float(_aim.get(&"look_weight")), look_weight, delta * 3.0))


## Goes a frame of the way it is to step, and returns whether it had any to go.
func _take_step(delta: float) -> bool:
	if not is_stepping():
		return false
	var to := _step_to
	if _stepped.cross(_step_to).length_squared() > 1e-6:
		to = Vector3.ZERO
	_stepped = _stepped.move_toward(to, delta / STEP_OUT_SECONDS)
	return true


## Where it stands, its feet on the floor: where the unit does, and as far from there as it
## has stepped out, less any hop it is lifted by.
func _ground() -> Vector3:
	var unit := get_parent() as Node3D
	return unit.global_position + _stepped if unit != null else global_position


## How far above the straight walk the body is lifted on the step it is
## taking, hopping up or down a level (x), and how far into the tucked hop pose
## it is (y).
func _hop(now: Vector3) -> Vector2:
	while _walk_index < _walk.size():
		var from := _walk_from if _walk_index == 0 else _walk[_walk_index - 1]
		var to := _walk[_walk_index]
		var span := Vector2(to.x - from.x, to.z - from.z)
		var along := 1.0
		if span.length_squared() > 1e-6:
			along = clampf(Vector2(now.x - from.x, now.z - from.z).dot(span) / span.length_squared(), 0.0, 1.0)
		var rise := to.y - from.y
		var vault := _vaults[_walk_index] if _walk_index < _vaults.size() else 0.0
		if along >= 0.999 and _walk_index < _walk.size() - 1:
			_walk_index += 1
			if (rise < -0.01 or vault > 0.0) and not _strafe and _reacting <= 0.0:
				_react(&"touch_down")
			continue
		if absf(rise) < 0.01 and vault > 0.0:
			# Over a fence a level high: up and over its top in the middle of the
			# step, as a climb up a level, and down the far side.
			return Vector2(along * (1.0 - along) * 4.0 * (vault + HOP_UP), sin(PI * along))
		if absf(rise) < 0.01:
			return Vector2.ZERO
		# Up, it rises early and clears the edge; down, it stays up and drops
		# late. Either way the lift is nothing at the ends of the step.
		var arc := along * (1.0 - along)
		var lift := arc * (rise + 4.0 * HOP_UP if rise > 0.0 else 4.0 * HOP_DOWN - rise)
		return Vector2(lift, sin(PI * along))
	return Vector2.ZERO


func _blend(parameter: StringName, target: float, delta: float) -> void:
	var rate := STOP_RATE if parameter == &"move" and target < _blends[parameter] else BLEND_RATE
	_blends[parameter] = move_toward(_blends[parameter], target, delta * rate)


func _act(clip: StringName) -> void:
	var animation := _tree.get_animation(clip)
	_acting = animation.length if animation != null else 0.0
	_act_name = clip
	# What it was still recovering from of its own going about would only spoil it.
	if _reacting > 0.0 and _reaction in [&"pull_up", &"pull_up_low", &"touch_down"]:
		_tree.set(&"parameters/react/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
		_reacting = 0.0
	_tree.set(&"parameters/act_pick/transition_request", String(clip))
	_tree.set(&"parameters/act/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


## Plays [param clip] over the arms and head alone ([code]upper[/code] in the
## tree), counting as acting until it ends, as [method _act] does.
func _act_upper(clip: StringName) -> void:
	var animation := _tree.get_animation(clip)
	_acting = animation.length if animation != null else 0.0
	_act_name = clip
	_tree.set(&"parameters/upper_pick/transition_request", String(clip))
	_tree.set(&"parameters/upper/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	_with_body(clip)


## Plays [param clip] over the left arm alone ([code]left[/code] in the
## tree), counting as acting until it ends, as [method _act] does.
func _act_left(clip: StringName) -> void:
	var animation := _tree.get_animation(clip)
	_acting = animation.length if animation != null else 0.0
	_act_name = clip
	_tree.set(&"parameters/left_pick/transition_request", String(clip))
	_tree.set(&"parameters/left/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	_with_body(clip)


## Has its back go with [param clip], which its arms are about ([code]body[/code] in the tree), but hunkered down or up
## against a wall, where there is no room for it.
func _with_body(clip: StringName) -> void:
	var body := StringName("body_%s" % clip)
	var pose := String(_base_pose())
	if not _tree.has_animation(body) or pose.begins_with("hunker_") or pose.begins_with("wall_"):
		_tree.set(&"parameters/body/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
		return
	_tree.set(&"parameters/body_pick/transition_request", String(body))
	_tree.set(&"parameters/body/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


## [param clip], a reaction whose feet are kept where somebody standing has them, or the same from the waist up alone
## for a figure whose feet are anywhere else, on one knee, braced to shoot or on its way somewhere: its legs would be
## bent wrong by it. A hit on a raised shield is one of somebody standing guard.
func _standing_or_low(clip: StringName) -> StringName:
	var standing := "guard_" if clip == &"block" else "stand_"
	var pose := String(_base_pose()).replace("guard_low", "low")
	return clip if pose.begins_with(standing) and _walk.is_empty() else StringName("%s_low" % clip)


## Pulls up from a run it has just ended, unless it is about something else already.
func _pull_up() -> void:
	if _running >= PULLS_UP_FROM and _reacting <= 0.0 and _acting <= 0.0 and readiness == Readiness.NONE:
		_react(_standing_or_low(&"pull_up"))


func _react(clip: StringName) -> void:
	if dead or down or is_rising():
		return
	var animation := _tree.get_animation(clip)
	_reacting = animation.length if animation != null else 0.0
	_reaction = clip
	_tree.set(&"parameters/react_pick/transition_request", String(clip))
	_tree.set(&"parameters/react/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func _length(clip: StringName) -> float:
	var animation := _tree.get_animation(clip)
	return animation.length if animation != null else 0.0


## The time of [param marker] in [param clip], from the metadata the bake
## left on it.
func _moment(clip: StringName, marker: StringName) -> float:
	var animation := _tree.get_animation(clip)
	return animation.get_meta(marker, 0.0) if animation != null else 0.0


func _after(seconds: float) -> void:
	if seconds > 0.0:
		await get_tree().create_timer(seconds, false).timeout


func _is_facing() -> bool:
	return absf(angle_difference(rotation.y, _yaw_target)) <= deg_to_rad(FACING_TOLERANCE)


## Waits until it has turned to face what it is turning to, and at least
## [param seconds] have passed, giving up after [constant TURN_TIMEOUT]. Time
## the game spends paused does not count: nothing turns meanwhile.
func _turned(seconds: float) -> void:
	var waited := 0.0
	while not dead and (waited < seconds or not _is_facing()) and waited < maxf(seconds, TURN_TIMEOUT):
		await get_tree().process_frame
		if not get_tree().paused:
			waited += get_process_delta_time()
