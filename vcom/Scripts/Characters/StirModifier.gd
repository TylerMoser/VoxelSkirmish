## Has what is alive on a figure by itself stir while the game runs, whatever the figure is doing: the Chosen's
## eyestalk and the ends of the tentacle that is his hand writhe, and his claw opens and snaps shut now and then. A
## [SkeletonModifier3D], so it turns each bone from the pose the animations leave it in and never builds
## up. [code]BakeCharacter.gd[/code] adds one to a model whose layout says anything of it does
## ([code]"writhes"[/code] and [code]"snaps"[/code] in [code]VoxelRig.gd[/code]).
##
## Only for show, as the whole figure is.
extends SkeletonModifier3D

## How fast what writhes goes about each axis, in radians a second: a slow sway, and a quicker one over it, none
## of them in step with another.
const SLOW := Vector3(1.3, 1.13, 0.97)
const QUICK := Vector3(2.9, 3.3, 3.7)
## How much of the way the quicker one is.
const QUICKER := 0.35
## How long it is from one snap to the next, in seconds: the least, and how much more it may be.
const WAITS := 2.6
const WAITS_MORE := 3.4
## A snap, in seconds: how long it takes to open, stands open and takes to shut.
const OPENS := 0.55
const HOLDS := 0.35
const SHUTS := 0.09

## Each bone that writhes, and the furthest it goes either way about each axis, in degrees.
@export var writhes := {}
## Each bone that snaps, and how it is turned as it stands open, in degrees about each axis.
@export var snaps := {}

## Seconds it has been stirring, from a start of its own, so that no two figures stir together.
var _time := 0.0
## Seconds it is into its snap, below zero while it waits for the next: one clock for every bone that snaps, or the
## two halves of a claw would open apart.
var _snapping := 0.0
## Its own, so nothing the rules roll is ever touched by it.
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.randomize()
	_time = _random.randf() * 100.0
	_snapping = -_random.randf() * (WAITS + WAITS_MORE)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	_time += delta
	var at := _time
	for each: StringName in writhes:
		var bone := skeleton.find_bone(each)
		if bone < 0:
			continue
		at += 17.0
		var sway := Vector3(_sway(at, 0), _sway(at + 5.0, 1), _sway(at + 11.0, 2))
		_turn(skeleton, bone, Basis.from_euler(sway * (writhes[each] as Vector3) * deg_to_rad(1.0)))
	_snapping += delta
	if _snapping > OPENS + HOLDS + SHUTS:
		_snapping = -WAITS - _random.randf() * WAITS_MORE
	for each: StringName in snaps:
		var bone := skeleton.find_bone(each)
		if bone >= 0:
			_turn(skeleton, bone, Basis.from_euler((snaps[each] as Vector3) * deg_to_rad(_open(_snapping))))


## How far it has swayed at [param time], -1 to 1, [param way] being which axis about.
static func _sway(time: float, way: int) -> float:
	return sin(time * SLOW[way]) * (1.0 - QUICKER) + sin(time * QUICK[way]) * QUICKER


## How far open it is [param into] a snap, 0 to 1: opening slowly, shut at once.
static func _open(into: float) -> float:
	if into < OPENS:
		return smoothstep(0.0, OPENS, into)
	return clampf(1.0 - (into - OPENS - HOLDS) / SHUTS, 0.0, 1.0)


static func _turn(skeleton: Skeleton3D, bone: int, by: Basis) -> void:
	skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone) * by.get_rotation_quaternion())
