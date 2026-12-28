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
## doing so ([method lean_out]), and breaks apart when it dies
## ([method TerrainDestruction.break_figure]). Each moment that matters is shown
## where the figure has got to it: a shot goes off once the gun is up, a blow
## lands when the swing does, and a grenade leaves the hand at the top of the
## throw. A hit that takes health is announced ([signal hurt]) with where it
## landed on the figure, for [Blood] to wound it there.
class_name Unit
extends Node3D

signal health_changed(health: int, max_health: int)
signal actions_changed(remaining: int, per_turn: int)
signal reaction_changed(available: bool)
signal overwatch_changed(watching: bool)
signal hunker_changed(hunkered: bool)
## The rounds left in its gun's magazine changed: one fired, or a reload.
signal rounds_changed(rounds: int, magazine: int)
## Emitted as the unit leaves the map, while it is still whole enough to be
## read from. Whoever was holding on to it should let go.
signal died
## Emitted as a hit takes [param taken] health off the unit, more than none,
## before it can die of it: for [Blood] to wound its figure and spray. Where the
## hit came from, where on the body it landed and the way a slash swept across
## it are as [method take_hit] was given them.
signal hurt(taken: int, from: Vector3, at: Vector3, blasted: bool, sweep: Vector3)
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
## How fast a unit gathers speed when the ground under it gives way, in cells
## per second per second.
const FALL_ACCELERATION := 9.8
## How far out from the middle of its tile a mouse click picks the unit, in
## cells: its figure, arms down and gun in hand.
const PICK_RADIUS := 0.3
## How high off its feet a unit's blow comes from, in cells: about its chest.
const STRIKE_HEIGHT := 1.1
## How many more times a hit on a target caught leaning out of its cover picks
## where it is seen to land, while the cover hides the place picked from the
## gun; and how far short of that place, in cells, the cover is looked for.
const LEAN_WOUND_TRIES := 8
const LEAN_WOUND_CLEARANCE := 0.05

## What is known of the unit: what the rules read of it, as the [Battle] has it.
## First, since every property below is only a way to it.
## Tiles from one footfall to the next: the run's own stride.
const STRIDE := 1.0
## How long into a swing the weapon is heard to cut the air, just ahead of the blow.
const SWING_HEARD_AFTER := 0.13
## A fall of less than this, in cells, is a stumble: nothing is heard of it.
const HEARD_FALL := 0.4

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
## Taken off the damage of every hit this unit takes, down to none, its
## character's armor included ([member Character.total_defense]).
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
## Tiles the unit can walk for each action point spent moving.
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
## the target's defense comes off it. Nothing to shots.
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
## Taken off per full [constant HitChance.DISTANCE_STEP] tiles to the target.
@export var distance_penalty := 5:
	get:
		return state.distance_penalty
	set(value):
		state.distance_penalty = value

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

## Whether the unit still has its one reaction. Reactions are taken outside
## the unit's own turn, in answer to something another unit does, and like
## Pathfinder's the unit gets its reaction back at the start of its turn.
var reaction_available: bool:
	get:
		return state.reaction_available
	set(value):
		state.reaction_available = value
		reaction_changed.emit(value)

## Whether the unit is on overwatch: holding its reaction for a shot at an
## enemy it sees move, taken when the player calls for it (see [Reactions]).
## Firing, or the unit's next turn coming round, takes it off.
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

## The rounds left in [member weapon]'s magazine: full as the unit enters the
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
## has ([method UnitAction.is_granted]). It only ever changes as the unit uses
## something up ([method use_up]).
var equipment: Array[Item]:
	get:
		return state.equipment
## The melee weapon the unit strikes with: the first one [member equipment]
## holds, Weapon 1 before Weapon 2. Null when it has none, and so no Strike.
var melee_weapon: Weapon:
	get:
		return state.melee_weapon
## The grenade the unit throws next: the first one [member equipment] holds,
## Item 1 before Item 2 before Item 3. Null once it has none left, and so no
## Throw Grenade.
var grenade: Grenade:
	get:
		return state.grenade
## The medkits the unit can still use this battle: one for every [Medkit] in
## [member equipment] as it enters the map, so every battle starts with them
## all, and one fewer for each use of them ([method use_medkit]), by the unit or
## by a squad member next to it who drew on them. A medkit is never used up: it
## stays in [member equipment], on the figure's belt and on the character, ready
## again for the next battle.
var medkits: Array[Medkit]:
	get:
		return state.medkits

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
	# One its map places has its colour from its scene.
	if state.node.is_empty():
		_paint(state.color)
	if is_inside_tree():
		global_position = facts.position
	if model != null:
		model.overwatching = overwatching
		model.hunkered = hunkered
	_dress()
	_say_everything()


## Puts right whatever of the unit is not as the battle says it now stands, once
## something has played out: all of it, in [param told]. What was played out has
## nearly always left it so already.
func settle(told: Dictionary) -> void:
	state.position = told.position
	if told.health != health:
		health = told.health
		if health <= 0:
			die()
			return
	hunkered = told.hunkered
	overwatching = told.overwatching
	take_actions(told)
	if told.rounds != rounds:
		rounds = told.rounds
	while medkits.size() > int(told.medkits):
		medkits.pop_back()
	for item: Item in equipment.duplicate():
		if equipment.count(item) > (told.equipment as Array).count(Combatant.path_of(item)):
			use_up(item)


## Takes what the battle says it has left to act and react with, in [param told]:
## as what it spent them on starts to play out, not once it has.
func take_actions(told: Dictionary) -> void:
	if told.actions != actions_remaining:
		actions_remaining = told.actions
	if told.reaction != reaction_available:
		reaction_available = told.reaction


## Stands the unit where the battle has it, if it is anywhere else and not on its
## way somewhere: dropped there, if it is only that the ground has gone from under
## it.
func stand_in_place() -> void:
	var told := state.told_position()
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
	reaction_changed.emit(reaction_available)
	overwatch_changed.emit(overwatching)
	hunker_changed.emit(hunkered)
	rounds_changed.emit(rounds, magazine_size())


func _process(_delta: float) -> void:
	# A click finds the figure where it is seen: out of its tile while it leans
	# out of its cover, as a shot at it is aimed there.
	if _pick != null and not _pick.position.is_equal_approx(lean()):
		_pick.position = lean()
	_tread()


## A footfall for every stride it covers on foot, slower with the walk itself.
func _tread() -> void:
	var from := _stood_at
	_stood_at = global_position
	if not is_moving() or not from.is_finite():
		_strode = STRIDE * 0.5
		return
	_strode += Vector2(global_position.x - from.x, global_position.z - from.z).length()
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
			await get_tree().create_timer(SWING_HEARD_AFTER, false).timeout
			_sound(_arm_sound(melee_weapon, "_swing"))
		&"throw":
			_sound(&"grenade_pin")
		&"reload":
			_sound(_arm_sound(weapon, "_reload"))
		&"medkit":
			_sound(&"medkit_open")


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


## Refills the action budget and the reaction at the start of this unit's
## turn, and stands down any overwatch or hunkering left over from the last
## one. A squad member's turn starts with the player's, so hunkering down lasts
## until the start of the player's next turn.
func start_turn() -> void:
	overwatching = false
	hunkered = false
	actions_remaining = actions_per_turn
	reaction_available = true


## Whether anything the unit carries is tagged [param tag], such as
## [constant Item.GUN].
func carries(tag: StringName) -> bool:
	return state.carries(tag)


## How many rounds [member weapon]'s magazine holds: 0 without a gun that has
## one.
func magazine_size() -> int:
	return state.magazine_size()


## Whether [member weapon] has a magazine, whose rounds the unit counts.
func has_magazine() -> bool:
	return state.has_magazine()


## Whether the unit has a round to fire: one left in its magazine, or a gun
## with none to run out of. Every shot asks first.
func can_fire() -> bool:
	return state.can_fire()


## Whether there are rounds missing from the magazine, so a reload would do
## something.
func can_reload() -> bool:
	return state.can_reload()


## Actions a reload costs: [member Weapon.reload].
func reload_cost() -> int:
	return state.reload_cost()


## Loads a fresh magazine: the figure plays its reload, and the magazine is
## full from the moment the new one is seated ([method CharacterModel.reload]),
## when this returns; [method recover] waits out the rest of the clip. At once
## for a unit with no figure.
func reload() -> void:
	if not has_magazine():
		return
	if model != null:
		await model.reload()
	rounds = magazine_size()


## Whether the unit has lost health and still stands, so a medkit would do
## something for it.
func is_wounded() -> bool:
	return state.is_wounded()


## Uses [param kit], one of [param from]'s [member medkits], on [param target], an
## ally next to this unit or the unit itself, who mends by [param gained].
## [param from] is this unit, or a squad member next to it whose medkit it drew on.
##
## The medkit is spent for the battle at once, from whoever's it is, but kept.
## The unit's figure turns to the target, takes the medkit off its belt (a
## borrowed one into its hand) and holds it out, or on itself presses it to its
## own middle, and the target mends as it does
## ([method CharacterModel.use_medkit]), when this returns; [method recover]
## waits out the rest. At once for a unit with no figure.
func use_medkit(target: Unit, from: Unit, kit: Medkit, gained: int) -> void:
	from.medkits.erase(kit)
	if model != null:
		await model.use_medkit(_chest_of(target), null if from == self and equipment.has(kit) else kit)
	if is_instance_valid(target):
		target._sound(&"medkit_heal")
		target.health += gained


## Takes [param taken] off the unit's health, a hit's worth with its defense
## already off it, and takes the unit off the map if that finishes it: every hit is
## seen to land through here.
##
## [param from] is where the hit came from, in the world, and [param blasted]
## says it was a blast. [param at] is where on the body it landed, if known
## ([method CharacterModel.pick_wound]), and [param sweep] the way a slash was
## moving across the body as it landed: its body flinches away from the hit, or
## breaks apart the way it went, and bleeds where it was hit ([signal hurt]).
func take_hit(taken: int, from := Vector3.INF, blasted := false, at := Vector3.INF, sweep := Vector3.ZERO) -> void:
	hit_from = from
	hit_blasted = blasted
	hit_at = at
	hit_sweep = sweep
	# A blade is heard landing by its own sound, in [method strike].
	if taken > 0 and sweep == Vector3.ZERO:
		_sound(&"body_hit")
	if defense > 0 or taken <= 0:
		_sound(_armor_sound("_hit"))
	if taken > 0:
		hurt.emit(taken, from, at, blasted, sweep)
	health -= taken
	if health <= 0:
		die()
		return
	if taken > 0:
		_sound(_voice("_hurt"))
	if model != null and from.is_finite():
		model.flinch(from)


## What a hit of [param amount] would take off the unit's health: the amount
## less its [member defense], down to none, so a throw can show each unit it would
## catch what it would do to them.
func damage_from(amount: int) -> int:
	return state.damage_from(amount)


## Plays out [param shot], which came to [param outcome], and returns once its
## round has landed. Every shot is seen through here, the player's, an enemy's and
## a reaction's.
##
## [param show_rounds], if given, is called with [param outcome] as the round is
## fired and awaited, so whoever is drawing the shot holds the landing until the
## round is seen to arrive. On landing the target takes the damage if the shot
## hit, and each round's flight and any terrain it struck are reported to
## [param grid]: the flight for the loose debris it tears through on the way
## ([method CombatGrid.fly]).
##
## It is fired once the unit's figure has turned to the target and raised its
## gun, which it has already if the shot was lined up for it ([method aim_at]).
## A target the shot catches leaning out of its cover
## ([member LineOfSight.Shot.leaning]) is seen to: its figure leans out before
## the shot is fired, as it has already if whoever lined the shot up had it
## lean ([method lean_out]), and unless they did, it draws back once the round
## has landed.
## A miss is ducked. A hit is seen to land somewhere on the side of the
## target's figure facing the gun, chosen as it is fired
## ([member Ballistics.Path.wound]): the tracer is drawn there, and the target
## bleeds there.
func shoot_at(shot: LineOfSight.Shot, outcome: Ballistics.Outcome, grid: CombatGrid, show_rounds := Callable()) -> void:
	var target := Unit.of(shot.target)
	# Nobody had it lean out for this shot, so it is this shot's to lean back.
	var leaned := shot.leaning and not target.is_leaning()
	if shot.leaning:
		target.lean_out(shot.seen_at, grid.cell_center(LineOfSight.eye_cell(shot.from)), grid)
	if model != null:
		await model.take_aim(aim_point(target, grid))
	# Polled rather than awaited on the target: a figure freed mid-wait would
	# never come back.
	while shot.leaning and is_instance_valid(target) and not target.has_leaned_out():
		await get_tree().process_frame
	# The round goes as the trigger is pulled.
	if has_magazine():
		rounds -= 1
	if model != null:
		outcome.muzzle = model.fire()
	_sound(_arm_sound(weapon, "_shot"))
	# A hit is seen to land on the body somewhere facing the gun, not always
	# at the eye the round flies to; the tracer is drawn there.
	var fired_from: Vector3 = outcome.muzzle if outcome.muzzle != null else outcome.paths[0].from
	if outcome.hit and is_instance_valid(target) and target.model != null:
		for path in outcome.paths:
			var wound := _wound_on(shot, target, fired_from, grid)
			if wound.is_finite():
				path.wound = wound
	if show_rounds.is_valid():
		await show_rounds.call(outcome)
	if is_instance_valid(target):
		if outcome.hit:
			var wound: Variant = outcome.paths[0].wound
			target.take_hit(outcome.damage, fired_from, false, wound if wound != null else Vector3.INF)
		else:
			target.dodge()
	for path in outcome.paths:
		# Along the line its tracer was drawn, for the debris it tears through.
		grid.fly(fired_from, path.drawn_to(), weapon.environment_damage, outcome.toll)
		if path.struck != null:
			grid.strike(path.struck, weapon.environment_damage, outcome.toll)
	if leaned and is_instance_valid(target):
		target.lean_back()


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


## Plays out a strike at [param target], standing next to this unit, with its
## [member melee_weapon], which took [param damage] off them, or null for a miss.
##
## Nothing flies, and a miss touches nothing: no terrain is struck either way.
## It lands as the unit's swing does, so await it; [method recover] waits out
## the follow-through after. A miss is ducked.
func strike(target: Unit, damage: Variant) -> void:
	if model != null:
		await model.strike(target.global_position)
	if not is_instance_valid(target):
		return
	if damage == null:
		target.dodge()
		return
	# Where the blade lands, and the way it sweeps across the body, for the
	# wound and its spray. Only for show.
	var at := Vector3.INF
	var sweep := Vector3.ZERO
	var from := global_position + Vector3.UP * STRIKE_HEIGHT
	if model != null:
		sweep = model.swing()
	if target.model != null:
		at = target.model.pick_wound(from)
	target._sound(_arm_sound(melee_weapon, "_hit"))
	target.take_hit(damage, from, false, at, sweep)


## Plays out a throw of [param thrown] along [param throw], and returns what its
## blast did, once it has gone off: a [code][over, damage][/code] pair for
## everyone in [param caught], [code]over[/code] being the eye of the unit as it
## stood. [param caught] is a [code][unit, damage][/code] pair for each, this unit
## perhaps among them, and [param toll] what the blast broke.
##
## The unit's figure winds up and throws, and the grenade is used up the moment it
## leaves the hand ([method use_up]). [param show_flight], if given, is called
## then with the throw, the grenade and where the hand let go of it, and
## awaited, so whoever is drawing the flight holds the blast until the grenade
## is seen to arrive. Then everyone caught takes their damage, and the blast is
## reported to [param grid] for the terrain to break.
func throw_at(
	throw: Throwing.Throw, thrown: Grenade, caught: Array, toll: Toll, grid: CombatGrid, show_flight := Callable()
) -> Array:
	var release := throw.start
	if model != null:
		release = await model.throw_toward(throw.end)
		_dress()
	use_up(thrown)
	_sound(&"grenade_throw")
	if show_flight.is_valid():
		await show_flight.call(throw, thrown, release)
	var landed := []
	for entry: Array in caught:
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


## Takes [param item] out of [member equipment] for good, used up, as a
## grenade is once thrown. With its last grenade gone, the unit has no Throw
## Grenade.
func use_up(item: Item) -> void:
	if state.use_up(item):
		_dress()


## Removes the unit from play. It leaves its groups at once rather than when
## the node is freed, so nothing shoots at it or walks around it in the
## meantime. Its figure breaks apart as [signal died] goes out, the way the hit
## that killed it went ([method TerrainDestruction.break_figure]), leaving
## its lumps and its gear on the map; with nothing on the map to break it, it
## just goes.
func die() -> void:
	state.health = 0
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
	# where it was; any other walk leaves the cover it was hunkered behind.
	if not keep_facing:
		hunkered = false
	var tween := create_tween()
	for point in points:
		tween.tween_property(self, ^"global_position", point, seconds_per_step)
	_motion = tween
	if model != null:
		model.begin_walk(points, keep_facing, vaults)
	return tween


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
	hunkered = false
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


## Squares the unit's figure up to [param point] in the world, its melee
## weapon drawn, as a strike is lined up.
func ready_strike(point: Vector3) -> void:
	if model != null:
		model.ready_strike(point)


## Has the unit's figure turn to [param target] and look at it, nothing in
## hand, as a medkit is lined up on it, until it stands easy. Lined up on the
## unit itself, the figure looks down at its own middle.
func attend(target: Unit) -> void:
	if model != null:
		model.attend(_chest_of(target))


## Where the figure turns to treat [param target]: the middle of its chest, or
## null for the unit itself, which [CharacterModel] takes as its own.
func _chest_of(target: Unit) -> Variant:
	return null if target == self else target.global_position + Vector3.UP * STRIKE_HEIGHT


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


## Paints the Model child's body [param tint].
func _paint(tint: Color) -> void:
	if model != null:
		model.paint(tint)


## Shows on the unit's figure what it carries: its gun in hand, its melee
## weapon, and on the belt a grenade for each it has left and every medkit,
## used or not.
func _dress() -> void:
	if model == null:
		return
	var grenades: Array[Item] = []
	var kits: Array[Item] = []
	for item in equipment:
		if item is Grenade:
			grenades.append(item)
		elif item is Medkit:
			kits.append(item)
	model.equip(weapon, melee_weapon, grenades, kits)


## Gives the unit an upright cylinder round its figure for mouse clicks to
## land on, and a frictionless capsule round it for debris to bump off, as
## thick as the figure's body and clear of the ground by
## [constant BODY_CLEARANCE]. Both move with the unit however it is moved, and
## neither turns with the figure. The click body also goes where the figure
## leans out to ([method lean]), so the target of a shot that sees it there is
## clicked where it is seen.
func _add_bodies() -> void:
	if model == null:
		return
	var box := model.transform * model.body_box()
	if not box.has_volume():
		return

	var cylinder := CylinderShape3D.new()
	cylinder.radius = PICK_RADIUS
	cylinder.height = box.end.y
	var pick_shape := CollisionShape3D.new()
	pick_shape.shape = cylinder
	pick_shape.position = Vector3(0.0, box.end.y * 0.5, 0.0)
	_pick = StaticBody3D.new()
	_pick.name = &"PickBody"
	_pick.collision_layer = PICK_LAYER
	_pick.collision_mask = 0
	_pick.add_child(pick_shape)
	add_child(_pick)

	var capsule := CapsuleShape3D.new()
	capsule.radius = minf(box.size.x, box.size.z) * 0.5
	capsule.height = maxf(box.end.y - BODY_CLEARANCE, capsule.radius * 2.0)
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position = Vector3(box.get_center().x, BODY_CLEARANCE + capsule.height * 0.5, box.get_center().z)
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
