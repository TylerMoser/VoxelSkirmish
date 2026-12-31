## Bottom-centre row of buttons for the selected unit's actions, an icon each as in
## XCOM 2. Clicking a button activates that action, or puts it away if it is already
## active, and so does the number key it is marked with, counted along the bar as it is
## ([method ActionController.choose]). An action the unit does not have, for want of an
## item, has no button; one it cannot take right now is dimmed. With the gamepad the d-pad's
## left and right are drawn at its ends, the buttons that move along it.
##
## Over it an [ActionCaption] puts the icon in words: the action under the mouse, else
## the one that is up. The default action, which is up whenever nothing else is, gets
## only its name, so the caption is not always in the way, and with the arrow keys pointing
## at tiles what Enter does there. An attack lined up gets none: the [AttackPanel] is there
## instead, and says more; a caption for another action then stands on that.
extends HBoxContainer

## Between buttons. With [constant ActionButton.BUTTON_SIZE], all eight actions and the
## gamepad's arrows clear the squad panel's four cards in a window 1280 wide. Past
## [constant ROOMY] of them, as with two guns to choose between, they are drawn closer and
## smaller ([constant ActionButton.SMALL_SIZE]), to clear them still, and past [constant SNUG] and then
## [constant TIGHT], [constant PACKED] and [constant CRAMMED], which only the fourteen of a unit with two guns, one of
## everything else and every action that skills can give it are, a little more so.
const GAP := 6
const SMALL_GAP := 4
const SMALLEST_GAP := 2
const ROOMY := 8
const SNUG := 10
const TIGHT := 11
const PACKED := 12
const CRAMMED := 13
## Between the bar and the caption over it.
const CAPTION_GAP := 8.0

@export var controller_path: NodePath = ^"../../ActionController"
## Its end-turn bar takes the caption's place while the turn is being ended. Optional.
@export var turn_manager_path: NodePath = ^"../../TurnManager"
## Lays out an attack lined up where the caption would be. Optional.
@export var overlay_path: NodePath = ^"../ShotOverlay"

var _controller: ActionController
var _overlay: ShotOverlay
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
	_overlay = get_node_or_null(overlay_path) as ShotOverlay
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
		button.pressed.connect(_controller.choose.bind(action))
		button.mouse_entered.connect(_on_hovered.bind(button, true))
		button.mouse_exited.connect(_on_hovered.bind(button, false))
	_caption.confirmed.connect(_controller.confirm)
	_caption.picked.connect(_controller.choose_option)
	_controller.cursor.moved.connect(func(_tile: Vector3i) -> void: _show_caption())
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
	var action := _captioned()
	var attack := _overlay.attack_rect() if _overlay != null else Rect2()
	_caption.visible = (
		action != null and not _controller.busy and not _controller.interrupted and not _ending_turn
		and not (attack.has_area() and action == _controller.active))
	var bottom := offset_bottom - ActionButton.BUTTON_SIZE.y - CAPTION_GAP
	if attack.has_area():
		bottom -= attack.size.y + CAPTION_GAP
	if _caption.offset_bottom != bottom:
		_caption.offset_top += bottom - _caption.offset_bottom
		_caption.offset_bottom = bottom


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
	var shown := _controller.actions.filter(func(action: UnitAction) -> bool:
		return unit == null or action.is_granted(unit)).size()
	add_theme_constant_override(&"separation", GAP if shown <= ROOMY else SMALL_GAP if shown <= SNUG else SMALLEST_GAP)
	var extent := ActionButton.BUTTON_SIZE if shown <= ROOMY else (
		ActionButton.SMALL_SIZE if shown <= SNUG
		else ActionButton.SMALLER_SIZE if shown <= TIGHT
		else ActionButton.SMALLEST_SIZE if shown <= PACKED
		else ActionButton.LEAST_SIZE if shown <= CRAMMED else ActionButton.TINY_SIZE)
	var number := 0
	for child in get_children():
		var button := child as ActionButton
		if button == null:
			continue
		button.visible = unit == null or button.action.is_granted(unit)
		if button.visible:
			number += 1
		button.number = number if not InputDevice.gamepad else 0
		button.available = (
			_controller.enabled and not _controller.interrupted and unit != null and button.action.is_available(unit))
		button.active = button.action == _controller.active
		button.extent = extent
		button.icon = button.action.button_icon(unit) if unit != null else button.action.icon
		button.mark = button.action.button_mark(unit) if unit != null else null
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
	var unit := _controller.squad.selected if _controller.squad != null else null
	# Whoever has just been selected may not have the action still up from whoever was before
	# them, which is put away next.
	if action == null or not action.is_granted(unit):
		return
	var is_up := action == _controller.active
	var is_default := action == _controller.actions[0]
	var hovered := _hovered != null and action == _hovered.action and not InputDevice.gamepad
	# On anyone else's turn nothing can be taken, which needs no saying.
	var why_not := ""
	if _controller.enabled and not is_up and not action.is_available(unit):
		why_not = action.why_not(unit)
	# The default is Move, which the mouse confirms, not a key, unless the arrow keys point.
	var by_key := not InputDevice.gamepad and (not is_default or InputDevice.arrows)
	var confirm := action.confirm_hint() if is_up and by_key else ""
	_caption.show_action(action, unit, is_default and not hovered, why_not, confirm)
