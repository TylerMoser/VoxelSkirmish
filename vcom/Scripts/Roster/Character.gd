## Someone on the player's roster, who they are between battles. A squad
## [Unit] in a combat map points at one ([member Unit.character]) and takes
## its name, colour and stats from it.
##
## Unlike an [Item] a character is state: it gathers experience, wounds and
## gear. The roster and the units share it, so a change to one shows in the
## other, and [RosterStore] saves it with its roster.
##
## The unit types a [Faction] has for hire are characters too, but only to copy
## ([method hire]): those are never changed.
class_name Character
extends Resource

## What [member experience] counts up to: reaching it turns it into a skill
## point (see [method gain_experience]). The Details page's bar fills to it.
const EXPERIENCE_TO_LEVEL := 100
## The most [member dying] can be: past it they are dead, and gone for good.
const DYING_LIMIT := 5
## The part of their most health everybody on a roster gets back after a battle, rounded up
## ([method heal_after_battle]).
const HEALED_AFTER_BATTLE := 0.5
## Every equipment slot, in the order shown: its title, the property holding
## it, and the kind of [Item] it takes. Static rather than a constant, which
## cannot hold a class. Not to be changed.
static var slots := [
	["Armor", &"armor", Armor],
	["Weapon 1", &"weapon_1", Weapon],
	["Weapon 2", &"weapon_2", Weapon],
	["Item 1", &"item_1", BattleItem],
	["Item 2", &"item_2", BattleItem],
	["Item 3", &"item_3", BattleItem],
]
## Every skill tree a character has, in the order the Skills page shows them:
## its title, which heads its column while the character has none, and the
## property holding the [SkillSource] that gives it. A new kind of tree is a
## row here and a property.
const TREES := [
	["Faction", &"faction_tree"],
	["Unit", &"unit_tree"],
	["Main Class", &"main_class"],
	["Multi-Class", &"multi_class"],
]
## The two of [constant TREES] that hold a [CharacterClass], which the player
## chooses ([method take_class]); the rest come with their unit type.
const CLASS_SLOTS: Array[StringName] = [&"main_class", &"multi_class"]

@export var display_name := ""
## What they are told apart by from others who look the same: it is behind them in their
## [Portrait]. It is also what the plain figure is painted, for whoever has none of their own.
@export var color := Color.WHITE
## The scene of the figure their unit wears in battle, a [CharacterModel] that
## [code]BakeCharacter.gd[/code] makes; empty for the plain one every unit wears that has
## none of its own. Set on the unit types. A path, not the scene itself, so that nothing
## loads a figure but a map that shows it.
@export_file("*.tscn") var figure := ""

@export_group("Skill Trees")
## Each gives the character a skill tree, a column of their Skills page headed
## by its name. While one is unset, its column keeps its plain title
## ("Faction", "Main Class") and shows no tree.
##
## The faction's: the same for all four of its unit types.
@export var faction_tree: FactionTree
## Their own unit type's.
@export var unit_tree: UnitTree
## Neither class is anyone's until the player chooses it. Once the game is
## running they change only through [method take_class].
@export var main_class: CharacterClass
## A second class, its tree the same as it would be as a Main Class. Open only
## to someone who has learned a skill of their [member main_class].
@export var multi_class: CharacterClass
## What the character has learned of each tree, by the [SkillSource] that
## gives it: the [member SkillTreeNode.id]s, in the order learned, a node's
## once for every time it has been taken. Changed only
## through [method learn] once the game is running; what a character starts
## with is set here.
@export var learned: Dictionary[SkillSource, Array] = {}

@export_group("Stats")
## The character's own stats, before anything adds to them. What their unit
## takes into battle, and what the Details page shows, is each one's
## [method total]: read that, not these, wherever the character's skills and
## gear should count.
##
## The unit's [member Unit.max_health]: what it can take before it falls.
@export var max_health := 10
## The unit's [member Unit.move_range]: tiles walked per action spent moving.
@export var move_range := 4
## The unit's [member Unit.aim]: its chance to hit before anything about the
## shot counts.
@export var aim := 90
## The unit's [member Unit.melee_accuracy]: what [member aim] is to a shot,
## this is to a melee strike.
@export var melee_accuracy := 90
## The unit's [member Unit.strength]: added to the damage of every melee
## strike they land.
@export var strength := 0
## The unit's [member Unit.evasion]: taken off the chance of anyone shooting
## at it, or striking at it.
@export var evasion := 0
## The unit's [member Unit.defense]: taken off the damage of every hit it takes. What
## their [member armor] takes off is apart from it ([member armor_value]).
@export var defense := 0
## The unit's [member Unit.actions_per_turn]: what it has to spend each turn.
@export var actions_per_turn := 3
## Earned in play, out of [constant EXPERIENCE_TO_LEVEL], only through
## [method gain_experience]: by hitting and killing enemies, using items and
## surviving battles (the [code]*_EXPERIENCE[/code] constants of [Battle]). Not
## copied onto the unit: it is the character's, not the battle's.
@export var experience := 0
## Points to spend on the skill trees, one for every
## [constant EXPERIENCE_TO_LEVEL] experience earned, and one spent on every
## skill learned ([method learn]); a skill can hand some out too
## ([SkillPointGrant]). They stack while unspent.
@export var skill_points := 0
## Health lost in battle and not yet healed. Kept as what is missing rather
## than what is left, so a character is whole by default and stays as hurt if
## [member max_health] ever grows. Written as the battle says so
## ([code]Campaign._record()[/code]), and partly mended once it is over ([method heal_after_battle]).
@export var wounds := 0
## How near they are to dying for good: one more each time they go down in battle, and each turn they lie there
## ([member Combatant.dying]). Dead past [constant DYING_LIMIT]. It stays with them from battle to battle, and whoever goes
## into one with any is the worse for it there ([constant Combatant.WEAKENED]), until they are at full health again.
@export var dying := 0

## What is left of the most health they can have ([member max_health] in
## [method total]): the health the character's unit starts a battle with.
var health: int:
	get:
		return maxi(total(&"max_health") - wounds, 0)

## Their Armor: that of the [member armor] they wear, with what their skill for wearing it adds
## ([constant Abilities.MASTER_FITTING]), 0 without any. Only what they wear gives it, so it is no stat of their own.
var armor_value: int:
	get:
		return fitted(armor, ability_level(Abilities.MASTER_FITTING))

## Theirs alone, whatever they are called, given to them as they are hired and
## saved with them: how a [Battle], perhaps on another machine, says which of the
## roster's something has happened to. Empty on the unit types themselves.
var uid := ""

## What the player has written about them, as many paragraphs as they like. Changed
## only through [method Campaign.write_lore]. Empty on the unit types themselves.
var lore := ""

## The colours the player has given them alone, over their roster's ([member
## Roster.livery]), by their places in their faction's palette ([Livery]): what their
## figure wears is [method Roster.livery_of]. Changed only through
## [method Campaign.recolor]. Empty on the unit types themselves.
var livery: Dictionary[int, Color] = {}

@export_group("Hiring")
## On a unit type for hire, the gold one costs. Nothing once they are on a
## roster.
@export var hire_cost := 0
## The unit type this character was hired as, theirs being a copy of it; null on
## the types themselves, and on a character made by hand.
var unit_type: Character

@export_group("Equipment")
## Changed only through [method Campaign.equip] and [method Campaign.unequip]
## once the game is running, so an item is never both carried and in the
## inventory. What a character starts with is set here, and is not in the
## starting inventory. What is equipped decides the unit's actions in combat
## by its tags (see [member Item.tags]): Shoot and Overwatch need a gun, Throw
## Grenade a grenade.
@export var armor: Armor
## The character's unit begins a battle with the first gun of the two in hand, this one first.
@export var weapon_1: Weapon
@export var weapon_2: Weapon
@export var item_1: BattleItem
@export var item_2: BattleItem
@export var item_3: BattleItem


## A new character of this unit type, called [param as_name]: a copy, the type
## itself left as it is.
func hire(as_name: String) -> Character:
	var hired := duplicate() as Character
	# A duplicate shares what is inside its dictionaries and arrays.
	hired.learned = learned.duplicate(true)
	hired.unit_type = self
	hired.display_name = as_name
	hired.uid = new_uid()
	return hired


## Mends them after a battle, whether they fought in it or not: gives back [constant HEALED_AFTER_BATTLE] of their most
## health, and has them dying no more if that makes them whole.
func heal_after_battle() -> void:
	var most := total(&"max_health")
	wounds = most - healed(health, most)
	if wounds == 0:
		dying = 0


## What somebody with [param left] of [param most] health has once a battle is behind them.
static func healed(left: int, most: int) -> int:
	return mini(left + ceili(most * HEALED_AFTER_BATTLE), most)


## Whether they are the worse for the last battle still.
func is_hurt() -> bool:
	return wounds > 0 or dying > 0


## An id for a character that no other has.
static func new_uid() -> String:
	return Crypto.new().generate_random_bytes(8).hex_encode()


## Adds [param amount] experience. Every [constant EXPERIENCE_TO_LEVEL] of it
## becomes a skill point and the rest carries over: 10 more at 97 leaves 7 and
## a point more, and enough for several gives several. Every way of earning
## experience comes through here, so the rule is kept in one place.
func gain_experience(amount: int) -> void:
	if amount <= 0:
		return
	experience += amount
	while experience >= EXPERIENCE_TO_LEVEL:
		experience -= EXPERIENCE_TO_LEVEL
		skill_points += 1


## [param stat] (one of the stats above, by its property's name, such as
## [code]&"max_health"[/code]) as the character has it now: their own, with
## what every skill level they have taken adds to it
## ([method SkillEffect.bonus_to]) and what their [member armor] takes off how far they
## move ([member Armor.move_penalty]), which it never brings under a tile.
## Worked out each time it is asked, so it follows what is learned and worn,
## and the character's own stat is never changed by either.
func total(stat: StringName) -> int:
	var own: Variant = get(stat)
	if not (own is int):
		push_error("Character has no stat '%s'." % stat)
		return 0
	var value: int = own
	for effect in skill_effects():
		value += effect.bonus_to(stat)
	if stat == &"move_range" and slowing_armor() != null and armor.move_penalty > 0:
		value = maxi(value - armor.move_penalty, 1)
	return value


## What [param worn] is worth to somebody with [param fitting] levels of the skill for wearing it; 0 for none.
static func fitted(worn: Armor, fitting: int) -> int:
	return worn.armor_value + mini(fitting, 1) if worn != null else 0


## The armor they wear, if it may slow them down: null without any, or with the skill for carrying it as if it
## weighed nothing ([constant Abilities.UNBURDENED]).
func slowing_armor() -> Armor:
	return armor if armor != null and ability_level(Abilities.UNBURDENED) == 0 else null


## Gold the party finds after a combat the character fought in and came
## through, from their skills ([method SkillEffect.gold_after_combat]). Paid by
## the [Battle] as it ends, to those of a squad still standing.
func combat_gold() -> int:
	var gold := 0
	for effect in skill_effects():
		gold += effect.gold_after_combat()
	return gold


## How far the character has come in [param ability], one that a skill gives
## ([AbilityGrant]): how many of the levels they have taken give it, and 0 for
## one they do not have.
func ability_level(ability: StringName) -> int:
	return skill_effects().filter(func(effect: SkillEffect) -> bool: return effect.gives_ability(ability)).size()


## How much the character has of [param ability], one that comes in amounts
## ([AbilityBonus]): what every level they have taken gives of it, together. 0 without it.
func ability_amount(ability: StringName) -> int:
	var amount := 0
	for effect in skill_effects():
		amount += effect.ability_amount(ability)
	return amount


## Every effect the character's skills give them: those of each level they
## have taken ([member SkillLevel.effects]), of every node in their own trees
## ([constant TREES]). What they learned of a tree that is no longer theirs
## gives nothing.
func skill_effects() -> Array[SkillEffect]:
	var effects: Array[SkillEffect] = []
	var sources: Array[SkillSource] = []
	for entry in TREES:
		var source: SkillSource = get(entry[1])
		# Once each, should two of the four ever be the same.
		if source == null or source.tree == null or sources.has(source):
			continue
		sources.append(source)
		var ids := learned_of(source)
		for node in source.tree.nodes:
			if node.skill == null:
				continue
			for number in range(1, mini(ids.count(node.id), node.takes()) + 1):
				var level := node.skill.level(number)
				if level == null:
					continue
				for effect in level.effects:
					if effect != null:
						effects.append(effect)
	return effects


## The ids of the nodes of [param source]'s tree the character has learned, in
## the order learned, a node's once for every time it has been taken. A copy:
## learning goes through [method learn].
func learned_of(source: SkillSource) -> Array[StringName]:
	var ids: Array[StringName] = []
	if learned.has(source):
		ids.assign(learned[source])
	return ids


## How many times the character has taken [param node] of [param source]'s
## tree.
func times_learned(source: SkillSource, node: SkillTreeNode) -> int:
	return learned_of(source).count(node.id)


## Whether the character has learned anything of [param source]'s tree. Never of
## none.
func has_learned_any(source: SkillSource) -> bool:
	return not learned_of(source).is_empty()


## Whether the class in [param slot], one of [constant CLASS_SLOTS], is still
## the player's to choose, there being one already or not: until a skill of it
## is learned, after which it is theirs for good. A Multi-Class is not to be
## had before a skill of the Main Class is.
func can_change_class(slot: StringName) -> bool:
	if not CLASS_SLOTS.has(slot) or has_learned_any(get(slot)):
		return false
	return slot == &"main_class" or has_learned_any(main_class)


## Whether the character can take [param trained] as the class in
## [param slot]: it is open to change ([method can_change_class]), and is not
## the class they have in the other.
func can_take_class(slot: StringName, trained: CharacterClass) -> bool:
	return trained != null and can_change_class(slot) \
		and not CLASS_SLOTS.any(func(other: StringName) -> bool: return other != slot and get(other) == trained)


## Takes [param trained] as the class in [param slot], in place of any there.
## False, changing nothing, when [method can_take_class] says it cannot be.
## Every way of choosing a class comes through here; during a battle
## [code]Campaign.take_class()[/code] refuses first.
func take_class(slot: StringName, trained: CharacterClass) -> bool:
	if not can_take_class(slot, trained):
		return false
	set(slot, trained)
	return true


## Whether the classes they have are ones they could have come to by
## [method take_class]: no Multi-Class without a skill of a Main Class, nor one
## that is the Main Class again.
func has_fair_classes() -> bool:
	return multi_class == null or (multi_class != main_class and has_learned_any(main_class))


## What they have trained as, in words: "Scout", or "Scout / Heavy". Empty with
## no class.
func class_words() -> String:
	var names := PackedStringArray()
	for slot in CLASS_SLOTS:
		var trained: CharacterClass = get(slot)
		if trained != null:
			names.append(trained.display_name)
	return " / ".join(names)


## Whether the character can learn [param node] of [param source]'s tree now,
## for the first time or again: the tree is one of their own
## ([constant TREES]), the node is in it and not yet taken as often as it can
## be ([method SkillTreeNode.takes]), everything it requires is learned, and
## they have a skill point to spend.
func can_learn(source: SkillSource, node: SkillTreeNode) -> bool:
	if skill_points < 1 or source == null or source.tree == null or not source.tree.nodes.has(node):
		return false
	if not TREES.any(func(entry: Array) -> bool: return get(entry[1]) == source):
		return false
	var ids := learned_of(source)
	return ids.count(node.id) < node.takes() and source.tree.is_open(node, ids)


## Learns [param node] of [param source]'s tree for a skill point, or takes
## it once more. False, changing nothing, when [method can_learn] says it
## cannot be. Whatever the level taken does there and then is done
## ([method SkillEffect.when_taken]), once the point is spent; what it gives
## for as long as it is had needs nothing done ([method skill_effects]).
## Every way of
## learning a skill comes through here, so the rule is kept in one place;
## during a battle [code]Campaign.learn()[/code] refuses first.
func learn(source: SkillSource, node: SkillTreeNode) -> bool:
	if not can_learn(source, node):
		return false
	skill_points -= 1
	if not learned.has(source):
		learned[source] = []
	learned[source].append(node.id)
	var level := node.skill.level(times_learned(source, node)) if node.skill != null else null
	if level != null:
		for effect in level.effects:
			if effect != null:
				effect.when_taken(self)
	return true


## The two-handed weapon they carry that keeps [param item] out of [param slot], or null if
## none does: nobody carries two ([member Weapon.two_handed]) without the skill for it, which is for two melee
## weapons at first and then for any two ([constant Abilities.GIANTS_GRIP]). What is in the slot itself
## does not count, since [param item] would take its place.
func two_hander_barring(slot: StringName, item: Item) -> Weapon:
	var weapon := item as Weapon
	if weapon == null or not weapon.two_handed:
		return null
	var grip := ability_level(Abilities.GIANTS_GRIP)
	if grip > 1:
		return null
	for entry in slots:
		var other := get(entry[1]) as Weapon
		if entry[1] == slot or other == null or not other.two_handed:
			continue
		if grip == 0 or not (weapon.has_tag(Item.MELEE) and other.has_tag(Item.MELEE)):
			return other
	return null


## The kind of item [param slot] takes, from [member slots]. Null for a name
## that is not a slot.
static func slot_kind(slot: StringName) -> Script:
	for entry in slots:
		if entry[1] == slot:
			return entry[2]
	return null
