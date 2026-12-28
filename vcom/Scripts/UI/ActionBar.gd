## Bottom-centre row of buttons for the selected unit's actions, an icon each as in
## XCOM 2. Clicking a button activates that action, or puts it away if it is already
## active. An action the unit does not have, for want of an item, has no button; one
## it cannot take right now is dimmed. With the gamepad the d-pad's left and
## right are drawn at its ends, the buttons that move along it.
##
## Over it an [ActionCaption] puts the icon in words: the action under the mouse, else
## the one that is up. The default action, which is up whenever nothing else is, gets
## only its name, so the caption is not always in the way.
extends HBoxContainer

## Between buttons. With [constant ActionButton.BUTTON_SIZE], all eight actions and the
## gamepad's arrows clear the squad panel's four cards in a window 1280 wide.
const GAP := 6
## Between the bar and the caption over it.
const CAPTION_GAP := 8.0

@export var controller_path: NodePath = ^"../../ActionController"
## Its end-turn bar takes the caption's place while the turn is being ended. Optional.
@export var turn_manager_path: NodePath = ^"../../TurnManager"

var _controller: ActionController
var _left: ButtonGlyph
var _right: ButtonGlyph
var _caption: ActionCaption
## The button under the mouse, or null.
var _hovered: ActionButton
var _ending_turn := false


func _ready() -> void:
	_controller = get_node_or_null(controller_path) as ActionController
	if _controller == null:
		push_error("ActionBar: no ActionController at '%s'." % controller_path)
		set_process(false)
		return
	add_theme_constant_override(&"separation", GAP)
	_caption = ActionCaption.new()
	_caption.offset_bottom = offset_bottom - ActionButton.BUTTON_SIZE.y - CAPTION_GAP
	_caption.offset_top = _caption.offset_bottom
	# The HUD is still adding its own children.
	get_parent().add_child.call_deferred(_caption)
	if not _controller.is_node_ready():
		await _controller.ready

	_left = ButtonGlyph.new(&"dpad_left")
	_left.size_flags_vertical = SIZE_SHRINK_CENTER
	add_child(_left)
	for action in _controller.actions:
		var button := ActionButton.new(action)
		add_child(button)
		button.pressed.connect(_on_button_pressed.bind(action))
		button.mouse_entered.connect(_on_hovered.bind(button, true))
		button.mouse_exited.connect(_on_hovered.bind(button, false))
	_right = ButtonGlyph.new(&"dpad_right")
	_right.size_flags_vertical = SIZE_SHRINK_CENTER
	add_child(_right)

	var turns := get_node_or_null(turn_manager_path) as TurnManager
	if turns != null:
		turns.end_turn_hold_changed.connect(_on_end_turn_hold_changed)
	_controller.changed.connect(_refresh)
	InputDevice.watch(_on_device_changed)
	_refresh()


# An action starts to play out without the controller saying anything has changed.
func _process(_delta: float) -> void:
	_caption.visible = (
		_captioned() != null and not _controller.busy and not _controller.interrupted and not _ending_turn)


func _on_button_pressed(action: UnitAction) -> void:
	if _controller.active == action:
		Sounds.play(&"menu_back")
		_controller.deactivate()
	else:
		Sounds.play(&"select_action")
		_controller.activate(action)


func _on_hovered(button: ActionButton, over: bool) -> void:
	if over:
		_hovered = button
	elif _hovered == button:
		_hovered = null
	_show_caption()


func _on_device_changed(_gamepad: bool) -> void:
	_refresh()


func _on_end_turn_hold_changed(progress: float) -> void:
	_ending_turn = progress > 0.0


func _refresh() -> void:
	var unit := _controller.squad.selected
	_left.visible = InputDevice.gamepad and unit != null and _controller.enabled and not _controller.interrupted
	_right.visible = _left.visible
	for child in get_children():
		var button := child as ActionButton
		if button == null:
			continue
		button.visible = unit == null or button.action.is_granted(unit)
		button.available = (
			_controller.enabled and not _controller.interrupted and unit != null and button.action.is_available(unit))
		button.active = button.action == _controller.active
		button.uses = button.action.uses_left(unit) if unit != null else -1
	_show_caption()


## The action the caption is for: the one under the mouse, else the one that is up;
## null for neither.
func _captioned() -> UnitAction:
	if _controller.squad == null or _controller.squad.selected == null:
		return null
	if is_instance_valid(_hovered) and _hovered.is_visible_in_tree() and not InputDevice.gamepad:
		return _hovered.action
	return _controller.active


func _show_caption() -> void:
	var action := _captioned()
	if action == null:
		return
	var unit := _controller.squad.selected
	var is_up := action == _controller.active
	var is_default := action == _controller.actions[0]
	var hovered := _hovered != null and action == _hovered.action and not InputDevice.gamepad
	# On anyone else's turn nothing can be taken, which needs no saying.
	var why_not := ""
	if _controller.enabled and not is_up and not action.is_available(unit):
		why_not = action.why_not(unit)
	# The default is Move, which the mouse confirms, not a key.
	var confirm := action.confirm_hint() if is_up and not is_default and not InputDevice.gamepad else ""
	_caption.show_action(action, unit, is_default and not hovered, why_not, confirm)
