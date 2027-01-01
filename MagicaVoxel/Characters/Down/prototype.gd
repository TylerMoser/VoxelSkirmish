## Films the options for characters going down (death.md, section 6) on the game's own map, with its own
## figures, light, blood and debris, but none of its rules: each is hit, goes down, lies there, is brought
## back up whole, goes down again, and dies where it lies. Changes nothing in the game.
##
## Run from vcom/ (make.py does it for every option):
##   godot --path . --fixed-fps 30 --write-movie x.avi --script <this file> -- <option 1-4> <game|close> [pictures folder]
extends SceneTree

const GONE := ["PlayerSquad", "ActionController", "TurnManager", "Reactions", "Postures", "Coins", "Cutaway",
	"CameraDirector", "Lamps", "BattleSound", "FogOfWar", "HUD", "TileHighlights"]
const Rig := preload("res://Scripts/Characters/VoxelRig.gd")
## When each thing happens, in seconds.
const HIT := 1.0
const UP := 4.6
const CHUNKS_FIRST := 0.3
const HIT_AGAIN := 7.6
const DEATH := 9.9
const END := 12.6
## How long after the first figure the second does everything.
const LATER := 0.55

var here: String = (get_script() as Script).resource_path.get_base_dir()
var Motion = load(here + "/down_motion.gd")
var Body = load(here + "/downed_body.gd")

var which := 1
var view := "game"
var pictures := ""
var map: Node
var actors: Array = []
var clock := 0.0
var _shots: Dictionary = {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	which = int(args[0])
	view = args[1]
	pictures = args[2] if args.size() > 2 else ""
	seed(7)
	TimeOfDay.forced = TimeOfDay.Period.DAY
	map = (load("res://Scenes/TestMap.tscn") as PackedScene).instantiate()
	for gone: String in GONE:
		var node := map.get_node_or_null(NodePath(gone))
		if node != null:
			map.remove_child(node)
			node.free()
	for node in map.get_node(^"Units").get_children():
		node.free()
	var rig := map.get_node(^"CameraRig")
	rig.set_process(false)
	rig.set_process_unhandled_input(false)
	rig.set("edge_pan_enabled", false)
	var level = map.get_node(^"Level")
	var data: LevelData = level.data.duplicate(true)
	for cell: Vector3i in [Vector3i(20, 1, -32), Vector3i(24, 1, -33)]:
		data.add(&"BrightCrate1", LevelData.centre_slot(cell), 0)
	level.data = data
	_stand_at(Vector3i(21, 1, -32), "res://Scenes/Character_Bigger.tscn", Color(0.2, 0.45, 0.9), "gun", 0.0)
	_stand_at(Vector3i(24, 1, -32), "res://Scenes/DwarfGuardian.tscn", Color.WHITE, "blade", LATER)
	root.add_child(map)
	await process_frame
	await process_frame
	var none: Array[Item] = []
	var gun: Array[Item] = [load("res://Resources/Rifle.tres")]
	var hammer: Array[Item] = [load("res://Resources/Items/Warhammer.tres")]
	var shield: Array[Item] = [load("res://Resources/Items/TowerShield.tres")]
	for actor: Dictionary in actors:
		var unit: Unit = actor.unit
		unit.global_position = map.get_node(^"CombatGrid").tile_position(actor.tile)
		var model: CharacterModel = unit.model
		if actor.weapon == "gun":
			model.paint(actor.color)
			model.equip(gun, none, none)
		else:
			model.equip(none, hammer, none, none, shield)
		var bones := Rig.new()
		bones.load_vox(model.voxel_model, Rig.LAYOUTS[model.voxel_model])
		actor.moves = Motion.new(bones)
		actor.moves.read_guns()
		actor.body = Body.new(model, map.get_node(^"TerrainDestruction"), map.get_node(^"Blood"), actor.moves, 11 + actors.find(actor))
		map.add_child(actor.body)
	_place_camera()
	map.get_node(^"Level").ensure_collision(AABB(Vector3(14, 0, -40), Vector3(16, 4, 16)))
	for warm in 12:
		await process_frame
	while clock < END:
		await process_frame
		var delta := 1.0 / 30.0
		clock += delta
		for actor: Dictionary in actors:
			_play(actor, clock - float(actor.later), delta)
		await _picture()
	quit()


func _stand_at(tile: Vector3i, figure: String, color: Color, weapon: String, later: float) -> void:
	var unit: Node = (load("res://Scenes/SquadUnit.tscn") as PackedScene).instantiate()
	var old := unit.get_node(^"Model")
	if old.scene_file_path != figure:
		unit.remove_child(old)
		old.free()
		var fresh: Node = (load(figure) as PackedScene).instantiate()
		fresh.name = &"Model"
		unit.add_child(fresh)
	map.get_node(^"Units").add_child(unit)
	actors.append({"unit": unit, "tile": tile, "color": color, "weapon": weapon, "later": later, "did": {}, "state": "up", "since": 0.0})


func _place_camera() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	var middle := (actors[0].unit.global_position + actors[1].unit.global_position) * 0.5 as Vector3
	var yaw := deg_to_rad(18.0)
	var pitch := deg_to_rad(55.0 if view == "game" else 24.0)
	var far := 8.6 if view == "game" else 6.0
	camera.fov = 40.0
	var look := middle + Vector3.UP * (0.45 if view == "game" else 0.6)
	var back := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	camera.look_at_from_position(look + back * far, look)
	camera.make_current()


func _once(actor: Dictionary, what: String, time: float, at: float) -> bool:
	if time < at or actor.did.has(what):
		return false
	actor.did[what] = true
	return true


func _play(actor: Dictionary, time: float, delta: float) -> void:
	var moves = actor.moves
	var body = actor.body
	var unit: Unit = actor.unit
	var skeleton: Skeleton3D = unit.model.get_node(^"Skeleton3D")
	if _once(actor, "hit", time, HIT):
		_hit(actor)
	if _once(actor, "land", time, HIT + Motion.LANDS[which]) or _once(actor, "land again", time, HIT_AGAIN + Motion.LANDS[which]):
		Sounds.play_at(&"body_fall", unit.global_position)
	if _once(actor, "up", time, UP):
		body.call_back()
		actor.state = "called"
		actor.since = 0.0
	if _once(actor, "again", time, HIT_AGAIN):
		_hit(actor)
	if _once(actor, "death", time, DEATH):
		Sounds.play_at(StringName(Sounds.voice_of(unit.display_name) + "_death"), unit.global_position)
		Sounds.play_at(&"body_fall", unit.global_position)
		body.shatter(unit.global_position + Vector3(0.4, 1.0, 3.0))
		actor.state = "dead"
	actor.since += delta
	match actor.state:
		"down":
			moves.show(moves.fall(which, actor.weapon, actor.start, actor.since), skeleton)
			unit.model.rotation.y = actor.facing + actor.turn * smoothstep(0.05, Motion.LANDS[which] + 0.1, actor.since)
		"called":
			if actor.since > CHUNKS_FIRST:
				moves.show(moves.rise(which, actor.weapon, actor.start, actor.since - CHUNKS_FIRST), skeleton)
				unit.model.rotation.y = actor.facing + actor.turn * (1.0 - smoothstep(0.1, Motion.RISE_FOR, actor.since - CHUNKS_FIRST))
			body.fly_back(delta)
			if actor.since - CHUNKS_FIRST > Motion.RISE_FOR + 0.1:
				actor.state = "up"
				_let_go(actor)


## Shot from in front: the blood, the chunks, and the fall begun.
func _hit(actor: Dictionary) -> void:
	var unit: Unit = actor.unit
	var model: CharacterModel = unit.model
	var from: Vector3 = unit.global_position + Vector3(1.6, 1.5, 9.0)
	actor.start = actor.moves.from_skeleton(model.get_node(^"Skeleton3D"))
	model.set_process(false)
	var grid := map.get_node(^"CombatGrid")
	actor.facing = model.rotation.y
	actor.turn = actor.moves.clear_turn(which, actor.weapon, actor.facing, func(off: Vector2i) -> bool:
		return grid.is_solid(actor.tile + Vector3i(off.x, 0, off.y)))
	(model.get_node(^"AnimationTree") as AnimationTree).active = false
	for node in model.get_node(^"Skeleton3D").get_children():
		if node is SkeletonModifier3D:
			node.active = false
	if actor.weapon == "blade":
		model.set("_shield_out", false)
		model.call("_place_gear")
	var random := RandomNumberGenerator.new()
	random.seed = 5 if actor.did.has("again") else 3
	var wound: FigureVoxels.Hit = model.voxels().pick_wound(from, random)
	var at: Vector3 = wound.point if wound != null else unit.global_position + Vector3.UP
	var blood := map.get_node(^"Blood")
	blood._on_hurt(10, from, at, false, Vector3.ZERO, unit)
	blood._spray(at, at - from, 90, Vector2(1.5, 5.5), 0.75, model.voxels())
	actor.body.knock_off(from, at)
	blood._fallen.append([unit.global_position, 0.0])
	Sounds.play_at(&"rifle_shot", from)
	Sounds.play_at(&"body_hit", at)
	Sounds.play_at(StringName(Sounds.voice_of(unit.display_name) + "_hurt"), at)
	actor.state = "down"
	actor.since = 0.0


## Back to the game's own animations.
func _let_go(actor: Dictionary) -> void:
	var model: CharacterModel = actor.unit.model
	for node in model.get_node(^"Skeleton3D").get_children():
		if node is SkeletonModifier3D:
			node.active = true
	(model.get_node(^"AnimationTree") as AnimationTree).active = true
	model.set_process(true)
	if actor.weapon == "blade":
		model.set("_shield_out", true)
		model.call("_place_gear")


## Saves the moments the picture sheets show.
func _picture() -> void:
	if pictures.is_empty():
		return
	for moment: Array in [["standing", 0.9], ["hit", 1.2], ["falling", 1.75], ["down", 4.4], ["chunks back", 5.35], ["rising", 5.9], ["up", 7.4], ["shattering", 10.6], ["dead", 12.4]]:
		if clock >= moment[1] and not _shots.has(moment[0]):
			_shots[moment[0]] = true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%d_%s_%s.png" % [pictures, which, view, (moment[0] as String).replace(" ", "_")])
