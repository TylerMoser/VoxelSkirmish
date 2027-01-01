## Loading a fresh magazine before the one in the gun runs out, when there is nothing better to do. One that is empty already
## is [ShootBehavior]'s as well, to have a shot this turn.
class_name ReloadBehavior
extends AIBehavior

## What a full magazine is worth to somebody whose own is empty. The more there is left in it, the less, and much the less.
@export_range(0.0, 20.0, 0.5) var empty_worth := 2.5


func options(tactics: Tactics, tile: Vector3i, actions: int) -> Array[AIOption]:
	var found: Array[AIOption] = []
	var unit := tactics.unit
	for gun in unit.guns.size():
		if not unit.can_reload(gun) or unit.reload_cost(gun) > actions:
			continue
		var spent := 1.0 - float(unit.rounds_in(gun)) / unit.magazine_size(gun)
		found.append(AIOption.new(
			unit.reload_cost(gun), spent * spent * empty_worth,
			AIAction.reload_gun(gun) if tile == tactics.here else null))
	return found
