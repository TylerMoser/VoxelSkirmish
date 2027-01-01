## The Roster's Details page: the unit type the selected character was hired
## as, their classes, and their stats, as one list of name and value, a rule between each; beside it, if they are dying, how near to it
## they are and what that means; and in the bottom-right corner a bar
## of their experience, the count in its tooltip.
class_name DetailsPage
extends CharacterPage

## Each row: the name shown, and the [Character] stat it shows, as the
## character has it now ([method Character.total]: their skills' added, and
## for Defense and Move their armor's). HP shows what is left of it too, and Move how far
## each move after a turn's first goes, if that is less (see [method _value_text]).
const STATS := [
	["HP", &"max_health"],
	["Armor", &"armor_value"],
	["Defense", &"defense"],
	["Actions/Turn", &"actions_per_turn"],
	["Move", &"move_range"],
	["Aim", &"aim"],
	["Melee Accuracy", &"melee_accuracy"],
	["Strength", &"strength"],
	["Evasion", &"evasion"],
]

const LIST_WIDTH := 320
## Over and under a row's text: as much as leaves room for every row in the smallest
## window, over the main menu's buttons.
const ROW_MARGIN := 3
const EXPERIENCE_BAR_SIZE := Vector2(260, 10)
const BORDER_COLOR := Color(0.3, 0.32, 0.4)
const NAME_COLOR := Color(0.7, 0.72, 0.78)
const VALUE_COLOR := Color(0.95, 0.95, 0.97)
const DYING_WIDTH := 330.0
const DYING_LEFT := 32.0
const DYING_NOTE := (
	"Going down again, and each turn spent down, brings them a step nearer. Past %d they are dead for good."
	+ "\n\nUntil they have all their HP back, they go into battle with -%d Aim, Melee Accuracy and Evasion.")

## The value label of each row of [constant STATS], in order.
var _values: Array[Label] = []
## The unit type's row, over the stats', hidden for someone with none: one made
## by hand, or a type for hire, which is called it already.
var _type_row: PanelContainer
var _type: Label
## The same for what they have trained as, hidden until they have a class.
var _class_row: PanelContainer
var _class: Label
## How near they are to dying and what it comes to, beside the list, where there is room for it however long the list is.
var _dying_column: VBoxContainer
var _dying: Label
var _experience: VBoxContainer
var _experience_bar: ProgressBar


func _init() -> void:
	super("Details")
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = LIST_WIDTH
	list.add_theme_constant_override(&"separation", 0)
	add_child(list)
	_type_row = _row("Type")
	_type = _values.pop_back()
	list.add_child(_type_row)
	_class_row = _row("Class")
	_class = _values.pop_back()
	list.add_child(_class_row)
	for stat in STATS:
		list.add_child(_row(stat[0]))
	_dying_column = VBoxContainer.new()
	_dying_column.position.x = LIST_WIDTH + DYING_LEFT
	_dying_column.custom_minimum_size.x = DYING_WIDTH
	_dying_column.add_theme_constant_override(&"separation", 10)
	add_child(_dying_column)
	_dying_column.add_child(_row("Dying"))
	_dying = _values.pop_back()
	_dying.add_theme_color_override(&"font_color", DyingPips.COLOR)
	_dying_column.add_child(
		MenuStyle.paragraph(DYING_NOTE % [Character.DYING_LIMIT, Combatant.WEAKENED], 15, MenuStyle.CAPTION_COLOR))
	_experience = _experience_tracker()
	add_child(_experience)
	# Refreshed as it comes into view too: the Equipment page may have changed
	# the armor, and so what it gives, since the character was last shown, and
	# the Skills page what they have learned.
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			_refresh())


func _refresh() -> void:
	var type := character.unit_type if character != null else null
	_type_row.visible = type != null
	_type.text = type.display_name if type != null else ""
	_class.text = character.class_words() if character != null else ""
	_class_row.visible = not _class.text.is_empty()
	var dying := character.dying if character != null else 0
	_dying.text = "%d / %d" % [dying, Character.DYING_LIMIT]
	_dying_column.visible = dying > 0
	for i in STATS.size():
		_values[i].text = _value_text(STATS[i][1])
	var experience := character.experience if character != null else 0
	_experience_bar.max_value = Character.EXPERIENCE_TO_LEVEL
	_experience_bar.value = experience
	_experience.tooltip_text = "Experience: %d / %d" % [experience, Character.EXPERIENCE_TO_LEVEL]


## What the row for [param property] shows: the character's value, but for
## the most health, what is left of it over it, wounds being carried from one
## battle to the next, and for how far they move, both lengths of it in armor that tells
## after the first.
func _value_text(property: StringName) -> String:
	if character == null:
		return "-"
	if property == &"max_health":
		return "%d / %d" % [character.health, character.total(property)]
	if property == &"armor_value":
		return str(character.armor_value)
	if property == &"move_range":
		return Armor.move_words(
			character.total(property), character.slowing_armor(), character.ability_amount(Abilities.MOBILITY))
	return str(character.total(property))


## A caption over a thin bar, pinned to the page's bottom-right corner. The
## tooltip is on the whole tracker, so hovering the caption shows it too.
func _experience_tracker() -> VBoxContainer:
	var tracker := VBoxContainer.new()
	tracker.add_theme_constant_override(&"separation", 6)
	tracker.mouse_filter = MOUSE_FILTER_STOP
	# Held to its minimum size and grown up and left from the corner.
	tracker.anchor_left = 1.0
	tracker.anchor_top = 1.0
	tracker.anchor_right = 1.0
	tracker.anchor_bottom = 1.0
	tracker.grow_horizontal = GROW_DIRECTION_BEGIN
	tracker.grow_vertical = GROW_DIRECTION_BEGIN

	var caption := Label.new()
	caption.text = "Experience"
	caption.mouse_filter = MOUSE_FILTER_IGNORE
	caption.add_theme_font_size_override(&"font_size", 15)
	caption.add_theme_color_override(&"font_color", NAME_COLOR)
	tracker.add_child(caption)

	_experience_bar = MenuStyle.bar(EXPERIENCE_BAR_SIZE)
	tracker.add_child(_experience_bar)
	return tracker


## One stat: its name on the left, its value on the right, a rule beneath.
func _row(stat_name: String) -> PanelContainer:
	var row := PanelContainer.new()
	var rule := StyleBoxFlat.new()
	rule.bg_color = Color.TRANSPARENT
	rule.border_color = BORDER_COLOR
	rule.border_width_bottom = 1
	rule.content_margin_left = 4
	rule.content_margin_right = 4
	rule.content_margin_top = ROW_MARGIN
	rule.content_margin_bottom = ROW_MARGIN
	row.add_theme_stylebox_override(&"panel", rule)

	var line := HBoxContainer.new()
	row.add_child(line)
	var name_label := Label.new()
	name_label.text = stat_name
	name_label.size_flags_horizontal = SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override(&"font_size", 17)
	name_label.add_theme_color_override(&"font_color", NAME_COLOR)
	line.add_child(name_label)
	var value := Label.new()
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override(&"font_size", 17)
	value.add_theme_color_override(&"font_color", VALUE_COLOR)
	line.add_child(value)
	_values.append(value)
	return row
