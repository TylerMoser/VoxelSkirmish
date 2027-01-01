@tool
## Where a [Parcel] goes on a [Plot]: the marker is the least corner of the ground it
## covers, on the floor the plot's ground is painted on, and [member size] is how many
## cells that is along x and along z. Every battle lays one of the map set's parcels
## there ([BattleLayout]), turned or flipped any way that still fills it.
##
## In the editor it draws its edge on the ground, with its number, so the plot's
## corridors can be painted round it. Whatever the plot has inside it gives way to the
## parcel; what stands on the edge itself is the plot's to keep.
class_name ParcelSlot
extends Marker3D

const COLOR := Color(1.0, 0.85, 0.3)
## How far over the ground, in cells, the edge is drawn, to keep it off the blocks' tops.
const LIFT := 1.03

## How many cells it covers, along x and along z.
@export var size := Vector2i(13, 10):
	set(value):
		size = value
		if is_node_ready() and Engine.is_editor_hint():
			show_preview()

var _drawn: Node3D


func _ready() -> void:
	if Engine.is_editor_hint():
		show_preview()


## Draws its edge and its number, in the editor.
func show_preview() -> void:
	if _drawn != null:
		_drawn.queue_free()
	_drawn = outline(size, COLOR, String(name).trim_prefix("ParcelSlot"))
	add_child(_drawn, false, INTERNAL_MODE_BACK)


## The cell its least corner is.
func cell() -> Vector3i:
	return Vector3i(position.round())


## The edge of a piece of ground [param across] cells from its own origin, as lines just
## over the top of a block, with [param words] in the middle. Unowned, so no scene saves it.
static func outline(across: Vector2i, color: Color, words: String) -> Node3D:
	var node := Node3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	var corners := PackedVector3Array([
		Vector3(0.0, LIFT, 0.0), Vector3(across.x, LIFT, 0.0), Vector3(across.x, LIFT, across.y), Vector3(0.0, LIFT, across.y),
	])
	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, material)
	for at in corners.size() + 1:
		lines.surface_add_vertex(corners[at % corners.size()])
	lines.surface_end()
	var drawn := MeshInstance3D.new()
	drawn.mesh = lines
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(drawn)
	if not words.is_empty():
		var label := Label3D.new()
		label.text = words
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.font_size = 128
		label.outline_size = 32
		label.pixel_size = 0.01
		label.modulate = color
		label.position = Vector3(across.x * 0.5, LIFT + 0.5, across.y * 0.5)
		node.add_child(label)
	return node
