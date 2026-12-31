## Name the Debt: gives an enemy the unit can see near it a Grudge Mark, for the whole of its side to hold against them for the
## rest of the battle ([member Combatant.grudges]). Only a unit with the skill for it has the action
## ([constant Abilities.NAME_THE_DEBT]), which says how far off the enemy may be. It needs no weapon, and can be taken as often
## as the unit has actions, on the same enemy too. It is not a Support's mark ([MarkAction]).
##
##   Its keys, clicks and buttons are [ReachAction]'s.
class_name NameDebtAction
extends ReachAction


func _init() -> void:
	display_name = "Name the Debt"
	icon = preload("res://UI/Icons/name_the_debt.png")


func is_granted(unit: Unit) -> bool:
	return unit.state.can_name_debts()


func describe(unit: Unit) -> String:
	return "Give an enemy they can see within %d tiles a Grudge Mark, for the rest of the battle. Costs %s." % [
		_reach(unit), actions_text(_cost())]


func why_not(unit: Unit) -> String:
	var tired := too_few_actions(unit, _cost())
	return tired if not tired.is_empty() else "No enemy in sight is within %d tiles." % _reach(unit)


func confirm_hint() -> String:
	return "Name the debt"


## Those it could name, while it is up, with how many they have already.
func odds(unit: Unit) -> Array:
	if controller.active != self or not is_available(unit):
		return []
	return _within_reach(unit).map(func(enemy: Unit) -> Array: return [enemy, "%d +1" % _held(unit, enemy)])


func _order() -> String:
	return "debt"


func _cost() -> int:
	return Battle.DEBT_COST


func _color() -> Color:
	return GrudgeBadge.COLOR


func _reach(doer: Unit) -> int:
	return doer.state.debt_reach()


## Anybody the player is shown: whether it makes them out says the rest.
func _is_for(doer: Unit, target: Unit) -> bool:
	return target.state.side != doer.state.side


func _status_of(target: Unit) -> String:
	return "%s so far" % GrudgeBadge.words(_held(_unit, target))


func _worth() -> String:
	return "+1 Grudge Mark"


static func _held(by: Unit, target: Unit) -> int:
	return target.state.grudge_of(by.state.side)
