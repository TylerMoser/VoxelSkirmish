## "End Turn", in the top-right corner, for whoever plays with the mouse. Held down it fills,
## and once full the turn is over, as it is with Shift held for as long
## ([member TurnManager.end_turn_hold_time]): not at a click, as half a squad may still have
## its actions.
##
## It is there on the player's own turn, seen from above, and dimmed while something plays
## out. Over a shoulder there is an attack to make or go back from first. With the gamepad
## the prompts say which button does it ([ActionController]).
##
## A menu opened meanwhile lets it go: behind one it does not hear the mouse let go, and
## would fill by itself and end the turn once the menu closed.
extends HoldButton

const MARGIN := 16.0

@export var controller_path: NodePath = ^"../../ActionController"
@export var turn_manager_path: NodePath = ^"../../TurnManager"

var _controller: ActionController


func _init() -> void:
	super()
	caption = "End Turn"
	tooltip_text = "Hold to end the turn, or hold %s" % KeyCap.label_of(&"end_turn")
	# Enter and Space are the action's, whatever was last clicked.
	focus_mode = FOCUS_NONE
	visible = false
	set_anchors_preset(PRESET_TOP_RIGHT)
	grow_horizontal = GROW_DIRECTION_BEGIN
	offset_left = -MARGIN
	offset_right = -MARGIN
	offset_top = MARGIN
	offset_bottom = MARGIN


func _ready() -> void:
	_controller = get_node_or_null(controller_path) as ActionController
	var turns := get_node_or_null(turn_manager_path) as TurnManager
	if _controller == null or turns == null:
		push_error("EndTurnButton: no ActionController at '%s', or TurnManager at '%s'." % [
			controller_path, turn_manager_path])
		set_process(false)
		return
	hold_time = turns.end_turn_hold_time
	held.connect(turns.end_player_turn)


func _process(delta: float) -> void:
	super(delta)
	visible = _controller.enabled and not _controller.is_close() and not InputDevice.gamepad
	disabled = _controller.is_closed() or InputDevice.menu_up


# Disabled, a button drops the press it had. Over a battle with another player nothing stops
# behind a menu, and [member InputDevice.menu_up] says one is open instead.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		disabled = true
