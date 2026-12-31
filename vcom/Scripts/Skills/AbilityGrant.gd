## A [SkillEffect] that gives an ability, known by its name: something new the
## character can do, or a rule that is bent for them. What it does is not here but
## where the rules need it, which ask [method Combatant.ability_level] for it, and an
## action it gives names it in [member UnitAction.required_ability].
##
## A skill whose later levels better the same ability gives it again in each: how many
## levels of it the character has is then how good it is.
class_name AbilityGrant
extends SkillEffect

## The ability's name, such as [code]&"take_aim"[/code]: the same wherever it is asked for.
@export var ability: StringName


func gives_ability(asked: StringName) -> bool:
	return not ability.is_empty() and ability == asked
