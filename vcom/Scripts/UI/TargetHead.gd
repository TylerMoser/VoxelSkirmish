## One enemy in the row of those that can be attacked ([TargetRow]): their [Portrait],
## with the chance the attack lands on them under it, or what a mark would add to one. The one lined up is edged in
## the menus' accent.
class_name TargetHead
extends Control

signal pressed

const HEAD_SIZE := Vector2(48, 64)
const PORTRAIT := Rect2(4, 4, 40, 40)
## Under the words, to the bottom edge.
const WORDS_LIFT := 6.0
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
	var portrait := Portrait.new(PORTRAIT.size.x)
	portrait.position = PORTRAIT.position
	portrait.size = PORTRAIT.size
	portrait.show_unit(unit)
	add_child(portrait)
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
	var font := get_theme_default_font()
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
	draw_string(
		font, Vector2((size.x - width) * 0.5, size.y - WORDS_LIFT), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE,
		Color.WHITE)


func _on_hovered(over: bool) -> void:
	hovered = over
	if over and not InputDevice.gamepad:
		Sounds.play(&"menu_hover")
	queue_redraw()
