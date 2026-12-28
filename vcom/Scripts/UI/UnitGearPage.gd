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
	var medkits := _unit.medkits.size()
	for held: Array in _carried():
		var item: Item = held[1]
		var left := ""
		if item is Medkit:
			# Which of two alike has been used makes no difference.
			left = "Ready to use" if medkits > 0 else "Used this battle"
			medkits -= 1
		elif item != null and item == _unit.weapon and _unit.has_magazine():
			left = "%d of %d rounds loaded" % [_unit.rounds, _unit.magazine_size()]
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
	# Another player's character is as they were when the battle began, so a slot is
	# only as full as what the unit still has. Of two alike, the first is used first.
	var left := _unit.equipment.duplicate()
	var slots := Character.slots.duplicate()
	slots.reverse()
	for slot: Array in slots:
		var item: Item = _unit.character.get(slot[1])
		if item != null and not left.has(item):
			item = null
		left.erase(item)
		carried.push_front([slot[0], item])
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
static func numbers_of(item: Item) -> String:
	if item is Weapon:
		var weapon := item as Weapon
		var parts := ["%d damage" % weapon.damage]
		if weapon.has_magazine():
			parts.append("magazine of %d" % weapon.magazine)
			parts.append("%s to reload" % UnitAction.actions_text(weapon.reload))
		return ", ".join(parts)
	if item is Armor:
		return "+%d Defense" % (item as Armor).defense
	if item is Grenade:
		var grenade := item as Grenade
		return "%d damage, %d by %d tiles" % [grenade.damage, grenade.blast_size, grenade.blast_size]
	if item is Medkit:
		return "Heals %d HP, once a battle" % (item as Medkit).heal
	return ""
