## Everything there is to know of one unit in a battle, friend or foe: who they are and
## how they stand along the top, and under it their stats, their equipment and their
## skills, a tab each. The [UnitInfoPrompt] opens it on whoever the player points at.
##
## In the pause menu's frame, and like it stopping the game, but for a battle with
## another player, when it keeps up with what goes on behind it and closes if its unit
## falls, or is lost in the fog of war. Close, Esc, F, B, Y and Menu all close it.
##
## It shows the same of everyone, whoever's they are: a player is told as much of the
## other side's units as of their own ([method Combatant.facts]). Only the computer's,
## who are nobody's characters, have no skills or experience.
class_name UnitInfoScreen
extends TabbedMenu

## The one that is open, or null.
static var showing: UnitInfoScreen

const HEADER_HEIGHT := 84.0
const HEADER_GAP := 10.0
const PORTRAIT_SIZE := Vector2(56, 56)
const HEALTH_BAR_SIZE := Vector2(220, 10)
const HEALTH_COLOR := Color(0.3, 0.8, 0.35)
const FRIEND_COLOR := Color(0.55, 0.8, 1.0)
const FOE_COLOR := Color(1.0, 0.5, 0.42)
const STANCE_COLOR := Color(1.0, 0.78, 0.2)

var _unit: Unit
var _client: MatchClient
## Whose unit it is, for their skills and experience; null for the computer's. Another
## player's is a copy, given here what the battle has earned them ([method _catch_up]).
var _who: Character
var _is_own := false
var _given := 0
## The skill points the Skills tab was last drawn with.
var _points_shown := 0
var _skills: SkillsPage
var _side_line: Label
var _stance: Label
var _health: Label
var _health_bar: ProgressBar
var _close: Button
var _stats: UnitStatsPage
var _gear: UnitGearPage


func _init(unit: Unit, squad: PlayerSquad) -> void:
	super()
	_unit = unit
	_client = squad.client
	_is_own = unit in squad.members
	_who = unit.character
	if _who != null and not _is_own:
		_who = _who.duplicate() as Character
	_catch_up()
	var player: Dictionary = _client.start.sides[unit.state.side]

	tabs.offset_top = HEADER_HEIGHT + HEADER_GAP
	_root.add_child(_header("" if player.ai else str(player.name)))
	_stats = UnitStatsPage.new(unit, _client, _who)
	tabs.add_child(_stats)
	_gear = UnitGearPage.new(unit)
	tabs.add_child(_gear)
	if _who != null:
		_skills = SkillsPage.new()
		_skills.read_only = true
		tabs.add_child(_skills)
		_show_skills()
	else:
		tabs.add_child(_no_skills())

	for changing: Signal in [
		unit.health_changed, unit.actions_changed, unit.rounds_changed, unit.reactions_changed,
	]:
		changing.connect(_on_changed.unbind(2))
	for changing: Signal in [
		unit.overwatch_changed, unit.hunker_changed, unit.shield_changed, unit.stun_changed, unit.mark_changed,
		unit.aim_changed, unit.all_out_changed, unit.dying_changed,
	]:
		changing.connect(_on_changed.unbind(1))
	unit.downed.connect(_on_changed)
	unit.got_up.connect(_on_changed)
	unit.died.connect(close)


func open() -> void:
	showing = self
	super()


func close() -> void:
	if showing == self:
		showing = null
	super()


func _exit_tree() -> void:
	close()


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if not is_open() or get_viewport().is_input_handled():
		return
	if (
		event.is_action_pressed(&"unit_info") or event.is_action_pressed(&"cancel_action")
		or event.is_action_pressed(&"pause_menu")
	):
		get_viewport().set_input_as_handled()
		close()


# The other player's game goes on, and so does the server, which may be in this one.
func _stops_game() -> bool:
	return not Campaign.is_online()


func _process(delta: float) -> void:
	super(delta)
	_close.visible = not InputDevice.gamepad
	if is_open() and is_instance_valid(_unit) and _unit.is_fogged():
		close()


func _refresh() -> void:
	_health.text = "%d / %d HP" % [_unit.health, _unit.max_health]
	_health_bar.max_value = _unit.max_health
	_health_bar.value = _unit.health
	var stances: Array[String] = []
	if _unit.is_down():
		stances.append("Down, %s" % _unit.state.dying_words())
	if _unit.hunkered or _unit.overwatching:
		stances.append("Hunkered Down" if _unit.hunkered else "On Overwatch")
	if _unit.aiming:
		stances.append("Aiming")
	if _unit.all_out:
		stances.append("All Out Attack")
	if _unit.shield_raised:
		stances.append("Shield Raised")
	_stance.text = ", ".join(stances)
	_catch_up()
	_stats.refresh()
	_gear.refresh()
	if _skills != null and _who.skill_points != _points_shown:
		_show_skills()


## Gives another player's character what the battle has earned them since they were
## last given any. One of the player's own has it already ([Campaign]).
func _catch_up() -> void:
	if _who == null or _is_own:
		return
	var earned: int = _client.known[_unit.state.id].experience
	_who.gain_experience(earned - _given)
	_given = earned


func _show_skills() -> void:
	_points_shown = _who.skill_points
	_skills.show_character(_who)


func _on_changed() -> void:
	if is_open():
		_refresh()


## Who they are and whose, and on the right how they stand.
func _header(player: String) -> Control:
	var panel := PanelContainer.new()
	panel.anchor_left = MARGIN.x
	panel.anchor_right = 1.0 - MARGIN.x
	panel.anchor_top = MARGIN.y
	panel.anchor_bottom = MARGIN.y
	panel.offset_bottom = HEADER_HEIGHT
	var style := MenuStyle.box(BG_COLOR, BORDER_COLOR, 1)
	style.content_margin_right = 24
	panel.add_theme_stylebox_override(&"panel", style)
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 16)
	panel.add_child(line)

	var swatch := ColorRect.new()
	swatch.color = _unit.color
	swatch.custom_minimum_size = PORTRAIT_SIZE
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(swatch)
	if _unit.character != null and _unit.character.portrait != null:
		var portrait := TextureRect.new()
		portrait.texture = _unit.character.portrait
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
		swatch.add_child(portrait)

	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	names.add_theme_constant_override(&"separation", 0)
	line.add_child(names)
	names.add_child(MenuStyle.label(_unit.display_name, 24, ACCENT_COLOR))
	var whose := "Your Squad" if _is_own else "Enemy" if player.is_empty() else "%s's Squad" % player
	if _unit.character != null and _unit.character.unit_type != null:
		whose += ", %s" % _unit.character.unit_type.display_name
	_side_line = MenuStyle.label(whose, 16, FRIEND_COLOR if _is_own else FOE_COLOR)
	names.add_child(_side_line)

	_stance = MenuStyle.label("", 17, STANCE_COLOR)
	_stance.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_stance)

	var health := VBoxContainer.new()
	health.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	health.add_theme_constant_override(&"separation", 6)
	line.add_child(health)
	_health = MenuStyle.label("", 17)
	_health.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	health.add_child(_health)
	_health_bar = MenuStyle.bar(HEALTH_BAR_SIZE)
	var fill := StyleBoxFlat.new()
	fill.bg_color = HEALTH_COLOR
	fill.set_corner_radius_all(3)
	_health_bar.add_theme_stylebox_override(&"fill", fill)
	health.add_child(_health_bar)

	_close = MenuStyle.button("Close", Vector2(96, 36), 16)
	_close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The keyboard has Esc, and the tabs to move along.
	_close.focus_mode = Control.FOCUS_NONE
	_close.pressed.connect(close)
	line.add_child(_close)
	return panel


## In the Skills tab's place, for a unit with no skills to show.
func _no_skills() -> Control:
	var page := CenterContainer.new()
	page.name = SkillsPage.TITLE
	page.add_child(MenuStyle.label("%s has no skills." % _unit.display_name, 17, MenuStyle.CAPTION_COLOR))
	return page
