## A battle's music and the sounds around it, by its time of day ([TimeOfDay]): a node in
## each combat map, after its TimeOfDay, which has rolled the hour as it readies. The
## ambience goes with the map; the music plays on until the battle is decided
## ([TurnManager]) or the main menu brings its own.
class_name BattleSound
extends Node

@export var time_of_day_path: NodePath = ^"../TimeOfDay"


func _ready() -> void:
	var clock := get_node_or_null(time_of_day_path) as TimeOfDay
	if clock == null:
		push_error("BattleSound: no TimeOfDay at '%s', so it sounds like day." % time_of_day_path)
	var time := clock.time if clock != null else TimeOfDay.Period.DAY
	Sounds.play_battle_music(time)
	Sounds.surround(time)


func _exit_tree() -> void:
	Sounds.leave_surroundings()
