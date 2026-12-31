## Lend a Hand: gives one of the unit's actions to an ally it can see near it, one who has spent some of their own. It only
## ever fills them up again, never above what they have for a turn ([method Combatant.wants_action]), and they can use it
## at once. Only a unit with the skill for it has the action ([constant Abilities.LEND_A_HAND]), which says how far off the
## ally may be; it can be taken as often as the unit has actions to give.
##
##   Its keys, clicks and buttons are [ReachAction]'s.
class_name LendAction
extends ReachAction

const COLOR := Color(0.45, 0.9, 0.5)


func _init() -> void:
	display_name = "Lend a Hand"
	icon = preload("res://UI/Icons/lend_a_hand.png")


func is_granted(unit: Unit) -> bool:
	return unit.state.can_lend()


func describe(unit: Unit) -> String:
	return "Give an ally they can see within %d tiles an action, if that ally has spent any. Costs %s." % [
		_reach(unit), actions_text(_cost())]


func why_not(unit: Unit) -> String:
	var tired := too_few_actions(unit, _cost())
	return tired if not tired.is_empty() else "No ally within reach has spent an action."


func confirm_hint() -> String:
	return "Give an action"


func _order() -> String:
	return "lend"


func _cost() -> int:
	return Battle.LEND_COST


func _color() -> Color:
	return COLOR


func _reach(doer: Unit) -> int:
	return doer.state.lend_reach()


func _is_for(doer: Unit, target: Unit) -> bool:
	return target.state.side == doer.state.side and target.state.wants_action()


func _status_of(target: Unit) -> String:
	return "%d of %d actions left" % [target.actions_remaining, target.actions_per_turn]


func _worth() -> String:
	return "+1 Action"
