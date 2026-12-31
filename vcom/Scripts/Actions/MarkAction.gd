## Mark an enemy for the rest of the squad, for one action: until the player's next turn everyone on the unit's
## side hits them the more easily, with shots and strikes, on their own turn and in reactions alike
## ([member Combatant.marks]). Only a unit with the skill for it has the action
## ([constant Abilities.MARK]), and a gun, since whoever it marks is somebody it could shoot at: it needs no
## round in the magazine for that, nor the actions a shot takes ([method LineOfSight.could_shoot]).
##
## On offer are the enemies it could shoot that its mark would do anything for: nobody can be marked twice over
## for more ([method Combatant.would_gain_from]). Lined up as a medkit is, from above, in violet, the panel
## showing what every attack on them would gain rather than a chance, since nothing is rolled; and each has a head
## in the row of targets ([TargetRow]).
##
##   Cycle targets - Tab, or Shift+Tab to go back; or click another, or their head.
##   Mark          - Enter or Space, click the enemy lined up, or the tick beside what it does.
##   Go back       - right-click, as from a shot.
##
## With the gamepad: LB / RB, A, and the tile cursor on the enemy, which the arrow keys move too.
##
## While an enemy is lined up the unit turns to them, and marking them it points them out
## ([method Unit.point_out]).
class_name MarkAction
extends UnitAction

## Action points marking somebody costs.
const COST := Battle.MARK_COST

@export var enemy_group := &"enemies"
@export var overlay_path: NodePath = ^"../../HUD/ShotOverlay"

var _unit: Unit
var _targets: Array[Unit] = []
## Index into [member _targets] of the enemy currently lined up.
var _index := 0
var _overlay: ShotOverlay


func _init() -> void:
	display_name = "Mark"
	icon = preload("res://UI/Icons/mark.png")
	required_tag = Item.GUN
	required_ability = Abilities.MARK


func _ready() -> void:
	set_process(false)
	_overlay = get_node_or_null(overlay_path) as ShotOverlay
	if _overlay == null:
		push_error("MarkAction: no ShotOverlay at '%s'." % overlay_path)
	else:
		_overlay.confirmed.connect(_on_confirmed)


# Every frame, as the camera moves under a still cursor (see ShootAction).
func _process(_delta: float) -> void:
	point_at_target(not controller.busy and _targets.has(hovered_unit()))


func is_available(unit: Unit) -> bool:
	return unit.actions_remaining >= COST and not _enemies(unit).is_empty()


func describe(unit: Unit) -> String:
	return "Mark an enemy you could shoot at: until your next turn, everyone on your side attacks them at %s. Costs %s." % [
		MarkBadge.words(unit.state.mark_of_its()), actions_text(COST)]


func why_not(unit: Unit) -> String:
	var tired := too_few_actions(unit, COST)
	if not tired.is_empty():
		return tired
	return "No enemy in sight of their gun is left to mark."


func begin(unit: Unit) -> void:
	_unit = unit
	_targets = _enemies(unit)
	_index = maxi(_targets.find(first), 0)
	first = null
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
		_mark()
	else:
		return _click(clicked_unit(event))
	return true


func confirm_hint() -> String:
	return "Mark"


## A right-click goes back as well, as from any enemy lined up.
func goes_back_on(event: InputEvent) -> bool:
	return super(event) or event.is_action_pressed(&"execute_action")


func cycles_targets() -> bool:
	return true


func lined_up() -> Unit:
	return _targets[_index] if not _targets.is_empty() else null


## Those it could mark, while it is up: it is no attack, whose odds are there to see without asking.
func odds(unit: Unit) -> Array:
	if controller.active != self or not is_available(unit):
		return []
	var words := "+%d" % unit.state.mark_of_its().x
	return _enemies(unit).map(func(enemy: Unit) -> Array: return [enemy, words])


func pick(target: Unit) -> void:
	_click(target, false)


## The cursor moved on to [param tile]: an enemy standing there who can be marked is lined up.
func cursor_moved(tile: Vector3i) -> void:
	for at in _targets.size():
		if at != _index and controller.grid.tile_at(_targets[at].global_position) == tile:
			_index = at
			_show_target()
			return


func pointer_changed(_marker: Unit) -> void:
	_show_target()


## Marks the enemy lined up. Nothing is rolled: it always works.
func _mark() -> void:
	var target := lined_up()
	if target == null:
		return
	await controller.carry_out({"kind": "mark", "unit": _unit.id, "target": target.id}, _clear_aim)
	completed.emit()


func _clear_aim() -> void:
	if _overlay != null:
		_overlay.clear()


func _cycle(step: int) -> void:
	_index = posmod(_index + step, _targets.size())
	_show_target()


## Marks [param clicked] if they are the one lined up, lines them up if they are another of them, and leaves
## anything else alone, returning false. [param on_map] says they were clicked where they stand, and not on
## their head in the row.
func _click(clicked: Unit, on_map := true) -> bool:
	var at := _targets.find(clicked) if clicked != null else -1
	if at < 0:
		return false
	if at == _index:
		_mark()
	else:
		_index = at
		_show_target(on_map)
	return true


## The tick on the panel: mark them, if this is what is lined up.
func _on_confirmed() -> void:
	if controller.active == self and not controller.busy and lined_up() != null:
		_mark()


## The enemies [param unit] could mark, nearest first.
func _enemies(unit: Unit) -> Array[Unit]:
	var line_of_sight := LineOfSight.new(controller.grid.board)
	var enemies: Array[Unit] = []
	for node in get_tree().get_nodes_in_group(enemy_group):
		var enemy := node as Unit
		if enemy == null or not enemy.state.is_alive() or not enemy.state.would_gain_from(unit.state):
			continue
		if line_of_sight.could_shoot(unit.state, enemy.state):
			enemies.append(enemy)
	var from := unit.global_position
	enemies.sort_custom(func(a: Unit, b: Unit) -> bool:
		return from.distance_squared_to(a.global_position) < from.distance_squared_to(b.global_position))
	return enemies


## Shows the enemy lined up. [param clicked] says they were lined up by a click on them:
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
		_overlay.show_mark(
			grid.cell_center(LineOfSight.eye_cell(grid.tile_at(_unit.global_position))),
			grid.cell_center(LineOfSight.eye_cell(grid.tile_at(target.global_position))),
			target,
			_unit.state.mark_of_its(),
		)
