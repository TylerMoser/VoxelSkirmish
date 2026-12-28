## The pause menu's Sound tab: the Settings page's volumes, within reach of a battle.
class_name SoundTab
extends CenterContainer

const WIDTH := 640
const SLIDER_WIDTH := 340
const ROW_HEIGHT := 40

var _first: VolumeSlider


func _init() -> void:
	name = "Sound"
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", 14)
	add_child(column)
	for bus: StringName in SoundBuses.DEFAULTS:
		var row := HBoxContainer.new()
		var label := MenuStyle.label("%s Volume" % bus, 20, MenuStyle.CAPTION_COLOR)
		label.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(label)
		var volume := VolumeSlider.new(bus)
		volume.custom_minimum_size = Vector2(SLIDER_WIDTH, ROW_HEIGHT)
		row.add_child(volume)
		column.add_child(row)
		if _first == null:
			_first = volume


func focus_selection() -> bool:
	_first.slider.grab_focus()
	return true


## What the d-pad does on a row, for the gamepad's prompts ([TabbedMenu]).
func gamepad_hint(focused: Control) -> Array:
	return [[&"dpad_horizontal"], "Adjust"] if focused is HSlider else []
