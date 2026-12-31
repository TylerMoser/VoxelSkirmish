## The button that goes ahead with what is up, gold so that it is found at once: what it does
## in a word or two, with the key that does the same on it, or the gamepad's A. Under an
## attack lined up ([AttackPanel]) it makes the attack; over the action bar it carries out an
## action that has only to be confirmed ([ActionCaption]).
##
## Not a [Button], as it must never take the keyboard, so that Enter and Space reach the
## action whatever was last clicked, and the right mouse button has to get past it to
## whoever goes back on that.
class_name ConfirmButton
extends PanelContainer

signal pressed

const COLOR := Color(1.0, 0.9, 0.55)
const HOVER_COLOR := Color(1.0, 0.95, 0.75)
const TEXT_COLOR := Color(0.1, 0.11, 0.15)
const FONT_SIZE := 19
## In a line of words rather than by itself, its words are smaller and its edges nearer.
const SMALL_FONT_SIZE := 15

## What it does.
var words: String:
	set(value):
		words = value
		_label.text = value

var _style: StyleBoxFlat
var _key: KeyCap
var _glyph: ButtonGlyph
var _label: Label


func _init(small := false) -> void:
	mouse_filter = MOUSE_FILTER_PASS
	size_flags_horizontal = SIZE_SHRINK_CENTER
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_style = StyleBoxFlat.new()
	_style.bg_color = COLOR
	_style.set_corner_radius_all(4)
	_style.content_margin_left = 6 if small else 16
	_style.content_margin_right = 10 if small else 18
	_style.content_margin_top = 2 if small else 5
	_style.content_margin_bottom = 2 if small else 6
	add_theme_stylebox_override(&"panel", _style)
	mouse_entered.connect(_on_hovered.bind(true))
	mouse_exited.connect(_on_hovered.bind(false))

	var line := HBoxContainer.new()
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 7 if small else 9)
	add_child(line)
	_key = KeyCap.new(KeyCap.label_of(&"confirm_action"))
	line.add_child(_key)
	_glyph = ButtonGlyph.new(&"A")
	_glyph.size_flags_vertical = SIZE_SHRINK_CENTER
	line.add_child(_glyph)
	_label = MenuStyle.label("", SMALL_FONT_SIZE if small else FONT_SIZE, TEXT_COLOR)
	_label.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_child(_label)


func _ready() -> void:
	InputDevice.watch(_on_device_changed)
	_on_device_changed(InputDevice.gamepad)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		accept_event()
		pressed.emit()


func _on_hovered(over: bool) -> void:
	if over and not InputDevice.gamepad:
		Sounds.play(&"menu_hover")
	_style.bg_color = HOVER_COLOR if over else COLOR


func _on_device_changed(gamepad: bool) -> void:
	_key.visible = not gamepad
	_glyph.visible = gamepad
