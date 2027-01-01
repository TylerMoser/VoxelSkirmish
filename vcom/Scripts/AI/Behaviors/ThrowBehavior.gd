## Throwing a grenade where it catches its enemies and not its friends, seen or only thought to be there: it needs a clear
## way, not a clear view. Worth the more for whoever is behind something, which it blows away.
class_name ThrowBehavior
extends AIBehavior

## What taking somebody's cover away from them is worth.
@export_range(0.0, 10.0, 0.5) var cover_worth := 1.5
## The least a throw has to be worth not to be kept for later: there is one a grenade.
@export_range(0.0, 20.0, 0.5) var least_worth := 3.0
## The least its side has to trust in where somebody is for a grenade to be thrown there.
@export_range(0.0, 1.0, 0.05) var least_trust := 0.5
## How many of the best places to throw at are tried from each tile before it is given up.
@export_range(1, 20, 1) var tries := 3


func options(tactics: Tactics, tile: Vector3i, actions: int) -> Array[AIOption]:
	var found: Array[AIOption] = []
	var unit := tactics.unit
	var grenade := unit.grenade
	if grenade == null or actions < Battle.THROW_COST:
		return found
	var throwing := Throwing.new(tactics.board)
	var tried := 0
	for target: Array in tactics.recall(self, _targets.bind(tactics, grenade)):
		var at: Vector3i = target[0]
		if not Throwing.is_in_range(tile, at, unit.throw_range()):
			continue
		var worth: float = target[1]
		if Throwing.is_caught(tile, at, grenade.blast_size):
			worth -= _damage_to(unit, grenade, unit) * tactics.temper.care_for_friends
		if worth < least_worth:
			continue
		tried += 1
		if tried > tries:
			break
		if throwing.plan(tile, at).is_clear():
			found.append(AIOption.new(
				Battle.THROW_COST, worth, AIAction.throw_at(at) if tile == tactics.here else null))
			break
	return found


## Every tile it would be worth throwing at, whoever throws from wherever, as [code][tile, worth][/code], the best first.
func _targets(tactics: Tactics, grenade: Grenade) -> Array:
	var targets := []
	var tried := {}
	var reach := Throwing.blast_reach(grenade.blast_size)
	for contact in tactics.contacts:
		if tactics.trust(contact) < least_trust:
			continue
		for dx in range(-reach, reach + 1):
			for dz in range(-reach, reach + 1):
				var at := contact.tile + Vector3i(dx, 0, dz)
				if tried.has(at) or not tactics.board.is_tile(at):
					continue
				tried[at] = true
				var worth := _worth_at(tactics, grenade, at)
				if worth >= least_worth:
					targets.append([at, worth])
	targets.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return targets


func _worth_at(tactics: Tactics, grenade: Grenade, at: Vector3i) -> float:
	var worth := 0.0
	for contact in tactics.contacts:
		if not Throwing.is_caught(contact.tile, at, grenade.blast_size):
			continue
		var foe := contact.foe
		var blow := Blow.of_blast(grenade, tactics.unit)
		worth += tactics.worth_of(Prospect.new(foe.health, [[1.0, Prospect.rolls(blow, foe)]]), contact)
		if not tactics.sight.cover_at(contact.tile).is_empty():
			worth += cover_worth * tactics.trust(contact)
	if worth <= 0.0:
		return worth
	for friend in tactics.friends:
		if Throwing.is_caught(tactics.board.tile_at(friend.position), at, grenade.blast_size):
			worth -= _damage_to(tactics.unit, grenade, friend) * tactics.temper.care_for_friends
	return worth


func _damage_to(thrower: Combatant, grenade: Grenade, whom: Combatant) -> float:
	return Prospect.average(Prospect.rolls(Blow.of_blast(grenade, thrower), whom))
