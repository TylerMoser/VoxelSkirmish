## "End Turn" bar that fills while Shift (View on the gamepad) is held, above the
## action bar, and above an attack being lined up there.
extends VBoxContainer

const GAP := 8.0

@export var turn_manager_path: NodePath = ^"../../TurnManager"
## Optional.
@export var overlay_path: NodePath = ^"../ShotOverlay"

var _bar: ProgressBar
var _overlay: ShotOverlay
var _bottom := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	_bottom = offset_bottom
	_overlay = get_node_or_null(overlay_path) as ShotOverlay

	var label := Label.new()
	label.text = "End Turn"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)

	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(160, 8)
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_bar.add_theme_stylebox_override(&"background", _bar_style(Color(0.1, 0.11, 0.15, 0.85)))
	_bar.add_theme_stylebox_override(&"fill", _bar_style(Color(1.0, 0.9, 0.55)))
	add_child(_bar)

	var turns := get_node_or_null(turn_manager_path) as TurnManager
	if turns == null:
		push_error("EndTurnPrompt: no TurnManager at '%s'." % turn_manager_path)
		return
	turns.end_turn_hold_changed.connect(_on_hold_changed)


func _on_hold_changed(progress: float) -> void:
	if progress > 0.0 and not visible:
		var attack := _overlay.attack_rect() if _overlay != null else Rect2()
		var rise := attack.size.y + GAP if attack.has_area() else 0.0
		offset_top += _bottom - rise - offset_bottom
		offset_bottom = _bottom - rise
	visible = progress > 0.0
	_bar.value = progress


static func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(2)
	return style
