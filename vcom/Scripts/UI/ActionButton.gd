## Square action bar button: the action's icon, as in XCOM 2, its name and what it
## does being said over the bar ([ActionCaption]). Highlighted while its action is
## active, its icon in the accent too, brighter under the mouse, dimmed while the
## selected unit cannot use it. The key that chooses it is in its top-left corner
## ([member number]). An action the unit can take only so many more times shows how many in
## its top-right corner, or an attack in its bottom-right ([member uses]), and one that is
## told from another by the weapon it is made with has that in its bottom-right
## ([member mark]).
class_name ActionButton
extends PanelContainer

signal pressed

## Small enough that all eight actions clear the squad panel ([ActionBar]).
const BUTTON_SIZE := Vector2(52, 52)
## With more of them than that along the bar, with more yet, and with as many as there can be.
const SMALL_SIZE := Vector2(42, 42)
const SMALLER_SIZE := Vector2(40, 40)
const SMALLEST_SIZE := Vector2(37, 37)
const LEAST_SIZE := Vector2(34, 34)
const TINY_SIZE := Vector2(31, 31)
## Between the icon and the button's edge.
const ICON_MARGIN := 6
const SMALL_MARGIN := 4
## The weapon in the corner: how much of the button's width it is across, in a dark tab.
const MARK_SHARE := 0.5
const MARK_INSET := 1.0

const BG_COLOR := Color(0.1, 0.11, 0.15, 0.85)
const BORDER_COLOR := Color(0.3, 0.32, 0.4)
const HOVER_BG_COLOR := Color(0.18, 0.19, 0.25, 0.95)
const HOVER_BORDER_COLOR := Color(0.6, 0.62, 0.7)
const ICON_COLOR := Color(0.88, 0.9, 0.95)
## How much of the icon is left while the action cannot be taken.
const DIMMED := 0.28
const ACTIVE_BG_COLOR := Color(0.18, 0.19, 0.25, 0.95)
const ACTIVE_BORDER_COLOR := Color(1.0, 0.9, 0.55)
## The count of uses left: small, in a dark tab, as an inventory square's.
const BADGE_FONT_SIZE := 13
const BADGE_COLOR := Color(0.05, 0.05, 0.08, 0.9)
const BADGE_TEXT_COLOR := Color(0.85, 0.86, 0.9)
const BADGE_PADDING := Vector2(5, 1)
const BADGE_INSET := 3.0
## What is on the number keys, in the order the bar is numbered in ([constant ActionController.NUMBER_KEYS]).
const KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "Bksp", "\\"]
const NUMBER_FONT_SIZE := 11
const NUMBER_COLOR := Color(0.7, 0.72, 0.78)

var action: UnitAction

var active := false:
	set(value):
		active = value
		_update_style()

var available := true:
	set(value):
		available = value
		_update_style()

## How many more times the selected unit can take the action, shown in the
## corner ([method UnitAction.uses_left]); -1 shows nothing.
var uses := -1:
	set(value):
		if uses == value:
			return
		uses = value
		_badge.queue_redraw()

## What it shows: its action's icon, or that of the weapon the action is made with
## ([method UnitAction.button_icon]).
var icon: Texture2D:
	get:
		return _icon.texture
	set(value):
		_icon.texture = value

## The weapon the action is made with, small in the corner ([method UnitAction.button_mark]),
## or null.
var mark: Texture2D:
	set(value):
		if mark == value:
			return
		mark = value
		_badge.queue_redraw()

## How big it is drawn, smaller when it is one of many: one of the six sizes above.
var extent := BUTTON_SIZE:
	set(value):
		if extent == value:
			return
		extent = value
		custom_minimum_size = extent
		_style.set_content_margin_all(ICON_MARGIN if extent == BUTTON_SIZE else SMALL_MARGIN)
		_badge.queue_redraw()

## The number key that chooses it, shown in the corner; 0 for none, as with the gamepad in
## use.
var number := 0:
	set(value):
		if number == value:
			return
		number = value
		_badge.queue_redraw()

var _style: StyleBoxFlat
var _icon: TextureRect
var _badge: Control
var _hovered := false


func _init(for_action: UnitAction = null) -> void:
	action = for_action
	custom_minimum_size = BUTTON_SIZE
	mouse_default_cursor_shape = CURSOR_POINTING_HAND

	_style = StyleBoxFlat.new()
	_style.set_corner_radius_all(4)
	_style.set_content_margin_all(ICON_MARGIN)
	add_theme_stylebox_override(&"panel", _style)

	_icon = TextureRect.new()
	_icon.texture = action.icon if action != null else null
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_icon.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_icon)
	# After the icon, so the count is drawn over it.
	_badge = Control.new()
	_badge.mouse_filter = MOUSE_FILTER_IGNORE
	_badge.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_badge.draw.connect(_draw_badge)
	add_child(_badge)
	mouse_entered.connect(_on_hovered.bind(true))
	mouse_exited.connect(_on_hovered.bind(false))
	_update_style()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		accept_event()
		if available:
			pressed.emit()
		else:
			Sounds.play(&"action_unavailable")


## The number, the weapon and the count, in the button's own corners, outside the margin its children
## keep.
func _draw_badge() -> void:
	var font := get_theme_default_font()
	if number > 0 and number <= KEYS.size():
		var at := Vector2(BADGE_INSET + 2.0, BADGE_INSET + font.get_ascent(NUMBER_FONT_SIZE) - 2.0)
		_badge.draw_string(
			font, at - _badge.position, KEYS[number - 1], HORIZONTAL_ALIGNMENT_LEFT, -1.0, NUMBER_FONT_SIZE, NUMBER_COLOR)
	if mark != null:
		var across := Vector2.ONE * roundf(size.x * MARK_SHARE)
		var tab := Rect2(size - across - Vector2.ONE * MARK_INSET - _badge.position, across)
		_badge.draw_rect(tab, BADGE_COLOR)
		_badge.draw_texture_rect(mark, tab.grow(-1.0), false, _icon.modulate if available else ICON_COLOR)
	if uses < 0:
		return
	var text := str(uses)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, BADGE_FONT_SIZE)
	var box_size := Vector2(text_size.x, font.get_height(BADGE_FONT_SIZE)) + BADGE_PADDING * 2.0
	# Under a weapon's muzzle: its icon points to the top-right corner.
	var top := size.y - box_size.y - BADGE_INSET if action.is_attack else BADGE_INSET
	var box := Rect2(Vector2(size.x - box_size.x - BADGE_INSET, top) - _badge.position, box_size)
	_badge.draw_rect(box, BADGE_COLOR)
	var baseline := box.position + BADGE_PADDING + Vector2(0.0, font.get_ascent(BADGE_FONT_SIZE))
	_badge.draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, BADGE_FONT_SIZE, BADGE_TEXT_COLOR)


func _on_hovered(over: bool) -> void:
	_hovered = over
	if over and available and not InputDevice.gamepad:
		Sounds.play(&"menu_hover")
	_update_style()


func _update_style() -> void:
	var lit := _hovered and available
	_style.bg_color = ACTIVE_BG_COLOR if active else HOVER_BG_COLOR if lit else BG_COLOR
	_style.border_color = ACTIVE_BORDER_COLOR if active else HOVER_BORDER_COLOR if lit else BORDER_COLOR
	_icon.modulate = ACTIVE_BORDER_COLOR if active else Color.WHITE if lit else ICON_COLOR
	_style.set_border_width_all(2 if active else 1)
	# Only the icon: the button stays solid, or the map would show through it.
	_icon.modulate.a = 1.0 if available else DIMMED
	_badge.modulate.a = _icon.modulate.a
	_badge.queue_redraw()
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if available else CURSOR_ARROW
