## A decision a computer-controlled unit is in the middle of making ([method EnemyAI.think]): this one is made
## as it starts. One that takes some thinking ([TacticalThought]) is gone on with a little each frame, and is the same
## however it is cut up, since nothing happens in the battle meanwhile.
class_name AIThought
extends RefCounted

## What it came to, once it [method is_done].
var action: AIAction


func _init(decided: AIAction = null) -> void:
	action = decided if decided != null else AIAction.end_turn()


func is_done() -> bool:
	return true


## Goes on with it for about [param _usec] microseconds.
func go_on(_usec: int) -> void:
	pass
