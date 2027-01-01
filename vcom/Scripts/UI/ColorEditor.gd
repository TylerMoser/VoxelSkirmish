## Chooses a colour: a slider each for its hue, its saturation and its brightness
## ([ColorSlider]), and its code, "#2C563A", to type or paste one exactly. Everything in
## it works with the mouse, the keyboard or the gamepad alone, where Godot's own colour
## picker wants a mouse.
##
## It only says what was chosen; [method show_color] shows it another to start from.
class_name ColorEditor
extends VBoxContainer

## The player has chosen [param color]: many times over while a slider is dragged.
signal changed(color: Color)

const CAPTION_WIDTH := 92
const FIGURE_WIDTH := 46
const CODE_LENGTH := 7
const HEX := "0123456789ABCDEF"
## How far one press of an arrow key moves a slider, which goes on while it is held: degrees
## round for the hue, hundredths for the other two.
const HUE_STEP := 2.0
const STEP := 1.0

var _hue: ColorSlider
var _saturation: ColorSlider
var _brightness: ColorSlider
var _code: TextEntry
var _figures: Array[Label] = []
## Apart from the sliders, which are in whole steps, and from the colour, in which a
## grey has no hue to go back to and black no saturation either.
var _h := 0.0
var _s := 0.0
var _v := 0.0


func _init() -> void:
	add_theme_constant_override(&"separation", 10)
	_hue = _add_slider("Hue", 360.0, HUE_STEP, func(value: float) -> void: _h = value / 360.0)
	_saturation = _add_slider("Saturation", 100.0, STEP, func(value: float) -> void: _s = value / 100.0)
	_brightness = _add_slider("Brightness", 100.0, STEP, func(value: float) -> void: _v = value / 100.0)
	_code = TextEntry.new(CODE_LENGTH, 17)
	_code.custom_minimum_size.y = 36
	_code.allowed = "#" + HEX
	_code.size_flags_horizontal = SIZE_EXPAND_FILL
	_code.text_changed.connect(_on_code_typed)
	# One left half typed is not one: it says the colour there is again.
	_code.focus_exited.connect(_show_code)
	_code.gui_input.connect(_on_code_input)
	_add_row("Color Code", _code)


## Shows [param color], to be changed from there.
func show_color(color: Color) -> void:
	_take(color)
	_show_sliders()
	_show_code()


## Gives the keyboard to the first of its sliders.
func focus_first() -> void:
	_hue.grab_focus()


## The first thing in it and the last, for whatever is over and under it to lead to.
func ends() -> Array[Control]:
	return [_hue, _code]


func color() -> Color:
	return Color.from_hsv(_h, _s, _v)


func _take(from: Color) -> void:
	_v = from.v
	if from.v > 0.0:
		_s = from.s
		if from.s > 0.0:
			_h = from.h


func _show_sliders() -> void:
	_hue.set_value_no_signal(_h * 360.0)
	_saturation.set_value_no_signal(_s * 100.0)
	_brightness.set_value_no_signal(_v * 100.0)
	var round_it := PackedColorArray()
	for sixth in 7:
		round_it.append(Color.from_hsv(sixth / 6.0, 1.0, 1.0))
	_hue.track = round_it
	_saturation.track = [Color.from_hsv(_h, 0.0, _v), Color.from_hsv(_h, 1.0, _v)]
	_brightness.track = [Color.BLACK, Color.from_hsv(_h, _s, 1.0)]
	_figures[0].text = "%d°" % roundi(_h * 360.0)
	_figures[1].text = "%d%%" % roundi(_s * 100.0)
	_figures[2].text = "%d%%" % roundi(_v * 100.0)


func _show_code() -> void:
	_code.text = "#" + color().to_html(false).to_upper()


func _on_slid(value: float, take: Callable) -> void:
	take.call(value)
	_show_sliders()
	_show_code()
	changed.emit(color())


func _on_code_typed(typed: String) -> void:
	var digits := ""
	for letter in typed.to_upper():
		if HEX.contains(letter):
			digits += letter
	var tidy := ("#" if typed.begins_with("#") else "") + digits
	if tidy != typed:
		var caret := _code.caret_column
		_code.text = tidy
		_code.caret_column = mini(caret, tidy.length())
	if digits.length() == 6:
		_take(Color.html(digits))
		_show_sliders()
		changed.emit(color())


## Has up and down lead out of the code, as out of a slider: a line being typed in keeps
## them to itself. Not from under an [OnScreenKeyboard], which wants them.
func _on_code_input(event: InputEvent) -> void:
	if OnScreenKeyboard.showing != null:
		return
	for side: Side in [SIDE_TOP, SIDE_BOTTOM]:
		if event.is_action_pressed(&"ui_up" if side == SIDE_TOP else &"ui_down", true):
			var next := _code.find_valid_focus_neighbor(side)
			if next != null:
				next.grab_focus()
			_code.accept_event()


func _add_slider(caption: String, most: float, by: float, take: Callable) -> ColorSlider:
	var slider := ColorSlider.new(most, by)
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.size_flags_vertical = SIZE_SHRINK_CENTER
	slider.value_changed.connect(_on_slid.bind(take))
	var figure := MenuStyle.label("", 16)
	figure.custom_minimum_size.x = FIGURE_WIDTH
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_figures.append(figure)
	_add_row(caption, slider).add_child(figure)
	return slider


func _add_row(caption: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := MenuStyle.label(caption, 16, MenuStyle.CAPTION_COLOR)
	label.custom_minimum_size.x = CAPTION_WIDTH
	row.add_child(label)
	row.add_child(control)
	add_child(row)
	return row
