## What a player in a battle with another needs to know that is not on the map, in a
## strip along the top: how long is left of the turn, once that is not long, but while
## a reaction is being decided, which has a [ReactionNotice] there and stops the
## turn's clock; that someone's line has dropped, and how long they are waited for; and, at the end, that it came of
## the other player giving up or being gone too long, not of the fighting. Nothing
## while there is nothing to say.
##
## The [TurnManager] puts one on the HUD of such a battle. Built in code.
class_name MatchStatus
extends PanelContainer

## Seconds left of a turn from which they are counted down.
const COUNTED := 30.0
## Seconds from which the count is in red.
const URGENT := 10.0
## Under the [TurnBanner], which it may be up at the same time as.
const TOP := 136.0
const TEXT_COLOR := Color(0.92, 0.93, 0.96)
const URGENT_COLOR := Color(1.0, 0.45, 0.4)
const WARNING_COLOR := Color(1.0, 0.82, 0.3)

var _match: MatchClient
var _reactions: Reactions
var _label: Label
## The whole seconds left of the player's own turn as last looked, or -1 outside it.
var _second := -1


func _init(from_match: MatchClient, reactions: Reactions) -> void:
	name = &"MatchStatus"
	_match = from_match
	_reactions = reactions
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_CENTER_TOP)
	grow_horizontal = GROW_DIRECTION_BOTH
	offset_top = TOP
	offset_bottom = TOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.11, 0.15, 0.88)
	style.set_corner_radius_all(4)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	add_theme_stylebox_override(&"panel", style)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", 18)
	add_child(_label)
	hide()


func _process(_delta: float) -> void:
	_tick()
	var said := _what_to_say()
	visible = not said.is_empty()
	if not visible:
		return
	if _label.text != said[0]:
		_label.text = said[0]
		# Not reset_size(), which keeps the left edge where it is: this shrinks to the
		# middle, and the words push it out evenly again.
		offset_left = 0.0
		offset_right = 0.0
	_label.add_theme_color_override(&"font_color", said[1])


## Has the end of the player's own turn heard coming: once as it starts being counted
## down on screen, then every second of the last [constant URGENT].
func _tick() -> void:
	var ours: bool = (
		_match.stage == MatchClient.Stage.BATTLE and _match.start.turn_seconds > 0.0 and _match.clock_side == _match.side
		and not (_reactions != null and _reactions.is_open())
	)
	var second := ceili(_match.clock_left) if ours else -1
	if second > 0 and second < _second:
		if _second > COUNTED and second <= COUNTED:
			Sounds.play(&"timer_warning")
		elif second <= URGENT:
			Sounds.play(&"timer_tick")
	_second = second


## The words and their colour, or nothing.
func _what_to_say() -> Array:
	if _match.stage == MatchClient.Stage.OVER and _match.result.is_empty():
		return ["%s could not be reached again" % _name_of(1 - _match.side), WARNING_COLOR]
	if (_match.result.get("gave_up", []) as Array).has(1 - _match.side):
		return ["%s has left the battle" % _name_of(1 - _match.side), WARNING_COLOR]
	if _match.stage != MatchClient.Stage.BATTLE:
		return []
	if _match.is_cut_off:
		return ["Connection lost. Reconnecting...  %s" % written(_match.waiting_left), WARNING_COLOR]
	if _match.waiting_for >= 0:
		return [
			"Waiting for %s to reconnect...  %s" % [_name_of(_match.waiting_for), written(_match.waiting_left)],
			WARNING_COLOR,
		]
	var counting: bool = (
		_match.start.turn_seconds > 0.0 and _match.clock_left <= COUNTED and _match.clock_side >= 0
		and not (_reactions != null and _reactions.is_open())
	)
	if not counting:
		return []
	var whose := "Your turn" if _match.clock_side == _match.side else "%s's turn" % _name_of(_match.clock_side)
	return [
		"%s ends in %s" % [whose, written(_match.clock_left)],
		URGENT_COLOR if _match.clock_left <= URGENT else TEXT_COLOR,
	]


func _name_of(side: int) -> String:
	return _match.start.sides[side].name


## [param seconds] as minutes and seconds.
static func written(seconds: float) -> String:
	var whole := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [whole / 60, whole % 60]
