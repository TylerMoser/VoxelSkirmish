## An enemy that plans its turn: it looks over the places it can get to, at what it could do from each of them and what
## could be done to it there, and goes about the best of it. It thinks again after everything it does.
##
## There is nothing in it of any one kind of enemy, or any one thing an enemy can do. What it does is its
## [member repertoire]'s, what it prefers its [member temper]'s, and how the two are put together is
## [TacticalThought]'s. So a [code].tres[/code] of this with a temperament of its own is a new kind of enemy.
class_name TacticalAI
extends EnemyAI

@export var repertoire: Repertoire
@export var temper: Temperament
## How many places it looks at properly before it decides, the likeliest at a glance. More of them take longer.
@export_range(1, 400, 1) var breadth := 36


func think(tactics: Tactics) -> AIThought:
	if temper != null:
		tactics.temper = temper
	return TacticalThought.new(tactics, repertoire, breadth)
