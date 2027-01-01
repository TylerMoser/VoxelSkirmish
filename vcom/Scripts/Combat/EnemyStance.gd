## What an enemy unit is seen to be doing, in words over it, and nothing while that is
## nothing: down, and how near to dying; or aiming, all out, on overwatch, hunkered down, or
## behind its raised shield; and over that what factions' skills have going on with it. The
## rest of it is a [UnitInfoScreen] away.
##
## Another player's units have one, and the computer's that wear a figure in its own colours
## ([member CharacterModel.own_colors]). A red marker floated under the words once, over every
## one of them, to tell the sides apart: the user had it taken out.
##
## A child of its unit, so it goes where the unit goes, hides with it when the view
## is cut away or the fog of war closes over it, and is gone when it is. Built in code,
## and only for show.
class_name EnemyStance
extends Node3D

## How far over the unit's feet the words stand, in cells, clear of its head and of the
## health over it ([HealthBars]); and over one lying down.
const HEIGHT := 2.7
const LYING_HEIGHT := 1.75

var _words: Label3D


func _init() -> void:
	name = &"EnemyStance"
	position.y = HEIGHT
	_words = Label3D.new()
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
	# A view from close to leaves them out.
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
