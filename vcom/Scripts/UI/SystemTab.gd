## The pause menu's System tab: back to the game, the tile grid on or off, the cameras,
## save, load, forfeit the match, or quit. Save and Load are shown but disabled until
## a battle can be saved. The cameras are on the main menu's Settings page too, and can be
## changed here because each attack asks after them afresh; everything else the player can
## set is only there, since a battle keeps what it began with.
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
var _targeting_button: Button
var _action_button: Button
var _note: Label


func _init() -> void:
	name = "System"
	add_theme_constant_override(&"separation", 12)

	var return_button := _add_button("Return to Game")
	return_button.pressed.connect(return_requested.emit)

	_grid_button = _add_button("")
	_grid_button.tooltip_text = "Lines along the edges of the ground's tiles in combat. G toggles them there too."
	_grid_button.pressed.connect(_on_grid_pressed)
	_targeting_button = _add_button("")
	_targeting_button.tooltip_text = CameraDirector.TARGETING_TIP
	_targeting_button.pressed.connect(_on_targeting_pressed)
	_action_button = _add_button("")
	_action_button.tooltip_text = CameraDirector.OFTEN_TIP
	_action_button.pressed.connect(_on_action_pressed)
	show_state()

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


## Labels the grid's button and the cameras' with how they are set. The menu calls it as
## it opens, since G, or the main menu's page, may have changed them in the meantime.
func show_state() -> void:
	_grid_button.text = "Tile Grid: %s" % ("On" if TileGrid.shown else "Off")
	_targeting_button.text = "Targeting Camera: %s" % ("On" if CameraDirector.targeting else "Off")
	_action_button.text = "Action Cameras: %s" % CameraDirector.OFTEN_NAMES[CameraDirector.often]


## Says whether the game has stopped for the menu, which one with another player in
## it does not.
func show_running(goes_on: bool) -> void:
	_note.visible = goes_on


func _on_grid_pressed() -> void:
	TileGrid.toggle()
	show_state()


func _on_targeting_pressed() -> void:
	Settings.targeting_camera = not Settings.targeting_camera
	show_state()


## On to the next of them, and from the last to the first.
func _on_action_pressed() -> void:
	Settings.action_cameras = (Settings.action_cameras + 1) % CameraDirector.Often.size() as CameraDirector.Often
	show_state()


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
