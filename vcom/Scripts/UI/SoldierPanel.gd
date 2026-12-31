## Whoever is lining up an attack, in the bottom-left corner in place of the squad's cards
## ([SquadPanel]), as XCOM 2 has it: their colour, name, health, the actions they have left,
## their reactions and any free moves. The [BattleHud] says when.
extends PanelContainer

const SWATCH_SIZE := Vector2(66, 66)
const HEALTH_SIZE := Vector2(156, 9)
const BG_COLOR := Color(0.1, 0.11, 0.15, 0.88)
const BORDER_COLOR := Color(0.3, 0.32, 0.4)
const MARGIN := 16.0

@export var squad_path: NodePath = ^"../../PlayerSquad"

var _squad: PlayerSquad
var _swatch: ColorRect
var _name: Label
var _health: HealthPips
var _actions: HBoxContainer
var _reactions: HBoxContainer
var _free_moves: FreeMoveBadge


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	set_anchors_preset(PRESET_BOTTOM_LEFT)
	grow_vertical = GROW_DIRECTION_BEGIN
	offset_left = MARGIN
	offset_right = MARGIN
	offset_top = -MARGIN
	offset_bottom = -MARGIN
	var style := StyleBoxFlat.new()
	style.bg_color = BG_COLOR
	style.border_color = BORDER_COLOR
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(9)
	add_theme_stylebox_override(&"panel", style)

	var line := HBoxContainer.new()
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 11)
	add_child(line)
	_swatch = ColorRect.new()
	_swatch.custom_minimum_size = SWATCH_SIZE
	_swatch.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_child(_swatch)
	var rows := VBoxContainer.new()
	rows.mouse_filter = MOUSE_FILTER_IGNORE
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override(&"separation", 6)
	line.add_child(rows)
	_name = MenuStyle.label("", 17, Color.WHITE)
	_name.mouse_filter = MOUSE_FILTER_IGNORE
	_name.clip_text = true
	rows.add_child(_name)
	_health = HealthPips.new(HEALTH_SIZE)
	rows.add_child(_health)
	var pips := HBoxContainer.new()
	pips.mouse_filter = MOUSE_FILTER_IGNORE
	pips.add_theme_constant_override(&"separation", UnitCard.PIP_GAP)
	rows.add_child(pips)
	_actions = HBoxContainer.new()
	_actions.mouse_filter = MOUSE_FILTER_IGNORE
	_actions.add_theme_constant_override(&"separation", UnitCard.PIP_GAP)
	pips.add_child(_actions)
	_reactions = HBoxContainer.new()
	_reactions.mouse_filter = MOUSE_FILTER_IGNORE
	_reactions.add_theme_constant_override(&"separation", UnitCard.PIP_GAP)
	pips.add_child(_reactions)
	_free_moves = FreeMoveBadge.new()
	_free_moves.position = Vector2.ONE * UnitCard.BADGE_INSET
	_swatch.add_child(_free_moves)


func _ready() -> void:
	_squad = get_node_or_null(squad_path) as PlayerSquad
	if _squad == null:
		push_error("SoldierPanel: no PlayerSquad at '%s'." % squad_path)
		set_process(false)


# Only up while somebody is lining an attack up, so it is simply read afresh each frame.
func _process(_delta: float) -> void:
	if not visible or _squad.selected == null:
		return
	var unit := _squad.selected
	_swatch.color = unit.color
	_name.text = unit.display_name
	_health.most = unit.max_health
	_health.health = unit.health
	while _actions.get_child_count() < unit.actions_per_turn:
		_actions.add_child(ActionPip.new())
	for index in _actions.get_child_count():
		var pip := _actions.get_child(index) as ActionPip
		pip.visible = index < unit.actions_per_turn
		# Spent from the left, as on the unit's card.
		pip.available = index >= unit.actions_per_turn - unit.actions_remaining
	UnitCard.fill_reactions(_reactions, unit.reactions, unit.reactions_per_turn, unit.overwatching)
	_free_moves.count = unit.free_moves
