## A shot somebody takes at the same target as a squad member who has asked them to, right after theirs
## ([constant Abilities.ASSIST], the Freemen's). Who can be asked, and at what odds they would fire, is worked out here for
## the player choosing them as they line their shot up ([ShootAction]) and for the [Battle] carrying it out alike.
##
## It is an overwatch shot in every way but that nobody has to be on overwatch for it. Whoever is asked needs no skill of
## their own: the asker's say how far off they may be, what the shot gives up for being a reaction, what it adds to the
## damage, and whether it takes a reaction at all.
class_name Assist
extends RefCounted

var unit: Combatant
var shot: LineOfSight.Shot
var estimate: HitChance.Estimate
## Where they stood as they were asked: moved from there, by a fall, they have to see their target anew.
var at := Vector3.ZERO


## Everyone who could be asked as [param asker] shoots at [param target], each with the shot they would take, nearest to
## the asker first. [param chosen] are the ids of those asked already, in the order they are to fire: each has the odds of
## their place in it, and everyone else of the next.
static func all(sight: LineOfSight, asker: Combatant, target: Combatant, chosen: Array[int] = []) -> Array[Assist]:
	var found: Array[Assist] = []
	if not asker.can_ask():
		return found
	for ally in sight.allies_within(asker, asker.assist_reach()):
		var place := chosen.find(ally.id)
		var assist := _by(sight, asker, ally, target, place if place >= 0 else chosen.size())
		if assist != null:
			found.append(assist)
	var here := asker.position
	found.sort_custom(func(a: Assist, b: Assist) -> bool:
		return here.distance_squared_to(a.unit.position) < here.distance_squared_to(b.unit.position))
	return found


## The shot [param ally] would take, the [param place]th to assist counted from 0; or null if they could not: with the gun
## in their hands empty, no reaction to spend on it if it takes one, or no shot of their own.
static func _by(
	sight: LineOfSight, asker: Combatant, ally: Combatant, target: Combatant, place: int
) -> Assist:
	if not ally.can_fire() or (ally.reactions <= 0 and not asker.asks_for_nothing()):
		return null
	var found: Variant = sight.find_shot(ally, target)
	if found == null:
		return null
	var assist := Assist.new()
	assist.unit = ally
	assist.shot = found
	assist.at = ally.position
	# Only the first overwatch shot of a turn is slipped, which one before this will have been.
	var slipped := target.slipped
	target.slipped = slipped or place > 0
	assist.estimate = HitChance.for_shot(sight, ally, found, true, asker)
	target.slipped = slipped
	return assist


## What an order to shoot says of those asked, [param chosen] in the order they are to fire: whom, and the odds the player
## was shown for each.
static func ordered(chosen: Array[Assist]) -> Array:
	return chosen.map(func(assist: Assist) -> Array: return [assist.unit.id, assist.estimate.odds])


## The assists [param asked] for in an order of [param asker]'s to shoot at [param target], [method ordered] having written
## it: none if it is not one that can be given, with [param why] saying so.
static func read(
	sight: LineOfSight, asker: Combatant, target: Combatant, asked: Variant, why: Array[String]
) -> Array[Assist]:
	var chosen: Array[int] = []
	var none: Array[Assist] = []
	if not (asked is Array) or asked.size() > asker.most_assists():
		why.append("too many to ask")
		return none
	for each: Variant in asked:
		if not (each is Array) or each.size() != 2 or not (each[0] is int) or chosen.has(each[0]):
			why.append("nobody to ask")
			return none
		chosen.append(each[0])
	if chosen.is_empty():
		return none
	var by_id := {}
	for assist in all(sight, asker, target, chosen):
		by_id[assist.unit.id] = assist
	var assists: Array[Assist] = []
	for each: Array in asked:
		var assist: Assist = by_id.get(each[0])
		if assist == null:
			why.append("they cannot assist")
			return none
		if not (each[1] is PackedInt32Array) or assist.estimate.odds != each[1]:
			why.append("the odds have changed")
			return none
		assists.append(assist)
	return assists
