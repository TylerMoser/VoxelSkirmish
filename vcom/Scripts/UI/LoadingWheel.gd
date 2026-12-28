## A wheel that turns for as long as something is being waited for.
class_name LoadingWheel
extends Control

const RADIUS := 26.0
const WIDTH := 5.0
## Turns a second.
const SPEED := 0.9
## How much of the way round the lit part goes.
const LIT := 0.28
const SEGMENTS := 48

var _turned := 0.0


func _init() -> void:
	custom_minimum_size = Vector2.ONE * (RADIUS * 2.0 + WIDTH)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_turned = fposmod(_turned + delta * SPEED, 1.0)
	queue_redraw()


func _draw() -> void:
	draw_arc(size * 0.5, RADIUS, 0.0, TAU, SEGMENTS, MenuStyle.BORDER_COLOR, WIDTH, true)
	draw_arc(size * 0.5, RADIUS, _turned * TAU, (_turned + LIT) * TAU, SEGMENTS, MenuStyle.ACCENT_COLOR, WIDTH, true)
