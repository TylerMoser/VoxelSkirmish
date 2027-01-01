## A box to write several paragraphs into, in the menus' look: what a [TextEntry]
## is to a line. The mouse, a real keyboard and its shortcuts work in it as in any
## text box, but for what a menu needs of it. Tab moves on to the next control, as
## everywhere else. Esc leaves it for the tabs it is under, and so does up from the
## very start, since the arrow keys are otherwise its own; Esc again is the menu's.
##
## The gamepad writes in it on an [OnScreenKeyboard], which A opens, and scrolls it
## with up and down until there is no more to see that way. One that cannot be
## written in ([member editable] false) scrolls so with the keyboard too.
class_name TextArea
extends TextEdit

const BG_COLOR := Color(0.06, 0.07, 0.1, 0.9)
const FONT_SIZE := 18
const LINE_SPACING := 5
const PADDING := 12.0
## Rows of text up or down scrolls at a time.
const SCROLL_ROWS := 3
## Marks that may stand between a sentence and its first letter, or its last mark
## and the space after it.
const QUOTES := "\"'()"

## Any character can be written here; for the on-screen keyboard, which asks
## ([member TextEntry.allowed]).
var allowed := ""

## While the gamepad is writing in it.
var _keyboard: OnScreenKeyboard
## Whether nobody has been in it yet since it was given its text ([method _go_in]).
var _untouched := true
## Its box, whose margins make room for the on-screen keyboard ([method make_room]).
var _box := MenuStyle.box(BG_COLOR, MenuStyle.BORDER_COLOR, 1)


func _init() -> void:
	wrap_mode = LINE_WRAPPING_BOUNDARY
	tab_input_mode = false
	caret_multiple = false
	caret_blink = true
	_box.set_content_margin_all(PADDING)
	add_theme_stylebox_override(&"normal", _box)
	add_theme_stylebox_override(&"read_only", _box)
	add_theme_stylebox_override(&"focus", MenuStyle.box(Color.TRANSPARENT, MenuStyle.ACCENT_COLOR, 1))
	add_theme_font_size_override(&"font_size", FONT_SIZE)
	add_theme_constant_override(&"line_spacing", LINE_SPACING)
	add_theme_color_override(&"font_color", MenuStyle.TEXT_COLOR)
	add_theme_color_override(&"font_readonly_color", MenuStyle.TEXT_COLOR)
	add_theme_color_override(&"font_placeholder_color", MenuStyle.MUTED_COLOR)
	add_theme_color_override(&"caret_color", MenuStyle.ACCENT_COLOR)
	add_theme_color_override(&"selection_color", Color(MenuStyle.ACCENT_COLOR, 0.3))
	focus_exited.connect(close_keyboard)


func _ready() -> void:
	InputDevice.watch(_on_device_changed)


## Shows [param words] from their beginning, in place of whatever was there, which
## undoing does not bring back.
func show_text(words: String) -> void:
	text = words
	clear_undo_history()
	scroll_vertical = 0.0
	_untouched = true


## Takes the keyboard. False when there is nothing to do here: it cannot be written
## in, and all of it shows.
func focus_selection() -> bool:
	if not editable and _furthest() <= 0.0:
		return false
	grab_focus()
	# The gamepad may only be here to read, until it asks for a keyboard.
	if editable and not InputDevice.gamepad:
		_go_in()
	return true


## Puts a keyboard on the screen to write with the gamepad where the caret is.
## Nothing is selected first, as a line is: a letter would replace all of it.
func open_keyboard() -> void:
	if _keyboard != null or not editable:
		return
	_keyboard = OnScreenKeyboard.new(self)
	add_child(_keyboard)
	_go_in()


func close_keyboard() -> void:
	if _keyboard == null:
		return
	var closing := _keyboard
	_keyboard = null
	remove_child(closing)
	closing.queue_free()
	make_room(0.0, 0.0)


## Keeps the text clear of the top [param above] and the bottom [param below] of
## the box, which the on-screen keyboard covers, and the caret in what is left.
func make_room(above: float, below: float) -> void:
	var top := PADDING + maxf(above, 0.0)
	var bottom := PADDING + maxf(below, 0.0)
	if is_equal_approx(_box.content_margin_top, top) and is_equal_approx(_box.content_margin_bottom, bottom):
		return
	_box.content_margin_top = top
	_box.content_margin_bottom = bottom
	# Once it has been laid out again.
	adjust_viewport_to_caret.call_deferred()


## Writes [param letters] at the caret, over whatever is selected.
func put(letters: String) -> void:
	insert_text_at_caret(letters)


## Erases what is selected, or else the letter before the caret.
func erase_back() -> void:
	backspace()


## Moves the caret [param step] letters along, over the ends of paragraphs. From a
## selection, to the end of it on that side.
func step_caret(step: int) -> void:
	var line := get_caret_line()
	var column := get_caret_column() + step
	if has_selection():
		line = get_selection_from_line() if step < 0 else get_selection_to_line()
		column = get_selection_from_column() if step < 0 else get_selection_to_column()
		deselect()
	elif column < 0 and line > 0:
		line -= 1
		column = get_line(line).length()
	elif column > get_line(line).length() and line + 1 < get_line_count():
		line += 1
		column = 0
	set_caret_line(line)
	set_caret_column(column)


## Moves the caret a row up or down ([param step] -1 or 1), a paragraph being as
## many rows as it is broken into.
func step_row(step: int) -> void:
	deselect()
	var line := get_caret_line()
	var row := get_caret_wrap_index() + step
	if row < 0:
		if line == 0:
			return
		line -= 1
		row = get_line_wrap_count(line)
	elif row > get_line_wrap_count(line):
		if line + 1 >= get_line_count():
			return
		line += 1
		row = 0
	set_caret_line(line, true, true, row)


## Whether what is written next begins a sentence, a selection it would replace
## counting as gone.
func wants_capital() -> bool:
	var line := get_selection_from_line() if has_selection() else get_caret_line()
	var column := get_selection_from_column() if has_selection() else get_caret_column()
	var before := get_line(line).left(column).rstrip(QUOTES)
	if before.is_empty():
		return true
	if not before.ends_with(" "):
		return false
	before = before.rstrip(QUOTES + " ")
	return before.is_empty() or before.right(1) in ".!?"


## Never waited on for anything: it can always be left as it is.
func can_finish() -> bool:
	return true


## Done with the on-screen keyboard: puts it away.
func finish() -> void:
	close_keyboard()


## What the gamepad's prompts say while it has the focus ([TabbedMenu]).
func gamepad_hint(_focused: Control) -> Array:
	return [[&"A"], "Write"] if editable else [[&"dpad_vertical"], "Scroll"]


## Shows the caret, to write there: after the last of the text the first time, to go
## on with it, and then wherever it was left. It is not put there any sooner, as the
## box scrolls to it whenever it is laid out, and would open at the end.
func _go_in() -> void:
	if _untouched:
		_untouched = false
		set_caret_line(get_line_count() - 1)
		set_caret_column(get_line(get_caret_line()).length())
	adjust_viewport_to_caret()


# Before the box's own handling of the event, which accepting it stops.
func _gui_input(event: InputEvent) -> void:
	var by_pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	if event is InputEventMouseButton:
		# A click puts the caret where it is meant to be.
		_untouched = false
	if by_pad and _keyboard != null:
		accept_event()
		_keyboard.take(event)
	elif by_pad and editable and event is InputEventJoypadButton and event.is_action_pressed(&"ui_accept"):
		accept_event()
		open_keyboard()
	elif by_pad or (event is InputEventKey and not editable):
		_scroll_with(event)
	elif event is InputEventKey:
		var at_start := get_caret_line() == 0 and get_caret_column() == 0 and not has_selection()
		if event.is_action_pressed(&"cancel_action") or (at_start and event.is_action_pressed(&"ui_up")):
			accept_event()
			_leave()


## Up and down scroll, as far as there is more to see. Then up goes back to the
## tabs, and the gamepad's down on to whatever is under this. From the keyboard, which
## only scrolls what cannot be written in, so do the keys for a page and for either
## end; and none of these, left and right neither, is left to the box, which would
## move a caret nobody sees and scroll to that.
func _scroll_with(event: InputEvent) -> void:
	var by_key := event is InputEventKey
	var up := event.is_action_pressed(&"ui_up", true)
	var to := scroll_vertical
	if up:
		to -= SCROLL_ROWS
	elif event.is_action_pressed(&"ui_down", true):
		to += SCROLL_ROWS
	elif by_key and event.is_action_pressed(&"ui_page_up", true):
		to -= get_v_scroll_bar().page
	elif by_key and event.is_action_pressed(&"ui_page_down", true):
		to += get_v_scroll_bar().page
	elif by_key and event.is_action_pressed(&"ui_home"):
		to = 0.0
	elif by_key and event.is_action_pressed(&"ui_end"):
		to = _furthest()
	elif not by_key or not (event.is_action(&"ui_left") or event.is_action(&"ui_right")):
		return
	# A stick goes on saying where it is all the while it is pushed.
	if event is InputEventJoypadMotion and not Input.is_action_just_pressed(&"ui_up" if up else &"ui_down"):
		return
	to = clampf(to, 0.0, _furthest())
	if not is_equal_approx(to, scroll_vertical):
		scroll_vertical = to
		accept_event()
	elif up:
		accept_event()
		_leave()
	elif by_key:
		accept_event()


## Gives the keyboard to the row of tabs this is under.
func _leave() -> void:
	var node := get_parent()
	while node != null and not (node is TabContainer):
		node = node.get_parent()
	if node != null:
		(node as TabContainer).get_tab_bar().grab_focus()
	else:
		release_focus()


func _furthest() -> float:
	var bar := get_v_scroll_bar()
	return maxf(bar.max_value - bar.page, 0.0)


func _on_device_changed(gamepad: bool) -> void:
	if not gamepad:
		close_keyboard()
