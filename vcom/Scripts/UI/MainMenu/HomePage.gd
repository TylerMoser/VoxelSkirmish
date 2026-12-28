## The main menu's first page: the game's name, and where to go from here.
class_name HomePage
extends CenterContainer

signal rejoin_requested
signal host_requested
signal join_requested
signal rosters_requested
signal settings_requested
signal exit_requested

var _first: Button


## [param can_rejoin] says there is a match to go back to, which then comes first.
func _init(can_rejoin: bool) -> void:
	name = "Main Menu"
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	add_child(column)
	var title := MenuStyle.label("VoxelSkirmish", 48, MenuStyle.ACCENT_COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var gap := Control.new()
	gap.custom_minimum_size.y = 24
	column.add_child(gap)
	if can_rejoin:
		_first = _add(column, "Rejoin Match", rejoin_requested)
	var host := _add(column, "Host Match", host_requested)
	if _first == null:
		_first = host
	_add(column, "Join Match", join_requested)
	_add(column, "Roster Management", rosters_requested)
	_add(column, "Settings", settings_requested)
	_add(column, "Exit Game", exit_requested)


func focus_selection() -> bool:
	_first.grab_focus()
	return true


func _add(column: Control, text: String, asks: Signal) -> Button:
	var button := MenuStyle.button(text)
	button.pressed.connect(asks.emit)
	column.add_child(button)
	return button
