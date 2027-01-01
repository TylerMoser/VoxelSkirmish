## HUD card for one unit: portrait, health bar, a pip per action and one per
## reaction, which light up while the unit is on overwatch. A shield over
## the portrait's corner shows while the unit is hunkered down, and another over the other
## corner, with its defense on it, while it has its own shield raised; a star over a top
## corner ([StunBadge]) while it is stunned; and over the other a green arrowhead for each free
## move it has to take ([FreeMoveBadge]). A violet ring over the middle ([MarkBadge]) says it is marked, and
## a gunsight at the middle of the left edge ([AimBadge]) that it has taken aim. A red blade at the middle of the right
## one ([AllOutBadge]) says that it has thrown everything into its attacks and nothing protects it.
## What factions' skills have going on with it stands over the card ([FactionBadges]).
##
## One that is down is grey, and says so, with how near it is to dying where its health was ([DyingPips]); up again it goes on showing that,
## smaller, along the top, for as long as it is so, and there too two chevrons ([WeakenedBadge]) if it came into the battle dying.
## Clicking it emits [signal pressed]; [member selected] highlights it.
class_name UnitCard
extends PanelContainer

signal pressed

const PORTRAIT_SIZE := Vector2(72, 72)
## Gap between pips. With 14px pips, three actions and a reaction come to
## 71px, inside the portrait's width, so the pips never widen the card; any more of
## them are drawn smaller and closer, to come to no more than that ([method _fit_pips]).
const PIP_GAP := 5
const TIGHT_PIP_GAP := 3
const PIP_SIZE := 14
## Between the card's edge and the portrait.
const CARD_MARGIN := 6.0
## How far in from the portrait's bottom-right corner the hunker shield sits.
const BADGE_INSET := 3.0

const BG_COLOR := Color(0.1, 0.11, 0.15, 0.85)
const BORDER_COLOR := Color(0.3, 0.32, 0.4)
const SELECTED_BG_COLOR := Color(0.18, 0.19, 0.25, 0.95)
const SELECTED_BORDER_COLOR := Color(1.0, 0.9, 0.55)
## What the portrait of somebody down turns to, and how far: they are still to be made out.
const DOWN_COLOR := Color(0.16, 0.16, 0.18)
const DOWN_SHARE := 0.72
const DOWN_FONT_SIZE := 17

var unit: Unit

var selected := false:
	set(value):
		selected = value
		_update_style()

var _style: StyleBoxFlat
var _portrait: Portrait
## Over the portrait, under every badge, while the unit is down.
var _down_shade: ColorRect
var _health_bar: ProgressBar
var _budget_row: HBoxContainer
var _pips: HBoxContainer
var _reactions: HBoxContainer
var _hunker_badge: HunkerBadge
var _shield_badge: HunkerBadge
var _stun_badge: StunBadge
var _free_moves: FreeMoveBadge
var _mark_badge: MarkBadge
var _aim_badge: AimBadge
var _all_out_badge: AllOutBadge
var _faction_badges: FactionBadges
var _down_label: Label
## How near it is to dying: in its health's place while it is down, and small over the portrait while it is up.
var _dying: DyingPips
var _dying_still: DyingPips
var _weakened_badge: WeakenedBadge


func _init() -> void:
	mouse_default_cursor_shape = CURSOR_POINTING_HAND

	_style = StyleBoxFlat.new()
	_style.set_corner_radius_all(4)
	# Fixed margins, so the thicker selected border does not shift the layout.
	_style.set_content_margin_all(CARD_MARGIN)
	add_theme_stylebox_override(&"panel", _style)
	_update_style()

	# Children ignore the mouse so every click on the card reaches the card.
	var column := VBoxContainer.new()
	column.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 6)
	add_child(column)

	_portrait = Portrait.new(PORTRAIT_SIZE.x)
	column.add_child(_portrait)
	_down_shade = ColorRect.new()
	_down_shade.color = Color(DOWN_COLOR, DOWN_SHARE)
	_down_shade.mouse_filter = MOUSE_FILTER_IGNORE
	_down_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_down_shade.visible = false
	_portrait.add_child(_down_shade)

	# Over the portrait rather than beside the pips, so it never widens the
	# card.
	_hunker_badge = HunkerBadge.new()
	_hunker_badge.position = PORTRAIT_SIZE - _hunker_badge.size - Vector2(BADGE_INSET, BADGE_INSET)
	_hunker_badge.visible = false
	_portrait.add_child(_hunker_badge)
	_shield_badge = HunkerBadge.new()
	_shield_badge.words = "+0"
	_shield_badge.position = Vector2(BADGE_INSET, PORTRAIT_SIZE.y - _shield_badge.size.y - BADGE_INSET)
	_shield_badge.visible = false
	_portrait.add_child(_shield_badge)
	_stun_badge = StunBadge.new()
	_stun_badge.position = Vector2(PORTRAIT_SIZE.x - _stun_badge.size.x - BADGE_INSET, BADGE_INSET)
	_stun_badge.visible = false
	_portrait.add_child(_stun_badge)
	_free_moves = FreeMoveBadge.new()
	_free_moves.position = Vector2(BADGE_INSET, BADGE_INSET)
	_portrait.add_child(_free_moves)
	_mark_badge = MarkBadge.new()
	_mark_badge.position = ((PORTRAIT_SIZE - _mark_badge.size) * 0.5).round()
	_mark_badge.visible = false
	_portrait.add_child(_mark_badge)
	_aim_badge = AimBadge.new()
	_aim_badge.position = Vector2(1.0, roundf((PORTRAIT_SIZE.y - _aim_badge.size.y) * 0.5) - 2.0)
	_aim_badge.visible = false
	_portrait.add_child(_aim_badge)
	_all_out_badge = AllOutBadge.new()
	_all_out_badge.position = Vector2(PORTRAIT_SIZE.x - _all_out_badge.size.x - 1.0, _aim_badge.position.y)
	_all_out_badge.visible = false
	_portrait.add_child(_all_out_badge)
	_faction_badges = FactionBadges.new()
	_faction_badges.visible = false
	_portrait.add_child(_faction_badges)

	_down_label = MenuStyle.label("Down", DOWN_FONT_SIZE, DyingPips.COLOR)
	_down_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_down_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_down_label.mouse_filter = MOUSE_FILTER_IGNORE
	_down_label.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_down_label.visible = false
	_portrait.add_child(_down_label)
	_dying_still = DyingPips.new(Vector2(PORTRAIT_SIZE.x, 4.0))
	_dying_still.position = Vector2(0.0, 5.0)
	_dying_still.visible = false
	_portrait.add_child(_dying_still)
	_weakened_badge = WeakenedBadge.new()
	_weakened_badge.position = Vector2(roundf((PORTRAIT_SIZE.x - _weakened_badge.size.x) * 0.5), 12.0)
	_weakened_badge.visible = false
	_portrait.add_child(_weakened_badge)

	_health_bar = ProgressBar.new()
	_health_bar.custom_minimum_size = Vector2(PORTRAIT_SIZE.x, 8)
	_health_bar.show_percentage = false
	_health_bar.step = 1.0
	_health_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_health_bar.add_theme_stylebox_override(&"background", _bar_style(Color(0.2, 0.08, 0.08)))
	_health_bar.add_theme_stylebox_override(&"fill", _bar_style(Color(0.3, 0.8, 0.35)))
	column.add_child(_health_bar)
	_dying = DyingPips.new(_health_bar.custom_minimum_size)
	_dying.visible = false
	column.add_child(_dying)

	# The actions and the reactions are spaced as one row: the gap between the
	# last action and the first reaction is the same as the gap between actions.
	_budget_row = HBoxContainer.new()
	_budget_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_budget_row.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(_budget_row)

	_pips = HBoxContainer.new()
	_pips.mouse_filter = MOUSE_FILTER_IGNORE
	_budget_row.add_child(_pips)
	_reactions = HBoxContainer.new()
	_reactions.mouse_filter = MOUSE_FILTER_IGNORE
	_budget_row.add_child(_reactions)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		accept_event()
		pressed.emit()


## Shows [param target] on this card and follows its health and actions.
func bind(target: Unit) -> void:
	unit = target
	unit.downed.connect(_show_condition)
	unit.got_up.connect(_show_condition)
	unit.dying_changed.connect(_show_condition.unbind(1))
	unit.health_changed.connect(_on_health_changed)
	unit.actions_changed.connect(_on_actions_changed)
	unit.reactions_changed.connect(_on_reactions_changed)
	unit.overwatch_changed.connect(_on_overwatch_changed)
	unit.hunker_changed.connect(_on_hunker_changed)
	unit.aim_changed.connect(_on_aim_changed)
	unit.all_out_changed.connect(_on_all_out_changed)
	unit.shield_changed.connect(_on_shield_changed)
	unit.stun_changed.connect(_on_stun_changed)
	unit.mark_changed.connect(_on_mark_changed)
	unit.faction_changed.connect(_on_faction_changed)
	unit.died.connect(_on_died)
	_on_health_changed(unit.health, unit.max_health)
	_on_actions_changed(unit.actions_remaining, unit.actions_per_turn)
	_on_reactions_changed(unit.reactions, unit.reactions_per_turn)
	_on_overwatch_changed(unit.overwatching)
	_on_hunker_changed(unit.hunkered)
	_on_aim_changed(unit.aiming)
	_on_all_out_changed(unit.all_out)
	_on_shield_changed(unit.shield_raised)
	_on_stun_changed(unit.stunned)
	_on_mark_changed(not unit.marks.is_empty())
	_on_faction_changed()
	_show_condition()


## Where it is on the screen, with whatever stands over it.
func whole_rect() -> Rect2:
	var rect := get_global_rect()
	return rect.merge(_faction_badges.get_global_rect()) if _faction_badges.visible else rect


## The card goes with the unit. It leaves the row at once rather than at the
## end of the frame, so nothing walking the row meets a card whose unit has
## been freed.
func _on_died() -> void:
	unit = null
	get_parent().remove_child(self)
	queue_free()


func _update_style() -> void:
	_style.bg_color = SELECTED_BG_COLOR if selected else BG_COLOR
	_style.border_color = SELECTED_BORDER_COLOR if selected else BORDER_COLOR
	_style.set_border_width_all(2 if selected else 1)


## Shows whether it is up, down or on its way to dying.
func _show_condition() -> void:
	var down := unit.is_down()
	_portrait.show_unit(unit)
	_down_shade.visible = down
	_down_label.visible = down
	_health_bar.visible = not down
	_dying.visible = down
	_dying.dying = unit.state.dying
	_dying_still.dying = unit.state.dying
	_dying_still.visible = not down and unit.state.dying > 0
	_weakened_badge.visible = not down and unit.state.weakened
	mouse_default_cursor_shape = CURSOR_ARROW if down else CURSOR_POINTING_HAND
	_update_tooltip()


func _on_health_changed(health: int, max_health: int) -> void:
	_health_bar.max_value = max_health
	_health_bar.value = health


func _on_actions_changed(remaining: int, per_turn: int) -> void:
	while _pips.get_child_count() < per_turn:
		_pips.add_child(ActionPip.new())
	while _pips.get_child_count() > per_turn:
		var extra := _pips.get_child(_pips.get_child_count() - 1)
		_pips.remove_child(extra)
		extra.queue_free()
	_fit_pips()
	# Spent actions fill in from the left, so the ones still to use sit next to
	# the reactions.
	var spent := per_turn - remaining
	for i in per_turn:
		(_pips.get_child(i) as ActionPip).available = i >= spent
	# Told of with the actions: they are what it has left to do things with too.
	_free_moves.count = unit.free_moves
	_update_tooltip()


func _on_reactions_changed(left: int, per_turn: int) -> void:
	fill_reactions(_reactions, left, per_turn, unit.overwatching)
	_fit_pips()


func _on_overwatch_changed(watching: bool) -> void:
	fill_reactions(_reactions, unit.reactions, unit.reactions_per_turn, watching)


## Has [param row] show [param per_turn] of them, [param left] of those still to spend, the first ones, and held
## for overwatch if [param is_readied].
static func fill_reactions(row: Container, left: int, per_turn: int, is_readied: bool) -> void:
	# Never fewer than it has.
	per_turn = maxi(per_turn, left)
	while row.get_child_count() < per_turn:
		row.add_child(ReactionPip.new())
	while row.get_child_count() > per_turn:
		var extra := row.get_child(row.get_child_count() - 1)
		row.remove_child(extra)
		extra.queue_free()
	for index in per_turn:
		var pip := row.get_child(index) as ReactionPip
		pip.available = index < left
		pip.readied = is_readied


## Sizes the pips, however many there are, to come to no more than the portrait's width.
func _fit_pips() -> void:
	var pips := _pips.get_children() + _reactions.get_children()
	var gap := PIP_GAP
	var across := PIP_SIZE
	if pips.size() * PIP_SIZE + (pips.size() - 1) * gap > PORTRAIT_SIZE.x:
		gap = TIGHT_PIP_GAP
		across = mini(PIP_SIZE, floori((PORTRAIT_SIZE.x - (pips.size() - 1) * gap) / pips.size()))
	for row: HBoxContainer in [_budget_row, _pips, _reactions]:
		row.add_theme_constant_override(&"separation", gap)
	for pip: ActionPip in pips:
		pip.custom_minimum_size = Vector2.ONE * across


func _on_hunker_changed(hunkered: bool) -> void:
	_hunker_badge.visible = hunkered


func _on_aim_changed(aiming: bool) -> void:
	_aim_badge.visible = aiming
	_update_tooltip()


func _on_all_out_changed(all_out: bool) -> void:
	_all_out_badge.visible = all_out
	_update_tooltip()


func _on_shield_changed(raised: bool) -> void:
	_shield_badge.words = "+%d" % unit.state.raised_defense()
	_shield_badge.visible = raised


func _on_stun_changed(stunned: bool) -> void:
	_stun_badge.visible = stunned
	_update_tooltip()


func _on_mark_changed(marked: bool) -> void:
	_mark_badge.visible = marked
	_update_tooltip()


func _on_faction_changed() -> void:
	_faction_badges.show_unit(unit)
	# Just clear of the card's top edge, however many rows of them there are.
	_faction_badges.position = Vector2(0.0, -CARD_MARGIN - 3.0 - _faction_badges.size.y)
	_update_tooltip()


func _update_tooltip() -> void:
	tooltip_text = unit.display_name
	if unit.state.dying > 0:
		tooltip_text += "\n%s%s" % ["Down. " if unit.is_down() else "", unit.state.dying_words()]
	if unit.state.weakened:
		tooltip_text += "\n" + WeakenedBadge.words()
	if unit.stunned:
		tooltip_text += "\nStunned: %d fewer action next turn" % Battle.STUN_ACTIONS
	if unit.aiming:
		tooltip_text += "\nAiming: shots +%d to hit until they move" % unit.state.aim_bonus()
	if unit.all_out:
		tooltip_text += "\nAll Out Attack: no Armor, Defense, Evasion or cover until next turn" + (
			"\nTheir strikes do double damage this turn" if unit.state.doubling else "")
	for side: int in unit.marks:
		tooltip_text += "\nMarked: enemies attack at %s" % MarkBadge.words(unit.marks[side])
	for line in FactionBadges.lines_of(unit):
		tooltip_text += "\n" + line
	if unit.free_moves > 0:
		tooltip_text += "\n%s left this turn" % FreeMoveBadge.words(unit.free_moves)


static func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(2)
	return style
