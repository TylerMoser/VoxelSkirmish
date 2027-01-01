## Seeing to its own: a medkit for itself or somebody next to it who is hurt, and getting somebody who is down on
## their feet, with a medkit or with its hands.
class_name TreatBehavior
extends AIBehavior

## What a point of health given back is worth.
@export_range(0.0, 5.0, 0.1) var health_worth := 0.9
## The least a medkit has to be worth not to be kept for later.
@export_range(0.0, 20.0, 0.5) var least_worth := 3.0
## What it is worth more to get to somebody for every step they are nearer to dying.
@export_range(0.0, 5.0, 0.1) var urgency := 0.5


func options(tactics: Tactics, tile: Vector3i, actions: int) -> Array[AIOption]:
	var found: Array[AIOption] = []
	var unit := tactics.unit
	var is_here := tile == tactics.here
	for down in tactics.fallen:
		if actions >= Battle.STABILIZE_COST and _is_next_to(tactics, tile, down):
			found.append(AIOption.new(
				Battle.STABILIZE_COST, _rescue_worth(tactics, down), AIAction.stabilize(down) if is_here else null))
	if actions < Battle.MEDKIT_COST:
		return found
	for target: Combatant in [unit] + tactics.friends + tactics.fallen:
		if not target.is_wounded() or (target != unit and not _is_next_to(tactics, tile, target)):
			continue
		var carrier := _supplier(tactics, tile, target)
		if carrier == null:
			continue
		var kit := carrier.medkits()[carrier.next_medkit(target)]
		var gained := mini(carrier.heal_with(kit, target), target.max_health - target.health)
		var worth := gained * health_worth
		if target.is_down():
			worth += _rescue_worth(tactics, target)
		if worth >= least_worth:
			found.append(AIOption.new(Battle.MEDKIT_COST, worth, AIAction.treat(target, carrier) if is_here else null))
	return found


func places(tactics: Tactics) -> Array[Vector3i]:
	var next_to: Array[Vector3i] = []
	for down in tactics.fallen:
		next_to.append_array(Tactics.tiles_next_to(tactics.board.tile_at(down.position)))
	if tactics.unit.next_medkit() >= 0:
		for friend in tactics.friends:
			if friend.max_health - friend.health >= least_worth:
				next_to.append_array(Tactics.tiles_next_to(tactics.board.tile_at(friend.position)))
	return next_to


func _rescue_worth(tactics: Tactics, down: Combatant) -> float:
	return tactics.temper.rescue_worth + down.dying * urgency


## Whose medkit would be used on [param target] from [param tile]: the unit's own before one of somebody next to it, up or down.
func _supplier(tactics: Tactics, tile: Vector3i, target: Combatant) -> Combatant:
	if tactics.unit.next_medkit(target) >= 0:
		return tactics.unit
	for other: Combatant in tactics.friends + tactics.fallen:
		if other.next_medkit(target) >= 0 and _is_next_to(tactics, tile, other):
			return other
	return null


func _is_next_to(tactics: Tactics, tile: Vector3i, other: Combatant) -> bool:
	return Tactics.is_next_to(tile, tactics.board.tile_at(other.position))
