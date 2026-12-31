## Throw everything into attacking, for one action: until the turn ends every strike the unit makes does double, with any
## melee weapon, and until its next turn starts nothing protects it. It has no Armor, Defense or Evasion, it is in the
## open wherever it stands, and it can neither raise a shield nor hunker down, behind a Tower Shield either
## ([member Combatant.all_out]). It gets up if it was hunkered down.
##
## Only a unit with the skill for it has the action, and a melee weapon. Its strikes in reactions gain by it on its own
## turn alone. Its card shows a badge for as long as it is unprotected ([AllOutBadge]).
##
##   Go all out - Enter or Space, its button over the action bar, or A on the gamepad.
class_name AllOutAttackAction
extends UnitAction

## Action points it costs.
const COST := Battle.ALL_OUT_COST

var _unit: Unit


func _init() -> void:
	display_name = "All Out Attack"
	icon = preload("res://UI/Icons/all_out_attack.png")
	required_tag = Item.MELEE
	required_ability = Abilities.ALL_OUT_ATTACK
	has_button = true


func confirm_hint() -> String:
	return "Go all out"


func is_available(unit: Unit) -> bool:
	return not unit.all_out and unit.actions_remaining >= COST and unit.state.can_go_all_out()


func describe(_unit_asking: Unit) -> String:
	return "Strikes do double damage this turn. Until next turn: no Armor, Defense, Evasion or cover, and no shield or hunkering down. Costs %s." % (
		actions_text(COST))


func why_not(unit: Unit) -> String:
	return "All out already." if unit.all_out else too_few_actions(unit, COST)


func begin(unit: Unit) -> void:
	_unit = unit


func end() -> void:
	_unit = null


func handle_input(event: InputEvent) -> bool:
	if not event.is_action_pressed(&"confirm_action"):
		return false
	_go_all_out()
	return true


func confirm() -> void:
	_go_all_out()


func _go_all_out() -> void:
	await controller.carry_out({"kind": "all_out", "unit": _unit.id})
	completed.emit()
