@tool
## The root of a parcel's scene: a small piece of map, painted in the level editor, that
## battles lay in the [ParcelSlot]s of a [Plot] (Docs/PLOTS.md). Its [code]Level[/code] is
## all there is to it: its ground, which a plot leaves empty under it, and everything on
## that, from cell (0, 0, 0) on, [member size] cells along x and z.
##
## It is laid as it is painted, turned half round, or flipped either way, so nothing in it
## may count on which side of it is which: every side has to let units in.
##
## Nothing of the scene goes into a battle but what [method read] finds. In the editor the
## edge of its ground is drawn.
class_name Parcel
extends Node3D

const LEVEL := ^"Level"
const COLOR := Color(0.4, 0.85, 1.0)

## How many cells it covers, along x and along z: as many as the slots it goes in.
@export var size := Vector2i(13, 10):
	set(value):
		size = value
		if is_node_ready() and Engine.is_editor_hint():
			_show_edge()

var _drawn: Node3D


## What a battle needs of a parcel.
class Plan:
	var name := ""
	var level: LevelData
	var library: PieceLibrary
	## The heights of its buildings' floors ([member VoxelLevel.cutaway_heights]).
	var heights := PackedInt32Array()
	var size := Vector2i.ZERO


func _ready() -> void:
	if Engine.is_editor_hint():
		_show_edge()


func _show_edge() -> void:
	if _drawn != null:
		_drawn.queue_free()
	_drawn = ParcelSlot.outline(size, COLOR, "")
	add_child(_drawn, false, INTERNAL_MODE_BACK)


## The parcel in [param scene], or null, saying why, if it is not one. It is made for the
## moment only, and never enters a tree.
static func read(scene: PackedScene) -> Plan:
	var root := scene.instantiate() if scene != null else null
	var parcel := root as Parcel
	var level := parcel.get_node_or_null(LEVEL) as VoxelLevel if parcel != null else null
	var plan: Plan = null
	if level == null or level.data == null or level.library == null:
		push_error("Parcel: '%s' is no parcel with a level painted." % (scene.resource_path if scene != null else ""))
	else:
		plan = Plan.new()
		plan.name = parcel.name
		plan.level = level.data
		plan.library = level.library
		plan.heights = level.cutaway_heights.duplicate()
		plan.size = parcel.size
	if root != null:
		root.free()
	return plan
