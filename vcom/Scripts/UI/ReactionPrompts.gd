## The prompts for a reaction window: beside each squad member who could fire,
## the key that fires them and the odds of their shot, and along the bottom a
## reminder that 0 lets the enemy carry on. With the gamepad only the prompt
## picked out has a button, A, and the reminder is B to carry on and LB / RB to
## pick another.
##
## Screen space and redrawn every frame from the units' positions, like
## [ShotOverlay], so the prompts keep up with the units and the camera. Someone
## off the screen, as one shooting from a long way off may be, has theirs at the
## edge nearest them, and those of two side by side in a wide view are a row apart.
class_name ReactionPrompts
extends Control

## One squad member's prompt: the key that fires them, and their odds.
class Prompt:
	var unit: Unit
	var key: String
	var chance: int
	## Picked out for the gamepad's A.
	var focused := false

	func _init(prompt_unit: Unit, prompt_key: String, prompt_chance: int) -> void:
		unit = prompt_unit
		key = prompt_key
		chance = prompt_chance


const KEY_SIZE := Vector2(26, 26)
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
## Room for a prompt, whatever its odds, and the pixels it stays from each edge of the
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

const KEY_BG_COLOR := Color(0.1, 0.11, 0.15, 0.92)
const KEY_BORDER_COLOR := Color(1.0, 0.9, 0.55)
const TEXT_COLOR := Color(1.0, 1.0, 1.0)
## Text lands straight on the map, which is as bright as it is, so it is
## outlined like the hit and miss calls.
const OUTLINE_COLOR := Color(0.04, 0.04, 0.07)
const OUTLINE_WIDTH := 4

var _prompts: Array[Prompt] = []
var _key_style: StyleBoxFlat


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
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


## Shows [param prompts] in place of whatever was showing.
func show_prompts(prompts: Array[Prompt]) -> void:
	_prompts = prompts
	visible = true
	set_process(true)
	queue_redraw()


func clear() -> void:
	_prompts = []
	visible = false
	set_process(false)


## The prompts showing, in the order they were given.
func prompts() -> Array[Prompt]:
	return _prompts


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return

	var taken: Array[Rect2] = []
	for prompt in _prompts:
		if not is_instance_valid(prompt.unit):
			continue
		var anchor := prompt.unit.global_position + Vector3.UP * ANCHOR_HEIGHT
		if camera.is_position_behind(anchor):
			continue
		var beside := camera.unproject_position(anchor) + Vector2(OFFSET_X, -KEY_SIZE.y * 0.5)
		var at := _place(beside, taken)
		var odds := "%d%%" % prompt.chance
		var color := TargetPanel.chance_color(prompt.chance)
		if not InputDevice.gamepad:
			_draw_labelled_key(at, prompt.key, odds, color)
		elif prompt.focused:
			_draw_labelled_glyphs(at, [&"A"], odds, color)
		else:
			# Lined up with the one picked out, with no button of its own.
			_draw_labelled_glyphs(at, [], odds, color)

	if not InputDevice.gamepad:
		var font := get_theme_default_font()
		var width := KEY_SIZE.x + GAP + font.get_string_size(
			HINT_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE
		).x
		_draw_labelled_key(
			Vector2((size.x - width) * 0.5, size.y - HINT_BOTTOM), HINT_KEY, HINT_TEXT, TEXT_COLOR
		)
		return
	var hints := [[[&"B"], HINT_TEXT], [[&"LB", &"RB"], PICK_TEXT]]
	var total := 0.0
	for hint: Array in hints:
		total += _glyphs_width(hint[0]) + GAP + _text_width(hint[1]) + HINT_SPACING
	var x := (size.x - total + HINT_SPACING) * 0.5
	for hint: Array in hints:
		x += _draw_labelled_glyphs(Vector2(x, size.y - HINT_BOTTOM), hint[0], hint[1], TEXT_COLOR) + HINT_SPACING


## Where a prompt wanted at [param at] goes: there, or as near it as it can be seen, if
## that is off the screen or behind something along its edges, and clear of all of
## [param taken], where the others are, which it joins.
func _place(at: Vector2, taken: Array[Rect2]) -> Vector2:
	var placed := at.clamp(Vector2(LEFT, TOP), size - PROMPT_SIZE - Vector2(RIGHT, BOTTOM))
	var row := (PROMPT_SIZE.y + GAP) * (-1.0 if placed.y > size.y * 0.5 else 1.0)
	while taken.any(func(other: Rect2) -> bool: return other.intersects(Rect2(placed, PROMPT_SIZE))):
		placed.y += row
	taken.append(Rect2(placed, PROMPT_SIZE))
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


func _text_width(text: String) -> float:
	return get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x


## A key cap with its top-left corner at [param corner], showing
## [param key], and [param text] in [param color] beside it.
func _draw_labelled_key(corner: Vector2, key: String, text: String, color: Color) -> void:
	var font := get_theme_default_font()
	# Text is drawn from its baseline. Centring the text, ascent above the
	# baseline and descent below it, in the key puts the baseline here.
	var ascent := font.get_ascent(FONT_SIZE)
	var descent := font.get_descent(FONT_SIZE)
	var baseline := corner.y + (KEY_SIZE.y + ascent - descent) * 0.5

	draw_style_box(_key_style, Rect2(corner, KEY_SIZE))
	var key_width := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
	draw_string(
		font,
		Vector2(corner.x + (KEY_SIZE.x - key_width) * 0.5, baseline),
		key,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		FONT_SIZE,
		TEXT_COLOR,
	)

	var text_at := Vector2(corner.x + KEY_SIZE.x + GAP, baseline)
	draw_string_outline(
		font, text_at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, OUTLINE_WIDTH, OUTLINE_COLOR
	)
	draw_string(font, text_at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, color)
