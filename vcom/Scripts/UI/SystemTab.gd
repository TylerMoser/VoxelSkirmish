## The pause menu's System tab: back to the game, the tile grid on or off, save,
## load, forfeit the match, or quit. Save and Load are shown but disabled until
## a battle can be saved. Everything else the player can set is on the main
## menu's Settings page, since a battle keeps what it began with.
class_name SystemTab
extends VBoxContainer

const NOTE := "The battle goes on while this menu is open."

## Asks the menu to close; the menu owns the pause, so it does the closing.
signal return_requested
## Asks the menu to give the battle up, once the player is sure.
signal forfeit_requested

const BUTTON_SIZE := Vector2(320, 52)

const BG_COLOR := Color(0.14, 0.15, 0.2, 0.95)
const HOVER_BG_COLOR := Color(0.18, 0.19, 0.25, 0.95)
const BORDER_COLOR := Color(0.3, 0.32, 0.4)
const ACCENT_COLOR := Color(1.0, 0.9, 0.55)

var _grid_button: Button
var _note: Label


func _init() -> void:
	name = "System"
	add_theme_constant_override(&"separation", 12)

	var return_button := _add_button("Return to Game")
	return_button.pressed.connect(return_requested.emit)

	_grid_button = _add_button("")
	_grid_button.tooltip_text = "Lines along the edges of the ground's tiles in combat. G toggles them there too."
	_grid_button.pressed.connect(_on_grid_pressed)
	show_grid_state()

	var save_button := _add_button("Save")
	save_button.disabled = true
	save_button.tooltip_text = "Not available yet."

	var load_button := _add_button("Load")
	load_button.disabled = true
	load_button.tooltip_text = "Not available yet."

	var forfeit_button := _add_button("Forfeit Match")
	forfeit_button.pressed.connect(forfeit_requested.emit)

	var exit_button := _add_button("Exit to Desktop")
	exit_button.tooltip_text = "Leaving during a battle forfeits it."
	exit_button.pressed.connect(_on_exit_pressed)

	_note = Label.new()
	_note.text = NOTE
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_font_size_override(&"font_size", 17)
	_note.add_theme_color_override(&"font_color", ACCENT_COLOR)
	_note.hide()
	add_child(_note)


## Labels the grid's button with whether the grid is on. The menu calls it as
## it opens, since G may have changed it in the meantime.
func show_grid_state() -> void:
	_grid_button.text = "Tile Grid: %s" % ("On" if TileGrid.shown else "Off")


## Says whether the game has stopped for the menu, which one with another player in
## it does not.
func show_running(goes_on: bool) -> void:
	_note.visible = goes_on


func _on_grid_pressed() -> void:
	TileGrid.toggle()
	show_grid_state()


func _on_exit_pressed() -> void:
	get_tree().quit()


func _add_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	button.size_flags_horizontal = SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override(&"font_size", 20)
	button.add_theme_stylebox_override(&"normal", _style(BG_COLOR, BORDER_COLOR, 1))
	button.add_theme_stylebox_override(&"hover", _style(HOVER_BG_COLOR, ACCENT_COLOR, 1))
	button.add_theme_stylebox_override(&"pressed", _style(HOVER_BG_COLOR, ACCENT_COLOR, 2))
	button.add_theme_stylebox_override(&"focus", _style(Color.TRANSPARENT, ACCENT_COLOR, 2))
	button.add_theme_stylebox_override(&"disabled", _style(BG_COLOR, BORDER_COLOR, 1))
	button.add_theme_color_override(&"font_disabled_color", Color(0.45, 0.46, 0.5))
	add_child(button)
	return button


static func _style(background: Color, edge: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(4)
	return style
