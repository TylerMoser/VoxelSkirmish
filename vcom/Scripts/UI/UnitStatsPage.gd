## The [UnitInfoScreen]'s Stats tab: every stat of the unit as it fights this battle,
## skills and armor counted, and what each does; and beside them how its battle is
## going: what it has left this turn, what it has done so far, and, for someone's
## character, their experience.
class_name UnitStatsPage
extends ScrollPage

## Each stat: its name, the [Unit]'s own, and what it does.
const STATS := [
	["Armor", &"armor", "Taken off the damage of every hit, less the weapon's Armor Piercing"],
	["Defense", &"defense", "Taken off the damage of every hit, whatever it pierces"],
	["Evasion", &"evasion", "Taken off an attacker's chance to hit"],
	["Move", &"move_range", "Tiles walked for each action"],
	["Aim", &"aim", "Chance to hit with a shot, before cover, height and distance"],
	["Melee Accuracy", &"melee_accuracy", "Chance to hit with a melee strike"],
	["Strength", &"strength", "Added to the damage of melee strikes"],
]

const NAME_WIDTH := 150.0
const VALUE_WIDTH := 80.0
const SIDE_WIDTH := 330.0
const NAME_COLOR := Color(0.7, 0.72, 0.78)
const VALUE_COLOR := Color(0.95, 0.95, 0.97)

var _unit: Unit
var _client: MatchClient
## Whose unit it is, with what this battle has earned them. Null for nobody's.
var _who: Character
var _values: Array[Label] = []
## The values of the unit's battle, by name.
var _battle := {}
var _experience_bar: ProgressBar
## Whether it is weakened, and what factions' skills have going on with it, a line each.
var _others: VBoxContainer


func _init(unit: Unit, client: MatchClient, who: Character) -> void:
	super("Stats")
	_unit = unit
	_client = client
	_who = who
	var across := HBoxContainer.new()
	across.add_theme_constant_override(&"separation", 48)
	show_content(across)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", 0)
	across.add_child(list)
	for stat: Array in STATS:
		var value := _row(list, stat[0], NAME_WIDTH)
		value.custom_minimum_size.x = VALUE_WIDTH
		var words := MenuStyle.paragraph(stat[2], 15, MenuStyle.MUTED_COLOR)
		words.size_flags_horizontal = SIZE_EXPAND_FILL
		words.size_flags_vertical = SIZE_SHRINK_CENTER
		value.get_parent().add_child(words)
		_values.append(value)
	across.add_child(_battle_column())


## Shows how things stand now.
func refresh() -> void:
	for i in STATS.size():
		_values[i].text = _worth(STATS[i][1])
	_battle["Dying"].text = "%d / %d%s" % [
		_unit.state.dying, Character.DYING_LIMIT, "  (down)" if _unit.is_down() else ""]
	_battle["Dying"].get_parent().get_parent().visible = _unit.state.dying > 0
	_battle["Actions"].text = "%d / %d" % [_unit.actions_remaining, _unit.actions_per_turn] + (
		"  (stunned: -%d next turn)" % Battle.STUN_ACTIONS if _unit.stunned else "") + (
		"  (and %s)" % FreeMoveBadge.words(_unit.free_moves) if _unit.free_moves > 0 else "")
	_battle["Reactions"].text = "%d / %d" % [_unit.reactions, _unit.reactions_per_turn] + (
		"  (on overwatch)" if _unit.overwatching else "")
	_battle["Marked"].text = ", ".join(_unit.marks.values().map(MarkBadge.words))
	_battle["Marked"].get_parent().get_parent().visible = not _unit.marks.is_empty()
	var magazines := range(_unit.guns.size()).filter(func(gun: int) -> bool: return _unit.has_magazine(gun))
	_battle["Magazine"].text = ",  ".join(magazines.map(func(gun: int) -> String:
		return "%d / %d" % [_unit.rounds_in(gun), _unit.magazine_size(gun)]))
	_battle["Magazine"].get_parent().get_parent().visible = not magazines.is_empty()
	for old in _others.get_children():
		_others.remove_child(old)
		old.queue_free()
	if _unit.state.weakened:
		_others.add_child(MenuStyle.paragraph(WeakenedBadge.words(), 15, WeakenedBadge.COLOR))
	for line in FactionBadges.lines_of(_unit):
		_others.add_child(MenuStyle.paragraph(line, 15, FactionBadges.INSPIRED_COLOR))
	_others.visible = _others.get_child_count() > 0
	var known: Dictionary = _client.known[_unit.state.id]
	var tally: Array = known.tally
	_battle["Damage Dealt"].text = str(tally[1])
	_battle["Damage Taken"].text = str(tally[0])
	_battle["Downed"].text = str(tally[2])
	if _who != null:
		_battle["Experience Earned"].text = str(known.experience)
		_battle["Experience"].text = "%d / %d" % [_who.experience, Character.EXPERIENCE_TO_LEVEL]
		_battle["Skill Points"].text = str(_who.skill_points)
		_experience_bar.value = _who.experience


## What the unit's stat called [param stat] comes to where it stands, with all that adds to it or takes from it whoever it
## is up against.
func _worth(stat: StringName) -> String:
	var state := _unit.state
	var sight := LineOfSight.new(state.on)
	match stat:
		&"armor":
			return (
				"%d / %d" % [state.armor_value(), state.armor_value() + state.shredded] if state.shredded > 0
				else str(state.armor_value()))
		&"defense":
			return str(state.defense_value()) + (" + %d" % state.raised_defense() if _unit.shield_raised else "")
		&"evasion":
			return str(HitChance.evasion_of(state))
		&"move_range":
			var next := state.move_tiles(-state.moves)
			var later := state.move_tiles(1)
			return str(next) if next == later else "%d, then %d" % [next, later]
		&"aim":
			return str(state.aim + Combatant.total_of(HitChance.accuracy_parts(sight, state)))
		&"melee_accuracy":
			return str(state.melee_accuracy + Combatant.total_of(HitChance.accuracy_parts(sight, state, true)))
		&"strength":
			return str(Combatant.total_of(Blow.strength_of(state)))
	return str(_unit.get(stat))


func _battle_column() -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = SIDE_WIDTH
	column.add_theme_constant_override(&"separation", 0)
	var names := ["Dying", "Actions", "Reactions", "Marked", "Magazine", "Damage Dealt", "Damage Taken", "Downed"]
	if _who != null:
		names.append("Experience Earned")
	column.add_child(_heading("This Battle"))
	for title: String in names:
		_battle[title] = _row(column, title)
	_others = VBoxContainer.new()
	_others.add_theme_constant_override(&"separation", 4)
	column.add_child(_spaced(_others, 8))
	if _who == null:
		return column
	column.add_child(_spaced(_heading("Experience")))
	_battle["Experience"] = _row(column, "To Next Skill Point")
	_experience_bar = MenuStyle.bar(Vector2(0, 10))
	_experience_bar.max_value = Character.EXPERIENCE_TO_LEVEL
	column.add_child(_spaced(_experience_bar, 8))
	_battle["Skill Points"] = _row(column, "Skill Points to Spend")
	return column


static func _heading(text: String) -> Label:
	return MenuStyle.label(text, 16, MenuStyle.ACCENT_COLOR)


## [param control] with some room over it.
static func _spaced(control: Control, room := 14) -> Control:
	var box := MarginContainer.new()
	box.add_theme_constant_override(&"margin_top", room)
	box.add_child(control)
	return box


## Adds a line to [param list], a rule under it: [param title], [param width] wide or
## as wide as there is room, and the value returned.
static func _row(list: Control, title: String, width := 0.0) -> Label:
	var row := PanelContainer.new()
	var rule := StyleBoxFlat.new()
	rule.bg_color = Color.TRANSPARENT
	rule.border_color = MenuStyle.BORDER_COLOR
	rule.border_width_bottom = 1
	rule.content_margin_left = 4
	rule.content_margin_right = 4
	rule.content_margin_top = 6
	rule.content_margin_bottom = 6
	row.add_theme_stylebox_override(&"panel", rule)
	list.add_child(row)
	var line := HBoxContainer.new()
	row.add_child(line)
	var name_label := MenuStyle.label(title, 17, NAME_COLOR)
	name_label.custom_minimum_size.x = width
	if is_zero_approx(width):
		name_label.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(name_label)
	var value := MenuStyle.label("", 17, VALUE_COLOR)
	line.add_child(value)
	return value
