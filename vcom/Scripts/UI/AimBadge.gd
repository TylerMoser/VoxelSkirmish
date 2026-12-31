## A small gunsight over the edge of a unit's portrait on its card, shown while the unit has taken aim
## ([member Unit.aiming]): the icon of the action that did it, on a dark tab, so that it is not taken for the
## ring of a mark ([MarkBadge]).
class_name AimBadge
extends Control

const BADGE_SIZE := Vector2(20, 20)
const COLOR := Color(1.0, 0.62, 0.32)
const TAB_COLOR := Color(0.06, 0.07, 0.1, 0.9)
const ICON := preload("res://UI/Icons/aim.png")

var _tab := StyleBoxFlat.new()


func _init() -> void:
	custom_minimum_size = BADGE_SIZE
	size = BADGE_SIZE
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_tab.bg_color = TAB_COLOR
	_tab.set_corner_radius_all(4)


func _draw() -> void:
	draw_style_box(_tab, Rect2(Vector2.ZERO, size))
	draw_texture_rect(ICON, Rect2(Vector2.ZERO, size).grow(-2.0), false, COLOR)
