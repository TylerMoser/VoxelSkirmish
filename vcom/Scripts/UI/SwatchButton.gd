## One colour of a model's, to be selected and changed ([RecolorPage]): a button filled
## with it, its corner turned down once the player has made it other than it was.
##
## A toggle button in the page's group, so one is selected at a time; focusing it (arrow
## keys or a click) selects it too, as a character's or an item's does.
class_name SwatchButton
extends Button

const SIZE := Vector2(46, 30)
const INSET := 3.0
const CORNER := 11.0
const EDGE := Color(0.04, 0.045, 0.06)

var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()
## Whether it is the player's own choice.
var is_changed := false:
	set(value):
		is_changed = value
		queue_redraw()


func _init(group: ButtonGroup) -> void:
	toggle_mode = true
	button_group = group
	custom_minimum_size = SIZE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for style: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	focus_entered.connect(func() -> void: button_pressed = true)
	toggled.connect(queue_redraw.unbind(1))
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _draw() -> void:
	var edge := Rect2(Vector2.ZERO, size)
	if button_pressed:
		draw_rect(edge, MenuStyle.ACCENT_COLOR)
	elif is_hovered():
		draw_rect(edge.grow(-1.0), MenuStyle.CAPTION_COLOR)
	var inside := edge.grow(-INSET)
	draw_rect(inside.grow(1.0), EDGE)
	draw_rect(inside, color)
	if is_changed:
		var corner := Vector2(inside.end.x, inside.position.y)
		draw_colored_polygon([corner, corner + Vector2(-CORNER - 2.0, 0), corner + Vector2(0, CORNER + 2.0)], EDGE)
		draw_colored_polygon([corner, corner + Vector2(-CORNER, 0), corner + Vector2(0, CORNER)], Color.WHITE)
