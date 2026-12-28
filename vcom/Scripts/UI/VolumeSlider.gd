## How loud one of the buses ([SoundBuses]) is: a slider, with the figure beside it. On the
## Settings page and the pause menu's Sound tab alike, and saved as it is moved. Letting
## go of it, or each press of an arrow key, plays something on that bus, to hear it by.
class_name VolumeSlider
extends HBoxContainer

## What one press of an arrow key changes it by, of a hundred.
const STEP := 5.0
## What each bus is heard by. The music and ambience need nothing: they are playing.
const SAMPLES := {
	SoundBuses.MASTER: &"confirm", SoundBuses.EFFECTS: &"wood_hit", SoundBuses.INTERFACE: &"menu_select",
	SoundBuses.AMBIENCE: &"day_call", SoundBuses.VOICES: &"man_2_effort",
}

var slider: HSlider

var _bus: StringName
var _figure: Label


func _init(bus: StringName) -> void:
	_bus = bus
	add_theme_constant_override(&"separation", 12)
	slider = HSlider.new()
	slider.max_value = 100.0
	slider.step = STEP
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.size_flags_vertical = SIZE_SHRINK_CENTER
	add_child(slider)
	_figure = MenuStyle.label("", 17)
	_figure.custom_minimum_size.x = 52
	_figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_figure)
	_show_volume()
	slider.value_changed.connect(_on_changed)
	slider.drag_ended.connect(_on_drag_ended)
	# The other of the two may have moved it since.
	visibility_changed.connect(_show_volume)


func _show_volume() -> void:
	slider.set_value_no_signal(SoundBuses.volume(_bus) * 100.0)
	_figure.text = "%d%%" % slider.value


func _on_changed(value: float) -> void:
	_figure.text = "%d%%" % value
	Settings.set_volume(_bus, value / 100.0)
	# Dragged, it is heard once it is let go.
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_play_sample()


func _on_drag_ended(changed: bool) -> void:
	if changed:
		_play_sample()


func _play_sample() -> void:
	if SAMPLES.has(_bus):
		Sounds.play(SAMPLES[_bus])
