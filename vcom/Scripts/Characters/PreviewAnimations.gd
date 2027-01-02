## Renders frames of the figure's animations to images, to look at a pose or
## a cycle without running the game: the way to check an animation after
## changing it and baking. Run from vcom/, in a window (a --headless run cannot
## render):
##
##   godot --path . --script res://Scripts/Characters/PreviewAnimations.gd --resolution 360x400 -- <clip> [<clip> ...]
##       [--frames 6] [--view three_quarter|side|right|front|back|top] [--out <folder>] [--scene <figure scene>]
##       [--over <base pose>] [--target]
##
## A clip that is a whole pose (a base pose, a run, an act, the hop and the
## fall) is shown exactly as baked, through the figure's [AnimationPlayer]. A
## reaction, which is a change added on to whatever the body is doing, is
## shown as the game plays it, through the figure's [AnimationTree], added on
## to a pose: the gun's aim for [code]fire_rifle[/code] and the like, standing for the rest,
## kneeling for one whose name ends in [code]_low[/code]. A
## clip played over the arms and head alone (the reload), or over the left arm
## alone (using a medkit, pointing somebody out), is shown through the tree too, its
## [code]body_[/code] clip with it, over the base pose
## [code]--over[/code] names ([code]stand_rifle[/code] unless told:
## [code]crouch_rifle[/code] or [code]hunker_rifle[/code] show it behind
## cover; another gun's clip wants that gun's pose, and [code]pump_shotgun[/code]
## [code]aim_shotgun[/code]). The figure holds what the clip's stance holds: the gun its
## name ends in (the rifle for the hop, the fall and the
## reactions), the melee weapon for a strike, a guard, a parry, a draw or a stow of its own, the
## shortsword for [code]melee[/code] ones and the greatsword for [code]great[/code] ones, a
## grenade in the left hand for throws, and for a medkit what the base pose's
## stance holds, with the medkit on the belt, in the left hand between the
## clip's [code]take[/code] and [code]stow[/code], or the [code]release[/code] of a toss. [code]--target[/code] stands another figure
## on the next tile, to see where a blow lands.
##
## A clip's frames are spread evenly over it, the last on its end for a clip
## played once. They are saved as [code]<clip>_NN.png[/code] in the out folder
## (default [code]user://animation_preview[/code]; the run prints where that is),
## and all of them together as [code]sheet.png[/code], a row per clip in the
## order given. Ground lines are one cell apart, so a stride or a lunge can be
## read off them.
##
## A script error does not end a --script run: Godot sits idle after it, so
## give the run a timeout when scripting it.
extends SceneTree

const HumanoidAnimations := preload("res://Scripts/Characters/HumanoidAnimations.gd")
const GUNS := {
	"rifle": "res://Resources/Rifle.tres",
	"pistol": "res://Resources/Items/Pistol.tres",
	"shotgun": "res://Resources/Items/Shotgun.tres",
	"sniper": "res://Resources/Items/SniperRifle.tres",
	"lmg": "res://Resources/Items/LightMachineGun.tres",
	"hmg": "res://Resources/Items/HeavyMachineGun.tres",
}
const BLADES := {
	"shortsword": "res://Resources/Items/Shortsword.tres",
	"longsword": "res://Resources/Items/Longsword.tres",
	"greatsword": "res://Resources/Items/Greatsword.tres",
	"handaxe": "res://Resources/Items/Handaxe.tres",
	"battle_axe": "res://Resources/Items/BattleAxe.tres",
	"great_axe": "res://Resources/Items/GreatAxe.tres",
	"light_hammer": "res://Resources/Items/LightHammer.tres",
	"warhammer": "res://Resources/Items/Warhammer.tres",
	"great_hammer": "res://Resources/Items/GreatHammer.tres",
}
const GRENADE := preload("res://Resources/Items/FragGrenade.tres")
const MEDKIT := preload("res://Resources/Items/Medkit.tres")
const SHIELDS := {
	"steel": "res://Resources/Items/SteelShield.tres",
	"tower": "res://Resources/Items/TowerShield.tres",
}

const DEFAULT_SCENE := "res://Scenes/Character_Bigger.tscn"
const DEFAULT_OUT := "user://animation_preview"
## Seconds the tree is run in a pose before a clip's frames are taken, so the
## cross-fade into it is over.
const SETTLE := 0.6
## Where the camera looks from for each view, and at.
const VIEWS := {
	"three_quarter": Vector3(3.0, 1.9, 3.4),
	"side": Vector3(4.6, 0.95, 0.2),
	"right": Vector3(-4.2, 1.6, -1.6),
	"front": Vector3(0.0, 1.0, 4.6),
	"back": Vector3(0.0, 1.4, -4.6),
	"top": Vector3(0.01, 5.0, 0.0),
}
const LOOK_AT := Vector3(0.0, 0.8, 0.0)

var _model: Node3D
var _tree: AnimationTree
## The base pose an arms-and-head or left-arm clip is shown over.
var _over := "stand_rifle"
## The shield it has, "steel" or "tower", or none.
var _shield := ""
## How far into the reaction, arms-and-head or left-arm clip the tree has been run.
var _upper_time := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var clips: Array[String] = []
	var frames := 6
	var view := "three_quarter"
	var out := DEFAULT_OUT
	var scene_path := DEFAULT_SCENE
	var target := false
	var index := 0
	while index < args.size():
		match args[index]:
			"--frames":
				index += 1
				frames = maxi(int(args[index]), 1)
			"--view":
				index += 1
				view = args[index]
			"--out":
				index += 1
				out = args[index]
			"--scene":
				index += 1
				scene_path = args[index]
			"--over":
				index += 1
				_over = args[index]
			"--target":
				target = true
			"--shield":
				index += 1
				_shield = args[index]
			_:
				clips.append(args[index])
		index += 1
	if clips.is_empty():
		push_error("PreviewAnimations: name at least one clip, e.g. -- stand_rifle run_rifle.")
		quit(1)
		return
	if not VIEWS.has(view):
		push_error("PreviewAnimations: no view '%s'; use one of %s." % [view, VIEWS.keys()])
		quit(1)
		return
	var folder := ProjectSettings.globalize_path(out)
	DirAccess.make_dir_recursive_absolute(folder)
	_build_stage(view, 48.0 if target else 32.0)
	_model = (load(scene_path) as PackedScene).instantiate()
	root.add_child(_model)
	if target:
		# On a node of its own: a figure keeps itself over whatever it is a child of.
		var tile := Node3D.new()
		root.add_child(tile)
		tile.position = Vector3(0.0, 0.0, 1.0)
		tile.rotation.y = PI
		var struck := (load(scene_path) as PackedScene).instantiate() as Node3D
		tile.add_child(struck)
		struck.set(&"tint", Color(0.35, 0.5, 0.8))
	await process_frame
	_tree = _model.get_node(^"AnimationTree")
	_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# The figure's own script would drive the tree from its unit; there is none.
	_model.set_process(false)

	var rows: Array = []
	for clip in clips:
		var animation := _tree.get_animation(clip)
		if animation == null:
			push_error("PreviewAnimations: no clip '%s' in '%s'." % [clip, scene_path])
			continue
		_dress(clip)
		var shots: Array[Image] = []
		for time in _times(animation, frames):
			await _show(clip, time)
			var image := root.get_viewport().get_texture().get_image()
			image.save_png(folder.path_join("%s_%02d.png" % [clip, shots.size()]))
			shots.append(image)
		rows.append(shots)
		print("PreviewAnimations: %s, %.2f s, %d frames" % [clip, animation.length, shots.size()])
	if not rows.is_empty():
		_sheet(rows).save_png(folder.path_join("sheet.png"))
		print("PreviewAnimations: frames and sheet.png in %s" % folder)
	quit()


## The times to take frames of [param animation] at: spread over a loop, and
## from start to end for a clip played once.
func _times(animation: Animation, frames: int) -> Array[float]:
	var times: Array[float] = []
	var once := animation.loop_mode == Animation.LOOP_NONE
	for frame in frames:
		var share := float(frame) / maxf(frames - 1, 1) if once else float(frame) / frames
		times.append(animation.length * share)
	return times


## Shows [param clip] [param time] seconds in and waits for the frame to be
## drawn: a reaction added on to a pose through the tree, anything else
## straight from the player.
func _show(clip: String, time: float) -> void:
	var player: AnimationPlayer = _model.get_node(^"AnimationPlayer")
	if clip in HumanoidAnimations.REACTS:
		player.stop()
		_tree.active = true
		for blend: StringName in [&"move", &"hop", &"air"]:
			_tree.set(StringName("parameters/%s/blend_amount" % blend), 0.0)
		_tree.set(&"parameters/stance/transition_request", clip.replace("fire_", "aim_") if clip.begins_with("fire_")
			else "crouch_rifle" if clip.ends_with("_low") else "stand_rifle")
		if clip.begins_with("block"):
			_tree.set(&"parameters/stance/transition_request", _over)
			_hold_shield("guard_low" if _over.contains("low") else "guard")
		# Fired once and run on, as the ones below are: fired afresh for every frame, it
		# showed nothing.
		if time <= 0.0:
			_tree.advance(SETTLE)
			_tree.set(&"parameters/react_pick/transition_request", clip)
			_tree.set(&"parameters/react/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
			_tree.advance(0.0)
			_upper_time = 0.0
		_tree.advance(time - _upper_time)
		_upper_time = time
	elif clip in HumanoidAnimations.UPPER_ACTS or clip in HumanoidAnimations.LEFT_ACTS:
		var shot := "upper" if clip in HumanoidAnimations.UPPER_ACTS else "left"
		player.stop()
		_tree.active = true
		for blend: StringName in [&"move", &"hop", &"air"]:
			_tree.set(StringName("parameters/%s/blend_amount" % blend), 0.0)
		# Fired once, at its first frame, and run on from frame to frame: an
		# abort then a fresh fire, as the reactions are shown, left this
		# filtered one-shot showing nothing of the clip, and a fire near its
		# end did not start it again.
		if time <= 0.0:
			_tree.set(&"parameters/stance/transition_request", _over)
			_hold_shield("carry" if clip == "raise_shield" else "")
			_tree.advance(SETTLE)
			_tree.set(StringName("parameters/%s_pick/transition_request" % shot), clip)
			_tree.set(StringName("parameters/%s/request" % shot), AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
			_tree.set(&"parameters/body_pick/transition_request", "body_%s" % clip)
			_tree.set(&"parameters/body/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
			_tree.advance(0.0)
			_upper_time = 0.0
		_tree.advance(time - _upper_time)
		_upper_time = time
		if clip.contains("medkit"):
			# What the game moves at the clip's moments: the medkit in hand.
			var animation := _tree.get_animation(StringName(clip))
			var held := time >= float(animation.get_meta(&"take")) and time < float(animation.get_meta(&"release" if clip == "toss_medkit" else &"stow"))
			_model.set(&"_holding_medkit", held)
			_model.call(&"_place_gear")
		elif clip.ends_with("_shield"):
			var swap := float(_tree.get_animation(StringName(clip)).get_meta(&"swap", 0.0))
			_model.set(&"_shield_out", (time >= swap) != (clip == "stow_shield"))
			_model.call(&"_place_gear")
	elif clip in HumanoidAnimations.shield_poses():
		player.stop()
		_tree.active = true
		for blend: StringName in [&"move", &"hop", &"air"]:
			_tree.set(StringName("parameters/%s/blend_amount" % blend), 0.0)
		_tree.set(&"parameters/stance/transition_request", _over)
		_hold_shield(clip.left(clip.rfind("_")))
		_tree.advance(SETTLE + time)
	else:
		_tree.active = false
		player.play(clip)
		player.seek(time, true)
		player.pause()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw


## Has the figure hold its shield as [param what] has it, or not at all, for "".
func _hold_shield(what: String) -> void:
	if not what.is_empty():
		_tree.set(&"parameters/shield_pick/transition_request", "%s_%s" % [what, _shield])
	_tree.set(&"parameters/shield/blend_amount", 0.0 if what.is_empty() else 1.0)
	_model.set(&"_shield_out", not what.is_empty())
	_model.call(&"_place_gear")


## Gives the figure what [param clip]'s stance holds.
func _dress(clip: String) -> void:
	var gun := _gun_of(clip)
	if clip in ["hop", "fall"] or (clip in HumanoidAnimations.REACTS and not clip.begins_with("fire_")):
		gun = _gun_of("rifle")
	# The draw and stow show the weapon throughout: a rifleman's gun only goes
	# on his back at the clip's swap, which the game does, not the clip.
	var melee := _blade_of(clip)
	var grenades: Array[Item] = []
	if clip.contains("throw"):
		grenades.append(GRENADE)
	var kits: Array[Item] = []
	if clip.contains("medkit") or clip == "point_out":
		# Whatever the pose it is shown over holds, and the medkit.
		gun = _gun_of(_over)
		melee = _blade_of(_over)
		if clip.contains("medkit"):
			kits.append(MEDKIT)
	_model.call(&"stand_easy")
	if clip in HumanoidAnimations.shield_poses() or clip.ends_with("_shield") or clip.begins_with("block"):
		gun = _gun_of(_over)
		melee = _blade_of(_over)
	var shields: Array[Item] = []
	if not _shield.is_empty():
		shields.append(load(SHIELDS[_shield]))
	var guns: Array[Item] = []
	if gun != null:
		guns.append(gun)
	# The one on the back, for a change of weapon: they change places in the game, not here.
	if clip.begins_with("change"):
		guns = [_gun_of("rifle"), _gun_of("pistol")]
	var blades: Array[Item] = []
	if melee != null:
		blades.append(melee)
	_model.call(&"equip", guns, blades, grenades, kits, shields)
	if clip.contains("throw"):
		_model.call(&"ready_throw")


## The melee weapon [param clip]'s name says it is of, or null: the first swung that way, for a
## guard, a draw, a stow or a parry, which every weapon swung that way shares.
func _blade_of(clip: String) -> Item:
	if clip.ends_with("_melee"):
		return load(BLADES["shortsword"])
	if clip.ends_with("_great"):
		return load(BLADES["greatsword"])
	for prefix: String in ["strike_", "ready_", "draw_", "stow_", "parry_"]:
		if not clip.begins_with(prefix):
			continue
		var of := clip.trim_prefix(prefix)
		for blade: String in BLADES:
			if blade == of or (prefix != "strike_" and HumanoidAnimations.BLADES[StringName(blade)].swing == StringName(of)):
				return load(BLADES[blade])
	return null


## The gun [param clip]'s name says it is of, or null.
func _gun_of(clip: String) -> Item:
	for gun: String in GUNS:
		if clip.ends_with(gun):
			return load(GUNS[gun])
	return null


## A floor, a light and a camera on [param view], the figure at the middle.
func _build_stage(view: String, fov: float) -> void:
	var world := Node3D.new()
	root.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.45, 0.6, 0.75)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = 0.55
	world.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(8.0, 8.0)
	ground.mesh = plane
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.42, 0.62, 0.36)
	ground.material_override = grass
	world.add_child(ground)
	var line_color := StandardMaterial3D.new()
	line_color.albedo_color = Color(0.3, 0.45, 0.28)
	for offset in range(-3, 4):
		for across in 2:
			var line := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(8.0, 0.004, 0.01) if across == 0 else Vector3(0.01, 0.004, 8.0)
			line.mesh = box
			line.material_override = line_color
			line.position = Vector3(0.0, 0.002, offset + 0.5) if across == 0 else Vector3(offset + 0.5, 0.002, 0.0)
			world.add_child(line)
	var camera := Camera3D.new()
	camera.fov = fov
	world.add_child(camera)
	camera.transform = Transform3D(Basis.IDENTITY, VIEWS[view]).looking_at(LOOK_AT if view != "top" else Vector3(0.0, 0.7, 0.0))


## Every frame in [param rows], a row of images per clip, in one image.
func _sheet(rows: Array) -> Image:
	var size: Vector2i = (rows[0][0] as Image).get_size()
	var columns := 0
	for row: Array in rows:
		columns = maxi(columns, row.size())
	var sheet := Image.create(size.x * columns, size.y * rows.size(), false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.12, 0.12, 0.12))
	for row_index in rows.size():
		var row: Array = rows[row_index]
		for column in row.size():
			var image: Image = row[column]
			image.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(image, Rect2i(Vector2i.ZERO, size), Vector2i(column * size.x, row_index * size.y))
	return sheet
