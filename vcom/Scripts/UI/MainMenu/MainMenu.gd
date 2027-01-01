## The game's front end, the scene it opens on: every page outside a battle, one
## at a time, in the pause menu's frame. With no name set it asks for one first;
## otherwise it opens on the home page.
##
## It decides what leads where. A page is a [Control] that shows something and
## says with a signal what the player chose; each has a method here that builds
## it and connects it, and [method _go] opens one and remembers the way back.
## A page is made afresh each time it is shown, so it never shows anything stale.
## Its node name is its title on the frame's tab, and its
## [code]focus_selection()[/code] takes the keyboard as it opens.
##
## Esc, B and the Back button go back a page; on the first there is nowhere to
## go back to, and they ask whether to leave the game.
class_name MainMenu
extends TabbedMenu

const BATTLE := BattleMap.LAID_OUT
const BACKDROP_COLOR := Color(0.055, 0.06, 0.085)
const ROSTER_NAME_LENGTH := 24
const CHARACTER_NAME_LENGTH := 20

## The methods that show each page on the way to the one open, itself last.
var _trail: Array[Callable] = []
## Whether the page open has a match under way, which leaving the page leaves.
var _in_match := false
var _back: Button


func _init() -> void:
	super()
	# There is no game behind it to dim.
	_dim.color = BACKDROP_COLOR

	# On the right of the row the tabs are on, over the frame's edge. Out of the
	# arrow keys' way: Esc and B do the same.
	_back = MenuStyle.button("Back", Vector2(110, 38), 17)
	_back.focus_mode = Control.FOCUS_NONE
	_back.anchor_left = tabs.anchor_right
	_back.anchor_right = tabs.anchor_right
	_back.anchor_top = tabs.anchor_top
	_back.anchor_bottom = tabs.anchor_top
	_back.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_back.pressed.connect(_go_back)
	_root.add_child(_back)


func _ready() -> void:
	# Never opened or closed: it is all there is.
	_root.visible = true
	Sounds.play_music(Sounds.MENU_MUSIC)
	if Settings.player_name.is_empty():
		_go(_show_name)
	else:
		_go(_show_home)


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if get_viewport().is_input_handled():
		return
	# Both taken always, or the pause menu, which sees them next, would open.
	if event.is_action_pressed(&"cancel_action") or event.is_action_pressed(&"pause_menu"):
		get_viewport().set_input_as_handled()
		if event.is_action_pressed(&"cancel_action"):
			_go_back()


func _close_hints() -> Array:
	return [[[&"B"], "Back" if _trail.size() > 1 else "Exit"]]


## Opens the page [param show] shows, to come back from to the one open now.
func _go(show: Callable) -> void:
	if not _trail.is_empty():
		Sounds.play(&"menu_tab")
	_trail.append(show)
	show.call()


## Opens the page [param show] shows in place of the one open now, which going
## back then passes by.
func _go_instead(show: Callable) -> void:
	_trail.pop_back()
	_go(show)


func _go_back() -> void:
	if _trail.size() > 1:
		Sounds.play(&"menu_back")
		_trail.pop_back()
		(_trail.back() as Callable).call()
		return
	var dialog := MenuDialog.new("Exit to desktop?", "Exit")
	dialog.confirmed.connect(get_tree().quit.unbind(1))
	show_dialog(dialog)


## Puts [param pages] in the frame in place of what was there, a tab each, on
## the first. [param titled] false leaves their tabs off.
func _show(pages: Array[Control], titled := true) -> void:
	if _in_match:
		_in_match = false
		Campaign.leave_match()
	for old in tabs.get_children():
		tabs.remove_child(old)
		old.queue_free()
	for page in pages:
		tabs.add_child(page)
	tabs.current_tab = 0
	tabs.tabs_visible = titled
	# A tab on its own is only a title.
	tabs.tab_focus_mode = Control.FOCUS_ALL if pages.size() > 1 else Control.FOCUS_NONE
	_back.visible = _trail.size() > 1
	if not pages[0].call(&"focus_selection") and pages.size() > 1:
		tabs.get_tab_bar().grab_focus()


func _show_name() -> void:
	var page := NamePage.new()
	page.entered.connect(func(as_name: String) -> void:
		Settings.player_name = as_name
		_go_instead(_show_home))
	_show([page], false)


func _show_home() -> void:
	var page := HomePage.new(Campaign.can_rejoin())
	page.rejoin_requested.connect(_go.bind(_show_rejoin))
	page.host_requested.connect(_go.bind(_show_pick.bind("Host Match", _show_host)))
	page.join_requested.connect(_go.bind(_show_pick.bind("Join Match", _show_join)))
	page.rosters_requested.connect(_go.bind(_show_rosters))
	page.settings_requested.connect(_go.bind(_show_settings))
	page.exit_requested.connect(get_tree().quit)
	_show([page], false)


func _show_settings() -> void:
	_show([SettingsPage.new()])


## The rosters, to choose one to take into a match, and then who of it goes if
## not everyone can, or if anyone is hurt or dying still, and may be better left at home. [param next] shows the page after that, given them.
func _show_pick(title: String, next: Callable) -> void:
	var page := RosterListPage.new(title, false)
	page.manage_requested.connect(_go.bind(_show_rosters))
	page.chosen.connect(func(roster: Roster) -> void:
		Campaign.open_roster(roster)
		if roster.characters.size() > Campaign.SQUAD_SIZE or roster.characters.any(
				func(who: Character) -> bool: return who.is_hurt()):
			_go(_show_squad.bind(title, next))
		else:
			_go(next.bind(roster.characters.duplicate())))
	_show([page])


func _show_squad(title: String, next: Callable) -> void:
	var page := SquadPage.new(title)
	page.chosen.connect(func(squad: Array[Character]) -> void: _go(next.bind(squad)))
	_show([page])


func _show_host(squad: Array[Character]) -> void:
	# Whatever match the page before had is left first: it may have the port.
	Campaign.leave_match()
	var hosted := Campaign.host_match(squad)
	var page := HostPage.new(Transport.own_addresses(), Campaign.port)
	page.follow(Campaign.client if hosted else null)
	page.ai_requested.connect(func(fog: bool) -> void:
		# Drawn before the map loads, which holds everything up.
		page.show_loading()
		await RenderingServer.frame_post_draw
		if page.is_inside_tree() and not Campaign.start_battle(BATTLE, squad, fog):
			_go_back())
	_in_match = false
	_show([page])
	_in_match = hosted


func _show_join(squad: Array[Character]) -> void:
	var page := JoinPage.new(Settings.last_address)
	page.join_requested.connect(func(address: String) -> void:
		_in_match = Campaign.join_match(address, squad)
		if _in_match:
			Settings.last_address = address
		page.follow(Campaign.client if _in_match else null))
	_show([page])


func _show_rejoin() -> void:
	var page := RejoinPage.new()
	_show([page])
	_in_match = Campaign.rejoin_match()
	page.follow(Campaign.client if _in_match else null)


func _show_rosters() -> void:
	var page := RosterListPage.new("Roster Management", true)
	page.create_requested.connect(_go.bind(_show_factions))
	page.chosen.connect(func(roster: Roster) -> void:
		Campaign.open_roster(roster)
		_go(_show_edit))
	_show([page])


func _show_factions() -> void:
	var page := FactionPage.new()
	page.chosen.connect(_name_roster)
	_show([page])


## Asks what to call a new roster of [param faction], makes it, and opens it to
## be filled.
func _name_roster(faction: Faction) -> void:
	var taken := Campaign.rosters.map(func(roster: Roster) -> String: return roster.display_name)
	var dialog := MenuDialog.new("Name your roster", "Create")
	dialog.ask_for(Roster.first_free(faction.display_name, taken), ROSTER_NAME_LENGTH)
	dialog.confirmed.connect(func(as_name: String) -> void:
		Campaign.create_roster(faction, as_name)
		_go_instead(_show_edit))
	show_dialog(dialog)


## The open roster: who is on it, who it could hire, the shop, and its lore. With
## [param selected], back to whoever was selected on it before.
func _show_edit(selected: Character = null) -> void:
	var characters := CharactersTab.new()
	characters.rename_roster_requested.connect(func() -> void:
		_ask_rename(Campaign.roster.display_name, ROSTER_NAME_LENGTH, func(as_name: String) -> void:
			Campaign.rename_roster(as_name)
			characters.refresh()))
	characters.rename_character_requested.connect(func(character: Character) -> void:
		_ask_rename(character.display_name, CHARACTER_NAME_LENGTH, func(as_name: String) -> void:
			Campaign.rename_character(character, as_name)
			characters.refresh()))
	characters.dismiss_character_requested.connect(func(character: Character) -> void:
		var note := "They leave the roster for good, and what they cost is not paid back." \
			+ " Whatever they have equipped goes back to the inventory."
		if not character.lore.strip_edges().is_empty():
			note += " The lore you have written for them goes with them."
		var dialog := MenuDialog.new("Dismiss %s?" % character.display_name, "Dismiss", note)
		dialog.confirmed.connect(func(_text: String) -> void:
			Campaign.dismiss(character)
			characters.refresh()
			# With nobody left, the button that had the keyboard has gone.
			if not characters.focus_selection():
				tabs.get_tab_bar().grab_focus())
		show_dialog(dialog))
	characters.delete_roster_requested.connect(func() -> void:
		var dialog := MenuDialog.new("Delete %s?" % Campaign.roster.display_name, "Delete",
			"Everyone on it, everything it holds, its gold and all its lore are gone for good. This cannot be undone.")
		dialog.confirmed.connect(func(_text: String) -> void:
			if Campaign.delete_roster(Campaign.roster):
				_go_back())
		show_dialog(dialog))
	characters.recolor_roster_requested.connect(func() -> void: _go_recolor(null, characters.selected()))
	characters.recolor_character_requested.connect(func(character: Character) -> void: _go_recolor(character, character))
	var hire := HireTab.new()
	hire.hire_requested.connect(func(recruit: Character) -> void:
		var dialog := MenuDialog.new("Name your %s" % recruit.display_name, "Hire")
		dialog.ask_for(Campaign.roster.free_name(recruit.display_name), CHARACTER_NAME_LENGTH)
		dialog.confirmed.connect(func(as_name: String) -> void: hire.hire(recruit, as_name))
		show_dialog(dialog))
	_show([characters, hire, ShopTab.new(), LoreTab.new()])
	if selected != null:
		characters.select(selected)


## Goes on to change the colours of [param who], or the roster's for null, and to come back
## to [param selected].
func _go_recolor(who: Character, selected: Character) -> void:
	_trail[-1] = _show_edit.bind(selected)
	_go(_show_recolor.bind(who))


func _show_recolor(who: Character) -> void:
	var page := RecolorPage.new(who)
	page.reset_all_requested.connect(func() -> void:
		var title := "Reset every color?"
		var note := "Everyone goes back to the colors they came in, but for what a character has been given of their own."
		if who != null:
			title = "Put %s back in the roster's colors?" % who.display_name
			note = "Every color they have been given of their own is gone."
		var dialog := MenuDialog.new(title, "Reset", note + " This cannot be undone.")
		dialog.confirmed.connect(page.reset_all.unbind(1))
		show_dialog(dialog))
	_show([page])


func _ask_rename(from: String, length: int, rename: Callable) -> void:
	var dialog := MenuDialog.new("Rename %s" % from, "Rename")
	dialog.ask_for(from, length)
	dialog.confirmed.connect(rename)
	show_dialog(dialog)
