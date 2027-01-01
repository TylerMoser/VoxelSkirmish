## Stabilize an ally who is down next to the unit, for one action: they get up with [constant Combatant.STABILIZED_HEALTH]
## health, and one action if it is their turn. Everyone can, with bare hands; a medkit does the same and gives back more
## ([UseMedkitAction]). Nothing is rolled: it always works.
##
## The unit has it only while it could be taken there and then ([method is_granted]), so its button is on the bar only beside
## somebody who is down (the user's), and it is the last of them, so that none of the others is moved along by it.
##
## Lined up as a medkit is, on whoever is down next to the unit, next to as [method Tactics.is_next_to] has it, nearest first:
##
##   Cycle allies - Tab, or Shift+Tab to go back; or click another.
##   Stabilize    - Enter or Space, click the ally lined up (either button), or click the tick beside them.
class_name StabilizeAction
extends UnitAction

const COST := Battle.STABILIZE_COST

## The unit's own side, whose downed it can bring up.
@export var ally_group := &"players"
@export var overlay_path: NodePath = ^"../../HUD/ShotOverlay"

var _unit: Unit
var _targets: Array[Unit] = []
## Index into [member _targets] of the ally currently lined up.
var _index := 0
var _overlay: ShotOverlay


func _init() -> void:
	display_name = "Stabilize"
	icon = preload("res://UI/Icons/stabilize.png")


func _ready() -> void:
	set_process(false)
	_overlay = get_node_or_null(overlay_path) as ShotOverlay
	if _overlay == null:
		push_error("StabilizeAction: no ShotOverlay at '%s'." % overlay_path)
	else:
		_overlay.confirmed.connect(_on_confirmed)


# Every frame, as the camera moves under a still cursor (see ShootAction).
func _process(_delta: float) -> void:
	point_at_target(not controller.busy and _targets.has(hovered_unit()))


func is_granted(unit: Unit) -> bool:
	return is_available(unit)


func is_available(unit: Unit) -> bool:
	return unit.actions_remaining >= COST and not _downed_beside(unit).is_empty()


func describe(_unit: Unit) -> String:
	return "Get an ally beside them back up with %d HP. Costs %s." % [Combatant.STABILIZED_HEALTH, actions_text(COST)]


func begin(unit: Unit) -> void:
	_unit = unit
	_targets = _downed_beside(unit)
	_index = 0
	_show_target()
	set_process(true)


func end() -> void:
	set_process(false)
	point_at_target(false)
	if _unit != null:
		_unit.stand_easy()
	_unit = null
	_targets.clear()
	_index = 0
	if _overlay != null:
		_overlay.clear()


func handle_input(event: InputEvent) -> bool:
	if _targets.is_empty():
		return false
	# Shift+Tab also matches the plain Tab action, so check it first.
	if event.is_action_pressed(&"previous_target"):
		_cycle(-1)
	elif event.is_action_pressed(&"next_target"):
		_cycle(1)
	elif event.is_action_pressed(&"confirm_action"):
		_stabilize()
	else:
		return _click(clicked_unit(event))
	return true


## The ally lined up right now, or null.
func current_target() -> Variant:
	return _targets[_index] if not _targets.is_empty() else null


func confirm_hint() -> String:
	return "Stabilize"


func cycles_targets() -> bool:
	return true


func takes_click_on(unit: Unit) -> bool:
	return _targets.has(unit)


## The cursor moved on to [param tile]: an ally on offer who lies there is lined up.
func cursor_moved(tile: Vector3i) -> void:
	for at in _targets.size():
		if at != _index and controller.grid.tile_at(_targets[at].global_position) == tile:
			_index = at
			_show_target()
			return


func pointer_changed(_healer: Unit) -> void:
	_show_target()


func _stabilize() -> void:
	var lined_up: Variant = current_target()
	if lined_up == null:
		return
	await controller.carry_out(
		{"kind": "stabilize", "unit": _unit.id, "target": (lined_up as Unit).id}, _clear_aim)
	completed.emit()


func _clear_aim() -> void:
	if _overlay != null:
		_overlay.clear()


func _cycle(step: int) -> void:
	_index = posmod(_index + step, _targets.size())
	_show_target()


## Stabilizes [param clicked] if it is the ally lined up, lines it up if it is
## another of them, and leaves anything else alone, returning false.
func _click(clicked: Unit) -> bool:
	var at := _targets.find(clicked) if clicked != null else -1
	if at < 0:
		return false
	if at == _index:
		_stabilize()
	else:
		_index = at
		_show_target(true)
	return true


## The tick on the target panel.
func _on_confirmed() -> void:
	if controller.active == self and not controller.busy and current_target() != null:
		_stabilize()


## The allies who are down next to [param unit], nearest first.
func _downed_beside(unit: Unit) -> Array[Unit]:
	var found: Array[Unit] = []
	var grid := controller.grid
	var tile := grid.tile_at(unit.global_position)
	for node in get_tree().get_nodes_in_group(ally_group):
		var ally := node as Unit
		if ally != null and ally != unit and ally.is_down() and Tactics.is_next_to(tile, grid.tile_at(ally.global_position)):
			found.append(ally)
	var from := unit.global_position
	found.sort_custom(func(a: Unit, b: Unit) -> bool:
		return from.distance_squared_to(a.global_position) < from.distance_squared_to(b.global_position))
	return found


## Shows the ally lined up. [param clicked] says they were lined up by a click on them:
## the camera stays where it is then, as with a strike.
func _show_target(clicked := false) -> void:
	var lined_up: Variant = current_target()
	if lined_up == null:
		return
	var target := lined_up as Unit
	var grid := controller.grid
	grid.show_floor_of([target.global_position, _unit.global_position])
	_unit.attend(target)
	if InputDevice.points_with_cursor() and controller.cursor != null:
		controller.cursor.snap_to(grid.tile_at(target.global_position))
	elif controller.camera_rig != null and not clicked:
		controller.camera_rig.bring_into_view(target)
	if _overlay != null:
		_overlay.show_heal(
			grid.cell_center(eye_cell_of(_unit, grid)), grid.cell_center(eye_cell_of(target, grid)),
			target, Combatant.STABILIZED_HEALTH, true, "Bare hands", confirm_hint())
