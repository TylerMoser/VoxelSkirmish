## Striking somebody it is next to, with any melee weapon it carries, and getting next to them for it.
class_name StrikeBehavior
extends AIBehavior

## What stunning somebody with a critical hit is worth, and each point of Armor an axe takes off them.
@export_range(0.0, 10.0, 0.5) var stun_worth := 2.0
@export_range(0.0, 5.0, 0.1) var shred_worth := 0.3


func options(tactics: Tactics, tile: Vector3i, actions: int) -> Array[AIOption]:
	var found: Array[AIOption] = []
	var unit := tactics.unit
	if unit.blades.is_empty():
		return found
	for contact in tactics.contacts:
		if not contact.is_seen or not Tactics.is_next_to(tile, contact.tile):
			continue
		for blade in unit.blades.size():
			var weapon := unit.blades[blade]
			var cost := unit.strike_cost(blade)
			var each_more := weapon.strike + weapon.additional_attack_actions
			var times := 1
			while cost <= actions:
				var struck := tactics.strike_from(tile, contact, blade, times)
				var estimate: HitChance.Estimate = struck[1]
				var hits := estimate.chance / 100.0 * times
				var worth := tactics.worth_of(struck[0], contact)
				worth += hits * estimate.critical / 100.0 * stun_worth
				worth += hits * mini(weapon.shred, contact.foe.armor_value()) * shred_worth
				if weapon.cleave:
					worth += _cleaving(tactics, tile, contact, weapon) * hits
				var begin: AIAction = null
				if tile == tactics.here:
					begin = AIAction.strike(contact.foe, blade, estimate)
				found.append(AIOption.new(cost, worth, begin))
				times += 1
				cost += each_more
	return found


## What an axe may be expected to do to whoever else is next to them both.
func _cleaving(tactics: Tactics, tile: Vector3i, struck: Intel.Contact, weapon: Weapon) -> float:
	var sum := 0.0
	for other in tactics.contacts:
		if (
			other != struck and other.is_seen and Tactics.is_next_to(tile, other.tile)
			and Tactics.is_next_to(struck.tile, other.tile)
		):
			sum += floori((weapon.damage + tactics.unit.strength) / 2.0)
	return sum


func places(tactics: Tactics) -> Array[Vector3i]:
	var next_to: Array[Vector3i] = []
	if tactics.unit.blades.is_empty():
		return next_to
	for contact in tactics.contacts:
		if contact.is_seen:
			next_to.append_array(Tactics.tiles_next_to(contact.tile))
	return next_to
