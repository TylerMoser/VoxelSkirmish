## One unit as the rules see it: whose side it is on, where it stands, what it
## can do and what it has left. Everything [LineOfSight], [HitChance],
## [Ballistics], [Throwing], [Tactics] and [Battle] read of a unit is here, and
## none of it needs a scene.
##
## The [Battle] keeps one for every unit fighting, and those are the truth. Each
## player's game keeps its own too, one to each [Unit] on its map
## ([member Unit.state]), filled in with what the battle has told it
## ([method take_facts]). So the odds, cover and reach a player is shown are
## worked out by the same rules that will settle them, and never have to be asked
## for over a network.
##
## What a side is told of another's units is only what [method facts] gives
## without [code]private[/code]: who they are, how hurt, what they hold in their
## hands, and whether they are on overwatch or hunkered down. Their rounds,
## grenades, medkits, actions, reactions and marksmanship are never sent.
class_name Combatant
extends RefCounted

## The gun a unit without a character carries when nothing gives it one.
const PLAIN_RIFLE := "res://Resources/Rifle.tres"
## What a map gives a unit it places itself ([method placed]).
const PLACED_STATS: Array[StringName] = [
	&"max_health", &"defense", &"actions_per_turn", &"move_range", &"sight_range", &"weapon", &"ai", &"aim",
	&"melee_accuracy", &"strength", &"evasion", &"height_bonus", &"distance_penalty",
]

## Which unit this is, in every message about it. 0 until a [Battle] numbers it.
var id := 0
## Which side it fights for, by its place in the battle's.
var side := 0
## For a unit its map places itself, its path from the map's root, so a player's
## game finds the same one ([BattleMap]). Empty for one spawned for the battle.
var node := ""
## Whose unit it is on the roster it came from ([member Character.uid]). Empty
## without a character. Only its own side is told.
var character := ""
## The character itself, in the game or server that has it. Never sent.
var who: Character
var display_name := "Unit"
var color := Color.WHITE

var max_health := 10
var defense := 0
var actions_per_turn := 3
var move_range := 4
var sight_range := 20
var weapon: Weapon
var ai: EnemyAI
var aim := 90
var melee_accuracy := 90
var strength := 0
var evasion := 0
var height_bonus := 5
var distance_penalty := 5

var health := 0:
	set(value):
		health = clampi(value, 0, max_health)
var actions := 0:
	set(value):
		actions = clampi(value, 0, actions_per_turn)
var reaction_available := true
var overwatching := false
var hunkered := false
var rounds := 0:
	set(value):
		rounds = clampi(value, 0, magazine_size())
var equipment: Array[Item] = []
var melee_weapon: Weapon
var grenade: Grenade
var medkits: Array[Medkit] = []

## The [Unit] it is seen as, on a map. Null where nobody is looking: a server's.
## Nothing in the rules reads it but for where its feet are ([member position]).
var view: Node3D
## Where its feet are, in the world. Between tiles only while it is walking.
## On a map it is wherever its [member view] is, so the two can never disagree.
var position: Vector3:
	get:
		if pinned != null:
			return pinned
		return view.global_position if is_instance_valid(view) and view.is_inside_tree() else _position
	set(value):
		_position = value

## While not null, where it is taken to stand instead, whatever its [member view]
## is doing: on a tile of its walk, while a shot at it from there is worked out
## ([Reactions]), so a player's game finds just what the battle will.
var pinned: Variant = null

var _position := Vector3.ZERO


## Someone of a roster's, as they enter a battle: their name, colour, stats with
## their skills and armor counted, and what they carry. They come as hurt as
## they left the last one, but alive.
static func of(whose: Character) -> Combatant:
	var made := Combatant.new()
	made.take_character(whose)
	made.ready_up()
	made.health = maxi(whose.health, 1)
	return made


## Takes on [param whose] name, colour, stats and equipment: the gun it shoots
## with is the first carried, Weapon 1 before Weapon 2, as are the melee weapon
## and the grenade.
func take_character(whose: Character) -> void:
	who = whose
	character = whose.uid
	display_name = whose.display_name
	color = whose.color
	max_health = whose.total(&"max_health")
	defense = whose.total(&"defense")
	move_range = whose.total(&"move_range")
	aim = whose.total(&"aim")
	melee_accuracy = whose.total(&"melee_accuracy")
	strength = whose.total(&"strength")
	evasion = whose.total(&"evasion")
	equipment = []
	for slot in Character.slots:
		var item := whose.get(slot[1]) as Item
		if item != null:
			equipment.append(item)
	take_in_hand()


## Takes in hand the first gun, melee weapon and grenade it carries.
func take_in_hand() -> void:
	weapon = null
	melee_weapon = null
	for item in equipment:
		if weapon == null and item is Weapon and item.has_tag(Item.GUN):
			weapon = item as Weapon
		if melee_weapon == null and item is Weapon and item.has_tag(Item.MELEE):
			melee_weapon = item as Weapon
	grenade = _first_grenade()


## A copy of [param unit], placed by its map rather than spawned for the battle,
## as it starts one: standing at [param at], and found again by [param path] from
## the map's root.
static func placed(unit: Unit, path: String, at: Vector3) -> Combatant:
	var made := Combatant.new()
	var from := unit.state
	made.node = path
	made.display_name = from.display_name
	made.color = unit.color
	for stat in PLACED_STATS:
		made.set(stat, from.get(stat))
	if unit.character != null:
		made.take_character(unit.character)
	else:
		made.carry_only_weapon()
	made.ready_up()
	if unit.character != null:
		made.health = maxi(unit.character.health, 1)
	made.position = at
	return made


## Carries just [member weapon], or a plain rifle without one: what a unit with
## no character does.
func carry_only_weapon() -> void:
	if weapon == null:
		weapon = load(PLAIN_RIFLE)
	equipment = [weapon]
	melee_weapon = weapon if weapon.has_tag(Item.MELEE) else null
	grenade = null


## Readies it for a battle: whole, its actions and reaction to spend, its
## magazine full and every medkit it carries good for one use.
func ready_up() -> void:
	medkits = []
	for item in equipment:
		if item is Medkit and item.has_tag(Item.MEDKIT):
			medkits.append(item as Medkit)
	health = max_health
	rounds = magazine_size()
	start_turn()


## Refills its actions and its reaction, and stands down any overwatch or
## hunkering left from its last turn.
func start_turn() -> void:
	actions = actions_per_turn
	reaction_available = true
	overwatching = false
	hunkered = false


## Where the battle last said it stands, wherever its [member view] has it.
func told_position() -> Vector3:
	return _position


func is_alive() -> bool:
	return health > 0


func carries(tag: StringName) -> bool:
	for item in equipment:
		if item != null and item.has_tag(tag):
			return true
	return false


## How many rounds its gun's magazine holds: 0 without a gun that has one.
func magazine_size() -> int:
	return weapon.magazine if weapon != null and weapon.has_magazine() else 0


func has_magazine() -> bool:
	return magazine_size() > 0


## Whether it has a round to fire: one left in its magazine, or a gun with none
## to run out of.
func can_fire() -> bool:
	return weapon != null and (rounds > 0 or not has_magazine())


func can_reload() -> bool:
	return has_magazine() and rounds < magazine_size()


func reload_cost() -> int:
	return weapon.reload if weapon != null else 1


## Whether it has lost health and still stands, so a medkit would do something.
func is_wounded() -> bool:
	return health > 0 and health < max_health


## Spends [param cost] actions. False, spending nothing, without enough left.
func spend(cost: int) -> bool:
	if cost > actions:
		return false
	actions -= cost
	return true


## What a hit of [param amount] would take off its health: the amount less its
## defense, down to none.
func damage_from(amount: int) -> int:
	return maxi(amount - defense, 0)


## Takes a hit of [param amount], less its defense, and returns what the hit was
## worth. Every hit in a [Battle] comes through here.
func take_damage(amount: int) -> int:
	var taken := damage_from(amount)
	health -= taken
	return taken


## Gives back [param amount] health, never above its most, and returns what it
## gained.
func heal(amount: int) -> int:
	var before := health
	health += maxi(amount, 0)
	return health - before


## Takes [param item] out of what it carries for good. False if it has none.
func use_up(item: Item) -> bool:
	var index := equipment.find(item)
	if index < 0:
		return false
	equipment.remove_at(index)
	grenade = _first_grenade()
	return true


## What a player's game is told of it, to send: with [param private], for its own
## side, everything; without, only what its enemies may know.
func facts(private: bool) -> Dictionary:
	var told := {
		"id": id, "side": side, "node": node, "name": display_name, "color": color,
		"position": position, "health": health, "max_health": max_health, "defense": defense,
		"evasion": evasion, "overwatching": overwatching, "hunkered": hunkered,
		"weapon": Combatant.path_of(weapon), "melee": Combatant.path_of(melee_weapon),
	}
	if private:
		told.merge({
			"character": character, "aim": aim, "melee_accuracy": melee_accuracy, "strength": strength,
			"move_range": move_range, "sight_range": sight_range, "height_bonus": height_bonus,
			"distance_penalty": distance_penalty, "actions_per_turn": actions_per_turn, "actions": actions,
			"reaction": reaction_available, "rounds": rounds, "medkits": medkits.size(),
			"equipment": equipment.map(Combatant.path_of),
		})
	return told


## Becomes what [param told], another's [method facts], says it is. What it does
## not say is left as it was, which for an enemy's is unknown. A unit its map
## places keeps the gear the map gave it.
func take_facts(told: Dictionary) -> void:
	id = told.id
	side = told.side
	node = told.node
	display_name = told.name
	color = told.color
	max_health = told.max_health
	defense = told.defense
	evasion = told.evasion
	overwatching = told.overwatching
	hunkered = told.hunkered
	position = told.position
	var private := told.has("equipment")
	if node.is_empty():
		if private:
			equipment = []
			for path: String in told.equipment:
				var item := Combatant.item_at(path)
				if item != null:
					equipment.append(item)
			take_in_hand()
		else:
			weapon = Combatant.item_at(told.weapon) as Weapon
			melee_weapon = Combatant.item_at(told.melee) as Weapon
	health = told.health
	if not private:
		return
	character = told.character
	aim = told.aim
	melee_accuracy = told.melee_accuracy
	strength = told.strength
	move_range = told.move_range
	sight_range = told.sight_range
	height_bonus = told.height_bonus
	distance_penalty = told.distance_penalty
	actions_per_turn = told.actions_per_turn
	actions = told.actions
	reaction_available = told.reaction
	rounds = told.rounds
	medkits = []
	for item in equipment:
		if item is Medkit and medkits.size() < int(told.medkits):
			medkits.append(item as Medkit)


## The path [param item] is found by in every copy of the game; empty for none,
## or for one kept inside a scene, which has none of its own.
static func path_of(item: Item) -> String:
	return item.resource_path if item != null and not item.resource_path.contains("::") else ""


## The item at [param path], or null.
static func item_at(path: String) -> Item:
	return load(path) as Item if path.begins_with("res://Resources/") and ResourceLoader.exists(path) else null


func _first_grenade() -> Grenade:
	for item in equipment:
		if item is Grenade and item.has_tag(Item.GRENADE):
			return item as Grenade
	return null
