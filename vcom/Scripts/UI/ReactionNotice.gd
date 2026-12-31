## Says that a reaction is being decided, and how long is left to decide it, large and
## in the middle of the top of the screen for as long as a reaction window is open: that
## the player has to choose, in gold, or that another player is choosing, in blue. The
## seconds left are counted down in figures and by a bar, red once there are few.
##
## [Reactions] puts one on the HUD of every combat map. Built in code.
class_name ReactionNotice
extends PanelContainer

## Seconds left from which they are in red.
const URGENT := 2.0
## Right at the top, and no taller than it has to be: the camera keeps everyone in a
## reaction view below it ([member CameraRig.frame_margin_top]), or all but.
const TOP := 8.0
const WIDTH := 400.0
const BAR_HEIGHT := 6.0
const BG_COLOR := Color(0.1, 0.11, 0.15, 0.94)
const TEXT_COLOR := Color(0.92, 0.93, 0.96)
const OURS_COLOR := Color(1.0, 0.82, 0.3)
const THEIRS_COLOR := Color(0.55, 0.75, 1.0)
const URGENT_COLOR := Color(1.0, 0.45, 0.4)

var _title: Label
var _words: Label
var _seconds: Label
var _bar: ProgressBar
var _fill := StyleBoxFlat.new()
var _style := StyleBoxFlat.new()
var _color := OURS_COLOR
## The seconds shown last, when it was the player's own to choose.
var _second := 0


func _init() -> void:
	name = &"ReactionNotice"
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	set_anchors_preset(PRESET_CENTER_TOP)
	grow_horizontal = GROW_DIRECTION_BOTH
	offset_top = TOP
	offset_bottom = TOP
	custom_minimum_size.x = WIDTH
	_style.bg_color = BG_COLOR
	_style.set_border_width_all(3)
	_style.set_corner_radius_all(6)
	_style.content_margin_left = 20
	_style.content_margin_right = 20
	_style.content_margin_top = 4
	_style.content_margin_bottom = 10
	add_theme_stylebox_override(&"panel", _style)

	var rows := VBoxContainer.new()
	rows.mouse_filter = MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override(&"separation", 4)
	add_child(rows)
	var across := HBoxContainer.new()
	across.mouse_filter = MOUSE_FILTER_IGNORE
	across.add_theme_constant_override(&"separation", 24)
	rows.add_child(across)
	var said := VBoxContainer.new()
	said.mouse_filter = MOUSE_FILTER_IGNORE
	said.size_flags_horizontal = SIZE_EXPAND_FILL
	said.size_flags_vertical = SIZE_SHRINK_CENTER
	said.add_theme_constant_override(&"separation", -4)
	across.add_child(said)
	_title = _label(22)
	said.add_child(_title)
	_words = _label(14)
	_words.add_theme_color_override(&"font_color", TEXT_COLOR)
	said.add_child(_words)
	_seconds = _label(36)
	_seconds.size_flags_vertical = SIZE_SHRINK_CENTER
	across.add_child(_seconds)

	_bar = ProgressBar.new()
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_bar.show_percentage = false
	_bar.step = 0.0
	_bar.custom_minimum_size.y = BAR_HEIGHT
	var empty := StyleBoxFlat.new()
	empty.bg_color = Color(1.0, 1.0, 1.0, 0.12)
	empty.set_corner_radius_all(3)
	_fill.set_corner_radius_all(3)
	_bar.add_theme_stylebox_override(&"background", empty)
	_bar.add_theme_stylebox_override(&"fill", _fill)
	rows.add_child(_bar)


## The player has [param left] of [param total] seconds left to choose, what being in
## [param title] and [param words].
func show_ours(left: float, total: float, title: String, words: String) -> void:
	# Heard as each second goes, but for the one it opens on.
	var second := ceili(left)
	if visible and second < _second and second > 0:
		Sounds.play(&"reaction_tick")
	_second = second
	_show(title, words, OURS_COLOR, left, total)


## The other player, [param who], has.
func show_theirs(who: String, left: float, total: float, words := "They may react to your move") -> void:
	_show("%s is choosing" % who, words, THEIRS_COLOR, left, total)


func _show(title: String, words: String, color: Color, left: float, total: float) -> void:
	if _title.text != title or _words.text != words:
		_title.text = title
		_words.text = words
		# Shrunk to the middle, for the words to push it out evenly again.
		offset_left = 0.0
		offset_right = 0.0
	var now := URGENT_COLOR if left <= URGENT else color
	if now != _color or not visible:
		_color = now
		_style.border_color = now
		_fill.bg_color = now
		_title.add_theme_color_override(&"font_color", color)
		_seconds.add_theme_color_override(&"font_color", now)
	# What someone else has chosen may take a moment more to be heard.
	_seconds.text = str(ceili(left)) if left > 0.0 else ""
	_bar.max_value = maxf(total, 0.001)
	_bar.value = left
	visible = true


func _label(font_size: int) -> Label:
	var label := Label.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	return label
