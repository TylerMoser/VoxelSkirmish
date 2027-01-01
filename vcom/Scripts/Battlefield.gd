## The root of the battle's scene (Scenes/Battle.tscn), which has everything a battle needs
## but its ground. As it opens, before any of its nodes is ready, it lays that out from the
## plot and parcels the battle was given ([BattleLayout], Docs/PLOTS.md): its level's pieces,
## the heights its buildings are cut away from, and a [SquadStart] for everywhere anyone starts.
##
## A map painted whole, as Scenes/TestMap.tscn is, is this scene with its level given to it: it
## has nothing to lay, and is left as it is.
class_name Battlefield
extends Node3D

## What the next battle to open is laid out as, taken as it opens: what its server rolled,
## or a probe wants. Left null, it rolls its own, on the global generator, so a fight seeded
## by a probe comes out the same.
static var next: BattleLayout

@export var level_path: NodePath = ^"Level"
@export var starts_path: NodePath = ^"SquadStarts"

## What it was laid out as, or null for a map painted whole.
var layout: BattleLayout


# The nodes under it enter the tree after it does and are ready before it is: this is the one
# moment the level can be given its pieces and be built once, with them.
func _enter_tree() -> void:
	var given := next
	next = null
	var level := get_node_or_null(level_path) as VoxelLevel
	if level == null:
		push_error("Battlefield: no VoxelLevel at '%s'." % level_path)
		return
	if level.data != null:
		return
	if given == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = randi()
		given = BattleLayout.roll(rng)
	layout = given
	var ground := layout.lay()
	level.library = ground.library
	level.cutaway_heights = ground.heights
	level.data = ground.level
	var starts := get_node_or_null(starts_path)
	if starts == null:
		push_error("Battlefield: nowhere for the squads' starts at '%s'." % starts_path)
		return
	for side in ground.starts.size():
		for at in ground.starts[side]:
			var start := SquadStart.new()
			start.side = side
			start.position = at
			starts.add_child(start)
