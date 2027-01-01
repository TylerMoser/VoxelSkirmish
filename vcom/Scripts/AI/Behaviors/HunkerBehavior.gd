## Hunkering down where it ends its turn, for as much as that takes off what its enemies may be expected to do to it there.
class_name HunkerBehavior
extends AIBehavior


func options(tactics: Tactics, tile: Vector3i, actions: int) -> Array[AIOption]:
	var found: Array[AIOption] = []
	var unit := tactics.unit
	if actions < Battle.HUNKER_COST or unit.all_out or (unit.hunkered and tile == tactics.here):
		return found
	if not unit.can_hunker_anywhere() and tactics.sight.cover_at(tile).is_empty():
		return found
	var spared := tactics.threat_at(tile) - tactics.threat_at(tile, true)
	if spared > 0.0:
		found.append(AIOption.new(
			Battle.HUNKER_COST, spared * tactics.caution(), AIAction.hunker() if tile == tactics.here else null))
	return found
