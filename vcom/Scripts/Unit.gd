## A unit on the combat map, as a player's game shows it: its figure, which plays
## out what the unit does, and what is known of it.
##
## The unit itself is in the [Battle], which carries out its actions. Here it has
## a [Combatant] of its own, [member state], filled in with what the battle has
## told this game of it; everything the map and the HUD read of a unit is read
## from there, and the properties below are only its. What a unit does is played
## out by the methods here ([method shoot_at], [method strike],
## [method throw_at], [method use_medkit], [method reload], [method walk]), given
## what the battle says came of it: they decide nothing, and roll nothing.
##
## A squad member is someone on the roster ([member character]); its name,
## colour, stats and equipment are theirs, as the battle took them. An enemy of
## the map's own, or the test harness's units, start out with what the scene
## gives them, and carry only their [member weapon]. Another player's units are
## told of as whole as the player's own, and their [member character] is a copy,
## only to be looked at ([UnitInfoScreen]).
## UI reads [member color] until real portraits exist.
##
## It is seen as its [member model], a rigged figure that plays out what it
## does: it turns and runs as the unit walks, raises its gun to shoot, swings
## and throws, flinches, leans out of its cover while a shot has caught it
## doing so ([method lean_out]), collapses when it goes down and gets to its feet when it is brought up again
## ([method go_down], [method get_up]), and breaks apart when it dies
## ([method TerrainDestruction.break_figure]). Each moment that matters is shown
## where the figure has got to it: a shot goes off once the gun is up, a blow
## lands when the swing does, and a grenade leaves the hand at the top of the
## throw. A hit that takes health is announced ([signal hurt]) with where it
## landed on the figure, for [Blood] to wound it there.
class_name Unit
extends Node3D

signal health_changed(health: int, max_health: int)
signal actions_changed(remaining: int, per_turn: int)
signal reactions_changed(left: int, per_turn: int)
signal overwatch_changed(watching: bool)
signal hunker_changed(hunkered: bool)
signal aim_changed(aiming: bool)
## It has thrown everything into its attacks, or its next turn has come round and it is over.
signal all_out_changed(all_out: bool)
signal shield_changed(raised: bool)
## It was stunned, or its next turn has come round and it is over it.
signal stun_changed(stunned: bool)
## It was marked ([member Combatant.marks]), or a mark on it is over.
signal mark_changed(marked: bool)
## The rounds left in its gun's magazine changed: one fired, or a reload.
signal rounds_changed(rounds: int, magazine: int)
## Something of it that comes of factions' skills has changed: what it is inspired with, its Devotion, the Grudge Marks held
## against it, or the enemies near it whose presence tells on it ([method look_about]).
signal faction_changed
## Emitted as the unit goes down ([method go_down]), still standing as the hit found it: it stays on the map, lying where it fell,
## until it is brought up again or dies.
signal downed
## Emitted as it is brought up again ([method get_up]), still lying there.
signal got_up
## How near it is to dying has changed ([member Combatant.dying]).
signal dying_changed(dying: int)
## Emitted as the unit leaves the map, while it is still whole enough to be
## read from. Whoever was holding on to it should let go.
signal died
## Emitted as a hit takes [param taken] health off the unit, more than none,
## before it can die of it: for [Blood] to wound its figure and spray. Where the
## hit came from, where on the body it landed and the way a slash swept across
## it are as [method take_hit] was given them.
signal hurt(taken: int, from: Vector3, at: Vector3, blasted: bool, sweep: Vector3)
## Seconds between one shot and the next of a magazine emptied after somebody who is down.
const SHOT_GAP := 0.4
## Physics layer holding the bodies that mouse clicks on units are tested
## against. Nothing collides with it, so it never affects movement.
const PICK_LAYER := 1 << 1
## Physics layer holding the bodies debris bumps off. A unit pushes debris
## aside as it moves and is never pushed back, so it never affects movement
## either.
const BODY_LAYER := 1 << 3
## How far above a unit's feet the body debris bumps off starts, in cells.
## Debris lying flat on the ground is stood among rather than ground into it.
const BODY_CLEARANCE := 0.15
## Every unit, whichever side it is on.
const GROUP := &"units"
## Where the scenes of figures are ([method wear]): nothing else is loaded for one.
const FIGURES := "res://Scenes/"
## How fast a unit gathers speed when the ground under it gives way, in cells
## per second per second.
const FALL_ACCELERATION := 9.8
## How far out from the middle of its tile a mouse click picks the unit, in
## cells: its figure, arms down and gun in hand.
const PICK_RADIUS := 0.3
## How high off its feet a unit's blow comes from, in cells: about its chest.
const STRIKE_HEIGHT := 1.1
## The same of one lying on the ground, and what of it a click finds and debris bumps off, in cells: how far round the
## middle of its tile, and how high.
const LYING_HEIGHT := 0.45
const LYING_RADIUS := 0.5
const LYING_TOP := 0.85
## Seconds one struck down between two tiles slides on to the one it lies on.
const COLLAPSE_SECONDS := 0.3
## How many more times a hit on a target caught leaning out of its cover picks
## where it is seen to land, while the cover hides the place picked from the
## gun; and how far short of that place, in cells, the cover is looked for.
const LEAN_WOUND_TRIES := 8
const LEAN_WOUND_CLEARANCE := 0.05

## What is known of the unit: what the rules read of it, as the [Battle] has it.
## First, since every property below is only a way to it.
## Tiles from one footfall to the next: the run's own stride.
const STRIDE := 1.0
## Seconds a blow takes to knock a unit back a tile, and what of a tile one with nowhere
## to go is thrown against what is behind it, and how long that takes it, there and back.
const PUSH_SECONDS := 0.28
const SLAM_REACH := 0.2
const SLAM_SECONDS := 0.07
## How far ahead a unit with nobody to aim at has its gun up, in cells.
const AIM_AHEAD := 6.0
## A fall of less than this, in cells, is a stumble: nothing is heard of it.
const HEARD_FALL := 0.4
## How much of a unit in the way of a view from close to is not there to be seen.
const SEE_THROUGH := 0.82

var state := Combatant.new()

## Set in a scene for a unit the map places itself, as is everything down to its
## marksmanship; replaced by its [member character]'s when it has one.
@export var display_name := "Unit":
	get:
		return state.display_name
	set(value):
		state.display_name = value
## Who this unit is on the roster: the same resource [member Campaign.roster]
## holds. Null for anyone else's unit.
@export var character: Character
@export var max_health := 10:
	get:
		return state.max_health
	set(value):
		state.max_health = value
## Taken off the damage of every hit this unit takes, down to none. What its armor takes
## off is apart from it ([method Combatant.armor_value]).
@export var defense := 0:
	get:
		return state.defense
	set(value):
		state.defense = value
@export var actions_per_turn := 3:
	get:
		return state.actions_per_turn
	set(value):
		state.actions_per_turn = value
## Tiles the unit can walk for each action point spent moving, its character's armor
## counted; some armor takes more off every one after a turn's first
## ([method Combatant.move_tiles]).
@export var move_range := 4:
	get:
		return state.move_range
	set(value):
		state.move_range = value
## How far the unit can see, and so shoot, in tiles.
@export var sight_range := 20:
	get:
		return state.sight_range
	set(value):
		state.sight_range = value
## The gun this unit shoots with. A plain rifle if the scene leaves it unset
## ([constant Combatant.PLAIN_RIFLE]); the first gun its [member character] has
## equipped when it has one, Weapon 1 before Weapon 2, or null when they have
## none, since the unit is then offered nothing to shoot with.
@export var weapon: Weapon:
	get:
		return state.weapon
	set(value):
		state.weapon = value
## What decides this unit's actions when the computer plays it. The squad
## leaves it empty; an enemy without one sits its turns out.
@export var ai: EnemyAI:
	get:
		return state.ai
	set(value):
		state.ai = value

@export_group("Marksmanship")
## Chance to hit before anything about the shot is taken into account.
@export var aim := 90:
	get:
		return state.aim
	set(value):
		state.aim = value
## Chance to land a melee strike before the target's evasion is taken off:
## what [member aim] is to a shot (see [method HitChance.for_strike]).
@export var melee_accuracy := 90:
	get:
		return state.melee_accuracy
	set(value):
		state.melee_accuracy = value
## Added to [member melee_weapon]'s damage in every strike that lands, before
## the target's armor and defense come off it. Nothing to shots.
@export var strength := 0:
	get:
		return state.strength
	set(value):
		state.strength = value
## Taken off the chance of anyone shooting at this unit, or striking at it.
@export var evasion := 0:
	get:
		return state.evasion
	set(value):
		state.evasion = value
## Added per tile this unit stands above what it is shooting at, and taken
## off per tile below it.
@export var height_bonus := 5:
	get:
		return state.height_bonus
	set(value):
		state.height_bonus = value

## Which unit it is to the [Battle], which numbers them. 0 without one.
var id: int:
	get:
		return state.id
var health: int:
	get:
		return state.health
	set(value):
		state.health = value
		health_changed.emit(health, max_health)
var actions_remaining: int:
	get:
		return state.actions
	set(value):
		state.actions = value
		actions_changed.emit(actions_remaining, actions_per_turn)

## The moves it still has to make for nothing this turn ([member Combatant.free_moves]).
var free_moves: int:
	get:
		return state.free_moves

## The reactions the unit still has: one a turn, or more with the skill for it
## ([method Combatant.reactions_per_turn]). Reactions are taken outside
## the unit's own turn, in answer to something another unit does, and like
## Pathfinder's the unit gets them back at the start of its turn.
var reactions: int:
	get:
		return state.reactions
	set(value):
		state.reactions = value
		reactions_changed.emit(value, reactions_per_turn)
var reactions_per_turn: int:
	get:
		return state.reactions_per_turn()

## Whether the unit is on overwatch: holding its reactions for a shot at an
## enemy it sees move, taken when the player calls for it (see [Reactions]).
## Spending the last of them, or the unit's next turn coming round, takes it off.
var overwatching: bool:
	get:
		return state.overwatching
	set(value):
		if state.overwatching == value:
			return
		state.overwatching = value
		if model != null:
			model.overwatching = value
		if value:
			_sound(_armor_sound("_move"))
		overwatch_changed.emit(value)

## Whether the unit has hunkered down ([HunkerDownAction]): every shot at it
## that its cover counts against loses [constant HitChance.HUNKER] more aim
## ([method HitChance.hunker_penalty]). Moving stands it up ([method start_walk],
## [method drop_to]), as does its next turn coming round.
var hunkered: bool:
	get:
		return state.hunkered
	set(value):
		if state.hunkered == value:
			return
		state.hunkered = value
		if model != null:
			model.hunkered = value
		if value:
			_sound(_armor_sound("_move"))
		hunker_changed.emit(value)

## Whether the unit has taken aim ([AimAction]), which every shot of its is the more likely to hit for
## ([method Combatant.aim_bonus]) until it is moved from where it is: by itself, a blow or a fall. Unlike
## hunkering down, its next turn coming round does not end it.
var aiming: bool:
	get:
		return state.aiming
	set(value):
		if state.aiming == value:
			return
		state.aiming = value
		if value:
			_sound(&"aim")
		aim_changed.emit(value)

## Whether the unit has thrown everything into its attacks ([AllOutAttackAction]): until its next turn starts nothing
## protects it, and for what is left of this one its strikes do double ([member Combatant.all_out]).
var all_out: bool:
	get:
		return state.all_out
	set(value):
		if state.all_out == value:
			return
		if value:
			hunkered = false
			shield_raised = false
			state.go_all_out()
			_sound(&"all_out")
		else:
			state.all_out = false
			state.doubling = false
		all_out_changed.emit(value)

## Whether the unit has its shield raised ([method raise_shield]), which adds to its defense
## until the turn is over. Its figure holds it up in front of it all the while.
var shield_raised: bool:
	get:
		return state.shield_raised
	set(value):
		if state.shield_raised == value:
			return
		state.shield_raised = value
		if model != null:
			model.shield_raised = value
		shield_changed.emit(value)

## Whether a critical strike has stunned the unit, or a hit of somebody with the skill for it
## ([method Combatant.stun_chance]), which takes
## [constant Battle.STUN_ACTIONS] off the actions it starts its next turn with. Stunned
## again before then, it is no worse off.
var stunned: bool:
	get:
		return state.stunned
	set(value):
		if state.stunned == value:
			return
		state.stunned = value
		stun_changed.emit(value)

## What the unit is marked with, by the side that marked it ([member Combatant.marks]), as the player
## is shown it.
var marks: Dictionary:
	get:
		return state.marks
	set(value):
		if state.marks == value:
			return
		state.marks = value.duplicate()
		mark_changed.emit(not value.is_empty())

## What enemies near it do to it only by being there, as it stands now, in words such as "Fearsome -5"
## ([method look_about]): none for nearly everyone.
var auras: Array[String] = []

## The rounds left in the magazine of [member weapon], the gun in its hands
## ([method rounds_in] for another it carries): full as the unit enters the
## map, so every battle starts with a full one, one fewer for every shot it
## fires, reactions included, and full again after a reload ([method reload]).
## Always 0 for a weapon with no magazine ([method Weapon.has_magazine]), which
## [method can_fire] lets fire anyway.
var rounds: int:
	get:
		return state.rounds
	set(value):
		state.rounds = value
		rounds_changed.emit(rounds, magazine_size())

## Everything the unit carries into battle, whose tags decide which actions it
## has ([method UnitAction.is_granted]). It never changes in a battle: what is used there is only spent for it.
var equipment: Array[Item]:
	get:
		return state.equipment
## Every gun it carries, and every kind of melee weapon, Weapon 1 before Weapon 2, each
## with actions of its own for the player to choose between ([UnitAction]). What is asked
## of one is asked by its place here.
var guns: Array[Weapon]:
	get:
		return state.guns
var blades: Array[Weapon]:
	get:
		return state.blades
## The melee weapon the unit last struck with: the first one [member equipment]
## holds until then. Null when it has none, and so no Strike.
var melee_weapon: Weapon:
	get:
		return state.melee_weapon
## The grenade the unit throws next: the first one [member equipment] holds,
## Item 1 before Item 2 before Item 3, that it has a throw of left this battle ([method Combatant.grenade_uses]). Null
## without one.
var grenade: Grenade:
	get:
		return state.grenade

## What the battle says of it as it enters the map ([method Combatant.facts]), for
## one spawned for the battle; empty for one its map places, which is told once it
## is there ([method take_facts]).
var arriving := {}

## The figure the unit is seen as, its Model child. Null in a scene that gives
## it none, and once the unit has died: it has broken apart then.
var model: CharacterModel

## The tween walking the unit or dropping it. Null, or finished, while it
## stands still.
var _motion: Tween
## The body debris bumps off. Null for a unit with no Model to shape it by.
var _body: AnimatableBody3D
## The body mouse clicks land on. Null for a unit with no Model to shape it by.
var _pick: StaticBody3D
## Why the unit is not seen, if it is not: what it stands on is cut away from the view
## ([method set_cut_away]), or it is in the fog of war ([method set_fogged]).
var _cut_away := false
var _fogged := false
## How far out of its tile the unit's figure leans while it leans out of its
## cover, across the ground in the world ([method lean]). Only for show.
var _lean := Vector3.ZERO
## Where it was a frame ago, and how far it has come since its last footfall.
var _stood_at := Vector3.INF
var _strode := STRIDE * 0.5
## Whether it has been called over it that it has refused to die ([member Combatant.refused]).
var _refusal_called := false
## Where it comes to lie if what is being played out has it go down, as the battle says ([method Playback.foretell]): on the tile
## it was walking off or on to. Null while nothing is told of that.
var falls_to: Variant = null
## The last hit, as [method take_hit] was given it: where it came from
## (unknown, infinite, until the unit is first hit), whether it was a blast,
## where on the body it landed (infinite if no one chose) and the way a blade
## swept across it. Only for show: if it kills the unit, its figure breaks
## apart the way it went ([method TerrainDestruction.break_figure]).
var hit_from := Vector3.INF
var hit_blasted := false
var hit_at := Vector3.INF
var hit_sweep := Vector3.ZERO

## Placeholder identity colour, the one the Model child's body is painted.
var color: Color:
	get:
		var body := model if model != null else get_node_or_null(^"Model") as CharacterModel
		return body.tint if body != null and body.tint.a > 0.0 else Color.WHITE


## The unit [param combatant] is seen as, or null if it is not on this map any
## more.
static func of(combatant: Combatant) -> Unit:
	return combatant.view as Unit if combatant != null and is_instance_valid(combatant.view) else null


func _ready() -> void:
	add_to_group(GROUP)
	state.view = self
	model = get_node_or_null(^"Model") as CharacterModel
	if model != null:
		model.began.connect(_on_began)
	if not arriving.is_empty():
		take_facts(arriving)
	else:
		# As its scene has it, until a battle says otherwise.
		if character != null:
			state.take_character(character)
			_paint(character.color)
		else:
			state.carry_only_weapon()
		state.ready_up()
		if character != null:
			state.health = maxi(character.health, 1)
		_dress()
	_add_bodies()


## Becomes what the battle says it is ([method Combatant.facts]): as it enters the
## map, or a map opened again part way through a battle.
func take_facts(facts: Dictionary) -> void:
	state.take_facts(facts)
	wear(state.figure)
	# Whose skills its abilities come from, here as in the battle ([method ability_level]).
	state.who = character
	# One its map places has its colour from its scene.
	if state.node.is_empty():
		_paint(state.color)
	if is_inside_tree():
		global_position = facts.position
	_show_stance()
	_dress()
	if model != null:
		model.hold(state.drawn, state.drawn_blade, true)
		if is_down():
			model.lie_down()
	_shape_bodies()
	_refusal_called = state.refused
	_say_everything()


## Has its figure know what it is doing between its actions, as its state has it.
func _show_stance() -> void:
	if model != null:
		model.overwatching = overwatching
		model.hunkered = hunkered
		model.shield_raised = shield_raised


## Puts right whatever of the unit is not as the battle says it now stands, once
## something has played out: all of it, in [param told]. What was played out has
## nearly always left it so already. Returns what else has come of it that is worth calling over it, a word or two each.
func settle(told: Dictionary) -> Array[String]:
	var news: Array[String] = []
	state.position = told.position
	state.attack_over()
	falls_to = null
	if told.dying > Character.DYING_LIMIT:
		die()
		return news
	if told.health <= 0 and is_up():
		# Which is a step nearer to dying, as told.
		state.dying = told.dying - 1
		go_down()
	elif told.health > 0 and is_down():
		get_up(told.health)
	elif told.health != health:
		health = told.health
	come_nearer_to_dying(told.dying)
	hunkered = told.hunkered
	aiming = told.aiming
	all_out = told.all_out
	state.doubling = told.doubling
	state.attacked = told.attacked
	overwatching = told.overwatching
	shield_raised = told.shield_raised
	stunned = told.stunned
	marks = told.marks
	state.shredded = told.shredded
	state.slipped = told.slipped
	state.has_shot = told.has_shot
	take_actions(told)
	# One it has earned is only its own once the kill has been seen, as is all a kill gives back.
	_have_free_moves(told.free_moves)
	if told.loads != state.loads:
		state.loads.assign(told.loads)
		rounds_changed.emit(rounds, magazine_size())
	if told.gun != state.drawn:
		draw_gun(told.gun)
	if told.blade != state.drawn_blade:
		draw_blade(told.blade)
	state.medkits_used.assign(told.medkits_used)
	if told.grenades_used != state.grenades_used:
		state.grenades_used.assign(told.grenades_used)
		_dress()
	if told.refused and not _refusal_called:
		_refusal_called = true
		news.append("Refuses to Die")
	if told.fed > state.fed:
		news.append("+%d Strength" % (told.fed - state.fed))
	for side: int in told.grudges:
		var more: int = told.grudges[side] - state.grudge_of(side)
		if more > 0:
			news.append("+%s" % GrudgeBadge.words(more))
	take_faction_facts(told)
	return news


## Takes what [param told] says of it that comes of factions' skills ([method Combatant.take_faction_facts]).
func take_faction_facts(told: Dictionary) -> void:
	var before := [state.inspired, state.has_inspired, state.devotion, state.fed, state.grudges]
	state.take_faction_facts(told)
	if before != [state.inspired, state.has_inspired, state.devotion, state.fed, state.grudges]:
		faction_changed.emit()


## Looks for enemies near it whose presence tells on it, from where everyone stands now ([member auras]). It
## is only for show: whatever reckons with them looks for itself as it does.
func look_about(sight: LineOfSight) -> void:
	var found: Array[String] = []
	if health > 0:
		var fear := sight.fear_on(state)
		if fear > 0:
			found.append("Fearsome -%d" % fear)
		if sight.is_sapped(state):
			found.append("Sapping Presence")
		if sight.is_dragged(state):
			found.append("Dragging Presence")
	if found != auras:
		auras = found
		faction_changed.emit()


## Takes what the battle says it has left to act and react with, in [param told]:
## as what it spent them on starts to play out, not once it has. A kill in it may have given it some of them
## back, [param regained] as actions and reactions, which would tell of the kill before it is seen:
## those are left out, until [method settle].
func take_actions(told: Dictionary, regained := Vector2i.ZERO) -> void:
	# Having none left would tell that it is about to go down.
	if told.health <= 0 and health > 0:
		return
	# First: whoever hears of the actions may ask how far they would take it, or how many
	# attacks they are good for.
	state.moves = told.moves
	state.fired = told.fired.duplicate()
	state.struck = told.struck.duplicate()
	_have_free_moves(mini(told.free_moves, free_moves))
	if told.actions - regained.x != actions_remaining:
		actions_remaining = told.actions - regained.x
	if told.reactions - regained.y != reactions:
		reactions = told.reactions - regained.y


## Has the unit begin an attack it makes as a reaction, which has left it with what [param told] says once it is over:
## the reaction is spent, and it goes on watching if it has another. [param regained] is what a kill in it
## gives back, as for [method take_actions].
func start_reacting(told: Dictionary, regained := Vector2i.ZERO) -> void:
	take_actions(told, regained)
	overwatching = told.overwatching and reactions > 0


func _have_free_moves(count: int) -> void:
	if count == state.free_moves:
		return
	state.free_moves = count
	actions_changed.emit(actions_remaining, actions_per_turn)


## Stands the unit where the battle has it, if it is anywhere else and not on its
## way somewhere: dropped there, if it is only that the ground has gone from under
## it. One out of its cover with another shot to come is left there ([ShotPlayback]).
func stand_in_place() -> void:
	var told := state.told_position()
	if not is_up():
		state.pinned = null
	if state.pinned != null:
		if told.is_equal_approx(state.pinned):
			return
		state.pinned = null
	if is_moving() or global_position.is_equal_approx(told):
		return
	if told.y < global_position.y and Vector2(told.x, told.z).is_equal_approx(Vector2(global_position.x, global_position.z)):
		drop_to(told)
	else:
		global_position = told


## Says how everything of the unit's stands, to whoever shows it.
func _say_everything() -> void:
	health_changed.emit(health, max_health)
	actions_changed.emit(actions_remaining, actions_per_turn)
	reactions_changed.emit(reactions, reactions_per_turn)
	overwatch_changed.emit(overwatching)
	hunker_changed.emit(hunkered)
	aim_changed.emit(aiming)
	all_out_changed.emit(all_out)
	shield_changed.emit(shield_raised)
	stun_changed.emit(stunned)
	mark_changed.emit(not marks.is_empty())
	rounds_changed.emit(rounds, magazine_size())
	faction_changed.emit()


func _process(_delta: float) -> void:
	# A click finds the figure where it is seen: out of its tile while it leans
	# out of its cover, as a shot at it is aimed there, or steps out of it to aim.
	var out := lean() + stepped()
	if _pick != null and not _pick.position.is_equal_approx(out):
		_pick.position = out
	_tread()


## A footfall for every stride it covers on foot, slower with the walk itself.
func _tread() -> void:
	var from := _stood_at
	_stood_at = global_position + stepped()
	if not (is_moving() or (model != null and model.is_stepping())) or not from.is_finite():
		_strode = STRIDE * 0.5
		return
	_strode += Vector2(_stood_at.x - from.x, _stood_at.z - from.z).length()
	if _strode >= STRIDE:
		_strode = fmod(_strode, STRIDE)
		_sound(&"step_grass")


## [param cue] where it stands, unless the player is not shown it, as in the fog of war:
## a sound there would say where it is.
func _sound(cue: StringName) -> void:
	if not cue.is_empty() and not _fogged and is_inside_tree():
		Sounds.play_at(cue, global_position + Vector3.UP * STRIKE_HEIGHT)


## The cue for its armor, [param of_it], or none if it wears none.
func _armor_sound(of_it: String) -> StringName:
	for item in equipment:
		if item is Armor and not (item as Armor).sound.is_empty():
			return StringName((item as Armor).sound + of_it)
	return &""


## The cue of [param arm]'s family that ends [param of_it], or none.
static func _arm_sound(arm: Weapon, of_it: String) -> StringName:
	return StringName(arm.sound + of_it) if arm != null and not arm.sound.is_empty() else &""


## The cue of its own voice that ends [param of_it].
func _voice(of_it: String) -> StringName:
	return StringName(Sounds.voice_of(display_name) + of_it)


## Heard as its figure sets about something.
func _on_began(what: StringName) -> void:
	match what:
		&"strike":
			_sound(_voice("_effort"))
			await get_tree().create_timer(model.swing_heard_after(), false).timeout
			_sound(_arm_sound(melee_weapon, "_swing"))
		&"throw":
			_sound(&"grenade_pin")
		&"reload":
			_sound(_arm_sound(weapon, "_reload"))
		&"pump":
			_sound(_arm_sound(weapon, "_pump"))
		&"change":
			_sound(_armor_sound("_move"))
		&"medkit":
			_sound(&"medkit_open")
		&"collapse":
			_sound(&"body_fall")
		&"shield":
			_sound(&"shield_raise")


## Hides the unit, or shows it again, while it stands over something cut away
## from the view ([Cutaway]): its figure and its gear, and the body clicks land
## on, so a click goes through to what is seen. Only for show: to the rules it
## is where it was, and is seen, shot at and shoots as ever.
func set_cut_away(hidden: bool) -> void:
	_cut_away = hidden
	_show_or_hide()


## Hides the unit, or shows it again, as the player's squad loses sight of it or finds
## it in the fog of war ([FogOfWar]), as [method set_cut_away] does. It goes on moving
## and changing as the battle says all the while.
func set_fogged(hidden: bool) -> void:
	_fogged = hidden
	_show_or_hide()


## Whether it is hidden in the fog of war.
func is_fogged() -> bool:
	return _fogged


func _show_or_hide() -> void:
	visible = not (_cut_away or _fogged)
	if _pick != null:
		_pick.collision_layer = PICK_LAYER if visible else 0


## A turn has begun, its own or anyone's: what lasts only for the turn it came about in is over
## ([method Combatant.turn_over]).
func turn_over() -> void:
	shield_raised = state.keeps_shield_up()
	_have_free_moves(0)
	state.turn_over()


## [param side]'s next turn has started, and their marks on the unit are over.
func lose_marks_of(side: int) -> void:
	var left := marks.duplicate()
	left.erase(side)
	marks = left


## Spends one of the unit's reactions on something, and with the last of them any overwatch
## ([method Combatant.spend_reaction]).
func _spend_reaction() -> void:
	if state.is_last_of_overwatch():
		overwatching = false
	reactions = maxi(reactions - 1, 0)


## Refills the action budget and the reactions at the start of this unit's
## turn, fewer if it was stunned, and stands down any overwatch or hunkering left over from the last
## one. A squad member's turn starts with the player's, so hunkering down lasts
## until the start of the player's next turn.
func start_turn() -> void:
	overwatching = false
	hunkered = false
	all_out = false
	shield_raised = state.keeps_shield_up()
	state.inspired = Vector3i.ZERO
	state.has_inspired = false
	faction_changed.emit()
	state.moves = 0
	state.forget_attacks()
	actions_remaining = actions_per_turn - (Battle.STUN_ACTIONS if stunned else 0)
	stunned = false
	reactions = reactions_per_turn


## Whether anything the unit carries is tagged [param tag], such as
## [constant Item.GUN].
func carries(tag: StringName) -> bool:
	return state.carries(tag)


## How many levels of [param ability] its character's skills give it, 0 for one it
## does not have.
func ability_level(ability: StringName) -> int:
	return state.ability_level(ability)


## The rounds left in the magazine of the gun at [param which] of its [member guns], or of
## the one in its hands. So for all that is asked of a gun below.
func rounds_in(which := Combatant.IN_HAND) -> int:
	return state.rounds_in(which)


## How many rounds a gun's magazine holds: 0 without a gun that has one.
func magazine_size(which := Combatant.IN_HAND) -> int:
	return state.magazine_size(which)


## Whether a gun has a magazine, whose rounds the unit counts.
func has_magazine(which := Combatant.IN_HAND) -> bool:
	return state.has_magazine(which)


## Whether the unit has a round to fire: one left in its magazine, or a gun
## with none to run out of. Every shot asks first.
func can_fire(which := Combatant.IN_HAND) -> bool:
	return state.can_fire(which)


## Whether there are rounds missing from the magazine, so a reload would do
## something.
func can_reload(which := Combatant.IN_HAND) -> bool:
	return state.can_reload(which)


## Actions the unit's next shot takes ([method Combatant.shoot_cost]).
func shoot_cost(which := Combatant.IN_HAND) -> int:
	return state.shoot_cost(which)


## The fewest actions that must be left to go on overwatch ([method Combatant.overwatch_cost]).
func overwatch_cost(which := Combatant.IN_HAND) -> int:
	return state.overwatch_cost(which)


## Actions the unit's next strike takes, with the melee weapon at [param which] of its
## [member blades] ([method Combatant.strike_cost]).
func strike_cost(which := Combatant.IN_HAND) -> int:
	return state.strike_cost(which)


## Actions a reload costs: [member Weapon.reload].
func reload_cost(which := Combatant.IN_HAND) -> int:
	return state.reload_cost(which)


## Takes the gun at [param which] of its [member guns] in hand, the one it is to shoot,
## reload or keep watch with now, its figure changing to it if it had another out
## ([method CharacterModel.hold]). Costs nothing. The battle has it so already.
func draw_gun(which: int) -> void:
	state.drawn = which
	show_gun(which)
	rounds_changed.emit(rounds, magazine_size())


## Takes the melee weapon at [param which] of its [member blades] to strike with, as
## [method draw_gun].
func draw_blade(which: int) -> void:
	state.drawn_blade = which
	show_blade(which)


## Has the unit's figure change to a gun, or a melee weapon, while an attack with it is only
## lined up: it is still the other the unit has in hand until it makes it.
func show_gun(which: int) -> void:
	if model != null:
		model.hold(which, -1)


func show_blade(which: int) -> void:
	if model != null:
		model.hold(-1, which)


## Loads a fresh magazine into the gun in its hands: the figure plays its reload, and the magazine is
## full from the moment the new one is seated ([method CharacterModel.reload]),
## when this returns; [method recover] waits out the rest of the clip. At once
## for a unit with no figure.
func reload() -> void:
	if not has_magazine():
		return
	if model != null:
		await model.reload()
	rounds = magazine_size()


## Whether the unit has lost health, up or down, so a medkit would do
## something for it.
func is_wounded() -> bool:
	return state.is_wounded()


## Whether it is on its feet ([method Combatant.is_up]).
func is_up() -> bool:
	return state.is_up()


## Whether it lies where it fell, not dead ([method Combatant.is_down]).
func is_down() -> bool:
	return state.is_down()


## Is as near to dying as [param dying] ([member Combatant.dying]).
func come_nearer_to_dying(dying: int) -> void:
	if state.dying != dying:
		state.dying = dying
		dying_changed.emit(dying)


## Goes down, its health gone ([method Combatant.go_down]), or dies there and then if it was as near to that as anybody gets
## ([method die]). It is out of the fight, but stays on the map, on its tile: its figure collapses
## ([method CharacterModel.go_down]) with chunks knocked off it ([method TerrainDestruction.knock_off]) and a great deal of blood
## ([Blood]), the way the last hit went ([member hit_from]). Struck between two tiles, it slides on to the one the battle has
## it lie on ([member falls_to]).
func go_down() -> void:
	state.go_down()
	if state.is_dead():
		die()
		return
	_sound(_voice("_hurt"))
	downed.emit()
	var at := lies_at()
	var walking := is_moving()
	if _motion != null:
		_motion.kill()
	state.pinned = null
	if walking and not at.is_equal_approx(global_position):
		_motion = create_tween()
		_motion.tween_property(self, ^"global_position", at, COLLAPSE_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_show_stance()
	_shape_bodies()
	if model != null:
		model.go_down(hit_from, at)
	_say_everything()


## Where it lies, or comes to if it goes down now ([member falls_to]).
func lies_at() -> Vector3:
	return falls_to if falls_to != null else global_position


## Is brought up again, with [param with] health ([method Combatant.get_up]): what was knocked off it flies back, and its figure gets
## to its feet ([method CharacterModel.get_up]). [method rise] waits for that.
func get_up(with: int) -> void:
	state.get_up(with)
	_show_stance()
	got_up.emit()
	if model != null:
		_sound(&"put_together")
		model.get_up()
	_shape_bodies()
	_say_everything()


## Waits until the unit's figure is on its feet again, if it is getting to them.
func rise() -> void:
	while model != null and model.is_rising():
		await get_tree().process_frame


## Stabilizes [param target], an ally lying next to it, who comes round with [param gained] health as its hand presses on them
## ([method CharacterModel.stabilize]), when this returns; [method recover] waits out the rest. At once for a unit with no figure.
func stabilize(target: Unit, gained: int) -> void:
	if model != null:
		await model.stabilize(_chest_of(target))
	if is_instance_valid(target):
		target._sound(&"stabilize")
		target.get_up(gained)


## Uses [param kit], one of [param from]'s [method Combatant.medkits], on [param target], an
## ally or the unit itself, who mends by [param gained].
## [param from] is this unit, or a squad member next to it whose medkit it drew on.
##
## The medkit is spent for the battle at once, from whoever's it is, but kept.
## The unit's figure turns to the target, takes the medkit off its belt (a
## borrowed one into its hand) and holds it out, or on itself presses it to its
## own middle, and the target mends as it does, or is brought up if it was down ([method get_up]),
## ([method CharacterModel.use_medkit]), when this returns; [method recover]
## waits out the rest. At once for a unit with no figure. For a target out of its reach the
## medkit leaves its hand instead: [param toss], if given, is called then with where from and where to,
## and awaited, the target mending once it returns.
func use_medkit(target: Unit, from: Unit, kit: Medkit, gained: int, toss := Callable()) -> void:
	from.state.spend_medkit(target.state)
	var borrowed := null if from == self and equipment.has(kit) else kit
	if toss.is_valid():
		var chest: Vector3 = _chest_of(target)
		var hand := global_position + Vector3.UP * STRIKE_HEIGHT
		if model != null:
			hand = await model.toss_medkit(chest, borrowed)
		_sound(&"grenade_throw")
		await toss.call(hand, chest)
	elif model != null:
		await model.use_medkit(_chest_of(target), borrowed, target.is_down())
	if is_instance_valid(target):
		target._sound(&"medkit_heal")
		if target.is_down():
			target.get_up(gained)
		else:
			target.health += gained


## Has the unit point [param target] out to its side, who is marked with [param told] from the moment its
## figure's arm is up ([method CharacterModel.point_out]), when this returns; [method recover] waits out
## the rest. At once for a unit with no figure.
func point_out(target: Unit, told: Dictionary) -> void:
	await point_at(target)
	if is_instance_valid(target):
		target.be_marked(told)


## Has the unit's figure fling its arm out at [param target], another unit, returning the moment it is there;
## [method recover] waits out the rest. At once for a unit with no figure.
func point_at(target: Unit) -> void:
	if model != null:
		var chest: Vector3 = _chest_of(target)
		await model.point_out(chest)


## Has the unit's figure give itself over to a Devotion ([method CharacterModel.devote]), returning the moment its hand is
## up; [method recover] waits out the rest. At once for a unit with no figure.
func devote() -> void:
	if model != null:
		await model.devote()


## The unit is seen to be marked, with [param told] ([member marks]). It is heard by its own side, and by
## whoever sees it.
func be_marked(told: Dictionary) -> void:
	_sound(&"mark")
	marks = told


## Raises the unit's shield against something coming from [param from] in the world, for the
## rest of the turn, and returns once it is up in front of it: a reaction, spent. At once for a unit with
## no figure.
func raise_shield(from: Vector3) -> void:
	_spend_reaction()
	shield_raised = true
	if model != null:
		await model.raise_shield(from)


## Takes [param taken] off the unit's health, a hit's worth with its armor and defense
## already off it, and has it go down if that is the last of it ([method go_down]): every hit is
## seen to land through here.
##
## [param from] is where the hit came from, in the world, and [param blasted]
## says it was a blast. [param at] is where on the body it landed, if known
## ([method CharacterModel.pick_wound]), and [param sweep] the way a slash was
## moving across the body as it landed: its body flinches away from the hit, or
## collapses, or breaks apart the way it went, and bleeds where it was hit ([signal hurt]).
func take_hit(taken: int, from := Vector3.INF, blasted := false, at := Vector3.INF, sweep := Vector3.ZERO) -> void:
	hit_from = from
	hit_blasted = blasted
	hit_at = at
	hit_sweep = sweep
	# A blade is heard landing by its own sound, in [method strike].
	if taken > 0 and sweep == Vector3.ZERO:
		_sound(&"body_hit")
	if shield_raised:
		_sound(_arm_sound(state.shield(), "_block"))
	elif state.armor_value() > 0 or defense > 0 or taken <= 0:
		_sound(_armor_sound("_hit"))
	if taken > 0:
		hurt.emit(taken, from, at, blasted, sweep)
	state.lose(taken)
	health = state.health
	if health <= 0:
		go_down()
		return
	if taken > 0:
		_sound(_voice("_hurt"))
	if model != null and from.is_finite():
		if shield_raised:
			model.block()
		else:
			model.flinch(from)


## Plays out [param shot], which came to [param outcome], and returns once its last
## round has landed. Every shot is seen through here, the player's, an enemy's and
## a reaction's.
##
## One that brings its target down as a magazine is emptied at them has every shot left after it in the same outcome
## ([method Battle._unleash]): each spends its own of the magazine, [constant SHOT_GAP] seconds after the one before.
##
## A gun that fires several rounds a shot does so [member Weapon.pace] seconds apart,
## and each lands on its own, always in the order they were fired: what one breaks, the
## battle worked the next out on. [param fired], if given, is called with each
## [Ballistics.Round] as it goes and says how many seconds it is on its way, for whoever is
## drawing it; [param landing] with each as it arrives, before anything comes of it.
## [param meeting], if given, is awaited just before one gets there that a shield may be
## raised against ([member Ballistics.Round.is_met]). On
## landing the target takes the damage if the round hit, and its flight and any terrain it
## struck are reported to [param grid]: the flight for the loose debris it tears through on
## the way ([method CombatGrid.fly]).
##
## It is fired with the gun [param shot] was taken with, once the unit's figure has
## taken that in hand, turned to the target and raised it, which it has already if the shot was lined up for it ([method aim_at]).
## A target the shot catches leaning out of its cover
## ([member LineOfSight.Shot.leaning]) is seen to: its figure leans out before
## the shot is fired, as it has already if whoever lined the shot up had it
## lean ([method lean_out]), and unless they did, it draws back once the round
## has landed.
## Nor does anyone have to be there: one asked for ([Assist]) at somebody who has gone down since is fired at where they
## stood.
## A shot whose first round misses is ducked. A hit is seen to land somewhere on the side
## of the target's figure facing the gun, chosen as it is fired
## ([member Ballistics.Path.wound]): the tracer is drawn there, and the target
## bleeds there.
func shoot_at(
	shot: LineOfSight.Shot, outcome: Ballistics.Outcome, grid: CombatGrid, fired := Callable(), landing := Callable(),
	meeting := Callable()
) -> void:
	var target := Unit.of(shot.target)
	draw_gun(shot.gun)
	# Nobody had it lean out for this shot, so it is this shot's to lean back.
	var leaned := shot.leaning and target != null and not target.is_leaning()
	if shot.leaning and target != null:
		target.lean_out(shot.seen_at, grid.cell_center(LineOfSight.eye_cell(shot.from)), grid)
	if model != null:
		await model.take_aim(aim_point(target, grid) if target != null else grid.cell_center(LineOfSight.eye_cell(shot.seen_at)))
	# Polled rather than awaited on the target: a figure freed mid-wait would
	# never come back.
	while shot.leaning and is_instance_valid(target) and not target.has_leaned_out():
		await get_tree().process_frame
	var clock := 0.0
	var sent := 0
	var landed := 0
	# When each round sent arrives, on that clock, and when the next leaves.
	var due := PackedFloat32Array()
	var leaves := 0.0
	while landed < outcome.rounds.size():
		while sent < outcome.rounds.size() and clock >= leaves:
			var next := outcome.rounds[sent]
			if sent % weapon.rounds == 0:
				# The magazine is one shot down as the trigger is pulled, however many rounds that is,
				# and the sound is of all of them.
				if has_magazine():
					rounds -= 1
				_sound(_arm_sound(weapon, "_shot"))
			_send(next, shot, target, grid)
			due.append(clock + (float(fired.call(next)) if fired.is_valid() else 0.0))
			sent += 1
			leaves += weapon.pace if sent % weapon.rounds != 0 else SHOT_GAP
		while landed < sent and clock >= due[landed] - (Shield.AHEAD if outcome.rounds[landed].is_met else 0.0):
			var arrived := outcome.rounds[landed]
			if arrived.is_met:
				# Neither its clock nor anything else of the shot runs on meanwhile.
				arrived.is_met = false
				if meeting.is_valid():
					await meeting.call()
					leaves = maxf(leaves, clock)
				continue
			if landing.is_valid():
				landing.call(arrived)
			_land(arrived, target, landed == 0, grid)
			landed += 1
		if landed == outcome.rounds.size():
			break
		await get_tree().process_frame
		if not get_tree().paused:
			clock += get_process_delta_time()
	if outcome.message.get("stunned", false) and is_instance_valid(target) and target.health > 0:
		target.stunned = true
		target.reel()
	if leaned and is_instance_valid(target):
		target.lean_back()


## [param next] leaves the gun, of a shot at [param target]: the figure's kick and the flash,
## and where the round is going to be seen to land. A hit lands on the body somewhere facing
## the gun, not always at the eye it flies to, and its tracer is drawn there.
func _send(next: Ballistics.Round, shot: LineOfSight.Shot, target: Variant, grid: CombatGrid) -> void:
	if model != null:
		next.muzzle = model.fire()
	if next.hit and is_instance_valid(target) and (target as Unit).model != null:
		var wound := _wound_on(shot, target, next.drawn_from(), grid)
		if wound.is_finite():
			next.path.wound = wound


## [param arrived] gets to where it was going: the target takes it, or ducks it if it is
## the [param first] of its shot, and it does to the ground what the battle said it did.
func _land(arrived: Ballistics.Round, target: Variant, first: bool, grid: CombatGrid) -> void:
	var path := arrived.path
	# Gone, once a round before this has killed it.
	if is_instance_valid(target) and (target as Unit).health > 0:
		if arrived.hit:
			if arrived.critical:
				(target as Unit)._sound(&"critical")
			(target as Unit).take_hit(
				arrived.damage, arrived.drawn_from(), false, path.wound if path.wound != null else Vector3.INF)
		elif first:
			(target as Unit).dodge()
	# Along the line its tracer was drawn, for the debris it tears through.
	grid.fly(arrived.drawn_from(), path.drawn_to(), weapon.environment_damage, arrived.toll)
	if path.struck != null:
		grid.strike(path.struck, weapon.environment_damage, arrived.toll)


## Where a hit by [param shot], fired from [param from], is seen to land on its
## target's figure: somewhere on the side facing the gun
## ([method CharacterModel.pick_wound]). On a target caught leaning out of its
## cover that is the part of it that is out: a wound the cover hides from the
## gun is picked again, up to [constant LEAN_WOUND_TRIES] times, so the tracer
## is not drawn through the cover to it. Infinite if the figure has nowhere to
## wound.
func _wound_on(shot: LineOfSight.Shot, target: Unit, from: Vector3, grid: CombatGrid) -> Vector3:
	var figure := target.model
	var wound := figure.pick_wound(from)
	if not shot.leaning:
		return wound
	for attempt in LEAN_WOUND_TRIES:
		if not wound.is_finite():
			break
		var toward := wound - from
		# Voxel by voxel, as a round is traced, and stopping just short of the body.
		if grid.cast(from, toward.normalized(), toward.length() - LEAN_WOUND_CLEARANCE, true) == null:
			break
		wound = figure.pick_wound(from)
	return wound


## Has the unit walk back in the [param seconds] a step takes into the cover it stepped out of to shoot, whose tile it was
## on all the while ([member Combatant.pinned]). At once if it never left.
func come_back(seconds: float) -> void:
	if state.pinned == null:
		return
	var cover: Vector3 = state.pinned
	if not global_position.is_equal_approx(cover):
		await walk([cover], seconds, true)
	state.pinned = null


## Has the unit's figure stand where it is, though it is stopped on its way somewhere, for as long as it is
## [param halted]: to strike at somebody or be struck at, rather than hang in the middle of a stride.
func halt(halted: bool) -> void:
	if model != null:
		model.halted = halted


## Brings the unit's melee weapon up to turn aside a blow coming from [param from] in the world, and
## returns once it is there: a reaction, spent. At once for a unit with no figure.
func parry(from: Vector3) -> void:
	_spend_reaction()
	if model != null:
		await model.parry(from)


## Plays out a strike at [param target], standing next to this unit on [param grid], with
## its [member melee_weapon], as [param event] tells it: the [code]damage[/code] it took off
## them, null for a miss that did none or one [code]parried[/code], and off everyone it [code]cleaved[/code] through;
## and what else a hit did to its target, whose armor it may have hacked away at, who may be
## stunned, and who may have been pushed off their tile. [param meeting], if given, is
## awaited just before it lands, and may change all that: a shield raised against it.
##
## Nothing flies, and a miss touches nothing: no terrain is struck either way.
## It lands as the unit's swing does, so await it; [method recover] waits out
## the follow-through after. A miss is ducked. [param landing], if given, is called as it
## lands, just before anything comes of it.
func strike(
	target: Unit, event: Dictionary, grid: CombatGrid, landing := Callable(), meeting := Callable()
) -> void:
	if model != null:
		await model.strike(target.global_position, Shield.AHEAD if meeting.is_valid() else 0.0)
	if meeting.is_valid():
		await meeting.call()
		if model != null:
			await get_tree().create_timer(Shield.AHEAD, false).timeout
	if landing.is_valid():
		landing.call()
	# Read now: whoever it kills is gone after.
	var others: Array = (event.cleaved as Array).map(func(entry: Array) -> Array:
		return [grid.unit(entry[0]), entry[1], entry[2]])
	for id: int in event.parried:
		var parrier := grid.unit(id)
		if parrier != null:
			parrier.turn_aside()
	var turned_aside: bool = event.parried.has(event.target)
	if is_instance_valid(target) and not turned_aside:
		if event.damage == null:
			target.dodge()
			return
		target._sound(_arm_sound(melee_weapon, "_hit"))
		if event.critical:
			target._sound(&"critical")
		_land_blow(target, event.damage)
	for entry: Array in others:
		if is_instance_valid(entry[0]):
			_land_blow(entry[0], entry[1])
			if entry[2] and entry[0].is_up():
				entry[0].stunned = true
				entry[0].reel()
	if not is_instance_valid(target) or target.health <= 0 or not event.hit or turned_aside:
		return
	target.state.shredded += int(event.shredded)
	if event.pushed != null:
		target.be_pushed(grid.tile_position(event.pushed))
	elif event.slammed:
		target.be_slammed(global_position)
	if event.stunned:
		target.stunned = true
		target.reel()


## A blow lands on the weapon the unit has up against it ([method parry]), and does nothing. Steel on
## steel, as on a shield.
func turn_aside() -> void:
	_sound(&"shield_metal_block")


## This unit's swing lands on [param struck], and takes [param taken] off them: where the
## blade does, and the way it sweeps across the body, for the wound and its spray, are only
## for show.
func _land_blow(struck: Unit, taken: int) -> void:
	var from := global_position + Vector3.UP * STRIKE_HEIGHT
	var at := struck.model.pick_wound(from) if struck.model != null else Vector3.INF
	struck.take_hit(taken, from, false, at, model.swing() if model != null else Vector3.ZERO)


## Plays out a throw of [param thrown] along [param throw], and returns what its
## blast did, once it has gone off: a [code][over, damage][/code] pair for
## everyone it caught, this unit perhaps among them, [code]over[/code] being the eye of the
## unit as it stood.
##
## The unit's figure winds up and throws, and the throw of it is spent the moment it
## leaves the hand ([method Combatant.spend_grenade]). [param show_flight] is called
## then with the throw, the grenade and where the hand let go of it, and
## awaited, so whoever is drawing the flight holds the blast until the grenade
## is seen to arrive. It says what comes of it: a [code][unit, damage][/code] pair for
## everyone caught, and the [Toll] of what it broke. Then everyone caught takes their damage, and the blast is
## reported to [param grid] for the terrain to break.
func throw_at(throw: Throwing.Throw, thrown: Grenade, grid: CombatGrid, show_flight: Callable) -> Array:
	var release := throw.start
	if model != null:
		release = await model.throw_toward(throw.end)
	state.spend_grenade()
	_dress()
	_sound(&"grenade_throw")
	var came_of_it: Array = await show_flight.call(throw, thrown, release)
	var toll: Toll = came_of_it[1]
	var landed := []
	for entry: Array in came_of_it[0]:
		if not is_instance_valid(entry[0]):
			continue
		var unit := entry[0] as Unit
		# Read where to call it now: a unit the blast kills is gone after.
		landed.append([grid.cell_center(LineOfSight.eye_cell(grid.tile_at(unit.global_position))), entry[1]])
		unit.take_hit(entry[1], throw.end, true)
	grid.blast(
		throw.end,
		Throwing.blast_cells(throw.target, thrown.blast_size),
		thrown.environment_damage,
		thrown.blast_force,
		toll,
	)
	return landed


## Dies where it lies, of having lain there too long: nothing strikes it, so it goes to pieces no way in particular.
func bleed_out() -> void:
	hit_from = Vector3.INF
	hit_blasted = false
	hit_at = Vector3.INF
	hit_sweep = Vector3.ZERO
	die()


## Removes the unit from play, dead for good. It leaves its groups at once rather than when
## the node is freed, so nothing shoots at it or walks around it in the
## meantime. Its figure breaks apart as [signal died] goes out, the way the hit
## that killed it went ([method TerrainDestruction.break_figure]), leaving
## its lumps and its gear on the map; with nothing on the map to break it, it
## just goes.
func die() -> void:
	if is_queued_for_deletion():
		return
	state.health = 0
	state.dying = Character.DYING_LIMIT + 1
	_sound(_voice("_death"))
	_sound(&"body_fall")
	died.emit()
	for group in get_groups():
		remove_from_group(group)
	if model != null:
		model.break_apart()
		model = null
	queue_free()


## Walks through [param points] in order, taking [param seconds_per_step]
## for each. Await it to wait until the unit arrives. Its figure faces the
## way it goes, unless [param keep_facing], as a unit stepping out of cover
## to shoot keeps facing its target. Any other walk is a move, and stands a
## hunkered unit up ([member hunkered]); a step out and back to shoot does
## not. [param vaults] says, for each point, how high the step to it climbs
## over a piece standing across the edge on the way, in levels
## ([method CombatGrid.vaults_along]), which the figure hops over: only for
## show, as the unit moves in a straight line regardless.
func walk(points: Array[Vector3], seconds_per_step: float, keep_facing := false, vaults := PackedFloat32Array()) -> void:
	var tween := start_walk(points, seconds_per_step, keep_facing, vaults)
	if tween != null:
		await tween.finished


## Starts the same walk as [method walk] and hands back the tween playing it,
## for a caller that needs to slow the walk down or hold it still. Null if
## there is nowhere to go. The figure runs as fast as the tween moves it, so
## it slows and stops with it.
##
## The tween dies with the unit, without ever finishing, so a caller whose
## walker might be killed on the way must not wait on [signal Tween.finished].
func start_walk(points: Array[Vector3], seconds_per_step: float, keep_facing := false, vaults := PackedFloat32Array()) -> Tween:
	if points.is_empty():
		return null
	# Only a step out of cover to shoot keeps its facing, and it comes back to
	# where it was; any other walk leaves the cover it was hunkered behind, and where it took aim.
	if not keep_facing:
		_lose_footing()
	var tween := create_tween()
	for point in points:
		tween.tween_property(self, ^"global_position", point, seconds_per_step)
	_motion = tween
	if model != null:
		model.begin_walk(points, keep_facing, vaults)
	return tween


## The unit is no longer where it hunkered down and took aim, as [method Combatant.lose_footing] has it.
func _lose_footing() -> void:
	hunkered = false
	aiming = false


## Whether the unit is walking or dropping.
func is_moving() -> bool:
	return _motion != null and _motion.is_running()


## Drops the unit straight down to [param point], gathering speed as it
## falls, as it does when the ground under it gives way. [param rubble] is the
## debris of what it stood on, by physics body, which falls with it: the unit
## passes through those pieces for good, since landing on the heap from above
## it would grind them into the ground. Falling is moving, so it stands a
## hunkered unit up.
func drop_to(point: Vector3, rubble: Array[RID] = []) -> void:
	_lose_footing()
	state.position = point
	var height := maxf(global_position.y - point.y, 0.0)
	if _motion != null:
		_motion.kill()
	_motion = create_tween()
	var fall := _motion.tween_property(self, ^"global_position", point, sqrt(2.0 * height / FALL_ACCELERATION))
	fall.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if height > HEARD_FALL:
		_sound(&"fall")
		_motion.tween_callback(_sound.bind(&"land"))
	pass_through(rubble)
	if model != null:
		model.fall()


## Knocks the unit off its tile to [param point], where a blow has sent it: straight across
## to over there, on its feet but no more than that, and down if the ground is lower. As
## falling does, it stands a hunkered unit up.
func be_pushed(point: Vector3) -> void:
	_lose_footing()
	state.position = point
	var over := Vector3(point.x, global_position.y, point.z)
	if _motion != null:
		_motion.kill()
	_motion = create_tween()
	_motion.tween_property(self, ^"global_position", over, PUSH_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if model != null:
		model.shove()
	var height := over.y - point.y
	if height < 0.01:
		return
	if model != null:
		_motion.tween_callback(model.fall)
	if height > HEARD_FALL:
		_motion.tween_callback(_sound.bind(&"fall"))
	_motion.tween_property(self, ^"global_position", point, sqrt(2.0 * height / FALL_ACCELERATION)) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if height > HEARD_FALL:
		_motion.tween_callback(_sound.bind(&"land"))


## Throws the unit against whatever is behind it, struck from [param from] in the world
## with nowhere to go, and back on to its own spot. It never leaves its tile, so nothing it
## was doing there ends.
func be_slammed(from: Vector3) -> void:
	var here := global_position
	var away := (here - from) * Vector3(1.0, 0.0, 1.0)
	if _motion != null and _motion.is_running():
		return
	_motion = create_tween()
	_motion.tween_property(self, ^"global_position", here + away.normalized() * SLAM_REACH, SLAM_SECONDS)
	_motion.tween_callback(_sound.bind(&"body_fall"))
	_motion.tween_property(self, ^"global_position", here, SLAM_SECONDS * 2.0)
	if model != null:
		model.shove()


## Has the unit's figure reel, stunned by the blow that has just landed on it.
func reel() -> void:
	_sound(&"stun")
	if model != null:
		model.stagger()


## Lets the unit pass through [param bodies], physics bodies, for good: more of
## the rubble it is dropping through, left by a block that fell with it and
## broke on the way. By body rather than node, since the voxels broken off a
## block that wears away have none ([VoxelDebris]).
func pass_through(bodies: Array[RID]) -> void:
	if _body == null:
		return
	for body in bodies:
		if body.is_valid():
			PhysicsServer3D.body_add_collision_exception(_body.get_rid(), body)


## Turns the unit's figure to [param point] in the world, a target's eye, and
## raises its gun at it, as a shot at it is lined up. Lined up on another, it
## turns to that one. Only for show, as is everything down to
## [method recover]: the rules never ask the figure anything.
func aim_at(point: Vector3) -> void:
	if model != null:
		model.aim_at(point)


## Where to aim at [param target] on [param grid]: its eye, wherever it stands,
## between tiles if a reaction catches it walking, and as far out of its tile
## as its figure leans while it leans out of its cover ([method lean]).
func aim_point(target: Unit, grid: CombatGrid) -> Vector3:
	var tile := grid.tile_at(target.global_position)
	return target.global_position + (grid.cell_center(LineOfSight.eye_cell(tile)) - grid.tile_position(tile)) + target.lean()


## Has the unit's figure lean out of its cover to [param tile], the tile beside
## its own that a shot has caught it leaning out to
## ([member LineOfSight.Shot.seen_at]), looking round the cover at
## [param watch] in the world, the eye of whoever is aiming at it. It leans out
## from the cover that stands square to the way it leans, high or low; of two,
## one in front and one behind, the one more toward [param watch]. It stays out
## until [method lean_back]. Only the figure moves: the unit is on its own tile
## throughout, and everything about the shot is still reckoned from there.
func lean_out(tile: Vector3i, watch: Vector3, grid: CombatGrid) -> void:
	if model == null:
		return
	var own := grid.tile_at(global_position)
	var side := Vector2i(tile.x - own.x, tile.z - own.z)
	var sides := LineOfSight.new(grid.board).cover_at(own)
	var toward := Vector2(watch.x - global_position.x, watch.z - global_position.z)
	var behind := Vector2i.ZERO
	for direction: Vector2i in [Vector2i(-side.y, side.x), Vector2i(side.y, -side.x)]:
		if sides.has(direction) and (behind == Vector2i.ZERO or Vector2(direction).dot(toward) > Vector2(behind).dot(toward)):
			behind = direction
	# Its cover has gone since the shot was lined up: nothing to lean round.
	if behind == Vector2i.ZERO:
		return
	var held: LineOfSight.Cover = sides[behind]
	# Facing the cover, its left is the cover's direction turned a quarter.
	var way := 1 if side == Vector2i(behind.y, -behind.x) else -1
	model.lean_out(way, held, atan2(float(behind.x), float(behind.y)), watch)
	_lean = (grid.tile_position(tile) - grid.tile_position(own)) * model.lean_reach(way, held)


## Has the unit's figure draw back behind its cover, the shot that caught it
## leaning out being over, or no longer lined up.
func lean_back() -> void:
	if model != null:
		model.lean_back()


## Whether the unit's figure is leaning out of its cover ([method lean_out]).
func is_leaning() -> bool:
	return model != null and model.leaning != 0


## How far out of its tile the unit's figure is leaning, across the ground in
## the world: toward the tile it leans out to, as far as its head gets. Nothing
## while it is behind its cover.
func lean() -> Vector3:
	return _lean if is_leaning() else Vector3.ZERO


## Whether the unit's figure has leaned out as far as it is going to, which a
## shot at it there waits for; true of one that is not leaning out at all.
func has_leaned_out() -> bool:
	return model == null or model.has_leaned_out()


## Has the unit's figure step out of its cover to [param tile], the tile beside its own
## that a shot lined up is to be taken from ([member LineOfSight.Shot.from]), and stay there
## until [method step_back], or until the shot is taken ([method take_up_step]). Only the
## figure moves: the unit is on its own tile, and everything is still reckoned from there.
func step_out(tile: Vector3i, grid: CombatGrid) -> void:
	if model != null:
		model.step_out(grid.tile_position(tile) - global_position)


## Has the unit's figure step back behind its cover, the shot not being taken.
func step_back() -> void:
	if model != null:
		model.step_back()


## How far from its tile the unit's figure has stepped, across the ground in the world.
func stepped() -> Vector3:
	return model.stepped() if model != null else Vector3.ZERO


## Goes to where its figure has stepped out to, as far as it has got.
func take_up_step() -> void:
	if model != null:
		global_position += model.take_up_step()


## The middle of its head, where its figure has it: what a bracket round it is drawn on.
## Only for show: a shot flies to its eye, over its tile ([method aim_point]).
func head() -> Vector3:
	return model.head() if model != null else global_position + Vector3.UP * CharacterModel.HEAD_HEIGHT


## Squares the unit's figure up to [param point] in the world, its melee
## weapon drawn, as a strike is lined up.
func ready_strike(point: Vector3) -> void:
	if model != null:
		model.ready_strike(point)


## Throws everything into its attacks ([member all_out]): its figure turns to [param point] in the world, or stays facing
## as it is with none, and has its melee weapon up.
func go_all_out(point: Variant = null) -> void:
	all_out = true
	if model != null:
		model.ready_strike(point if point != null else global_position + model.global_basis.z * AIM_AHEAD)


## Takes aim, for the shots it is to make from where it stands: its figure turns to [param point] in the world,
## or stays facing as it is with none, and has its gun up when this returns. At once for a unit with no figure.
func take_aim(point: Variant = null) -> void:
	aiming = true
	if model != null:
		await model.take_aim(point if point != null else (
			global_position + model.global_basis.z * AIM_AHEAD + Vector3.UP * STRIKE_HEIGHT))


## Has the unit's figure turn to [param target] and look at it, nothing in
## hand, as a medkit is lined up on it, until it stands easy. Lined up on the
## unit itself, the figure looks down at its own middle.
func attend(target: Unit) -> void:
	if model != null:
		model.attend(_chest_of(target), target.is_down())


## Where the figure turns to treat [param target]: the middle of its chest, or
## null for the unit itself, which [CharacterModel] takes as its own.
func _chest_of(target: Unit) -> Variant:
	return null if target == self else target.global_position + Vector3.UP * (LYING_HEIGHT if target.is_down() else STRIKE_HEIGHT)


## Has the unit's figure take a grenade in hand, turned to [param point] in
## the world as a throw is lined up there, or facing as it is if null.
func ready_throw(point: Variant = null) -> void:
	if model != null:
		model.ready_throw(point)


## Has the unit's figure put away what it had ready for an action: lower its
## gun, sling its sword, hook its grenade back on.
func stand_easy() -> void:
	if model != null:
		model.stand_easy()


## Has the unit's figure cheer, its side having won.
func celebrate() -> void:
	if model != null:
		model.celebrate()


## Has the unit's figure duck a shot or blow that missed it.
func dodge() -> void:
	if model != null:
		model.dodge()


## Waits until the unit's figure has finished the blow or throw it is playing:
## the follow-through after the moment that counted.
func recover() -> void:
	if model != null:
		await model.recover()


## Has the unit seen through while it stands in the way of a view from close to
## ([CameraDirector]), or seen as ever. Its shadow stays.
func set_see_through(on: bool) -> void:
	if model == null:
		return
	for node in model.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).transparency = SEE_THROUGH if on else 0.0


## Has it wear the figure of the scene at [param path] ([member Character.figure]) in place of
## the one it has, standing as that stands; the one its own scene gave it for an empty path.
## Meant for a unit new to the map, with nothing yet on or about its figure.
func wear(path: String) -> void:
	var old := get_node_or_null(^"Model") as CharacterModel
	if path.is_empty() or old == null or old.scene_file_path == path:
		return
	var fresh: CharacterModel = null
	if path.begins_with(FIGURES) and ResourceLoader.exists(path):
		var scene := load(path) as PackedScene
		fresh = scene.instantiate() as CharacterModel if scene != null else null
	if fresh == null:
		push_error("Unit: no figure to wear at '%s'." % path)
		return
	fresh.transform = old.transform
	fresh.tint = old.tint
	var place := old.get_index()
	remove_child(old)
	old.queue_free()
	fresh.name = &"Model"
	add_child(fresh)
	move_child(fresh, place)
	if model == null:
		return
	# Already on the map, so what was made for the old one is made again.
	model = fresh
	model.began.connect(_on_began)
	for body: Node in [_pick, _body]:
		if body != null:
			remove_child(body)
			body.queue_free()
	_pick = null
	_body = null
	_add_bodies()


## Paints the Model child's body [param tint].
func _paint(tint: Color) -> void:
	if model != null:
		model.paint(tint)


## Shows on the unit's figure what it carries: its guns and melee weapons, one of them in
## hand and the rest on its back, and on the belt every grenade it has a throw of left, the next to be thrown first, and
## every medkit, used or not.
func _dress() -> void:
	if model == null:
		return
	var grenades: Array[Item] = []
	var carried := state.grenades()
	for which in carried.size():
		if state.throws_left_of(which) > 0:
			grenades.append(carried[which])
	var kits: Array[Item] = []
	kits.assign(state.medkits())
	var held_guns: Array[Item] = []
	held_guns.assign(guns)
	var held_blades: Array[Item] = []
	held_blades.assign(blades)
	var shields: Array[Item] = []
	if state.shield() != null:
		shields.append(state.shield())
		for item in equipment:
			if item is Shield and item != shields[0]:
				shields.append(item)
	model.equip(held_guns, held_blades, grenades, kits, shields)


## Gives the unit an upright cylinder round its figure for mouse clicks to
## land on, and a frictionless capsule round it for debris to bump off, as
## thick as the figure's body and clear of the ground by
## [constant BODY_CLEARANCE]. Both move with the unit however it is moved, and
## neither turns with the figure. The click body also goes where the figure
## leans out to ([method lean]), so the target of a shot that sees it there is
## clicked where it is seen. Both are cut down to the size of it while it is down ([method _shape_bodies]).
func _add_bodies() -> void:
	if model == null:
		return
	var box := model.transform * model.body_box()
	if not box.has_volume():
		return

	var pick_shape := CollisionShape3D.new()
	pick_shape.shape = CylinderShape3D.new()
	_pick = StaticBody3D.new()
	_pick.name = &"PickBody"
	_pick.collision_layer = PICK_LAYER
	_pick.collision_mask = 0
	_pick.add_child(pick_shape)
	add_child(_pick)

	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	_body = AnimatableBody3D.new()
	_body.name = &"Body"
	_body.collision_layer = BODY_LAYER
	_body.collision_mask = 0
	# Frictionless, so debris that lands on a unit slides off it. With friction
	# a board can balance on the round top of the capsule and rock there for
	# good, keeping every piece it touches awake.
	var material := PhysicsMaterial.new()
	material.friction = 0.0
	_body.physics_material_override = material
	# Not synced to physics: that takes the body's place from the physics
	# server, and a body moved by its parent, as this one is by the unit's
	# tweens, would be left behind.
	_body.sync_to_physics = false
	_body.add_child(shape)
	add_child(_body)
	_shape_bodies()


## Makes the unit's bodies ([method _add_bodies]) as tall as its figure stands, or as low and wide as it lies.
func _shape_bodies() -> void:
	if model == null or _pick == null or _body == null:
		return
	var box := model.transform * model.body_box()
	var top := LYING_TOP if is_down() else box.end.y
	var pick_shape := _pick.get_child(0) as CollisionShape3D
	var cylinder := pick_shape.shape as CylinderShape3D
	cylinder.radius = LYING_RADIUS if is_down() else PICK_RADIUS
	cylinder.height = top
	pick_shape.position = Vector3(0.0, top * 0.5, 0.0)
	var shape := _body.get_child(0) as CollisionShape3D
	var capsule := shape.shape as CapsuleShape3D
	capsule.radius = minf(box.size.x, box.size.z) * 0.5
	capsule.height = maxf(top - BODY_CLEARANCE, capsule.radius * 2.0)
	shape.position = Vector3(box.get_center().x, BODY_CLEARANCE + capsule.height * 0.5, box.get_center().z)
