## Runs the selected unit's actions: which one is active, the map input it
## receives, and the white marker under the selected unit. Disabled outside
## the player's turn.
##
## The action children are the actions offered on the action bar, to each
## unit those it has ([method UnitAction.is_granted]). The first one is made
## active whenever a unit is selected, so every unit must have it. A unit
## selected is seen: the floor changed to the one it is on if it is hidden with
## what the floor selector has cut away, or lost inside a house
## ([method CombatGrid.show_floor_of]).
##
##   Execute - right-click; e.g. hold to preview a move, release to go.
##   Cancel  - Esc puts the active action away.
##
## With the gamepad it also owns the tile cursor ([TileCursor]), the gamepad's
## pointer on the map, which it shows on the player's turn and puts on whoever
## is selected, and the column of prompts down the right of the screen
## ([ControlHints]) saying what each button does with the action that is up:
##
##   Choose an action - d-pad left / right, through those the unit can take.
##   Execute          - A (confirm_action), at the cursor where it points.
##   Cancel           - B puts the active action away.
##   Cursor           - left stick; L3 puts it back on the unit selected.
##
## An action carries nothing out itself. Confirmed, it gives the [Battle] an order
## ([method carry_out]) and waits: the battle does it, or will not have it, and what
## came of it is played by the [TurnManager] like anything else that happens.
class_name ActionController
extends Node

## Emitted whenever the active action, the selection or an action's
## availability may have changed.
signal changed

const SELECTED_LAYER := &"selected"
const SELECTED_COLOR := Color(1.0, 1.0, 1.0)
## Pixels between the gamepad's prompts and the corner of the screen, and
## between them and the ammo indicator under them.
const HINTS_MARGIN := 16.0
const HINTS_GAP := 8.0

@export var squad_path: NodePath = ^"../PlayerSquad"
@export var grid_path: NodePath = ^"../CombatGrid"
@export var highlights_path: NodePath = ^"../TileHighlights"
## Sent to what the tile cursor and the actions point at. Optional.
@export var camera_path: NodePath = ^"../CameraRig"
## Where the gamepad's prompts go. Optional.
@export var hud_path: NodePath = ^"../HUD"
## The ammo indicator in the corner, which the prompts stand on. Optional.
@export var ammo_path: NodePath = ^"../HUD/AmmoIndicator"

var squad: PlayerSquad
var grid: CombatGrid
var highlights: TileHighlights
var actions: Array[UnitAction] = []
var active: UnitAction
## The camera, for the cursor and the actions to show the player what they point at.
## Null without one.
var camera_rig: CameraRig
## The gamepad's pointer on the map.
var cursor: TileCursor
## The gamepad's prompts. Null without a HUD.
var hints: ControlHints
var _ammo: Control
## The order waited on, by its number, or 0; what to call as it starts to be
## played; and whether it has been played out, or refused.
var _ordered := 0
var _on_begun := Callable()
var _was_played := false
var _was_refused := false
## The unit [member active] was begun for.
var _acting: Unit

## True while an action plays out, from the moment it is ordered
## ([method carry_out]), and it clears when they emit [signal UnitAction.completed]. Selection and
## action input wait until then.
var busy := false:
	set(value):
		busy = value
		_update_lock()

## False while it is not the player's turn: no action is active, and
## selection and action input are ignored. Re-enabling activates the
## default action again.
var enabled := true:
	set(value):
		if enabled == value:
			return
		if not value:
			deactivate()
		enabled = value
		_update_lock()
		if enabled:
			# The player's turn: the cursor starts on whoever is selected.
			_put_cursor_on_selected()
			_activate_default()
		changed.emit()


## True while something that is not the player's doing plays out on their own turn, as
## an enemy's walk they may react to does. Whatever they were lining up is put away,
## and taken up again after. An order already on its way is left to be answered.
var interrupted := false:
	set(value):
		if interrupted == value:
			return
		interrupted = value
		if value and not busy and active != null:
			_put_by = active
			active.end()
			active = null
		_update_lock()
		if not value and enabled and not busy:
			_take_up()
		changed.emit()

## The action [member interrupted] put away.
var _put_by: UnitAction


func _ready() -> void:
	squad = get_node_or_null(squad_path) as PlayerSquad
	grid = get_node_or_null(grid_path) as CombatGrid
	highlights = get_node_or_null(highlights_path) as TileHighlights
	if squad == null or grid == null or highlights == null:
		push_error("ActionController: missing PlayerSquad, CombatGrid or TileHighlights.")
		return

	for child in get_children():
		var action := child as UnitAction
		if action != null:
			action.controller = self
			action.completed.connect(_on_action_completed)
			actions.append(action)

	cursor = TileCursor.new()
	cursor.name = "TileCursor"
	cursor.grid = grid
	cursor.highlights = highlights
	camera_rig = get_node_or_null(camera_path) as CameraRig
	cursor.camera_rig = camera_rig
	cursor.moved.connect(_on_cursor_moved)
	add_child(cursor)
	var hud := get_node_or_null(hud_path)
	if hud != null:
		hints = ControlHints.new()
		hints.name = "ControlHints"
		# Down the right of the screen, growing up and to the left from the
		# corner, clear of the squad panel and the action bar.
		hints.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		hints.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
		hints.offset_right = -HINTS_MARGIN
		hints.offset_bottom = -HINTS_MARGIN
		hints.offset_left = -HINTS_MARGIN
		hints.offset_top = -HINTS_MARGIN
		hud.add_child(hints)
		_ammo = get_node_or_null(ammo_path) as Control
		if _ammo != null:
			_ammo.visibility_changed.connect(_place_hints)
			_ammo.resized.connect(_place_hints)
		_place_hints()
	changed.connect(_show_hints)
	InputDevice.watch(_on_device_changed)

	if not squad.is_node_ready():
		await squad.ready
	squad.selection_changed.connect(_on_selection_changed)
	_on_selection_changed(squad.selected)


func _unhandled_input(event: InputEvent) -> void:
	if is_closed():
		return
	if event.is_action_pressed(&"next_action") or event.is_action_pressed(&"previous_action"):
		_cycle_action(1 if event.is_action_pressed(&"next_action") else -1)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"recenter"):
		_put_cursor_on_selected()
		get_viewport().set_input_as_handled()
		return
	if active == null:
		return
	# Left-clicking a squad member selects it; PlayerSquad handles that,
	# unless the action up takes them as its target (an ally, or the one
	# selected itself, for a medkit).
	if event.is_action_pressed(&"select_unit") and event is InputEventMouseButton:
		var clicked := squad.unit_at((event as InputEventMouseButton).position)
		if clicked in squad.members and not active.takes_click_on(clicked):
			return
	# The action sees Esc first, so it can back out of a step in progress,
	# such as a path preview, before Esc puts the whole action away.
	if active.handle_input(event):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"cancel_action"):
		Sounds.play(&"menu_back")
		deactivate()
		get_viewport().set_input_as_handled()


## Whether the player can do nothing with the squad now: it is not their turn, or
## something is playing out.
func is_closed() -> bool:
	return busy or interrupted or not enabled


## Makes [param action] the active action for the selected unit, if the unit
## has it and can take it now.
func activate(action: UnitAction) -> void:
	var unit := squad.selected
	if is_closed() or unit == null or action == active:
		return
	if not action.is_granted(unit) or not action.is_available(unit):
		return
	if active != null:
		active.end()
	active = action
	_acting = unit
	active.begin(unit)
	changed.emit()


## Orders [param what] of the battle ([constant Battle.ORDERS]) and waits until what
## came of it has been played out on the map. Returns whether anything did: false
## if the battle would not have it, as when the player's time ran out just before.
## [param begun] is called as it starts to be played, for an action to put away what
## it had lined up. The action emits [signal UnitAction.completed] once it returns.
func carry_out(what: Dictionary, begun := Callable()) -> bool:
	Sounds.play(&"confirm")
	busy = true
	_was_played = false
	_was_refused = false
	_on_begun = begun
	_ordered = squad.client.order(what)
	while not _was_played and not _was_refused:
		await get_tree().process_frame
	_ordered = 0
	return _was_played


## The [TurnManager] starts to play what answers order [param number].
func on_begun(number: int) -> void:
	if _ordered == 0 or number != _ordered:
		return
	if _on_begun.is_valid():
		_on_begun.call()
	_on_begun = Callable()


## It has been played out.
func on_played(number: int) -> void:
	if _ordered != 0 and number == _ordered:
		_was_played = true


## The battle would not have order [param number], or any at all if 0: the line to
## it has gone.
func on_refused(number: int, _why: String) -> void:
	if _ordered != 0 and (number == _ordered or number == 0):
		_was_refused = true
		Sounds.play(&"error")


func deactivate() -> void:
	if busy or active == null:
		return
	active.end()
	active = null
	changed.emit()


## The tile the player points at: with the gamepad the tile cursor's, else
## the one under the mouse. Null on no tile. What Move walks to and Throw
## Grenade aims at.
func pointed_tile() -> Variant:
	if InputDevice.gamepad:
		return cursor.current() if cursor != null and cursor.shown else null
	return tile_under_cursor(get_viewport().get_mouse_position())


## The unit standing where the gamepad's cursor is, seen and alive, or null.
func unit_under_cursor() -> Unit:
	if cursor == null or not cursor.shown or cursor.current() == null:
		return null
	for each in grid.board.combatants:
		var unit := Unit.of(each)
		if unit != null and unit.visible and unit.health > 0 and grid.tile_at(unit.global_position) == cursor.current():
			return unit
	return null


## The tile whose floor is under [param screen_position], or null.
func tile_under_cursor(screen_position: Vector2) -> Variant:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	return grid.pick_tile(
		camera.project_ray_origin(screen_position), camera.project_ray_normal(screen_position)
	)


func _on_selection_changed(unit: Unit) -> void:
	# A squad member selected is seen, however they were selected: on their floor
	# if hidden with what is cut away or inside a house
	# ([method CombatGrid.show_floor_of]).
	if unit != null:
		grid.show_floor_of([unit.global_position])
	deactivate()
	_mark_selected_tile()
	_update_cursor()
	_put_cursor_on_selected()
	_activate_default()
	changed.emit()


func _on_action_completed() -> void:
	busy = false
	var unit := squad.selected
	var action := active
	action.end()
	active = null
	if interrupted:
		_put_by = action
	# Disabled while it played out (it won the battle), it stays put away.
	elif enabled:
		if not is_instance_valid(_acting) or unit != _acting:
			# The unit fell to its own action, as a thrower can to its own
			# grenade, and the selection moved on while it played out: whoever
			# has it now starts afresh, as on any change of selection.
			_activate_default()
		elif action.is_available(unit):
			active = action
			action.begin(unit)
	changed.emit()


## Goes back to the action put away as something cut in, if whoever it was for is
## still selected and can still take it, or to the default.
func _take_up() -> void:
	var action := _put_by
	_put_by = null
	if action != null and is_instance_valid(_acting) and _acting == squad.selected:
		activate(action)
	if active == null:
		_activate_default()


func _activate_default() -> void:
	if squad.selected != null and not actions.is_empty():
		activate(actions[0])


## Makes the next action the selected unit can take active, [param step] along
## the action bar, wrapping round; from none, the first or the last.
func _cycle_action(step: int) -> void:
	var unit := squad.selected
	if unit == null:
		return
	var offered: Array[UnitAction] = []
	for action in actions:
		if action.is_granted(unit) and action.is_available(unit):
			offered.append(action)
	if offered.is_empty():
		return
	var at := offered.find(active)
	if at < 0:
		at = -1 if step > 0 else 0
	Sounds.play(&"select_action")
	activate(offered[posmod(at + step, offered.size())])


## Puts the cursor on whoever is selected, the camera with it on the player's
## turn: on the enemies' the camera is theirs, and a squad member falling then,
## which moves the selection on, must not take it away from them.
func _put_cursor_on_selected() -> void:
	if cursor != null and squad.selected != null:
		cursor.snap_to(grid.tile_at(squad.selected.global_position), InputDevice.gamepad and enabled)


## Shows the cursor while the gamepad is in use on the player's turn, with
## nothing playing out.
func _update_cursor() -> void:
	if cursor == null:
		return
	cursor.shown = InputDevice.gamepad and not is_closed() and squad.selected != null
	if cursor.shown and cursor.tile == null:
		_put_cursor_on_selected()


func _on_cursor_moved(tile: Vector3i) -> void:
	if active != null and not is_closed() and InputDevice.gamepad:
		active.cursor_moved(tile)
	if InputDevice.gamepad and not is_closed():
		Sounds.play(&"cursor_move")
	_show_hints()


func _on_device_changed(_gamepad: bool) -> void:
	_update_cursor()
	if active != null and not is_closed():
		# An action showing what the mouse points at shows the cursor's now,
		# and the other way round: begun again, it starts from the pointer.
		var action := active
		action.end()
		action.begin(_acting)
	_show_hints()


## Fills the gamepad's prompts for what is up now: what A does with the active
## action, B to put it away, and what the rest of the pad does on the
## player's turn. Nothing between turns.
func _show_hints() -> void:
	if hints == null:
		return
	if is_closed() or squad.selected == null:
		hints.show_hints([])
		return
	var rows := []
	if active != null:
		rows.append([[&"A"], active.confirm_hint()])
		rows.append([[&"B"], "Put away"])
	rows.append([[&"dpad_horizontal"], "Choose action"])
	if active != null and active.cycles_targets():
		rows.append([[&"LB", &"RB"], "Target"])
		if active.shows_odds():
			rows.append([[&"LT"], "Hold: odds breakdown"])
	else:
		rows.append([[&"LB", &"RB"], "Squad member"])
	if unit_under_cursor() != null:
		rows.append([[&"Y"], "Additional info"])
	rows.append([[&"LS"], "Move cursor"])
	rows.append([[&"L3"], "Cursor to squad member"])
	rows.append([[&"RS"], "Turn and zoom"])
	# The d-pad's up / down are the floor selector's, on a map with floors.
	if grid.level != null and not grid.level.cutaway_heights.is_empty():
		rows.append([[&"dpad_vertical"], "Floor"])
	rows.append([[&"R3"], "Tile grid"])
	rows.append([[&"View"], "Hold: end turn"])
	rows.append([[&"Menu"], "Menu"])
	hints.show_hints(rows)


## Stands the prompts on the ammo indicator while it shows, else in the
## corner: their bottom edge there, and their size grows them up from it.
func _place_hints() -> void:
	if hints == null:
		return
	var bottom := -HINTS_MARGIN
	if _ammo != null and _ammo.visible:
		bottom -= _ammo.size.y + HINTS_GAP
	hints.offset_bottom = bottom
	hints.offset_top = bottom


func _update_lock() -> void:
	squad.locked = is_closed()
	_mark_selected_tile()
	_update_cursor()
	_show_hints()


func _mark_selected_tile() -> void:
	var unit := squad.selected
	if unit == null or is_closed():
		highlights.clear_layer(SELECTED_LAYER)
	else:
		highlights.set_layer(SELECTED_LAYER, {grid.tile_at(unit.global_position): SELECTED_COLOR})
