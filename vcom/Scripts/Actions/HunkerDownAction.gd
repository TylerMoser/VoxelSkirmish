## Get down behind cover and stay down until the squad's next turn, or until
## moving off. Every unit has it, as it needs nothing carried, but it can only
## be taken in cover: with a side of the tile against something solid
## ([method LineOfSight.cover_at]). Out of cover its button is dimmed, but for a unit with a
## shield to get down behind wherever it is ([member Shield.hunker_anywhere]): that is full
## cover from every side while it stays there ([method Combatant.is_behind_shield]).
##
## Confirming costs [constant COST], and the unit can carry on with the rest of
## its turn: shooting, striking and throwing from where it is, stepping out of
## cover to shoot and back included, leave it hunkered. It hunkers down
## ([member Unit.hunkered]): its figure ducks low and its card on the squad
## panel shows a shield. Until the start of the player's next turn every shot
## at it that its cover counts against loses [constant HitChance.HUNKER] more
## aim, on top of the cover's own; a shot that flanks it, or comes after its
## cover is shot away, does not ([method HitChance.hunker_penalty]). Moving,
## or falling when the ground goes, stands it up at once
## ([method Unit.start_walk], [method Unit.drop_to]); it can hunker down again
## for another action wherever it ends up in cover.
##
##   Hunker down - Enter or Space, its button over the action bar, or A on the gamepad.
class_name HunkerDownAction
extends UnitAction

## Action points hunkering down costs.
const COST := Battle.HUNKER_COST

var _unit: Unit


func _init() -> void:
	display_name = "Hunker Down"
	icon = preload("res://UI/Icons/hunker_down.png")
	has_button = true


func confirm_hint() -> String:
	return "Hunker down"


func is_available(unit: Unit) -> bool:
	return unit.actions_remaining >= COST and not unit.hunkered and not unit.all_out and (
		unit.state.can_hunker_anywhere() or is_in_cover(unit, controller.grid))


## Whether [param unit] has cover on any side of the tile it stands on, high
## or low, which is what hunkering down needs.
static func is_in_cover(unit: Unit, grid: CombatGrid) -> bool:
	return not LineOfSight.new(grid.board).cover_at(grid.tile_at(unit.global_position)).is_empty()


func describe(unit: Unit) -> String:
	if unit.state.can_hunker_anywhere():
		return "Get down behind the %s: full cover from every side, and shots %d less likely to hit, until next turn or a move. Costs %s." % [
			unit.state.shield().display_name, HitChance.HUNKER, actions_text(COST)]
	return "Get down behind cover: shots it counts against are %d less likely to hit, until next turn or a move. Costs %s." % [
		HitChance.HUNKER, actions_text(COST)]


func why_not(unit: Unit) -> String:
	if unit.hunkered:
		return "Already hunkered down."
	if unit.all_out:
		return "Not after an All Out Attack, until next turn."
	var tired := too_few_actions(unit, COST)
	return tired if not tired.is_empty() else "Only behind cover."


func begin(unit: Unit) -> void:
	_unit = unit


func end() -> void:
	_unit = null


func handle_input(event: InputEvent) -> bool:
	if not event.is_action_pressed(&"confirm_action"):
		return false
	_hunker_down()
	return true


func confirm() -> void:
	_hunker_down()


func _hunker_down() -> void:
	await controller.carry_out({"kind": "hunker", "unit": _unit.id})
	completed.emit()
