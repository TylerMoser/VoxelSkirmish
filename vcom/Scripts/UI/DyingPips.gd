## How near a unit is to dying for good, as a row of red drops, one for each step there is ([constant Character.DYING_LIMIT]),
## lit for each it has taken: another once they are all lit, and it is dead. Round, where health is square ([HealthPips]), so
## that neither is read as the other.
##
## As a [Control] it is one row, as large as it is made; [method draw_row] draws one on any canvas.
class_name DyingPips
extends Control

const COLOR := Color(1.0, 0.24, 0.18)
const LEFT_COLOR := Color(0.4, 0.33, 0.35)
const RIM := 1.5
const GAP := 3.0

var dying := 0:
	set(value):
		if dying != value:
			dying = value
			queue_redraw()


func _init(row_size := Vector2(48, 8)) -> void:
	custom_minimum_size = row_size
	size = row_size
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_row(self, Rect2(Vector2.ZERO, size), dying)


## Draws on [param canvas], in the middle of [param box] and as high as it, one for each step, [param taken] of them lit.
static func draw_row(canvas: CanvasItem, box: Rect2, taken: int) -> void:
	var reach := box.size.y * 0.5
	var step := reach * 2.0 + GAP
	var at := box.get_center() - Vector2(step * (Character.DYING_LIMIT - 1) * 0.5, 0.0)
	for point in Character.DYING_LIMIT:
		canvas.draw_circle(at, reach + RIM, HealthPips.BACK_COLOR, true, -1.0, true)
		canvas.draw_circle(at, reach, COLOR if point < taken else LEFT_COLOR, true, -1.0, true)
		at.x += step


## How wide a row [param tall] high is.
static func width(tall: float) -> float:
	return (tall + GAP) * Character.DYING_LIMIT - GAP
