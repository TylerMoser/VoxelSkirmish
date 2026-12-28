## Going back to a battle the game was closed in the middle of: a wheel turning
## while it is tried, and why not if it cannot be.
class_name RejoinPage
extends CenterContainer

var _wheel: LoadingWheel
var _status: Label


func _init() -> void:
	name = "Rejoin Match"
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 520
	column.add_theme_constant_override(&"separation", 24)
	add_child(column)
	_wheel = LoadingWheel.new()
	_wheel.size_flags_horizontal = SIZE_SHRINK_CENTER
	column.add_child(_wheel)
	_status = MenuStyle.paragraph("Rejoining your match", 20)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)


## Shows how [param client] gets on. Null if there is no match to go back to.
func follow(client: MatchClient) -> void:
	if client == null:
		_on_turned_away("There is no match to go back to.")
	else:
		client.turned_away.connect(_on_turned_away)


func focus_selection() -> bool:
	return false


func _on_turned_away(why: String) -> void:
	_wheel.hide()
	_status.text = why
