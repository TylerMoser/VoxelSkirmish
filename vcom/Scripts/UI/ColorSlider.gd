## A slider for one part of a colour, its track painted with what each place along it
## would make ([member track]): a [ColorEditor]'s hue, its saturation, its brightness.
class_name ColorSlider
extends HSlider

const HEIGHT := 26
const KNOB := Vector2i(10, HEIGHT)
## Between the track and the slider's top and bottom.
const TRACK_INSET := 5.0
const EDGE := Color(0.04, 0.045, 0.06)

## The colours along it, evenly spaced, blended from each to the next.
var track := PackedColorArray([Color.BLACK, Color.WHITE]):
	set(value):
		track = value
		queue_redraw()


func _init(most: float, by: float) -> void:
	max_value = most
	step = by
	custom_minimum_size = Vector2(0, HEIGHT)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# It is all drawn here; its knob has still to have a size, to be dragged by.
	for style: StringName in [&"slider", &"grabber_area", &"grabber_area_highlight"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	var nothing := ImageTexture.create_from_image(Image.create_empty(KNOB.x, KNOB.y, false, Image.FORMAT_RGBA8))
	for icon: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		add_theme_icon_override(icon, nothing)
	value_changed.connect(queue_redraw.unbind(1))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	var half := KNOB.x * 0.5
	var from := Vector2(half, TRACK_INSET)
	var span := Vector2(size.x - KNOB.x, size.y - TRACK_INSET * 2.0)
	draw_rect(Rect2(from, span).grow(1.0), EDGE)
	var part := span.x / (track.size() - 1)
	for at in track.size() - 1:
		var left := from.x + part * at
		draw_polygon(
			[Vector2(left, from.y), Vector2(left + part, from.y),
				Vector2(left + part, from.y + span.y), Vector2(left, from.y + span.y)],
			[track[at], track[at + 1], track[at + 1], track[at]])
	var knob := Rect2(ratio * span.x + 1.0, 1.0, KNOB.x - 2.0, size.y - 2.0)
	draw_rect(knob, EDGE)
	draw_rect(knob.grow(-1.0), MenuStyle.ACCENT_COLOR if has_focus() else Color.WHITE)
