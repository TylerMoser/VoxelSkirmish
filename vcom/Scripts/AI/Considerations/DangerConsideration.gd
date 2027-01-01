## Against a tile: what the unit's enemies may be expected to do to it there next turn, and what those on overwatch may on
## its way there. It counts for more the less health the unit has to lose.
class_name DangerConsideration
extends AIConsideration

## How much more it counts for somebody it would be all the health they have.
@export_range(0.0, 3.0, 0.1) var when_deadly := 0.8


func worth(tactics: Tactics, tile: Vector3i) -> float:
	var danger := tactics.threat_at(tile)
	if tile != tactics.here:
		danger += tactics.fire_on_the_way_to(tile)
	var part := minf(danger / maxi(tactics.unit.health, 1), 1.5)
	return -danger * (1.0 + part * when_deadly) * tactics.caution()
