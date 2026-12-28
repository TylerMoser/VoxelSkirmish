## Who has yet to say whether they react to a walk, tile by tile of it: what every
## reaction window is worked out from. The [Battle] makes it as a walk starts and tells
## it to every player ([code]watch[/code], in what it says of the walk), so the game of
## whoever may react and that of whoever is walking open the same windows, at the same
## places, for as long.
##
## A window is open on every tile somebody is waiting on. Two things follow from that
## here, and nowhere else, so nobody can disagree about them:
##
## - A tile is a [b]trigger[/b] if somebody waits there who did not on the tile before:
##   their time to choose ([constant Battle.REACTION_SECONDS]) starts, and starts again
##   for whoever was choosing already.
## - The walk [b]stops[/b] on a tile that is the last somebody waits on, short of the
##   next, until they have said, or their time is up: they always get all of it.
##
## Letting it go by takes someone off every tile they go on seeing it from, without a
## break. If it leaves their sight and comes back, that is a new trigger.
class_name ReactionWatch
extends RefCounted

## The ids of everyone waiting on each tile, by how many along the walk it is, 0 being
## where it set off from. Only tiles with someone are in it.
var tiles := {}
## The last tile of the walk.
var last := 0


func _init(waiting := {}, last_tile := 0) -> void:
	last = last_tile
	for at: int in waiting:
		if not (waiting[at] as Array).is_empty():
			tiles[at] = (waiting[at] as Array).duplicate()


func copy() -> ReactionWatch:
	return ReactionWatch.new(tiles, last)


## Whoever is waiting on tile [param at].
func waiting(at: int) -> Array:
	return tiles.get(at, [])


## Whether the walk may not leave tile [param at] until somebody has said: it is the
## last they wait on.
func stops_at(at: int) -> bool:
	var next := waiting(at + 1) if at < last else []
	return waiting(at).any(func(id: int) -> bool: return not next.has(id))


## How many times the time to choose starts from tile [param from] on, if nobody
## fires. Whoever waits on that one has it all to come.
func triggers(from: int) -> int:
	var count := 0
	for at: int in tiles:
		if at < from:
			continue
		var before := waiting(at - 1) if at > from else []
		if waiting(at).any(func(id: int) -> bool: return not before.has(id)):
			count += 1
	return count


## Everyone in [param ids] lets the walk go by from tile [param at], for as long as they
## go on seeing it.
func let_pass(at: int, ids: Array) -> void:
	for id: int in ids.duplicate():
		var on := at
		while waiting(on).has(id):
			tiles[on].erase(id)
			if tiles[on].is_empty():
				tiles.erase(on)
			on += 1


## Everyone waiting on tile [param from] or after it.
func still_to_come(from: int) -> Array:
	var ids := []
	for at: int in tiles:
		if at >= from:
			for id: int in tiles[at]:
				if not ids.has(id):
					ids.append(id)
	return ids
