## Use a medkit on a wounded ally next to the unit, whom it brings up again if they are down, or on the unit
## itself, for one action, giving back the medkit's [member Medkit.heal] in
## health, and what skills add ([method Combatant.heal_with]), never above the most. It can be
## taken only while there is someone to treat, and a use of a medkit for them to draw on ([method supplier]):
## the unit itself wounded, or a wounded ally next to it, next to as [method Tactics.is_next_to] has it,
## as a strike's reach is, or further off with the skill for that ([method LineOfSight.can_treat]).
##
## What the skills for medkits do, they do for whoever carries the one used and for whoever is healed with it,
## the better of the two ([method Combatant.medkit_skill]). So how much one heals, how far off, and how many
## times it can still be used are all of a medkit and somebody to heal, never of the unit using it.
##
## A use is drawn from the unit's own medkits first (once a battle for each it carries, or more with the
## skill), and where those will not do, or if it carries none, from a squad member next to it whose will, up or down
## ([method _sources]): the use is theirs, so it is gone for them too. A unit
## carrying a medkit always has the action, dimmed with nothing to draw on; one
## carrying none has it only while a squad member with a use to lend stands next to it
## ([method is_granted]).
##
## Lined up as a strike is: on offer are the wounded allies there is a medkit for,
## nearest first, then the unit itself if it is wounded, and the line, reticle
## and panel follow the one lined up, in green (no line to the unit itself), the
## panel showing the health they would gain rather than a chance, since nothing
## is rolled.
##
##   Cycle allies - Tab, or Shift+Tab to go back; or click another.
##   Heal         - Enter or Space, click the ally lined up (either button),
##                  or click the tick beside what they would gain.
##
## As with a strike, a click on another ally lines them up rather than healing
## them, and the cursor turns to a hand over any of them. A left click on one of
## them is the action's, not a change of selection ([method takes_click_on]);
## on any other squad member it selects them, as ever. With the gamepad, as
## a strike is lined up from above: LB / RB, A, and the tile cursor on the ally, which
## the arrow keys move too. The camera goes to an ally out of view, as to a strike's target.
##
## While an ally is lined up the unit turns to them, and lined up on itself it
## looks down at its own middle; the panel names whose medkit it would be, when
## not the unit's own. Using it, the unit takes the medkit off its belt (a
## borrowed one appears in its hand) and holds it out, or presses it to itself,
## the one treated mends as it does ([method Unit.use_medkit]), with what they
## gained called over them, and the action is done once the medkit is back on
## the belt. The medkit is kept: it is spent only for the rest of the battle.
class_name UseMedkitAction
extends UnitAction

## Action points using a medkit costs: what a strike does.
const COST := Battle.MEDKIT_COST

## The unit's own side, whose wounded it can treat.
@export var ally_group := &"players"
@export var overlay_path: NodePath = ^"../../HUD/ShotOverlay"

var _unit: Unit
var _targets: Array[Unit] = []
## Index into [member _targets] of the ally currently lined up.
var _index := 0
var _overlay: ShotOverlay


func _init() -> void:
	display_name = "Use Medkit"
	icon = preload("res://UI/Icons/use_medkit.png")
	required_tag = Item.MEDKIT


func _ready() -> void:
	set_process(false)
	_overlay = get_node_or_null(overlay_path) as ShotOverlay
	if _overlay == null:
		push_error("UseMedkitAction: no ShotOverlay at '%s'." % overlay_path)
	else:
		_overlay.confirmed.connect(_on_confirmed)


# Every frame, as the camera moves under a still cursor (see ShootAction).
func _process(_delta: float) -> void:
	point_at_target(not controller.busy and _targets.has(hovered_unit()))


## A unit carrying a medkit has it, as the tag says, and so does one standing
## next to a squad member with a medkit use left to lend, to anybody or to someone it could treat now, for as
## long as it stands there.
func is_granted(unit: Unit) -> bool:
	return super(unit) or uses_left(unit) > 0


func is_available(unit: Unit) -> bool:
	return unit.actions_remaining >= COST and not _patients(unit).is_empty()


## The medkit uses [param unit] can draw on where it stands, for the count on
## the action's button: its own, and those of every squad member next to it. For whoever is lined
## up, while somebody is; before that for the one it can treat there are the most for, or for anybody.
func uses_left(unit: Unit) -> int:
	if unit == _unit and current_target() != null:
		return _uses_for(unit, current_target(), true)
	var most := _uses_for(unit)
	for patient in _patients(unit):
		most = maxi(most, _uses_for(unit, patient, true))
	return most


## Whose medkit [param unit] would use on [param target]: its own if it has one that will do, else that of
## the first squad member next to it who has, in the squad's order ([method _sources]); null with none.
## One will do that can still be used on them, and from where the unit stands.
func supplier(unit: Unit, target: Unit) -> Unit:
	var line_of_sight := LineOfSight.new(controller.grid.board)
	for from in _sources(unit):
		if from.state.next_medkit(target.state) >= 0 and line_of_sight.can_treat(unit.state, target.state, from.state):
			return from
	return null


## The uses left for [param target] of every medkit [param unit] can draw on, or for nobody in particular:
## only of those that reach them from here, if [param from_here].
func _uses_for(unit: Unit, target: Unit = null, from_here := false) -> int:
	var line_of_sight := LineOfSight.new(controller.grid.board)
	var uses := 0
	for from in _sources(unit):
		if not from_here or line_of_sight.can_treat(unit.state, target.state, from.state):
			uses += from.state.medkit_uses_left(target.state if target != null else null)
	return uses


func describe(unit: Unit) -> String:
	var reach := 0
	var most := 0
	for from in _sources(unit):
		if from.state.medkit_uses_left() == 0:
			continue
		reach = maxi(reach, from.state.medkit_skill(Abilities.LONG_TOSS))
		most = maxi(most, from.state.heal_with(from.state.medkits()[0]))
	for patient in _patients(unit):
		var from := supplier(unit, patient)
		most = maxi(most, from.state.heal_with(from.state.medkits()[0], patient.state))
	var whom := "standing beside them" if reach == 0 else "they can see within %d tiles" % reach
	# Those with the skill themselves can be healed from as far off as it says, whoever has the medkit.
	for ally in _allies(unit):
		var further := ally.state.ability_amount(Abilities.LONG_TOSS)
		if further > reach and _uses_for(unit, ally) > 0:
			whom += ", or %s within %d tiles" % [ally.display_name, further]
	return "Heal %s, or a wounded ally %s%s. Anyone down is brought up again. Costs %s." % [
		unit.display_name, whom, ", by up to %d HP" % most if most > 0 else "", actions_text(COST)]


func why_not(unit: Unit) -> String:
	if _uses_for(unit) == 0 and _patients(unit).is_empty():
		# There may be some left for those with the skill for more.
		var names := PackedStringArray()
		for ally: Unit in [unit] + _allies(unit):
			if _uses_for(unit, ally) > 0:
				names.append(ally.display_name)
		if names.is_empty():
			return "Every medkit here has been used this battle."
		return "The medkits here can only be used again on %s." % " or ".join(names)
	var tired := too_few_actions(unit, COST)
	return tired if not tired.is_empty() else "Nobody within reach is wounded."


func begin(unit: Unit) -> void:
	_unit = unit
	_targets = _patients(unit)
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
	# Tab belongs to the allies for as long as the action is up, as it does to
	# the targets while a strike is lined up.
	if _targets.is_empty():
		return false
	# Shift+Tab also matches the plain Tab action, so check it first.
	if event.is_action_pressed(&"previous_target"):
		_cycle(-1)
	elif event.is_action_pressed(&"next_target"):
		_cycle(1)
	elif event.is_action_pressed(&"confirm_action"):
		_heal()
	else:
		return _click(clicked_unit(event))
	return true


## The ally lined up right now (the unit itself, if that is who is lined up),
## or null while the unit has none to treat.
func current_target() -> Variant:
	return _targets[_index] if not _targets.is_empty() else null


func confirm_hint() -> String:
	return "Revive" if current_target() != null and (current_target() as Unit).is_down() else "Heal"


func cycles_targets() -> bool:
	return true


## A left click on an ally on offer lines them up or heals them, rather than
## selecting them; on any other squad member it still selects. The unit itself
## is selected already, so a click on it, while it is on offer, is the
## action's too.
func takes_click_on(unit: Unit) -> bool:
	return _targets.has(unit)


## The cursor moved on to [param tile]: a wounded ally in the unit's reach there, or
## the unit itself if wounded and the tile is its own, is lined up.
func cursor_moved(tile: Vector3i) -> void:
	for at in _targets.size():
		if at != _index and controller.grid.tile_at(_targets[at].global_position) == tile:
			_index = at
			_show_target()
			controller.changed.emit()
			return


func pointer_changed(_healer: Unit) -> void:
	_show_target()


## Uses a medkit on the ally lined up. Nothing is rolled: it always works.
func _heal() -> void:
	var lined_up: Variant = current_target()
	if lined_up == null:
		return
	var from := supplier(_unit, lined_up)
	if from == null:
		return
	await controller.carry_out(
		{"kind": "medkit", "unit": _unit.id, "target": (lined_up as Unit).id, "from": from.id}, _clear_aim)
	completed.emit()


func _clear_aim() -> void:
	if _overlay != null:
		_overlay.clear()


func _cycle(step: int) -> void:
	_index = posmod(_index + step, _targets.size())
	_show_target()
	# The bar counts the uses there are for whoever is lined up.
	controller.changed.emit()


## Heals [param clicked] if it is the ally lined up, lines it up if it is
## another of them, and leaves anything else alone, returning false.
func _click(clicked: Unit) -> bool:
	var at := _targets.find(clicked) if clicked != null else -1
	if at < 0:
		return false
	if at == _index:
		_heal()
	else:
		_index = at
		_show_target(true)
		controller.changed.emit()
	return true


## The tick on the target panel: heal, if this is what is lined up.
func _on_confirmed() -> void:
	if controller.active == self and not controller.busy and current_target() != null:
		_heal()


## Whom [param unit] can treat: the wounded allies, up or down, there is a medkit for ([method supplier]),
## its own side, nearest first, then itself if it is wounded. Last, so the ally
## beside it comes up first, as a strike's nearest target does.
func _patients(unit: Unit) -> Array[Unit]:
	var patients: Array[Unit] = []
	for ally in _allies(unit):
		if ally.is_wounded() and supplier(unit, ally) != null:
			patients.append(ally)
	var from := unit.global_position
	patients.sort_custom(func(a: Unit, b: Unit) -> bool:
		return from.distance_squared_to(a.global_position) < from.distance_squared_to(b.global_position))
	if unit.is_wounded() and supplier(unit, unit) != null:
		patients.append(unit)
	return patients


## The rest of [param unit]'s side, up or down, in the squad's order.
func _allies(unit: Unit) -> Array[Unit]:
	var allies: Array[Unit] = []
	for node in get_tree().get_nodes_in_group(ally_group):
		var ally := node as Unit
		if ally != null and ally != unit:
			allies.append(ally)
	return allies


## Everyone whose medkits [param unit] can use where it stands, used or not: itself, if it carries any, then
## the squad members next to it who do, those who are down too, in the squad's order.
func _sources(unit: Unit) -> Array[Unit]:
	var sources: Array[Unit] = []
	if not unit.state.medkits().is_empty():
		sources.append(unit)
	var grid := controller.grid
	var tile := grid.tile_at(unit.global_position)
	for ally in _allies(unit):
		if not ally.state.medkits().is_empty() and Tactics.is_next_to(tile, grid.tile_at(ally.global_position)):
			sources.append(ally)
	return sources


## The health [param target] would gain from the medkit the unit would use on them
## ([method supplier]): what that gives back ([method Combatant.heal_with]), or what they are missing if that
## is less.
func _gain(target: Unit) -> int:
	var from := supplier(_unit, target)
	if from == null:
		return 0
	var kit := from.state.medkits()[from.state.next_medkit(target.state)]
	return mini(from.state.heal_with(kit, target.state), target.max_health - target.health)


## What the panel calls the medkit the unit would use on [param target]: plainly a Medkit when it
## is its own, else whose it is.
func _kit_name(target: Unit) -> String:
	var from := supplier(_unit, target)
	return "Medkit" if from == null or from == _unit else "%s's Medkit" % from.display_name


## Shows the ally lined up. [param clicked] says they were lined up by a click on them:
## the camera stays where it is then, as with a strike.
func _show_target(clicked := false) -> void:
	var lined_up: Variant = current_target()
	if lined_up == null:
		return
	var target := lined_up as Unit
	# The ally is seen, and the unit with them, as a target lined up to shoot is
	# ([method CombatGrid.show_floor_of]).
	controller.grid.show_floor_of([target.global_position, _unit.global_position])
	_unit.attend(target)
	if InputDevice.points_with_cursor() and controller.cursor != null:
		controller.cursor.snap_to(controller.grid.tile_at(target.global_position))
	elif controller.camera_rig != null and not clicked:
		controller.camera_rig.bring_into_view(target)
	if _overlay != null:
		var grid := controller.grid
		_overlay.show_heal(
			grid.cell_center(LineOfSight.eye_cell(grid.tile_at(_unit.global_position))),
			grid.cell_center(eye_cell_of(target, grid)),
			target,
			_gain(target),
			true,
			_kit_name(target),
			confirm_hint(),
		)
