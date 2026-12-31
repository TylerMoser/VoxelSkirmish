## Base for doing something for one action to somebody the unit can see within so many tiles, for certain: lending an ally an
## action ([LendAction]), or naming what an enemy owes ([NameDebtAction]). How far off that may be is the skill's to say, and
## the ground within it is tinted while the action is up.
##
## On offer is everybody it would do anything for, nearest first. Lined up as a mark is, from above, in the action's own
## colour, the panel saying what it does rather than a chance, since nothing is rolled.
##
##   Cycle targets - Tab, or Shift+Tab to go back; or click another, or an enemy's head in the row of them.
##   Go ahead      - Enter or Space, click whoever is lined up, or the tick beside what it does.
##   Go back       - right-click, as from a shot.
##
## With the gamepad: LB / RB, A, and the tile cursor on them, which the arrow keys move too.
##
## The unit turns to whoever is lined up, and points at them as it goes ahead ([method Unit.point_at]).
class_name ReachAction
extends UnitAction

const RANGE_LAYER := &"skill_range"
## Faint, so the terrain still reads through a field of tiles.
const RANGE_ALPHA := 0.5
const RANGE_FILL := 0.22

@export var overlay_path: NodePath = ^"../../HUD/ShotOverlay"

var _unit: Unit
var _targets: Array[Unit] = []
## Index into [member _targets] of whoever is lined up.
var _index := 0
var _overlay: ShotOverlay


func _ready() -> void:
	set_process(false)
	_overlay = get_node_or_null(overlay_path) as ShotOverlay
	if _overlay == null:
		push_error("%s: no ShotOverlay at '%s'." % [name, overlay_path])
	else:
		_overlay.confirmed.connect(_on_confirmed)


# Every frame, as the camera moves under a still cursor (see ShootAction).
func _process(_delta: float) -> void:
	point_at_target(not controller.busy and _targets.has(hovered_unit()))


# --- For each kind to say ----------------------------------------------------


## The kind of order it is ([constant Battle.ORDERS]), what it costs, and the colour of all it draws.
func _order() -> String:
	return ""


func _cost() -> int:
	return 1


func _color() -> Color:
	return Color.WHITE


## How far off, in tiles, [param _doer] can do it.
func _reach(_doer: Unit) -> int:
	return 0


## Whether it would do anything for [param _target] if [param _doer] could reach them.
func _is_for(_doer: Unit, _target: Unit) -> bool:
	return false


## The panel's words on [param _target], lined up: a line on how things stand, and what it does.
func _status_of(_target: Unit) -> String:
	return ""


func _worth() -> String:
	return ""


# -----------------------------------------------------------------------------


func is_available(unit: Unit) -> bool:
	return unit.actions_remaining >= _cost() and not _within_reach(unit).is_empty()


func begin(unit: Unit) -> void:
	_unit = unit
	_targets = _within_reach(unit)
	_index = maxi(_targets.find(first), 0)
	first = null
	show_range(controller, unit, _reach(unit), _color())
	_show_target()
	set_process(true)


## Tints the ground [param unit] can see within [param reach] tiles, in [param color].
static func show_range(on: ActionController, unit: Unit, reach: int, color: Color) -> void:
	var tiles := {}
	for tile: Vector3i in LineOfSight.new(on.grid.board).tiles_within(unit.state, reach):
		tiles[tile] = Color(color, RANGE_ALPHA)
	on.highlights.set_layer(RANGE_LAYER, tiles, RANGE_FILL)


func end() -> void:
	set_process(false)
	point_at_target(false)
	if _unit != null:
		_unit.stand_easy()
	_unit = null
	_targets.clear()
	_index = 0
	_clear_aim()


func handle_input(event: InputEvent) -> bool:
	# Tab belongs to the targets for as long as the action is up, as it does with a shot lined up.
	if _targets.is_empty():
		return false
	# Shift+Tab also matches the plain Tab action, so check it first.
	if event.is_action_pressed(&"previous_target"):
		_cycle(-1)
	elif event.is_action_pressed(&"next_target"):
		_cycle(1)
	elif event.is_action_pressed(&"confirm_action"):
		_go_ahead()
	else:
		return _click(clicked_unit(event))
	return true


## A right-click goes back as well, as from anybody lined up.
func goes_back_on(event: InputEvent) -> bool:
	return super(event) or event.is_action_pressed(&"execute_action")


func cycles_targets() -> bool:
	return true


func lined_up() -> Unit:
	return _targets[_index] if not _targets.is_empty() else null


## A left click on a squad member on offer is the action's, as with a medkit ([UseMedkitAction]).
func takes_click_on(unit: Unit) -> bool:
	return _targets.has(unit)


func pick(target: Unit) -> void:
	_click(target, false)


## The cursor moved on to [param tile]: whoever is on offer there is lined up.
func cursor_moved(tile: Vector3i) -> void:
	for at in _targets.size():
		if at != _index and controller.grid.tile_at(_targets[at].global_position) == tile:
			_index = at
			_show_target()
			return


func pointer_changed(_doer: Unit) -> void:
	_show_target()


## Does it to whoever is lined up. Nothing is rolled: it always works.
func _go_ahead() -> void:
	var target := lined_up()
	if target == null:
		return
	await controller.carry_out({"kind": _order(), "unit": _unit.id, "target": target.id}, _clear_aim)
	completed.emit()


func _clear_aim() -> void:
	controller.highlights.clear_layer(RANGE_LAYER)
	if _overlay != null:
		_overlay.clear()


func _cycle(step: int) -> void:
	_index = posmod(_index + step, _targets.size())
	_show_target()


## Goes ahead with [param clicked] if they are the one lined up, lines them up if they are another of them, and leaves
## anything else alone, returning false. [param on_map] says they were clicked where they stand, and not on
## their head in the row.
func _click(clicked: Unit, on_map := true) -> bool:
	var at := _targets.find(clicked) if clicked != null else -1
	if at < 0:
		return false
	if at == _index:
		_go_ahead()
	else:
		_index = at
		_show_target(on_map)
	return true


## The tick on the panel: go ahead, if this is what is lined up.
func _on_confirmed() -> void:
	if controller.active == self and not controller.busy and lined_up() != null:
		_go_ahead()


## Everybody it could be done to now, nearest first.
func _within_reach(unit: Unit) -> Array[Unit]:
	var line_of_sight := LineOfSight.new(controller.grid.board)
	var found: Array[Unit] = []
	for each in controller.grid.board.combatants:
		var other := Unit.of(each)
		if other == null or other == unit or not each.is_alive() or not _is_for(unit, other):
			continue
		if line_of_sight.makes_out(unit.state, each, _reach(unit)):
			found.append(other)
	var from := unit.global_position
	found.sort_custom(func(a: Unit, b: Unit) -> bool:
		return from.distance_squared_to(a.global_position) < from.distance_squared_to(b.global_position))
	return found


## Shows whoever is lined up. [param clicked] says they were lined up by a click on them:
## the camera stays where it is then, as with a strike.
func _show_target(clicked := false) -> void:
	var target := lined_up()
	if target == null:
		return
	var grid := controller.grid
	grid.show_floor_of([target.global_position, _unit.global_position])
	_unit.attend(target)
	if InputDevice.points_with_cursor() and controller.cursor != null:
		controller.cursor.snap_to(grid.tile_at(target.global_position))
	elif controller.camera_rig != null and not clicked:
		controller.camera_rig.bring_into_view(target)
	if _overlay != null:
		_overlay.show_pointed(
			grid.cell_center(LineOfSight.eye_cell(grid.tile_at(_unit.global_position))),
			grid.cell_center(LineOfSight.eye_cell(grid.tile_at(target.global_position))),
			target, _status_of(target), display_name, _worth(), _color())
