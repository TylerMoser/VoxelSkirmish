## Chooses the faction of a new roster: the factions down the left, what the one
## selected is about on the right, and under that a button to go ahead with it.
class_name FactionPage
extends HBoxContainer

signal chosen(faction: Faction)

## In the order listed.
const FACTIONS: Array[Faction] = [
	preload("res://Resources/Factions/Freemen.tres"),
	preload("res://Resources/Factions/DwarvenGuilds.tres"),
	preload("res://Resources/Factions/DarkOnes.tres"),
]

var _selected: Faction
var _group := ButtonGroup.new()
var _title: Label
var _description: Label


func _init() -> void:
	name = "Create Roster"
	add_theme_constant_override(&"separation", 24)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", 8)
	list.add_child(MenuStyle.label("Choose a faction", 17, MenuStyle.CAPTION_COLOR))
	add_child(list)
	add_child(MenuStyle.rule(true))

	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.4
	right.add_theme_constant_override(&"separation", 12)
	add_child(right)
	_title = MenuStyle.paragraph("", 26)
	right.add_child(_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_description = MenuStyle.paragraph("")
	_description.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_description)
	var confirm := MenuStyle.button("Create Roster")
	confirm.size_flags_horizontal = SIZE_SHRINK_END
	confirm.pressed.connect(func() -> void: chosen.emit(_selected))
	right.add_child(confirm)

	for faction in FACTIONS:
		var button := MenuStyle.list_button(faction.display_name, _group)
		button.toggled.connect(func(on: bool) -> void:
			if on:
				_select(faction)
				# From the button, back to the faction it is about.
				confirm.focus_neighbor_left = confirm.get_path_to(button))
		list.add_child(button)
		button.focus_neighbor_right = button.get_path_to(confirm)
	_group.get_buttons()[0].button_pressed = true


func focus_selection() -> bool:
	_group.get_pressed_button().grab_focus()
	return true


func _select(faction: Faction) -> void:
	_selected = faction
	_title.text = faction.display_name
	_description.text = faction.description
