## The last of the open roster's tabs: the lore of the roster itself, written by the
## player ([LoreBox]). Each character's is on their own [LorePage].
class_name LoreTab
extends Control

var _box: LoreBox


func _init() -> void:
	name = "Lore"
	_box = LoreBox.new()
	add_child(_box)
	# The roster may have been renamed on another tab.
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			_refresh())


func _ready() -> void:
	_refresh()


func focus_selection() -> bool:
	return _box.focus_selection()


func _refresh() -> void:
	_box.show_lore(Campaign.roster, true)
