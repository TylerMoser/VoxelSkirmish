## A gold star over the corner of a unit's portrait on its card, shown while the unit is
## stunned ([member Unit.stunned]) and so has fewer actions coming on its next turn.
class_name StunBadge
extends Control

const BADGE_SIZE := Vector2(24, 24)
const POINTS := 5
## How far in the star's inner corners are, of its reach.
const INNER := 0.48
const FILL_COLOR := Color(1.0, 0.86, 0.3)
const RIM_COLOR := Color(0.06, 0.07, 0.1)


func _init() -> void:
	custom_minimum_size = BADGE_SIZE
	size = BADGE_SIZE
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_star(self, size * 0.5, minf(size.x, size.y) * 0.5)


## Draws the star on [param canvas] round [param middle], reaching [param reach] from it with
## its rim, for something that draws its own.
static func draw_star(canvas: CanvasItem, middle: Vector2, reach: float) -> void:
	canvas.draw_colored_polygon(_star(middle, reach), RIM_COLOR)
	canvas.draw_colored_polygon(_star(middle, reach * 0.7), FILL_COLOR)


## The corners of a star that reaches [param reach] from [param middle], a point up.
static func _star(middle: Vector2, reach: float) -> PackedVector2Array:
	var corners := PackedVector2Array()
	for corner in POINTS * 2:
		var out := reach if corner % 2 == 0 else reach * INNER
		corners.append(middle + Vector2.UP.rotated(corner * PI / POINTS) * out)
	return corners
