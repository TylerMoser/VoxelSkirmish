## Changes the colours of the models of the open roster, or of one character on it.
##
## Down the left is every colour there is to change, once each, in the groups its
## faction's palette has them in ([FactionPalette]): for the roster, each that any of the
## faction's unit types wears; for a character, those on their own. One shade is selected,
## or a group by its name, whose shades then all change together, as light and dark beside each
## other as they were ([method Livery.shifted]). In the middle the one selected is changed
## ([ColorEditor]) or put back, and on the right a figure wears it all ([FigurePreview]): for
## the roster, one unit type's after another.
##
## The roster's colours go over the models' own, and a character's over the roster's, so
## any they have not changed follow the roster. Each takes hold, and is saved, as it is
## changed ([method Campaign.recolor]).
class_name RecolorPage
extends HBoxContainer

## Everything is to go back to how it was, if the player is sure ([method reset_all]).
signal reset_all_requested

const LIST_WIDTH := 412
const EDITOR_WIDTH := 330
const GROUP_WIDTH := 132
const COMPARE_SIZE := Vector2(0, 46)
## The shade a group is changed by, where it has one called so; the middle one where not.
const MAIN := "main"


## A group's row in the list.
class Row:
	var title := ""
	## Its shades' places in the palette, and what each is called.
	var places := PackedInt32Array()
	var names: Array[String] = []
	## The one the rest go by as they change together.
	var main := 0
	var button: Button
	var swatches: Array[SwatchButton] = []


## Whose colours they are: null for the roster's.
var _who: Character
## Each unit type whose figure can be looked at, and its figure's colours.
var _types: Array[Character] = []
var _figures: Array[FigureColors] = []
var _shown := 0
var _rows: Array[Row] = []
var _group := ButtonGroup.new()
## The places selected, the one of them they go by, and what colour each was as it was
## selected, which they keep their distances from.
var _selected := PackedInt32Array()
var _main := 0
var _start: Dictionary[int, Color] = {}

var _title: Label
var _worn_by: Label
var _before: ColorRect
var _now: ColorRect
var _editor: ColorEditor
var _reset: Button
var _reset_all: Button
var _preview: FigurePreview
var _type: Label
var _previous: Button
var _next: Button
## Whether a trigger is pulled, which says so many times over.
var _stepping := false


func _init(who: Character = null) -> void:
	_who = who
	name = "Recolor Roster" if who == null else "Recolor Character"
	add_theme_constant_override(&"separation", 22)
	var types: Array[Character] = [who]
	if who == null:
		types = Campaign.roster.faction.recruits if Campaign.roster.faction != null else [] as Array[Character]
	for type in types:
		var figure := FigureColors.of(type.figure)
		if figure != null:
			_types.append(type)
			_figures.append(figure)
	_sort_out()
	add_child(_make_list())
	add_child(MenuStyle.rule(true))
	add_child(_make_editor())
	add_child(MenuStyle.rule(true))
	add_child(_make_preview())
	_lead_about()
	if not _rows.is_empty():
		_show_type(0)
		_rows[0].button.button_pressed = true


## The selected colour.
func focus_selection() -> bool:
	var button := _group.get_pressed_button()
	if button == null:
		return false
	button.grab_focus()
	return true


## Puts every colour back to what it is without the player's changes here.
func reset_all() -> void:
	_change({} as Dictionary[int, Color])
	_start_over()
	focus_selection()


## What A does, for the gamepad's prompts ([TabbedMenu]).
func gamepad_hint(focused: Control) -> Array:
	if focused is HSlider:
		return [[&"dpad_horizontal"], "Adjust"]
	if focused is BaseButton and (focused as BaseButton).button_group == _group:
		return [[&"A"], "Change"]
	return []


## What else the gamepad does here, whatever has the keyboard ([TabbedMenu]).
func more_hints() -> Array:
	var rows := [[[&"RS"], "Turn"]]
	if _types.size() > 1:
		rows.append([[&"LT", &"RT"], "Model"])
	return rows


# Before the menu, being inside it.
func _unhandled_input(event: InputEvent) -> void:
	for step: int in [1, -1]:
		var action := &"menu_next_subtab" if step == 1 else &"menu_previous_subtab"
		if event.is_action(action) and _types.size() > 1:
			get_viewport().set_input_as_handled()
			if event.is_action_pressed(action) and not _stepping:
				_step_type(step)
			_stepping = event.is_action_pressed(action)
			return
	# Out of the editor first, for whoever came into it with the keyboard or the pad, or is
	# typing. Not for whoever has only dragged a slider with the mouse.
	var focused := get_viewport().gui_get_focus_owner()
	if event.is_action_pressed(&"cancel_action") and focused != null and _editor.is_ancestor_of(focused) \
			and (focused is LineEdit or focused.has_focus(true)) and focus_selection():
		get_viewport().set_input_as_handled()


# --- What there is to change -------------------------------------------------


## Shares the colours the figures wear out into rows, each once.
func _sort_out() -> void:
	var worn := {}
	for figure in _figures:
		for place in figure.places:
			worn[place] = true
	var places := worn.keys()
	places.sort()
	var faction := Campaign.roster.faction
	var palette := faction.palette if faction != null and faction.palette != null else FactionPalette.new()
	var last := -1
	for place: int in places:
		if FactionPalette.row_of(place) != last:
			last = FactionPalette.row_of(place)
			_rows.append(Row.new())
			_rows[-1].title = palette.group_name(last)
		_rows[-1].places.append(place)
		_rows[-1].names.append(palette.shade_name(place))
	for row in _rows:
		var at := row.names.find(MAIN)
		@warning_ignore("integer_division")
		row.main = row.places[at if at >= 0 else row.places.size() / 2]


## What colour [param place] is without what has been changed here: the model's own or,
## for a character, the roster's over it.
func _base(place: int) -> Color:
	if _who != null and Campaign.roster.livery.has(place):
		return Campaign.roster.livery[place]
	for figure in _figures:
		if figure.places.has(place):
			return figure.colors[place]
	return Color.WHITE


func _own() -> Dictionary[int, Color]:
	return _who.livery if _who != null else Campaign.roster.livery


func _color_of(place: int) -> Color:
	return _own().get(place, _base(place))


func _change(livery: Dictionary[int, Color]) -> void:
	if Campaign.recolor(_who if _who != null else Campaign.roster, livery):
		_show_colors()


func _on_chosen(color: Color) -> void:
	var livery := _own().duplicate()
	for place in _selected:
		var to := color if place == _main else Livery.shifted(_start[place], _start[_main], color)
		# As it will be saved, and not at all if it is back to what it was.
		if Livery.is_same(to, _base(place)):
			livery.erase(place)
		else:
			livery[place] = Color.html(to.to_html(false))
	_change(livery)


func _on_reset() -> void:
	var livery := _own().duplicate()
	for place in _selected:
		livery.erase(place)
	_change(livery)
	_start_over()
	focus_selection()


# --- Showing it --------------------------------------------------------------


func _select(places: PackedInt32Array, main: int, title: String) -> void:
	_lead_back_to(_group.get_pressed_button())
	_selected = places
	_main = main
	_title.text = title
	var wearing := range(_types.size()).filter(
		func(at: int) -> bool: return Array(places).any(func(place: int) -> bool: return _figures[at].places.has(place)))
	_worn_by.text = "Worn by: %s" % ", ".join(wearing.map(func(at: int) -> String: return _types[at].display_name))
	# Nothing would be seen to change on one that has none of it.
	if not wearing.has(_shown) and not wearing.is_empty():
		_show_type(wearing[0])
	_reset.text = _reset_words(places.size() > 1)
	_start_over()


## Has what is selected change from the colours it has now.
func _start_over() -> void:
	_start.clear()
	for place in _selected:
		_start[place] = _color_of(place)
	_editor.show_color(_start[_main])
	_show_colors()


func _show_colors() -> void:
	var own := _own()
	for row in _rows:
		for at in row.places.size():
			row.swatches[at].color = _color_of(row.places[at])
			row.swatches[at].is_changed = own.has(row.places[at])
	_before.color = _base(_main)
	_now.color = _color_of(_main)
	_reset.disabled = not Array(_selected).any(func(place: int) -> bool: return own.has(place))
	_reset_all.disabled = own.is_empty()
	_preview.livery = Campaign.roster.livery_of(_who) if _who != null else own


func _show_type(at: int) -> void:
	_shown = at
	_type.text = _types[at].display_name
	_preview.show_figure(_figures[at].scene)


func _step_type(step: int) -> void:
	Sounds.play(&"menu_tab")
	_show_type(posmod(_shown + step, _types.size()))


func _reset_words(several: bool) -> String:
	if _who != null:
		return "Use Roster Colors" if several else "Use Roster Color"
	return "Reset These Colors" if several else "Reset This Color"


# --- Its parts ---------------------------------------------------------------


func _make_list() -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = LIST_WIDTH
	column.add_theme_constant_override(&"separation", 10)
	var whose := MenuStyle.label(
		"%s   -   everyone" % Campaign.roster.display_name if _who == null else _who.display_name, 17, MenuStyle.CAPTION_COLOR)
	whose.clip_text = true
	whose.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(whose)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", 2)
	scroll.add_child(list)
	for row in _rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 4)
		list.add_child(line)
		row.button = MenuStyle.list_button(row.title, _group)
		row.button.custom_minimum_size = Vector2(GROUP_WIDTH, SwatchButton.SIZE.y)
		row.button.size_flags_horizontal = SIZE_SHRINK_BEGIN
		row.button.add_theme_font_size_override(&"font_size", 16)
		var all := row.title if row.places.size() == 1 else "%s, all %d shades" % [row.title, row.places.size()]
		row.button.tooltip_text = all
		_listen(row.button, func() -> void: _select(row.places, row.main, all))
		line.add_child(row.button)
		for at in row.places.size():
			var swatch := SwatchButton.new(_group)
			var title := row.title if row.places.size() == 1 else "%s, %s" % [row.title, row.names[at]]
			swatch.tooltip_text = title
			var place := row.places[at]
			_listen(swatch, func() -> void: _select([place], place, title))
			row.swatches.append(swatch)
			line.add_child(swatch)
	return column


## Has [param button] do [param select] as it is selected, and go on to the editor
## as it is pressed with the keyboard or the gamepad.
func _listen(button: Button, select: Callable) -> void:
	button.toggled.connect(func(on: bool) -> void:
		if on:
			select.call())
	button.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_accept"):
			button.accept_event()
			_editor.focus_first())


func _make_editor() -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = EDITOR_WIDTH
	column.add_theme_constant_override(&"separation", 12)
	_title = MenuStyle.label("", 22)
	column.add_child(_title)
	_worn_by = MenuStyle.paragraph("", 15, MenuStyle.CAPTION_COLOR)
	# As tall with all four named, so nothing under it moves.
	_worn_by.custom_minimum_size.y = 44
	_worn_by.visible = _who == null
	column.add_child(_worn_by)

	var compare := HBoxContainer.new()
	compare.add_theme_constant_override(&"separation", 0)
	column.add_child(compare)
	_before = _add_compared(compare, "Default" if _who == null else "Roster")
	_now = _add_compared(compare, "Now")
	_editor = ColorEditor.new()
	_editor.changed.connect(_on_chosen)
	column.add_child(_editor)
	_reset = MenuStyle.button(_reset_words(false), Vector2(0, 40), 17)
	_reset.size_flags_horizontal = SIZE_EXPAND_FILL
	_reset.pressed.connect(_on_reset)
	column.add_child(_reset)

	var gap := Control.new()
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(gap)
	column.add_child(MenuStyle.paragraph(
		"Everyone on the roster wears these, but for what a character has been given of their own."
		if _who == null else "Theirs alone. Any color not changed here follows the roster's.", 15, MenuStyle.CAPTION_COLOR))
	_reset_all = MenuStyle.button("Reset All" if _who == null else "Use All Roster Colors", Vector2(0, 40), 17)
	_reset_all.size_flags_horizontal = SIZE_EXPAND_FILL
	_reset_all.pressed.connect(reset_all_requested.emit)
	column.add_child(_reset_all)
	return column


static func _add_compared(row: Control, caption: String) -> ColorRect:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 4)
	row.add_child(column)
	column.add_child(MenuStyle.label(caption, 14, MenuStyle.MUTED_COLOR))
	var shown := ColorRect.new()
	shown.custom_minimum_size = COMPARE_SIZE
	column.add_child(shown)
	return shown


func _make_preview() -> Control:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 10)
	_preview = FigurePreview.new()
	_preview.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(_preview)
	var row := HBoxContainer.new()
	column.add_child(row)
	_previous = MenuStyle.button("<", Vector2(52, 40), 20)
	_previous.tooltip_text = "Previous model"
	_previous.pressed.connect(_step_type.bind(-1))
	row.add_child(_previous)
	_type = MenuStyle.label("", 20)
	_type.size_flags_horizontal = SIZE_EXPAND_FILL
	_type.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_type)
	_next = MenuStyle.button(">", Vector2(52, 40), 20)
	_next.tooltip_text = "Next model"
	_next.pressed.connect(_step_type.bind(1))
	row.add_child(_next)
	for button: Button in [_previous, _next]:
		button.visible = _types.size() > 1
	return column


## Where the arrow keys go: about the list by rows, and from the editor, whose sliders
## keep left and right for themselves, up and down through it and out at either end.
func _lead_about() -> void:
	var first: Control = _editor.ends()[0]
	var last: Control = _editor.ends()[1]
	for at in _rows.size():
		var line := _line(_rows[at])
		for along in line.size():
			var button := line[along]
			var over := _line(_rows[maxi(at - 1, 0)])
			var under := _line(_rows[mini(at + 1, _rows.size() - 1)])
			button.focus_neighbor_left = button.get_path_to(line[maxi(along - 1, 0)])
			button.focus_neighbor_right = button.get_path_to(line[along + 1] if along + 1 < line.size() else first)
			button.focus_neighbor_bottom = button.get_path_to(under[mini(along, under.size() - 1)])
			if at > 0:
				button.focus_neighbor_top = button.get_path_to(over[mini(along, over.size() - 1)])
	_lead(last, SIDE_BOTTOM, _reset)
	_lead(_reset, SIDE_TOP, last)
	_lead(_reset, SIDE_BOTTOM, _reset_all)
	_lead(_reset_all, SIDE_TOP, _reset)
	_lead(_reset_all, SIDE_BOTTOM, _reset_all)
	_lead(_reset, SIDE_RIGHT, _preview)
	_lead(_reset_all, SIDE_RIGHT, _previous if _types.size() > 1 else _preview)
	_lead(_preview, SIDE_TOP, _preview)
	_lead(_preview, SIDE_BOTTOM, _previous if _types.size() > 1 else _reset_all)
	_lead(_previous, SIDE_LEFT, _reset_all)
	for button: Button in [_previous, _next]:
		_lead(button, SIDE_TOP, _preview)
		_lead(button, SIDE_BOTTOM, button)
	_lead(_previous, SIDE_RIGHT, _next)
	_lead(_next, SIDE_LEFT, _previous)
	_lead(_next, SIDE_RIGHT, _next)


static func _line(row: Row) -> Array[Button]:
	var line: Array[Button] = [row.button]
	line.append_array(row.swatches)
	return line


static func _lead(from: Control, side: Side, to: Control) -> void:
	from.set_focus_neighbor(side, from.get_path_to(to))


## Leads back from the editor to [param button], now the one selected.
func _lead_back_to(button: Button) -> void:
	_lead(_editor.ends()[0], SIDE_TOP, button)
	_lead(_reset, SIDE_LEFT, button)
	_lead(_reset_all, SIDE_LEFT, button)
