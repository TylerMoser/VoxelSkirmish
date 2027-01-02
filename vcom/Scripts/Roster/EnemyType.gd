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
## At least one has to be without a shield, for whoever may not have one.
@export var loadouts: Array[Loadout] = []


## Makes [param unit] one of these, drawing what it brings with [param roll], a number from 0 to 1, from those with no
## shield in them alone if [param may_have_shield] is false.
func field(unit: Combatant, roll: float, may_have_shield := true) -> void:
	unit.take_type(type, _draw(roll, may_have_shield))
	if ai != null:
		unit.ai = ai


func _draw(roll: float, may_have_shield: bool) -> Loadout:
	var open: Array[Loadout] = []
	var whole := 0.0
	for loadout in loadouts:
		if may_have_shield or not loadout.has_shield():
			open.append(loadout)
			whole += loadout.weight
	if open.is_empty() and not loadouts.is_empty():
		push_error("EnemyType: '%s' has no loadout without a shield." % type.display_name)
	var at := roll * whole
	for loadout in open:
		at -= loadout.weight
		if at < 0.0:
			return loadout
	return open.back() if not open.is_empty() else null
