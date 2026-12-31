## Everyone the selected squad member could shoot now, or strike while a strike is lined
## up, or mark while a mark is, a head each ([TargetHead]) with the odds on them, in the bottom-right corner over the
## magazine, as XCOM 2 has its enemies. They are there while nothing is lined up as well,
## so what a unit could shoot from where it stands is seen without asking.
##
## A click on one lines them up, and on the one lined up makes the attack: the odds under
## it are the ones the player has been shown. While an attack is up the key that goes from
## one to the next is beside them.
##
## The odds are only for show. The attack's own are worked out as it is lined up.
class_name TargetRow
extends HBoxContainer

const MARGIN := 16.0
## Between it and the magazine under it.
const GAP := 8.0
## Heads across before another row starts.
const ACROSS := 4
const HEAD_GAP := 4
## How high the gamepad's two buttons are, and between them: with four heads there is only
## just the room for them that the [AttackPanel] leaves.
const GLYPH_HEIGHT := 20.0
const GLYPH_GAP := 2

@export var controller_path: NodePath = ^"../../ActionController"
@export var ammo_path: NodePath = ^"../AmmoIndicator"

var _controller: ActionController
var _ammo: Control
var _heads: GridContainer
var _key: KeyCap
var _glyphs: HBoxContainer
## The action the heads are the targets of.
var _action: UnitAction


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	set_anchors_preset(PRESET_BOTTOM_RIGHT)
	grow_horizontal = GROW_DIRECTION_BEGIN
	grow_vertical = GROW_DIRECTION_BEGIN
	offset_left = -MARGIN
	offset_right = -MARGIN
	offset_top = -MARGIN
	offset_bottom = -MARGIN
	add_theme_constant_override(&"separation", 7)
	_key = KeyCap.new(KeyCap.label_of(&"next_target"))
	add_child(_key)
	_glyphs = HBoxContainer.new()
	_glyphs.mouse_filter = MOUSE_FILTER_IGNORE
	_glyphs.size_flags_vertical = SIZE_SHRINK_CENTER
	_glyphs.add_theme_constant_override(&"separation", GLYPH_GAP)
	for button: StringName in [&"LB", &"RB"]:
		_glyphs.add_child(ButtonGlyph.new(button, GLYPH_HEIGHT))
	add_child(_glyphs)
	_heads = GridContainer.new()
	_heads.columns = ACROSS
	_heads.mouse_filter = MOUSE_FILTER_IGNORE
	_heads.add_theme_constant_override(&"h_separation", HEAD_GAP)
	_heads.add_theme_constant_override(&"v_separation", HEAD_GAP)
	add_child(_heads)


func _ready() -> void:
	_controller = get_node_or_null(controller_path) as ActionController
	if _controller == null:
		push_error("TargetRow: no ActionController at '%s'." % controller_path)
		set_process(false)
		return
	_ammo = get_node_or_null(ammo_path) as Control
	if _ammo != null:
		_ammo.visibility_changed.connect(_place)
		_ammo.resized.connect(_place)
	_place()
	_controller.changed.connect(_refresh)


# Which of them is lined up changes without a word, and an action starts to play out so.
func _process(_delta: float) -> void:
	visible = _heads.get_child_count() > 0 and not _controller.is_closed()
	if not visible:
		return
	var lined_up: Unit = _controller.active.lined_up() if _controller.active == _action else null
	for head: TargetHead in _heads.get_children():
		head.lit = lined_up != null and head.unit == lined_up
	var steps := lined_up != null and _heads.get_child_count() > 1
	_key.visible = steps and not InputDevice.gamepad
	_glyphs.visible = steps and InputDevice.gamepad


## Whoever's head is under the mouse, or null.
func hovered() -> Unit:
	if visible and not InputDevice.gamepad:
		for head: TargetHead in _heads.get_children():
			if head.hovered and is_instance_valid(head.unit):
				return head.unit
	return null


## A head for everyone the selected unit could attack now.
func _refresh() -> void:
	for head in _heads.get_children():
		_heads.remove_child(head)
		head.queue_free()
	_action = null
	var unit := _controller.squad.selected
	if unit != null and _controller.enabled and not _controller.interrupted:
		for action in _sources():
			var odds := action.odds(unit) if action.is_granted(unit) else []
			if odds.is_empty():
				continue
			_action = action
			for entry: Array in odds:
				var head := TargetHead.new(entry[0], entry[1] if entry[1] is String else "%d%%" % entry[1])
				head.pressed.connect(_on_pressed.bind(head))
				_heads.add_child(head)
			break
	_collapse()


## The actions to look for targets among, the one that is up before the rest.
func _sources() -> Array[UnitAction]:
	var sources := _controller.actions.duplicate()
	if _controller.active != null:
		sources.push_front(_controller.active)
	return sources


func _on_pressed(head: TargetHead) -> void:
	if is_instance_valid(head.unit) and _action != null:
		_controller.pick(_action, head.unit)


## Stands on the magazine while there is one, else in the corner.
func _place() -> void:
	var bottom := -MARGIN
	if _ammo != null and _ammo.visible:
		bottom -= _ammo.size.y + GAP
	offset_bottom = bottom
	_collapse()


## Shrinks to its bottom-right corner, to grow up and left from it to the size of what is
## in it now.
func _collapse() -> void:
	offset_left = offset_right
	offset_top = offset_bottom
