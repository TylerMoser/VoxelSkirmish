## A unit type as the computer fields it: who they are, what they may bring, and how they fight. Each [Faction] has one for each of
## its unit types ([member Faction.enemies]), and a battle against the computer draws from them ([code]Campaign[/code]).
##
## They have their type's stats, with what they wear counted, and have learned nothing (the user's, 2026-12-30).
##
## Stateless: what comes of it is the [Combatant] it arms.
class_name EnemyType
extends Resource

## The unit type, one of the [member Faction.recruits].
@export var type: Character
## What decides for it. One its map gave it stays if this is empty.
@export var ai: EnemyAI
## What it may bring, one of them drawn for each unit ([member Loadout.weight]). With none it keeps what its map gave it.
@export var loadouts: Array[Loadout] = []


## Makes [param unit] one of these, drawing what it brings with [param roll], a number from 0 to 1.
func field(unit: Combatant, roll: float) -> void:
	unit.take_type(type, _draw(roll))
	if ai != null:
		unit.ai = ai


func _draw(roll: float) -> Loadout:
	var whole := 0.0
	for loadout in loadouts:
		whole += loadout.weight
	var at := roll * whole
	for loadout in loadouts:
		at -= loadout.weight
		if at < 0.0:
			return loadout
	return loadouts.back() if not loadouts.is_empty() else null
