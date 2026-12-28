## A question asked over a menu: a title, a note under it if there is more to
## say, a line to type if a name is wanted ([method ask_for]), and a button to go
## ahead beside one to cancel. Shown with [method TabbedMenu.show_dialog].
##
## It closes itself once answered, giving the keyboard back to whatever had it.
## Until then the keyboard stays among its own controls and every other key is
## taken, so nothing behind it answers. Esc and B cancel; Enter in the line goes
## ahead, unless it is blank.
class_name MenuDialog
extends Control

## Go ahead, with what was typed: never blank if something was asked for.
signal confirmed(text: String)

const WIDTH := 460
const DIM_COLOR := Color(0.0, 0.0, 0.0, 0.5)
const PANEL_COLOR := Color(0.1, 0.11, 0.15, 1.0)

var _entry: TextEntry
var _box: VBoxContainer
var _confirm: Button
var _cancel: Button
## What had the keyboard before it opened.
var _before: Control
var _answered := false


func _init(title: String, confirm_text: String, note := "") -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	# Swallows clicks, so nothing behind it can be picked.
	var dim := ColorRect.new()
	dim.color = DIM_COLOR
	dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dim)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(PRESET_FULL_RECT)
	add_child(middle)

	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = WIDTH
	var style := MenuStyle.box(PANEL_COLOR, MenuStyle.BORDER_COLOR, 1)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override(&"panel", style)
	middle.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override(&"separation", 16)
	panel.add_child(_box)
	_box.add_child(MenuStyle.paragraph(title, 22))
	if not note.is_empty():
		_box.add_child(MenuStyle.paragraph(note, 16, MenuStyle.CAPTION_COLOR))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override(&"separation", 12)
	_box.add_child(row)
	_cancel = MenuStyle.button("Cancel", MenuStyle.SMALL_BUTTON_SIZE, 17)
	_cancel.pressed.connect(cancel)
	row.add_child(_cancel)
	_confirm = MenuStyle.button(confirm_text, MenuStyle.SMALL_BUTTON_SIZE, 17)
	_confirm.pressed.connect(_go_ahead)
	row.add_child(_confirm)


## Has it ask for a line of at most [param length] letters, [param suggestion]
## there to be accepted or typed over. Before it is shown.
func ask_for(suggestion: String, length: int) -> MenuDialog:
	_entry = TextEntry.new(length)
	_entry.text = suggestion
	_entry.text_changed.connect(func(_text: String) -> void: _confirm.disabled = _entry.entered().is_empty())
	_entry.text_submitted.connect(func(_text: String) -> void: _go_ahead())
	_box.add_child(_entry)
	_box.move_child(_entry, -2)
	_confirm.disabled = _entry.entered().is_empty()
	return self


## Closes it, nothing done.
func cancel() -> void:
	if not _answered:
		Sounds.play(&"menu_back")
		_close()


func _ready() -> void:
	_before = get_viewport().gui_get_focus_owner()
	# The arrow keys and Tab go round its own controls and nowhere else.
	var row: Array[Control] = [_cancel, _confirm]
	var above: Control = _entry
	for i in row.size():
		var control := row[i]
		control.focus_neighbor_left = control.get_path_to(row[maxi(i - 1, 0)])
		control.focus_neighbor_right = control.get_path_to(row[mini(i + 1, row.size() - 1)])
		control.focus_neighbor_top = control.get_path_to(above if above != null else control)
		control.focus_neighbor_bottom = control.get_path_to(control)
	if _entry != null:
		_entry.focus_neighbor_top = ^"."
		_entry.focus_neighbor_left = ^"."
		_entry.focus_neighbor_right = ^"."
		_entry.focus_neighbor_bottom = _entry.get_path_to(_confirm)
	var ring: Array[Control] = [_cancel, _confirm]
	if _entry != null:
		ring.push_front(_entry)
	for i in ring.size():
		ring[i].focus_next = ring[i].get_path_to(ring[(i + 1) % ring.size()])
		ring[i].focus_previous = ring[i].get_path_to(ring[posmod(i - 1, ring.size())])
	if _entry != null:
		_entry.start()
	else:
		# Not the one that goes ahead, or a stray Enter would.
		_cancel.grab_focus()


# Ahead of the menu it is in, being inside it, and of the pause menu.
func _unhandled_input(event: InputEvent) -> void:
	# First, as cancelling takes it out of the tree.
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"cancel_action") or event.is_action_pressed(&"pause_menu"):
		cancel()


# Before the nodes of a battle that goes on behind the menu
# ([method TabbedMenu._shortcut_input]).
func _shortcut_input(event: InputEvent) -> void:
	if InputDevice.menu_up:
		_unhandled_input(event)


func _go_ahead() -> void:
	var text := _entry.entered() if _entry != null else ""
	if _answered or (_entry != null and text.is_empty()):
		return
	_close()
	confirmed.emit(text)


func _close() -> void:
	_answered = true
	get_parent().remove_child(self)
	queue_free()
	if is_instance_valid(_before) and _before.is_visible_in_tree():
		_before.grab_focus()
