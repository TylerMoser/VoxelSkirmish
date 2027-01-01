## A box to type a line into (more than one is a [TextArea]'s), in the menus' look, minding three things a plain
## [LineEdit] does not. The gamepad types into it on an [OnScreenKeyboard], which
## A opens, and which opens by itself where the line is what is being asked for
## ([method start]); every gamepad event is then the keyboard's.
## Esc leaves it and carries on to whatever the menu does with Esc, where a plain
## one takes the first press for itself. And a key already held down as it takes
## the keyboard types nothing until it is let go, so the Enter that was held to
## hire someone does not also accept their name.
class_name TextEntry
extends LineEdit

const BG_COLOR := Color(0.06, 0.07, 0.1, 0.9)

## The only characters it is for, or empty for any. The on-screen keyboard greys
## the others out; a real one can still type them, so whoever sets this tidies
## what is typed as well.
var allowed := ""

## While the gamepad is typing into it.
var _keyboard: OnScreenKeyboard
## Whether a key held since before it had the keyboard may still be repeating.
var _held_over := true


func _init(length: int, font_size := 20) -> void:
	max_length = length
	custom_minimum_size.y = 44
	select_all_on_focus = true
	caret_blink = true
	add_theme_font_size_override(&"font_size", font_size)
	add_theme_color_override(&"font_color", MenuStyle.TEXT_COLOR)
	add_theme_color_override(&"caret_color", MenuStyle.ACCENT_COLOR)
	add_theme_color_override(&"selection_color", Color(MenuStyle.ACCENT_COLOR, 0.3))
	add_theme_stylebox_override(&"normal", MenuStyle.box(BG_COLOR, MenuStyle.BORDER_COLOR, 1))
	add_theme_stylebox_override(&"focus", MenuStyle.box(Color.TRANSPARENT, MenuStyle.ACCENT_COLOR, 1))
	focus_entered.connect(func() -> void: _held_over = true)
	focus_exited.connect(close_keyboard)


func _ready() -> void:
	InputDevice.watch(_on_device_changed)


## Takes the keyboard with everything selected, ready to be typed over, and with
## the gamepad in use puts one on the screen.
func start() -> void:
	grab_focus()
	edit()
	select_all()
	if InputDevice.gamepad:
		open_keyboard()


## Puts a keyboard on the screen to type into it with the gamepad, everything
## selected as [method start] has it.
func open_keyboard() -> void:
	if _keyboard != null:
		return
	edit()
	select_all()
	_keyboard = OnScreenKeyboard.new(self)
	add_child(_keyboard)


func close_keyboard() -> void:
	if _keyboard == null:
		return
	var closing := _keyboard
	_keyboard = null
	remove_child(closing)
	closing.queue_free()


## Types [param letters] at the caret, over whatever is selected.
func put(letters: String) -> void:
	_erase_selection()
	insert_text_at_caret(letters)
	text_changed.emit(text)


## Erases what is selected, or else the letter before the caret.
func erase_back() -> void:
	if not _erase_selection() and caret_column > 0:
		delete_text(caret_column - 1, caret_column)
	text_changed.emit(text)


## Moves the caret [param step] letters along. From a selection, to the end of
## it on that side.
func step_caret(step: int) -> void:
	if has_selection():
		var to := get_selection_from_column() if step < 0 else get_selection_to_column()
		deselect()
		caret_column = to
	else:
		caret_column += step


## Whether what is typed next begins a word, as each of a name's has a capital, a
## selection it would replace counting as gone.
func wants_capital() -> bool:
	var at := get_selection_from_column() if has_selection() else caret_column
	return at == 0 or text[at - 1] == " "


## Whether what is typed can be left as it is: not a blank line somebody is
## waiting for.
func can_finish() -> bool:
	return not text_submitted.has_connections() or not entered().is_empty()


## Done with the on-screen keyboard: puts it away and accepts the line, as Enter
## does.
func finish() -> void:
	close_keyboard()
	text_submitted.emit(text)


## What has been typed, less any space round it.
func entered() -> String:
	return text.strip_edges()


## What A does, for the gamepad's prompts ([TabbedMenu]).
func gamepad_hint(_focused: Control) -> Array:
	return [[&"A"], "Type"]


func _gui_input(event: InputEvent) -> void:
	if _keyboard != null and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		# First, as it may close the dialog this is in.
		accept_event()
		_keyboard.take(event)
		return
	if event is InputEventKey and _held_over:
		if event.is_echo():
			accept_event()
			return
		_held_over = false
	if event.is_action_pressed(&"cancel_action"):
		unedit()
	elif event is InputEventJoypadButton and event.is_action_pressed(&"ui_accept"):
		accept_event()
		open_keyboard()


func _on_device_changed(gamepad: bool) -> void:
	if not gamepad:
		close_keyboard()


func _erase_selection() -> bool:
	if not has_selection():
		return false
	delete_text(get_selection_from_column(), get_selection_to_column())
	deselect()
	return true
