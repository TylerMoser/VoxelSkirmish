## Empty a gun's magazine at one enemy, shot after shot, for three actions whatever gun it is: only a unit with the skill
## for it has the action ([constant Abilities.UNLEASH]), a button for each gun it carries that has a magazine to empty, and
## may take it once a battle, whichever gun that is with ([member Combatant.unleashed]).
##
## Lined up and confirmed as a single shot is ([ShootAction]), and every shot of it is at the odds shown then. Each is an
## attack of its own all the same: it is rolled, may be critical, may stun, may have a shield raised against it, and may be
## fired before by an enemy on overwatch with the skill for that. All of them are fired, though the first bring the
## target down ([method Battle._unleash]).
##
##   Its keys, clicks and buttons are [ShootAction]'s.
class_name UnleashAction
extends ShootAction

## Action points it costs.
const COST := Battle.UNLEASH_COST


func _init() -> void:
	super()
	display_name = "Unleash"
	icon = preload("res://UI/Icons/unleash.png")
	required_ability = Abilities.UNLEASH
	_order = "unleash"


## A gun that never runs dry has no magazine to empty.
func is_granted(unit: Unit) -> bool:
	return super(unit) and unit.has_magazine(which)


func is_available(unit: Unit) -> bool:
	return not unit.state.unleashed and super(unit)


func why_not(unit: Unit) -> String:
	return "Only once a battle, and it has been done." if unit.state.unleashed else super(unit)


## The gun's own icon says Shoot already, so this has it in the corner of its own.
func button_icon(_unit: Unit) -> Texture2D:
	return icon


func button_mark(unit: Unit) -> Texture2D:
	return weapons(unit)[which].action_icon if has_choice(unit) else null


## Which gun it is with is in that corner, and how many shots it has is on the panel.
func uses_left(_unit: Unit) -> int:
	return -1


func describe(unit: Unit) -> String:
	var gun := unit.guns[which]
	var left := unit.rounds_in(which)
	return "Once a battle, empty the magazine at one enemy: %d %s, %s%s. Costs %s." % [
		left, gun.shots_name() if left != 1 else gun.shots_name().trim_suffix("s"),
		"%d rounds each, " % gun.rounds if gun.rounds > 1 else "each " if left != 1 else "",
		_damage_text(unit, gun), actions_text(COST)]


func confirm_hint() -> String:
	return "Unleash"


## Nobody is asked to join in with it.
func _may_ask(_unit: Unit) -> bool:
	return false


func _cost(_unit: Unit) -> int:
	return COST


func _shots_fired(unit: Unit) -> int:
	return unit.rounds_in(which)
