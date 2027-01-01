## Chooses who of the open roster goes into a match, when there are more of them
## than can, or any of them is not over the last one ([method Character.is_hurt]): the roster, as the pause menu's Roster tab shows it, whoever fought
## last ticked already ([method Campaign.squad]), and along the bottom a footer.
##
## A double-click on a character (or Enter, Space or A on one) ticks them, or
## unticks them, up to [constant Campaign.SQUAD_SIZE]; with that many ticked,
## another is refused until one is unticked. The footer says so and counts
## them, and its button carries on with them, greyed out while nobody is ticked.
## Single clicks still pick whose pages show, and their
## equipment can still be changed: the battle has not begun. Anybody ticked who is dying is named in the footer, with what
## that means for them. The footer's note
## names the gamepad's A while the gamepad is in use.
class_name SquadPage
extends VBoxContainer

## [param squad] are to go.
signal chosen(squad: Array[Character])

const HINT := "Double click a character to select them for combat. %d / %d characters selected."
const GAMEPAD_HINT := "Press A on a character to select them for combat. %d / %d characters selected."

var _browser: CharacterBrowser
var _note: Label
var _continue: Button
## Who is ticked, in the order they were.
var _chosen: Array[Character] = []


func _init(title: String) -> void:
	name = title
	add_theme_constant_override(&"separation", 12)

	_browser = CharacterBrowser.new()
	_browser.size_flags_vertical = SIZE_EXPAND_FILL
	_browser.character_activated.connect(_toggle)
	add_child(_browser)

	# The footer, laid out as the purchase bar: a rule, then the note on the
	# left and the button on the right.
	add_child(MenuStyle.rule())

	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	add_child(row)
	_note = MenuStyle.paragraph("", 16, MenuStyle.CAPTION_COLOR)
	_note.size_flags_horizontal = SIZE_EXPAND_FILL
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_note)
	_continue = MenuStyle.button("Continue", MenuStyle.SMALL_BUTTON_SIZE, 17)
	_continue.pressed.connect(func() -> void: chosen.emit(_chosen.duplicate()))
	row.add_child(_continue)


func _ready() -> void:
	_chosen = Campaign.squad()
	_browser.show_characters(Campaign.roster.characters)
	_refresh()
	InputDevice.watch(_on_device_changed)


## What A does on a character, for the gamepad's prompts ([TabbedMenu]):
## ticks or unticks them, or nothing with the squad full.
func gamepad_hint(focused: Control) -> Array:
	var button := focused as CharacterButton
	if button == null:
		return []
	if _chosen.has(button.character):
		return [[&"A"], "Untick"]
	return [[&"A"], "Tick"] if _chosen.size() < Campaign.SQUAD_SIZE else []


## Moves the keyboard to the selected character. False when there is nobody.
func focus_selection() -> bool:
	return _browser.focus_selection()


func more_hints() -> Array:
	return _browser.more_hints()


func _toggle(character: Character) -> void:
	if _chosen.has(character):
		_chosen.erase(character)
	elif _chosen.size() < Campaign.SQUAD_SIZE:
		_chosen.append(character)
	else:
		return
	_refresh()


func _refresh() -> void:
	_browser.show_ticks(_chosen)
	_note.text = (GAMEPAD_HINT if InputDevice.gamepad else HINT) % [_chosen.size(), Campaign.SQUAD_SIZE]
	var dying := _chosen.filter(func(who: Character) -> bool: return who.dying > 0)
	if not dying.is_empty():
		_note.text += "\n%s: -%d Aim, Melee Accuracy and Evasion in this battle." % [
			", ".join(dying.map(func(who: Character) -> String:
				return "%s is dying (%d / %d)" % [who.display_name, who.dying, Character.DYING_LIMIT])),
			Combatant.WEAKENED]
	_continue.disabled = _chosen.is_empty()


func _on_device_changed(_gamepad: bool) -> void:
	_refresh()
