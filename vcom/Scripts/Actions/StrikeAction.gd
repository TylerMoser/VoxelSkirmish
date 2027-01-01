## Strike an enemy standing next to the unit with a melee weapon it carries, for the actions
## that takes ([member Weapon.strike], and more after the first of a turn if the weapon says
## so: [member Weapon.additional_attack_actions]). Only a unit with one equipped has it, one with two unlike each
## other once for each ([member Unit.blades]), and it can be taken only while an enemy is next to the unit, or
## for a unit with Charge within its reach (below), next to as
## [method Tactics.is_next_to] has it, so the enemy AI's point-blank range and
## this reach cannot drift apart.
##
## Lined up as a shot is ([ShootAction]): the targets on offer are the enemies next to the
## unit, nearest first (straight across before diagonal), and the reticle and what is under
## it ([AttackPanel]) follow the one lined up, seen past the striker's shoulder
## ([method CameraDirector.line_up_strike]) or, failing that, from above.
##
##   Cycle targets - Tab, or Shift+Tab to go back; or click another target.
##   Strike        - Enter or Space, click the target lined up, or click Strike.
##   Go back       - Esc or right-click, to Move and the view from above.
##
## As with a shot, a click on another target lines it up rather than striking
## it, and the cursor turns to a hand over any target. With the gamepad, as a
## shot is lined up: LB / RB, A, B, and from above the tile cursor on the target, which
## the arrow keys move too.
##
## From above, a target is seen as it is lined up, and the striker with it, the floor
## changed if it must, as a shot's is ([method CombatGrid.show_floor_of]), and the camera
## goes to one out of view, but for one that was clicked: the player may have scrolled away.
##
## [b]Charge[/b] ([method Combatant.can_charge]), a skill, has the unit move first, up to one move and
## for nothing, as a melee attack of XCOM 2's does. Its targets are then every enemy it can get next to
## and still see to begin with, and it is always lined up from above, where there is a tile to choose:
## those the target can be struck from are marked, with the way to the one lined up, the
## nearest to start with, and the odds and all the rest are worked out from there.
##
##   Choose a tile - point at it, with the mouse or the tile cursor.
##   Strike        - click it, or as any strike.
##
## The odds are [method HitChance.for_strike]'s, worked out once when the
## target is lined up, and the blow is played by [Playback]. What else it would do is worked
## out as the battle will ([Striking]) and shown on the map: a bracket on everyone an axe
## would cleave through, with what that does to them, and the tile a hammer would send the
## target to. Only somebody in the way whom the squad does not see can prove that wrong. While a target
## is lined up the unit squares up to it, its weapon drawn; the blow lands as
## the swing does, with its damage or a miss called over the target, and the
## action is done once the swing is through.
class_name StrikeAction
extends UnitAction

@export var enemy_group := &"enemies"
@export var overlay_path: NodePath = ^"../../HUD/ShotOverlay"

## The [TileHighlights] layer of the tile a strike would push its target to, and its colour.
const PUSH_LAYER := &"strike_push"
const PUSH_COLOR := Color(1.0, 0.62, 0.25, 0.9)
## The layers of the tiles a target can be struck from after a move, and of the way to the one lined
## up, in the colour of a move that takes no action.
const SPOT_LAYER := &"strike_from"
const PATH_LAYER := &"strike_path"
## The tile to strike from, gold as whatever goes ahead with an attack is, and how faint the others
## there are to choose are beside it and the way there.
const CHOSEN_COLOR := Color(1.0, 0.72, 0.1)
const SPOT_ALPHA := 0.5

var _unit: Unit
var _targets: Array[Unit] = []
## Index into [member _targets] of the target currently lined up.
var _index := 0
## The odds of the strike lined up, worked out once when it is lined up: the number
## the player is shown goes with the order, and the battle rolls no other.
var _estimate: HitChance.Estimate
var _overlay: ShotOverlay
## Where a unit with Charge could go before it strikes, null for any other; the tiles each target could be
## struck from, nearest first, its own among them if it need not move; and the one lined up.
var _reach: Board.Reach
var _spots := {}
var _spot := Vector3i.ZERO
## Whether the view has been over the striker's shoulder since the action was taken up.
var _was_close := false
## Whether the targeting camera was switched on as the target was last shown (see
## [ShootAction]).
var _shown_with := false


func _init() -> void:
	display_name = "Strike"
	icon = preload("res://UI/Icons/strike.png")
	required_tag = Item.MELEE
	by_weapon = true
	is_attack = true


func _ready() -> void:
	set_process(false)
	_overlay = get_node_or_null(overlay_path) as ShotOverlay
	if _overlay == null:
		push_error("StrikeAction: no ShotOverlay at '%s'." % overlay_path)
	else:
		_overlay.confirmed.connect(_on_confirmed)


# Every frame, as the camera moves under a still cursor (see ShootAction).
func _process(_delta: float) -> void:
	if _shown_with != CameraDirector.targeting and not controller.busy:
		_show_target()
	var hovered := hovered_unit() if not controller.busy else null
	var at_spot := false
	if _reach != null and not controller.busy and not InputDevice.menu_up and not InputDevice.points_with_cursor():
		var tile: Variant = _tile_pointed_at(get_viewport().get_mouse_position(), hovered)
		at_spot = tile != null and not _targets.has(hovered)
		if at_spot:
			_choose_spot(tile)
	point_at_target(at_spot or (hovered != null and _targets.has(hovered)))


func weapons(unit: Unit) -> Array[Weapon]:
	return unit.blades


## Its button shows the weapon it is made with, a choice of them or not: an axe is no sword.
func button_icon(unit: Unit) -> Texture2D:
	var blade := unit.state.blade(which)
	return blade.action_icon if blade != null and blade.action_icon != null else icon


func is_available(unit: Unit) -> bool:
	return unit.actions_remaining >= unit.strike_cost(which) and not _enemies_in_reach(unit).is_empty()


func describe(unit: Unit) -> String:
	var blade := unit.blades[which]
	var rules := blade.rule_names()
	var whom := "Hit an enemy next to %s" % unit.display_name
	if unit.state.can_charge():
		var far := unit.state.move_tiles()
		whom = "Move up to %d tile%s for nothing, and hit an enemy next to %s there" % [
			far, "" if far == 1 else "s", unit.display_name]
	return "%s, for %s damage%s. %s" % [
		whom, Blow.words(Blow.of_blade(unit.state, which).span()), "" if rules.is_empty() else " (%s)" % rules,
		attack_cost_text(blade, unit.strike_cost(which), blade.strike)]


func why_not(unit: Unit) -> String:
	var tired := too_few_actions(unit, unit.strike_cost(which))
	if not tired.is_empty():
		return tired
	return ("No enemy that %s can get to." if unit.state.can_charge() else "No enemy next to %s.") % unit.display_name


func begin(unit: Unit) -> void:
	_unit = unit
	_spots.clear()
	_reach = _reach_of(unit)
	_targets = _enemies_in_reach(unit, _reach, _spots)
	_index = maxi(_targets.find(first), 0) if first != null else 0
	first = null
	_line_up()
	set_process(true)


func end() -> void:
	set_process(false)
	point_at_target(false)
	if controller.director != null:
		controller.director.let_go()
	if _unit != null:
		_unit.stand_easy()
		_unit.show_blade(_unit.state.drawn_blade)
	_unit = null
	if _was_close:
		controller.put_cursor_back()
	_was_close = false
	_targets.clear()
	_index = 0
	_estimate = null
	_reach = null
	_spots.clear()
	_clear_aim()


func handle_input(event: InputEvent) -> bool:
	# Tab belongs to the targets for as long as the action is up, as it does
	# while aiming a shot.
	if _targets.is_empty():
		return false
	# Shift+Tab also matches the plain Tab action, so check it first.
	if event.is_action_pressed(&"previous_target"):
		_cycle(-1)
	elif event.is_action_pressed(&"next_target"):
		_cycle(1)
	elif event.is_action_pressed(&"confirm_action"):
		_strike()
	else:
		return _click(clicked_unit(event)) or _click_spot(event)
	return true


## The enemy lined up right now, or null while the unit has none next to it.
func current_target() -> Variant:
	return _targets[_index] if not _targets.is_empty() else null


## Makes the strike that is lined up, at the odds the player was shown, after the move that is part of
## it if there is one. The action is spent whether it lands or not.
func _strike() -> void:
	var lined_up: Variant = current_target()
	if lined_up == null:
		return
	var order := {
		"kind": "strike", "unit": _unit.id, "blade": which, "target": (lined_up as Unit).id,
		"chance": _estimate.chance,
	}
	if _reach != null:
		order["path"] = _reach.path_to(_spot)
	await controller.carry_out(order, _clear_aim)
	completed.emit()


func _clear_aim() -> void:
	if _overlay != null:
		_overlay.clear()
	for layer: StringName in [PUSH_LAYER, SPOT_LAYER, PATH_LAYER]:
		controller.highlights.clear_layer(layer)


func _cycle(step: int) -> void:
	_index = posmod(_index + step, _targets.size())
	_line_up()


## Lines up the target at [member _index], from the nearest tile there is.
func _line_up(clicked := false) -> void:
	var target: Variant = current_target()
	if target != null and _spots.has(target):
		_spot = _spots[target][0]
	_show_target(clicked)


## Strikes [param clicked] if it is the target lined up, lines it up if it is
## another target, and leaves anything else alone, returning false. [param on_map] says it
## was clicked where it stands, and not on its head in the row.
func _click(clicked: Unit, on_map := true) -> bool:
	var at := _targets.find(clicked) if clicked != null else -1
	if at < 0:
		return false
	if at == _index:
		_strike()
	else:
		_index = at
		_line_up(on_map)
	return true


## A click on a tile the target can be struck from: strikes from there, if that is what the player has been
## shown, as it is as soon as the mouse is over it.
func _click_spot(event: InputEvent) -> bool:
	if _reach == null or not is_click(event) or goes_back_on(event):
		return false
	var tile: Variant = _tile_pointed_at((event as InputEventMouseButton).position, hovered_unit())
	if tile == null:
		return false
	if tile == _spot:
		_strike()
	else:
		_choose_spot(tile)
	return true


## The tile at [param screen_position], or that of the unit itself if [param hovered] is what is there, if
## the target can be struck from it; else null.
func _tile_pointed_at(screen_position: Vector2, hovered: Unit) -> Variant:
	var tile: Variant = (
		controller.grid.tile_at(_unit.global_position) if hovered == _unit
		else controller.tile_under_cursor(screen_position))
	return tile if tile != null and _spots.get(current_target(), []).has(tile) else null


## Lines the target up from [param tile], one of those it can be struck from.
func _choose_spot(tile: Vector3i) -> void:
	if tile == _spot:
		return
	_spot = tile
	_show_strike()


## A click on the unit itself, to strike from where it stands.
func takes_click_on(unit: Unit) -> bool:
	return (
		_reach != null and unit == _unit
		and _spots.get(current_target(), []).has(controller.grid.tile_at(unit.global_position)))


func confirm_hint() -> String:
	return "Strike"


## A right-click goes back as well, as it does while aiming a shot.
func goes_back_on(event: InputEvent) -> bool:
	return super(event) or event.is_action_pressed(&"execute_action")


## Back above after a strike, as after a shot.
func stays_up() -> bool:
	return not CameraDirector.targeting


func lined_up() -> Unit:
	return current_target()


func cycles_targets() -> bool:
	return true


## The cursor moved on to [param tile]: an enemy to be struck there is lined
## up, or if the one that is can be struck from there, that is where from.
func cursor_moved(tile: Vector3i) -> void:
	for at in _targets.size():
		if at != _index and controller.grid.tile_at(_targets[at].global_position) == tile:
			_index = at
			_line_up()
			return
	if _reach != null and _spots.get(current_target(), []).has(tile):
		_choose_spot(tile)


func pointer_changed(_striker: Unit) -> void:
	_show_target()


func odds(unit: Unit) -> Array:
	if unit.actions_remaining < unit.strike_cost(which):
		return []
	var spots := {}
	var enemies := _enemies_in_reach(unit, _reach_of(unit), spots)
	return enemies.map(func(enemy: Unit) -> Array:
		return [enemy, _odds_from(spots[enemy][0] if spots.has(enemy) else null, unit, enemy).chance])


func pick(target: Unit) -> void:
	_click(target, false)


## The panel's button: strike, if this is what is lined up.
func _on_confirmed() -> void:
	if controller.active == self and not controller.busy and current_target() != null:
		_strike()


## Where [param unit] could move to as part of a strike, one move away at the most, or null if it has no Charge.
func _reach_of(unit: Unit) -> Board.Reach:
	if not unit.state.can_charge():
		return null
	var grid := controller.grid
	var line_of_sight := LineOfSight.new(grid.board)
	return grid.find_reachable(
		grid.tile_at(unit.global_position), unit.state.move_tiles(),
		line_of_sight.known_obstacles(unit.state), line_of_sight.known_bodies(unit.state))


## The odds of [param unit]'s strike at [param target] from [param spot], or from where it stands if that is null.
func _odds_from(spot: Variant, unit: Unit, target: Unit) -> HitChance.Estimate:
	return _from(spot, unit, func() -> HitChance.Estimate:
		return HitChance.for_strike(LineOfSight.new(controller.grid.board), unit.state, target.state, which))


## What [param work] returns, called with [param unit] taken to stand on [param spot], as it will as it
## strikes: whom it sees and who sees it from there, and which way a blow would go.
func _from(spot: Variant, unit: Unit, work: Callable) -> Variant:
	if spot != null:
		unit.state.pinned = controller.grid.tile_position(spot)
	var came_of_it: Variant = work.call()
	if spot != null:
		unit.state.pinned = null
	return came_of_it


## The living enemies [param unit] could strike that the squad sees, nearest first: those standing next to
## it, or, with [param reach] ([method _reach_of]), next to a tile of that. [param spots] is given those tiles,
## for each enemy, nearest first.
func _enemies_in_reach(unit: Unit, reach: Board.Reach = _reach_of(unit), spots := {}) -> Array[Unit]:
	var grid := controller.grid
	var line_of_sight := LineOfSight.new(grid.board)
	var tile := grid.tile_at(unit.global_position)
	var found: Array[Unit] = []
	for node in get_tree().get_nodes_in_group(enemy_group):
		var enemy := node as Unit
		if enemy == null or enemy.health <= 0:
			continue
		var at := grid.tile_at(enemy.global_position)
		var from_here := Tactics.is_next_to(tile, at)
		if reach != null:
			var from: Array = reach.steps.keys().filter(func(step: Vector3i) -> bool:
				return reach.can_stop(step) and Tactics.is_next_to(step, at))
			from_here = not from.is_empty()
			# As many steps off, the one straight across from them before one at a corner.
			from.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
				if reach.steps[a] != reach.steps[b]:
					return reach.steps[a] < reach.steps[b]
				return (a - at).length_squared() < (b - at).length_squared())
			spots[enemy] = from
		if from_here and line_of_sight.is_revealed(enemy.state, unit.state.side):
			found.append(enemy)
	var here := unit.global_position
	found.sort_custom(func(a: Unit, b: Unit) -> bool:
		return here.distance_squared_to(a.global_position) < here.distance_squared_to(b.global_position))
	return found


## Shows the strike lined up. [param clicked] says it was lined up by a click on the
## target: from above, the camera stays where it is then, as with a shot.
func _show_target(clicked := false) -> void:
	var lined_up: Variant = current_target()
	if lined_up == null:
		return
	var target := lined_up as Unit
	_unit.show_blade(which)
	_unit.ready_strike(target.global_position)
	_shown_with = CameraDirector.targeting
	var stays := clicked and not controller.is_close()
	if _reach == null and controller.director != null and controller.director.line_up_strike(_unit, target):
		_was_close = true
	else:
		controller.grid.show_floor_of([target.global_position, _unit.global_position])
		if InputDevice.points_with_cursor() and controller.cursor != null:
			controller.cursor.snap_to(controller.grid.tile_at(target.global_position))
		elif controller.camera_rig != null and not stays:
			controller.camera_rig.bring_into_view(target)
	_show_strike()


## Shows what the strike lined up would do, and its odds, from where it would be struck: the tile the unit is
## on, or with Charge the one it would move to, and the way there.
func _show_strike() -> void:
	var target := current_target() as Unit
	var grid := controller.grid
	var from: Variant = null
	if _reach != null:
		from = _spot
		_show_way(target)
	_estimate = _odds_from(from, _unit, target)
	var blade := _unit.blades[which]
	var striking := Striking.new(grid.board)
	var pushed_to: Variant = null
	controller.highlights.clear_layer(PUSH_LAYER)
	if blade.push:
		pushed_to = _from(from, _unit, func() -> Variant:
			return striking.pushed_to(
				_unit.state, target.state, LineOfSight.new(grid.board).known_obstacles(_unit.state)))
		if pushed_to != null:
			controller.highlights.set_layer(PUSH_LAYER, {pushed_to: PUSH_COLOR})
	if _overlay == null:
		return
	# From where it would be struck: who is near the unit there may take its Strength away.
	var blow: Blow = _from(
		from, _unit, Blow.of_strike.bind(_unit.state, which, target.state, blade.push and pushed_to == null))
	var others := []
	if blade.cleave:
		for other: Combatant in _from(from, _unit, striking.cleaved.bind(_unit.state, target.state)):
			others.append([
				grid.cell_center(LineOfSight.eye_cell(grid.tile_at(other.position))),
				Blow.words(other.damage_range(blow.cleaving(_unit.state, target.state, other))), false])
	_from(from, _unit, _overlay.show_strike.bind(
		grid.cell_center(LineOfSight.eye_cell(from if from != null else grid.tile_at(_unit.global_position))),
		grid.cell_center(LineOfSight.eye_cell(grid.tile_at(target.global_position))),
		_unit,
		target,
		_estimate,
		which,
		pushed_to,
		others,
		_reach.steps[_spot] if _reach != null else 0,
	))


## Marks the tiles [param target] can be struck from, and the way to the one lined up.
func _show_way(target: Unit) -> void:
	var tiles := {}
	for tile: Vector3i in _spots[target]:
		tiles[tile] = Color(FreeMoveBadge.COLOR, SPOT_ALPHA)
	controller.highlights.set_layer(SPOT_LAYER, tiles)
	var way := {}
	for tile in _reach.path_to(_spot):
		way[tile] = FreeMoveBadge.COLOR
	way[_spot] = CHOSEN_COLOR
	controller.highlights.set_layer(PATH_LAYER, way, MoveAction.PATH_FILL)
