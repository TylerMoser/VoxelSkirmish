## A round in the air as it is seen from close to: a bright streak in the world, with
## whatever stands in front of it hiding it. From above the [ShotOverlay] draws it flat
## instead, as wide on the screen however far off it is.
##
## Built in code, as [MuzzleFlash] is, and only for show.
class_name Tracer
extends Node3D

const WIDTH := 0.03
const GLOW_WIDTH := 0.1
const COLOR := Color(1.0, 0.95, 0.7)
const GLOW_COLOR := Color(1.0, 0.65, 0.25, 0.35)


func _init() -> void:
	visible = false
	for layer: Array in [[WIDTH, COLOR], [GLOW_WIDTH, GLOW_COLOR]]:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = layer[1]
		material.disable_fog = true
		if layer[1].a < 1.0:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var box := BoxMesh.new()
		box.size = Vector3(layer[0], layer[0], 1.0)
		box.material = material
		var streak := MeshInstance3D.new()
		streak.mesh = box
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(streak)


## Lies from [param tail] to [param head] in the world.
func stretch(tail: Vector3, head: Vector3) -> void:
	var way := head - tail
	var length := way.length()
	visible = length > 0.01
	if not visible:
		return
	var up := Vector3.UP if absf(way.y) < length * 0.99 else Vector3.RIGHT
	global_transform = Transform3D(
		Basis.looking_at(way, up) * Basis.from_scale(Vector3(1.0, 1.0, length)), (tail + head) * 0.5)
