## The second of the open roster's tabs: the unit types its faction has for
## hire ([member Faction.recruits]), shown as the Characters tab shows the
## roster but read only, and along the bottom a [PurchaseBar] that hires the
## selected one for their [member Character.hire_cost]. Once held, the button
## asks for a name ([signal hire_requested]), and nothing is paid until there is
## one ([method hire]). A type is never used up. Enter, Space, A or a
## double-click on one moves the keyboard to the bar's button, to be held there.
class_name HireTab
extends VBoxContainer

## One of [param recruit] is wanted, and needs a name.
signal hire_requested(recruit: Character)

var _browser: CharacterBrowser
var _bar: PurchaseBar


func _init() -> void:
	name = "Hire"
	add_theme_constant_override(&"separation", 12)

	_browser = CharacterBrowser.new(true)
	_browser.size_flags_vertical = SIZE_EXPAND_FILL
	_browser.character_selected.connect(_show_offer.unbind(1))
	add_child(_browser)

	_bar = PurchaseBar.new()
	_bar.held.connect(_on_hire_held)
	add_child(_bar)
	_browser.character_activated.connect(_bar.focus_offer.unbind(1))


func _ready() -> void:
	if Campaign.roster.faction != null:
		_browser.show_characters(Campaign.roster.faction.recruits)


## Moves the keyboard to the selected type, coming down from the tabs.
func focus_selection() -> bool:
	return _browser.focus_selection()


## What A does on a type, for the gamepad's prompts ([TabbedMenu]).
func gamepad_hint(focused: Control) -> Array:
	if focused is CharacterButton and _bar.can_take():
		return [[&"A"], "Choose"]
	return []


func more_hints() -> Array:
	return _browser.more_hints()


## Hires one of [param recruit], called [param as_name], and says so.
func hire(recruit: Character, as_name: String) -> void:
	if Campaign.hire(recruit, as_name) == null:
		return
	_bar.news = "%s joined the roster." % as_name
	_show_offer()


func _show_offer() -> void:
	var recruit := _browser.selected
	if recruit == null:
		_bar.show_no_offer()
	else:
		_bar.show_offer("Hire", recruit.display_name, recruit.hire_cost)


func _on_hire_held() -> void:
	if _browser.selected != null:
		hire_requested.emit(_browser.selected)
