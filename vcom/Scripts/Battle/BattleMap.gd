## What a battle needs of a combat map, read out of its scene or laid out from a plot and
## its parcels ([method from_layout]): the level, where
## each side starts and the units the map places itself. A [Battle] is fought on
## this and never touches the scene, which only a player's game shows.
##
## A side's starts are the [SquadStart]s marked with it ([member SquadStart.side]).
## Units the scene places are the squad's or the enemies', by their group, and
## each is known by its path from the scene's root, so every player's game finds
## the same one.
class_name BattleMap
extends RefCounted

const PLAYERS := &"players"
const ENEMIES := &"enemies"
## The scene a battle laid out from a plot and parcels is shown in ([Battlefield]).
const LAID_OUT := "res://Scenes/Battle.tscn"

## The scene's path, for a player's game to open the same one.
var path := ""
## The plot and parcels it was laid out from ([method BattleLayout.facts]): empty for a map painted whole.
var layout := PackedInt32Array()
var level: LevelData
var library: PieceLibrary
var frame := Transform3D.IDENTITY
## For each side that has any, where its units start, in order, in the world.
var starts: Array[PackedVector3Array] = []
## The units the scene places, ready to fight, the squad's before the enemies'.
var placed_players: Array[Combatant] = []
var placed_enemies: Array[Combatant] = []


## Reads the map at [param scene_path]. Null, saying why, if it is not one. It is
## made for the moment only, and never enters a tree.
static func from_scene(scene_path: String) -> BattleMap:
	var scene: PackedScene = load(scene_path) as PackedScene if ResourceLoader.exists(scene_path) else null
	var root: Node = scene.instantiate() if scene != null else null
	if root == null:
		push_error("BattleMap: no scene at '%s'." % scene_path)
		return null
	var map := from_tree(root)
	map.path = scene_path
	root.free()
	return map if map.level != null else null


## The map [param laid] out from a plot and its parcels, as the scene that shows it lays it out for itself.
static func from_layout(laid: BattleLayout) -> BattleMap:
	var ground := laid.lay()
	var map := BattleMap.new()
	map.path = LAID_OUT
	map.layout = laid.facts()
	map.level = ground.level
	map.library = ground.library
	map.starts = ground.starts
	return map


## Reads the map under [param root], whether it is in a tree or not.
static func from_tree(root: Node) -> BattleMap:
	var map := BattleMap.new()
	map.path = root.scene_file_path
	if root is Battlefield and root.layout != null:
		map.layout = root.layout.facts()
	map._read(root, root)
	if map.level == null:
		push_error("BattleMap: '%s' has no level to fight on." % root.name)
	return map


## The board to fight on. [param rules] and [param volume] are the server's own to
## wear; left out, they are built fresh from the level.
func make_board(volume: VoxelVolume = null) -> Board:
	if volume == null:
		return Board.of_level(level, library, frame)
	return Board.new(level, library, LevelRules.new(level, library), volume, frame)


func _read(node: Node, root: Node) -> void:
	if node is VoxelLevel and not node.scenery and node.data != null and level == null:
		level = node.data
		library = node.library
		frame = _frame_of(node, root)
	elif node is SquadStart:
		while starts.size() <= node.side:
			starts.append(PackedVector3Array())
		starts[node.side].append(_frame_of(node, root).origin)
	elif node is Unit:
		var unit := Combatant.placed(node, String(root.get_path_to(node)), _frame_of(node, root).origin)
		if node.is_in_group(PLAYERS):
			placed_players.append(unit)
		elif node.is_in_group(ENEMIES):
			placed_enemies.append(unit)
		# Nothing of a unit's own is the map's.
		return
	for child in node.get_children():
		_read(child, root)


## Where [param node] stands in the world, worked out by hand as a node outside
## a tree has no global transform.
static func _frame_of(node: Node3D, root: Node) -> Transform3D:
	var at := node.transform
	var above := node.get_parent()
	while above != null and node != root:
		if above is Node3D:
			at = above.transform * at
		if above == root:
			break
		above = above.get_parent()
	return at
