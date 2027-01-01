## Against a tile: being off by itself there, or so near to somebody of its own side that one grenade would catch
## the two.
class_name CompanyConsideration
extends AIConsideration


func worth(tactics: Tactics, tile: Vector3i) -> float:
	if tactics.friends.is_empty():
		return 0.0
	var temper := tactics.temper
	var nearest := INF
	var crowd := 0
	for friend in tactics.friends:
		var far := Tactics.distance(tile, tactics.board.tile_at(friend.position))
		nearest = minf(nearest, far)
		crowd += int(far < 2.0)
	return -maxf(nearest - temper.company, 0.0) * temper.loneliness - crowd * temper.crowding
