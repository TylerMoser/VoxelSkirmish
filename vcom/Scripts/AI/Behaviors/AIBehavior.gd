## One kind of thing a computer-controlled unit knows how to do, such as shooting or hunkering down: what there is of
## it to do from a tile, and what each is worth. A [TacticalAI] has a list of them ([Repertoire]), and plans a turn out of what they
## come up with, at most one thing from each.
##
## Teaching the computer something new is a script that extends this and a line in the repertoire. It need know
## nothing of the others, nor of how a turn is planned.
##
## Stateless, like every part of an [EnemyAI]: all there is to know is in the [Tactics].
class_name AIBehavior
extends Resource

## Its place in a turn, among the others planned for the same tile: the lowest is done first.
@export var order := 0
## Whether it is for where the unit ends its turn, and lost if it moves on, as hunkering down is.
@export var is_for_staying := false


## Everything of its kind there is to do from [param tile] with up to [param actions] actions. The unit is imagined to have got
## there, and everybody else to be where its side believes them to be ([method Tactics.imagine]). Only from
## [member Tactics.here] need an option say how it starts ([member AIOption.action]); one from there that cannot be
## done is left out.
func options(_tactics: Tactics, _tile: Vector3i, _actions: int) -> Array[AIOption]:
	return []


## Tiles it would be as well to look at, whatever else speaks for them, for being the only ones this can be done
## from: next to somebody, say. None for most.
func places(_tactics: Tactics) -> Array[Vector3i]:
	return []
