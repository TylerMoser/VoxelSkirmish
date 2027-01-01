## One character in the Roster tab's strip: their portrait, or a square of
## their colour while they have none, with their name underneath.
##
## A toggle button in the strip's group, so one character is selected at a
## time; focusing it (arrow keys or a click) selects it too.
##
## Anybody not yet over their last battle has their health under the portrait ([HealthPips]) and, if they are dying, how near
## to it over the top of it ([DyingPips]).
##
## Separately from that, it can be [member ticked], a tick in the portrait's
## bottom-left corner: chosen to fight, on the [SquadPage]. A double-click, or
## Enter or Space while it has the keyboard, emits [signal activated] for
## whoever keeps the ticks to act on.
class_name CharacterButton
extends Button

## Double-clicked, or Enter or Space pressed on it.
signal activated

## Black, on a square of the menus' accent: by itself it would be lost on half the portraits.
const TICK := preload("res://UI/black_tick.png")
const TICK_SIZE := Vector2(20, 20)
## Between the tick and its square's edges, and between that and the portrait's.
const TICK_MARGIN := 3
const TICK_INSET := 2.0
const PORTRAIT_SIZE := Vector2(52, 52)
const HEALTH_HEIGHT := 5.0
const DYING_HEIGHT := 6.0
## Between the button's edge and the portrait and name.
const MARGIN := 6

const HOVER_BG_COLOR := Color(0.18, 0.19, 0.25, 0.95)
const ACCENT_COLOR := Color(1.0, 0.9, 0.55)
const TEXT_COLOR := Color(0.85, 0.86, 0.9)

var character: Character
## Whether the tick shows.
var ticked := false:
	set(value):
		ticked = value
		_tick.visible = value

var _box: VBoxContainer
var _name_label: Label
var _portrait: Portrait
var _health: HealthPips
var _dying: DyingPips
var _tick: PanelContainer


func _init(for_character: Character, group: ButtonGroup) -> void:
	character = for_character
	toggle_mode = true
	button_group = group
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_stylebox_override(&"normal", _style(Color.TRANSPARENT, Color.TRANSPARENT))
	add_theme_stylebox_override(&"hover", _style(HOVER_BG_COLOR, Color.TRANSPARENT))
	add_theme_stylebox_override(&"pressed", _style(HOVER_BG_COLOR, ACCENT_COLOR))
	add_theme_stylebox_override(&"hover_pressed", _style(HOVER_BG_COLOR, ACCENT_COLOR))
	add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())

	# A button does not lay out children, so this box is stretched over it and
	# the button takes its size from the box's (see _fit_box).
	_box = VBoxContainer.new()
	_box.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override(&"separation", 4)
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, MARGIN)
	_box.minimum_size_changed.connect(_fit_box)
	add_child(_box)

	_portrait = Portrait.new(PORTRAIT_SIZE.x)
	_box.add_child(_portrait)

	# Over the portrait, pinned to its bottom-left corner.
	_tick = PanelContainer.new()
	var square := StyleBoxFlat.new()
	square.bg_color = ACCENT_COLOR
	square.set_corner_radius_all(3)
	square.set_content_margin_all(TICK_MARGIN)
	_tick.add_theme_stylebox_override(&"panel", square)
	_tick.mouse_filter = MOUSE_FILTER_IGNORE
	var mark := TextureRect.new()
	mark.texture = TICK
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = MOUSE_FILTER_IGNORE
	_tick.add_child(mark)
	_tick.anchor_top = 1.0
	_tick.anchor_bottom = 1.0
	_tick.offset_left = TICK_INSET
	_tick.offset_right = TICK_INSET + TICK_SIZE.x
	_tick.offset_top = -TICK_INSET - TICK_SIZE.y
	_tick.offset_bottom = -TICK_INSET
	_tick.visible = false
	_portrait.add_child(_tick)

	_dying = DyingPips.new(Vector2(PORTRAIT_SIZE.x, DYING_HEIGHT))
	_dying.position.y = 4.0
	_portrait.add_child(_dying)
	# There for everybody, to be drawn on only for the hurt, so all the names are on one line.
	_health = HealthPips.new(Vector2(PORTRAIT_SIZE.x, HEALTH_HEIGHT))
	_health.size_flags_horizontal = SIZE_SHRINK_CENTER
	_box.add_child(_health)

	_name_label = Label.new()
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_font_size_override(&"font_size", 14)
	_name_label.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_child(_name_label)
	show_name()
	show_look()
	show_condition()
	_fit_box()

	_on_toggled(false)
	toggled.connect(_on_toggled)
	focus_entered.connect(func() -> void: button_pressed = true)
	# Their colours may have been changed meanwhile.
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			show_look())


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.double_click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		activated.emit()
	elif event.is_action_pressed(&"ui_accept"):
		activated.emit()


## Shows what the character is called now.
func show_name() -> void:
	_name_label.text = character.display_name
	tooltip_text = character.display_name


## Shows what the character looks like now, in the colours they have on the open roster or, for
## hire, would have.
func show_look() -> void:
	_portrait.show_character(character, Campaign.roster)


## Shows how hurt the character is, if they are, and how near to dying.
func show_condition() -> void:
	_health.most = character.total(&"max_health")
	_health.health = character.health
	_health.modulate.a = 1.0 if character.is_hurt() else 0.0
	_dying.dying = character.dying
	_dying.visible = character.dying > 0


## Sizes the button round its box. Again whenever the box's size changes,
## since in _init() the name has no font yet, and so no size. (A Button's own
## sizing ignores a script's _get_minimum_size.)
func _fit_box() -> void:
	custom_minimum_size = _box.get_combined_minimum_size() + Vector2(MARGIN, MARGIN) * 2


func _on_toggled(on: bool) -> void:
	_name_label.add_theme_color_override(&"font_color", ACCENT_COLOR if on else TEXT_COLOR)


static func _style(background: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	return style
