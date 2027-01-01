## The red marker floating over another player's unit, so the sides are never
## mistaken: their squad keeps its characters' own colours, which may be the same
## as the player's. The computer's have one only when they wear a figure in its own colours
## ([member CharacterModel.own_colors]), which the player's may be wearing too: in the plain
## figure they are all slate grey, and need none.
##
## Under it is what the unit is seen to be doing: down, and how near to dying, with the marker down over it; or aiming, all out, on overwatch, hunkered down, or behind its
## raised shield; and over that what factions' skills have going on with it. The
## rest of it is a [UnitInfoScreen] away.
##
## A child of its unit, so it goes where the unit goes, hides with it when the view
## is cut away or the fog of war closes over it, and is gone when it is. Built in code,
## and only for show.
class_name EnemyMarker
extends Node3D

const COLOR := Color(1.0, 0.16, 0.12)
## How far over the unit's feet it floats, in cells, and how far it bobs and how
## long that takes.
const HEIGHT := 2.4
const LYING_HEIGHT := 1.45
const BOB_HEIGHT := 0.06
const BOB_SECONDS := 1.6
## As wide as a figure's shoulders: it has to be made out from across the map, where
## a colour both sides wear is all there is to see of anyone.
const SIZE := Vector3(0.5, 0.4, 0.5)

var _pointer: MeshInstance3D
var _words: Label3D
var _age := 0.0


func _init() -> void:
	name = &"EnemyMarker"
	position.y = HEIGHT
	# A pyramid on its tip, pointing down at the unit.
	var mesh := CylinderMesh.new()
	mesh.top_radius = SIZE.x * 0.5
	mesh.bottom_radius = 0.0
	mesh.height = SIZE.y
	mesh.radial_segments = 4
	mesh.rings = 0
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	_pointer = MeshInstance3D.new()
	_pointer.mesh = mesh
	_pointer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# For telling sides apart from above: a view from close to leaves it out.
	_pointer.layers = CameraDirector.TACTICAL_LAYER
	add_child(_pointer)

	_words = Label3D.new()
	_words.position.y = SIZE.y * 0.5 + 0.12
	_words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_words.shaded = false
	# As large on the screen however far off the camera is.
	_words.fixed_size = true
	_words.pixel_size = 0.0008
	_words.font_size = 36
	_words.outline_size = 14
	_words.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_words.modulate = Color(1.0, 0.86, 0.82)
	_words.outline_modulate = Color(0.25, 0.02, 0.02)
	_words.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_words.layers = CameraDirector.TACTICAL_LAYER
	add_child(_words)


func _ready() -> void:
	var unit := get_parent() as Unit
	if unit == null:
		return
	unit.overwatch_changed.connect(_show_stance.unbind(1))
	unit.hunker_changed.connect(_show_stance.unbind(1))
	unit.aim_changed.connect(_show_stance.unbind(1))
	unit.all_out_changed.connect(_show_stance.unbind(1))
	unit.shield_changed.connect(_show_stance.unbind(1))
	unit.stun_changed.connect(_show_stance.unbind(1))
	unit.mark_changed.connect(_show_stance.unbind(1))
	unit.faction_changed.connect(_show_stance)
	unit.dying_changed.connect(_show_stance.unbind(1))
	unit.downed.connect(_show_stance)
	unit.got_up.connect(_show_stance)
	_show_stance()


func _process(delta: float) -> void:
	_age = fmod(_age + delta, BOB_SECONDS)
	_pointer.position.y = sin(_age / BOB_SECONDS * TAU) * BOB_HEIGHT


func _show_stance() -> void:
	var unit := get_parent() as Unit
	position.y = LYING_HEIGHT if unit.is_down() else HEIGHT
	var lines := PackedStringArray()
	for line: String in [", ".join(faction_words(unit)), stance_of(unit)]:
		if not line.is_empty():
			lines.append(line)
	_words.text = "\n".join(lines)


## What [param unit] is seen to be doing, and whether it is down, stunned or marked, in a few words; empty
## for nothing.
static func stance_of(unit: Unit) -> String:
	if unit.is_down():
		return "Down %d / %d" % [unit.state.dying, Character.DYING_LIMIT]
	var words: Array[String] = []
	if not unit.marks.is_empty():
		words.append("Marked")
	if unit.stunned:
		words.append("Stunned")
	if unit.aiming:
		words.append("Aiming")
	if unit.all_out:
		words.append("All Out")
	if unit.overwatching:
		words.append("Overwatch")
	elif unit.hunkered:
		words.append("Hunkered")
	if unit.shield_raised:
		words.append("Shield Raised")
	return ", ".join(words)


## Whether [param unit] is inspired, what it is devoted to, how many Grudge Marks are held against it and which of its
## enemies' auras it is in, in a few words each.
static func faction_words(unit: Unit) -> Array[String]:
	var words: Array[String] = []
	if unit.state.inspired != Vector3i.ZERO:
		words.append("Inspired")
	if unit.state.is_devoted():
		words.append(FactionBadges.devotion_words(unit.state.devotion))
	if FactionBadges.grudges_on(unit) > 0:
		words.append(GrudgeBadge.words(FactionBadges.grudges_on(unit)))
	words.append_array(unit.auras)
	return words
