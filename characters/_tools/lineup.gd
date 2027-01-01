## Renders figures standing side by side, from the front and from behind, to compare their sizes and
## styles: lineup_front.png and lineup_back.png in the folder named. Needs a window: never pass
## --headless. Run from vcom/:
##
##   godot --path . --resolution 1280x440 --script <repo>/characters/_tools/lineup.gd -- <out folder> Character_Bigger DwarfC DwarfGuardian
extends SceneTree

const APART := 1.75


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var names := args.slice(1)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.45, 0.6, 0.75)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.82, 0.95)
	world.environment.ambient_light_energy = 0.55
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-55, -35, 0)
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	ground.mesh = plane
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.42, 0.62, 0.36)
	ground.material_override = grass
	root.add_child(ground)
	root.msaa_3d = Viewport.MSAA_4X
	# A figure places itself every frame, so each stands in a holder.
	var holders: Array[Node3D] = []
	for index in names.size():
		var holder := Node3D.new()
		holder.position.x = (index - (names.size() - 1) * 0.5) * APART
		root.add_child(holder)
		holder.add_child((load("res://Scenes/%s.tscn" % names[index]) as PackedScene).instantiate())
		holders.append(holder)
	var camera := Camera3D.new()
	camera.fov = 14
	root.add_child(camera)
	camera.look_at_from_position(Vector3(0, 2.6, 2.6 * maxf(names.size(), 3)), Vector3(0, 0.95, 0))
	await process_frame
	for holder in holders:
		(holder.get_child(0).get_node("AnimationTree") as AnimationTree).active = false
		(holder.get_child(0).get_node("AnimationPlayer") as AnimationPlayer).play(&"stand_unarmed")
	for view: String in ["front", "back"]:
		for holder in holders:
			holder.rotation.y = 0.35 + (0.0 if view == "front" else PI)
		for frame in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/lineup_%s.png" % [args[0], view])
	quit()
