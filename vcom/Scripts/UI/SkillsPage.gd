## The Roster's Skills page: a column for each of the character's skill trees
## ([constant Character.TREES]), the trees of their faction, their unit type, their Main
## Class and their Multi-Class, each headed by its name ("Freemen"), or by its plain
## title ("Main Class") and empty while the character has none. The first two
## are a single path each, and narrow, and the classes' three times as wide.
##
## The classes are chosen here ([ClassPicker]), in the column of a class the
## character has yet to choose, and with Change, beside the heading of one they
## have. That goes once they learn a skill of it, and so does what the Multi-Class
## column says until then of when it opens ([method Character.can_change_class]).
##
## Its sub-tab is titled with the character's unspent skill points, as
## "Skills (2)".
##
## A node open to be learned is learned by holding it down (see
## [SkillButton]), for a skill point, through [code]Campaign.learn()[/code]:
## not during a mission, and never for someone not on the roster (read only).
## One that can be taken again is held again, once for each ring round it.
##
## A [SkillTooltip] beside a node says what its skill is: the node the mouse
## is over, or the one the keyboard is on, whichever of the mouse and the
## keyboard was used last.
##
## Trees taller than the page scroll, under headings that stay put: with the
## mouse wheel or the scroll bar, and to follow the keyboard from node to node.
##
## Rebuilt for each character, since their trees may be shaped nothing like
## the last one's: each is drawn from its [SkillTree] by a [SkillTreeView].
## Learning only restyles the trees, so the selection and the keyboard stay
## where they were.
class_name SkillsPage
extends CharacterPage

const TITLE := "Skills"
## Each column's share of the page's width, by the [Character] property it
## shows (see [constant Character.TREES]); 1 for any not listed.
const SHARES := {&"faction_tree": 1, &"unit_tree": 1, &"main_class": 3, &"multi_class": 3}

const BORDER_COLOR := Color(0.3, 0.32, 0.4)
const TITLE_COLOR := Color(0.7, 0.72, 0.78)
const NOTE_COLOR := Color(0.55, 0.56, 0.62)
const NOTE_WIDTH := 300.0
const CHANGE_SIZE := Vector2(84, 30)
## Between a column's heading and the top of its tree.
const HEADING_GAP := 16
## Between a node and the tooltip beside it.
const TOOLTIP_GAP := 10.0

## The columns' headings in a row of their own, and under it the trees,
## scrolling.
var _headings: HBoxContainer
var _scroll: ScrollContainer
var _columns: HBoxContainer
var _tooltip: SkillTooltip
## The trees shown, left to right; a column with no tree has none here.
var _trees: Array[SkillTreeView] = []
## Everything the arrow keys move between, a list for each column, left to right.
var _controls: Array[Array] = []
## The button by the heading of each class that can still be changed, by its slot.
var _change := {}
## The class slot being chosen again though it has a class; empty for none.
var _changing := &""
## The node last given the keyboard, selected; null once the character changes.
var _selected: SkillButton
## The node the mouse is over, and the one with the keyboard now, if any.
var _hovered: SkillButton
var _focused: SkillButton
## Whether a key was pressed since the mouse last did anything: the tooltip
## is then the keyboard's node's, not the one the mouse was left over.
var _by_keyboard := false


func _init() -> void:
	super(TITLE)
	var body := VBoxContainer.new()
	body.set_anchors_preset(PRESET_FULL_RECT)
	body.add_theme_constant_override(&"separation", 0)
	add_child(body)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# The bar shows only once the trees run past the bottom, but its room is
	# kept clear beside them either way, so nothing shifts as it comes and
	# goes.
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	_scroll.follow_focus = true

	# The headings are kept as clear of the bar's room as the trees are, so
	# each stays over its tree.
	var over_trees := MarginContainer.new()
	over_trees.add_theme_constant_override(&"margin_right", ceili(_scroll.get_v_scroll_bar().get_minimum_size().x))
	_headings = HBoxContainer.new()
	_headings.add_theme_constant_override(&"separation", 0)
	over_trees.add_child(_headings)
	body.add_child(over_trees)
	body.add_child(_scroll)

	_columns = HBoxContainer.new()
	_columns.size_flags_horizontal = SIZE_EXPAND_FILL
	# As tall as the scroll at least, so the dividers run all the way down.
	_columns.size_flags_vertical = SIZE_EXPAND_FILL
	_columns.add_theme_constant_override(&"separation", 0)
	# Scrolling moves the node a tooltip is beside.
	_columns.item_rect_changed.connect(_show_tooltip)
	_scroll.add_child(_columns)

	# After the trees, so it is drawn over them, and not in the scroll, which
	# would cut it off at its edges.
	_tooltip = SkillTooltip.new()
	_tooltip.visible = false
	add_child(_tooltip)
	_refresh()


## Notes which of the mouse and the keyboard was used last, before either
## moves anything, and hands the tooltip to its node. The gamepad counts as
## the keyboard: it moves the same focus.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var by_keyboard := _by_keyboard
	if (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
		by_keyboard = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) >= InputDevice.STICK_THRESHOLD:
		by_keyboard = true
	elif event is InputEventMouse:
		by_keyboard = false
	if by_keyboard != _by_keyboard:
		_by_keyboard = by_keyboard
		_show_tooltip()


func show_character(who: Character) -> void:
	_changing = &""
	super(who)


## Builds the character's columns afresh, with nothing selected, scrolled to
## the top. Every tree is given the same row heights, each row as tall as its
## tallest node in any of them, so the trees' rows stay level across the page.
func _refresh() -> void:
	for row in [_headings, _columns]:
		for child in row.get_children():
			row.remove_child(child)
			child.queue_free()
	_trees.clear()
	_controls.clear()
	_change.clear()
	_selected = null
	_hovered = null
	_focused = null
	var sources: Array[SkillSource] = []
	var trees: Array[SkillTree] = []
	for entry in Character.TREES:
		var source: SkillSource = character.get(entry[1]) if character != null else null
		sources.append(source)
		if source != null and source.tree != null:
			trees.append(source.tree)
	var heights := SkillTreeView.row_heights(trees)
	for i in Character.TREES.size():
		if i > 0:
			_headings.add_child(_divider())
			_columns.add_child(_divider())
		var entry: Array = Character.TREES[i]
		_add_column(entry[0], entry[1], sources[i], heights)
	_scroll.scroll_vertical = 0
	_show_progress()


func focus_selection() -> bool:
	var target: Control = _selected
	if target == null and not _trees.is_empty():
		target = _trees[0].first()
	if target == null:
		var first := _controls.filter(func(column: Array) -> bool: return not column.is_empty())
		if first.is_empty():
			return false
		target = first[0][0]
	target.grab_focus()
	return true


## Shows what the character has learned of each tree, which nodes holding
## would learn now, and their unspent points in the sub-tab's title.
func _show_progress() -> void:
	var tabs := get_parent() as TabContainer
	if tabs != null:
		var title := TITLE if character == null else "%s (%d)" % [TITLE, character.skill_points]
		tabs.set_tab_title(tabs.get_tab_idx_from_control(self), title)
	# Built with no one to show before [code]Campaign[/code] exists: the pause
	# menu is made first.
	if character == null:
		_show_tooltip()
		return

	var locked := _is_locked()
	for view in _trees:
		view.show_learned(character.learned_of(view.source))
		for button: SkillButton in view.buttons.values():
			button.learnable = not locked and character.can_learn(view.source, button.tree_node)
	# A level just taken changes what its tooltip says.
	_show_tooltip()


## Whether nothing about the character can be changed here now.
func _is_locked() -> bool:
	return character == null or read_only or Campaign.in_mission


## Shows the tooltip beside the node it is for, or hides it with none: the
## node with the keyboard when a key was pressed last, else the one under the
## mouse. None for a node scrolled out of sight, as the wheel can scroll the
## one under the mouse.
func _show_tooltip() -> void:
	var target := _focused if _by_keyboard and _focused != null else _hovered
	if target == null or target.tree_node.skill == null or not _scroll.get_global_rect().intersects(target.get_global_rect()):
		_tooltip.visible = false
		return
	_tooltip.show_skill(target.tree_node.skill, target.taken)
	_tooltip.visible = true
	# To the node's right, or its left where that would run off the page, and
	# no lower than the page's bottom.
	var node := Rect2(target.global_position - global_position, target.size)
	var at := Vector2(node.end.x + TOOLTIP_GAP, node.position.y)
	if at.x + _tooltip.size.x > size.x:
		at.x = node.position.x - TOOLTIP_GAP - _tooltip.size.x
	at.y = clampf(at.y, 0.0, maxf(size.y - _tooltip.size.y, 0.0))
	_tooltip.position = at


## A column, for the [Character] property [param slot]: its heading in the
## headings' row, [param source]'s name or else [param title], and under it in the
## trees' row the source's tree, centred, its rows [param heights] tall, or nothing
## without one. For a class it may be the classes to choose from instead, or a line
## saying why there is nothing.
##
## The two rows are laid out apart, so the heading and the tree are each made
## as wide as the wider of the two: the rows then share their width out
## alike, and every heading stays over its tree.
func _add_column(title: String, slot: StringName, source: SkillSource, heights: PackedFloat32Array) -> void:
	var share: int = SHARES.get(slot, 1)
	var controls := []
	_controls.append(controls)
	var can_change := not _is_locked() and character.can_change_class(slot)
	var heading := MarginContainer.new()
	heading.size_flags_horizontal = SIZE_EXPAND_FILL
	heading.size_flags_stretch_ratio = share
	# The gap under it is part of it, so the dividers beside it run on down
	# into the trees'.
	heading.add_theme_constant_override(&"margin_bottom", HEADING_GAP)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override(&"separation", 12)
	# As tall with a button in it as without, so nothing moves as one comes and goes.
	line.custom_minimum_size.y = CHANGE_SIZE.y
	heading.add_child(line)
	line.add_child(MenuStyle.label(
		source.display_name if source != null and not source.display_name.is_empty() else title, 16, TITLE_COLOR))
	if can_change and source != null:
		var change := MenuStyle.button("Cancel" if _changing == slot else "Change", CHANGE_SIZE, 14)
		change.pressed.connect(_on_change_pressed.bind(slot))
		change.focus_entered.connect(_aim_arrows.bind(change))
		line.add_child(change)
		_change[slot] = change
		controls.append(change)
	_headings.add_child(heading)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = share
	_columns.add_child(column)
	var width := heading.get_combined_minimum_size().x
	if can_change and (source == null or _changing == slot):
		var picker := ClassPicker.new(character, slot)
		picker.chosen.connect(_on_class_chosen.bind(slot))
		for button in picker.buttons:
			button.focus_entered.connect(_aim_arrows.bind(button))
		controls.append_array(picker.buttons)
		column.add_child(picker)
		width = maxf(width, picker.custom_minimum_size.x)
	elif source != null and source.tree != null and not source.tree.nodes.is_empty():
		var view := SkillTreeView.new(source, heights)
		view.size_flags_horizontal = SIZE_SHRINK_CENTER
		for button: SkillButton in view.buttons.values():
			button.focus_entered.connect(_on_focused.bind(button))
			button.focus_exited.connect(_on_unfocused.bind(button))
			button.mouse_entered.connect(_on_hovered.bind(button, true))
			button.mouse_exited.connect(_on_hovered.bind(button, false))
			button.held.connect(_on_held.bind(button, view))
		controls.append_array(view.buttons.values())
		column.add_child(view)
		_trees.append(view)
		width = maxf(width, view.custom_minimum_size.x)
	else:
		var says := _why_empty(slot, source)
		if not says.is_empty():
			var note := MenuStyle.paragraph(says, 15, NOTE_COLOR)
			note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			note.custom_minimum_size.x = NOTE_WIDTH
			note.size_flags_horizontal = SIZE_SHRINK_CENTER
			column.add_child(note)
			width = maxf(width, NOTE_WIDTH)
	heading.custom_minimum_size.x = width
	column.custom_minimum_size.x = width


## What the column of the class in [param slot] says with no tree to show and no
## class to choose. Nothing where the player could do nothing about it, nor for a
## faction's or a unit type's.
func _why_empty(slot: StringName, source: SkillSource) -> String:
	if not Character.CLASS_SLOTS.has(slot):
		return ""
	if source != null:
		return "This class has no skills yet."
	if _is_locked():
		return ""
	if character.main_class == null:
		return "Opens once a skill of the Main Class is learned."
	return "Opens once a %s skill is learned." % character.main_class.display_name


## Shows the classes to change the one in [param slot] for, or puts them away.
func _on_change_pressed(slot: StringName) -> void:
	_changing = slot if _changing != slot else &""
	_refresh()
	_focus(_change[slot])


func _on_class_chosen(trained: CharacterClass, slot: StringName) -> void:
	# The one they have already is only kept.
	if character.get(slot) != trained and not Campaign.take_class(character, slot, trained):
		return
	_changing = &""
	_refresh()
	_focus(_change[slot])


## Gives [param control], just built, the keyboard. The arrow keys are pointed from
## it again a frame later, once it and all round it have been laid out.
func _focus(control: Control) -> void:
	control.grab_focus()
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(control) and control.has_focus():
		_aim_arrows(control)


## Selects [param button], in place of the last one, and points the arrow keys
## from it.
func _on_focused(button: SkillButton) -> void:
	if _selected != null:
		_selected.selected = false
	_selected = button
	button.selected = true
	_focused = button
	_aim_arrows(button)
	_show_tooltip()


## The keyboard has left [param button]: for another node, which has said so
## already, or for somewhere off the trees.
func _on_unfocused(button: SkillButton) -> void:
	if _focused == button:
		_focused = null
		_show_tooltip()


func _on_hovered(button: SkillButton, over: bool) -> void:
	if over:
		_hovered = button
	elif _hovered == button:
		_hovered = null
	_show_tooltip()


## Learning a class's first skill settles that class and may open the other, which
## takes new columns: the node and the scroll are then put back where they were.
func _on_held(button: SkillButton, view: SkillTreeView) -> void:
	var could_change := _open_slots()
	if character == null or not Campaign.learn(character, view.source, button.tree_node):
		return
	if _open_slots() == could_change:
		_show_progress()
		return
	var scrolled := _scroll.scroll_vertical
	_changing = &""
	_refresh()
	for tree in _trees:
		if tree.source == view.source:
			await _focus(tree.buttons[button.tree_node.id])
	_scroll.scroll_vertical = scrolled


## The class slots the character can still choose a class for.
func _open_slots() -> Array[StringName]:
	if character == null:
		return []
	return Character.CLASS_SLOTS.filter(character.can_change_class)


## Points the arrow keys from [param button], a node or a button about a class, at
## the nearest each way, now that it has the keyboard and the columns are laid out
## however they are shaped: up and down within its own column, left and right on
## into those beside it. With none to the left or right it stays put. With
## none above or below it, the key is left to leave the trees: up for the
## sub-tabs, down for whatever lies under the page (the squad page's Continue,
## the Hire tab's button), and nowhere when nothing does.
func _aim_arrows(button: Control) -> void:
	var everyone: Array = []
	var own: Array = []
	for column in _controls:
		everyone.append_array(column)
		if column.has(button):
			own = column
	for side in [[SIDE_TOP, Vector2.UP], [SIDE_BOTTOM, Vector2.DOWN]]:
		var next := _nearest(button, side[1], own)
		button.set_focus_neighbor(side[0], button.get_path_to(next) if next != null else NodePath())
	for side in [[SIDE_LEFT, Vector2.LEFT], [SIDE_RIGHT, Vector2.RIGHT]]:
		var next := _nearest(button, side[1], everyone)
		button.set_focus_neighbor(side[0], button.get_path_to(next if next != null else button))


## Of [param buttons], the nearest to [param from] in [param direction],
## straight that way before off to one side; null with none that way at all.
static func _nearest(from: Control, direction: Vector2, buttons: Array) -> Control:
	var origin := from.get_global_rect().get_center()
	var best: Control = null
	var best_score := INF
	for button: Control in buttons:
		var offset := button.get_global_rect().get_center() - origin
		var along := offset.dot(direction)
		if button == from or along <= 0.0:
			continue
		var score := along + absf(offset.cross(direction)) * 2.0
		if score < best_score:
			best = button
			best_score = score
	return best


func _divider() -> VSeparator:
	var divider := VSeparator.new()
	var line := StyleBoxLine.new()
	line.color = BORDER_COLOR
	line.vertical = true
	divider.add_theme_stylebox_override(&"separator", line)
	return divider
