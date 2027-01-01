## Those who could shoot at whoever is lined up as well, for one with the skill to ask them ([Assist]), along the bottom of
## the [AttackPanel]: a chip each with their chance to hit, the ones asked edged in the menus' accent and numbered in the
## order they fire in. Under them is what makes up the chance of each that is asked and what its shot would do, as the panel
## has it of the first shot.
##
##   Ask, or not - click a chip; or R, X on the gamepad, for one choice of them after another, the most first.
##
## It only shows them: who is asked is the [ShootAction]'s to keep.
class_name AssistList
extends VBoxContainer

## The chip of the unit called [param id] was clicked.
signal clicked(id: int)

const ACCENT_COLOR := Color(1.0, 0.9, 0.55)
const TEXT_COLOR := Color(0.85, 0.86, 0.9)
const SUM_COLOR := Color(0.7, 0.72, 0.78)
const FONT_SIZE := 14
const SUM_SIZE := 13
const CHIP_GAP := 6

var _rule: ColorRect
var _heading: Label
var _key: KeyCap
var _glyph: ButtonGlyph
var _chips: HFlowContainer
var _sums: VBoxContainer


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	add_theme_constant_override(&"separation", 4)
	_rule = ColorRect.new()
	_rule.color = Color(0.3, 0.32, 0.4)
	_rule.custom_minimum_size.y = 1.0
	_rule.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_rule)
	var line := HBoxContainer.new()
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 8)
	add_child(line)
	_key = KeyCap.new(KeyCap.label_of(&"ask_assist"))
	line.add_child(_key)
	_glyph = ButtonGlyph.new(&"X")
	_glyph.size_flags_vertical = SIZE_SHRINK_CENTER
	line.add_child(_glyph)
	_heading = MenuStyle.label("", FONT_SIZE, TEXT_COLOR)
	_heading.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_child(_heading)
	_chips = HFlowContainer.new()
	_chips.mouse_filter = MOUSE_FILTER_IGNORE
	_chips.size_flags_horizontal = SIZE_EXPAND_FILL
	_chips.add_theme_constant_override(&"h_separation", CHIP_GAP)
	_chips.add_theme_constant_override(&"v_separation", CHIP_GAP)
	line.add_child(_chips)
	_sums = VBoxContainer.new()
	_sums.mouse_filter = MOUSE_FILTER_IGNORE
	_sums.add_theme_constant_override(&"separation", 0)
	add_child(_sums)


func _ready() -> void:
	InputDevice.watch(_on_device_changed)
	_on_device_changed(InputDevice.gamepad)


func _on_device_changed(gamepad: bool) -> void:
	_key.visible = not gamepad
	_glyph.visible = gamepad


## Shows [param offers], everyone [param asker] could ask, those of them in [param chosen], by their ids and in the order
## they fire, as asked. Nothing at all with nobody to ask.
func show_offers(asker: Combatant, offers: Array[Assist], chosen: Array[int]) -> void:
	visible = not offers.is_empty()
	for old in _chips.get_children() + _sums.get_children():
		old.get_parent().remove_child(old)
		old.queue_free()
	if not visible:
		return
	var most := asker.most_assists()
	_heading.text = "Assist" if most == 1 else "Assist, up to %d" % most
	var sight := LineOfSight.new(asker.on)
	for offer in offers:
		var place := chosen.find(offer.unit.id)
		var chip := Chip.new(offer, place, chosen.size() > 1)
		chip.tooltip_text = sum_of(sight, asker, offer)
		chip.pressed.connect(clicked.emit.bind(offer.unit.id))
		_chips.add_child(chip)
	for id in chosen:
		for offer in offers:
			if offer.unit.id == id:
				var words := MenuStyle.paragraph(sum_of(sight, asker, offer), SUM_SIZE, SUM_COLOR)
				words.mouse_filter = MOUSE_FILTER_IGNORE
				_sums.add_child(words)


## What makes up the chance of [param offer], one [param asker] could ask for, and what it would do, in a line.
static func sum_of(sight: LineOfSight, asker: Combatant, offer: Assist) -> String:
	var terms := PackedStringArray()
	for term in offer.estimate.terms:
		terms.append("%s %s" % [term.label, str(term.value) if terms.is_empty() else "%+d" % term.value])
	if offer.estimate.odds.size() > 1:
		terms.append("then %s" % offer.estimate.later_odds())
	var from_others := sight.help_near(offer.unit, Abilities.CROSSFIRE) + asker.assist_damage()
	var each := offer.shot.target.damage_range(Blow.of_shot(offer.unit, offer.shot, false, from_others))
	var burst := ""
	if offer.estimate.odds.size() > 1:
		# What skills add is for the first round alone.
		var after := offer.shot.target.damage_range(Blow.of_shot(offer.unit, offer.shot, false, 0, true))
		burst = " a round" if after == each else ", then %s a round" % Blow.words(after)
	return "%s: %s.  %s damage%s%s%s" % [
		offer.unit.display_name, ", ".join(terms), Blow.words(each), burst,
		" (+%d Concentrated Fire)" % asker.assist_damage() if asker.assist_damage() > 0 else "",
		", for no reaction" if asker.asks_for_nothing() else ""]


## One of them: a small box with their portrait, name and chance.
class Chip extends PanelContainer:
	signal pressed

	const BG_COLOR := Color(0.16, 0.17, 0.22, 0.95)
	const HOVER_COLOR := Color(0.24, 0.26, 0.33, 0.95)
	const BORDER_COLOR := Color(0.38, 0.4, 0.48)
	const PORTRAIT_SIZE := 24.0

	var _style := StyleBoxFlat.new()

	func _init(offer: Assist, place: int, numbered: bool) -> void:
		# The right button is left for whoever goes back on it.
		mouse_filter = MOUSE_FILTER_PASS
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		var asked := place >= 0
		_style.bg_color = BG_COLOR
		_style.border_color = ACCENT_COLOR if asked else BORDER_COLOR
		_style.set_border_width_all(2 if asked else 1)
		_style.set_corner_radius_all(4)
		_style.content_margin_left = 3
		_style.content_margin_right = 7
		_style.content_margin_top = 3
		_style.content_margin_bottom = 3
		add_theme_stylebox_override(&"panel", _style)
		var line := HBoxContainer.new()
		line.mouse_filter = MOUSE_FILTER_IGNORE
		line.add_theme_constant_override(&"separation", 6)
		add_child(line)
		var portrait := Portrait.new(PORTRAIT_SIZE)
		portrait.show_look(offer.unit.figure, offer.unit.livery, offer.unit.color)
		line.add_child(portrait)
		var named := "%d. %s" % [place + 1, offer.unit.display_name] if asked and numbered else offer.unit.display_name
		for words: Array in [
			[named, ACCENT_COLOR if asked else TEXT_COLOR],
			["%d%%" % offer.estimate.chance, TargetPanel.chance_color(offer.estimate.chance)],
		]:
			var label := MenuStyle.label(words[0], FONT_SIZE, words[1])
			label.mouse_filter = MOUSE_FILTER_IGNORE
			line.add_child(label)
		mouse_entered.connect(_on_hovered.bind(true))
		mouse_exited.connect(_on_hovered.bind(false))

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
			accept_event()
			pressed.emit()

	func _on_hovered(over: bool) -> void:
		if over and not InputDevice.gamepad:
			Sounds.play(&"menu_hover")
		_style.bg_color = HOVER_COLOR if over else BG_COLOR
