## The menu over a battle: a row of tabs across most of the window, pausing the
## game behind it unless another player is in it. Outside one there is the [MainMenu], which takes every key
## that would open this.
##
## An autoload, so it sits ahead of the current scene in the tree. Input
## reaches the scene first ([method Node._unhandled_input] runs in reverse tree
## order), so Esc backs out of whatever is in progress, such as a combat action,
## and only opens this menu once nothing is left to cancel.
## The gamepad's Menu button opens it too, and Menu or B closes it.
##
## Its tabs are Campaign, Roster, Inventory, Controls and System, refilled from
## [code]Campaign[/code] (and the System tab from [TileGrid] and [CameraDirector]) each
## time it opens.
extends TabbedMenu

var _campaign: CampaignTab
var _roster: RosterTab
var _inventory: InventoryTab
var _system: SystemTab


func _init() -> void:
	super()
	_campaign = CampaignTab.new()
	tabs.add_child(_campaign)

	_roster = RosterTab.new()
	tabs.add_child(_roster)

	_inventory = InventoryTab.new()
	tabs.add_child(_inventory)

	tabs.add_child(ControlsTab.new())

	tabs.add_child(SoundTab.new())

	_system = SystemTab.new()
	_system.return_requested.connect(close)
	_system.forfeit_requested.connect(_on_forfeit_requested)
	tabs.add_child(_system)


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if get_viewport().is_input_handled():
		return
	if event.is_action_pressed(&"pause_menu"):
		if is_open():
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif is_open() and event.is_action_pressed(&"cancel_action"):
		close()
		get_viewport().set_input_as_handled()


func _stops_game() -> bool:
	return not Campaign.is_online()


func _refresh() -> void:
	_campaign.show_gold(Campaign.gold)
	_roster.show_roster(Campaign.roster)
	_inventory.show_inventory(Campaign.inventory)
	_system.show_state()
	_system.show_running(not _stops_game())


# A battle that goes on behind the menu can be over before it is closed.
func _process(delta: float) -> void:
	super(delta)
	if is_open() and InputDevice.menu_up and not Campaign.in_mission:
		close()


func _on_forfeit_requested() -> void:
	var dialog := MenuDialog.new("Forfeit this match?", "Forfeit",
		"It counts as a loss, with no reward for fighting it. Whatever has happened to your roster so far is kept.")
	dialog.confirmed.connect(func(_text: String) -> void:
		close()
		Campaign.forfeit_battle())
	show_dialog(dialog)
