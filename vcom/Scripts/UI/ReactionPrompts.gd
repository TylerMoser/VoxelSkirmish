## The prompts for a reaction window: beside each squad member who could react,
## the key that has them do it and the odds of their shot or their strike, or what raising a
## shield would do for them ([ShieldReactions]), and along the bottom a reminder that 0 lets the enemy
## carry on. Someone with two things they could do has a prompt for each, one under the other: the
## second is on a key of its own ([method key_of]). A click on any of them does what its key
## does ([signal picked], [signal passed]). With the gamepad only the prompt
## picked out has a button, A, and the reminder is B to carry on and LB / RB to
## pick another.
##
## Screen space and redrawn every frame from the units' positions, like
## [ShotOverlay], so the prompts keep up with the units and the camera. Someone
## off the screen, as one shooting from a long way off may be, has theirs at the
## edge nearest them, and those of two side by side in a wide view are a row apart.
class_name ReactionPrompts
extends Control

## The prompt of [param unit] was clicked: have them react, in the way that is [param option].
signal picked(unit: Unit, option: int)
## The reminder was clicked: let the enemy carry on.
signal passed

## One squad member's prompt: the key that has them react, and the odds of their shot or strike, or
## what else there is to say of it, in [member text].
class Prompt:
	var unit: Unit
	## Which of the things that member may do now it is, 0 for the first or the only one.
	var option := 0
	var key: String
	var odds: HitChance.Estimate
	## What is said in place of odds, and before and after them.
	var text := ""
	var before := ""
	var after := ""
	## Picked out for the gamepad's A.
	var focused := false

	func _init(
		prompt_unit: Unit, prompt_option: int, prompt_key: String, prompt_odds: HitChance.Estimate = null
	) -> void:
		unit = prompt_unit
		option = prompt_option
		key = prompt_key
		odds = prompt_odds

	## The chance of each round of the shot, one but for a machine gun's.
	func words() -> String:
		if odds == null:
			return text
		var chances := " / ".join(Array(odds.odds).map(func(each: int) -> String: return str(each))) + "%"
		return " ".join([before, chances, after].filter(func(part: String) -> bool: return not part.is_empty()))


## The keys that have squad members react, in squad panel order, a key for each a squad can have, and those
## for the second thing one of them may do. The number keys and those after them: nothing on the action bar is
## there to be chosen with them meanwhile. 0, among them, is what lets the enemy carry on.
const KEYS: Array[StringName] = [
	&"reaction_1", &"reaction_2", &"reaction_3", &"reaction_4", &"reaction_5", &"reaction_6",
]
const SECOND_KEYS: Array[StringName] = [
	&"action_7", &"action_8", &"action_9", &"action_11", &"action_12", &"action_13",
]

## The least a key is drawn: one with a longer name, as Bksp, is as wide as that takes.
const KEY_SIZE := Vector2(26, 26)
const KEY_PADDING := 6.0
const FONT_SIZE := 16
## Where a prompt sits: this far up the unit, and this many pixels to its
## right on screen, clear of the unit itself.
const ANCHOR_HEIGHT := 1.0
const OFFSET_X := 18.0
## Pixels between a key and the text beside it.
const GAP := 6.0
## Pixels from the bottom of the screen to the continue reminder, which puts
## it just above the action bar.
const HINT_BOTTOM := 112.0
## The least room for a prompt, whatever its odds, and the pixels it stays from each edge of the
## screen ([method _place]): clear of the floor selector on the left, the notice counting
## the window down at the top and the squad panel at the bottom, which would cover it.
const PROMPT_SIZE := Vector2(80, 26)
const LEFT := 112.0
const TOP := 84.0
const RIGHT := 12.0
const BOTTOM := 144.0
const HINT_KEY := "0"
const HINT_TEXT := "Continue"
## The gamepad's second reminder, for LB / RB.
const PICK_TEXT := "Choose who fires"
## Between the gamepad's reminders.
const HINT_SPACING := 24.0
## How far off a prompt a click still counts as on it.
const REACH := 5.0

const KEY_BG_COLOR := Color(0.1, 0.11, 0.15, 0.92)
## Under the mouse.
const KEY_LIT_COLOR := Color(0.36, 0.33, 0.2, 0.95)
const KEY_BORDER_COLOR := Color(1.0, 0.9, 0.55)
const TEXT_COLOR := Color(1.0, 1.0, 1.0)
## Text lands straight on the map, which is as bright as it is, so it is
## outlined like the hit and miss calls.
const OUTLINE_COLOR := Color(0.04, 0.04, 0.07)
const OUTLINE_WIDTH := 4

var _prompts: Array[Prompt] = []
## What the reminders say: of letting it go by, and of picking another, if there is one.
var _let_go := HINT_TEXT
var _pick := PICK_TEXT
var _key_style: StyleBoxFlat
## What there is to click, as it was last drawn: [code][rectangle, prompt][/code] each, the
## prompt null for the reminder. Nothing with the gamepad.
var _spots: Array[Array] = []


## What the key is called that has the squad member at [param place] on the squad panel do the
## [param option]th of the things they may, or nothing if there is none for them.
static func key_of(place: int, option: int) -> String:
	if place < 0 or place >= KEYS.size():
		return ""
	var action := (KEYS if option == 0 else SECOND_KEYS)[place]
	# Each is on the key of the action bar's action of its number.
	return ActionButton.KEYS[String(action).get_slice("_", 1).to_int() - 1]


## Whose key [param event] presses, and for which of the things they may do, as
## [code](place on the squad panel, option)[/code]; or (-1, -1).
static func pressed(event: InputEvent) -> Vector2i:
	for place in KEYS.size():
		if event.is_action_pressed(KEYS[place]):
			return Vector2i(place, 0)
		if event.is_action_pressed(SECOND_KEYS[place]):
			return Vector2i(place, 1)
	return Vector2i(-1, -1)


func _init() -> void:
	# Only the prompts are there to the mouse ([method _has_point]), and only their clicks
	# are taken: the wheel and the rest go on to the camera.
	mouse_filter = MOUSE_FILTER_PASS
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	visible = false
	set_process(false)

	_key_style = StyleBoxFlat.new()
	_key_style.bg_color = KEY_BG_COLOR
	_key_style.border_color = KEY_BORDER_COLOR
	_key_style.set_border_width_all(2)
	_key_style.set_corner_radius_all(4)


# The camera moves under still units, so redraw every frame.
func _process(_delta: float) -> void:
	queue_redraw()


## Shows [param prompts] in place of whatever was showing. [param let_go] is what 0 does,
## and [param pick] what LB / RB do, left out if empty.
func show_prompts(prompts: Array[Prompt], let_go := HINT_TEXT, pick := PICK_TEXT) -> void:
	_prompts = prompts
	_let_go = let_go
	_pick = pick
	visible = true
	set_process(true)
	queue_redraw()


func clear() -> void:
	_prompts = []
	_spots.clear()
	visible = false
	set_process(false)


## The prompts showing, in the order they were given.
func prompts() -> Array[Prompt]:
	return _prompts


func _has_point(point: Vector2) -> bool:
	return _spots.any(func(spot: Array) -> bool: return (spot[0] as Rect2).has_point(point))


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT or not click.pressed:
		return
	for spot: Array in _spots:
		if not (spot[0] as Rect2).has_point(click.position):
			continue
		accept_event()
		var prompt: Prompt = spot[1]
		if prompt == null:
			passed.emit()
		elif is_instance_valid(prompt.unit):
			picked.emit(prompt.unit, prompt.option)
		return


func _draw() -> void:
	_spots.clear()
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return

	var taken: Array[Rect2] = []
	for prompt in _prompts:
		if not is_instance_valid(prompt.unit):
			continue
		var anchor := prompt.unit.global_position + Vector3.UP * ANCHOR_HEIGHT
		var beside := camera.unproject_position(anchor) + Vector2(OFFSET_X, -KEY_SIZE.y * 0.5)
		if camera.is_position_behind(anchor):
			# Out of a close view, they can still be chosen.
			beside = size * 0.5
		var odds := prompt.words()
		var room := Vector2(maxf(PROMPT_SIZE.x, _key_width(prompt.key) + GAP + _text_width(odds)), PROMPT_SIZE.y)
		var at := _place(beside, room, taken)
		var color := TargetPanel.chance_color(prompt.odds.chance) if prompt.odds != null else TEXT_COLOR
		if not InputDevice.gamepad:
			_draw_labelled_key(at, prompt.key, odds, color, prompt)
		elif prompt.focused:
			_draw_labelled_glyphs(at, [&"A"], odds, color)
		else:
			# Lined up with the one picked out, with no button of its own.
			_draw_labelled_glyphs(at, [], odds, color)

	if not InputDevice.gamepad:
		var font := get_theme_default_font()
		var width := KEY_SIZE.x + GAP + font.get_string_size(
			_let_go, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE
		).x
		_draw_labelled_key(
			Vector2((size.x - width) * 0.5, size.y - HINT_BOTTOM), HINT_KEY, _let_go, TEXT_COLOR, null
		)
		return
	var hints := [[[&"B"], _let_go]]
	if not _pick.is_empty():
		hints.append([[&"LB", &"RB"], _pick])
	var total := 0.0
	for hint: Array in hints:
		total += _glyphs_width(hint[0]) + GAP + _text_width(hint[1]) + HINT_SPACING
	var x := (size.x - total + HINT_SPACING) * 0.5
	for hint: Array in hints:
		x += _draw_labelled_glyphs(Vector2(x, size.y - HINT_BOTTOM), hint[0], hint[1], TEXT_COLOR) + HINT_SPACING


## Where a prompt of [param room] wanted at [param at] goes: there, or as near it as it can be seen, if
## that is off the screen or behind something along its edges, and clear of all of
## [param taken], where the others are, which it joins.
func _place(at: Vector2, room: Vector2, taken: Array[Rect2]) -> Vector2:
	var placed := at.clamp(Vector2(LEFT, TOP), size - room - Vector2(RIGHT, BOTTOM))
	var row := (room.y + GAP) * (-1.0 if placed.y > size.y * 0.5 else 1.0)
	while taken.any(func(other: Rect2) -> bool: return other.intersects(Rect2(placed, room))):
		placed.y += row
	taken.append(Rect2(placed, room))
	return placed


## The gamepad's [param glyphs] ([ButtonGlyph]) side by side, their top-left
## corner at [param corner], level with a key cap, and [param text] in
## [param color] after them. With none, the text goes where it would after A.
## Returns how wide it all was.
func _draw_labelled_glyphs(corner: Vector2, glyphs: Array, text: String, color: Color) -> float:
	var x := corner.x
	var top := corner.y + (KEY_SIZE.y - ButtonGlyph.HEIGHT) * 0.5
	if glyphs.is_empty():
		x += ButtonGlyph.width_of(&"A")
	for glyph: StringName in glyphs:
		x += ButtonGlyph.draw_glyph(self, glyph, Vector2(x, top)) + 2.0
	var font := get_theme_default_font()
	var baseline := corner.y + (KEY_SIZE.y + font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5
	var text_at := Vector2(x + GAP, baseline)
	draw_string_outline(
		font, text_at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, OUTLINE_WIDTH, OUTLINE_COLOR
	)
	draw_string(font, text_at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, color)
	return text_at.x + _text_width(text) - corner.x


func _glyphs_width(glyphs: Array) -> float:
	var width := 0.0
	for glyph: StringName in glyphs:
		width += ButtonGlyph.width_of(glyph) + 2.0
	return width


func _key_width(key: String) -> float:
	return maxf(KEY_SIZE.x, _text_width(key) + KEY_PADDING * 2.0)


func _text_width(text: String) -> float:
	return get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x


## A key cap with its top-left corner at [param corner], showing
## [param key], and [param text] in [param color] beside it: [param prompt]'s, to be
## clicked, or with null the reminder.
func _draw_labelled_key(corner: Vector2, key: String, text: String, color: Color, prompt: Prompt) -> void:
	var cap := Vector2(_key_width(key), KEY_SIZE.y)
	var whole := Vector2(cap.x + GAP + _text_width(text), cap.y)
	var spot := Rect2(corner, whole).grow(REACH)
	_spots.append([spot, prompt])
	_key_style.bg_color = KEY_LIT_COLOR if spot.has_point(get_local_mouse_position()) else KEY_BG_COLOR
	var font := get_theme_default_font()
	# Text is drawn from its baseline. Centring the text, ascent above the
	# baseline and descent below it, in the key puts the baseline here.
	var ascent := font.get_ascent(FONT_SIZE)
	var descent := font.get_descent(FONT_SIZE)
	var baseline := corner.y + (KEY_SIZE.y + ascent - descent) * 0.5

	draw_style_box(_key_style, Rect2(corner, cap))
	var key_width := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
	draw_string(
		font,
		Vector2(corner.x + (cap.x - key_width) * 0.5, baseline),
		key,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		FONT_SIZE,
		TEXT_COLOR,
	)

	var text_at := Vector2(corner.x + cap.x + GAP, baseline)
	draw_string_outline(
		font, text_at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, OUTLINE_WIDTH, OUTLINE_COLOR
	)
	draw_string(font, text_at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, color)
