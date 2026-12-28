## Asks the player for a name, the first time the game is opened. Nothing else
## can be reached until there is one.
class_name NamePage
extends CenterContainer

## Never blank.
signal entered(as_name: String)

var _entry: TextEntry


func _init() -> void:
	name = "Name"
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 420
	column.add_theme_constant_override(&"separation", 18)
	add_child(column)
	var title := MenuStyle.label("Enter your name", 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_entry = TextEntry.new(Settings.NAME_LENGTH)
	_entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_entry)
	var button := MenuStyle.button("Continue")
	button.disabled = true
	column.add_child(button)

	_entry.text_changed.connect(func(_text: String) -> void: button.disabled = _entry.entered().is_empty())
	_entry.text_submitted.connect(func(_text: String) -> void: _accept())
	button.pressed.connect(_accept)


func focus_selection() -> bool:
	_entry.start()
	return true


func _accept() -> void:
	if not _entry.entered().is_empty():
		entered.emit(_entry.entered())
