## One enemy in the row of those that can be attacked ([TargetRow]): a head in their
## colour, with the chance the attack lands on them under it, or what a mark would add to one. The one lined up is edged in
## the menus' accent.
class_name TargetHead
extends Control

signal pressed

const HEAD_SIZE := Vector2(48, 58)
const SKULL := Rect2(15, 8, 18, 19)
## How much of the head is its front, and how dark its side is beside it.
const FRONT := 0.58
const SIDE_SHADE := 0.32
const BG_COLOR := Color(0.26, 0.09, 0.1, 0.92)
const HOVER_BG_COLOR := Color(0.38, 0.14, 0.14, 0.95)
const BORDER_COLOR := Color(0.66, 0.27, 0.24)
const LIT_COLOR := Color(1.0, 0.9, 0.55)
const FONT_SIZE := 15

var unit: Unit
var words := ""
## Whether they are the one lined up.
var lit := false:
	set(value):
		if lit != value:
			lit = value
			queue_redraw()
var hovered := false

var _style := StyleBoxFlat.new()


func _init(for_unit: Unit, saying: String) -> void:
	unit = for_unit
	words = saying
	custom_minimum_size = HEAD_SIZE
	# The right button is left for whoever goes back on it.
	mouse_filter = MOUSE_FILTER_PASS
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	tooltip_text = unit.display_name
	_style.set_corner_radius_all(4)
	mouse_entered.connect(_on_hovered.bind(true))
	mouse_exited.connect(_on_hovered.bind(false))


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		accept_event()
		pressed.emit()


func _draw() -> void:
	_style.bg_color = HOVER_BG_COLOR if hovered else BG_COLOR
	_style.border_color = LIT_COLOR if lit else BORDER_COLOR
	_style.set_border_width_all(2 if lit else 1)
	draw_style_box(_style, Rect2(Vector2.ZERO, size))
	var tint: Color = unit.color if is_instance_valid(unit) else Color.GRAY
	var front := Rect2(SKULL.position, Vector2(SKULL.size.x * FRONT, SKULL.size.y))
	draw_rect(front, tint.lightened(0.12))
	draw_rect(Rect2(Vector2(front.end.x, front.position.y), Vector2(SKULL.end.x - front.end.x, SKULL.size.y)),
		tint.darkened(SIDE_SHADE))
	var font := get_theme_default_font()
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
	draw_string(
		font, Vector2((size.x - width) * 0.5, size.y - 11.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE,
		Color.WHITE)


func _on_hovered(over: bool) -> void:
	hovered = over
	if over and not InputDevice.gamepad:
		Sounds.play(&"menu_hover")
	queue_redraw()
