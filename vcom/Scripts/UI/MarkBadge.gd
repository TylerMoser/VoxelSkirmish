## A violet ring with its four sights over the middle of a unit's portrait on its card, shown while the
## unit is marked by the other side ([member Unit.marks]), and beside the health of anyone marked on the map
## ([HealthBars]).
class_name MarkBadge
extends Control

const BADGE_SIZE := Vector2(30, 30)
## Everything to do with a mark is this colour: nothing else on the map or over it is.
const COLOR := Color(0.8, 0.56, 1.0)
const RIM_COLOR := Color(0.06, 0.07, 0.1)
## How far out the ring is, how far in the sights come from its edge, and how thick they are, of its reach.
const RING := 0.62
const SIGHT_FROM := 0.36
const WIDTH := 0.17
## How much wider than the lines the dark under them is, of the reach.
const RIM := 0.17


func _init() -> void:
	custom_minimum_size = BADGE_SIZE
	size = BADGE_SIZE
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_mark(self, size * 0.5, minf(size.x, size.y) * 0.5)


## Draws it on [param canvas] round [param middle], reaching [param reach] from it, for something that
## draws its own.
static func draw_mark(canvas: CanvasItem, middle: Vector2, reach: float) -> void:
	for under in [true, false]:
		var color := RIM_COLOR if under else COLOR
		var width := reach * (WIDTH + (RIM if under else 0.0))
		var end := reach * (1.0 if under else 1.0 - RIM * 0.5)
		canvas.draw_arc(middle, reach * RING, 0.0, TAU, 24, color, width, true)
		for quarter in 4:
			var out := Vector2.UP.rotated(quarter * PI * 0.5)
			canvas.draw_line(middle + out * reach * SIGHT_FROM, middle + out * end, color, width, true)


## What a mark of [param worth] ([member Combatant.marks]) does for an attack, in words.
static func words(worth: Vector2i) -> String:
	return "+%d to hit" % worth.x + (", +%d%% critical" % worth.y if worth.y > 0 else "")
