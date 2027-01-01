## What a battle came to, shown once it is over and before the main menu comes
## back: how it went, a row for each squad member who fought it (what they took,
## dealt and downed, the experience they earned, and whether they are dead, or down, and what health they have for the next), and the
## gold it brought in and where from.
##
## It is in the pause menu's frame, over the battlefield as the battle left it,
## which stays paused under it, but for a battle with another player, whose server
## may be running in this game. The [TurnManager] makes it from its
## [BattleReport] and waits for [signal TabbedMenu.closed]: Continue, Esc, B and
## Menu all close it, there being nothing else to do here.
class_name BattleReportScreen
extends TabbedMenu

const PORTRAIT_SIZE := Vector2(44, 44)
const BAR_SIZE := Vector2(0, 8)
## The columns after the name, which takes what is left: each its heading and
## its width.
const COLUMNS := [
	["Outcome", 250],
	["Damage Taken", 130],
	["Damage Dealt", 130],
	["Downed", 80],
	["Experience", 230],
]
const KILLED_COLOR := Color(0.95, 0.45, 0.4)
const DOWN_COLOR := Color(1.0, 0.72, 0.35)

var _page: VBoxContainer
var _continue: Button


## [param title] is how it went ("Victory"), in the accent colour if it was
## [param won].
func _init(report: BattleReport, title: String, won: bool) -> void:
	super()
	_page = VBoxContainer.new()
	_page.name = "Battle Report"
	_page.add_theme_constant_override(&"separation", 12)
	tabs.add_child(_page)
	# The one tab leads nowhere.
	tabs.get_tab_bar().mouse_filter = Control.MOUSE_FILTER_IGNORE

	var heading := HBoxContainer.new()
	heading.add_theme_constant_override(&"separation", 28)
	_page.add_child(heading)
	var outcome := MenuStyle.label(title, 30, MenuStyle.ACCENT_COLOR if won else MenuStyle.TEXT_COLOR)
	outcome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(outcome)
	heading.add_child(_figure("Enemies Downed", "%d / %d" % [report.enemies_killed, report.enemies]))
	heading.add_child(_figure("Turns", str(report.turns)))

	_page.add_child(_headings())
	# A battle map's four fit; a scene with more of a squad scrolls.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override(&"separation", 0)
	scroll.add_child(rows)
	for fighter in report.fighters:
		rows.add_child(_row(fighter))

	_page.add_child(_gold_line(report))
	_page.add_child(MenuStyle.rule())
	_page.add_child(_footer(report))


## Opens it, and gives Continue the keyboard, for good: it is the only control.
func open() -> void:
	super()
	for side: StringName in [&"left", &"right", &"top", &"bottom"]:
		_continue.set("focus_neighbor_" + side, ^".")
	_continue.focus_next = ^"."
	_continue.focus_previous = ^"."
	_continue.grab_focus()


# Not the base's: with one tab its keys have nothing to change, and would take
# the keyboard off Continue. Everything is taken, or the pause menu, asked
# after this, would open over it.
func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"cancel_action") or event.is_action_pressed(&"pause_menu"):
		close()


# The server of a match hosted here has the other player's end of the battle to tell
# yet.
func _stops_game() -> bool:
	return not Campaign.is_online()


func _gamepad_hints() -> Array:
	return [[[&"A", &"B"], "Continue"]]


## The columns' names, over the rows.
func _headings() -> Control:
	var line := _line()
	var who := MenuStyle.label("Character", 15, MenuStyle.MUTED_COLOR)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(who)
	for column in COLUMNS:
		var heading := MenuStyle.label(column[0], 15, MenuStyle.MUTED_COLOR)
		heading.custom_minimum_size.x = column[1]
		line.add_child(heading)
	return line


## One squad member's battle, a rule under it.
func _row(fighter: BattleReport.Fighter) -> Control:
	var row := PanelContainer.new()
	var rule := StyleBoxFlat.new()
	rule.bg_color = Color.TRANSPARENT
	rule.border_color = MenuStyle.BORDER_COLOR
	rule.border_width_top = 1
	rule.content_margin_top = 9
	rule.content_margin_bottom = 9
	row.add_theme_stylebox_override(&"panel", rule)
	var line := _line()
	row.add_child(line)

	var who := HBoxContainer.new()
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_theme_constant_override(&"separation", 12)
	line.add_child(who)
	who.add_child(_portrait(fighter))
	var names := _cell(0, fighter.display_name, fighter.type_name)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_child(names)

	line.add_child(_cell(COLUMNS[0][1], _outcome_of(fighter), _outcome_note(fighter),
		KILLED_COLOR if fighter.killed else DOWN_COLOR if fighter.dying > 0 else MenuStyle.TEXT_COLOR))
	line.add_child(_cell(COLUMNS[1][1], str(fighter.damage_taken),
		"" if fighter.killed else "%d / %d HP left" % [fighter.health, fighter.max_health]))
	line.add_child(_cell(COLUMNS[2][1], str(fighter.damage_dealt)))
	line.add_child(_cell(COLUMNS[3][1], str(fighter.kills)))
	line.add_child(_experience(fighter, COLUMNS[4][1]))
	if fighter.killed:
		who.modulate.a = 0.6
	return row


## What became of them.
static func _outcome_of(fighter: BattleReport.Fighter) -> String:
	if fighter.killed:
		return "Killed"
	var dying := " (dying %d / %d)" % [fighter.dying, Character.DYING_LIMIT] if fighter.dying > 0 else ""
	return ("Down" if fighter.is_down() else "Survived") + dying


## What became of whatever the killed had on them, which the roster keeps; and what health the rest have for their next
## battle ([method Character.healed]).
static func _outcome_note(fighter: BattleReport.Fighter) -> String:
	if fighter.killed:
		return "Gear returned to inventory" if fighter.left_gear else ""
	if not fighter.is_character:
		return ""
	return "%d / %d HP for the next battle" % [Character.healed(fighter.health, fighter.max_health), fighter.max_health]


## What they earned, over a bar of how far they are to their next skill point.
## Nothing for the dead, nor for a unit that is nobody's character.
static func _experience(fighter: BattleReport.Fighter, width: int) -> Control:
	if fighter.killed or not fighter.is_character:
		return _cell(width, "-", "", MenuStyle.MUTED_COLOR)
	var cell := VBoxContainer.new()
	cell.custom_minimum_size.x = width
	cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cell.add_theme_constant_override(&"separation", 6)
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 12)
	cell.add_child(line)
	line.add_child(MenuStyle.label("+%d" % fighter.experience, 19))
	if fighter.skill_points > 0:
		line.add_child(MenuStyle.label("+%d Skill Point%s" % [fighter.skill_points, "" if fighter.skill_points == 1 else "s"],
			16, MenuStyle.ACCENT_COLOR))
	var bar := MenuStyle.bar(BAR_SIZE)
	bar.max_value = Character.EXPERIENCE_TO_LEVEL
	bar.value = fighter.toward_next
	cell.add_child(bar)
	return cell


## Where the gold came from, what it came to, and what the roster has now.
static func _gold_line(report: BattleReport) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 36)
	line.add_child(_figure("Coins", "+%d" % report.coin_gold))
	line.add_child(_figure("Victory", "+%d" % report.victory_gold))
	if report.kill_gold > 0:
		line.add_child(_figure("Downed", "+%d" % report.kill_gold))
	if report.skill_gold > 0:
		line.add_child(_figure("Skills", "+%d" % report.skill_gold))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(gap)
	line.add_child(_figure("Gold Earned", "+%d" % report.total_gold(), MenuStyle.ACCENT_COLOR))
	line.add_child(_figure("Roster's Gold", str(Campaign.gold), MenuStyle.ACCENT_COLOR))
	return line


func _footer(report: BattleReport) -> Control:
	var footer := HBoxContainer.new()
	var note := MenuStyle.label("Everyone heals half their HP before the next battle." if report.survivors() > 0
		else "Nobody who fought came back.", 16, MenuStyle.CAPTION_COLOR)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(note)
	_continue = MenuStyle.button("Continue", Vector2(200, 46))
	_continue.pressed.connect(close)
	footer.add_child(_continue)
	return footer


## A name beside its number, for what is said of the whole battle.
static func _figure(caption: String, value: String, color := MenuStyle.TEXT_COLOR) -> Control:
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override(&"separation", 10)
	pair.add_child(MenuStyle.label(caption, 16, MenuStyle.MUTED_COLOR))
	pair.add_child(MenuStyle.label(value, 20, color))
	return pair


## A value over a smaller note, if there is one, [param width] wide.
static func _cell(width: int, value: String, note := "", color := MenuStyle.TEXT_COLOR) -> Control:
	var cell := VBoxContainer.new()
	cell.custom_minimum_size.x = width
	cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cell.add_theme_constant_override(&"separation", 0)
	var label := MenuStyle.label(value, 19, color)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cell.add_child(label)
	if not note.is_empty():
		cell.add_child(MenuStyle.label(note, 14, MenuStyle.CAPTION_COLOR))
	return cell


static func _line() -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 12)
	return line


## Their portrait, or a square of their colour, as a [CharacterButton] has.
static func _portrait(fighter: BattleReport.Fighter) -> Control:
	var portrait: Control
	if fighter.portrait != null:
		var picture := TextureRect.new()
		picture.texture = fighter.portrait
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait = picture
	else:
		var swatch := ColorRect.new()
		swatch.color = fighter.color
		portrait = swatch
	portrait.custom_minimum_size = PORTRAIT_SIZE
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return portrait
