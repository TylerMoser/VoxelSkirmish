## A keyboard drawn on the screen, to type into a [TextEntry] with the gamepad.
## The entry opens it, and every line the game asks for is typed into one, so no
## page or dialog has to know it is there ([method TextEntry.open_keyboard]).
##
## The entry keeps the focus throughout, so its caret and selection show as they
## do for a real keyboard, and a dialog's or a page's focus is never disturbed.
## It hands every gamepad event here ([method take]), and this keeps a place on
## the keys of its own, which the d-pad and the left stick move, going round at
## the edges and repeating while held. A types the letter there; X, Y, LB / RB,
## L3 and Menu do what the wide keys and the caret do from anywhere. B closes it,
## what was typed kept. Touching the keyboard or the mouse closes it too.
##
## A letter at the start of a word is offered as a capital, as names have;
## Shift changes the next one only. An entry taking only some characters
## ([member TextEntry.allowed]) has the others greyed out.
##
## A child of its entry, so it goes when the page or dialog does and runs while
## paused if they do; a [CanvasLayer], so it is drawn over all of them.
class_name OnScreenKeyboard
extends CanvasLayer

## Over the menus ([constant TabbedMenu.LAYER]).
const LAYER := 110
const ROWS: Array[String] = ["1234567890", "qwertyuiop", "asdfghjkl'", "zxcvbnm,.-"]
const COLUMNS := 10
## The wide keys under the letters: what each does, its words, how many columns
## it takes, and the button that does the same.
const WIDE := [
	[&"shift", "Shift", 2, &"L3"],
	[&"space", "Space", 4, &"Y"],
	[&"delete", "Delete", 2, &"X"],
	[&"done", "Done", 2, &"Menu"],
]
const KEY_SIZE := Vector2(52, 38)
const KEY_GAP := 4.0
const GLYPH_HEIGHT := 18.0
const FONT_SIZE := 19
const WIDE_FONT_SIZE := 15
## Between the panel and the edge of the window, and the entry.
const MARGIN := 10.0
## How long a button is held before it repeats, and how often it then does: as
## the tile cursor ([TileCursor]).
const FIRST_REPEAT := 0.3
const REPEAT := 0.085
## What repeats while it is held.
const REPEATED: Array[StringName] = [
	&"ui_left", &"ui_right", &"ui_up", &"ui_down",
	&"keyboard_delete", &"keyboard_caret_left", &"keyboard_caret_right",
]

## The one showing, or null: whoever draws prompts of their own puts them away
## meanwhile, since every button is this one's.
static var showing: OnScreenKeyboard

var _entry: TextEntry
var _panel: PanelContainer
var _keys: Control
var _hints: ControlHints
## Where on the keys the player is, in columns and rows; a wide key is wherever
## it is over.
var _cell := Vector2i(0, 1)
## Whether the next letter is a capital.
var _capital := false
## The letters' rows: [constant ROWS], with a colon in the apostrophe's place for an
## entry that takes one, as an address with a port does.
var _rows: Array[String] = ROWS.duplicate()
## The action being held, to repeat it, or empty; and whether the stick holds it.
var _held := &""
var _held_by_stick := false
var _repeat_in := 0.0

var _plain_box := MenuStyle.box(MenuStyle.BG_COLOR, MenuStyle.BORDER_COLOR, 1)
var _lit_box := MenuStyle.box(MenuStyle.HOVER_BG_COLOR, MenuStyle.ACCENT_COLOR, 2)


func _init(entry: TextEntry) -> void:
	layer = LAYER
	_entry = entry
	if entry.allowed.contains(":"):
		_rows[2] = _rows[2].replace("'", ":")
	_panel = PanelContainer.new()
	var style := MenuStyle.box(MenuDialog.PANEL_COLOR, MenuStyle.BORDER_COLOR, 1)
	style.set_content_margin_all(10)
	style.content_margin_bottom = 6
	_panel.add_theme_stylebox_override(&"panel", style)
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 6)
	_panel.add_child(column)

	_keys = Control.new()
	_keys.custom_minimum_size = _rect(0, COLUMNS, ROWS.size()).end
	_keys.draw.connect(_draw_keys)
	column.add_child(_keys)

	# In a strip of its own height, as ControlHints places itself by its anchors.
	var strip := Control.new()
	strip.custom_minimum_size.y = ControlHints.COMPACT_GLYPH_HEIGHT
	column.add_child(strip)
	_hints = ControlHints.new(false, true)
	_hints.anchor_left = 0.5
	_hints.anchor_right = 0.5
	_hints.anchor_top = 0.5
	_hints.anchor_bottom = 0.5
	_hints.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hints.grow_vertical = Control.GROW_DIRECTION_BOTH
	strip.add_child(_hints)


func _enter_tree() -> void:
	showing = self


func _exit_tree() -> void:
	if showing == self:
		showing = null


func _ready() -> void:
	_entry.text_changed.connect(_on_text_changed)
	_capital = _starts_word()
	_place()


func _process(delta: float) -> void:
	# The entry is only laid out some frames after it is made.
	_place()
	_hints.show_hints([
		[[&"dpad"], "Move"],
		[[&"A"], "Type" if _cell.y < ROWS.size() else _wide_at(_cell.x)[1]],
		[[&"LB", &"RB"], "Caret"],
		[[&"B"], "Close"],
	])
	_keys.queue_redraw()
	if _held.is_empty():
		return
	_repeat_in -= delta
	while _repeat_in <= 0.0:
		_repeat_in += REPEAT
		_do(_held)


## Answers a gamepad [param event] the entry was given.
func take(event: InputEvent) -> void:
	var by_stick := event is InputEventJoypadMotion
	for action in REPEATED:
		if not event.is_action(action):
			continue
		if not event.is_action_pressed(action):
			# A stick lying near its middle must not let go of a button.
			if _held == action and _held_by_stick == by_stick:
				_held = &""
		elif _held != action and (not by_stick or _held.is_empty()):
			# The stick, pushed between two ways, keeps to the one it began.
			_held = action
			_held_by_stick = by_stick
			_repeat_in = FIRST_REPEAT
			_do(action)
	# Last of all, since closing takes this out of the tree.
	if event.is_action_pressed(&"keyboard_space"):
		_press_wide(&"space")
	elif event.is_action_pressed(&"keyboard_shift"):
		_press_wide(&"shift")
	elif event.is_action_pressed(&"ui_accept"):
		if _cell.y < ROWS.size():
			_type(_letter(_rows[_cell.y][_cell.x]))
		else:
			_press_wide(_wide_at(_cell.x)[0])
	elif event.is_action_pressed(&"pause_menu"):
		_press_wide(&"done")
	elif event.is_action_pressed(&"cancel_action"):
		_entry.close_keyboard()


func _do(action: StringName) -> void:
	match action:
		&"ui_left":
			_cell.x = posmod(_span(_cell).x - 1, COLUMNS)
		&"ui_right":
			_cell.x = posmod(_span(_cell).y, COLUMNS)
		&"ui_up":
			_cell.y = posmod(_cell.y - 1, ROWS.size() + 1)
		&"ui_down":
			_cell.y = posmod(_cell.y + 1, ROWS.size() + 1)
		&"keyboard_delete":
			_press_wide(&"delete")
		&"keyboard_caret_left", &"keyboard_caret_right":
			_entry.step_caret(-1 if action == &"keyboard_caret_left" else 1)
			_capital = _starts_word()


func _press_wide(what: StringName) -> void:
	if not _can_press(what):
		return
	match what:
		&"shift":
			_capital = not _capital
		&"space":
			_type(" ")
		&"delete":
			_entry.erase_back()
		&"done":
			_entry.finish()


func _can_press(what: StringName) -> bool:
	match what:
		&"shift":
			return _letter("q") != _letter("q", not _capital)
		&"space":
			return not _letter(" ").is_empty()
		&"done":
			return _entry.can_finish()
	return true


func _type(letter: String) -> void:
	if not letter.is_empty():
		_entry.put(letter)


## Not only what is typed here: a page may tidy the line as it changes.
func _on_text_changed(_text: String) -> void:
	_capital = _starts_word()


## What the key [param key] types now, a capital or not; empty if the entry
## takes neither.
func _letter(key: String, capital := _capital) -> String:
	var cases := [key.to_upper(), key] if capital else [key, key.to_upper()]
	if _entry.allowed.is_empty():
		return cases[0]
	for letter: String in cases:
		if _entry.allowed.contains(letter):
			return letter
	return ""


## Whether what is typed next begins a word, a selection it would replace
## counting as gone.
func _starts_word() -> bool:
	var at := _entry.get_selection_from_column() if _entry.has_selection() else _entry.caret_column
	return at == 0 or _entry.text[at - 1] == " "


## The wide key over [param column], from [constant WIDE].
static func _wide_at(column: int) -> Array:
	for key: Array in WIDE:
		column -= key[2]
		if column < 0:
			return key
	return WIDE[-1]


## The columns the key at [param cell] takes: the first, and the one after it.
static func _span(cell: Vector2i) -> Vector2i:
	if cell.y < ROWS.size():
		return Vector2i(cell.x, cell.x + 1)
	var from := 0
	for key: Array in WIDE:
		if cell.x < from + key[2]:
			return Vector2i(from, from + key[2])
		from += key[2]
	return Vector2i(from, COLUMNS)


## Where a key over [param columns] columns from [param column] is drawn.
static func _rect(column: int, columns: int, row: int) -> Rect2:
	var pitch := KEY_SIZE + Vector2(KEY_GAP, KEY_GAP)
	return Rect2(Vector2(column, row) * pitch, Vector2(columns * pitch.x - KEY_GAP, KEY_SIZE.y))


func _draw_keys() -> void:
	for row in ROWS.size():
		for column in COLUMNS:
			var letter := _letter(_rows[row][column])
			_draw_key(Vector2i(column, row), 1, letter if not letter.is_empty() else _rows[row][column].to_upper(),
				not letter.is_empty(), FONT_SIZE)
	var from := 0
	for key: Array in WIDE:
		_draw_key(Vector2i(from, ROWS.size()), key[2], key[1], _can_press(key[0]), WIDE_FONT_SIZE,
			key[3], key[0] == &"shift" and _capital)
		from += key[2]


func _draw_key(
	cell: Vector2i, columns: int, text: String, usable: bool, font_size: int, glyph := &"", lit := false
) -> void:
	var rect := _rect(cell.x, columns, cell.y)
	var here := _cell.y == cell.y and _cell.x >= cell.x and _cell.x < cell.x + columns
	_keys.draw_style_box(_lit_box if here else _plain_box, rect)
	var color := MenuStyle.TEXT_COLOR
	if not usable:
		color = MenuStyle.DISABLED_COLOR
	elif here or lit:
		color = MenuStyle.ACCENT_COLOR
	var font := ThemeDB.fallback_font
	var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var left := rect.get_center().x - text_width * 0.5
	if not glyph.is_empty():
		# The button and the words together in the middle of the key.
		var glyph_width := ButtonGlyph.width_of(glyph, GLYPH_HEIGHT) + 6.0
		left -= glyph_width * 0.5
		ButtonGlyph.draw_glyph(_keys, glyph, Vector2(left, rect.get_center().y - GLYPH_HEIGHT * 0.5), GLYPH_HEIGHT)
		left += glyph_width
	var baseline := rect.get_center().y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	_keys.draw_string(font, Vector2(left, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)


## In the middle along the bottom of the window, or along the top when it would
## cover what is being typed there.
func _place() -> void:
	var window := _entry.get_viewport_rect().size
	var at := Vector2((window.x - _panel.size.x) * 0.5, window.y - _panel.size.y - MARGIN)
	if _entry.get_global_rect().end.y + MARGIN > at.y:
		at.y = MARGIN
	_panel.position = at.round()
