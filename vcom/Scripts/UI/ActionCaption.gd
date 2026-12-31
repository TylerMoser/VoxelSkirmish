## What an action on the action bar is, over the bar: the buttons are only icons, as
## XCOM 2's are, so this says in words what the one under the mouse, or the one that
## is up, is called and does. An action that cannot be taken now says why not, and one
## that is up, with the keyboard in use, which key goes ahead with it (the gamepad's
## prompts have their own place: [ControlHints]). For one that has only to be confirmed
## that is a button ([ConfirmButton]), or the mouse would have nothing to click.
##
## One that is a choice of several things has them here, a line each, the one picked edged in the accent
## ([method UnitAction.choices]).
##
## The [ActionBar] owns it and says what it shows.
class_name ActionCaption
extends PanelContainer

## Its button was clicked: carry out the action that is up.
signal confirmed
## The choice [param index] along was clicked.
signal picked(index: int)

const WIDTH := 430.0
const BG_COLOR := Color(0.1, 0.11, 0.15, 0.88)
const BORDER_COLOR := Color(0.3, 0.32, 0.4)
const NAME_COLOR := Color(1.0, 0.9, 0.55)
const TEXT_COLOR := Color(0.85, 0.86, 0.9)
const REASON_COLOR := Color(1.0, 0.6, 0.45)

var _name: Label
var _confirm: HBoxContainer
var _confirm_words: Label
var _button: ConfirmButton
var _words: Label
var _reason: Label
var _choices: VBoxContainer


func _init() -> void:
	name = &"ActionCaption"
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	set_anchors_preset(PRESET_CENTER_BOTTOM)
	grow_horizontal = GROW_DIRECTION_BOTH
	grow_vertical = GROW_DIRECTION_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = BG_COLOR
	style.border_color = BORDER_COLOR
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 5
	style.content_margin_bottom = 6
	add_theme_stylebox_override(&"panel", style)

	var rows := VBoxContainer.new()
	rows.mouse_filter = MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override(&"separation", 2)
	add_child(rows)
	var top := HBoxContainer.new()
	top.mouse_filter = MOUSE_FILTER_IGNORE
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override(&"separation", 16)
	rows.add_child(top)
	_name = _label(17, NAME_COLOR)
	top.add_child(_name)
	_confirm = HBoxContainer.new()
	_confirm.mouse_filter = MOUSE_FILTER_IGNORE
	_confirm.add_theme_constant_override(&"separation", 6)
	top.add_child(_confirm)
	_confirm.add_child(KeyCap.new(KeyCap.label_of(&"confirm_action")))
	_confirm_words = _label(14, TEXT_COLOR)
	_confirm.add_child(_confirm_words)
	_button = ConfirmButton.new(true)
	_button.pressed.connect(confirmed.emit)
	top.add_child(_button)
	_words = _paragraph(TEXT_COLOR)
	rows.add_child(_words)
	_choices = VBoxContainer.new()
	_choices.mouse_filter = MOUSE_FILTER_IGNORE
	_choices.add_theme_constant_override(&"separation", 3)
	rows.add_child(_choices)
	_reason = _paragraph(REASON_COLOR)
	rows.add_child(_reason)


## Shows [param action] as it is for [param unit]: just its name if [param briefly],
## else what it does as well, with why it cannot be taken now, if it cannot, and
## [param confirm], what the confirming key does, if anything, or the button for an action
## that has one ([member UnitAction.has_button]).
func show_action(action: UnitAction, unit: Unit, briefly: bool, why_not: String, confirm: String) -> void:
	_name.text = action.title(unit)
	_words.text = action.describe(unit)
	_words.visible = not briefly
	_reason.text = why_not
	_reason.visible = not why_not.is_empty()
	_confirm_words.text = confirm
	_confirm.visible = not confirm.is_empty() and not action.has_button
	_button.words = confirm
	_button.visible = not confirm.is_empty() and action.has_button
	_show_choices(action, unit)
	# Shrunk to the middle of its bottom edge, to take the size of what it says now.
	offset_left = 0.0
	offset_right = 0.0
	offset_top = offset_bottom


func _show_choices(action: UnitAction, unit: Unit) -> void:
	for old in _choices.get_children():
		_choices.remove_child(old)
		old.queue_free()
	var offered := action.choices(unit)
	for index in offered.size():
		var choice := Choice.new(offered[index][0], offered[index][1], index == action.chosen())
		choice.pressed.connect(picked.emit.bind(index))
		_choices.add_child(choice)
	_choices.visible = not offered.is_empty()


func _label(font_size: int, color: Color) -> Label:
	var label := MenuStyle.label("", font_size, color)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label


func _paragraph(color: Color) -> Label:
	var label := MenuStyle.paragraph("", 14, color)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size.x = WIDTH
	return label


## One of the things there are to choose between: its name, and what it does beside it.
class Choice extends PanelContainer:
	signal pressed

	const NAME_WIDTH := 78.0
	const COLOR := Color(0.16, 0.17, 0.22, 0.95)
	const HOVER_COLOR := Color(0.24, 0.26, 0.33, 0.95)

	var _style := StyleBoxFlat.new()

	func _init(title: String, words: String, is_picked: bool) -> void:
		mouse_filter = MOUSE_FILTER_PASS
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		_style.bg_color = COLOR
		_style.border_color = NAME_COLOR if is_picked else BORDER_COLOR
		# As wide either way, or picking one would move the rest.
		_style.set_border_width_all(2 if is_picked else 1)
		_style.set_corner_radius_all(4)
		_style.set_content_margin_all(4)
		_style.content_margin_left = 9
		_style.content_margin_right = 9
		add_theme_stylebox_override(&"panel", _style)
		var line := HBoxContainer.new()
		line.mouse_filter = MOUSE_FILTER_IGNORE
		line.add_theme_constant_override(&"separation", 10)
		add_child(line)
		var named := MenuStyle.label(title, 15, NAME_COLOR if is_picked else TEXT_COLOR)
		named.mouse_filter = MOUSE_FILTER_IGNORE
		named.custom_minimum_size.x = NAME_WIDTH
		line.add_child(named)
		var said := MenuStyle.paragraph(words, 14, TEXT_COLOR)
		said.mouse_filter = MOUSE_FILTER_IGNORE
		said.size_flags_horizontal = SIZE_EXPAND_FILL
		line.add_child(said)
		mouse_entered.connect(func() -> void: _style.bg_color = HOVER_COLOR)
		mouse_exited.connect(func() -> void: _style.bg_color = COLOR)

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
			accept_event()
			pressed.emit()
