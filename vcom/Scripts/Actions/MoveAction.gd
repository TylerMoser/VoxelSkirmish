## Walk to a tile. Each action point buys [method Combatant.move_tiles] steps, fewer after
## the first in heavy armor and more on it with Mobility, and
## reachable tiles are tinted by how many points it costs to get there. Any moves a unit has for
## nothing ([member Combatant.free_moves]) go first, and the tiles they reach are green. An enemy in the
## fog of war is no obstacle until the squad sees it: a unit that walks up to one stops
## beside it, and pays for no more than it walked.
##
## Holding right-click previews the path to the tile under the cursor;
## releasing walks it. Releasing off the highlighted tiles, or pressing Esc
## while holding, cancels.
##
## With the gamepad the path to the tile cursor ([TileCursor]) is always
## previewed, following it as the left stick moves it, and A walks it. A with
## the cursor on another squad member selects them instead. The arrow keys move
## the same cursor, and Enter or Space is then A.
class_name MoveAction
extends UnitAction

## Tint for tiles costing 1, 2 and 3 action points.
const COST_COLORS: Array[Color] = [
	Color(0.25, 0.55, 1.0),
	Color(1.0, 0.88, 0.2),
	Color(1.0, 0.5, 0.1),
]
const HIGHLIGHT_LAYER := &"move"
const PATH_LAYER := &"move_path"
## Path tiles are filled almost solid so they stand out from the range.
const PATH_FILL := 0.9

var _unit: Unit
var _reach: CombatGrid.Reach
var _previewing := false
## Destination of the path being previewed, or null if the cursor is not on a
## reachable tile.
var _preview_tile: Variant = null


func _ready() -> void:
	set_process(false)


# Follow the cursor every frame, not only when the mouse moves, so the path
# stays right while the camera pans or rotates under a still cursor.
func _process(_delta: float) -> void:
	if _previewing and InputDevice.menu_up:
		_stop_preview()
	if InputDevice.points_with_cursor():
		_update_preview(controller.pointed_tile())
	elif _previewing:
		_update_preview(controller.tile_under_cursor(get_viewport().get_mouse_position()))
	elif _preview_tile != null:
		_update_preview(null)


# Behind a menu the button is let go of unheard, and the path would go on following the
# mouse with nothing held: a menu puts it away, whether it stops the battle or, with another
# player in it, does not.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and _previewing:
		_stop_preview()


func _init() -> void:
	display_name = "Move"
	icon = preload("res://UI/Icons/move.png")


func is_available(unit: Unit) -> bool:
	return unit.state.moves_left() > 0


func describe(unit: Unit) -> String:
	var next := unit.state.move_tiles()
	var after := unit.state.move_tiles(1)
	var free := unit.free_moves
	var far := "%d tiles for each action" % next
	if after != next and unit.state.moves_left() > 1:
		far = "%d tiles for the first action and %d for each after it" % [next, after]
	if free > 0:
		far = "%d tiles for nothing" % unit.state.tiles_for(free)
		if unit.actions_remaining > 0:
			far += ", and %d for each action after that" % unit.state.move_tiles(free)
	return (
		"Up to %s. Hold right-click to see the way there, and let go to walk it, "
		+ "or point with the arrow keys.") % far


func why_not(unit: Unit) -> String:
	return too_few_actions(unit)


func begin(unit: Unit) -> void:
	_unit = unit
	var grid := controller.grid
	var line_of_sight := LineOfSight.new(grid.board)
	_reach = grid.find_reachable(
		grid.tile_at(unit.global_position),
		unit.state.tiles_for(unit.state.moves_left()),
		line_of_sight.known_obstacles(unit.state),
		line_of_sight.known_bodies(unit.state),
	)

	var tiles := {}
	for tile: Vector3i in _reach.steps:
		if _can_go_to(tile):
			tiles[tile] = _cost_color(_reach.steps[tile])
	controller.highlights.set_layer(HIGHLIGHT_LAYER, tiles)
	set_process(true)


func end() -> void:
	set_process(false)
	_stop_preview()
	controller.highlights.clear_layer(HIGHLIGHT_LAYER)
	_unit = null
	_reach = null


func handle_input(event: InputEvent) -> bool:
	if InputDevice.points_with_cursor() and event.is_action_pressed(&"confirm_action"):
		var tile: Variant = controller.pointed_tile()
		var member := _member_on(tile)
		if member != null:
			controller.squad.select(member)
		elif tile != null and _can_go_to(tile):
			_stop_preview()
			_move_to(tile)
		return true
	if event.is_action_pressed(&"execute_action") and event is InputEventMouseButton:
		_previewing = true
		_update_preview(controller.tile_under_cursor((event as InputEventMouseButton).position))
		return true
	if not _previewing:
		return false

	if event.is_action_released(&"execute_action"):
		var tile: Variant = _preview_tile
		_stop_preview()
		if tile != null:
			_move_to(tile)
		return true
	if event.is_action_pressed(&"cancel_action"):
		_stop_preview()
		return true
	return false


func confirm_hint() -> String:
	return "Select" if _member_on(controller.pointed_tile()) != null else "Move here"


## Whether the unit can walk to [param tile]: within its reach, and not one somebody lies on, which it can only walk over.
func _can_go_to(tile: Vector3i) -> bool:
	return _reach.can_stop(tile) and _reach.steps[tile] > 0


## The squad member other than the one moving who stands on [param tile], or
## null.
func _member_on(tile: Variant) -> Unit:
	if tile == null:
		return null
	for member in controller.squad.members:
		if member != _unit and member.is_up() and controller.grid.tile_at(member.global_position) == tile:
			return member
	return null


## Shows the path to [param tile], or none when it is null or out of reach.
func _update_preview(tile: Variant) -> void:
	if tile != null and not _can_go_to(tile):
		tile = null
	if tile == _preview_tile:
		return
	_preview_tile = tile

	if tile == null:
		controller.highlights.clear_layer(PATH_LAYER)
		return
	var tiles := {}
	for step in _reach.path_to(tile):
		tiles[step] = _cost_color(_reach.steps[step])
	controller.highlights.set_layer(PATH_LAYER, tiles, PATH_FILL)


func _stop_preview() -> void:
	_previewing = false
	_preview_tile = null
	controller.highlights.clear_layer(PATH_LAYER)


func _move_to(tile: Vector3i) -> void:
	controller.highlights.clear_layer(HIGHLIGHT_LAYER)
	await controller.carry_out({"kind": "move", "unit": _unit.id, "path": _reach.path_to(tile)})
	completed.emit()


## Action points needed to walk [param steps] tiles.
func _cost(steps: int) -> int:
	return _unit.state.moves_for(steps)


func _cost_color(steps: int) -> Color:
	var cost := _cost(steps) - _unit.free_moves
	return FreeMoveBadge.COLOR if cost <= 0 else COST_COLORS[mini(cost, COST_COLORS.size()) - 1]
