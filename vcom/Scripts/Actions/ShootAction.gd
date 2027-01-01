## Pick an enemy to fire at, for the actions the gun's [member Weapon.shoot] says (one, for
## the rifle). Only a unit carrying a gun
## has it, one with two guns once for each ([member UnitAction.by_weapon]), and it fires that
## gun ([member Unit.guns]), the unit changing to it as it is lined up, spending one shot of its magazine, a machine
## gun's five rounds together: with
## the magazine empty it is dimmed until a reload ([ReloadAction]).
##
## The targets on offer are whatever [LineOfSight] finds the unit a shot at: every
## enemy it has a clear line to, however far off, unless its gun does no damage from there
## ([method Weapon.reach]), but in the fog of war only those
## somebody in the squad sees. A unit behind high cover leans out around it to find
## its shot: its figure steps out there as the shot is lined up, and the tile is marked on
## the map. The sight line and reticle follow the target, with the odds, the damage and
## the button that fires under them ([AttackPanel]). A target it can only see where
## that target leans out of its own cover is seen leaning out there for as long as
## it is lined up, and through the shot.
##
## The view goes down over the shooter's shoulder, and from target to target
## ([method CameraDirector.line_up_shot]), as in XCOM 2, unless the player has that turned
## off or nowhere there shows the target: then it is lined up from above.
##
##   Cycle targets - Tab, or Shift+Tab to go back; or click another target, or its head in
##                   the row of them ([TargetRow]).
##   Fire          - Enter or Space, click the target lined up or its head, or click Fire.
##   Go back       - Esc or right-click, to Move and the view from above.
##
## A click on a target other than the one lined up lines it up rather than
## firing at it, so a shot is never taken at odds the player has not seen. The
## cursor turns to a hand over any target.
##
## With the gamepad LB / RB cycle the targets, A fires and B goes back. Seen from above,
## the tile cursor goes to the target lined up, taking the camera with it, and moving the
## cursor on to another target lines that one up; so does the one the arrow keys move.
##
## One with the skill to ask others to shoot at the same target has everybody who could on the panel, with their odds
## ([Assist], [AssistList]), and picks them there before firing: they shoot after, in that order, whatever came of it.
##
##   Ask for help  - R, or X on the gamepad: one choice of them after another, as many as may be asked first and
##                   nobody last; or click them, for any others and any order.
##
## From above, a target is seen as it is lined up, however it is, and the shooter with it:
## the floor changed to the one it is on if it is hidden with what the floor
## selector has cut away, or lost inside a house ([method CombatGrid.show_floor_of]).
## One out of view has the camera go to it: it may be a long way off.
## Not one that was clicked, which is in view already. As the action is put away the
## camera goes back to whoever is selected; or out of sight, as soon as the view is over
## their shoulder again.
##
## A shot that needs a step out is fired from out there, and the unit settles back into its
## cover after ([ShotPlayback]).
## Whether the shot lands is [HitChance]'s business, and where the round goes is
## [Ballistics]'s, both asked by the [Battle]. While a target is lined up the unit turns to it with its
## gun raised, and keeps facing it as it steps out and back.
class_name ShootAction
extends UnitAction

## Marker on the tile the shooter leans out to, when the shot needs one.
const STEP_OUT_LAYER := &"shoot_step_out"
## Seconds what came of a shot is looked at before the camera, having gone to its
## target, goes back.
const LOOK_SECONDS := 0.8
const STEP_OUT_COLOR := Color(1.0, 0.45, 0.35)

@export var enemy_group := &"enemies"
@export var overlay_path: NodePath = ^"../../HUD/ShotOverlay"

var _unit: Unit
var _shots: Array[LineOfSight.Shot] = []
## Index into [member _shots] of the target currently lined up.
var _index := 0
## The odds of the shot lined up, worked out once when it is lined up: the number
## the player is shown goes with the order, and the battle rolls no other.
var _estimate: HitChance.Estimate
var _overlay: ShotOverlay
## The target lined up, while the shot sees it only where it leans out of its
## cover, and so has its figure leaning out; null for one seen where it stands.
var _leaning: Unit
## Whether the camera has gone to a target, and is to come back ([method _is_to_come_back]).
var _went := false
## Whether the view has been over the shooter's shoulder since the action was taken up.
var _was_close := false
## What the battle is asked to have the unit do ([method _fire]).
var _order := "shoot"
## Everybody who could be asked to shoot at the target lined up as well, nearest first, and those who are, by their ids and
## in the order they fire.
var _offers: Array[Assist] = []
var _asked: Array[int] = []
## Whether the targeting camera was switched on as the shot lined up was last shown: the
## pause menu can switch it meanwhile.
var _shown_with := false


func _init() -> void:
	display_name = "Shoot"
	icon = preload("res://UI/Icons/shoot.png")
	required_tag = Item.GUN
	by_weapon = true
	is_attack = true


func _ready() -> void:
	set_process(false)
	_overlay = get_node_or_null(overlay_path) as ShotOverlay
	if _overlay == null:
		push_error("ShootAction: no ShotOverlay at '%s'." % overlay_path)
	else:
		_overlay.confirmed.connect(_on_confirmed)
		_overlay.assist_clicked.connect(_on_assist_clicked)


# Follow the mouse every frame, not only when it moves, as the camera pans and
# turns under a still cursor.
func _process(_delta: float) -> void:
	if _shown_with != CameraDirector.targeting and not controller.busy:
		_show_shot()
	point_at_target(not controller.busy and _index_of(hovered_unit()) >= 0)


func weapons(unit: Unit) -> Array[Weapon]:
	return unit.guns


## The shots left in each gun, of a unit with two to choose between: the magazine in the
## corner of the screen is only ever one's.
func uses_left(unit: Unit) -> int:
	return unit.rounds_in(which) if has_choice(unit) and unit.has_magazine(which) else -1


func is_available(unit: Unit) -> bool:
	return unit.actions_remaining >= _cost(unit) and unit.can_fire(which) and not _find_shots(unit).is_empty()


## What the action costs [param unit] now.
func _cost(unit: Unit) -> int:
	return unit.shoot_cost(which)


## How many of the shots in the magazine [param _unit_shooting] fires, for an action that fires more than the one;
## 0 for a shot like any other.
func _shots_fired(_unit_shooting: Unit) -> int:
	return 0


func describe(unit: Unit) -> String:
	var gun := unit.guns[which]
	return "Fire %sat any enemy your squad can see with nothing in the way, for %s. %s" % [
		"%d rounds " % gun.rounds if gun.rounds > 1 else "", _damage_text(unit, gun),
		_cost_text(unit, gun)]


## What each round of [param gun], one of [param unit]'s, does, in words: the first more than the others, with a skill that
## adds to it ([method Blow.of_shot]).
static func _damage_text(unit: Unit, gun: Weapon) -> String:
	var blow := Blow.of_round(gun)
	blow.added = unit.state.firepower(gun)
	var damage := "%s damage" % Blow.words(blow.span())
	if gun.rounds > 1:
		damage += (
			" each" if blow.added == 0
			else " with the first and %s with each after it" % Blow.words(Blow.of_round(gun).span()))
	if gun.damage_drop > 0:
		damage += ", %d less for every %d tiles" % [gun.damage_drop, Weapon.DISTANCE_STEP]
	return damage


## What a shot with [param gun] costs [param unit], in words: less for the first of a turn, with the skill for
## that ([constant Abilities.QUICKDRAW]).
func _cost_text(unit: Unit, gun: Weapon) -> String:
	var cost := unit.shoot_cost(which)
	if cost >= gun.shoot:
		return attack_cost_text(gun, cost, gun.shoot)
	return "The first shot this turn costs %s, and each after it %d." % [
		"no actions" if cost == 0 else actions_text(cost), gun.shoot + gun.additional_attack_actions]


func why_not(unit: Unit) -> String:
	var tired := too_few_actions(unit, _cost(unit))
	if not tired.is_empty():
		return tired
	if not unit.can_fire(which):
		return "Out of rounds: reload first."
	var line_of_sight := LineOfSight.new(controller.grid.board)
	if _enemies().any(func(enemy: Combatant) -> bool:
			return enemy.is_up() and line_of_sight.is_only_too_far(unit.state, enemy, which)):
		return "Out of range: the %s only does damage under %d tiles away." % [
			unit.guns[which].display_name, int(unit.guns[which].reach())]
	return "No clear shot at any enemy your squad can see."


func begin(unit: Unit) -> void:
	_unit = unit
	_shots = _find_shots(unit)
	_index = maxi(_index_of(first), 0)
	first = null
	_show_shot()
	set_process(true)


func end() -> void:
	set_process(false)
	point_at_target(false)
	if controller.director != null:
		controller.director.let_go()
	_come_back()
	if _unit != null:
		_unit.step_back()
		_unit.stand_easy()
		# Back to the gun it had out, unless it has fired this one.
		_unit.show_gun(_unit.state.drawn)
	_lean_back()
	if _was_close:
		controller.put_cursor_back()
	_was_close = false
	_unit = null
	_shots.clear()
	_index = 0
	_estimate = null
	_offers.clear()
	_asked.clear()
	_clear_aim()


func handle_input(event: InputEvent) -> bool:
	# Tab belongs to the targets for as long as the action is up, so it never
	# cycles the squad out from under the player mid-aim.
	if _shots.is_empty():
		return false
	# Shift+Tab also matches the plain Tab action, so check it first.
	if event.is_action_pressed(&"previous_target"):
		_cycle(-1)
	elif event.is_action_pressed(&"next_target"):
		_cycle(1)
	elif event.is_action_pressed(&"confirm_action"):
		_fire()
	elif event.is_action_pressed(&"ask_assist") and not _offers.is_empty():
		_ask_others()
	else:
		return _click(clicked_unit(event))
	return true


## The shot lined up right now, or null while the unit has no targets.
func current_shot() -> Variant:
	return _shots[_index] if not _shots.is_empty() else null


## Takes the shot that is lined up, at the odds the player was shown. The action is
## spent whether it lands or not.
func _fire() -> void:
	var shot: Variant = current_shot()
	if shot == null:
		return
	# The aim is dropped before anything moves: the target may be about to leave
	# the map, and the sight line is drawn from where the unit was.
	var order := {
		"kind": _order, "unit": _unit.id, "gun": which, "target": (shot as LineOfSight.Shot).target.id,
		"odds": _estimate.odds,
	}
	if not _asked.is_empty():
		order["assists"] = Assist.ordered(_assists_asked())
	var fired := await controller.carry_out(order, _clear_aim)
	if fired and _is_to_come_back():
		await get_tree().create_timer(LOOK_SECONDS, false).timeout
	completed.emit()


func _cycle(step: int) -> void:
	_index = posmod(_index + step, _shots.size())
	_show_shot()


## Fires on [param clicked] if it is the target lined up, lines it up if it is
## another target, and leaves anything else alone, returning false. [param on_map] says it
## was clicked where it stands, and not on its head in the row.
func _click(clicked: Unit, on_map := true) -> bool:
	var at := _index_of(clicked)
	if at < 0:
		return false
	if at == _index:
		_fire()
	else:
		_index = at
		_show_shot(on_map)
	return true


## Whether [param unit] may ask others to join in with this.
func _may_ask(unit: Unit) -> bool:
	return unit.state.can_ask()


## Looks for everybody who could shoot at whoever is lined up as well, still asking those asked already who can.
func _look_for_assists() -> void:
	var had_some := not _offers.is_empty()
	_offers.clear()
	if _may_ask(_unit):
		var target := (current_shot() as LineOfSight.Shot).target
		var line_of_sight := LineOfSight.new(controller.grid.board)
		_offers = Assist.all(line_of_sight, _unit.state, target)
		var able := _offers.map(func(offer: Assist) -> int: return offer.unit.id)
		_asked = _asked.filter(able.has)
		if not _asked.is_empty():
			_offers = Assist.all(line_of_sight, _unit.state, target, _asked)
	if _overlay != null:
		_overlay.show_assists(_unit, _offers, _asked)
	if had_some == _offers.is_empty():
		# There is something more, or less, for the gamepad's prompts to say.
		controller.changed.emit()


## Those asked, in the order they are to fire.
func _assists_asked() -> Array[Assist]:
	var assists: Array[Assist] = []
	for id in _asked:
		for offer in _offers:
			if offer.unit.id == id:
				assists.append(offer)
	return assists


## Goes on to the next choice of whom to ask ([method _ways_to_ask]), after the one that is made now.
func _ask_others() -> void:
	var ways := _ways_to_ask()
	var now := _asked.duplicate()
	now.sort()
	var at := -1
	for index in ways.size():
		var way: Array[int] = ways[index].duplicate()
		way.sort()
		if way == now:
			at = index
	_asked = ways[posmod(at + 1, ways.size())]
	Sounds.play(&"select_action")
	_look_for_assists()


## Every choice of whom to ask: as many as may be, the nearest of them first, then fewer, and nobody at last.
func _ways_to_ask() -> Array[Array]:
	var able: Array[int] = []
	for offer in _offers:
		able.append(offer.unit.id)
	var ways: Array[Array] = []
	for count in range(mini(_unit.state.most_assists(), able.size()), -1, -1):
		ways.append_array(_ways_of(able, count))
	return ways


## Every [param count] of [param able], each in the order they are in there.
static func _ways_of(able: Array[int], count: int) -> Array[Array]:
	var ways: Array[Array] = []
	if count == 0:
		var nobody: Array[int] = []
		ways.append(nobody)
		return ways
	for at in able.size() - count + 1:
		for rest in _ways_of(able.slice(at + 1), count - 1):
			var way: Array[int] = [able[at]]
			way.append_array(rest)
			ways.append(way)
	return ways


## One of those who could be asked was clicked: asks them, after any others, or no longer. With as many asked as may be,
## it is in place of the last.
func _on_assist_clicked(id: int) -> void:
	if controller.active != self or controller.busy or _unit == null:
		return
	if _asked.has(id):
		_asked.erase(id)
	else:
		if _asked.size() >= _unit.state.most_assists():
			_asked.pop_back()
		_asked.append(id)
	Sounds.play(&"select_action")
	_look_for_assists()


func more_hints() -> Array:
	return [[[&"X"], "Ask for an assist"]] if not _offers.is_empty() else []


func confirm_hint() -> String:
	return "Fire"


## A right-click goes back as well, as it does in XCOM 2.
func goes_back_on(event: InputEvent) -> bool:
	return super(event) or event.is_action_pressed(&"execute_action")


## Back above after a shot, to see what came of it and choose what next: with the view
## never having gone down, the next target is lined up straight away.
func stays_up() -> bool:
	return not CameraDirector.targeting


func lined_up() -> Unit:
	var shot: Variant = current_shot()
	return Unit.of((shot as LineOfSight.Shot).target) if shot != null else null


func cycles_targets() -> bool:
	return true


## The cursor moved on to [param tile]: a target standing there is lined up.
func cursor_moved(tile: Vector3i) -> void:
	for at in _shots.size():
		if at != _index and controller.grid.tile_at(_shots[at].target.position) == tile:
			_index = at
			_show_shot()
			return


func pointer_changed(_shooter: Unit) -> void:
	_show_shot()


## Where [param target] is among the targets on offer, or -1.
func _index_of(target: Unit) -> int:
	if target == null:
		return -1
	for at in _shots.size():
		if _shots[at].target == target.state:
			return at
	return -1


## The panel's button: fire, if this is what is lined up.
func _on_confirmed() -> void:
	if controller.active == self and not controller.busy and current_shot() != null:
		_fire()


func _find_shots(unit: Unit) -> Array[LineOfSight.Shot]:
	return LineOfSight.new(controller.grid.board).find_shots(unit.state, _enemies(), which)


func _enemies() -> Array[Combatant]:
	var enemies: Array[Combatant] = []
	for node in get_tree().get_nodes_in_group(enemy_group):
		var enemy := node as Unit
		if enemy != null:
			enemies.append(enemy.state)
	return enemies


func odds(unit: Unit) -> Array:
	if unit.actions_remaining < _cost(unit) or not unit.can_fire(which):
		return []
	var line_of_sight := LineOfSight.new(controller.grid.board)
	return _find_shots(unit).map(func(shot: LineOfSight.Shot) -> Array:
		return [Unit.of(shot.target), HitChance.for_shot(line_of_sight, unit.state, shot).chance])


func pick(target: Unit) -> void:
	_click(target, false)


## Shows the shot lined up. [param clicked] says it was lined up by a click on the
## target: from above, the camera stays where it is then, or the next click would miss
## them.
func _show_shot(clicked := false) -> void:
	var shot: Variant = current_shot()
	if shot == null:
		return
	var aimed := shot as LineOfSight.Shot
	var target := Unit.of(aimed.target)
	_estimate = HitChance.for_shot(LineOfSight.new(controller.grid.board), _unit.state, aimed)

	if aimed.stepped_out:
		controller.highlights.set_layer(STEP_OUT_LAYER, {aimed.from: STEP_OUT_COLOR})
		_unit.step_out(aimed.from, controller.grid)
	else:
		controller.highlights.clear_layer(STEP_OUT_LAYER)
		_unit.step_back()

	var eye := controller.grid.cell_center(LineOfSight.eye_cell(aimed.from))
	# Whoever was lined up before draws back, and this one leans out if that is
	# where the shot sees it: before the aim, which is taken at where it leans.
	if _leaning != target or not aimed.leaning:
		_lean_back()
	if aimed.leaning:
		_leaning = target
		target.lean_out(aimed.seen_at, eye, controller.grid)
	_unit.show_gun(which)
	_unit.aim_at(_unit.aim_point(target, controller.grid))
	_shown_with = CameraDirector.targeting
	var stays := clicked and not controller.is_close()
	if controller.director != null and controller.director.line_up_shot(_unit, aimed):
		_was_close = true
		_come_back()
	else:
		_look_from_above(target, aimed.target_tile, stays)
	if _overlay != null:
		_overlay.show_shot(eye, _eye_of(aimed), aimed, _estimate, _unit, _shots_fired(_unit))
	_look_for_assists()


## Has the view from above show [param target], on [param tile], unless it [param stays]
## where it is.
func _look_from_above(target: Unit, tile: Vector3i, stays: bool) -> void:
	# On its floor if it is hidden with what is cut away or inside a house, and the shooter
	# with it: the player sees what they aim at.
	controller.grid.show_floor_of([target.global_position, _unit.global_position])
	var rig := controller.camera_rig
	if InputDevice.points_with_cursor() and controller.cursor != null:
		# With the camera, whether they are in view or not.
		_went = rig != null
		controller.cursor.snap_to(tile)
	elif rig != null and not stays:
		_went = _went or not rig.will_be_in_view(CameraRig.standing(target.global_position))
		rig.bring_into_view(target)


## Whether the camera, having gone to a target, is to go back to whoever is selected. Not
## with the cursor, which stays on the target with it; but once the view has been over
## their shoulder the cursor goes back on them, and the camera has to go with it.
func _is_to_come_back() -> bool:
	return _went and controller.squad.selected != null and (_was_close or not InputDevice.points_with_cursor())


func _come_back() -> void:
	if _is_to_come_back():
		controller.camera_rig.go_back_to(controller.squad.selected)
	_went = false


## Where [param shot]'s target's eye is for the sight line, the reticle and the
## result called over it: over its tile, or as far out of it as its figure leans
## while the shot has it leaning out.
func _eye_of(shot: LineOfSight.Shot) -> Vector3:
	return controller.grid.cell_center(LineOfSight.eye_cell(shot.target_tile)) + Unit.of(shot.target).lean()


## Has the target that was leaning out for the shot lined up draw back behind
## its cover, if it is still there to.
func _lean_back() -> void:
	if is_instance_valid(_leaning):
		_leaning.lean_back()
	_leaning = null


func _clear_aim() -> void:
	controller.highlights.clear_layer(STEP_OUT_LAYER)
	if _overlay != null:
		_overlay.clear()
