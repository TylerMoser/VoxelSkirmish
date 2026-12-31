## A key of the keyboard, or a button of the mouse, as the prompts show it: what a
## [ButtonGlyph] is to the gamepad. A pale-edged cap with the key's name on it, as
## wide as the name needs.
##
## [method labels_of] reads what is on an input action's keys from the input map, so
## a prompt always names the key that works, by the letter printed on the player's
## own keyboard: keys are bound by where they sit, so [code]W[/code] here is
## [code]Z[/code] on an AZERTY one.
class_name KeyCap
extends Control

const HEIGHT := 24.0
const FONT_SIZE := 13
## Either side of the name.
const PADDING := 7.0
const BG_COLOR := Color(0.08, 0.09, 0.12, 0.95)
const EDGE_COLOR := Color(0.78, 0.8, 0.85)
const TEXT_COLOR := Color(0.95, 0.96, 0.98)
## Godot's names for keys, where a cap has a shorter one.
const SHORT := {
	"Escape": "Esc", "PageUp": "PgUp", "PageDown": "PgDn", "Control": "Ctrl", "Delete": "Del",
	"Backspace": "Bksp",
}

var text: String

var _style: StyleBoxFlat


func _init(shown := "") -> void:
	text = shown
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_vertical = SIZE_SHRINK_CENTER
	var width := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
	custom_minimum_size = Vector2(maxf(ceilf(width) + PADDING * 2.0, HEIGHT), HEIGHT)
	_style = StyleBoxFlat.new()
	_style.bg_color = BG_COLOR
	_style.border_color = EDGE_COLOR
	_style.set_border_width_all(1)
	# The front of the key, under its top.
	_style.border_width_bottom = 3
	_style.set_corner_radius_all(4)


func _draw() -> void:
	draw_style_box(_style, Rect2(Vector2.ZERO, size))
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
	var baseline := (size.y - 2.0 + font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5
	draw_string(
		font, Vector2((size.x - width) * 0.5, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, TEXT_COLOR)


## The names of the keys [param action] is bound to, in order, but for the number
## pad's, which only ever double another. Empty for one bound to none.
static func labels_of(action: StringName) -> PackedStringArray:
	var labels := PackedStringArray()
	for event in InputMap.action_get_events(action):
		var key := event as InputEventKey
		if key == null:
			continue
		var code := key.keycode
		if code == KEY_NONE:
			code = key.physical_keycode
			# With no window, as a dedicated server has none, there is no layout to ask.
			if DisplayServer.get_name() != "headless":
				var printed := DisplayServer.keyboard_get_label_from_physical(code)
				code = printed if printed != KEY_NONE else code
		var label := OS.get_keycode_string(code)
		if label.begins_with("Kp "):
			continue
		label = SHORT.get(label, label)
		labels.append("Shift + " + label if key.shift_pressed else label)
	return labels


## The first of [method labels_of], or nothing.
static func label_of(action: StringName) -> String:
	var labels := labels_of(action)
	return labels[0] if not labels.is_empty() else ""
