## The [UnitInfoScreen]'s Equipment tab: a card for each of the unit's equipment slots,
## or for a unit with none of what it carries, each saying what the item is, its
## numbers, and what this battle has left of it.
class_name UnitGearPage
extends ScrollPage

const COLUMNS := 3
const GAP := 14
const CARD_HEIGHT := 120.0
const LEFT_COLOR := Color(0.55, 0.8, 1.0)

var _unit: Unit
var _grid: GridContainer


func _init(unit: Unit) -> void:
	super("Equipment")
	_unit = unit
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override(&"h_separation", GAP)
	_grid.add_theme_constant_override(&"v_separation", GAP)
	show_content(_grid)


## Lays the cards out again, for how things stand now.
func refresh() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	var gun := 0
	var kit := 0
	var thrown := 0
	# What is left for anybody: there may be more for somebody with the skill for it.
	var most := _unit.state.medkit_uses()
	for held: Array in _carried():
		var item: Item = held[1]
		var left := ""
		if item is Medkit:
			# In the order they are carried in, as the guns are below.
			var used: int = _unit.state.medkits_used[kit] if kit < _unit.state.medkits_used.size() else 0
			var here := maxi(most - used, 0)
			kit += 1
			if most > 1:
				left = "%d of %d uses left" % [here, most]
			else:
				left = "Ready to use" if here > 0 else "Used this battle"
		elif item is Grenade:
			var throws := _unit.state.throws_left_of(thrown)
			thrown += 1
			if _unit.state.grenade_uses() > 1:
				left = "%d of %d throws left" % [throws, _unit.state.grenade_uses()]
			else:
				left = "Ready to throw" if throws > 0 else "Thrown this battle"
		elif item is Weapon and gun < _unit.guns.size() and item == _unit.guns[gun]:
			# In the order they are carried in, so of two alike this is the one held here.
			if _unit.has_magazine(gun):
				left = "%d of %d %s loaded" % [
					_unit.rounds_in(gun), _unit.magazine_size(gun), _unit.guns[gun].shots_name()]
			gun += 1
		_grid.add_child(_card(held[0], item, left))
	# A lone card is as wide as it would be beside others.
	while _grid.get_child_count() < COLUMNS:
		var blank := Control.new()
		blank.size_flags_horizontal = SIZE_EXPAND_FILL
		_grid.add_child(blank)


## What is shown, each as the name of where it is kept and the [Item], or null for an
## empty slot.
func _carried() -> Array:
	var carried := []
	if _unit.character == null:
		for item in _unit.equipment:
			carried.append(["Armor" if item is Armor else "Weapon" if item is Weapon else "Item", item])
		return carried if not carried.is_empty() else [["Weapon", null]]
	for slot: Array in Character.slots:
		carried.append([slot[0], _unit.character.get(slot[1])])
	return carried


func _card(title: String, item: Item, left: String) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size.y = CARD_HEIGHT
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	var style := MenuStyle.box(MenuStyle.BG_COLOR, MenuStyle.BORDER_COLOR, 1)
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	card.add_theme_stylebox_override(&"panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 3)
	card.add_child(column)
	column.add_child(MenuStyle.label(title, 13, MenuStyle.MUTED_COLOR))
	if item == null:
		column.add_child(MenuStyle.label("Empty", 18, MenuStyle.DISABLED_COLOR))
		return card
	column.add_child(MenuStyle.label(item.display_name, 18, MenuStyle.ACCENT_COLOR))
	var numbers := numbers_of(item)
	if not numbers.is_empty():
		column.add_child(MenuStyle.paragraph(numbers, 15, MenuStyle.TEXT_COLOR))
	if not left.is_empty():
		column.add_child(MenuStyle.label(left, 15, LEFT_COLOR))
	if not item.description.is_empty():
		column.add_child(MenuStyle.paragraph(item.description, 14, MenuStyle.CAPTION_COLOR))
	return card


## What [param item] comes to in the rules, in a line; empty for a kind with nothing
## to count.
func numbers_of(item: Item) -> String:
	if item is Shield:
		var shield := item as Shield
		return "+%d Defense while raised" % shield.raised_defense + (
			", hunker down anywhere" if shield.hunker_anywhere else "")
	if item is Weapon:
		var weapon := item as Weapon
		var again := ""
		if weapon.additional_attack_actions > 0:
			again = " (+%d after the first each turn)" % weapon.additional_attack_actions
		var blow := Blow.new(weapon.damage, 0, weapon.spread)
		blow.added = _unit.state.firepower(weapon)
		var damage := Blow.words(blow.span())
		var parts := ["%s damage" % damage]
		if weapon.has_tag(Item.MELEE) and weapon.strike_bonus != 0:
			parts.append("%+d%% to hit" % weapon.strike_bonus)
		if weapon.armor_piercing > 0:
			parts.append("AP %d" % weapon.armor_piercing)
		if weapon.rounds > 1:
			var plain := Blow.words(Blow.new(weapon.damage, 0, weapon.spread).span())
			parts = ["%d rounds of %s damage" % [weapon.rounds, plain] + (
				", +%d for the first" % blow.added if blow.added > 0 else "")]
		if weapon.has_tag(Item.GUN):
			parts.append("%s to shoot%s" % [UnitAction.actions_text(weapon.shoot), again])
			var lost := "-%d%% to hit" % weapon.aim_drop
			if weapon.damage_drop > 0:
				lost += " and -%d damage" % weapon.damage_drop
			parts.append("%s every %d tiles" % [lost, Weapon.DISTANCE_STEP])
			if weapon.damage_drop > 0:
				parts.append("range under %d tiles" % int(weapon.reach()))
		else:
			parts.append("%s to strike%s" % [UnitAction.actions_text(weapon.strike), again])
		if weapon.crit_chance > 0:
			parts.append("%d%% critical" % weapon.crit_chance)
		if not weapon.rules().is_empty():
			parts.append(weapon.rule_names())
		if weapon.has_magazine():
			parts.append("magazine of %d%s" % [weapon.magazine, " bursts" if weapon.rounds > 1 else ""])
			parts.append("%s to reload" % UnitAction.actions_text(weapon.reload))
		if weapon.two_handed:
			parts.push_front("Two-handed")
		return ", ".join(parts)
	if item is Armor:
		var armor := item as Armor
		var parts := ["%d Armor" % armor.armor_value]
		if armor.move_penalty > 0:
			parts.append("-%d Move" % armor.move_penalty)
		if armor.later_move_penalty > 0:
			parts.append("-%d Move after the first each turn" % armor.later_move_penalty)
		return ", ".join(parts)
	if item is Grenade:
		var grenade := item as Grenade
		return "%s damage, %d by %d tiles, thrown up to %d tiles" % [
			Blow.words(Blow.of_blast(grenade, _unit.state).span()), grenade.blast_size, grenade.blast_size,
			_unit.state.throw_range()]
	if item is Medkit:
		var most := _unit.state.medkit_uses()
		var text := "Heals %d HP, %s a battle" % [
			_unit.state.heal_with(item as Medkit), "once" if most == 1 else "%d times" % most]
		var reach := _unit.state.medkit_skill(Abilities.LONG_TOSS)
		return text + (", up to %d tiles away" % reach if reach > 0 else "")
	return ""
