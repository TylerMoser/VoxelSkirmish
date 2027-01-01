## The shot or strike being lined up, laid out as XCOM 2 lays one out: a block at the
## bottom of the screen, over the action bar, with the chance it lands on the left and what
## that is made of, what it does on the right, and in the middle whom it is made on and the
## button that makes it. The sums are always there to read, so a bad shot need not be
## guessed at. The damage is the least and the most a hit may do ([member Weapon.spread]), so
## it says whether any hit downs them, or only some. What else the attack would do is under all that,
## in words: what makes of a miss, whom it moves and what it leaves of their armor.
##
## For a shot others could be asked to join in with, they are along the bottom ([AssistList]).
##
## The button ([ConfirmButton]) emits [signal confirmed].
##
## The [ShotOverlay] owns it, and shows it with the bracket round the target.
class_name AttackPanel
extends PanelContainer

## The button was clicked: make the attack shown.
signal confirmed
## The unit called [param id] was clicked among those who could join in.
signal assist_clicked(id: int)

const SIDE_WIDTH := 192.0
const MIDDLE_WIDTH := 236.0
const COLUMN_GAP := 22
## Between its bottom edge and the screen's: over the action bar, and a gap.
const BOTTOM := 76.0

const BG_COLOR := Color(0.1, 0.11, 0.15, 0.9)
const BORDER_COLOR := Color(0.3, 0.32, 0.4)
const ACCENT_COLOR := Color(1.0, 0.9, 0.55)
const TEXT_COLOR := Color(0.85, 0.86, 0.9)
const CAPTION_COLOR := Color(0.7, 0.72, 0.78)

const FIGURE_SIZE := 46
const VERB_SIZE := 24
const NAME_SIZE := 17
const TERM_SIZE := 14
const NOTE_COLOR := Color(0.95, 0.8, 0.55)

## The least and the most health the attack shown takes if all of it lands, however much of it
## there is left to take.
var dealt := Vector2i.ZERO

var _chance: Label
var _chance_words: Label
var _terms: VBoxContainer
var _verb: Label
var _name: Label
var _status: Label
var _damage: Label
var _damage_words: Label
var _parts: VBoxContainer
var _outcome: Label
var _notes: VBoxContainer
var _button: ConfirmButton
var _assists: AssistList


func _init() -> void:
	# A click beside the button is not one on whoever is behind the panel, but the right
	# button goes back from here as from anywhere ([method _gui_input]).
	mouse_filter = MOUSE_FILTER_PASS
	visible = false
	set_anchors_preset(PRESET_CENTER_BOTTOM)
	grow_horizontal = GROW_DIRECTION_BOTH
	grow_vertical = GROW_DIRECTION_BEGIN
	offset_bottom = -BOTTOM
	offset_top = -BOTTOM
	var style := StyleBoxFlat.new()
	style.bg_color = BG_COLOR
	style.border_color = BORDER_COLOR
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 19
	style.content_margin_right = 19
	style.content_margin_top = 6
	style.content_margin_bottom = 12
	add_theme_stylebox_override(&"panel", style)

	var columns := HBoxContainer.new()
	columns.mouse_filter = MOUSE_FILTER_IGNORE
	columns.add_theme_constant_override(&"separation", COLUMN_GAP)
	var rows := VBoxContainer.new()
	rows.mouse_filter = MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override(&"separation", 8)
	add_child(rows)
	rows.add_child(columns)
	_assists = AssistList.new()
	_assists.clicked.connect(assist_clicked.emit)
	rows.add_child(_assists)

	var left := _column(columns, SIDE_WIDTH, -4)
	_chance = _figure(left)
	_chance_words = _chance.get_meta(&"words")
	_terms = _rows(left)

	var middle := _column(columns, MIDDLE_WIDTH, 0)
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	_verb = _centered(middle, VERB_SIZE, ACCENT_COLOR)
	_name = _centered(middle, NAME_SIZE, Color.WHITE)
	_status = _centered(middle, TERM_SIZE, TEXT_COLOR)
	var space := Control.new()
	space.custom_minimum_size.y = 8
	space.mouse_filter = MOUSE_FILTER_IGNORE
	middle.add_child(space)
	_button = ConfirmButton.new()
	_button.pressed.connect(confirmed.emit)
	middle.add_child(_button)

	var right := _column(columns, SIDE_WIDTH, -4)
	_damage = _figure(right)
	_damage_words = _damage.get_meta(&"words")
	_parts = _rows(right)
	_outcome = MenuStyle.label("", TERM_SIZE + 1)
	_outcome.mouse_filter = MOUSE_FILTER_IGNORE
	_parts.add_sibling(_outcome)
	_notes = _rows(right)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()


## Shows [param shot], [param shooter]'s with the gun it was found with, at [param estimate]: one shot, or as the first of
## [param shots], each at the same odds ([UnleashAction]).
func show_shot(shooter: Unit, shot: LineOfSight.Shot, estimate: HitChance.Estimate, shots := 0) -> void:
	var gun := shooter.guns[shot.gun]
	var parts := [[gun.display_name, gun.damage]]
	var lost := gun.damage_at(shot.distance) - gun.damage
	if lost != 0:
		parts.append(["Distance", lost])
	parts.append_array(Blow.added_to_shot(shooter.state, shot))
	var notes: Array[String] = []
	if shooter.state.marks_by_shooting() and shot.target.would_gain_from(shooter.state):
		notes.append("Marks them as it is fired")
	if shots > 1:
		notes.append("Every %s in the magazine: %d" % [gun.shots_name().trim_suffix("s"), shots])
	_note_stun(notes, shooter)
	_show(
		"Shoot" if shots == 0 else "Unleash", "Fire" if shots == 0 else "Unleash", Unit.of(shot.target),
		LineOfSight.cover_name(shot.cover, shot.flanked), estimate, parts, Blow.of_shot(shooter.state, shot), notes,
		false, maxi(shots, 1), Blow.of_shot(shooter.state, shot, false, 0, true))


## Shows whom [param asker] could ask to shoot as well as with the shot shown, and those asked, [param chosen].
func show_assists(asker: Unit, offers: Array[Assist], chosen: Array[int]) -> void:
	_assists.show_offers(asker.state, offers, chosen)
	_shrink()


## Says in [param notes] how likely a hit of [param attacker]'s is to stun, with the skill for that, and
## [param whom], if it may be more than the one.
static func _note_stun(notes: Array[String], attacker: Unit, whom := "") -> void:
	if attacker.state.stun_chance() > 0:
		notes.append("%d%% chance to stun %s" % [
			attacker.state.stun_chance(), "on a hit" if whom.is_empty() else whom])


## Shows a strike by [param striker] on [param target], beside them, with the melee weapon at
## [param which] of its [member Unit.blades], at [param estimate]. What the target has for
## cover counts for nothing then, so it says where they are instead, [param steps] being how many tiles
## the striker moves first. [param pushed_to] is
## the tile it would push them to, or null.
func show_strike(
	striker: Unit, target: Unit, estimate: HitChance.Estimate, which: int, pushed_to: Variant = null, steps := 0
) -> void:
	var blade := striker.blades[which]
	var slammed := blade.push and pushed_to == null
	var parts := [[blade.display_name, blade.damage]]
	parts.append_array(Blow.strength_of(striker.state, target.state))
	var blow := Blow.of_strike(striker.state, which, target.state, slammed)
	var puncture := Blow.puncture_on(blow, blade, target.state)
	if puncture != 0:
		parts.append(["Puncture", puncture])
	if slammed:
		parts.append(["Nowhere to Go", Battle.SLAM_DAMAGE])
	var notes: Array[String] = []
	if blade.graze:
		notes.append("Grazes for %s on a miss" % Blow.words(
			target.state.damage_range(Blow.of_graze(striker.state, which, target.state))))
	var shredded := mini(striker.state.shred_on(target.state, which), target.state.armor_value())
	if shredded > 0:
		notes.append("Takes %d off their Armor" % shredded)
	if pushed_to != null:
		notes.append("Pushes them back a tile")
	if target.state.can_parry():
		notes.append("They may parry it, and strike back")
	_note_stun(notes, striker, "each enemy hit" if blade.cleave else "")
	_show(
		"Strike", "Strike", target,
		"On the next tile" if steps == 0 else "After a charge of %d tile%s" % [steps, "" if steps == 1 else "s"],
		estimate, parts, blow, notes, true)


## Shows an attack on [param target], [param verb], its button [param button]:
## [param status] is what is said of the target, [param estimate] its odds and
## [param parts] what its damage is made of, [code][name, amount][/code] each, before how far
## off that [param blow], the hit itself, may be rolled, what it adds against someone with no
## shield up and what their armor and defense take off. A critical one
## [param stuns] them or not, and [param notes] whatever else it would do, in a few words
## each. For a gun that fires several rounds a shot the large figures are the
## first round's chance and what each that hits does, with the later rounds' chances under
## the sum, and what it says of the kill is how many hits it takes. So for [param shots] more than one, each made at
## the same odds. What the later rounds do, [param later] each, is on a row of its own where skills have the first do more
## ([method Blow.of_shot]).
func _show(
	verb: String, button: String, target: Unit, status: String, estimate: HitChance.Estimate, parts: Array,
	blow: Blow, notes: Array[String], stuns := false, shots := 1, later: Blow = null
) -> void:
	_verb.text = verb
	_button.words = button
	_button.tooltip_text = "%s (Enter / Space, or click the target)" % button
	_name.text = target.display_name
	if target.overwatching:
		status += "  ·  On Overwatch"
	elif target.hunkered:
		status += "  ·  Hunkered"
	if target.all_out:
		status += "  ·  All Out"
	if target.shield_raised:
		status += "  ·  Shield Raised"
	if target.stunned:
		status += "  ·  Stunned"
	if not target.marks.is_empty():
		status += "  ·  Marked"
	_status.text = status

	_chance.text = "%d%%" % estimate.chance
	_chance.add_theme_color_override(&"font_color", TargetPanel.chance_color(estimate.chance))
	_clear(_terms)
	for index in estimate.terms.size():
		var term := estimate.terms[index]
		# What the sum starts from, then what is added and taken off.
		_add_row(_terms, term.label, "%d" % term.value if index == 0 else _signed(term.value))

	var rounds := estimate.odds.size()
	_chance_words.text = ("to hit" if shots == 1 else "to hit, each") if rounds == 1 else "first round"
	if rounds > 1:
		# Each different chance once, with the rounds that have it.
		var from := 1
		while from < rounds:
			var to := from
			while to + 1 < rounds and estimate.odds[to + 1] == estimate.odds[from]:
				to += 1
			_add_row(
				_terms, "Round %d" % (from + 1) if to == from else "Rounds %d to %d" % [from + 1, to + 1],
				"%d%%" % estimate.odds[from])
			from = to + 1

	_clear(_parts)
	for part: Array in parts:
		_add_row(_parts, part[0], "%d" % part[1] if _parts.get_child_count() == 0 else _signed(part[1]))
	if blow.spread > 0:
		_add_row(_parts, "Spread", "±%d" % blow.spread)
	if blow.blunt > 0 and not target.shield_raised:
		_add_row(_parts, "Blunt", _signed(blow.blunt))
	if blow.doubled:
		_add_row(_parts, "All Out Attack", "x2")
	var state := target.state
	var each := state.damage_range(blow)
	var after := state.damage_range(later) if rounds > 1 and later != null else each
	dealt = (each + after * (rounds - 1)) * shots
	_damage.text = Blow.words(each)
	if after != each:
		_damage_words.text = "first round" if shots == 1 else "first round, each"
	else:
		_damage_words.text = "damage" if rounds * shots == 1 else "damage x %d" % (rounds * shots)
	# What stops it, each on a line of its own, as far as there is any of it.
	if state.armor() != null:
		# As much of its Armor Piercing as their skills leave it.
		var piercing := state.piercing_of(blow)
		var through := mini(piercing, state.armor_value())
		_add_row(
			_parts, "Armor %d" % state.armor_value() + (", AP %d" % piercing if through > 0 else ""),
			_taken_off(state.armor_against(blow)))
		if piercing < blow.piercing and state.armor_value() > piercing:
			_add_row(_parts, "AP Ignored", "%d of %d" % [blow.piercing - piercing, blow.piercing])
	var defenses := state.defense_parts(blow)
	for part: Array in defenses:
		_add_row(_parts, part[0], _taken_off(part[1]))
	if defenses.is_empty() and state.armor() == null and not target.shield_raised:
		_add_row(_parts, "Defense", _taken_off(0))
	if target.shield_raised:
		_add_row(_parts, "Raised Shield", _taken_off(state.raised_defense()))
		if state.held_against(blow) > 0:
			_add_row(_parts, "Held Against Them", _taken_off(state.held_against(blow)))
	var harder := Blow.told(blow.facts())
	harder.critical = true
	if estimate.critical > 0:
		_add_row(_parts, "Critical (%d%%)" % estimate.critical, Blow.words(state.damage_range(harder)))
	if after != each:
		_add_row(_parts, "Rounds 2 to %d" % rounds, Blow.words(after))
	# They may yet raise one as it lands.
	var behind := state.damage_range_behind_shield(blow) if state.can_raise_shield() else each
	if behind != each:
		_add_row(_parts, "If Shield Raised", Blow.words(behind))
	_clear(_notes)
	if stuns and estimate.critical > 0:
		notes.append("A critical hit stuns them")
	for note in notes:
		var line := MenuStyle.label(note, TERM_SIZE, NOTE_COLOR)
		line.mouse_filter = MOUSE_FILTER_IGNORE
		_notes.add_child(line)
	_outcome.text = _outcome_of(state, blow, each, behind, after, shots, shots * (rounds - 1))
	_outcome.add_theme_color_override(
		&"font_color",
		TargetPanel.POOR_COLOR if dealt.y <= 0
		else TargetPanel.GOOD_COLOR if dealt.x >= target.health
		else TargetPanel.FAIR_COLOR if dealt.y >= target.health
		else CAPTION_COLOR)

	visible = true
	_assists.visible = false
	_shrink()


## Shrinks to the middle of its bottom edge, to take the size of what it says now.
func _shrink() -> void:
	offset_left = 0.0
	offset_right = 0.0
	offset_top = offset_bottom


## What comes of [param target] if all of the attack hits and none of it is a critical
## hit: [param blow] for each of the [param shots] in it, which takes [param each] off them, the least and the most, or
## [param behind] if they raise their shield, and [param after] for each of the [param others], the later rounds of bursts.
## Whether it downs them whatever is rolled, may do,
## or how much health it leaves. Of one as near to dying as anybody gets ([constant Character.DYING_LIMIT]) it says that it kills.
static func _outcome_of(
	target: Combatant, blow: Blow, each: Vector2i, behind: Vector2i, after: Vector2i, shots: int, others: int
) -> String:
	var health := target.health
	var rounds := shots + others
	var whole := each * shots + after * others
	var fells := "Kill" if target.dying >= Character.DYING_LIMIT else "Down"
	if each.y <= 0:
		return "Their armor stops it" if target.armor_against(blow) > 0 else "Their defense stops it"
	if whole.y >= health and target.refuses_to_die():
		var least := maxi(health - whole.x, 1)
		return "Leaves %s health: they Refuse to Die" % Blow.words(Vector2i(1, least))
	# The fewer they are left with, the more it does. Nobody is left with none.
	var left := Vector2i(maxi(health - whole.y, 1), health - whole.x)
	if rounds > 1:
		if whole.y < health:
			return "Leaves %s health if all hit" % Blow.words(left)
		# The fewest are those that do the most, and the most those that do the least.
		var quickest := _hits_for(health, each.y, shots, after.y)
		if whole.x < health:
			return "May %s with %d of %d hits" % [fells.to_lower(), quickest, rounds]
		return "%ss with %s of %d hits" % [
			fells, Blow.words(Vector2i(quickest, _hits_for(health, after.x, others, each.x))), rounds]
	if each.x >= health:
		return "%ss, but for their shield" % fells if behind.x < health else "%ss if it hits" % fells
	if each.y >= health:
		return "May %s, or leave %s health" % [fells.to_lower(), Blow.words(left)]
	return "Leaves %s health" % Blow.words(left)


## How many hits take [param health] or more, where the first [param count] of them take [param each] and the rest
## [param then]. They have to be enough to, all together.
static func _hits_for(health: int, each: int, count: int, then: int) -> int:
	if each * count >= health:
		return ceili(float(health) / each)
	return count + ceili(float(health - each * count) / then)


func _column(parent: Container, width: float, separation: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.mouse_filter = MOUSE_FILTER_IGNORE
	column.custom_minimum_size.x = width
	column.add_theme_constant_override(&"separation", separation)
	parent.add_child(column)
	return column


## A large figure at the top of [param column], with the label of what it is a figure of
## after it, its [code]words[/code] in its metadata.
func _figure(column: VBoxContainer) -> Label:
	var line := HBoxContainer.new()
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 7)
	column.add_child(line)
	var figure := MenuStyle.label("", FIGURE_SIZE, Color.WHITE)
	figure.mouse_filter = MOUSE_FILTER_IGNORE
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.7
	figure.add_theme_font_override(&"font", bold)
	line.add_child(figure)
	var words := MenuStyle.label("", 17, TEXT_COLOR)
	figure.set_meta(&"words", words)
	words.mouse_filter = MOUSE_FILTER_IGNORE
	# On the figure's own line, near enough.
	words.size_flags_vertical = SIZE_SHRINK_END
	var lift := MarginContainer.new()
	lift.mouse_filter = MOUSE_FILTER_IGNORE
	lift.size_flags_vertical = SIZE_SHRINK_END
	lift.add_theme_constant_override(&"margin_bottom", 8)
	lift.add_child(words)
	line.add_child(lift)
	return figure


func _rows(column: VBoxContainer) -> VBoxContainer:
	var rows := VBoxContainer.new()
	rows.mouse_filter = MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override(&"separation", -2)
	column.add_child(rows)
	return rows


func _add_row(rows: VBoxContainer, words: String, amount: String) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	var named := MenuStyle.label(words, TERM_SIZE, CAPTION_COLOR)
	named.mouse_filter = MOUSE_FILTER_IGNORE
	named.size_flags_horizontal = SIZE_EXPAND_FILL
	named.clip_text = true
	row.add_child(named)
	var worth := MenuStyle.label(amount, TERM_SIZE, Color.WHITE)
	worth.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(worth)
	rows.add_child(row)


func _clear(rows: VBoxContainer) -> void:
	for row in rows.get_children():
		rows.remove_child(row)
		row.queue_free()


func _centered(column: VBoxContainer, font_size: int, color: Color) -> Label:
	var label := MenuStyle.label("", font_size, color)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	return label


## What [param amount] of armor or defense does to a hit, in the sum.
static func _taken_off(amount: int) -> String:
	return "0" if amount == 0 else _signed(-amount)


static func _signed(amount: int) -> String:
	return "%+d" % amount
