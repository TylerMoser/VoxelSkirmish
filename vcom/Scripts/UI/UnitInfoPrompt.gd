## The offer of Additional Info on whoever the player is pointing at: the key or
## button that opens it, under the unit's feet, or over its card if it is its card on
## the squad panel the mouse is over. Pressed, it opens a [UnitInfoScreen] on them,
## friend or foe.
##
##   Additional Info - F, or Y on the gamepad, on whoever is under the mouse or the
##                     tile cursor.
##
## Over the shoulder of whoever is lining up an attack, it is always whoever it is lined up on,
## wherever the mouse is.
##
## Whoever has an aura that tells on their enemies ([method Combatant.aura_reach]) has the ground it reaches tinted while they
## are pointed at.
##
## Nobody is offered while an action plays out, while a reaction is being decided,
## which has prompts of its own, or once the battle is over.
class_name UnitInfoPrompt
extends PanelContainer

const BG_COLOR := Color(0.1, 0.11, 0.15, 0.88)
const BORDER_COLOR := Color(0.3, 0.32, 0.4)
const NAME_COLOR := Color(0.7, 0.72, 0.78)
const TEXT_COLOR := Color(0.95, 0.96, 0.98)
## Between the prompt and the feet or the card it is by, and the edges of the screen.
const GAP := 12.0
const CARD_GAP := 6.0
const EDGE := 8.0
## How high over a unit's feet its head is cleared, and the tile cursor's marker over
## that, in cells.
const HEAD := 2.8
## The strip along the bottom the squad panel and the action bar are in.
const HUD_HEIGHT := 140.0
const AURA_LAYER := &"aura"
const AURA_FILL := 0.25

@export var controller_path: NodePath = ^"../../ActionController"
@export var turn_manager_path: NodePath = ^"../../TurnManager"
## What is said over a target lined up and of the attack on it, which the prompt keeps off.
## Optional.
@export var overlay_path: NodePath = ^"../ShotOverlay"
## Optional.
@export var reaction_prompts_path: NodePath = ^"../ReactionPrompts"

var _controller: ActionController
var _turns: TurnManager
var _overlay: ShotOverlay
var _reactions: Control
## Who the prompt is for, or null.
var _unit: Unit
var _name: Label
var _key: KeyCap
var _glyph: ButtonGlyph
## Whose aura is tinted, from which tile and how far, or nothing.
var _aura: Array = []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = BG_COLOR
	style.border_color = BORDER_COLOR
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 5
	add_theme_stylebox_override(&"panel", style)

	var rows := VBoxContainer.new()
	rows.mouse_filter = MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override(&"separation", 2)
	add_child(rows)
	_name = _label(13, NAME_COLOR)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_name)
	var line := HBoxContainer.new()
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override(&"separation", 6)
	rows.add_child(line)
	_key = KeyCap.new(KeyCap.label_of(&"unit_info"))
	line.add_child(_key)
	_glyph = ButtonGlyph.new(&"Y")
	line.add_child(_glyph)
	var words := _label(15, TEXT_COLOR)
	words.text = "Additional Info"
	line.add_child(words)


func _ready() -> void:
	_controller = get_node_or_null(controller_path) as ActionController
	_turns = get_node_or_null(turn_manager_path) as TurnManager
	_overlay = get_node_or_null(overlay_path) as ShotOverlay
	_reactions = get_node_or_null(reaction_prompts_path) as Control
	if _controller == null or _turns == null:
		push_error("UnitInfoPrompt: no ActionController at '%s', or TurnManager at '%s'." % [
			controller_path, turn_manager_path])
		set_process(false)
		set_process_unhandled_input(false)
		return
	InputDevice.watch(_on_device_changed)
	_on_device_changed(InputDevice.gamepad)


# Every frame, as units and the camera move under a still mouse.
func _process(_delta: float) -> void:
	var card := _hovered_card()
	_unit = _pointed_at(card)
	_show_aura()
	visible = _unit != null
	if _unit == null:
		return
	_name.text = "%s, %d / %d HP" % [_unit.display_name, _unit.health, _unit.max_health]
	# Somebody lined up has both over their head already.
	_name.visible = _overlay == null or _overlay.target() != _unit
	size = get_combined_minimum_size()
	position = _place_by_card(card) if card != null else _place_by_unit(_unit)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"unit_info"):
		return
	var unit := _pointed_at(_hovered_card())
	if unit == null or UnitInfoScreen.showing != null:
		return
	get_viewport().set_input_as_handled()
	var screen := UnitInfoScreen.new(unit, _controller.squad)
	add_sibling(screen)
	screen.closed.connect(screen.queue_free)
	screen.open()


## Tints the ground the aura of whoever is pointed at reaches, if they have one, working it out again only when it is
## another's or has moved.
func _show_aura() -> void:
	var now := []
	if _unit != null and _unit.state.aura_reach() > 0 and not _controller.is_close():
		now = [_unit, _controller.grid.tile_at(_unit.global_position), _unit.state.aura_reach()]
	if now == _aura:
		return
	_aura = now
	if now.is_empty():
		_controller.highlights.clear_layer(AURA_LAYER)
		return
	var tiles := {}
	for tile: Vector3i in LineOfSight.new(_controller.grid.board).tiles_within(_unit.state, now[2]):
		tiles[tile] = Color(FactionBadges.AURA_COLOR, 0.6)
	_controller.highlights.set_layer(AURA_LAYER, tiles, AURA_FILL)


## Whoever the prompt is for, or null: who the player is pointing at.
func pointed_at() -> Unit:
	return _unit if is_instance_valid(_unit) else null


## Whoever the player is pointing at and may ask about now, or null.
func _pointed_at(card: UnitCard) -> Unit:
	if InputDevice.menu_up or _turns.is_over() or _controller.busy or _controller.squad == null:
		return null
	if _controller.interrupted:
		return null
	if _reactions != null and _reactions.visible:
		return null
	if InputDevice.points_with_cursor() or _controller.is_close():
		return _controller.unit_under_cursor()
	if card != null:
		return card.unit
	# On the HUD the mouse is over no one, whoever is behind it.
	if get_viewport().gui_get_hovered_control() != null:
		return null
	return _living(_controller.squad.unit_at(get_viewport().get_mouse_position()))


## The squad panel's card under the mouse, or null.
func _hovered_card() -> UnitCard:
	return null if InputDevice.points_with_cursor() else get_viewport().gui_get_hovered_control() as UnitCard


static func _living(unit: Unit) -> Unit:
	return unit if unit != null and unit.health > 0 else null


func _place_by_card(card: UnitCard) -> Vector2:
	var over := card.whole_rect()
	return _on_screen(Vector2(over.get_center().x - size.x * 0.5, over.position.y - CARD_GAP - size.y))


## Under [param unit]'s feet; or over its head and whatever is said over it, or beside that,
## wherever is first found clear of it and of the squad panel and action bar, or the attack
## laid out over them. With none, as for a unit that is itself behind those, just over them.
func _place_by_unit(unit: Unit) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(unit.global_position):
		return position
	var feet := camera.unproject_position(unit.global_position)
	var head := camera.unproject_position(unit.global_position + Vector3.UP * HEAD)
	var panel := _overlay.panel_rect() if _overlay != null else Rect2()
	var over := head - Vector2(0.0, GAP)
	if panel.has_area():
		over = Vector2(panel.get_center().x, panel.position.y - CARD_GAP)
	var places: Array[Vector2] = [
		feet + Vector2(-size.x * 0.5, GAP), over + Vector2(-size.x * 0.5, -size.y)]
	if panel.has_area():
		places.append(Vector2(panel.end.x + CARD_GAP, panel.position.y))
		places.append(Vector2(panel.position.x - CARD_GAP - size.x, panel.position.y))
	var clear := Rect2(Vector2.ZERO, get_viewport_rect().size - Vector2(0.0, HUD_HEIGHT))
	var attack := _overlay.attack_rect() if _overlay != null else Rect2()
	if attack.has_area():
		clear.end.y = minf(clear.end.y, attack.position.y)
	for place in places:
		var taken := Rect2(_on_screen(place), size)
		if clear.encloses(taken) and not (panel.has_area() and panel.intersects(taken)):
			return taken.position
	return _on_screen(places[0]).min(Vector2(INF, clear.end.y - size.y))


func _on_screen(at: Vector2) -> Vector2:
	var most := get_viewport_rect().size - size - Vector2(EDGE, EDGE)
	return at.clamp(Vector2(EDGE, EDGE), most.max(Vector2(EDGE, EDGE))).round()


func _on_device_changed(gamepad: bool) -> void:
	_key.visible = not gamepad
	_glyph.visible = gamepad


func _label(font_size: int, color: Color) -> Label:
	var label := MenuStyle.label("", font_size, color)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label
