## The player's rosters down the left, and on the right the one pointed at. It
## is both Roster Management, where choosing one opens it to be edited and a
## button under the list makes another, and the page a match is hosted or joined
## from, where choosing one takes it into the match. A roster with nobody on it
## can be edited but not taken anywhere.
class_name RosterListPage
extends HBoxContainer

signal chosen(roster: Roster)
signal create_requested
## Asked for by a player with no roster to choose.
signal manage_requested

const NONE_TO_MANAGE := "You have no rosters yet. Create one to get started."
const NONE_TO_CHOOSE := "You have no rosters yet. Create one in Roster Management first."
const NOBODY_TO_TAKE := "There is nobody on this roster. Hire someone in Roster Management before taking it into a match."

var _managing := false
## What takes the keyboard as the page opens.
var _first: Button
var _summary: VBoxContainer


func _init(title: String, managing: bool) -> void:
	name = title
	_managing = managing
	add_theme_constant_override(&"separation", 24)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.add_theme_constant_override(&"separation", 12)
	add_child(left)
	left.add_child(MenuStyle.label("Rosters" if managing else "Choose a roster", 17, MenuStyle.CAPTION_COLOR))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	left.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", 8)
	scroll.add_child(list)

	add_child(MenuStyle.rule(true))

	_summary = VBoxContainer.new()
	_summary.add_theme_constant_override(&"separation", 10)
	_summary.size_flags_horizontal = SIZE_EXPAND_FILL
	var right := ScrollContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.4
	right.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(_summary)
	add_child(right)

	for roster in Campaign.rosters:
		var button := MenuStyle.list_button(roster.display_name)
		button.disabled = not managing and roster.characters.is_empty()
		button.pressed.connect(chosen.emit.bind(roster))
		button.mouse_entered.connect(_show_roster.bind(roster))
		button.focus_entered.connect(_show_roster.bind(roster))
		list.add_child(button)
		if _first == null:
			_first = button

	if Campaign.rosters.is_empty():
		_summary.add_child(MenuStyle.paragraph(NONE_TO_MANAGE if managing else NONE_TO_CHOOSE, 20))
	else:
		_show_roster(Campaign.rosters[0])
	if managing:
		var create := MenuStyle.list_button("+ Create Roster")
		create.pressed.connect(create_requested.emit)
		left.add_child(create)
		if _first == null:
			_first = create
	elif Campaign.rosters.is_empty():
		_first = MenuStyle.button("Roster Management")
		_first.size_flags_horizontal = SIZE_SHRINK_BEGIN
		_first.pressed.connect(manage_requested.emit)
		_summary.add_child(_first)


func focus_selection() -> bool:
	_first.grab_focus()
	return true


## Says on the right who [param roster] is.
func _show_roster(roster: Roster) -> void:
	for old in _summary.get_children():
		_summary.remove_child(old)
		old.queue_free()
	_summary.add_child(MenuStyle.paragraph(roster.display_name, 26))
	var faction := roster.faction.display_name if roster.faction != null else "No faction"
	_summary.add_child(MenuStyle.label("%s   -   %d Gold" % [faction, roster.gold], 17, MenuStyle.CAPTION_COLOR))
	_summary.add_child(MenuStyle.rule())
	if roster.characters.is_empty():
		_summary.add_child(MenuStyle.paragraph("Nobody hired yet." if _managing else NOBODY_TO_TAKE, 17, MenuStyle.MUTED_COLOR))
	for character in roster.characters:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		var swatch := ColorRect.new()
		swatch.color = character.color
		swatch.custom_minimum_size = Vector2(18, 18)
		swatch.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(swatch)
		row.add_child(MenuStyle.label(character.display_name))
		if character.unit_type != null:
			row.add_child(MenuStyle.label(character.unit_type.display_name, 15, MenuStyle.MUTED_COLOR))
		_summary.add_child(row)
