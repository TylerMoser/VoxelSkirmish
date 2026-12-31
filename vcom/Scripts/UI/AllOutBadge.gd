## A small red blade over the edge of a unit's portrait on its card, shown while the unit has thrown everything into
## its attacks and nothing protects it ([member Unit.all_out]): the icon of the action that did it, on a dark tab as
## [AimBadge]'s is.
class_name AllOutBadge
extends Control

const BADGE_SIZE := Vector2(20, 20)
const COLOR := Color(1.0, 0.4, 0.34)
const ICON := preload("res://UI/Icons/all_out_attack.png")

var _tab := StyleBoxFlat.new()


func _init() -> void:
	custom_minimum_size = BADGE_SIZE
	size = BADGE_SIZE
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_tab.bg_color = AimBadge.TAB_COLOR
	_tab.set_corner_radius_all(4)


func _draw() -> void:
	draw_style_box(_tab, Rect2(Vector2.ZERO, size))
	draw_texture_rect(ICON, Rect2(Vector2.ZERO, size).grow(-1.0), false, COLOR)
