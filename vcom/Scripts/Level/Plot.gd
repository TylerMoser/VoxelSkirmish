@tool
## The root of a plot's scene: the ground a battle is fought on less its parcels
## (Docs/PLOTS.md). Its [code]Level[/code], painted in the level editor, has the corridors,
## what stands in them and the ring of trees round them all; its [SquadStart]s are where
## the two sides start, which only a plot has; and its [ParcelSlot]s are the gaps that
## every battle fills with [Parcel]s, drawn afresh ([BattleLayout]).
##
## Nothing of the scene goes into a battle but what [method read] finds. In the editor
## [b]Show Random Parcels[/b], in the inspector, fills the slots as a battle would, to look at:
## nothing of it is saved.
class_name Plot
extends Node3D

const LEVEL := ^"Level"

@export_tool_button("Show Random Parcels") var _show_button := show_random_parcels
@export_tool_button("Hide Parcels") var _hide_button := hide_parcels

var _shown: VoxelLevel


## A slot for a parcel: the cell its least corner is, and how many cells it covers along x
## and z.
class Slot:
	var cell := Vector3i.ZERO
	var size := Vector2i.ZERO


## What a battle needs of a plot.
class Plan:
	var name := ""
	var level: LevelData
	var library: PieceLibrary
	var heights := PackedInt32Array()
	## For each side, where its units start, in order, in the world.
	var starts: Array[PackedVector3Array] = []
	var slots: Array[Slot] = []


## Fills the slots with parcels drawn at random from the map set, to see how they look: in
## the editor only, and never saved.
func show_random_parcels() -> void:
	hide_parcels()
	var plan := plan_of(self)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	if plan == null:
		return
	# Read afresh, as they are painted now.
	var ground := BattleLayout.fill(plan, MapSet.current().parcel_plans(true), rng)
	_shown = VoxelLevel.new()
	_shown.library = plan.library
	_shown.data = ground
	add_child(_shown, false, INTERNAL_MODE_BACK)


func hide_parcels() -> void:
	if _shown != null:
		_shown.queue_free()
		_shown = null


## The plot in [param scene], or null, saying why, if it is not one. It is made for the
## moment only, and never enters a tree.
static func read(scene: PackedScene) -> Plan:
	var root := scene.instantiate() if scene != null else null
	var plan := plan_of(root as Plot) if root is Plot else null
	if plan == null:
		push_error("Plot: '%s' is no plot with a level painted." % (scene.resource_path if scene != null else ""))
	if root != null:
		root.free()
	return plan


## What [param plot] has for a battle, whether it is in a tree or not; null with no level.
static func plan_of(plot: Plot) -> Plan:
	var level := plot.get_node_or_null(LEVEL) as VoxelLevel
	if level == null or level.data == null or level.library == null:
		return null
	var plan := Plan.new()
	plan.name = plot.name
	plan.level = level.data
	plan.library = level.library
	plan.heights = level.cutaway_heights.duplicate()
	plot._read(plot, Transform3D.IDENTITY, plan)
	return plan


## Adds the starts and slots under [param node], which stands at [param above] in the
## plot, to [param plan], in the order they come in the scene.
func _read(node: Node, above: Transform3D, plan: Plan) -> void:
	for child in node.get_children():
		var at := above * (child as Node3D).transform if child is Node3D else above
		if child is SquadStart:
			var start := child as SquadStart
			while plan.starts.size() <= start.side:
				plan.starts.append(PackedVector3Array())
			plan.starts[start.side].append(at.origin)
		elif child is ParcelSlot:
			var slot := Slot.new()
			slot.cell = Vector3i(at.origin.round())
			slot.size = (child as ParcelSlot).size
			plan.slots.append(slot)
		_read(child, at, plan)
