## A [SkillEffect] that hands the character skill points the moment its level
## is taken. Once, and theirs to spend from then on, as
## points earned from experience are. The point the level cost is spent
## first, so one of 5 leaves a character four better off. No skill has one at present.
class_name SkillPointGrant
extends SkillEffect

## How many skill points are gained.
@export var amount := 1


func when_taken(character: Character) -> void:
	character.skill_points += amount
