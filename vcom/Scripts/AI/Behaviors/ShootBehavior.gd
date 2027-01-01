## Shooting at whoever it does the most to: once, or as often as there are actions and rounds for, reloading first if the gun is
## empty. With any gun it carries.
class_name ShootBehavior
extends AIBehavior

## What a shot it would have at somebody who is only thought to be there is worth, of what it would be were they seen: it
## is no shot at all unless they are.
@export_range(0.0, 1.0, 0.05) var hope := 0.5


func options(tactics: Tactics, tile: Vector3i, actions: int) -> Array[AIOption]:
	var found: Array[AIOption] = []
	var unit := tactics.unit
	var is_here := tile == tactics.here
	for gun in unit.guns.size():
		var rounds := unit.rounds_in(gun) if unit.has_magazine(gun) else actions + 1
		var first: AIAction = null
		var cost := unit.shoot_cost(gun)
		if rounds == 0:
			cost += unit.reload_cost(gun)
			rounds = unit.magazine_size(gun)
			first = AIAction.reload_gun(gun)
		if cost > actions:
			continue
		var each_more := unit.guns[gun].shoot + unit.guns[gun].additional_attack_actions
		@warning_ignore("integer_division")
		var most := mini(1 + (actions - cost) / maxi(each_more, 1), rounds)
		for contact in tactics.contacts:
			if is_here and not contact.is_seen:
				continue
			var attack := tactics.shot_from(tile, contact, gun)
			if attack == null or attack.estimate.chance <= 0:
				continue
			var begin := first
			if begin == null and is_here:
				begin = AIAction.shoot(attack.shot, attack.estimate)
			for times in range(1, most + 1):
				var prospect := Tactics.prospect_of_shot(unit, attack.shot, attack.estimate, times)
				var worth := tactics.worth_of(prospect, contact) * (1.0 if contact.is_seen else hope)
				found.append(AIOption.new(cost + (times - 1) * each_more, worth, begin))
	return found
