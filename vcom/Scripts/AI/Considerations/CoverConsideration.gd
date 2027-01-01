## For a tile: having something between the unit and its nearest enemy there, even one that has yet to have it in sight.
class_name CoverConsideration
extends AIConsideration


func worth(tactics: Tactics, tile: Vector3i) -> float:
	var nearest := tactics.nearest_to(tile)
	if nearest == null:
		return 0.0
	return tactics.sight.cover_against(tile, nearest.tile) * tactics.temper.love_of_cover
