## For a tile: being as near to the nearest enemy as the unit likes to be, going by what it carries, and no nearer. With
## nobody in sight it is what has it go looking for them.
class_name RangeConsideration
extends AIConsideration


func worth(tactics: Tactics, tile: Vector3i) -> float:
	var nearest := tactics.nearest_to(tile)
	if nearest == null:
		return 0.0
	var temper := tactics.temper
	var likes := tactics.best_range()
	if not nearest.is_seen:
		# To look for somebody it has to get to where they can be seen.
		return -tactics.steps_from(nearest, tile) * temper.searching
	# What counts for a gun is the line, and for a blade the way.
	var off := tactics.steps_from(nearest, tile) as float
	if likes > 1:
		off = minf(off, maxf(Tactics.distance(tile, nearest.tile), 1.0))
	return -(off - likes) * temper.eagerness if off > likes else -(likes - off) * temper.standoff
