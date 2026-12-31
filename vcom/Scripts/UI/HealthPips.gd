## A unit's health as a row of small squares, one for each point of the most it can have,
## as XCOM 2 shows it: those it has, those it has lost, dark, and those the attack lined up
## on it would take, pulsing: brightly those that any roll of its damage takes, faintly those
## that only a higher one does. What is left can be counted.
##
## As a [Control] it is one row, as large as it is made; [method draw_row] draws one on any
## canvas, for something that draws its own, as [method ButtonGlyph.draw_glyph] does.
class_name HealthPips
extends Control

const SQUAD_COLOR := Color(0.3, 0.8, 0.35)
const ENEMY_COLOR := Color(0.9, 0.3, 0.25)
const TAKEN_COLOR := Color(1.0, 0.86, 0.4)
const LOST_COLOR := Color(0.27, 0.14, 0.14)
## Behind the squares and between them, so they stand out from the map.
const BACK_COLOR := Color(0.04, 0.04, 0.07, 0.85)
const BACK_MARGIN := 1.5
const GAP := 2.0
## With squares narrower than this there is no room for gaps, and they make a bar.
const LEAST_WIDTH := 3.0
## Seconds between one pulse of what would be taken and the next.
const PULSE_SECONDS := 0.9

var health := 0:
	set(value):
		if health != value:
			health = value
			queue_redraw()
var most := 1:
	set(value):
		if most != value:
			most = value
			queue_redraw()
var color := SQUAD_COLOR


func _init(row_size := Vector2(120, 8)) -> void:
	custom_minimum_size = row_size
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_row(self, Rect2(Vector2.ZERO, size), health, most, color)


## Draws on [param canvas], over the whole of [param box], [param have] of
## [param of_most] points in [param filled], the last [param taken] of them pulsing, and
## [param perhaps] more before those more faintly.
static func draw_row(
	canvas: CanvasItem, box: Rect2, have: int, of_most: int, filled: Color, taken := 0, perhaps := 0
) -> void:
	of_most = maxi(of_most, 1)
	canvas.draw_rect(box.grow(BACK_MARGIN), BACK_COLOR)
	var gap := GAP
	if (box.size.x - GAP * (of_most - 1)) / of_most < LEAST_WIDTH:
		gap = 0.0
	var width := (box.size.x - gap * (of_most - 1)) / of_most
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU / PULSE_SECONDS)
	for point in of_most:
		var shown := LOST_COLOR
		if point < have - taken - perhaps:
			shown = filled
		elif point < have - taken:
			shown = filled.lerp(TAKEN_COLOR, 0.4 * pulse)
		elif point < have:
			shown = filled.lerp(TAKEN_COLOR, 0.25 + 0.75 * pulse)
		canvas.draw_rect(
			Rect2(box.position + Vector2(point * (width + gap), 0.0), Vector2(width, box.size.y)), shown)
