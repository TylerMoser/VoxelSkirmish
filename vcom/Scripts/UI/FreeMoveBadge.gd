## A green arrowhead over the corner of a unit's portrait on its card for each move it has
## coming to it that costs no action ([member Unit.free_moves]), in the colour of the tiles such a
## move reaches ([constant COLOR]). Past [constant MOST] of them, the last is all
## there is room for.
class_name FreeMoveBadge
extends Control

## Whatever costs no action to walk to is this colour, on the map as here ([MoveAction], [StrikeAction]).
const COLOR := Color(0.05, 0.8, 0.4)
const MOST := 3
const HEAD_SIZE := Vector2(13, 18)
## How much of its width each arrowhead is from the one before.
const STEP := 0.72
const RIM := 2.0
const RIM_COLOR := Color(0.06, 0.07, 0.1)

var count := 0:
	set(value):
		count = value
		visible = count > 0
		size = Vector2(HEAD_SIZE.x * (1.0 + STEP * (mini(count, MOST) - 1)), HEAD_SIZE.y)
		queue_redraw()


## How many there are, said in words.
static func words(moves: int) -> String:
	return "%d free move%s" % [moves, "" if moves == 1 else "s"]


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func _draw() -> void:
	for at in mini(count, MOST):
		var left := at * HEAD_SIZE.x * STEP
		draw_colored_polygon(_head(left, 0.0), RIM_COLOR)
		draw_colored_polygon(_head(left, RIM), COLOR)


## The corners of an arrowhead pointing right, [param left] along the badge and [param inset]
## pixels in from its edges.
func _head(left: float, inset: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(left + inset, inset * 1.6),
		Vector2(left + HEAD_SIZE.x - inset * 1.3, HEAD_SIZE.y * 0.5),
		Vector2(left + inset, HEAD_SIZE.y - inset * 1.6),
	])
