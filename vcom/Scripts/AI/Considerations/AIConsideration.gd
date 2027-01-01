## One thing that speaks for or against a computer-controlled unit ending up on a tile, such as the danger there or how far
## it is from a fight. A [TacticalAI] has a list of them ([Repertoire]), and adds up what each of them makes of every place the
## unit could go to.
##
## As with an [AIBehavior], giving the computer something more to think of is a script that extends this and a line in
## the repertoire, and it is stateless.
class_name AIConsideration
extends Resource

## Whether it is soon worked out, and so is asked of every tile in reach, to find those worth looking at properly.
@export var is_quick := false


## What it makes of [param tile], in the points a [Temperament] goes by: more than 0 for it, less against it. Everybody is
## imagined to be where the unit's side believes them to be ([method Tactics.imagine]).
func worth(_tactics: Tactics, _tile: Vector3i) -> float:
	return 0.0
