## Going on overwatch with whatever it has left, with the gun that makes the most of it: worth what a reaction shot would be,
## as far as there is likely to be one.
class_name OverwatchBehavior
extends AIBehavior

## The chance to hit that is taken off for whatever somebody walking by has between them and the unit.
@export_range(0, 100, 1) var usual_cover := 10
## How far off, in steps, the nearest enemy may be for anybody to be likely to walk by, and what is left of its worth when they
## are further.
@export_range(1, 100, 1) var near := 20
@export_range(0.0, 1.0, 0.05) var far_off := 0.3


func options(tactics: Tactics, tile: Vector3i, actions: int) -> Array[AIOption]:
	var found: Array[AIOption] = []
	var unit := tactics.unit
	if unit.reactions <= 0 or unit.overwatching:
		return found
	var nearest := tactics.nearest_to(tile)
	if nearest == null:
		return found
	var steps := tactics.steps_from(nearest, tile)
	for which in unit.guns.size():
		var gun := unit.guns[which]
		if unit.overwatch_cost(which) > actions or not unit.can_fire(which):
			continue
		# No further off than it would be fired at somebody who comes nearer.
		var far := minf(Tactics.distance(tile, nearest.tile), tactics.best_range())
		var chance := (
			unit.aim - HitChance.REACTION_PENALTY - usual_cover
			- floori(far / Weapon.DISTANCE_STEP) * gun.aim_drop)
		var hits := 0.0
		for index in gun.rounds:
			hits += clampi(chance - HitChance.BURST[index], 0, 100) / 100.0
		var worth := hits * gun.damage_at(far) * tactics.temper.watchfulness * tactics.patience()
		if steps > near:
			worth *= far_off
		if worth > 0.0:
			found.append(AIOption.new(
				unit.overwatch_cost(which), worth, AIAction.overwatch(which) if tile == tactics.here else null))
	return found
