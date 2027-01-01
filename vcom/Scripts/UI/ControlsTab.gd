## The pause menu's Controls tab: everything the player can press in a battle and what
## it does, as two sub-tabs, one for the keyboard and mouse and one for a controller.
## It opens on the one for whichever is in use ([InputDevice]); after that the player
## can look at either.
##
## The keys are read from the input map ([KeyCap]), so they are always the ones that
## work. A new control needs a row here, as it does in the README.
class_name ControlsTab
extends SubTabs

const KEYBOARD_ICON := preload("res://UI/Icons/keyboard.png")
const CONTROLLER_ICON := preload("res://UI/Icons/controller.png")
const ICON_WIDTH := 22

const HEADING_COLOR := Color(1.0, 0.9, 0.55)
const WORDS_COLOR := Color(0.85, 0.86, 0.9)
## The room every row's buttons are given, so the words beside them line up: keys', and
## a controller's, which are narrower.
const KEYS_WIDTH := 172.0
const GLYPHS_WIDTH := 100.0
const COLUMN_GAP := 40
const SECTION_GAP := 16
const ROW_GAP := 6

## Each sub-tab as columns of sections, a section a heading and its rows, and a row
## what is pressed and what it does. On the keyboard's, a [StringName] is an input
## action, shown as its keys, and a [String] a cap reading just that; on the
## controller's each is a [ButtonGlyph].
const KEYBOARD := [
	[
		["Camera", [
			[[&"camera_pan_forward", &"camera_pan_left", &"camera_pan_back", &"camera_pan_right"],
				"Pan. Or push the mouse to a screen edge, or drag with its middle button"],
			[[&"camera_rotate_left", &"camera_rotate_right"], "Turn"],
			[["Mouse Wheel"], "Zoom"],
			[[&"floor_up", &"floor_down"], "Up or down a floor, to see inside buildings"],
			[[&"toggle_grid"], "Tile grid on or off"],
		]],
		["Squad", [
			[[&"select_next_unit", &"select_previous_unit"], "Next or previous squad member"],
			[["Left Click"], "Select a squad member, on the map or on their card"],
			[[&"unit_info"], "Additional Info on whoever the mouse is over"],
			[[&"end_turn"], "Hold: end the turn. Or hold End Turn, in the corner"],
			[[&"pause_menu"], "Go back, to Move and then to no action; with none up, open or close this menu"],
		]],
	],
	[
		["Actions", [
			[["Right Click"], "Hold to see the way to a tile, and let go to move there"],
			[["Arrow Keys"], "Point at a tile without the mouse, to move or throw there"],
			[["1 - 9", "0", "-", "=", "Backspace", "\\"], "Take up an action by its number on the action bar, 0 for the tenth. Or click it"],
			[[&"confirm_action"], "Carry out the action that is up. Or click its button"],
			[["Mouse"], "With Charge, lining up a strike: point at the tile to strike from, and click it to go"],
			[["Left Click"], "Line up a target, or its head in the row of them, and again to go ahead"],
			[[&"next_target", &"previous_target"], "Next or previous target, or Devotion to choose"],
			[["Left Click"], "Stabilize or Use Medkit, on an ally who is down beside the squad member: get them up"],
			[[&"ask_assist"], "While lining up a shot: ask others to assist, one choice of them after another. Or click them"],
			[["Right Click"], "While lining up a shot or strike: go back. Throwing a grenade: throw"],
			[["Any Key"], "Skip the camera's close view of an attack"],
		]],
		["Reactions, as an enemy moves, acts or hits", [
			[["1 - 6"],
				"Have that squad member fire, strike, parry or raise their shield. Or click it"],
			[["7 - 9", "-", "=", "Backspace"], "The same, for the second thing they could do"],
			[[&"reaction_continue"], "Let the enemy carry on, take the hit, or not shoot again after a miss"],
			[["Left Click"], "On someone's prompt, or on the one below: the same"],
		]],
		["Menus", [
			[["Arrow Keys"], "Move between tabs, rows and buttons"],
			[[&"ui_accept"], "Press the button selected"],
			[["Arrow Keys"], "On a volume in the Sound tab: turn it down or up"],
			[["Arrow Keys"], "On a character's lore: scroll it"],
			[["Drag"], "On a character's model: turn it. Or the arrow keys, once it is selected"],
		]],
	],
]
const CONTROLLER := [
	[
		["Camera and Cursor", [
			[[&"LS"], "Move the tile cursor. The camera follows it"],
			[[&"L3"], "Put the cursor back on the squad member selected"],
			[[&"RS"], "Turn and zoom"],
			[[&"dpad_vertical"], "Up or down a floor, to see inside buildings"],
			[[&"R3"], "Tile grid on or off"],
		]],
		["Squad", [
			[[&"LB", &"RB"], "Previous or next squad member"],
			[[&"Y"], "Additional Info on whoever the cursor is on"],
			[[&"View"], "Hold: end the turn"],
			[[&"Menu"], "Open or close this menu"],
		]],
	],
	[
		["Actions", [
			[[&"dpad_horizontal"], "Choose an action"],
			[[&"A"], "Carry it out, where the cursor is. While moving, on a squad member: select them"],
			[[&"B"], "Go back, to Move and then to no action"],
			[[&"LB", &"RB"], "Previous or next target, while an action has targets, or Devotion to choose"],
			[[&"A"], "Stabilize or Use Medkit, on an ally who is down beside the squad member: get them up"],
			[[&"X"], "While lining up a shot: ask others to assist, one choice of them after another"],
			[[&"LS"], "With Charge, lining up a strike: move the cursor to the tile to strike from"],
			[[&"A", &"B", &"X", &"Y"], "Any button: skip the camera's close view of an attack"],
		]],
		["Reactions, as an enemy moves, acts or hits", [
			[[&"A"], "Fire, strike, parry or raise a shield, as the prompt picked out says"],
			[[&"LB", &"RB"], "Pick out another"],
			[[&"B"], "Let the enemy carry on, take the hit, or not shoot again after a miss"],
		]],
		["Menus", [
			[[&"LB", &"RB"], "Change tab"],
			[[&"LT", &"RT"], "Change sub-tab"],
			[[&"A"], "Press the button selected"],
			[[&"dpad_horizontal"], "On a volume in the Sound tab: turn it down or up"],
			[[&"dpad_vertical"], "On a character's lore: scroll it"],
			[[&"RS"], "With a character's model showing: turn it"],
			[[&"B"], "Go back, or close the menu"],
		]],
	],
]


func _init() -> void:
	super()
	name = "Controls"
	_add_page("Keyboard & Mouse", KEYBOARD_ICON, KEYBOARD, false)
	_add_page("Controller", CONTROLLER_ICON, CONTROLLER, true)
	visibility_changed.connect(_on_visibility_changed)
	get_tab_bar().gui_input.connect(_on_tab_bar_input)


## Opened: on the controls the player is using. Not as they change over while it is
## open, or a click on the other sub-tab would be fought over.
func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		current_tab = 1 if InputDevice.gamepad else 0


## Down from the sub-tabs goes on to the page, when there is more of it than shows.
func _on_tab_bar_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_down") and (get_current_tab_control() as ScrollPage).focus_selection():
		get_tab_bar().accept_event()


func _add_page(title: String, icon: Texture2D, columns: Array, glyphs: bool) -> void:
	var page := ScrollPage.new(title)
	add_child(page)
	var at := get_tab_idx_from_control(page)
	set_tab_icon(at, icon)
	set_tab_icon_max_width(at, ICON_WIDTH)
	var across := HBoxContainer.new()
	across.add_theme_constant_override(&"separation", COLUMN_GAP)
	page.show_content(across)
	for sections: Array in columns:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = SIZE_EXPAND_FILL
		column.add_theme_constant_override(&"separation", SECTION_GAP)
		across.add_child(column)
		for section: Array in sections:
			column.add_child(_section(section[0], section[1], glyphs))


func _section(title: String, rows: Array, glyphs: bool) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", ROW_GAP)
	box.add_child(MenuStyle.label(title, 16, HEADING_COLOR))
	for row: Array in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 12)
		box.add_child(line)
		var buttons := HBoxContainer.new()
		buttons.custom_minimum_size.x = GLYPHS_WIDTH if glyphs else KEYS_WIDTH
		buttons.size_flags_vertical = SIZE_SHRINK_BEGIN
		buttons.add_theme_constant_override(&"separation", 4)
		line.add_child(buttons)
		for button: Variant in row[0]:
			if glyphs:
				buttons.add_child(ButtonGlyph.new(button))
			elif button is StringName:
				for key in KeyCap.labels_of(button):
					buttons.add_child(KeyCap.new(key))
			else:
				buttons.add_child(KeyCap.new(button))
		var words := MenuStyle.paragraph(row[1], 15, WORDS_COLOR)
		words.size_flags_horizontal = SIZE_EXPAND_FILL
		words.size_flags_vertical = SIZE_SHRINK_CENTER
		line.add_child(words)
	return box
