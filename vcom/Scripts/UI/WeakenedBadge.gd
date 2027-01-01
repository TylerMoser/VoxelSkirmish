## Two pale chevrons pointing down over the edge of a unit's portrait on its card, for one that went into the battle still dying, and is
## the worse for it all through ([member Combatant.weakened]).
class_name WeakenedBadge
extends Control

const BADGE_SIZE := Vector2(18, 16)
const COLOR := Color(0.86, 0.84, 0.5)
const TAB_COLOR := Color(0.06, 0.07, 0.1, 0.9)

var _tab := StyleBoxFlat.new()


func _init() -> void:
	custom_minimum_size = BADGE_SIZE
	size = BADGE_SIZE
	mouse_filter = MOUSE_FILTER_IGNORE
	_tab.bg_color = TAB_COLOR
	_tab.set_corner_radius_all(4)


func _draw() -> void:
	draw_style_box(_tab, Rect2(Vector2.ZERO, size))
	for down: float in [3.5, 7.5]:
		draw_polyline(
			PackedVector2Array([Vector2(4.5, down), Vector2(size.x * 0.5, down + 4.5), Vector2(size.x - 4.5, down)]),
			COLOR, 2.0, true)


## What it is to be so, in words.
static func words() -> String:
	return "Weakened: -%d Aim, Melee Accuracy and Evasion this battle" % Combatant.WEAKENED
