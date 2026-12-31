## The player's settings ([code]Settings[/code]), a row each: their name, the
## window, the cameras, how battles look, and how loud everything is. Each takes hold, and is
## saved, as it is changed.
class_name SettingsPage
extends CenterContainer

const WIDTH := 720
const CONTROL_WIDTH := 300
## How tall a row is, and a volume's, and the gap between them: every one of them has to fit
## a window 720 high, where the frame has 553 for them.
const ROW_HEIGHT := 40
const SLIDER_HEIGHT := 28
const ROW_GAP := 7

var _name: TextEntry
var _resolutions: OptionButton
var _choices: Array[Vector2i] = []


func _init() -> void:
	name = "Settings"
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", ROW_GAP)
	add_child(column)

	_name = TextEntry.new(Settings.NAME_LENGTH, 18)
	_name.text = Settings.player_name
	# A blank name is not one: the last that was stays, and comes back.
	_name.text_changed.connect(func(_text: String) -> void:
		if not _name.entered().is_empty():
			Settings.player_name = _name.entered())
	_name.focus_exited.connect(func() -> void: _name.text = Settings.player_name)
	_add_row(column, "Player Name", _name)

	_resolutions = OptionButton.new()
	MenuStyle.dress(_resolutions, 18)
	_dress_list(_resolutions.get_popup())
	_resolutions.item_selected.connect(func(index: int) -> void: Settings.resolution = _choices[index])
	_add_row(column, "Resolution", _resolutions,
		"The window's size. In full screen, how finely battles are drawn, scaled up to fill the screen.")

	_add_switch(column, "Display Mode", &"fullscreen", "Full Screen", "Windowed")
	_add_switch(column, "Targeting Camera", &"targeting_camera", "On", "Off", CameraDirector.TARGETING_TIP)
	var often := OptionButton.new()
	MenuStyle.dress(often, 18)
	_dress_list(often.get_popup())
	for words in CameraDirector.OFTEN_NAMES:
		often.add_item(words)
	often.select(Settings.action_cameras)
	often.item_selected.connect(func(index: int) -> void: Settings.action_cameras = index as CameraDirector.Often)
	_add_row(column, "Action Cameras", often, CameraDirector.OFTEN_TIP)
	_add_switch(column, "Blood", &"blood", "On", "Off",
		"Wounds, blood spray and pools in combat. Off, battles are fought clean.")
	_add_switch(column, "Lamp Lights", &"area_lights", "Area", "Omni",
		"How lamps light battles at dusk and at night: Omni casts hard shadows; Area casts soft ones,"
		+ " and asks far more of the graphics card.")

	for bus: StringName in SoundBuses.DEFAULTS:
		_add_row(column, "%s Volume" % bus, VolumeSlider.new(bus), "", SLIDER_HEIGHT)


func _ready() -> void:
	_choices = Settings.resolutions()
	for size in _choices:
		_resolutions.add_item("%d x %d" % [size.x, size.y])
	_resolutions.select(_choices.find(Settings.resolution))


## On the second row, not the name, where every key would be typed.
func focus_selection() -> bool:
	_resolutions.grab_focus()
	return true


## What A does on a row, for the gamepad's prompts ([TabbedMenu]).
func gamepad_hint(focused: Control) -> Array:
	if focused is HSlider:
		return [[&"dpad_horizontal"], "Adjust"]
	return [[&"A"], "Change"] if focused is Button else []


## A row for a setting with two ways to be: a button saying which it is, that
## changes it to the other.
func _add_switch(column: Control, caption: String, setting: StringName, when_on: String, when_off: String, tip := "") -> void:
	var button := MenuStyle.button("", Vector2.ZERO, 18)
	button.text = when_on if Settings.get(setting) else when_off
	button.pressed.connect(func() -> void:
		Settings.set(setting, not Settings.get(setting))
		button.text = when_on if Settings.get(setting) else when_off)
	_add_row(column, caption, button, tip)


func _add_row(column: Control, caption: String, control: Control, tip := "", height := ROW_HEIGHT) -> void:
	var row := HBoxContainer.new()
	row.tooltip_text = tip
	control.tooltip_text = tip
	var label := MenuStyle.label(caption, 18, MenuStyle.CAPTION_COLOR)
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(label)
	control.custom_minimum_size = Vector2(CONTROL_WIDTH, height)
	control.size_flags_horizontal = SIZE_SHRINK_END
	row.add_child(control)
	column.add_child(row)


static func _dress_list(popup: PopupMenu) -> void:
	var panel := MenuStyle.box(Color(MenuStyle.BG_COLOR, 1.0), MenuStyle.BORDER_COLOR, 1)
	panel.set_content_margin_all(6)
	popup.add_theme_stylebox_override(&"panel", panel)
	popup.add_theme_stylebox_override(&"hover", MenuStyle.box(MenuStyle.HOVER_BG_COLOR, MenuStyle.ACCENT_COLOR, 1))
	popup.add_theme_font_size_override(&"font_size", 17)
	popup.add_theme_color_override(&"font_color", MenuStyle.TEXT_COLOR)
