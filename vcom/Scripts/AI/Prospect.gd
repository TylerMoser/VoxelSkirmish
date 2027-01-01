## What an attack may come to for whoever it is made on, before anything is rolled: the health it
## takes off them on average, never more than they have, how likely it is to down them, and to land at all.
##
## It is worked out from the odds and the damage that the rules themselves give ([HitChance], [Blow],
## [method Combatant.damage_from]), roll by roll, so armor, critical hits, a burst's worsening rounds and
## what a target has left all count for as much as they will once it is made. How much all that is worth to
## anybody is not this one's to say ([method Tactics.worth_of]).
class_name Prospect
extends RefCounted

var damage := 0.0
var downs := 0.0
var lands := 0.0


## [param hits] on somebody with [param health] left, each a chance of landing from 0 to 1 and what it may
## then do, every one of those as likely.
func _init(health: int, hits: Array = []) -> void:
	if hits.is_empty() or health <= 0:
		return
	# How likely they are to be left with so much health.
	var left := PackedFloat32Array()
	left.resize(health + 1)
	left[health] = 1.0
	var misses := 1.0
	for hit: Array in hits:
		var chance: float = hit[0]
		var may_do: PackedInt32Array = hit[1]
		if chance <= 0.0 or may_do.is_empty():
			continue
		misses *= 1.0 - chance
		var each := chance / may_do.size()
		var after := PackedFloat32Array()
		after.resize(health + 1)
		after[0] = left[0]
		for had in range(1, health + 1):
			var likely := left[had]
			if likely <= 0.0:
				continue
			after[had] += likely * (1.0 - chance)
			for does in may_do:
				after[maxi(had - does, 0)] += likely * each
		left = after
	downs = left[0]
	lands = 1.0 - misses
	for had in health:
		damage += left[had] * (health - had)


## What [param blow] would do to [param target], for every roll of its damage there is: less whatever they wear, and
## behind their shield if they could still raise it.
static func rolls(blow: Blow, target: Combatant) -> PackedInt32Array:
	var may_do := PackedInt32Array()
	var shielded := target.can_raise_shield()
	for each in blow.every_roll():
		may_do.append(target.damage_behind_shield(each) if shielded else target.damage_from(each))
	return may_do


## The average of [param may_do].
static func average(may_do: PackedInt32Array) -> float:
	var sum := 0
	for does in may_do:
		sum += does
	return float(sum) / maxi(may_do.size(), 1)
