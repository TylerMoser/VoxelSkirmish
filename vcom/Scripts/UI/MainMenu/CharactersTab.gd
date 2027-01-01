## The first of the open roster's tabs: everyone on it, as the pause menu's
## Roster tab shows them, their equipment, skills and colours there to be changed. Along
## the bottom, its gold, and buttons to rename or dismiss whoever is selected, and
## to rename, recolour or delete the roster.
class_name CharactersTab
extends VBoxContainer

signal rename_roster_requested
signal recolor_roster_requested
signal delete_roster_requested
signal rename_character_requested(character: Character)
signal dismiss_character_requested(character: Character)
signal recolor_character_requested(character: Character)

var _browser: CharacterBrowser
var _empty: Label
var _title: Label
var _gold: Label
## The buttons for whoever is selected.
var _for_character: Array[Button] = []
var _recolor: Button
## Who the browser was last given, to know when someone has been hired since.
var _shown: Array[Character] = []


func _init() -> void:
	name = "Characters"
	add_theme_constant_override(&"separation", 12)

	_browser = CharacterBrowser.new()
	_browser.size_flags_vertical = SIZE_EXPAND_FILL
	_browser.offer_recolor()
	_browser.recolor_requested.connect(recolor_character_requested.emit)
	add_child(_browser)
	_empty = MenuStyle.label("Nobody is on this roster yet. Take someone on from the Hire tab.", 22, MenuStyle.CAPTION_COLOR)
	_empty.size_flags_vertical = SIZE_EXPAND_FILL
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_empty)

	add_child(MenuStyle.rule())
	var row := HBoxContainer.new()
	# Close together, or there is no room in the smallest window for what the roster is called.
	row.add_theme_constant_override(&"separation", 8)
	add_child(row)
	_title = MenuStyle.label("", 17, MenuStyle.CAPTION_COLOR)
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(_title)
	row.add_child(MenuStyle.label("Gold", 17, MenuStyle.MUTED_COLOR))
	_gold = MenuStyle.label("", 22, MenuStyle.ACCENT_COLOR)
	row.add_child(_gold)
	_for_character = [
		_add(row, "Rename Character", func() -> void: rename_character_requested.emit(_browser.selected)),
		_add(row, "Dismiss Character", func() -> void: dismiss_character_requested.emit(_browser.selected)),
	]
	_add(row, "Rename Roster", rename_roster_requested.emit)
	_recolor = _add(row, "Recolor Roster", recolor_roster_requested.emit)
	_add(row, "Delete Roster", delete_roster_requested.emit)

	# The other tabs change who is on the roster and what it holds.
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			refresh())


func _ready() -> void:
	refresh()


func focus_selection() -> bool:
	return _browser.focus_selection()


func more_hints() -> Array:
	return _browser.more_hints() if _browser.visible else []


## Whoever is selected, or null with nobody on the roster.
func selected() -> Character:
	return _browser.selected


## Selects [param character] and gives them the keyboard, if they are on the roster.
func select(character: Character) -> void:
	_browser.select(character)
	_browser.focus_selection()


## Shows the open roster as it is now, keeping who is selected unless someone
## has come or gone.
func refresh() -> void:
	var roster := Campaign.roster
	if _shown != roster.characters:
		_shown = roster.characters.duplicate()
		_browser.show_characters(_shown)
	else:
		_browser.refresh()
	_browser.visible = not _shown.is_empty()
	_empty.visible = _shown.is_empty()
	for button in _for_character:
		button.visible = not _shown.is_empty()
	_recolor.visible = roster.faction != null
	_title.text = roster.display_name
	if roster.faction != null:
		_title.text += "   -   %s" % roster.faction.display_name
	_gold.text = str(roster.gold)


static func _add(row: Control, text: String, action: Callable) -> Button:
	var button := MenuStyle.button(text, Vector2(0, 40), 16)
	button.pressed.connect(action)
	row.add_child(button)
	return button
