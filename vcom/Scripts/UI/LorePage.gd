## The Roster's Lore page: what the player has written of the character, and where
## they write it ([LoreBox]). During a battle it is only there to be read.
class_name LorePage
extends CharacterPage

var _box: LoreBox


func _init() -> void:
	super("Lore")
	_box = LoreBox.new()
	add_child(_box)


func focus_selection() -> bool:
	return _box.focus_selection()


func _refresh() -> void:
	_box.show_lore(character, not read_only and not Campaign.in_mission)
