## The menus' look, for the main menu's pages and the battle report: the pause menu's colours, and its
## buttons, rules and text made to order, so a page only says what is on it.
class_name MenuStyle

const BG_COLOR := Color(0.14, 0.15, 0.2, 0.95)
const HOVER_BG_COLOR := Color(0.18, 0.19, 0.25, 0.95)
const BORDER_COLOR := Color(0.3, 0.32, 0.4)
const ACCENT_COLOR := Color(1.0, 0.9, 0.55)
const TEXT_COLOR := Color(0.85, 0.86, 0.9)
const CAPTION_COLOR := Color(0.7, 0.72, 0.78)
const MUTED_COLOR := Color(0.55, 0.56, 0.62)
const DISABLED_COLOR := Color(0.45, 0.46, 0.5)

## A menu's big buttons, as the System tab's.
const BUTTON_SIZE := Vector2(320, 52)
## One beside others, in a footer or a dialog.
const SMALL_BUTTON_SIZE := Vector2(130, 40)


## A button that does something, reading [param text].
static func button(text: String, size := BUTTON_SIZE, font_size := 20) -> Button:
	var made := Button.new()
	made.text = text
	made.custom_minimum_size = size
	made.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dress(made, font_size)
	made.add_theme_stylebox_override(&"pressed", box(HOVER_BG_COLOR, ACCENT_COLOR, 2))
	return made


## A button that is one of a list down the left of a page, as wide as the list.
## In a [param group] it is a toggle, selected as the keyboard reaches it, as a
## character or an item is.
static func list_button(text: String, group: ButtonGroup = null) -> Button:
	var made := button(text, Vector2(0, 48), 18)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.clip_text = true
	made.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if group != null:
		made.toggle_mode = true
		made.button_group = group
		made.add_theme_stylebox_override(&"hover_pressed", box(HOVER_BG_COLOR, ACCENT_COLOR, 2))
		made.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
		made.add_theme_color_override(&"font_pressed_color", ACCENT_COLOR)
		made.add_theme_color_override(&"font_hover_pressed_color", ACCENT_COLOR)
		made.focus_entered.connect(func() -> void: made.button_pressed = true)
	return made


## Gives any [Button] the menus' look.
static func dress(made: Button, font_size: int) -> void:
	made.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	made.add_theme_font_size_override(&"font_size", font_size)
	made.add_theme_stylebox_override(&"normal", box(BG_COLOR, BORDER_COLOR, 1))
	made.add_theme_stylebox_override(&"hover", box(HOVER_BG_COLOR, ACCENT_COLOR, 1))
	made.add_theme_stylebox_override(&"pressed", box(HOVER_BG_COLOR, ACCENT_COLOR, 2))
	made.add_theme_stylebox_override(&"focus", box(Color.TRANSPARENT, ACCENT_COLOR, 2))
	made.add_theme_stylebox_override(&"disabled", box(BG_COLOR, BORDER_COLOR, 1))
	made.add_theme_color_override(&"font_disabled_color", DISABLED_COLOR)


static func label(text: String, font_size := 17, color := TEXT_COLOR) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_font_size_override(&"font_size", font_size)
	made.add_theme_color_override(&"font_color", color)
	return made


## Text that breaks into lines at the width it is given.
static func paragraph(text: String, font_size := 17, color := TEXT_COLOR) -> Label:
	var made := label(text, font_size, color)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return made


## A line across, or down with [param vertical].
static func rule(vertical := false) -> Separator:
	var made: Separator = VSeparator.new() if vertical else HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = BORDER_COLOR
	line.vertical = vertical
	made.add_theme_stylebox_override(&"separator", line)
	return made


## A thin bar of how far something has come, such as experience, [param size]
## at the least.
static func bar(size: Vector2) -> ProgressBar:
	var made := ProgressBar.new()
	made.custom_minimum_size = size
	made.show_percentage = false
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_stylebox_override(&"background", _bar_style(Color(0.06, 0.07, 0.1, 0.9), BORDER_COLOR))
	made.add_theme_stylebox_override(&"fill", _bar_style(ACCENT_COLOR, Color.TRANSPARENT))
	return made


static func _bar_style(color: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	return style


static func box(background: Color, edge: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(4)
	style.content_margin_left = 14
	style.content_margin_right = 14
	return style
