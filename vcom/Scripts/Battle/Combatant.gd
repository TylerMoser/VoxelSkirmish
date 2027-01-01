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
## A side is told as much of another's units as of its own: their stats, gear, rounds
## and actions, and for someone of a roster's their sheet, with the skills they have
## learned ([method facts]).
class_name Combatant
extends RefCounted

## The gun a unit without a character carries when nothing gives it one.
const PLAIN_RIFLE := "res://Resources/Rifle.tres"
## For anything asked of one of its weapons by its place: whichever is in its hands.
const IN_HAND := -1
## What an overwatch may be for besides walking, in the order the skill's levels add them, by the kind of message
## that tells of each ([method reacts_to]).
const TRIGGERS: Array[String] = ["shot", "throw", "heal", "strike"]
## The Devotions there are, in the order they are offered ([member devotion]), and what each is to be called for.
const DEVOTIONS: Array[StringName] = [
	Abilities.DEVOTION_TO_BLOOD, Abilities.DEVOTION_TO_CHANGE, Abilities.DEVOTION_TO_SURVIVAL,
	Abilities.DEVOTION_TO_PERFECTION,
]
const DEVOTION_NAMES := {
	Abilities.DEVOTION_TO_BLOOD: "Blood", Abilities.DEVOTION_TO_CHANGE: "Change",
	Abilities.DEVOTION_TO_SURVIVAL: "Survival", Abilities.DEVOTION_TO_PERFECTION: "Perfection",
}
## How far an Assist, an Inspire and an aura go before any skill has them go further, in tiles.
const FACTION_REACH := 4
## What Uncanny Survival adds to Evasion, and Beyond Perfection to the chance to hit.
const UNCANNY_EVASION := 20
const BEYOND_PERFECTION := 5
## The gold a coin is worth to somebody with Unmatched Greed, and an enemy downed.
const GREEDY_COIN := 2
const GREEDY_KILL := 2
## What somebody who went into the battle still dying loses of their Aim, their Melee Accuracy and their Evasion, none of
## them going below 0, until it is over ([member weakened]).
const WEAKENED := 15
## The health somebody downed is brought up with by being stabilized, and the actions whoever is brought up, in whatever
## way, has for the rest of the turn it happens in.
const STABILIZED_HEALTH := 1
const ACTIONS_ON_RISING := 1
## What a map gives a unit it places itself ([method placed]).
const PLACED_STATS: Array[StringName] = [
	&"max_health", &"defense", &"actions_per_turn", &"move_range", &"sight_range", &"weapon", &"ai", &"aim",
	&"melee_accuracy", &"strength", &"evasion", &"height_bonus",
]

## What a unit takes from its unit type, or its character ([method Character.total]).
const TYPE_STATS: Array[StringName] = [
	&"max_health", &"defense", &"actions_per_turn", &"move_range", &"aim", &"melee_accuracy", &"strength", &"evasion",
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
## The character itself, in the game or server that has it. The other side is sent
## a copy, to look at ([method facts]).
var who: Character:
	set(value):
		who = value
		_levels.clear()
		_amounts.clear()
var display_name := "Unit"
var color := Color.WHITE
## The scene of the figure it is seen as ([member Character.figure]). Nothing in the rules
## reads it.
var figure := ""
## The colours that figure wears in place of its model's own ([Livery]), its roster's and
## its character's together. Nor does anything read these.
var livery: Dictionary[int, Color] = {}

var max_health := 10
var defense := 0
var actions_per_turn := 3
var move_range := 4
var sight_range := 20
## The gun in its hands, one of its [member guns]. Setting it leaves it that gun alone.
var weapon: Weapon:
	get:
		return gun()
	set(value):
		var left := rounds
		guns.assign([value] if value != null else [])
		drawn = 0
		loads.assign([0] if value != null else [])
		rounds = left
var ai: EnemyAI
var aim := 90
var melee_accuracy := 90
var strength := 0
var evasion := 0
var height_bonus := 5

var health := 0:
	set(value):
		health = clampi(value, 0, max_health)
## How near it is to dying for good: one more each time it goes down ([method go_down]) and each time a turn of its side's
## starts with it down, and dead once it is past [constant Character.DYING_LIMIT]. Nothing takes it back but being at full
## health again ([method heal]), in this battle or between two.
var dying := 0
## Whether it was dying as the battle began: it is the worse for that until the battle is over, whatever becomes of its
## health ([constant WEAKENED]).
var weakened := false
var actions := 0:
	set(value):
		actions = clampi(value, 0, actions_per_turn)
## How many moves it has made this turn: the actions it has spent walking, a walk that
## took two counting as two. Some armor shortens all but the first, and some skills lengthen
## the first ([method move_tiles]).
var moves := 0
## The moves it has to make for nothing, before it spends any action on one: one for every enemy it
## has downed this turn, with the skill for it ([constant Abilities.HIT_AND_RUN]). They are
## good for walking alone, and gone with the turn.
var free_moves := 0
## How many shots it has taken this turn with each of its [member guns], and strikes with each
## of its [member blades], by their place there; none is in it for a weapon not used yet. Some
## weapons take more actions for all but the first ([member Weapon.additional_attack_actions]).
## A reaction is no part of its turn, and is not counted.
var fired := {}
var struck := {}
## The reactions it has left to spend, out of [method reactions_per_turn]: on overwatch shots, on
## raising its shield, and on whatever else its skills let it do out of its turn.
var reactions := 1
## Whether it is holding them for a shot at an enemy it sees move. It goes on watching until the last
## of them is spent, whatever on, or it has nothing left to fire.
var overwatching := false
## Whether it has slipped an overwatch shot this turn, whoever's turn it is: only the first is sure to
## miss it ([method slips_overwatch]).
var slipped := false
var hunkered := false
## What it is marked with, by the side that marked it: what every attack of theirs on it gains, its
## chance to hit in [code]x[/code] and of being a critical hit in [code]y[/code]. A side's marks are
## over as its next turn starts ([method lose_marks_of]).
var marks := {}
## Whether it has shot at anybody this turn, whoever's turn it is: some skills are for the first
## ([method marks_by_shooting]).
var has_shot := false
## Whether it has attacked anybody this turn, whoever's turn it is, in a reaction or not: shot, struck or thrown a
## grenade. Some skills are for a turn it has not in ([method digs_in]).
var attacked := false
## Whether it has taken aim ([constant Abilities.AIM]): its shots are the likelier to hit, reactions too, until it
## moves. Unlike hunkering down, that is not over as its next turn starts.
var aiming := false
## Whether it has thrown everything into its attacks ([method go_all_out]): until its next turn starts nothing protects it,
## neither Armor, Defense, Evasion nor cover, and it neither raises a shield nor hunkers down. And whether its strikes
## do double for that, which is over with the turn it did it in.
var all_out := false
var doubling := false
## Whether its shield is raised ([method raise_shield]): from the hit it was raised against
## until the turn that landed in is over, whoever's turn that is ([method lower_shield]).
var shield_raised := false
## Points of its armor hacked off it so far ([member Weapon.shred]): gone for the rest of
## the battle, and whole again for the next.
var shredded := 0
## Whether it has been stunned, by a critical hit with a melee weapon or by any hit of somebody
## with the skill for it ([method stun_chance]): its next turn is an action short, however many did
## ([method start_turn]).
var stunned := false
## What being inspired gives it until its side's next turn starts ([constant Abilities.INSPIRE]): its Evasion and its
## chance to hit in [code]x[/code], its Strength and the damage of its guns in [code]y[/code], and in [code]z[/code] the
## health it has been offered by that since its turn started. Inspired twice over it has the better of each, never the two
## together.
var inspired := Vector3i.ZERO
## Whether it has inspired anybody since its turn started: it may once.
var has_inspired := false
## Which of [constant DEVOTIONS] it is devoted to: none until it chooses, and then the same for the rest of the battle.
var devotion := &""
## The Strength being hurt has given it so far ([constant Abilities.FED_BY_PAIN]), for the rest of the battle.
var fed := 0
## Whether it has stayed up through what would have downed it ([constant Abilities.REFUSE_TO_DIE]): it may once a battle.
var refused := false
## The Grudge Marks on it, by the side that holds them against it: there for the battle, however many.
var grudges := {}
## Every gun it carries, Weapon 1 before Weapon 2, two alike being two guns; the shots left
## in each one's magazine; and which of them is in its hands: the one it last shot, reloaded
## or went on overwatch with, the first to begin with. Whoever acts says with which.
var guns: Array[Weapon] = []
var loads: Array[int] = []
var drawn := 0
## The shots left in the magazine of the gun in its hands.
var rounds: int:
	get:
		return rounds_in()
	set(value):
		if not loads.is_empty():
			loads[drawn] = clampi(value, 0, magazine_size())
var equipment: Array[Item] = []
## Every kind of melee weapon it carries, Weapon 1 before Weapon 2, and which of them it
## last struck with. Two alike are one: there is nothing to choose between them.
var blades: Array[Weapon] = []
var drawn_blade := 0
## The melee weapon it last struck with, or the first; null without one.
var melee_weapon: Weapon:
	get:
		return blade()
## The grenade it throws next: the first it carries, by its slots, with a throw left this battle; null with none.
var grenade: Grenade:
	get:
		var which := next_grenade()
		return grenades()[which] if which >= 0 else null
## How many times each of the grenades it carries ([method grenades]) has been thrown this battle, in the same order.
## None is ever used up: like the medkits, they are all there again for the next battle.
var grenades_used: Array[int] = []
## How many times each of the medkits it carries ([method medkits]) has been used this battle, in the same
## order. How many more times one can be depends on whom for ([method medkit_uses]), so it is what
## is spent that is kept, not what is left.
var medkits_used: Array[int] = []
## Whether it has emptied a magazine at somebody this battle, with any gun it carries ([method can_unleash]).
var unleashed := false

## The [Board] it fights on, for what goes by who is near it ([method is_dragged]); null before it is on one. Weakly held: the
## board holds everyone on it, and neither would ever be freed.
var on: Board:
	get:
		return _on.get_ref() as Board if _on != null else null
	set(value):
		_on = weakref(value) if value != null else null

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
## is doing: on the tile of its walk it is nearest, for as long as it walks
## ([Reactions]), and behind its cover while it steps out to shoot ([ShotPlayback]), so
## a player's game finds just what the battle does.
var pinned: Variant = null

var _on: WeakRef
var _position := Vector3.ZERO
## Whether the last reaction it spent may still be had back ([method regain_reaction]), and whether it was on
## overwatch as it spent it.
var _may_regain := false
var _was_watching := false
## What its character's skills give it of each ability it has been asked for ([method ability_level],
## [method ability_amount]). Nobody learns anything in a battle, and some are asked for of everyone at every attack.
var _levels := {}
var _amounts := {}
## Whether the attack being made has left it on its last health, having refused to die, and whether it has hurt it: both
## count once an attack, however many of its rounds hit ([method attack_over]).
var _holding_on := false
var _hurt_already := false


## Someone of a roster's, as they enter a battle: their name, colour, stats with
## their skills counted, and what they wear and carry. They come as hurt, and as near to dying,
## as they are on it ([method take_wounds]).
static func of(whose: Character) -> Combatant:
	var made := Combatant.new()
	made.take_character(whose)
	made.ready_up()
	made.take_wounds(whose)
	return made


## Is as hurt as [param whose] roster has them, though up, and dying as they are: the worse for it all through the battle
## if they are at all.
func take_wounds(whose: Character) -> void:
	health = maxi(whose.health, 1)
	dying = whose.dying
	weakened = dying > 0


## Takes on [param whose] name, colour, stats and equipment: it begins with the first gun
## it carries in its hands, Weapon 1 before Weapon 2.
func take_character(whose: Character) -> void:
	who = whose
	character = whose.uid
	display_name = whose.display_name
	color = whose.color
	figure = whose.figure
	livery = whose.livery.duplicate()
	for stat in TYPE_STATS:
		set(stat, whose.total(stat))
	_carry_all_of(whose)


## Becomes one of [param type], a unit type for hire, by name, looks and stats, and is ready to fight as that:
## one of the computer's, who is nobody's character and has no skills. It carries [param brings], and is the slower for any armor
## in it that is heavy, or with none goes on carrying what it does.
func take_type(type: Character, brings: Loadout = null) -> void:
	display_name = type.display_name
	figure = type.figure
	var dressed := type
	if brings != null:
		dressed = type.duplicate() as Character
		brings.put_on(dressed)
		_carry_all_of(dressed)
	for stat in TYPE_STATS:
		set(stat, dressed.total(stat))
	ready_up()


## Carries everything in [param whose] slots.
func _carry_all_of(whose: Character) -> void:
	equipment = []
	for slot in Character.slots:
		var item := whose.get(slot[1]) as Item
		if item != null:
			equipment.append(item)
	take_in_hand()


## Sorts out the guns and melee weapons it carries, and takes the first of each in hand.
func take_in_hand() -> void:
	guns.clear()
	loads.clear()
	blades.clear()
	drawn = 0
	drawn_blade = 0
	for item in equipment:
		if item is Weapon and item.has_tag(Item.GUN):
			guns.append(item as Weapon)
			loads.append(0)
		if item is Weapon and item.has_tag(Item.MELEE) and not blades.has(item):
			blades.append(item as Weapon)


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
		made.take_wounds(unit.character)
	made.position = at
	return made


## Carries just [member weapon], or a plain rifle without one: what a unit with
## no character does.
func carry_only_weapon() -> void:
	if weapon == null:
		weapon = load(PLAIN_RIFLE)
	equipment = [weapon]
	drawn_blade = 0
	blades.assign([weapon] if weapon.has_tag(Item.MELEE) else [])


## Readies it for a battle: whole, its actions and reactions to spend, every
## magazine full and every medkit and grenade it carries unused.
func ready_up() -> void:
	grenades_used.resize(grenades().size())
	grenades_used.fill(0)
	medkits_used.resize(medkits().size())
	medkits_used.fill(0)
	health = max_health
	for which in guns.size():
		loads[which] = magazine_size(which)
	start_turn()


## The grenades it carries, in the order of its slots. None is ever used up.
func grenades() -> Array[Grenade]:
	var carried: Array[Grenade] = []
	for item in equipment:
		if item is Grenade and item.has_tag(Item.GRENADE):
			carried.append(item as Grenade)
	return carried


## How many times a battle each grenade it carries can be thrown.
func grenade_uses() -> int:
	return 1 + ability_amount(Abilities.BANDOLIER)


## How many more times this battle the grenade at [param which] of its [method grenades] can be thrown.
func throws_left_of(which: int) -> int:
	return maxi(grenade_uses() - grenades_used[which], 0) if which < grenades_used.size() else 0


## How many more it can throw this battle, all of them together.
func throws_left() -> int:
	var left := 0
	for which in grenades_used.size():
		left += throws_left_of(which)
	return left


## Which of its [method grenades] it throws next; -1 with none left to throw.
func next_grenade() -> int:
	for which in grenades_used.size():
		if throws_left_of(which) > 0:
			return which
	return -1


## Spends a throw of the grenade it throws next, and returns the grenade, or null with none.
func spend_grenade() -> Grenade:
	var which := next_grenade()
	if which < 0:
		return null
	grenades_used[which] += 1
	return grenades()[which]


## How far it can throw one, in tiles across the ground: as far as anybody ([constant Throwing.RANGE]), and what its
## skills add.
func throw_range() -> int:
	return Throwing.RANGE + ability_amount(Abilities.STRONG_ARM)


## What its skill for that adds to the damage of every hit with [param item], a grenade or a gun
## ([constant Abilities.FIREPOWER]): once, whichever of the things it is for the gun may be.
func firepower(item: Item) -> int:
	var level := ability_level(Abilities.FIREPOWER)
	var from_level := 0
	if item is Grenade:
		from_level = 1
	elif item is Weapon and item.has_tag(Item.GUN):
		from_level = 2 if (item as Weapon).rounds > 1 else 3 if (item as Weapon).two_handed else 0
	if from_level == 0 or level < from_level:
		return 0
	return 2 if level > 3 else 1


## The medkits it carries, in the order of its slots. None is ever used up.
func medkits() -> Array[Medkit]:
	var carried: Array[Medkit] = []
	for item in equipment:
		if item is Medkit and item.has_tag(Item.MEDKIT):
			carried.append(item as Medkit)
	return carried


## How much of [param ability], a skill for medkits, goes for one it carries when it is used on
## [param target], whoever uses it: the better of what the two have (the user's), never both. Its own
## alone for nobody in particular.
func medkit_skill(ability: StringName, target: Combatant = null) -> int:
	return maxi(ability_amount(ability), target.ability_amount(ability) if target != null else 0)


## How many times a battle each medkit it carries can be used, the last of them on [param target].
func medkit_uses(target: Combatant = null) -> int:
	return 1 + medkit_skill(Abilities.WELL_STOCKED, target)


## How many times its medkits can still be used on [param target], all together.
func medkit_uses_left(target: Combatant = null) -> int:
	var each := medkit_uses(target)
	var left := 0
	for used in medkits_used:
		left += maxi(each - used, 0)
	return left


## Which of its medkits is the one to use on [param target]: the most used that still can be, so that
## a fresh one is kept for somebody it takes a fresh one to heal. -1 with none.
func next_medkit(target: Combatant = null) -> int:
	var each := medkit_uses(target)
	var next := -1
	for which in medkits_used.size():
		if medkits_used[which] < each and (next < 0 or medkits_used[which] > medkits_used[next]):
			next = which
	return next


## Spends a use of the medkit there is for [param target] ([method next_medkit]), and returns the
## medkit, or null with none.
func spend_medkit(target: Combatant) -> Medkit:
	var which := next_medkit(target)
	if which < 0:
		return null
	medkits_used[which] += 1
	return medkits()[which]


## Refills its actions and its reactions, and stands down any overwatch or
## hunkering left from its last turn. Stunned, it has [constant Battle.STUN_ACTIONS] fewer
## actions for this one, and is over it.
func start_turn() -> void:
	actions = actions_per_turn - (Battle.STUN_ACTIONS if stunned else 0)
	stunned = false
	moves = 0
	free_moves = 0
	forget_attacks()
	reactions = reactions_per_turn()
	overwatching = false
	hunkered = false
	all_out = false
	doubling = false
	inspired = Vector3i.ZERO
	has_inspired = false
	# Up again, for one whose shield is never down but while it throws everything into its attacks.
	lower_shield()


## A turn has begun, its own or anyone's: whatever lasts only for the turn it came about in is over.
func turn_over() -> void:
	# Up for the turn it was raised in, whoever's that was.
	lower_shield()
	slipped = false
	has_shot = false
	attacked = false
	free_moves = 0
	doubling = false


## Its next attack with any weapon is the first of a turn.
func forget_attacks() -> void:
	fired = {}
	struck = {}


## Counts a shot with the gun at [param which] of its [member guns] towards what its next costs.
func count_shot(which: int) -> void:
	fired[which] = fired.get(which, 0) + 1


## Counts a strike with the melee weapon at [param which] of its [member blades], likewise.
func count_strike(which: int) -> void:
	struck[which] = struck.get(which, 0) + 1


## The strike last counted with it was never made.
func take_back_strike(which: int) -> void:
	struck[which] = maxi(struck.get(which, 0) - 1, 0)


## Where the battle last said it stands, wherever its [member view] has it.
func told_position() -> Vector3:
	return _position


## Whether it is on its feet: it can act, see and be attacked. One that is not is down ([method is_down]) or dead
## ([method is_dead]), and nearly everything there is to ask of a unit is only for those who are up.
func is_up() -> bool:
	return health > 0


## Whether it is dead, and gone for good.
func is_dead() -> bool:
	return dying > Character.DYING_LIMIT


## Whether it lies where it fell, out of the fight but not dead: others may walk over it, though not stop on it, and bring
## it up again ([method get_up]).
func is_down() -> bool:
	return health <= 0 and not is_dead()


## What it loses of [param stat], one of those it is the worse for having gone into the battle dying
## ([member weakened]): never more than there is.
func weakened_by(stat: int) -> int:
	return clampi(stat, 0, WEAKENED) if weakened else 0


## Goes down, its health gone, a step nearer to dying, which may be the last. With it goes whatever it was doing, and
## whatever others had done to it that is for somebody on their feet. What it has spent this battle, the rounds it has left,
## its Devotion and the grudges held against it stay.
func go_down() -> void:
	health = 0
	dying += 1
	actions = 0
	reactions = 0
	free_moves = 0
	overwatching = false
	stunned = false
	all_out = false
	doubling = false
	inspired = Vector3i.ZERO
	marks = {}
	_may_regain = false
	lose_footing()
	lower_shield()


## Is brought up again with [param with] health, and has [constant ACTIONS_ON_RISING] to act with this turn, but no
## reactions before its next. Returns the health it has.
func get_up(with: int) -> int:
	heal(maxi(with, 1))
	actions = ACTIONS_ON_RISING
	reactions = 0
	lower_shield()
	return health


## A turn of its side's has begun with it down: it is a step nearer to dying, which may be the last.
func lie_through_turn() -> void:
	dying += 1
	moves = 0
	forget_attacks()
	has_inspired = false


func carries(tag: StringName) -> bool:
	for item in equipment:
		if item != null and item.has_tag(tag):
			return true
	return false


## How many levels of [param ability] its character's skills give it
## ([method Character.ability_level]); 0 without the ability, or without a character.
func ability_level(ability: StringName) -> int:
	if who == null:
		return 0
	if not _levels.has(ability):
		_levels[ability] = who.ability_level(ability)
	return _levels[ability]


## How much of [param ability], one that comes in amounts, its character's skills give it
## ([method Character.ability_amount]).
func ability_amount(ability: StringName) -> int:
	if who == null:
		return 0
	if not _amounts.has(ability):
		_amounts[ability] = who.ability_amount(ability)
	return _amounts[ability]


## Whether the next overwatch shot at it this turn is sure to miss.
func slips_overwatch() -> bool:
	return not slipped and ability_level(Abilities.LIGHTNING_REFLEXES) > 0


## Whether it may strike an enemy who walks next to it, spending a reaction: it has the
## skill, and a melee weapon. It needs nothing done beforehand, and on overwatch it is that same reaction.
func can_bladestorm() -> bool:
	return _can_strike_out_of_turn() and ability_level(Abilities.BLADESTORM) > 0


## Whether it may turn a melee hit aside and strike back, likewise.
func can_parry() -> bool:
	return _can_strike_out_of_turn() and ability_level(Abilities.PARRY) > 0


func _can_strike_out_of_turn() -> bool:
	return is_up() and reactions > 0 and blade() != null


## Whether it may move as part of a strike, and strike whoever it gets to.
func can_charge() -> bool:
	return ability_level(Abilities.CHARGE) > 0


## The reactions it has for every turn of its side's: one, and what its skills add.
func reactions_per_turn() -> int:
	return 1 + ability_amount(Abilities.VIGILANT)


## Spends a reaction on something. With the last of them goes any overwatch, which holds
## whichever are left.
func spend_reaction() -> void:
	_may_regain = true
	_was_watching = overwatching
	reactions = maxi(reactions - 1, 0)
	if reactions == 0:
		overwatching = false


## Gives back the last reaction it spent, once at the most, and has it on overwatch again if it was as it spent
## it and still has a round to fire: one that downed somebody, with the skill for that
## ([constant Abilities.CLEAN_KILL]), or that came to nothing before it could be made.
func regain_reaction() -> void:
	if not _may_regain or not is_up():
		return
	_may_regain = false
	reactions = mini(reactions + 1, reactions_per_turn())
	overwatching = _was_watching and can_fire()


## Whether its overwatch is for whoever is about to do [param deed] as well, by the kind of message that tells of
## it, and not only for whoever walks ([constant Abilities.HAIR_TRIGGER]).
func reacts_to(deed: String) -> bool:
	# Bringing somebody up is all one, with a medkit or without.
	var level := TRIGGERS.find("heal" if deed == "stabilize" else deed)
	return level >= 0 and ability_level(Abilities.HAIR_TRIGGER) > level


## Whether it hunkers down by itself as its turn ends, if it has anything to hunker down behind: after a turn
## it has attacked nobody in, or after any.
func digs_in() -> bool:
	return not all_out and (ability_level(Abilities.DUG_IN) > 0 or (ability_level(Abilities.GO_TO_GROUND) > 0 and not attacked))


## Whether it may throw everything into its attacks, whether or not it has already: it has the skill, and a melee
## weapon to gain by it.
func can_go_all_out() -> bool:
	return ability_level(Abilities.ALL_OUT_ATTACK) > 0 and blade() != null


## Throws everything into its attacks ([member all_out]), out of whatever it was hunkered down behind and with no shield
## up.
func go_all_out() -> void:
	all_out = true
	doubling = true
	hunkered = false
	lower_shield()


## Whether it may empty the magazine of a gun at somebody ([constant Abilities.UNLEASH]), actions aside: with no
## magazine there is nothing to empty, and it is only ever done once a battle ([member unleashed]).
func can_unleash(which := IN_HAND) -> bool:
	return ability_level(Abilities.UNLEASH) > 0 and not unleashed and has_magazine(which) and can_fire(which)


## Whether it may take aim, whether or not it has already.
func can_aim() -> bool:
	return ability_amount(Abilities.AIM) > 0 and carries(Item.GUN)


## What its having taken aim gives every shot of its.
func aim_bonus() -> int:
	return ability_amount(Abilities.AIM) if aiming else 0


## It has moved, or been moved, off where it was: out of whatever it was hunkered down behind, and its aim
## is gone.
func lose_footing() -> void:
	hunkered = false
	aiming = false


## Whether spending a reaction on something else would end its overwatch.
func is_last_of_overwatch() -> bool:
	return overwatching and reactions <= 1


## The chance, as a percentage, that an attack of its that hits stuns whoever it was made on
## ([constant Abilities.STOPPING_POWER]): a shot, however many of its rounds hit, or a strike, which has it
## of everyone it cleaves through as well. A grenade is none (the user's).
func stun_chance() -> int:
	return clampi(ability_amount(Abilities.STOPPING_POWER), 0, 100)


## The health [param kit], one it carries, gives back to [param target].
func heal_with(kit: Medkit, target: Combatant = null) -> int:
	return kit.heal + medkit_skill(Abilities.FIELD_MEDIC, target)


## Whether it may mark an enemy ([constant Abilities.MARK]).
func can_mark() -> bool:
	return ability_amount(Abilities.MARK) > 0


## What it marks somebody with, as [member marks] has it; nothing without the skill.
func mark_of_its() -> Vector2i:
	if not can_mark():
		return Vector2i.ZERO
	return Vector2i(ability_amount(Abilities.MARK), ability_amount(Abilities.WEAK_POINTS))


## What attacks of [param by_side]'s on it gain from its being marked.
func mark_from(by_side: int) -> Vector2i:
	return marks.get(by_side, Vector2i.ZERO)


## Marks it for [param by_side] with [param worth]. Marked twice over it is worth the best of each
## to them, never the two together.
func take_mark(by_side: int, worth: Vector2i) -> void:
	if worth != Vector2i.ZERO:
		marks[by_side] = mark_from(by_side).max(worth)


## Whether marking it would do anything for [param marker]'s side, that it is not marked with already.
func would_gain_from(marker: Combatant) -> bool:
	return mark_from(marker.side).max(marker.mark_of_its()) != mark_from(marker.side)


## [param side]'s next turn has started, and their marks are over.
func lose_marks_of(by_side: int) -> void:
	marks.erase(by_side)


## Whether the next shot it takes marks whoever it is at, before it is fired
## ([constant Abilities.TRACER_ROUNDS]): the first it takes this turn, whoever's turn it is, or every one.
func marks_by_shooting() -> bool:
	var level := ability_level(Abilities.TRACER_ROUNDS)
	return level > 1 or (level == 1 and not has_shot)


## The Grudge Marks [param by_side] holds against it.
func grudge_of(by_side: int) -> int:
	return grudges.get(by_side, 0)


## [param by_side] holds [param marks] more against it.
func be_resented(by_side: int, marks := 1) -> void:
	if marks > 0:
		grudges[by_side] = grudge_of(by_side) + marks


## The Grudge Marks an attack that has hit it gives whoever made it, [param critical] if any of it was a critical hit.
func marks_for_hit(critical: bool) -> int:
	return (
		mini(ability_level(Abilities.EVERY_SLIGHT), 1)
		+ (mini(ability_level(Abilities.LONG_MEMORY), 1) if critical else 0))


## Whether it may give an enemy a Grudge Mark ([constant Abilities.NAME_THE_DEBT]), and how far off, in tiles.
func can_name_debts() -> bool:
	return debt_reach() > 0


func debt_reach() -> int:
	return ability_amount(Abilities.NAME_THE_DEBT)


## Whether it may shoot at [param target] again, having missed them, for a reaction
## ([constant Abilities.SECOND_BARREL]).
func can_shoot_again(target: Combatant) -> bool:
	return (
		is_up() and target.is_up() and reactions > 0 and can_fire() and target.grudge_of(side) > 0
		and ability_level(Abilities.SECOND_BARREL) > 0)


## The points of its Armor a strike that hits [param target] takes off for the battle, with the melee weapon at
## [param which] of its [member blades]: the weapon's own, and one more of somebody its side holds a grudge against, with
## the skill for that ([constant Abilities.CRACK_THE_SHELL]).
func shred_on(target: Combatant, which := IN_HAND) -> int:
	var cracks := target.grudge_of(side) > 0 and ability_level(Abilities.CRACK_THE_SHELL) > 0
	return blade(which).shred + int(cracks)


## Whether it has a Devotion, whichever it is.
func is_devoted() -> bool:
	return not devotion.is_empty()


## Whether it is devoted to [param to], and has the skill [param ability] for that.
func is_devoted_with(to: StringName, ability: StringName) -> bool:
	return devotion == to and ability_level(ability) > 0


## How much of [param ability], one that comes in amounts, being devoted to [param to] gives it; 0 while it is not.
func devoted_amount(to: StringName, ability: StringName) -> int:
	return ability_amount(ability) if devotion == to else 0


## The Devotions it has learned, which it may still choose from with none taken up ([method can_devote]).
func devotions() -> Array[StringName]:
	return DEVOTIONS.filter(func(which: StringName) -> bool: return ability_amount(which) > 0)


func can_devote() -> bool:
	return not is_devoted() and not devotions().is_empty()


## What enemies near it lose for fear of it, of their Evasion and their chance to hit
## ([constant Abilities.FEARSOME]), and how far off they do.
func fearsome() -> int:
	return ability_amount(Abilities.FEARSOME) if is_devoted() else 0


func fear_reach() -> int:
	return FACTION_REACH + ability_amount(Abilities.LONG_SHADOW)


## Whether enemies near it have no Strength for it, or are a tile short on every move.
func saps() -> bool:
	return is_devoted_with(Abilities.DEVOTION_TO_BLOOD, Abilities.SAPPING_PRESENCE)


func drags() -> bool:
	return is_devoted_with(Abilities.DEVOTION_TO_CHANGE, Abilities.DRAGGING_PRESENCE)


## How far off the furthest of its auras tells on enemies, in tiles: 0 with none.
func aura_reach() -> int:
	if fearsome() > 0:
		return fear_reach()
	return FACTION_REACH if saps() or drags() else 0


## Whether it may ask others to shoot at whoever it shoots at ([Assist]); how far off they may be; how many of them for
## one shot; what it adds to the damage of theirs; and whether they spend no reaction on it.
func can_ask() -> bool:
	return ability_level(Abilities.ASSIST) > 0


func assist_reach() -> int:
	return FACTION_REACH + ability_amount(Abilities.CARRYING_VOICE)


func most_assists() -> int:
	return 1 + ability_level(Abilities.FIRING_LINE) if can_ask() else 0


func assist_damage() -> int:
	return ability_amount(Abilities.CONCENTRATED_FIRE)


func asks_for_nothing() -> bool:
	return ability_level(Abilities.STANDING_ORDERS) > 0


## Whether it may hand somebody one of its actions ([constant Abilities.LEND_A_HAND]), and how far off, in tiles.
func can_lend() -> bool:
	return lend_reach() > 0


func lend_reach() -> int:
	return ability_amount(Abilities.LEND_A_HAND)


## Whether it has room for an action more: never above what it has for a turn.
func wants_action() -> bool:
	return is_up() and actions < actions_per_turn


## Whether it may inspire others, having done so this turn or not, how far off, and what with, as [member inspired] has
## it.
func can_inspire() -> bool:
	return ability_amount(Abilities.INSPIRE) > 0


func inspire_reach() -> int:
	return FACTION_REACH + ability_amount(Abilities.RALLYING_CRY)


func inspiration() -> Vector3i:
	return Vector3i(
		ability_amount(Abilities.INSPIRE), ability_amount(Abilities.BATTLE_FERVOR), ability_amount(Abilities.SECOND_WIND))


## Is inspired with [param with], as [member inspired] has it, and returns the health it gains by it: what that offers
## over what it has been offered this turn already, up to its most.
func be_inspired(with: Vector3i) -> int:
	var more := maxi(with.z - inspired.z, 0)
	inspired = inspired.max(with)
	return heal(more)


## The gold each coin it walks on to is worth to its side, and each enemy it downs, the first time in a battle
## ([constant Abilities.UNMATCHED_GREED]).
func coin_gold() -> int:
	return GREEDY_COIN if ability_level(Abilities.UNMATCHED_GREED) > 0 else Battle.COIN_GOLD


func kill_gold() -> int:
	return gold_for_kill(ability_level(Abilities.UNMATCHED_GREED))


## What downing an enemy is worth to somebody with [param greed] levels of that.
static func gold_for_kill(greed: int) -> int:
	return GREEDY_KILL if greed > 1 else 0


## It has reacted without spending anything on it: there is no reaction to have back for that
## ([method regain_reaction]).
func react_for_nothing() -> void:
	_may_regain = false


## The armor it wears, or null.
func armor() -> Armor:
	for item in equipment:
		if item is Armor:
			return item as Armor
	return null


## Its Armor: what the armor it wears takes off every hit, less what has been hacked off
## it. 0 without any, or with none of it left, but it is wearing it still ([method armor]). So for one that is
## [member all_out].
func armor_value() -> int:
	return maxi(full_armor() - shredded, 0) if not all_out else 0


## What the armor it wears was worth as the battle began, with what its skill for wearing it adds
## ([constant Abilities.MASTER_FITTING]).
func full_armor() -> int:
	return Character.fitted(armor(), ability_level(Abilities.MASTER_FITTING))


## Its Defense as it counts now, but for its shield's: none while it is [member all_out].
func defense_value() -> int:
	return total_of(defense_parts())


## Each thing that makes up its Defense, against [param blow] if one is given, as a [code][name, points][/code] pair:
## its own, and what its skills give. None while it is [member all_out].
func defense_parts(blow: Blow = null) -> Array:
	if all_out:
		return []
	return worth_naming([
		["Defense", defense],
		["Devotion to Survival", devoted_amount(Abilities.DEVOTION_TO_SURVIVAL, Abilities.DEVOTION_TO_SURVIVAL)],
		["Flawless Guard", 1 if is_devoted_with(Abilities.DEVOTION_TO_PERFECTION, Abilities.FLAWLESS_GUARD) else 0],
		["Unbowed", 1 if _resents(blow, Abilities.UNBOWED) else 0],
	])


## Whether its skill [param ability], for those it holds a grudge against, is for whoever [param blow] comes from.
func _resents(blow: Blow, ability: StringName) -> bool:
	return blow != null and blow.is_resented_by(side) and ability_level(ability) > 0


## Those of [param parts], [code][name, amount][/code] pairs, that come to anything.
static func worth_naming(parts: Array) -> Array:
	return parts.filter(func(part: Array) -> bool: return part[1] != 0)


## What [param parts] come to together.
static func total_of(parts: Array) -> int:
	return parts.reduce(func(sum: int, part: Array) -> int: return sum + part[1], 0)


## Hacks [param points] of its Armor off for the rest of the battle, or what is left of it,
## and returns how many that was.
func shred(points: int) -> int:
	var lost := mini(points, armor_value())
	shredded += lost
	return lost


## The shield it raises, or null without one: of two, the one that stops more.
func shield() -> Shield:
	var best: Shield = null
	for item in equipment:
		if item is Shield and item.has_tag(Item.SHIELD):
			if best == null or (item as Shield).raised_defense > best.raised_defense:
				best = item as Shield
	return best


## Whether it may raise its shield against a hit: it has one, not raised already, and a
## reaction to spend on it. On overwatch it is one of those it holds.
func can_raise_shield() -> bool:
	return is_up() and not all_out and reactions > 0 and not shield_raised and shield() != null


## Raises its shield for the rest of the turn, spending a reaction.
func raise_shield() -> void:
	spend_reaction()
	shield_raised = true


## The turn it was raised in is over; but some have theirs up all the time ([constant Abilities.NEVER_LOWERED]), and only
## put it down to throw everything into their attacks.
func lower_shield() -> void:
	shield_raised = keeps_shield_up()


## Whether its shield is up without being raised, and stays so.
func keeps_shield_up() -> bool:
	return is_up() and shield() != null and not all_out and ability_level(Abilities.NEVER_LOWERED) > 0


## What its shield adds to its [member defense] while it is raised, against [param blow] if one is given; 0 while it is
## not.
func raised_defense(blow: Blow = null) -> int:
	return shield_defense(blow) if shield_raised else 0


## What its shield adds raised, whether or not it is: more against somebody it holds a grudge against, with the skill for
## that ([constant Abilities.HELD_AGAINST_THEM]). 0 without a shield.
func shield_defense(blow: Blow = null) -> int:
	return shield().raised_defense + held_against(blow) if shield() != null else 0


## The part of that which is for the grudge.
func held_against(blow: Blow) -> int:
	return 1 if _resents(blow, Abilities.HELD_AGAINST_THEM) else 0


## Whether it carries a shield that it can hunker down behind anywhere, in cover or not
## ([member Shield.hunker_anywhere]).
func can_hunker_anywhere() -> bool:
	for item in equipment:
		if item is Shield and (item as Shield).hunker_anywhere:
			return true
	return false


## Whether it is hunkered down behind such a shield: in full cover then, whichever side it
## is shot at from and whatever else is round it ([method LineOfSight.find_shot]).
func is_behind_shield() -> bool:
	return hunkered and can_hunker_anywhere()


## How many tiles one move takes it, a move being an action spent walking: its next, or
## the one it makes [param after] others from now. Its [member move_range], and on a turn's first what
## its skills add to that ([constant Abilities.MOBILITY]); but in armor
## that shortens every move after the first, less ([member Armor.later_move_penalty]). Devoted to change, it goes further, and
## near an enemy with the skill for that every move is a tile short ([method LineOfSight.is_dragged]), but always a tile
## at least.
func move_tiles(after := 0) -> int:
	return _stride(after, is_dragged())


## Whether an enemy near it has every move of its a tile short, from where it stands now.
func is_dragged() -> bool:
	return on != null and LineOfSight.new(on).is_dragged(self)


func _stride(after: int, dragged: bool) -> int:
	var worn := slowing_armor()
	var tiles := move_range
	if moves + after == 0:
		tiles += (
			ability_amount(Abilities.MOBILITY)
			+ devoted_amount(Abilities.DEVOTION_TO_CHANGE, Abilities.DEVOTION_TO_CHANGE))
	elif worn != null:
		tiles = worn.later_move(move_range)
	if is_devoted_with(Abilities.DEVOTION_TO_CHANGE, Abilities.WARPED_STRIDE):
		tiles += 1
	return maxi(tiles - 1, 1) if dragged else tiles


## The armor it wears, if it may slow it down ([method Character.slowing_armor]); or null.
func slowing_armor() -> Armor:
	return armor() if ability_level(Abilities.UNBURDENED) == 0 else null


## The moves it can still make this turn: one for each action it has left, and those it has for
## nothing.
func moves_left() -> int:
	return actions + free_moves


## Makes [param cost] moves, the free ones first, or fails with fewer than that left.
func spend_moves(cost: int) -> bool:
	if cost > moves_left():
		return false
	var free := mini(cost, free_moves)
	free_moves -= free
	actions -= cost - free
	moves += cost
	return true


## The furthest it can walk in [param cost] moves, made from now on.
func tiles_for(cost: int) -> int:
	var tiles := 0
	var dragged := is_dragged()
	for after in cost:
		tiles += _stride(after, dragged)
	return tiles


## The moves a walk of [param tiles] tiles takes it, from now: whole ones, however little
## of the last it uses.
func moves_for(tiles: int) -> int:
	var cost := 0
	var dragged := is_dragged()
	while tiles > 0:
		tiles -= maxi(_stride(cost, dragged), 1)
		cost += 1
	return cost


## The gun at [param which] of its [member guns], or in its hands; null for none. So for
## all that is asked of a gun below.
func gun(which := IN_HAND) -> Weapon:
	which = drawn if which == IN_HAND else which
	return guns[which] if which >= 0 and which < guns.size() else null


## The melee weapon at [param which] of its [member blades], or the one it last used; null
## for none.
func blade(which := IN_HAND) -> Weapon:
	which = drawn_blade if which == IN_HAND else which
	return blades[which] if which >= 0 and which < blades.size() else null


## The shots left in a gun's magazine.
func rounds_in(which := IN_HAND) -> int:
	return loads[drawn if which == IN_HAND else which] if gun(which) != null else 0


## How many shots a gun's magazine holds: 0 without a gun that has one.
func magazine_size(which := IN_HAND) -> int:
	var asked := gun(which)
	return asked.magazine if asked != null and asked.has_magazine() else 0


func has_magazine(which := IN_HAND) -> bool:
	return magazine_size(which) > 0


## Whether it has a shot to fire: one left in the gun's magazine, or a gun with none
## to run out of.
func can_fire(which := IN_HAND) -> bool:
	return gun(which) != null and (rounds_in(which) > 0 or not has_magazine(which))


func can_reload(which := IN_HAND) -> bool:
	return has_magazine(which) and rounds_in(which) < magazine_size(which)


## Actions its next shot takes: [member Weapon.shoot], and after its first of the turn with
## that gun [member Weapon.additional_attack_actions] more. The first of the turn with any gun takes one fewer with the
## skill for it ([constant Abilities.QUICKDRAW]), which is none for one that takes 1.
func shoot_cost(which := IN_HAND) -> int:
	var asked := gun(which)
	if asked == null:
		return 1
	var again: bool = fired.get(drawn if which == IN_HAND else which, 0) > 0
	var cost := asked.shoot + (asked.additional_attack_actions if again else 0)
	if ability_level(Abilities.QUICKDRAW) == 0 or fired.values().any(func(shots: int) -> bool: return shots > 0):
		return cost
	return maxi(cost - 1, 0)


## The fewest actions it must have left to go on overwatch: [member Weapon.shoot], however
## many shots it has taken and whatever its first would cost it, as the shot it holds is no part of this turn.
func overwatch_cost(which := IN_HAND) -> int:
	return gun(which).shoot if gun(which) != null else 1


## Actions its next strike takes: [member Weapon.strike], and after its first of the
## turn with that melee weapon [member Weapon.additional_attack_actions] more.
func strike_cost(which := IN_HAND) -> int:
	var asked := blade(which)
	if asked == null:
		return 1
	var again: bool = struck.get(drawn_blade if which == IN_HAND else which, 0) > 0
	return asked.strike + (asked.additional_attack_actions if again else 0)


func reload_cost(which := IN_HAND) -> int:
	return gun(which).reload if gun(which) != null else 1


## Whether it has lost health, up or down, so a medkit would do something.
func is_wounded() -> bool:
	return health < max_health and not is_dead()


## Spends [param cost] actions. False, spending nothing, without enough left.
func spend(cost: int) -> bool:
	if cost > actions:
		return false
	actions -= cost
	return true


## What [param blow] would take off its health: what it is worth, less its Armor but for
## what that goes through, its defense, and its shield's while that is raised, down to none.
func damage_from(blow: Blow) -> int:
	return _left_of(blow, shield_raised, raised_defense(blow))


## What the same hit would take off it behind its shield, raised already or not.
func damage_behind_shield(blow: Blow) -> int:
	return _left_of(blow, true, shield_defense(blow)) if shield() != null else damage_from(blow)


## The least and the most that [param blow], not rolled yet, may take off its health.
func damage_range(blow: Blow) -> Vector2i:
	return Vector2i(damage_from(blow.least()), damage_from(blow.most()))


## The same behind its shield.
func damage_range_behind_shield(blow: Blow) -> Vector2i:
	return Vector2i(damage_behind_shield(blow.least()), damage_behind_shield(blow.most()))


func _left_of(blow: Blow, shield_up: bool, from_shield: int) -> int:
	return maxi(
		blow.worth(shield_up) - armor_against(blow) - total_of(defense_parts(blow)) - from_shield, 0)


## The points of its Armor that [param blow] does not go through.
func armor_against(blow: Blow) -> int:
	return maxi(armor_value() - piercing_of(blow), 0)


## The points of its Armor that [param blow] would go through, were they there: its Armor Piercing, less what its skills
## make of that ([constant Abilities.HARDENED_SHELL], [constant Abilities.GRUDGE_HARDENED]).
func piercing_of(blow: Blow) -> int:
	var hardened := int(is_devoted_with(Abilities.DEVOTION_TO_SURVIVAL, Abilities.HARDENED_SHELL))
	return maxi(blow.piercing - hardened - int(_resents(blow, Abilities.GRUDGE_HARDENED)), 0)


## Takes [param blow], and returns what it was worth: what it would have taken off, had it
## that much to lose. Every hit in a [Battle] comes through here.
func take_damage(blow: Blow) -> int:
	var taken := damage_from(blow)
	var before := health
	lose(taken)
	if health < before and health > 0 and not _hurt_already and ability_level(Abilities.FED_BY_PAIN) > 0 and is_devoted():
		_hurt_already = true
		fed += 1
	return taken


## Loses [param amount] of its health, as a player's game sees it do as well as in the battle: down to none, but for one
## that refuses to die, which is left on 1, and on that through the rest of the same attack
## ([constant Abilities.REFUSE_TO_DIE]).
func lose(amount: int) -> void:
	if amount >= health and (_holding_on or refuses_to_die()):
		_holding_on = true
		refused = true
		health = 1
	else:
		health -= amount


## Whether what would down it now would leave it on 1 instead.
func refuses_to_die() -> bool:
	return is_up() and is_devoted() and not refused and ability_level(Abilities.REFUSE_TO_DIE) > 0


## The attack that was being made is over, or another has begun: what counts once an attack may count again.
func attack_over() -> void:
	_holding_on = false
	_hurt_already = false


## Gives back [param amount] health, never above its most, and returns what it
## gained. At its most, it is not dying any more.
func heal(amount: int) -> int:
	var before := health
	health += maxi(amount, 0)
	if health >= max_health:
		dying = 0
	return health - before


## What a player's game is told of it, to send. For its [param own] side it says
## which of their characters it is; for another, who has no such character, the
## character's whole sheet, less the id only its own roster knows it by.
func facts(own: bool) -> Dictionary:
	var sheet := {}
	if not own and who != null:
		sheet = RosterStore.write_character(who)
		sheet["uid"] = ""
	return {
		"id": id, "side": side, "node": node, "name": display_name, "color": color, "figure": figure, "livery": livery,
		"character": character if own else "", "sheet": sheet,
		"position": position, "health": health, "max_health": max_health, "dying": dying, "weakened": weakened,
		"defense": defense,
		"evasion": evasion, "aim": aim, "melee_accuracy": melee_accuracy, "strength": strength,
		"move_range": move_range, "sight_range": sight_range, "height_bonus": height_bonus,
		"actions_per_turn": actions_per_turn, "actions": actions, "moves": moves, "free_moves": free_moves,
		"fired": fired.duplicate(), "struck": struck.duplicate(),
		"reactions": reactions, "overwatching": overwatching, "slipped": slipped, "has_shot": has_shot,
		"attacked": attacked, "aiming": aiming, "all_out": all_out, "doubling": doubling, "hunkered": hunkered, "marks": marks.duplicate(),
		"shield_raised": shield_raised, "shredded": shredded, "stunned": stunned,
		"inspired": inspired, "has_inspired": has_inspired, "devotion": devotion, "fed": fed, "refused": refused,
		"grudges": grudges.duplicate(),
		"loads": loads.duplicate(), "gun": drawn, "blade": drawn_blade,
		"medkits_used": medkits_used.duplicate(), "grenades_used": grenades_used.duplicate(), "unleashed": unleashed,
		"equipment": equipment.map(Combatant.path_of),
	}


## Becomes what [param told], another's [method facts], says it is. A unit its map
## places keeps the gear the map gave it if any of that is the map's own, which has no path to be told by
## ([method path_of]).
func take_facts(told: Dictionary) -> void:
	id = told.id
	side = told.side
	node = told.node
	character = told.character
	display_name = told.name
	color = told.color
	figure = told.figure
	livery.assign(told.livery)
	max_health = told.max_health
	defense = told.defense
	evasion = told.evasion
	aim = told.aim
	melee_accuracy = told.melee_accuracy
	strength = told.strength
	move_range = told.move_range
	sight_range = told.sight_range
	height_bonus = told.height_bonus
	actions_per_turn = told.actions_per_turn
	position = told.position
	if node.is_empty() or not told.equipment.has(""):
		equipment = []
		for path: String in told.equipment:
			var item := Combatant.item_at(path)
			if item != null:
				equipment.append(item)
		take_in_hand()
	health = told.health
	dying = told.dying
	weakened = told.weakened
	actions = told.actions
	moves = told.moves
	free_moves = told.free_moves
	fired = told.fired.duplicate()
	struck = told.struck.duplicate()
	reactions = told.reactions
	overwatching = told.overwatching
	slipped = told.slipped
	has_shot = told.has_shot
	attacked = told.attacked
	aiming = told.aiming
	all_out = told.all_out
	doubling = told.doubling
	marks = told.marks.duplicate()
	hunkered = told.hunkered
	shield_raised = told.shield_raised
	shredded = told.shredded
	stunned = told.stunned
	take_faction_facts(told)
	loads.assign(told.loads)
	drawn = told.gun
	drawn_blade = told.blade
	medkits_used.assign(told.medkits_used)
	grenades_used.assign(told.grenades_used)
	unleashed = told.unleashed


## The part of [param told] that comes of factions' skills, which is all of it told anew whenever any of it changes.
func take_faction_facts(told: Dictionary) -> void:
	inspired = told.inspired
	has_inspired = told.has_inspired
	devotion = told.devotion
	fed = told.fed
	refused = told.refused
	grudges = told.grudges.duplicate()


## The path [param item] is found by in every copy of the game; empty for none,
## or for one kept inside a scene, which has none of its own.
static func path_of(item: Item) -> String:
	return item.resource_path if item != null and not item.resource_path.contains("::") else ""


## The item at [param path], or null.
static func item_at(path: String) -> Item:
	return load(path) as Item if path.begins_with("res://Resources/") and ResourceLoader.exists(path) else null


## How near it is to dying, in words, for one who is down.
func dying_words() -> String:
	return "Dying %d / %d" % [dying, Character.DYING_LIMIT]
