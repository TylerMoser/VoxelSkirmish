## An [AbilityGrant] that comes in amounts: Elusive's +2 Evasion for each enemy in sight,
## Flanker's +1 damage. What it is an amount of is written where the rules ask for it, by
## its ability's name ([method Combatant.ability_amount]).
##
## A character has the amounts of every level taken added together, as with a [StatBonus],
## so a later level gives only what it adds: +2 and then +3 for the +5 its words say.
class_name AbilityBonus
extends AbilityGrant

## How much of it the level adds. Less than nothing takes away.
@export var amount := 1


func ability_amount(asked: StringName) -> int:
	return amount if gives_ability(asked) else 0
