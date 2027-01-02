## What one of the computer's units brings to a battle, slot by slot as a [Character] has them: one of the few an
## [EnemyType] draws from.
##
## It is held to what a player's own are: one two-handed weapon at the most, and nothing in a slot of another kind. What
## it is all worth is only for whoever balances it ([method price]): about what the unit itself costs to hire, so that the
## dearer types are the better armed (the user's, 2027-01-01).
class_name Loadout
extends Resource

## What to call it, for whoever edits it. Nothing shows it.
@export var display_name := ""
## How often it is drawn beside the others of its type.
@export_range(0.0, 10.0, 0.1) var weight := 1.0

@export_group("Equipment")
@export var armor: Armor
## The unit begins a battle with the first gun of the two in hand, this one first.
@export var weapon_1: Weapon
@export var weapon_2: Weapon
@export var item_1: BattleItem
@export var item_2: BattleItem
@export var item_3: BattleItem


## Puts all of it on [param whom], who has nothing on.
func put_on(whom: Character) -> void:
	for slot: Array in Character.slots:
		whom.set(slot[1], get(slot[1]))


## Whether there is a shield in it, of which the computer's units have only so many between them
## ([code]Campaign.MOST_ENEMY_SHIELDS[/code]).
func has_shield() -> bool:
	return weapon_1 is Shield or weapon_2 is Shield


## What it would cost in the shop.
func price() -> int:
	var gold := 0
	for slot: Array in Character.slots:
		var item := get(slot[1]) as Item
		gold += item.price if item != null else 0
	return gold
