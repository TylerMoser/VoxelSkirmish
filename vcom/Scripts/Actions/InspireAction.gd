## Inspire: everyone else on the unit's side whom it can see near it hits the more easily and is hit the less, until their
## side's next turn starts, wherever they go meanwhile; and, with the skills for that, hits harder and mends a little
## ([method Combatant.inspiration]). Never the unit itself, though another may inspire it. Only a unit with the skill for it
## has the action ([constant Abilities.INSPIRE]), once a turn, and only with somebody there to hear it.
##
## The ground it reaches is tinted while the action is up, and the tiles of those it would reach more strongly.
##
##   Inspire - Enter or Space, its button over the action bar, or A on the gamepad.
class_name InspireAction
extends UnitAction

const COST := Battle.INSPIRE_COST
const REACHED_LAYER := &"skill_reached"

var _unit: Unit


func _init() -> void:
	display_name = "Inspire"
	icon = preload("res://UI/Icons/inspire.png")
	has_button = true


func is_granted(unit: Unit) -> bool:
	return unit.state.can_inspire()


func is_available(unit: Unit) -> bool:
	return unit.actions_remaining >= COST and not unit.state.has_inspired and not _reached(unit).is_empty()


func describe(unit: Unit) -> String:
	var with := unit.state.inspiration()
	return "Inspire every ally they can see%s: %s until your next turn%s. Once a turn. Costs %s." % [
		" within %d tiles" % unit.state.inspire_reach() if unit.state.inspire_reach() < 1000 else "",
		FactionBadges.inspired_words(with), ", and %d HP back" % with.z if with.z > 0 else "", actions_text(COST)]


func why_not(unit: Unit) -> String:
	if unit.state.has_inspired:
		return "Already done this turn."
	var tired := too_few_actions(unit, COST)
	return tired if not tired.is_empty() else "No ally is near enough to hear."


func confirm_hint() -> String:
	return "Inspire"


## Back to Move after: it is once a turn.
func stays_up() -> bool:
	return false


func begin(unit: Unit) -> void:
	_unit = unit
	ReachAction.show_range(controller, unit, unit.state.inspire_reach(), FactionBadges.INSPIRED_COLOR)
	var tiles := {}
	for ally in _reached(unit):
		tiles[controller.grid.tile_at(ally.position)] = FactionBadges.INSPIRED_COLOR
	controller.highlights.set_layer(REACHED_LAYER, tiles)


func end() -> void:
	_unit = null
	controller.highlights.clear_layer(ReachAction.RANGE_LAYER)
	controller.highlights.clear_layer(REACHED_LAYER)


func handle_input(event: InputEvent) -> bool:
	if not event.is_action_pressed(&"confirm_action"):
		return false
	_inspire()
	return true


func confirm() -> void:
	_inspire()


func _inspire() -> void:
	await controller.carry_out({"kind": "inspire", "unit": _unit.id})
	completed.emit()


func _reached(unit: Unit) -> Array[Combatant]:
	return LineOfSight.new(controller.grid.board).allies_within(unit.state, unit.state.inspire_reach())
