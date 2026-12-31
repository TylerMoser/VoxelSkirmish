## Take aim, for one action: every shot the unit makes from where it stands hits the more easily, by as much as
## its skill says ([constant Abilities.AIM], [method Combatant.aim_bonus]), with either of its guns, on its own
## turn and in reactions alike. It lasts until the unit is moved, by itself, a blow or a fall
## ([method Combatant.lose_footing]), and not only for the turn: leaning out of cover to shoot and back is no
## move. Only a unit with the skill for it has the action, and a gun. Strikes and grenades gain nothing by it.
##
## The unit's figure has its gun up for a moment, and its card shows a gunsight for as long as it lasts
## ([AimBadge]).
##
##   Take aim - Enter or Space, its button over the action bar, or A on the gamepad.
class_name AimAction
extends UnitAction

## Action points taking aim costs.
const COST := Battle.AIM_COST

var _unit: Unit


func _init() -> void:
	display_name = "Aim"
	icon = preload("res://UI/Icons/aim.png")
	required_tag = Item.GUN
	required_ability = Abilities.AIM
	has_button = true


func confirm_hint() -> String:
	return "Take aim"


func is_available(unit: Unit) -> bool:
	return not unit.aiming and unit.actions_remaining >= COST and unit.state.can_aim()


func describe(unit: Unit) -> String:
	return "Take aim: their shots are %d more likely to hit, until they move. Costs %s." % [
		unit.state.ability_amount(Abilities.AIM), actions_text(COST)]


func why_not(unit: Unit) -> String:
	return "Aiming already." if unit.aiming else too_few_actions(unit, COST)


func begin(unit: Unit) -> void:
	_unit = unit


func end() -> void:
	_unit = null


func handle_input(event: InputEvent) -> bool:
	if not event.is_action_pressed(&"confirm_action"):
		return false
	_take_aim()
	return true


func confirm() -> void:
	_take_aim()


func _take_aim() -> void:
	await controller.carry_out({"kind": "aim", "unit": _unit.id})
	completed.emit()
