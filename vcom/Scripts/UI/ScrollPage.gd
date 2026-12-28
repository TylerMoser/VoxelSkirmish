## A page of a menu there is only something to read on, scrolling once it is taller
## than its room: with the mouse wheel or its bar, and with up and down on the
## keyboard or the gamepad once it has the focus, which it takes only while there is
## something to scroll to. Up at the very top goes back to the tabs over it.
class_name ScrollPage
extends ScrollContainer

## Pixels up or down scrolls.
const STEP := 72
## Kept clear of the scroll bar.
const GUTTER := 14

var _margin: MarginContainer


func _init(title: String) -> void:
	name = title
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_margin = MarginContainer.new()
	_margin.size_flags_horizontal = SIZE_EXPAND_FILL
	_margin.add_theme_constant_override(&"margin_right", GUTTER)
	add_child(_margin)


## Puts [param content] on the page.
func show_content(content: Control) -> void:
	content.size_flags_horizontal = SIZE_EXPAND_FILL
	_margin.add_child(content)


## Moves the keyboard on to the page, to scroll it. False when it all shows already.
func focus_selection() -> bool:
	if _furthest() <= 0:
		return false
	focus_mode = FOCUS_ALL
	grab_focus()
	return true


## What the gamepad's prompts say while the page has the focus ([TabbedMenu]).
func gamepad_hint(_focused: Control) -> Array:
	return [[&"dpad_vertical"], "Scroll"]


func _gui_input(event: InputEvent) -> void:
	var step := 0
	if event.is_action_pressed(&"ui_down", true):
		step = STEP
	elif event.is_action_pressed(&"ui_up", true):
		step = -STEP
	if step == 0 or (step < 0 and scroll_vertical <= 0):
		return
	scroll_vertical = clampi(scroll_vertical + step, 0, _furthest())
	accept_event()


func _notification(what: int) -> void:
	# Nothing to find by the arrow keys but from the tabs.
	if what == NOTIFICATION_FOCUS_EXIT:
		focus_mode = FOCUS_NONE


func _furthest() -> int:
	var bar := get_v_scroll_bar()
	return maxi(ceili(bar.max_value - bar.page), 0)
