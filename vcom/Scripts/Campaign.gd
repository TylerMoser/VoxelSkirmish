## The state that outlives any one battle: who is on the roster, what the party
## holds and what each of them has equipped, and the party's gold. An autoload,
## so the menus and combat read and change the same thing, and so saving has one
## place to look.
##
## Equipment moves only through [method equip] and [method unequip], which
## keep every item either in the inventory or on a character, never both, and
## skills are learned through [method learn].
##
## Battles are fought by the first characters on the roster, up to
## [constant SQUAD_SIZE] of them ([method squad]), and what happens to them there
## stays with them: their wounds are written on the character as they are hit, a
## grenade they throw is gone from their gear for good ([method use_up]), and one
## who dies is taken off the roster ([method lose]).
##
## The game opens straight into a battle and is over with it: nothing leads from
## one battle to the next yet, so equipment and skills, which hold still during
## a battle, cannot be changed in play until something does.
extends Node

const STARTING_ROSTER := preload("res://Resources/StartingRoster.tres")
const STARTING_INVENTORY := preload("res://Resources/StartingInventory.tres")
const STARTING_GOLD := 100
## The most characters a battle takes: one per [SquadStart] a combat map has.
const SQUAD_SIZE := 4

## Who is on the roster is the campaign's to change; the characters in it are
## the same resources the combat maps' units point at, so they stay linked.
var roster: Roster = _copy_roster(STARTING_ROSTER)
## A copy of [constant STARTING_INVENTORY]: its stacks are the campaign's to
## change, its items are the shared resources.
var inventory: Inventory = STARTING_INVENTORY.duplicate_deep()
## The whole party's gold, one purse. Won battles earn it (see
## [member TurnManager.victory_gold]), and so do coins and skills; nothing
## spends it yet.
var gold := STARTING_GOLD
## Whether a battle is being fought. Set by the combat scene's [TurnManager]
## while it is in the tree. Equipment and skills cannot change during one: a
## unit took its gear when the map loaded, and would not see the change.
var in_mission := false


## Takes one [param item] out of the inventory and puts it in [param slot]
## (a name from [member Character.slots]) on [param character], returning
## whatever was there to the inventory. False, changing nothing, during a
## mission, when there is none in the inventory, or when the slot does not
## take that kind of item.
func equip(character: Character, slot: StringName, item: Item) -> bool:
	if in_mission or item == null or not is_instance_of(item, Character.slot_kind(slot)):
		return false
	if not inventory.take(item):
		return false
	var old: Item = character.get(slot)
	if old != null:
		inventory.add(old)
	character.set(slot, item)
	return true


## Returns what is in [param slot] on [param character] to the inventory and
## leaves the slot empty. False, changing nothing, during a mission or when
## the slot is already empty.
func unequip(character: Character, slot: StringName) -> bool:
	var old: Item = character.get(slot)
	if in_mission or old == null:
		return false
	inventory.add(old)
	character.set(slot, null)
	return true


## Has [param character] learn [param node] of [param source]'s skill tree for
## a skill point ([method Character.learn]). False, changing nothing, during a
## mission, as equipping is: a unit takes what its character is when the map
## loads. Also false when the character cannot learn it yet.
func learn(character: Character, source: SkillSource, node: SkillTreeNode) -> bool:
	if in_mission or character == null:
		return false
	return character.learn(source, node)


## Who fights: the first [param count] on the roster, in its order. It is who a
## combat map spawns ([PlayerSquad]).
func squad(count := SQUAD_SIZE) -> Array[Character]:
	return roster.characters.slice(0, maxi(count, 0))


## Takes [param item], used up in battle, off [param character] for good: out
## of the first of their slots holding it, and not back into the inventory, as
## a grenade goes once it is thrown. Like [method lose] it works during a
## battle, which [method unequip] refuses. False, changing nothing, when they
## have none equipped.
func use_up(character: Character, item: Item) -> bool:
	if item == null:
		return false
	for slot in Character.slots:
		if character.get(slot[1]) == item:
			character.set(slot[1], null)
			return true
	return false


## Takes [param character], killed in battle, off the roster for good. What
## they had equipped goes back to the inventory, whatever the battle's
## outcome. Beside [method use_up], this is the one way gear leaves a
## character during a battle, which [method unequip] refuses: the unit that
## took it is gone.
func lose(character: Character) -> void:
	if not roster.characters.has(character):
		return
	roster.characters.erase(character)
	for slot in Character.slots:
		var item: Item = character.get(slot[1])
		if item != null:
			inventory.add(item)
			character.set(slot[1], null)


static func _copy_roster(from: Roster) -> Roster:
	var copy := Roster.new()
	copy.characters = from.characters.duplicate()
	return copy
