## A battle, from its first turn to its last: the one place its rules are carried
## out. It keeps the only true state of the fight ([Board], [Combatant],
## [BattleTerrain]), checks every order it is given, rolls every die, plays the
## computer's sides ([EnemyAI]) and tells each player what happened.
##
## It is not on any map. It needs no scene, camera, sound or autoload, so it runs
## the same inside a player's game, for a battle against the computer or one they
## host, and on a server with no screen. Whoever runs it ([MatchServer]) passes on
## the players' [method order]s and the messages it [signal told] them, and calls
## [method tick].
##
## [b]Orders[/b] are dictionaries with a [code]kind[/code] ([constant ORDERS]).
## Each is checked against the rules as if whoever sent it might be cheating or
## behind, and refused with a reason if it does not hold. A shot, strike or
## reaction carries the odds its player was shown and is refused unless they are
## what the battle works out itself, so nothing is ever rolled at odds nobody saw.
## Each says which turn it was given in ([code]turn[/code]), and a reaction which walk
## it is to: one held up on the way, until the other player's turn has come and gone,
## must not be taken for an order of the turn after.
##
## [b]Messages[/b] are dictionaries with a [code]kind[/code] and a
## [code]seq[/code], counted for each player on their own. Each player's game
## plays them out one after another and says as it finishes each
## ([code]played[/code]). The battle itself never waits to be seen, only for the
## next thing to start: the computer's next action, and a player's clock, wait
## until what came before has been played. Every message has how each unit that has
## changed now stands, never the difference ([code]changed[/code]), and everyone is
## told as much of the other side's as of their own, seen or not: in the fog of war
## ([member Board.fog]) it is each player's own game that hides what their side does
## not see ([FogOfWar]). [method _tell] is the one place that decides who is told
## what, and so where a server that trusted nobody would hold it back.
##
## [b]Walks[/b] are told whole as they start, with who may react to it on each tile
## ([ReactionWatch]). If anyone on overwatch will see one, the battle waits for their
## game to say how it went: at which point of the walk they fired ([code]react[/code]),
## or let it pass ([code]pass[/code]), as their game says for them once their
## [constant REACTION_SECONDS] are up, or that the walk is over ([code]played[/code]);
## and as each time to choose starts ([code]choosing[/code]). Each of them is checked,
## and all of it within the time the walk and every choice on it may take, so nobody can
## hold one up. Nothing about it goes by whose turn it is: a unit walking on the turn of
## whoever is watching it is reacted to just the same.
##
## Someone with the skill for it may strike whoever walks next to them, too, in the same windows
## ([method Combatant.can_bladestorm]). In the watch such a strike goes by the unit's id
## below zero, a shot by the id itself: each is waited for, and let pass, on its own.
##
## [b]An attack stops as a hit of it is about to land[/b] on anyone who may raise a shield
## against it ([method Combatant.can_raise_shield], [Held]), or parry it if it is a melee one
## ([method Combatant.can_parry]). What has happened up to there
## is told, with who may do which ([code]held[/code]), and the battle waits, as for a walk, for their
## players to say of each of them that they do ([code]raise[/code], [code]parry[/code]) or of all those left
## that they do not ([code]take[/code]). Then the hit lands, the rest of the attack is
## rolled, and all of that is told as one more message ([code]landed[/code]). Nothing else
## is taken, or happens, in between. Whoever parried then strikes back, a strike like any other, told on
## its own, which may be parried in its turn: each takes a reaction, so it ends.
##
## [b]A shot, a throw, a medkit or a strike stops before it is made[/b] for anyone on overwatch with the skill to
## shoot at whoever is about to make it ([constant Abilities.HAIR_TRIGGER], [Deed]). Everyone is told that it is about to
## be ([code]about[/code]), and the battle waits for their players to say who fires first ([code]interrupt[/code]), or
## that nobody does ([code]pass[/code]). It is made as it was ordered, at the odds it was, once nobody
## wants to fire any more, and never if whoever was to make it has been killed, or no longer can: then it is
## called off ([code]undone[/code]), and has cost nothing. It is all the same whether it was ordered, was the
## computer's, or was a reaction itself, whoever's turn it is, and the shot fired first is one of them too.
##
## [b]One order may lead to several shots.[/b] A shot may be ordered with others of the side asked to shoot at the same
## target after it ([Assist]), each a reaction of theirs, one after another, whatever became of the target. And somebody who
## has missed may have the skill to shoot again there and then ([Again]): their player is asked, as for anything else that takes
## a reaction ([code]again[/code]), and the battle waits for them to do it, or to let it be ([code]pass[/code]).
class_name Battle
extends RefCounted

## [param side], a player's, is to be told [param message].
signal told(side: int, message: Dictionary)
## It is over, and everyone has been told.
signal ended

enum Outcome { UNDECIDED, WON, LOST, DRAWN, FORFEITED }

## Every kind of order.
const ORDERS: Array[String] = [
	"move", "shoot", "strike", "throw", "medkit", "stabilize", "mark", "aim", "reload", "overwatch", "hunker", "end_turn",
	"unleash", "all_out", "lend", "inspire", "devote", "debt",
	"again", "react", "pass", "raise", "parry", "take", "interrupt", "choosing", "played",
]
## What each action costs, in actions. An attack's and a reload's are the weapon's
## ([member Weapon.shoot], [member Weapon.strike], [member Weapon.reload]), and an attack
## after a turn's first with it may cost more ([member Weapon.additional_attack_actions]). Emptying a gun's magazine
## costs the same whatever gun it is, and however many shots are in it.
const THROW_COST := 1
const MEDKIT_COST := 1
const STABILIZE_COST := 1
const MARK_COST := 1
const AIM_COST := 1
const HUNKER_COST := 1
const UNLEASH_COST := 3
const ALL_OUT_COST := 1
const LEND_COST := 1
const INSPIRE_COST := 1
const DEBT_COST := 1
## Damage a strike that pushes does on top of its own when there is nowhere for its target
## to go ([member Weapon.push]), and the actions being stunned costs somebody of their next turn
## ([member Combatant.stunned]).
const SLAM_DAMAGE := 2
const STUN_ACTIONS := 1
## Gold a side earns for winning, for fighting to the end and not winning, and for each coin.
const VICTORY_GOLD := 25
const DEFEAT_GOLD := 10
const COIN_GOLD := 1
## Experience a unit that is someone's character earns ([method _earn]). As it does
## it: for each shot, reaction or strike that hits an enemy,
## whatever defense left of it; for each enemy downed, by whatever means, the hit that
## did it included, but only the first time in the battle that one is ([member _paid_for]); and for each item used, a grenade or a medkit, whoever's
## medkit it was, whatever it went on to do. And as
## the battle is decided, for still standing. Docs/ROSTER.md lists every way there is.
const HIT_EXPERIENCE := 1
const KILL_EXPERIENCE := 10
const ITEM_EXPERIENCE := 1
const SURVIVAL_EXPERIENCE := 50
## How long a tile of a walk takes, in seconds, and how much of its pace a walk
## keeps while someone may react to it.
const STEP_SECONDS := 0.2
const SLOW := 0.1
## Seconds a player has to choose at every trigger for a reaction, whoever's turn it
## is and whoever they are up against. Not choosing in time lets it go by. The one
## place it is set: every game is told it by the server ([code]start[/code]).
const REACTION_SECONDS := 5.0
## While [member hurried], how much longer than a walk and each shot at it could
## take someone may be before their reactions to it are over; and how long
## anything else may take to be played before it is no longer waited for.
const WALK_GRACE := 5.0
const SHOT_GRACE := 12.0
const PATIENCE := 20.0
const LOADING_PATIENCE := 60.0
## Seconds of a turn between telling the players how long is left of it.
const CLOCK_TOLD_EVERY := 10.0
## The microseconds of a tick the computer's units may think for, so that the game goes on meanwhile
## ([method AIThought.go_on]); and the most things one of them does in a turn, whatever it thinks.
const THINKING_USEC := 5000
const MOST_DEEDS := 12


## One side of the battle.
class Team:
	var name := ""
	## Whether the computer plays it. Only players are told anything.
	var ai := false
	## What the battle has earned it so far, all told.
	var purse := 0
	var report := BattleReport.new()
	## The number of the last message it was told, and those yet to be played.
	var seq := 0
	var unplayed := {}
	## Seconds since it was last heard from with something yet to play.
	var waited := 0.0
	## The number of the message that last told it everything, which its game has to
	## open the map to play.
	var told_whole := 0
	## What it is told of how the battle ended, once it has.
	var over := {}
	## Whether its player is gone for now.
	var away := false
	## What it was last told of each unit ([method Battle._standing_of]), by id.
	var known := {}
	## What its units have looked with on each tile they have walked to since its game last
	## said it had played everything it was told ([method LineOfSight.Eyes.facts]). A game
	## gone in the middle of a walk never shows the rest of it, and has to be told what the
	## squad saw on the way ([method Battle._tell_state]).
	var looked := []
	## For one the computer plays, what it knows of everybody else: nothing decides for it by anything more.
	var intel: Intel


## A unit on its way along a path.
class Walk:
	var unit: Combatant
	## The tiles it walks through, and where it set off from.
	var path: Array[Vector3i] = []
	var from: Vector3i
	## Which walk of the battle it is, counted from 1.
	var number := 0
	## How far it has got, in tiles: 0 where it set off, 1 on the first of
	## [member path]; and up to which tile what it passes has been dealt with.
	var along := 0.0
	var reached := 0
	## Whoever on overwatch would see it on each tile, by how many along it that
	## tile is: their ids, and those who could strike it there, their ids below zero; and
	## who of them have yet to say whether they react.
	var seen := {}
	var watch := ReactionWatch.new()
	## Whoever has let it pass and has seen it ever since, as a set of ids.
	var passed := {}
	## The sides whose word on it is waited for, with the number of the message
	## that told them of it.
	var deciding := {}
	## How long that may take, and has.
	var limit := 0.0
	var waited := 0.0
	## The attacks made since it was last moving that are yet to be watched.
	var attacks := 0
	## Whether it has been knocked off its path, or has someone knocked on to the next tile of it, and
	## so goes no further; and whether it was the first, so is not on any tile of it.
	var cut_short := false
	var knocked_off := false
	## The strike it was made for, or null for a walk that is only that.
	var charge: Charge

	func tile(index: int) -> Vector3i:
		return from if index <= 0 else path[mini(index, path.size()) - 1]


## A strike to be made at the end of a walk ([method _order_charge]).
class Charge:
	var target: Combatant
	var blade := 0
	var estimate: HitChance.Estimate
	## The actions it was paid for with.
	var cost := 0


## An attack stopped as it lands, for whoever may raise a shield against it or parry it.
class Held:
	## Those who may and have yet to say, by id, as a set, and those who have raised one.
	var asked := {}
	var raised := []
	## Whoever is attacking, if it can be parried, who may, by id, as a set, and the
	## [Riposte] of each who has.
	var from: Combatant
	var may_parry := {}
	var parried: Array[Riposte] = []
	## The sides whose word is waited for, with the number of the message that told them.
	var deciding := {}
	## How long that may take, and has.
	var limit := 0.0
	var waited := 0.0
	## Lands it, and does whatever is left of it: one of the battle's own methods, given
	## this.
	var then: Callable
	## What the players were told of it, which goes in what they are told as it lands too,
	## for one who has come back meanwhile and has no other word of it.
	var message := {}


## The strike back at whoever a parry has turned aside, at the odds its player was shown.
class Riposte:
	var unit: Combatant
	var blade := 0
	var estimate: HitChance.Estimate


## A shot being fired, a round at a time ([method _fire]).
class Volley:
	var unit: Combatant
	var shot: LineOfSight.Shot
	var estimate: HitChance.Estimate
	var ballistics: Ballistics
	## How many rounds of it have been fired, what came of each of those the players have
	## yet to be told of, and whether any has hit.
	var fired := 0
	var rounds := []
	var landed := false
	## Whether its target has had the chance to raise a shield, which comes once a shot,
	## however many of its rounds hit; whether the shot was held for that, and so has been
	## told of already; and who has raised one.
	var asked := false
	var held := false
	var raised := []
	## What else goes in its message, and what follows once it is over: one of the battle's
	## own methods, or none.
	var more := {}
	var then: Callable
	## Whether it is a reaction, and what others add to its damage: those near whoever fires it, for its being an
	## overwatch shot, and whoever asked for it ([Assist]).
	var reaction := false
	var from_others := 0
	## Whether what led to it has something still to come after it: one of the battle's own methods, or none.
	var is_followed: Callable
	## Whether it marked its target as it was fired, whether it has stunned them, and the Grudge Marks it has earned whoever
	## fired it.
	var marked := false
	var stunned := false
	var resented := 0
	## Whether it is one of those that empty a magazine ([method _unleash]), and how many shots of that it is: one, but
	## for the one that brings its target down, which has all that are left after it.
	var unleashed := false
	var shots := 1


## Something a unit is about to do, until it does or nobody lets it ([method _about_to]).
class Deed:
	var unit: Combatant
	## What, by the kind of message that tells of it ([constant Combatant.TRIGGERS]); whom to, or null; and
	## where, for a grenade, or null.
	var kind := ""
	var target: Combatant
	var tile: Variant = null
	## The place of the gun or the melee weapon it is to be done with among the unit's, for a shot or a strike.
	var arm := 0
	## Whether it is a reaction, already paid for with one, and what goes in every message about it.
	var reaction := false
	var more := {}
	## Does it, and says whether it can be done still, whoever is to do it and whom to being alive and where they were:
	## methods of the battle's own, never lambdas, which would hold on to it for good.
	var does: Callable
	var can_still: Callable
	## Once it has been called off: puts back what else it had cost; whether what led to it still has
	## something to come after it; and goes on with that. Each may be left out.
	var takes_back: Callable
	var is_followed: Callable
	var then: Callable
	## Where the two of them stood.
	var from := Vector3.ZERO
	var at := Vector3.ZERO
	## Those who may fire first, by id; the sides whose word is waited for, with the number of the message that
	## told them; and that message.
	var watch: Array[int] = []
	var deciding := {}
	var message := {}
	## How long that may take, and has.
	var limit := 0.0
	var waited := 0.0


## A shot that somebody who has just missed may take there and then, for a reaction ([constant Abilities.SECOND_BARREL]),
## until their player says whether they do.
class Again:
	var unit: Combatant
	var shot: LineOfSight.Shot
	var estimate: HitChance.Estimate
	## What goes in every message about it; what comes after it, or after the player lets it be, and whether anything does, as
	## the shot that missed had them ([Volley]).
	var more := {}
	var then: Callable
	var is_followed: Callable
	## The number of the message that asked, for the side asked, and that message.
	var asked := 0
	var message := {}
	## How long the answer may take, and has.
	var limit := 0.0
	var waited := 0.0


## A melee strike that has been rolled, until it has landed.
class Swing:
	var unit: Combatant
	var target: Combatant
	var hit := false
	var critical := false
	## The [Blow] that everyone it reaches is hit with, by their id, the target's first:
	## none for a miss, but for a weapon that grazes.
	var blows := {}
	## The tile it knocks its target back to; null if it does not, [member slammed] saying
	## that it would have, had there been anywhere for them to go.
	var pushed_to: Variant = null
	var slammed := false
	## Everyone who has parried it, by id, and those of them still to strike back.
	var parried := []
	var ripostes: Array[Riposte] = []
	## The strike it is itself struck back at, or null, which goes on once this is over.
	var answered: Swing
	## What else goes in its message and in those of every strike back; what follows once it and they are all
	## over, one of the battle's own methods, or none; and whether it is a reaction itself.
	var more := {}
	var then: Callable
	var reaction := false


var board: Board
var terrain: BattleTerrain
var sides: Array[Team] = []
## Whose turn it is, how many turns have begun, and how long is left of this one.
var turn := -1
var turns := 0
var time_left := 0.0
## Seconds a player's turn may take; 0 for as long as they like.
var turn_seconds := 0.0
## Whether players are held to a reasonable time to play things out and to react,
## as they are with someone waiting for them. A battle against the computer can be
## paused for a week.
var hurried := false
var outcomes: Array[Outcome] = []
## Seconds a player has to choose at every trigger: [constant REACTION_SECONDS], but
## for a probe in a hurry.
var reaction_seconds := REACTION_SECONDS
## [constant THINKING_USEC], likewise.
var thinking_usec := THINKING_USEC
## The time of day, as a point in it from 0 to 1, for every player's game to show
## the same ([TimeOfDay]). Nothing here reads it.
var hour := 0.0
## The map's scene, for the players' games to open, and the plot and parcels they are to lay out in it
## ([method BattleLayout.facts]), empty for a map painted whole.
var map_path := ""
var layout := PackedInt32Array()

var _rng := RandomNumberGenerator.new()
## Each unit's part of its side's report, by its id.
var _tallies := {}
var _walk: Walk
var _walks := 0
var _held: Held
## What was told of the one landing now ([method _tell_landed]).
var _landing := {}
## What is about to be done, the last of them first: each but the first is a shot to be fired before the one under it
## is made.
var _deeds: Array[Deed] = []
## Who is being asked whether they shoot again, before anything else goes on; or null.
var _again: Again
## The Grudge Marks the attack being made will have given whoever is making it once it is over, by the id of each they were
## for hitting ([method _give_grudges]).
var _slights := {}
## Set once a side has given up, when nobody is asked anything any more.
var _given_up := false
## The actions and reactions kills have given back that nobody has been told of yet, by the id of whoever
## made them.
var _regained := {}
## The gold kills have earned that nobody has been told of yet, likewise ([method Combatant.kill_gold]).
var _looted := {}
## Everyone an enemy has downed yet, by id, as a set: whoever did it the first time has been paid for it, and nobody is
## again. And those of them the attack being made was the first for.
var _paid_for := {}
var _just_paid := {}
## The computer's units yet to finish acting this turn, how many things the first of
## them has done, and what it is thinking of doing next; null while it is not.
var _waiting: Array[Combatant] = []
var _done := 0
var _thought: AIThought
## The side whose order is being carried out, and the number its answer goes by.
var _answering := -1
var _answer := 0
var _clock_running := false
## Whether anyone has gone down since it was last looked at who is left.
var _someone_fell := false


## A battle fought on [param on], every roll in it following from [param seed].
func _init(on: Board, seed: int) -> void:
	board = on
	_rng.seed = seed
	terrain = BattleTerrain.new(board, _rng)
	hour = _rng.randf()


## Adds a side called [param name], [param ai] for the computer to play, and
## returns its number.
func add_side(name: String, ai := false) -> int:
	var side := Team.new()
	side.name = name
	side.ai = ai
	sides.append(side)
	outcomes.append(Outcome.UNDECIDED)
	return sides.size() - 1


## Has [param unit] fight for side [param side], where it stands.
func add_unit(unit: Combatant, side: int) -> void:
	unit.id = board.combatants.size() + 1
	unit.side = side
	board.take_on(unit)
	var tally := BattleReport.Fighter.new()
	tally.display_name = unit.display_name
	tally.color = unit.color
	tally.figure = unit.figure
	tally.livery = unit.livery
	tally.take_character(unit.who)
	_tallies[unit.id] = tally
	sides[side].report.fighters.append(tally)


## Spawns [param squad] for side [param side], one to each of [param starts], in
## the world, in order. They wear [param livery], their roster's, under what each has
## of their own ([member Character.livery]); one sent here has the two together already.
func add_squad(
	squad: Array[Character], side: int, starts: PackedVector3Array, livery: Dictionary[int, Color] = {}
) -> void:
	var units: Array[Combatant] = []
	for who in squad:
		var unit := Combatant.of(who)
		unit.livery = livery.merged(unit.livery, true)
		units.append(unit)
	add_units(units, side, starts)


## Stands [param units] on [param starts], in the world, in order, as side [param side]'s: as many as there are starts for.
func add_units(units: Array[Combatant], side: int, starts: PackedVector3Array) -> void:
	for at in mini(units.size(), starts.size()):
		var tile := board.tile_at(starts[at])
		if not board.is_tile(tile):
			push_warning("Battle: start %d of side %d is not over a tile anyone can stand on." % [at + 1, side])
		units[at].position = board.tile_position(tile)
		add_unit(units[at], side)


## Starts it with side [param first]'s turn, or whoever's the toss of a coin says.
func start(first := -1) -> void:
	for side in sides:
		for other in sides:
			if other != side:
				side.report.enemies += other.report.fighters.size()
	for side in sides.size():
		if sides[side].ai:
			sides[side].intel = Intel.new(board, side)
		_tell_state(side)
	_begin_turn(first if first >= 0 else _rng.randi_range(0, sides.size() - 1))


func is_over() -> bool:
	return outcomes.any(func(outcome: Outcome) -> bool: return outcome != Outcome.UNDECIDED)


## Moves the battle on by [param delta] seconds: ends a walk nobody has a word on
## any more, has the computer act, and runs down a player's clock.
func tick(delta: float) -> void:
	if is_over() or turn < 0 or is_held():
		return
	_lose_patience(delta)
	if _is_waiting():
		if _clock_running:
			# However long is spent on reactions, it is not the turn's.
			_clock_running = false
			_tell_clock()
		if _again != null:
			_wait_for_answer(delta)
		elif _held != null:
			_wait_for_shields(delta)
		elif not _deeds.is_empty():
			_wait_for_word(delta)
		else:
			_wait_for_walk(delta)
		return
	if sides[turn].ai:
		if _everyone_has_played():
			_play_computer()
		return
	if turn_seconds <= 0.0:
		return
	var running := sides[turn].unplayed.is_empty()
	if running != _clock_running:
		_clock_running = running
		_tell_clock()
	if running:
		var before := time_left
		time_left -= delta
		if time_left <= 0.0:
			_next_turn()
		elif floori(before / CLOCK_TOLD_EVERY) != floori(time_left / CLOCK_TOLD_EVERY):
			# Their games count for themselves in between, and may have strayed.
			_tell_clock()


## Carries out [param what] for [param side] and returns nothing, or refuses it and
## returns why. [param what]'s [code]n[/code], if any, comes back as
## [code]answers[/code] in the first message it leads to.
func order(side: int, what: Dictionary) -> String:
	if side < 0 or side >= sides.size() or sides[side].ai:
		return "nobody's order"
	var kind: Variant = what.get("kind")
	if not (kind is String) or not ORDERS.has(kind):
		return "not an order"
	if kind == "played":
		return _on_played(side, what)
	if is_over():
		return "the battle is over"
	if is_held():
		return "someone is away"
	if not (what.get("turn") is int) or what.turn != turns:
		return "it was given in another turn"
	_answering = side
	_answer = what.n if what.get("n") is int else 0
	var refused := ""
	if kind == "again" or (kind in ["pass", "choosing"] and what.has("asked")):
		refused = _answer_again(side, what)
	elif kind in ["raise", "parry", "take"] or (kind == "choosing" and what.has("attack")):
		refused = _answer_attack(side, what)
	elif kind == "interrupt" or (kind in ["pass", "choosing"] and what.has("about")):
		refused = _answer_deed(side, what)
	elif kind in ["react", "pass", "choosing"]:
		refused = _react(side, what)
	else:
		refused = _act(side, kind, what)
	_answering = -1
	return refused


## [param side]'s player gives the battle up: whoever else is in it wins.
func forfeit(side: int) -> void:
	if is_over():
		return
	# What has yet to be done is not.
	_given_up = true
	_deeds.clear()
	_again = null
	while _held != null:
		# It lands as it is, which may be what decides the battle, and so does whatever that
		# leads to.
		_held.asked.clear()
		_let_it_land()
		if is_over():
			return
	if _walk != null:
		# Nobody is struck at the end of it any more.
		_walk.charge = null
		_finish_walk()
	var results: Array[Outcome] = []
	for at in sides.size():
		results.append(Outcome.FORFEITED if at == side else Outcome.WON)
	_end(results)


## [param side]'s player has gone: everything stops until [method welcome_back].
func leave(side: int) -> void:
	if sides[side].away:
		return
	sides[side].away = true
	sides[side].unplayed.clear()
	# Nobody is there to react to a walk any more: it is walked. Nor to raise a shield: the
	# hit lands. Nor to fire before something is done: it is done. One held for the other side's shields, or
	# shots, stays held until they have said, and
	# whatever is left of the walk it was fired at goes on after that ([method _reacted]).
	if _walk != null:
		_walk.deciding.erase(side)
	if _again != null and _again.unit.side == side:
		# Nor to shoot again.
		_let_it_be()
		_after_action()
	if _held != null:
		_take_it(side)
	if not _deeds.is_empty() and _deeds.back().deciding.has(side):
		_go_ahead(_deeds.back())
		_after_action()
	if (
		_held == null and _again == null and _deeds.is_empty() and _walk != null and _walk.deciding.is_empty()
		and not is_over()
	):
		_go_on_walking()
		_after_action()


## [param side]'s player is there again, their game knowing nothing of the battle:
## they are told how everything stands, and how it ended if it did while they were
## gone.
func welcome_back(side: int) -> void:
	sides[side].away = false
	sides[side].unplayed.clear()
	sides[side].waited = 0.0
	_clock_running = false
	_tell_state(side)
	if _walk != null:
		# It has yet to be reacted to, and whoever may has been held up as well: their
		# time starts again.
		_set_limit()
		_tell(side, _walk_facts())
	if _again != null:
		# Whoever is asked has been held up as well.
		_again.waited = 0.0
		_tell(side, _again.message.duplicate())
	elif _held != null:
		# They have been told what of it has landed with everything else, and are told the
		# rest once it does.
		_held.waited = 0.0
	elif not _deeds.is_empty():
		# It has yet to be done, and whoever may fire first has been held up as well.
		_deeds.back().waited = 0.0
		_tell(side, _deeds.back().message.duplicate())
	if is_over():
		_tell(side, sides[side].over.duplicate())


## Whether everything is stopped, waiting for a player to come back.
func is_held() -> bool:
	return sides.any(func(side: Team) -> bool: return side.away)


# --- Orders ----------------------------------------------------------------


func _act(side: int, kind: String, what: Dictionary) -> String:
	if side != turn or _is_waiting():
		return "it is not your turn"
	if kind == "end_turn":
		_next_turn()
		return ""
	var unit := _unit_of(side, what.get("unit"))
	if unit == null:
		return "no such unit"
	var refused := ""
	match kind:
		"move":
			refused = _order_move(unit, what.get("path"))
		"shoot":
			refused = _order_shot(
				unit, what.get("gun"), what.get("target"), what.get("odds"), false, what.get("assists", []))
		"unleash":
			refused = _order_shot(unit, what.get("gun"), what.get("target"), what.get("odds"), true)
		"strike":
			refused = _order_strike(
				unit, what.get("blade"), what.get("target"), what.get("chance"), what.get("path", []))
		"throw":
			refused = _order_throw(unit, what.get("tile"))
		"medkit":
			refused = _order_medkit(unit, what.get("target"), what.get("from"))
		"stabilize":
			refused = _order_stabilize(unit, what.get("target"))
		"mark":
			refused = _order_mark(unit, what.get("target"))
		"aim":
			refused = _order_aim(unit)
		"reload":
			refused = _order_reload(unit, what.get("gun"))
		"overwatch":
			refused = _order_overwatch(unit, what.get("gun"))
		"hunker":
			refused = _order_hunker(unit)
		"all_out":
			refused = _order_all_out(unit)
		"lend":
			refused = _order_lend(unit, what.get("target"))
		"inspire":
			refused = _order_inspire(unit)
		"devote":
			refused = _order_devote(unit, what.get("to"))
		"debt":
			refused = _order_debt(unit, what.get("target"))
	if refused.is_empty():
		_after_action()
	return refused


## Walks [param unit] along [param tiles], round everyone its side sees. Someone it
## does not see, in the fog of war, may be standing in the way all the same: it stops
## short of them, charged as a walk that long, in whole actions, and by then sees them. It
## always gets a tile at least ([method LineOfSight.sees_tile]).
func _order_move(unit: Combatant, tiles: Variant) -> String:
	if not (tiles is Array) or tiles.is_empty() or tiles.size() > unit.tiles_for(unit.moves_left()):
		return "too far"
	var path: Array[Vector3i] = []
	var refused := _find_way(unit, tiles, path)
	if refused.is_empty():
		_move(unit, path)
	return refused


## Puts in [param path] how far along [param tiles] [param unit] gets, or returns why it
## cannot be walked: all of it, but for what lies beyond someone its side does not see. It may lead over whoever has been
## downed, though not end on them, and one its side does not see at the end of it stops it short as well.
func _find_way(unit: Combatant, tiles: Array, path: Array[Vector3i]) -> String:
	var sight := LineOfSight.new(board)
	var blocked := sight.known_obstacles(unit)
	var occupied := board.standing_tiles(unit)
	var at := board.tile_at(unit.position)
	var stopped := false
	for tile: Variant in tiles:
		if not (tile is Vector3i) or blocked.has(tile) or not board.steps_to(at, tile):
			return "no way through"
		stopped = stopped or occupied.has(tile)
		if not stopped:
			path.append(tile)
		at = tile
	if sight.known_bodies(unit).has(at):
		return "someone is lying there"
	_stop_off_bodies(path, board.body_tiles(unit))
	return "someone is in the way" if path.is_empty() else ""


## Takes the end off [param path] for as long as it is on somebody in [param bodies], a set of tiles.
static func _stop_off_bodies(path: Array[Vector3i], bodies: Dictionary) -> void:
	while not path.is_empty() and bodies.has(path.back()):
		path.pop_back()


## Has [param unit] shoot the enemy [param at] with [param gun], at [param odds], which are to be those it has: once, or
## [param unleashed] until the magazine is empty ([method _unleash]). [param asked] are those who are to shoot at them too,
## after it, with the odds of each ([method Assist.ordered]).
func _order_shot(
	unit: Combatant, gun: Variant, at: Variant, odds: Variant, unleashed := false, asked: Variant = []
) -> String:
	if not _has_gun(unit, gun):
		return "no such gun"
	if unleashed and not unit.can_unleash(gun):
		return "nothing to unleash"
	var target := _enemy_of(unit, at)
	var cost := UNLEASH_COST if unleashed else unit.shoot_cost(gun)
	if target == null or unit.actions < cost or not unit.can_fire(gun):
		return "no shot"
	var line_of_sight := LineOfSight.new(board)
	var shot: Variant = line_of_sight.find_shot(unit, target, true, gun)
	if shot == null:
		return "no line of sight, or out of range"
	var estimate := HitChance.for_shot(line_of_sight, unit, shot)
	if not (odds is PackedInt32Array) or estimate.odds != odds:
		return "the odds have changed"
	var why: Array[String] = []
	var assists := Assist.read(line_of_sight, unit, target, asked, why)
	if not why.is_empty():
		return why[0]
	_shoot(unit, shot, estimate, unleashed, assists)
	return ""


## Strikes the enemy [param at], next to [param unit]; or, along [param tiles], after a move
## to the last of them that is part of it ([method _order_charge]).
func _order_strike(unit: Combatant, blade: Variant, at: Variant, chance: Variant, tiles: Variant) -> String:
	if not _has_blade(unit, blade):
		return "no such weapon"
	var target := _enemy_of(unit, at)
	if target == null or unit.actions < unit.strike_cost(blade):
		return "nobody to strike"
	if not (tiles is Array):
		return "no way there"
	if not tiles.is_empty():
		return _order_charge(unit, target, blade, chance, tiles)
	if not _next_to(unit, target):
		return "out of reach"
	var line_of_sight := LineOfSight.new(board)
	if not line_of_sight.is_revealed(target, unit.side):
		return "out of sight"
	var estimate := HitChance.for_strike(line_of_sight, unit, target, blade)
	if not (chance is int) or estimate.chance != chance:
		return "the odds have changed"
	var deed := _deed(unit, "strike", target, blade)
	deed.does = _pay_and_strike.bind(unit, target, blade, estimate)
	deed.can_still = _could_still_strike.bind(unit, target)
	_about_to(deed)
	return ""


func _pay_and_strike(unit: Combatant, target: Combatant, blade: int, estimate: HitChance.Estimate) -> void:
	_pay_for_strike(unit, blade)
	_strike(unit, target, blade, estimate)


func _pay_for_strike(unit: Combatant, blade: int) -> int:
	var cost := unit.strike_cost(blade)
	unit.actions -= cost
	unit.count_strike(blade)
	return cost


## Has [param unit] walk along [param tiles] and strike [param target] from the last of them,
## for the strike's price alone, with the skill for it ([method Combatant.can_charge]). It may
## go as far as one move takes it, and it is one: a turn's first, if it has made none. It is
## walked as any walk is, reactions and all, and struck at the odds the player was shown,
## which are those from where it means to end up.
##
## It may not get to strike: someone it does not see is in its way, or it is knocked off its
## path. Then it has only moved, and pays for that ([method _finish_walk]).
func _order_charge(unit: Combatant, target: Combatant, blade: int, chance: Variant, tiles: Array) -> String:
	if not unit.can_charge() or tiles.size() > unit.move_tiles():
		return "too far"
	var path: Array[Vector3i] = []
	var refused := _find_way(unit, tiles, path)
	if not refused.is_empty():
		return refused
	var line_of_sight := LineOfSight.new(board)
	if not line_of_sight.is_revealed(target, unit.side):
		return "out of sight"
	var charge := Charge.new()
	charge.target = target
	charge.blade = blade
	unit.pinned = board.tile_position(tiles.back())
	var reaches := _next_to(unit, target)
	charge.estimate = HitChance.for_strike(line_of_sight, unit, target, blade)
	unit.pinned = null
	if not reaches:
		return "out of reach"
	if not (chance is int) or charge.estimate.chance != chance:
		return "the odds have changed"
	charge.cost = _pay_for_strike(unit, blade)
	unit.moves += 1
	_set_off(unit, path, charge)
	return ""


## [param unit] strikes [param target] with the weapon at [param blade] of its [member Combatant.blades],
## at the odds in [param estimate]. [param more] goes in the message, as for a reaction
## ([param reaction]), and [param then], one of the battle's own methods, is called once it is over, and with it
## every strike back at it ([method _end_swing]), as this may be at [param answered]. That may be after this returns: it is held
## for as long as anyone it hits may raise a shield against it, or parry it ([method _hold]).
func _strike(
	unit: Combatant, target: Combatant, blade: int, estimate: HitChance.Estimate, more := {}, then := Callable(),
	reaction := false, answered: Swing = null
) -> void:
	_begin_attack()
	unit.drawn_blade = blade
	unit.attacked = true
	if _walk != null:
		_walk.attacks += 1
	var swing := _swing(unit, target, estimate)
	swing.more = more
	swing.then = then
	swing.reaction = reaction
	swing.answered = answered
	# What comes of it is not known until it has landed.
	var message := {
		"kind": "strike", "unit": unit.id, "blade": blade, "target": target.id, "hit": swing.hit,
		"critical": swing.critical, "damage": null, "cleaved": [], "shredded": 0, "pushed": null, "slammed": false,
		"parried": [], "chance": estimate.chance, "reaction": reaction, "stunned": false, "resented": 0,
	}
	message.merge(more)
	if not swing.blows.is_empty():
		message["raised"] = _raise_for_computer(swing.blows)
		if _hold(message, swing.blows, _land_held_swing.bind(swing), unit):
			return
		message.merge(_land_swing(swing), true)
	message["goes_on"] = not _next_riposte(swing).is_empty()
	_tell_all(message)
	_end_swing(swing)


## A strike of [param unit]'s at [param target] with the weapon it has drawn, rolled at
## [param estimate]: whether it hits, whether it is a critical one, how hard it is about to come down on
## each of those it reaches, and where it sends its target.
func _swing(unit: Combatant, target: Combatant, estimate: HitChance.Estimate) -> Swing:
	var hit := HitChance.roll(estimate.chance, _rng)
	var swing := Swing.new()
	swing.unit = unit
	swing.target = target
	swing.hit = hit
	var blade := unit.blade()
	if not hit:
		if blade.graze:
			swing.blows[target.id] = Blow.of_graze(unit, unit.drawn_blade, target)
		return swing
	swing.critical = HitChance.roll(estimate.critical, _rng)
	var striking := Striking.new(board)
	if blade.push:
		swing.pushed_to = striking.pushed_to(unit, target, board.occupied_tiles())
		swing.slammed = swing.pushed_to == null
	var blow := Blow.of_strike(unit, unit.drawn_blade, target, swing.slammed, swing.critical)
	swing.blows[target.id] = blow
	if blade.cleave:
		for other in striking.cleaved(unit, target):
			swing.blows[other.id] = blow.cleaving(unit, target, other)
	return swing


## [param swing], which was held, lands on everyone who has not parried it.
func _land_held_swing(held: Held, swing: Swing) -> void:
	swing.ripostes = held.parried
	for riposte in held.parried:
		swing.parried.append(riposte.unit.id)
		swing.blows.erase(riposte.unit.id)
	var landed := _land_swing(swing)
	landed["raised"] = held.raised
	landed["parried"] = swing.parried
	landed["goes_on"] = not _next_riposte(swing).is_empty()
	_tell_landed(landed)
	_end_swing(swing)


## [param swing] is over but for those who parried it, who strike back one after another, each
## a strike of its own with whatever that leads to; and then for what it was struck back at, or for what
## follows it. Every message says whether there is another strike still to come of the same one
## ([code]goes_on[/code]): until there is not, the order that led to it has not been played out.
func _end_swing(swing: Swing) -> void:
	var next := _next_riposte(swing)
	if not next.is_empty():
		var riposte: Riposte = next[0]
		var at: Swing = next[1]
		at.ripostes.erase(riposte)
		var deed := _deed(riposte.unit, "strike", at.unit, riposte.blade)
		deed.reaction = true
		deed.more = at.more
		deed.does = _strike.bind(
			riposte.unit, at.unit, riposte.blade, riposte.estimate, at.more, Callable(), true, at)
		deed.can_still = _could_still_strike.bind(riposte.unit, at.unit)
		deed.is_followed = _has_next_riposte.bind(at)
		deed.then = _end_swing.bind(at)
		_about_to(deed)
		return
	var first := swing
	while first.answered != null:
		first = first.answered
	if first.then.is_valid():
		first.then.call()


## The next strike back there will be once [param swing] has landed, of those who parried it or, once they are
## done, whatever it was struck back at itself, and the [Swing] it is at; or nothing. Not by, or at,
## anyone who has fallen by then, or been sent out of reach.
func _next_riposte(swing: Swing) -> Array:
	var at := swing
	while at != null:
		for riposte in at.ripostes:
			if riposte.unit.is_up() and at.unit.is_up() and _next_to(riposte.unit, at.unit):
				return [riposte, at]
		at = at.answered
	return []


func _has_next_riposte(swing: Swing) -> bool:
	return not _next_riposte(swing).is_empty()


## What [param swing] does as it lands, to tell: to the health of everyone it reaches, and the next turn of
## anyone it stuns, and then to the target of one that hit, if they did not parry it and are still there, their armor
## and where they stand. A graze does none of that, and earns nothing unless it downs somebody.
func _land_swing(swing: Swing) -> Dictionary:
	var target := swing.target
	# For the marks it holds against them now, not those this is about to give.
	var shreds := swing.unit.shred_on(target)
	var landed := {"cleaved": []}
	for id: int in swing.blows:
		var struck := board.combatant(id)
		var taken := _hit(swing.unit, struck, swing.blows[id], swing.reaction)
		if id == target.id:
			landed["damage"] = taken
		else:
			landed.cleaved.append([id, taken, _stun(swing, struck)])
	landed["resented"] = _give_grudges(swing.unit)
	_lay_down_walker()
	if not swing.hit or swing.parried.has(target.id):
		return landed
	_earn_for_hit(swing.unit, target)
	if not target.is_up():
		return landed
	landed["shredded"] = target.shred(shreds)
	landed["stunned"] = _stun(swing, target)
	landed["slammed"] = swing.slammed
	landed["pushed"] = swing.pushed_to
	if swing.pushed_to != null:
		_push(target, swing.pushed_to)
		if _stop_walk_short_of(target, swing.pushed_to):
			landed["walk_ends"] = _walk.path.size()
	return landed


## Stuns [param struck], whom [param swing] has just hit or cleaved through, if they still stand and it is a
## critical one or [method _rolls_stun] says so, of each of them apart. Returns whether it does.
func _stun(swing: Swing, struck: Combatant) -> bool:
	if not struck.is_up() or not (swing.critical or _rolls_stun(swing.unit)):
		return false
	struck.stunned = true
	return true


## Whether an attack of [param unit]'s that has hit somebody stuns them, by its skill for that: rolled once
## an attack for each of those it hits. Without the skill nothing is rolled.
func _rolls_stun(unit: Combatant) -> bool:
	return unit.stun_chance() > 0 and HitChance.roll(unit.stun_chance(), _rng)


## Knocks [param unit] off its tile and on to [param to] ([method Board.shove]): through any
## window on the way, on to any coins there, and out of whatever it was hunkered behind.
## Nobody reacts to it: it is not walking. If it was, that is as far as it gets.
func _push(unit: Combatant, to: Vector3i) -> void:
	if _walk != null and unit == _walk.unit:
		_walk.cut_short = true
		_walk.knocked_off = true
	var from := board.tile_at(unit.position)
	terrain.pass_through(from, Vector3i(to.x, from.y, to.z))
	unit.lose_footing()
	unit.position = board.tile_position(to)
	_take_coins(unit, to)


## [param unit] has been knocked on to [param tile]: if that is somewhere whoever is walking had yet to
## go, struck back at as they were by the walker themselves, they get as far as the tile before it, as
## with anyone else in their way ([method _find_way]). Returns whether it is.
func _stop_walk_short_of(unit: Combatant, tile: Vector3i) -> bool:
	if _walk == null or unit == _walk.unit:
		return false
	var at := _walk.path.find(tile, _walk.reached)
	if at < 0:
		return false
	# Nor on anybody lying there, if it has yet to come to them.
	var bodies := board.body_tiles(_walk.unit)
	while at > _walk.reached and bodies.has(_walk.path[at - 1]):
		at -= 1
	# Not cut down in place: what the players were told of the walk holds the same path.
	_walk.path = _walk.path.slice(0, at)
	_walk.cut_short = at == _walk.reached
	return true


func _order_throw(unit: Combatant, at: Variant) -> String:
	var grenade := unit.grenade
	if grenade == null or unit.actions < THROW_COST:
		return "no grenade"
	var from := board.tile_at(unit.position)
	if not (at is Vector3i) or not Throwing.is_in_range(from, at, unit.throw_range()) or not board.is_tile(at):
		return "out of reach"
	var throwing := Throwing.new(board)
	if not throwing.plan(from, at).is_clear():
		return "something is in the way"
	var deed := _deed(unit, "throw")
	deed.tile = at
	deed.does = _throw.bind(unit, from, at)
	# What it is thrown on to may be shot away, but nothing is ever put in its way.
	deed.can_still = board.is_tile.bind(at)
	_about_to(deed)
	return ""


## [param unit], standing on [param from], throws the grenade it has ready to the middle of [param at].
func _throw(unit: Combatant, from: Vector3i, at: Vector3i) -> void:
	_begin_attack()
	var grenade := unit.spend_grenade()
	var throwing := Throwing.new(board)
	var throw := throwing.plan(from, at)
	unit.actions -= THROW_COST
	unit.attacked = true
	_earn(unit, ITEM_EXPERIENCE)
	var worths := {}
	for caught in throwing.caught(throw.target, grenade.blast_size):
		worths[caught.id] = Blow.of_blast(grenade, unit)
	var raised := _raise_for_computer(worths)
	var message := {
		"kind": "throw", "unit": unit.id, "tile": at, "grenade": Combatant.path_of(grenade), "caught": [], "toll": null,
		"raised": raised, "resented": 0,
	}
	if _hold(message, worths, _go_off.bind(unit, throw, grenade, worths)):
		return
	message.merge(_blow_up(unit, throw, grenade, worths), true)
	_tell_all(message)


## The grenade of [param unit]'s that was held goes off.
func _go_off(held: Held, unit: Combatant, throw: Throwing.Throw, grenade: Grenade, worths: Dictionary) -> void:
	var landed := _blow_up(unit, throw, grenade, worths)
	landed["raised"] = held.raised
	_tell_landed(landed)


## What [param grenade] does going off at the end of [param throw], to everyone in
## [param worths], the [Blow] each is hit with by their id, and to the ground: what it took off
## each of them, and its toll, to tell.
func _blow_up(unit: Combatant, throw: Throwing.Throw, grenade: Grenade, worths: Dictionary) -> Dictionary:
	var landed := []
	for id: int in worths:
		landed.append([id, _hit(unit, board.combatant(id), worths[id])])
	var cells := Throwing.blast_cells(throw.target, grenade.blast_size)
	var toll := terrain.blast(throw.points, throw.end, cells, grenade.environment_damage)
	_drop_stranded()
	return {"caught": landed, "toll": toll.facts(), "resented": _give_grudges(unit)}


## Has [param unit] use a medkit of the one called [param lent_by] on the one called [param at], itself among them. Either
## may be down: it brings up whoever is, and those beside somebody downed may use what they carry.
func _order_medkit(unit: Combatant, at: Variant, lent_by: Variant) -> String:
	var target := _ally_of(unit, at)
	var from := _ally_of(unit, lent_by)
	if target == null or from == null or unit.actions < MEDKIT_COST:
		return "nobody to heal"
	var refused := _why_no_medkit(unit, target, from)
	if not refused.is_empty():
		return refused
	var deed := _deed(unit, "heal", target)
	deed.does = _treat.bind(unit, target, from)
	deed.can_still = _could_still_treat.bind(unit, target, from)
	_about_to(deed)
	return ""


## Why [param unit] cannot use a medkit of [param from]'s on [param target]; nothing if it can.
func _why_no_medkit(unit: Combatant, target: Combatant, from: Combatant) -> String:
	if not target.is_wounded() or from.is_dead():
		return "nobody to heal"
	var sight := LineOfSight.new(board)
	if not sight.can_treat(unit, target, from) or (from != unit and not _next_to(unit, from)):
		return "out of reach"
	# Its own first, before anyone else's, if that would do.
	if from.next_medkit(target) < 0 or (
			from != unit and unit.next_medkit(target) >= 0 and sight.can_treat(unit, target, unit)):
		return "no medkit"
	return ""


## [param unit] uses the next of [param from]'s medkits on [param target], who gets up if they were down.
func _treat(unit: Combatant, target: Combatant, from: Combatant) -> void:
	unit.actions -= MEDKIT_COST
	var kit := from.spend_medkit(target)
	var revived := target.is_down()
	var amount := from.heal_with(kit, target)
	var gained := _bring_up(target, amount) if revived else target.heal(amount)
	_earn(unit, ITEM_EXPERIENCE)
	_tell_all({
		"kind": "heal", "unit": unit.id, "target": target.id, "from": from.id, "kit": Combatant.path_of(kit),
		"gained": gained, "revived": revived,
	})


## Has [param unit] bring up somebody downed next to it, on its side, with nothing but its hands.
func _order_stabilize(unit: Combatant, at: Variant) -> String:
	var target := _ally_of(unit, at)
	if target == null or unit.actions < STABILIZE_COST or not _can_stabilize(unit, target):
		return "nobody to stabilize"
	var deed := _deed(unit, "stabilize", target)
	deed.does = _stabilize.bind(unit, target)
	deed.can_still = _can_stabilize.bind(unit, target)
	_about_to(deed)
	return ""


func _can_stabilize(unit: Combatant, target: Combatant) -> bool:
	return target.is_down() and _next_to(unit, target)


func _stabilize(unit: Combatant, target: Combatant) -> void:
	unit.actions -= STABILIZE_COST
	var gained := _bring_up(target, Combatant.STABILIZED_HEALTH)
	_tell_all({"kind": "stabilize", "unit": unit.id, "target": target.id, "gained": gained})


## [param unit], downed, is on its feet again with [param health], and returns that. The one way anybody ever is. One of the
## computer's still has what it can do this turn to come.
func _bring_up(unit: Combatant, health: int) -> int:
	var has := unit.get_up(health)
	if unit.side == turn and sides[unit.side].ai and not _waiting.has(unit):
		_waiting.append(unit)
	return has


## Has [param unit] mark an enemy it could shoot at, whether or not it has a round or the actions for
## that, for everyone on its side to hit the more easily until their next turn ([member Combatant.marks]).
func _order_mark(unit: Combatant, at: Variant) -> String:
	var target := _enemy_of(unit, at)
	if target == null or not unit.can_mark() or unit.actions < MARK_COST:
		return "nobody to mark"
	if not LineOfSight.new(board).could_shoot(unit, target):
		return "no line of sight, or out of range"
	if not target.would_gain_from(unit):
		return "marked already"
	unit.actions -= MARK_COST
	target.take_mark(unit.side, unit.mark_of_its())
	_tell_all({"kind": "mark", "unit": unit.id, "target": target.id})
	return ""


## Has [param unit] take aim: every shot of its is the likelier to hit until it moves
## ([member Combatant.aiming]).
func _order_aim(unit: Combatant) -> String:
	if not unit.can_aim() or unit.aiming or unit.actions < AIM_COST:
		return "nothing to do"
	unit.actions -= AIM_COST
	unit.aiming = true
	_tell_all({"kind": "aim", "unit": unit.id})
	return ""


func _order_reload(unit: Combatant, gun: Variant) -> String:
	if not _has_gun(unit, gun):
		return "no such gun"
	if not unit.can_reload(gun) or unit.actions < unit.reload_cost(gun):
		return "nothing to reload"
	unit.drawn = gun
	_reload(unit)
	return ""


## Holds its reactions for all the actions [param unit] has left, which must be enough to
## have taken the shot it holds, were it the first of a turn: a gun that takes a whole turn
## to fire is not to be had for one action by waiting. It is held with [param gun], which stays in its hands. It
## counts as the first shot of the turn, for a unit whose first costs less: that is not kept for after it.
func _order_overwatch(unit: Combatant, gun: Variant) -> String:
	if not _has_gun(unit, gun):
		return "no such gun"
	if unit.actions < unit.overwatch_cost(gun) or unit.reactions <= 0 or unit.overwatching:
		return "no reaction to hold"
	if not unit.can_fire(gun):
		return "nothing to fire"
	unit.actions = 0
	unit.drawn = gun
	unit.count_shot(gun)
	unit.overwatching = true
	_tell_all({"kind": "overwatch", "unit": unit.id, "gun": gun})
	return ""


func _order_hunker(unit: Combatant) -> String:
	if unit.actions < HUNKER_COST or unit.hunkered or unit.all_out:
		return "nothing to do"
	if not _has_somewhere_to_hunker(unit):
		return "no cover"
	unit.actions -= HUNKER_COST
	unit.hunkered = true
	_tell_all({"kind": "hunker", "unit": unit.id})
	return ""


func _has_somewhere_to_hunker(unit: Combatant) -> bool:
	return unit.can_hunker_anywhere() or not LineOfSight.new(board).cover_at(board.tile_at(unit.position)).is_empty()


## Has [param unit] throw everything into its attacks: its strikes do double for the rest of the turn, and nothing
## protects it until its next one ([member Combatant.all_out]).
func _order_all_out(unit: Combatant) -> String:
	if not unit.can_go_all_out() or unit.all_out or unit.actions < ALL_OUT_COST:
		return "nothing to do"
	unit.actions -= ALL_OUT_COST
	unit.go_all_out()
	_tell_all({"kind": "all_out", "unit": unit.id})
	return ""


## Has [param unit] hand an action of its own to somebody else on its side who has spent one, whom it can see and reach
## ([method Combatant.lend_reach]). They are never left with more than they have for a turn, and one on overwatch stays on
## it.
func _order_lend(unit: Combatant, at: Variant) -> String:
	var target := _unit_of(unit.side, at)
	if target == null or target == unit or not unit.can_lend() or unit.actions < LEND_COST or not target.wants_action():
		return "nobody to lend a hand"
	if not LineOfSight.new(board).makes_out(unit, target, unit.lend_reach()):
		return "out of reach"
	unit.actions -= LEND_COST
	target.actions += 1
	# Theirs once it is seen to be handed to them, as what a kill gives back is.
	_regained[target.id] = Vector2i(1, 0)
	_tell_all({"kind": "lend", "unit": unit.id, "target": target.id})
	return ""


## Has [param unit] inspire everyone else on its side whom it can see and reach, once a turn: they have what that gives until
## their side's next turn starts, wherever they go ([member Combatant.inspired]).
func _order_inspire(unit: Combatant) -> String:
	if not unit.can_inspire() or unit.has_inspired or unit.actions < INSPIRE_COST:
		return "nothing to do"
	var near := LineOfSight.new(board).allies_within(unit, unit.inspire_reach())
	if near.is_empty():
		return "nobody to inspire"
	unit.actions -= INSPIRE_COST
	unit.has_inspired = true
	var reached := []
	for ally in near:
		reached.append([ally.id, ally.be_inspired(unit.inspiration())])
	_tell_all({"kind": "inspire", "unit": unit.id, "reached": reached})
	return ""


## Has [param unit] take up the Devotion called [param to], one it has learned, for the rest of the battle: once, and for
## nothing.
func _order_devote(unit: Combatant, to: Variant) -> String:
	if not unit.can_devote() or not (to is StringName or to is String) or not unit.devotions().has(StringName(to)):
		return "no such Devotion"
	unit.devotion = StringName(to)
	_tell_all({"kind": "devote", "unit": unit.id, "to": unit.devotion})
	return ""


## Has [param unit] give an enemy it can see and reach a Grudge Mark, for its whole side to hold against them until the
## battle ends ([member Combatant.grudges]).
func _order_debt(unit: Combatant, at: Variant) -> String:
	var target := _enemy_of(unit, at)
	if target == null or not unit.can_name_debts() or unit.actions < DEBT_COST:
		return "nobody to name"
	if not LineOfSight.new(board).makes_out(unit, target, unit.debt_reach()):
		return "out of reach"
	unit.actions -= DEBT_COST
	target.be_resented(unit.side)
	_tell_all({"kind": "debt", "unit": unit.id, "target": target.id})
	return ""


## Hunkers down everyone whose turn is ending who does so by themselves ([method Combatant.digs_in]), for nothing, and
## returns their ids.
func _dig_in() -> Array[int]:
	var dug: Array[int] = []
	for unit in board.combatants:
		if (
			unit.side == turn and unit.is_up() and not unit.hunkered and unit.digs_in()
			and _has_somewhere_to_hunker(unit)
		):
			unit.hunkered = true
			dug.append(unit.id)
	return dug


## Whether [param which] is the place of one of the guns [param unit] carries
## ([member Combatant.guns]).
func _has_gun(unit: Combatant, which: Variant) -> bool:
	return which is int and which >= 0 and which < unit.guns.size() and unit.guns[which].has_tag(Item.GUN)


## Whether [param which] is the place of one of the melee weapons [param unit] carries
## ([member Combatant.blades]).
func _has_blade(unit: Combatant, which: Variant) -> bool:
	return which is int and which >= 0 and which < unit.blades.size()


## The unit of [param side]'s called [param id], if it is up, or null.
func _unit_of(side: int, id: Variant) -> Combatant:
	var unit := board.combatant(id) if id is int else null
	return unit if unit != null and unit.is_up() and unit.side == side else null


## The one on [param unit]'s side called [param id], itself among them, up or down; or null.
func _ally_of(unit: Combatant, id: Variant) -> Combatant:
	var other := board.combatant(id) if id is int else null
	return other if other != null and other.side == unit.side else null


## The enemy of [param unit]'s called [param id], if it is up, or null: nobody who is down can be attacked.
func _enemy_of(unit: Combatant, id: Variant) -> Combatant:
	var other := board.combatant(id) if id is int else null
	return other if other != null and other.is_up() and other.side != unit.side else null


func _next_to(unit: Combatant, other: Combatant) -> bool:
	return Tactics.is_next_to(board.tile_at(unit.position), board.tile_at(other.position))


# --- What units do ---------------------------------------------------------


## [param unit] is about to take [param shot], on its own turn, for what one costs it; or, [param unleashed], the first
## of all those in the magazine, for what those do. [param assists] are those who have been asked to shoot after it.
func _shoot(
	unit: Combatant, shot: LineOfSight.Shot, estimate: HitChance.Estimate, unleashed := false, assists: Array[Assist] = []
) -> void:
	var deed := _deed(unit, "shot", shot.target, shot.gun)
	deed.does = (
		_pay_and_unleash.bind(unit, shot, estimate) if unleashed
		else _pay_and_fire.bind(unit, shot, estimate, assists))
	deed.can_still = _could_still_fire.bind(unit, shot)
	_about_to(deed)


func _pay_and_fire(
	unit: Combatant, shot: LineOfSight.Shot, estimate: HitChance.Estimate, assists: Array[Assist]
) -> void:
	unit.actions -= unit.shoot_cost(shot.gun)
	unit.count_shot(shot.gun)
	if assists.is_empty():
		_fire(unit, shot, estimate, {})
		return
	_fire(
		unit, shot, estimate, {}, _go_on_assisting.bind(unit, shot.target, assists), false,
		_has_next_assist.bind(shot.target, assists))


## The next of [param assists], who were asked to shoot at [param target] as [param asker] did, is about to. Each spends the
## reaction it takes, and a round, whatever has become of the target by now (the user's): once it is down they fire at where
## it stood. But one who cannot any more, the ground having gone from under one of them, does not, and spends nothing.
func _go_on_assisting(asker: Combatant, target: Combatant, assists: Array[Assist]) -> void:
	while not assists.is_empty():
		var assist: Assist = assists.pop_front()
		var shot: Variant = _shot_of_assist(assist, target)
		if shot == null:
			continue
		var ally := assist.unit
		if asker.asks_for_nothing():
			ally.react_for_nothing()
		else:
			ally.spend_reaction()
		var deed := _deed(ally, "shot", target if target.is_up() else null, (shot as LineOfSight.Shot).gun)
		deed.reaction = not asker.asks_for_nothing()
		deed.more = {"assists": asker.id}
		deed.is_followed = _has_next_assist.bind(target, assists)
		deed.then = _go_on_assisting.bind(asker, target, assists)
		deed.does = _fire_reaction.bind(
			ally, shot, assist.estimate, deed.more, deed.then, asker.assist_damage(), deed.is_followed)
		deed.can_still = _could_still_assist.bind(ally, shot)
		_about_to(deed)
		return


## Whether any of [param assists] is still to come.
func _has_next_assist(target: Combatant, assists: Array[Assist]) -> bool:
	return assists.any(func(assist: Assist) -> bool: return _shot_of_assist(assist, target) != null)


## The shot [param assist] comes to by now: from where the two of them stand, or, once [param target] is down, the one that
## was asked for. Null if there is none any more.
func _shot_of_assist(assist: Assist, target: Combatant) -> Variant:
	var ally := assist.unit
	if not ally.is_up() or not ally.can_fire():
		return null
	if target.is_up():
		return LineOfSight.new(board).find_shot(ally, target)
	return assist.shot if ally.position.is_equal_approx(assist.at) and board.is_tile(assist.shot.from) else null


func _could_still_assist(ally: Combatant, shot: LineOfSight.Shot) -> bool:
	if shot.target.is_up():
		return _could_still_fire(ally, shot)
	return ally.can_fire(shot.gun) and board.is_tile(shot.from)


func _pay_and_unleash(unit: Combatant, shot: LineOfSight.Shot, estimate: HitChance.Estimate) -> void:
	unit.actions -= UNLEASH_COST
	unit.unleashed = true
	_unleash(unit, shot, estimate)


## [param unit] fires [param shot], one of those that empty its magazine, which cost it nothing by themselves, and goes on
## to the next once it is over. Each is an attack of its own (the user's): it is rolled, may stun, is met with a shield and
## earns by itself, and may be fired before ([method _about_to]). But all of them are at the odds in [param estimate], those
## the player saw as they ordered it, as the rounds of a burst are, whatever the first have done to the ground.
func _unleash(unit: Combatant, shot: LineOfSight.Shot, estimate: HitChance.Estimate) -> void:
	unit.count_shot(shot.gun)
	_fire(
		unit, shot, estimate, {"unleashed": true}, _go_on_unleashing.bind(unit, shot.target, shot.gun, estimate))


## [param unit] is about to fire the next shot in its magazine at [param target], if there is one.
func _go_on_unleashing(unit: Combatant, target: Combatant, gun: int, estimate: HitChance.Estimate) -> void:
	var next: Variant = _next_unleashed(unit, target, gun)
	if next == null:
		return
	var shot := next as LineOfSight.Shot
	var deed := _deed(unit, "shot", target, gun)
	deed.does = _unleash.bind(unit, shot, estimate)
	deed.can_still = _could_still_fire.bind(unit, shot)
	_about_to(deed)


## The shot [param unit] would go on with, from where the two of them stand by now: none with the magazine empty, or nobody
## to be seen there any more, the ground having gone from under one of them, which leaves it the rounds it has.
func _next_unleashed(unit: Combatant, target: Combatant, gun: int) -> Variant:
	if not unit.is_up() or not target.is_up() or not unit.can_fire(gun):
		return null
	return LineOfSight.new(board).find_shot(unit, target, true, gun)


## [param unit] takes an overwatch shot, for which it has spent a reaction, at somebody who may slip it, with
## [param more] in the message and [param then] to follow it, as [method _fire] has them. Whoever is near adds to what it does
## ([constant Abilities.CROSSFIRE]), and so, if it was asked for, does whoever asked: [param from_asker].
func _fire_reaction(
	unit: Combatant, shot: LineOfSight.Shot, estimate: HitChance.Estimate, more: Dictionary, then: Callable,
	from_asker := 0, is_followed := Callable()
) -> void:
	if shot.target.is_up() and shot.target.slips_overwatch():
		# Only the first of a turn is sure to miss.
		shot.target.slipped = true
		more["slipped"] = true
	_fire(
		unit, shot, estimate, more, then, true, is_followed,
		LineOfSight.new(board).help_near(unit, Abilities.CROSSFIRE) + from_asker)


## [param unit] fires the gun [param shot] was found with, every round that does to a
## shot, one after another and all of them at the odds in [param estimate]: for each the roll, where it goes, whom it hurts
## and what it breaks, on the ground and at the health those before it have left. Once the
## target is down the rest still go off, past where it stood, with nothing to roll for.
## It all counts as one shot, of the magazine and of what it earns. Whoever is left
## standing on nothing drops only once the last has landed. [param more] goes in the
## message, as for a reaction ([param reaction]), and [param then], one of the battle's own methods, is called
## once it is over, another, [param is_followed], saying whether that has anything still to come. That may be after this
## returns: the first round to hit is held for as
## long as its target may raise a shield against it ([method _hold]). [param from_others] is what others add to its damage.
func _fire(
	unit: Combatant, shot: LineOfSight.Shot, estimate: HitChance.Estimate, more: Dictionary, then := Callable(),
	reaction := false, is_followed := Callable(), from_others := 0
) -> void:
	_begin_attack()
	if shot.stepped_out:
		terrain.pass_through(board.tile_at(unit.position), shot.from)
		_take_coins(unit, shot.from)
	unit.drawn = shot.gun
	if unit.has_magazine():
		unit.rounds -= 1
	if not unit.can_fire():
		# On overwatch, it has nothing more to hold its reactions for.
		unit.overwatching = false
	var volley := Volley.new()
	# The odds it is fired at have it marked already ([method HitChance.for_shot]).
	volley.marked = unit.marks_by_shooting() and shot.target.is_up() and shot.target.would_gain_from(unit)
	if volley.marked:
		shot.target.take_mark(unit.side, unit.mark_of_its())
	unit.has_shot = true
	unit.attacked = true
	volley.unit = unit
	volley.shot = shot
	volley.estimate = estimate
	volley.ballistics = Ballistics.new(board, _rng)
	volley.more = more
	volley.then = then
	volley.reaction = reaction
	volley.unleashed = more.has("unleashed")
	volley.is_followed = is_followed
	volley.from_others = from_others
	if _walk != null:
		_walk.attacks += 1
	_fire_rounds(volley)


## Fires what is left of [param volley], up to a hit that is held.
func _fire_rounds(volley: Volley) -> void:
	var target := volley.shot.target
	while volley.fired < volley.estimate.odds.size():
		var hit := target.is_up() and HitChance.roll(volley.estimate.odds[volley.fired], _rng)
		var path := volley.ballistics.path_for(volley.unit, volley.shot, hit)
		volley.fired += 1
		var blow: Blow = null
		if hit:
			blow = Blow.of_shot(
				volley.unit, volley.shot, HitChance.roll(volley.estimate.critical, _rng), volley.from_others,
				volley.fired > 1)
		if hit and not volley.asked:
			volley.asked = true
			var worths := {target.id: blow}
			volley.raised = _raise_for_computer(worths)
			var message := _shot_facts(volley)
			message["rounds"] = volley.rounds + [
				{"hit": true, "critical": blow.critical, "damage": 0, "path": path.facts(), "held": true}]
			if _hold(message, worths, _land_held_round.bind(volley, path, blow)):
				volley.held = true
				volley.rounds = []
				return
		_land_round(volley, path, blow)
	if volley.unleashed and not target.is_up():
		_empty_magazine(volley)
	_end_shot(volley)


## The rest of the magazine that [param volley] is of goes after its target, who is down, past where they stood: with nobody
## there to shoot at, nobody is asked about it either, and it is all one with the shot that did it (the user's: it is emptied
## all the same).
func _empty_magazine(volley: Volley) -> void:
	while volley.unit.can_fire():
		volley.unit.rounds -= 1
		volley.unit.count_shot(volley.shot.gun)
		volley.shots += 1
		for each in volley.estimate.odds.size():
			_land_round(volley, volley.ballistics.path_for(volley.unit, volley.shot, false), null)


## The round [param volley] was held at lands, and the rest of it is fired.
func _land_held_round(held: Held, volley: Volley, path: Ballistics.Path, blow: Blow) -> void:
	volley.raised = held.raised
	_land_round(volley, path, blow)
	_fire_rounds(volley)


## A round of [param volley]'s gets to the end of [param path], and hits with [param blow],
## or misses if that is null.
func _land_round(volley: Volley, path: Ballistics.Path, blow: Blow) -> void:
	var hit := blow != null
	var damage := _hit(volley.unit, volley.shot.target, blow, volley.reaction) if hit else 0
	var toll := terrain.shoot(path, volley.unit.weapon.environment_damage)
	volley.landed = volley.landed or hit
	volley.rounds.append({
		"hit": hit, "critical": hit and blow.critical, "damage": damage, "path": path.facts(), "toll": toll.facts(),
	})


## [param volley] is over: what it earns, whoever drops, and telling everyone of it, or of
## the rest of it.
func _end_shot(volley: Volley) -> void:
	var target := volley.shot.target
	if volley.landed:
		_earn_for_hit(volley.unit, target)
	if volley.landed and target.is_up():
		volley.stunned = _rolls_stun(volley.unit)
		target.stunned = target.stunned or volley.stunned
	_drop_stranded()
	volley.resented = _give_grudges(volley.unit)
	var again := _shot_again(volley)
	if volley.unleashed:
		volley.more["goes_on"] = _next_unleashed(volley.unit, target, volley.shot.gun) != null
	elif again != null or (volley.is_followed.is_valid() and volley.is_followed.call()):
		volley.more["goes_on"] = true
	if volley.held:
		var landed := {
			"rounds": volley.rounds, "raised": volley.raised, "stunned": volley.stunned, "shots": volley.shots,
			"resented": volley.resented,
		}
		if volley.more.has("goes_on"):
			landed["goes_on"] = volley.more.goes_on
		_tell_landed(landed)
	else:
		_tell_all(_shot_facts(volley))
	if again != null:
		_ask_again(again)
	elif volley.then.is_valid():
		volley.then.call()


func _shot_facts(volley: Volley) -> Dictionary:
	var message := {
		"kind": "shot", "unit": volley.unit.id, "shot": volley.shot.facts(), "rounds": volley.rounds,
		"odds": volley.estimate.odds, "raised": volley.raised, "marked": volley.marked, "stunned": volley.stunned,
		"shots": volley.shots, "resented": volley.resented,
	}
	message.merge(volley.more)
	return message


func _reload(unit: Combatant) -> void:
	unit.actions -= unit.reload_cost()
	unit.rounds = unit.magazine_size()
	_tell_all({"kind": "reload", "unit": unit.id, "gun": unit.drawn})


## Every hit, whoever's and whatever with, as it lands: how much damage it does is rolled
## here, for [param target] alone, and not before, so that nobody asked to raise a shield
## against it can be told. Returns what it was worth, armor and defense off, which may be more
## than they had left to lose. [param reaction] says it was made as one: downing an enemy on
## [param from]'s own turn with one that was not may give them a move ([constant Abilities.HIT_AND_RUN]) and an action, and
## with one that was the reaction back, whoever's turn it is ([constant Abilities.CLEAN_KILL]).
func _hit(from: Combatant, target: Combatant, blow: Blow, reaction := false) -> int:
	var before := target.health
	var taken := target.take_damage(blow.rolled(_rng))
	var lost := before - target.health
	if target.side != from.side:
		_slights[target.id] = maxi(_slights.get(target.id, 0), target.marks_for_hit(blow.critical))
	_tally(target).damage_taken += lost
	if target.side != from.side:
		_tally(from).damage_dealt += lost
	if not target.is_up():
		_bring_down(target, from, reaction)
	return taken


## [param target] has no health left, [param from] having seen to that: it goes down, or dies if that is once too often
## ([method Combatant.go_down]). To an enemy that is a kill, whichever it is. The skills for one work every time, but it
## counts, and earns experience and gold, only the first time in the battle [param target] is downed by one: somebody
## brought up over and over is not to be made a living of.
func _bring_down(target: Combatant, from: Combatant, reaction: bool) -> void:
	_someone_fell = true
	target.go_down()
	# Nothing anybody has just given it is any use to it now.
	_regained.erase(target.id)
	if target.is_dead():
		_note_death(target)
	if target.side == from.side:
		return
	if not _paid_for.has(target.id):
		_paid_for[target.id] = true
		_just_paid[target.id] = true
		_tally(from).kills += 1
		_earn(from, KILL_EXPERIENCE)
		_loot(from)
	_reward_kill(from, reaction)


## [param unit] is dead, and whatever it carried goes back to its roster.
func _note_death(unit: Combatant) -> void:
	_tally(unit).killed = true
	_tally(unit).left_gear = unit.who != null and not unit.equipment.is_empty()


## Pays [param unit] for having hit [param target], unless the attack has just earned it what downing them does.
func _earn_for_hit(unit: Combatant, target: Combatant) -> void:
	if not _just_paid.has(target.id):
		_earn(unit, HIT_EXPERIENCE)


## Pays [param unit]'s side, if a player's, what a kill of its earns them ([method Combatant.kill_gold]): there and then,
## and theirs whatever comes of the battle, as a coin is.
func _loot(unit: Combatant) -> void:
	var gold := unit.kill_gold()
	if gold <= 0 or sides[unit.side].ai:
		return
	sides[unit.side].purse += gold
	sides[unit.side].report.kill_gold += gold
	_looted[unit.id] = _looted.get(unit.id, 0) + gold


## An attack is about to be made: what counts once an attack for those it hurts may count again
## ([method Combatant.attack_over]). Nothing else is ever made in the middle of one.
func _begin_attack() -> void:
	_slights.clear()
	_just_paid.clear()
	for unit in board.combatants:
		unit.attack_over()


## [param unit]'s attack is over, and everyone it hit who holds that against it gives it their Grudge Marks: once an attack
## for each of them, however many rounds of it hit, and more for a critical one ([method Combatant.marks_for_hit]). Returns
## how many.
func _give_grudges(unit: Combatant) -> int:
	var given := 0
	for id: int in _slights:
		# The fallen hold theirs too.
		for each in board.combatants:
			if each.id == id:
				unit.be_resented(each.side, _slights[id])
				given += _slights[id]
	_slights.clear()
	return given


## What downing somebody gives [param unit] there and then, by its skills, whether it was done as a reaction or not. Nothing,
## if it has gone down itself by the same blast.
func _reward_kill(unit: Combatant, reaction: bool) -> void:
	if not unit.is_up():
		return
	var clean := unit.ability_level(Abilities.CLEAN_KILL)
	var had := Vector2i(unit.actions, unit.reactions)
	if reaction:
		if clean > 1:
			unit.regain_reaction()
	elif unit.side == turn:
		if unit.ability_level(Abilities.HIT_AND_RUN) > 0:
			unit.free_moves += 1
		if clean > 0:
			unit.actions += 1
	var more := Vector2i(unit.actions, unit.reactions) - had
	if more != Vector2i.ZERO:
		_regained[unit.id] = _regained.get(unit.id, Vector2i.ZERO) + more


# --- Shooting again --------------------------------------------------------


## The shot whoever fired [param volley] may take at the same target there and then, or null: they missed, every round of it,
## and have the skill, a reaction and a round for another ([method Combatant.can_shoot_again]). Never in the middle of
## emptying a magazine. It is worked out afresh, as the ground may not be what it was, and at full odds, being no overwatch
## shot.
func _shot_again(volley: Volley) -> Again:
	var unit := volley.unit
	var target := volley.shot.target
	if volley.landed or volley.unleashed or _given_up or not unit.can_shoot_again(target):
		return null
	if sides[unit.side].ai or sides[unit.side].away:
		return null
	var sight := LineOfSight.new(board)
	var pinned: Variant = target.pinned
	if not _leans(target):
		# Shot at on the tile it was: on its way to the next, but held there.
		target.pinned = board.tile_position(volley.shot.target_tile)
	var shot: Variant = sight.find_shot(unit, target, _leans(target))
	var again := Again.new()
	if shot != null:
		again.shot = shot
		again.estimate = HitChance.for_shot(sight, unit, shot)
	target.pinned = pinned
	if shot == null:
		return null
	again.unit = unit
	again.then = volley.then
	again.is_followed = volley.is_followed
	for key: String in ["along", "assists", "interrupts"]:
		if volley.more.has(key):
			again.more[key] = volley.more[key]
	if again.more.has("interrupts"):
		again.more["goes_on"] = true
	return again


## Asks the player of whoever [param again] is whether they take it.
func _ask_again(again: Again) -> void:
	_again = again
	again.limit = reaction_seconds + SHOT_GRACE
	again.message = {
		"kind": "again", "unit": again.unit.id, "target": again.shot.target.id, "shot": again.shot.facts(),
		"odds": again.estimate.odds, "goes_on": true,
	}
	again.message.merge(again.more)
	_tell_all(again.message)
	again.asked = sides[again.unit.side].seq


## A player's word on it: they shoot again, or let it be.
func _answer_again(side: int, what: Dictionary) -> String:
	if (
		_again == null or side != _again.unit.side or not (what.get("asked") is int) or what.asked != _again.asked
	):
		return "nothing to shoot again at"
	if what.kind == "choosing":
		for other in sides.size():
			if other != side and not sides[other].ai and not sides[other].away:
				told.emit(other, {"kind": "choosing", "window": ["again", sides[other].seq]})
		return ""
	if what.kind == "again":
		if not (what.get("odds") is PackedInt32Array) or what.odds != _again.estimate.odds:
			return "the odds have changed"
		_shoot_again()
	else:
		_let_it_be()
	_after_action()
	return ""


func _shoot_again() -> void:
	var again := _again
	_again = null
	var unit := again.unit
	unit.spend_reaction()
	var deed := _deed(unit, "shot", again.shot.target, again.shot.gun)
	deed.reaction = true
	deed.more = again.more.merged({"again": true})
	deed.then = again.then
	deed.is_followed = again.is_followed
	deed.does = _fire.bind(unit, again.shot, again.estimate, deed.more, again.then, true, again.is_followed)
	deed.can_still = _could_still_fire.bind(unit, again.shot)
	_about_to(deed)


## They do not, and what led to the shot that missed goes on.
func _let_it_be() -> void:
	var again := _again
	_again = null
	var message := {
		"kind": "undone", "deed": "again", "unit": again.unit.id,
		"goes_on": again.is_followed.is_valid() and again.is_followed.call(),
	}
	message.merge(again.more, true)
	_tell_all(message)
	if again.then.is_valid():
		again.then.call()


## Lets it be once their player has had all the time it could take them to say, counted from when they had seen everything
## before it.
func _wait_for_answer(delta: float) -> void:
	if not hurried:
		return
	for seq: int in sides[_again.unit.side].unplayed:
		if seq < _again.asked:
			return
	_again.waited += delta
	if _again.waited >= _again.limit:
		_let_it_be()
		_after_action()


# --- Firing first ----------------------------------------------------------


## What [param unit] is about to do, by the [param kind] of message that will tell of it, to [param target] if to
## anyone, with the gun or the melee weapon at [param arm] of its own.
func _deed(unit: Combatant, kind: String, target: Combatant = null, arm := 0) -> Deed:
	var deed := Deed.new()
	deed.unit = unit
	deed.kind = kind
	deed.target = target
	deed.arm = arm
	return deed


## [param deed] is done, but for anyone who may shoot at whoever is about to do it first. That may be after this
## returns: it waits for as long as anybody may.
func _about_to(deed: Deed) -> void:
	deed.from = deed.unit.position
	if deed.target != null:
		deed.at = deed.target.position
	_deeds.append(deed)
	_ask_who_fires_first(deed)


## Whether anything stops whatever comes next: a walk, an attack held as it lands, something about to be done, or somebody
## asked whether they shoot again.
func _is_waiting() -> bool:
	return _walk != null or _held != null or _again != null or not _deeds.is_empty()


## Asks the players of all who may shoot at whoever is about to do [param deed] whether they do. With nobody who
## may, or nobody any more, it is done; and it is called off if it cannot be now, those who have fired first having seen to
## that.
func _ask_who_fires_first(deed: Deed) -> void:
	if _deeds.is_empty() or _deeds.back() != deed:
		# Dropped meanwhile, the battle having been given up.
		return
	if not _can_still_do(deed):
		_call_off(deed)
		return
	deed.watch = _who_may_fire_first(deed)
	if deed.watch.is_empty():
		_go_ahead(deed)
		return
	deed.message = {
		"kind": "about", "deed": deed.kind, "unit": deed.unit.id, "target": deed.target.id if deed.target != null else 0,
		"tile": deed.tile, "arm": deed.arm, "watch": deed.watch, "goes_on": true,
	}
	deed.message.merge(deed.more)
	deed.waited = 0.0
	deed.limit = reaction_seconds + SHOT_GRACE
	_tell_all(deed.message)
	for id in deed.watch:
		var side := board.combatant(id).side
		deed.deciding[side] = sides[side].seq


## The ids of all who may shoot at whoever is about to do [param deed]: enemies on overwatch with the skill for one
## of its kind and a shot at them, but for whoever is in the middle of something themselves.
func _who_may_fire_first(deed: Deed) -> Array[int]:
	var may: Array[int] = []
	if _given_up:
		return may
	var line_of_sight := LineOfSight.new(board)
	for unit in board.combatants:
		if (
			unit.side != deed.unit.side and not sides[unit.side].ai and not sides[unit.side].away
			and unit.is_up() and unit.overwatching and unit.reactions > 0 and unit.can_fire()
			and unit.reacts_to(deed.kind) and not _is_busy(unit)
			and line_of_sight.find_shot(unit, deed.unit, _leans(deed.unit)) != null
		):
			may.append(unit.id)
	return may


## Whether [param unit] is on its way somewhere, or about to do something.
func _is_busy(unit: Combatant) -> bool:
	return (_walk != null and _walk.unit == unit) or _deeds.any(func(deed: Deed) -> bool: return deed.unit == unit)


## Whether [param unit] may be seen leaning out of its cover: not on its way somewhere.
func _leans(unit: Combatant) -> bool:
	return _walk == null or _walk.unit != unit


func _can_still_do(deed: Deed) -> bool:
	return (
		deed.unit.is_up() and deed.unit.position.is_equal_approx(deed.from)
		and (deed.target == null or (_is_still_there(deed) and deed.target.position.is_equal_approx(deed.at)))
		and deed.can_still.call()
	)


## Whether whoever [param deed] is to be done to can still have it done: attacked only while up, and helped until dead.
func _is_still_there(deed: Deed) -> bool:
	return not deed.target.is_dead() if deed.kind in ["heal", "stabilize"] else deed.target.is_up()


## Whether [param unit] can take [param shot] still, that it could before the ground round it was shot at. Nothing that
## goes from there ever stands in its way; but what it was to step out on to may be gone, and in the
## fog of war whoever had its target in sight.
func _could_still_fire(unit: Combatant, shot: LineOfSight.Shot) -> bool:
	if not unit.can_fire(shot.gun) or not board.is_tile(shot.from):
		return false
	var target := shot.target
	var pinned: Variant = target.pinned
	target.pinned = board.tile_position(shot.target_tile)
	var known := LineOfSight.new(board).is_revealed(target, unit.side, _leans(target))
	target.pinned = pinned
	return known


func _could_still_strike(unit: Combatant, target: Combatant) -> bool:
	return _next_to(unit, target) and LineOfSight.new(board).is_revealed(target, unit.side)


func _could_still_treat(unit: Combatant, target: Combatant, from: Combatant) -> bool:
	return _why_no_medkit(unit, target, from).is_empty()


## Nobody shoots before [param deed], or nobody any more: it is done.
func _go_ahead(deed: Deed) -> void:
	deed.deciding.clear()
	_deeds.pop_back()
	deed.does.call()


## [param deed] cannot be done any more, and never is: it costs nothing, and what led to it goes on without it.
func _call_off(deed: Deed) -> void:
	deed.deciding.clear()
	_deeds.pop_back()
	if deed.reaction:
		deed.unit.regain_reaction()
	if deed.takes_back.is_valid():
		deed.takes_back.call()
	var message := {
		"kind": "undone", "deed": deed.kind, "unit": deed.unit.id,
		"goes_on": deed.is_followed.is_valid() and deed.is_followed.call(),
	}
	message.merge(deed.more, true)
	_tell_all(message)
	if deed.then.is_valid():
		deed.then.call()


## A player's word on something about to be done: one of theirs shoots at whoever is about to do it first, or nobody
## does.
func _answer_deed(side: int, what: Dictionary) -> String:
	var deed: Deed = _deeds.back() if not _deeds.is_empty() else null
	if deed == null or not (what.get("about") is int) or deed.deciding.get(side, -1) != what.about:
		return "nothing to fire before"
	if what.kind == "choosing":
		for other in sides.size():
			if other != side and not sides[other].ai and not sides[other].away:
				told.emit(other, {"kind": "choosing", "window": ["about", sides[other].seq]})
		return ""
	if what.kind == "pass":
		_go_ahead(deed)
		_after_action()
		return ""
	var unit := _unit_of(side, what.get("unit"))
	if unit == null or not deed.watch.has(unit.id):
		return "no reaction"
	var line_of_sight := LineOfSight.new(board)
	var shot: Variant = line_of_sight.find_shot(unit, deed.unit, _leans(deed.unit))
	if shot == null:
		return "no line of sight"
	var estimate := HitChance.for_shot(line_of_sight, unit, shot, true)
	if not (what.get("odds") is PackedInt32Array) or estimate.odds != what.odds:
		return "the odds have changed"
	deed.deciding.clear()
	_fire_first(unit, shot, estimate, deed)
	_after_action()
	return ""


## [param unit] takes [param shot] at whoever is about to do [param deed], for a reaction, once nobody wants to fire
## before that either; and then it is asked again who else does.
func _fire_first(unit: Combatant, shot: LineOfSight.Shot, estimate: HitChance.Estimate, deed: Deed) -> void:
	unit.spend_reaction()
	var first := _deed(unit, "shot", deed.unit, shot.gun)
	first.reaction = true
	first.more = {"interrupts": true, "goes_on": true}
	if deed.more.has("along"):
		first.more["along"] = deed.more.along
	first.then = _ask_who_fires_first.bind(deed)
	first.does = _fire_reaction.bind(unit, shot, estimate, first.more, first.then)
	first.can_still = _could_still_fire.bind(unit, shot)
	_about_to(first)


## Does what is about to be done once those who may fire before it have had all the time it could take them to
## say, counted from when they had seen everything before it.
func _wait_for_word(delta: float) -> void:
	var deed: Deed = _deeds.back()
	if not hurried:
		return
	for side: int in deed.deciding:
		for seq: int in sides[side].unplayed:
			if seq < deed.deciding[side]:
				return
	deed.waited += delta
	if deed.waited >= deed.limit:
		_go_ahead(deed)
		_after_action()


# --- Raising a shield, and parrying ----------------------------------------


## Whether [param unit] may raise its shield against [param blow]: it can, and may live
## through the hit behind it, with the least damage it can do, or there would be no point.
func _may_raise(unit: Combatant, blow: Blow) -> bool:
	return unit.can_raise_shield() and unit.damage_range_behind_shield(blow).x < unit.health


## Has every unit of the computer's in [param worths], the [Blow] each is about to be hit
## with by its id, raise its shield if that may take anything off the hit, and returns their ids. It
## has nothing to think over, so nothing waits for it.
func _raise_for_computer(worths: Dictionary) -> Array:
	var raised := []
	for id: int in worths:
		var unit := board.combatant(id)
		if (
			sides[unit.side].ai and _may_raise(unit, worths[id])
			and unit.damage_range_behind_shield(worths[id]).y < unit.damage_range(worths[id]).y
		):
			unit.raise_shield()
			raised.append(id)
	return raised


## Stops the attack [param message] tells of there, if a player may raise a shield against
## it for anyone in [param worths], the [Blow] each is about to be hit with by its id, or have them
## parry it, if it is a melee one of [param striker]'s: everyone is
## told of it as far as it has got, and who may do which, and [param then], which lands it, is called
## once all of those have been answered for, with what became of that ([Held]). Returns
## whether it stopped.
func _hold(message: Dictionary, worths: Dictionary, then: Callable, striker: Combatant = null) -> bool:
	var may := {}
	var may_parry := {}
	for id: int in worths:
		var unit := board.combatant(id)
		if sides[unit.side].ai or sides[unit.side].away:
			continue
		var raises := _may_raise(unit, worths[id])
		var parries := striker != null and unit.can_parry() and _next_to(unit, striker)
		if parries:
			may_parry[id] = true
		if raises or parries:
			may[id] = worths[id].facts()
			may[id]["raise"] = raises
			may[id]["parry"] = parries
	if may.is_empty():
		return false
	_held = Held.new()
	_held.from = striker
	_held.may_parry = may_parry
	_held.then = then
	_held.raised.append_array(message.get("raised", []))
	_held.limit = reaction_seconds + SHOT_GRACE
	_held.message = message.duplicate()
	message["held"] = may
	_tell_all(message)
	for id: int in may:
		var side := board.combatant(id).side
		_held.asked[id] = true
		_held.deciding[side] = sides[side].seq
	return true


## Tells everyone what came of the attack that was held, [param landed], with all they were
## told of it before.
func _tell_landed(landed: Dictionary) -> void:
	landed.merge(_landing)
	landed["of"] = landed.kind
	landed["kind"] = "landed"
	_landing = {}
	_tell_all(landed)


## A player's word on the attack being held: one of theirs raises their shield or parries, or none of
## the rest of them does either.
func _answer_attack(side: int, what: Dictionary) -> String:
	if _held == null or not (what.get("attack") is int) or _held.deciding.get(side, -1) != what.attack:
		return "nothing to answer"
	if what.kind == "choosing":
		for other in sides.size():
			if other != side and not sides[other].ai and not sides[other].away:
				told.emit(other, {"kind": "choosing", "window": ["attack", sides[other].seq]})
		return ""
	if what.kind == "take":
		_take_it(side)
		return ""
	var unit := _unit_of(side, what.get("unit"))
	if unit == null or not _held.asked.has(unit.id):
		return "nobody to answer it"
	if what.kind == "parry":
		var refused := _parry(unit, what.get("blade"), what.get("chance"))
		if not refused.is_empty():
			return refused
	elif not unit.can_raise_shield():
		return "no shield to raise"
	else:
		unit.raise_shield()
		_held.raised.append(unit.id)
	_held.asked.erase(unit.id)
	_land_if_answered()
	return ""


## [param unit] turns the strike being held aside, for its reaction, and will strike back with
## the weapon at [param blade], at the odds as they are now, before anything more has landed.
func _parry(unit: Combatant, blade: Variant, chance: Variant) -> String:
	if not _held.may_parry.has(unit.id) or not unit.can_parry():
		return "no parrying that"
	if not _has_blade(unit, blade):
		return "no such weapon"
	var riposte := Riposte.new()
	riposte.unit = unit
	riposte.blade = blade
	riposte.estimate = HitChance.for_strike(LineOfSight.new(board), unit, _held.from, blade)
	if not (chance is int) or riposte.estimate.chance != chance:
		return "the odds have changed"
	unit.spend_reaction()
	_held.parried.append(riposte)
	return ""


## Whoever of [param side]'s may still raise a shield or parry does not.
func _take_it(side: int) -> void:
	for id: int in _held.asked.keys():
		if board.combatant(id).side == side:
			_held.asked.erase(id)
	_held.deciding.erase(side)
	_land_if_answered()


func _land_if_answered() -> void:
	if _held.asked.is_empty():
		_let_it_land()


## Lands the attack being held, and carries on from there.
func _let_it_land() -> void:
	var held := _held
	_held = null
	_landing = held.message
	for player in sides:
		# What went on being shown until now had the wait in it.
		player.waited = 0.0
	held.then.call(held)
	_after_action()


## Lands the attack once those it is held for have had all the time it could take them to
## answer, counted from when they had seen everything before it.
func _wait_for_shields(delta: float) -> void:
	if not hurried:
		return
	for side: int in _held.deciding:
		for seq: int in sides[side].unplayed:
			if seq < _held.deciding[side]:
				return
	_held.waited += delta
	if _held.waited >= _held.limit:
		_held.asked.clear()
		_let_it_land()


## Notes [param amount] of experience for [param unit], if it is anyone's character.
## Everyone is told what it has earned so far ([method _standing_of]), and its
## roster is given it from that, at once, whatever comes of the battle.
func _earn(unit: Combatant, amount: int) -> void:
	if unit.who != null:
		_tally(unit).earn(amount)


func _tally(unit: Combatant) -> BattleReport.Fighter:
	return _tallies[unit.id]


## Drops everyone left standing, or lying, on nothing to the ground below, but whoever is on
## their way somewhere, who gets there first. Falling is moving: it stands a
## hunkered unit up. Whoever comes down on somebody ends up on the nearest tile to them with nobody on it. Whoever stands
## under a falling coin takes it.
func _drop_stranded() -> void:
	_lay_down_walker()
	for unit in board.combatants:
		if unit.is_dead() or (unit.is_up() and _walk != null and unit == _walk.unit):
			continue
		var tile := board.tile_at(unit.position)
		if not board.is_solid(tile + Vector3i.DOWN):
			var landing: Variant = board.tile_under(tile)
			if landing == null:
				continue
			var free: Variant = board.nearest_free(landing, board.occupied_tiles(unit))
			tile = free if free != null else landing
			unit.lose_footing()
			unit.position = board.tile_position(tile)
		if unit.is_up():
			_take_coins(unit, tile)


## Whoever was walking and has been downed on the way lies on the last tile they had come to with nobody else on it, but for
## one who was knocked off their path, who lies where that put them.
func _lay_down_walker() -> void:
	if _walk != null and _walk.unit.is_down() and not _walk.knocked_off:
		_walk.unit.position = board.tile_position(_last_free_tile(_walk))


## The last tile [param walk] had come to with nobody else on it, up or down.
func _last_free_tile(walk: Walk) -> Vector3i:
	var taken := board.occupied_tiles(walk.unit)
	for index in range(walk.reached, -1, -1):
		if not taken.has(walk.tile(index)):
			return walk.tile(index)
	var free: Variant = board.nearest_free(walk.tile(walk.reached), taken)
	return free if free != null else walk.tile(walk.reached)


## Pays [param unit]'s side for every coin on [param tile], if a player's: the
## computer passes coins by.
func _take_coins(unit: Combatant, tile: Vector3i) -> void:
	if not sides[unit.side].ai:
		_pay_for(unit.side, terrain.take_coins(tile), unit.coin_gold())


## Pays [param side] for [param coins], each worth [param each] to whoever takes them up.
func _pay_for(side: int, coins: int, each := COIN_GOLD) -> void:
	sides[side].purse += coins * each
	sides[side].report.coin_gold += coins * each


# --- Walking, and reacting to it -------------------------------------------


func _move(unit: Combatant, path: Array[Vector3i]) -> void:
	unit.spend_moves(maxi(unit.moves_for(path.size()), 1))
	_set_off(unit, path)


## [param unit] sets off along [param path], which has been paid for, to strike someone at the end of it if
## there is a [param charge].
func _set_off(unit: Combatant, path: Array[Vector3i], charge: Charge = null) -> void:
	unit.lose_footing()
	_walk = Walk.new()
	_walk.charge = charge
	_walks += 1
	_walk.number = _walks
	_walk.unit = unit
	_walk.path = path
	_walk.from = board.tile_at(unit.position)
	_find_watchers()
	_set_limit()
	_tell_all(_walk_facts())
	for id: int in _walk.watch.still_to_come(0):
		var side := _watcher(id).side
		if not sides[side].away:
			_walk.deciding[side] = sides[side].seq
	if _walk.deciding.is_empty():
		_go_on_walking()


## What the players are told of the walk as it starts, or as one of them is back in the
## middle of it: every tile of it, the one it set off from first, how many of them it
## has done, and who may yet react to it on which.
func _walk_facts() -> Dictionary:
	return {
		"kind": "walk", "unit": _walk.unit.id, "from": _walk.from, "path": _walk.path, "along": _walk.reached,
		"watch": _walk.watch.tiles, "number": _walk.number,
	}


## Gives whoever is watching the walk the time that what is left of it could take them,
## from now: every tile, all the time to choose at every trigger, and [param more].
func _set_limit(more := 0.0) -> void:
	_walk.limit = (
		_walk.waited + (_walk.path.size() - _walk.reached) * STEP_SECONDS
		+ _walk.watch.triggers(_walk.reached) * reaction_seconds + WALK_GRACE + more
	)


## Works out who on overwatch would see the walk on each tile left of it, the one
## it is on included, and who could strike it there, and so who may react: all but those who have let it pass
## and see it still, or have it next to them still. Whoever shoots has to see it where it stands: it is on the move, not
## leaning out of anything.
func _find_watchers() -> void:
	_walk.seen.clear()
	var line_of_sight := LineOfSight.new(board)
	for unit in board.combatants:
		var shoots := _could_react(unit)
		var strikes := _could_storm(unit)
		if not shoots and not strikes:
			continue
		for at in range(_walk.reached, _walk.path.size() + 1):
			_walk.unit.pinned = board.tile_position(_walk.tile(at))
			if shoots and line_of_sight.find_shot(unit, _walk.unit, false) != null:
				_walk.seen.get_or_add(at, []).append(unit.id)
			if strikes and _is_in_reach(unit, line_of_sight):
				_walk.seen.get_or_add(at, []).append(-unit.id)
	_walk.unit.pinned = null
	_walk.watch = ReactionWatch.new(_walk.seen, _walk.path.size())
	_walk.watch.let_pass(_walk.reached, _walk.passed.keys())


## Whoever [param id] is in a watch, one who would shoot or, below zero, one who would strike.
func _watcher(id: int) -> Combatant:
	return board.combatant(absi(id))


func _could_react(unit: Combatant) -> bool:
	return _is_foe_of_walk(unit) and _is_watching(unit)


func _is_watching(unit: Combatant) -> bool:
	return unit.overwatching and unit.reactions > 0 and unit.can_fire()


## Whether [param unit] would strike whoever is walking, were they next to it.
func _could_storm(unit: Combatant) -> bool:
	return _is_foe_of_walk(unit) and unit.can_bladestorm()


## Whether [param unit] is a player's, on its feet and against whoever is walking. The computer's are never waited for
## ([method _go_on_walking]).
func _is_foe_of_walk(unit: Combatant) -> bool:
	return unit.is_up() and unit.side != _walk.unit.side and not sides[unit.side].ai


## Whether [param unit] could strike whoever is walking where they are now.
func _is_in_reach(unit: Combatant, line_of_sight: LineOfSight) -> bool:
	return _next_to(unit, _walk.unit) and line_of_sight.is_revealed(_walk.unit, unit.side)


## A player's word on a walk their units are watching: one of them fires at it, or strikes it
## with the melee weapon it names, where it has got to, or all who may there let it pass, for as long as they go on
## seeing it.
func _react(side: int, what: Dictionary) -> String:
	if (
		_walk == null or _held != null or _again != null or not _deeds.is_empty() or not (what.get("walk") is int)
		or _walk.deciding.get(side, -1) != what.walk
	):
		return "nothing to react to"
	if what.kind == "choosing":
		return _pass_on_choosing(side, what.get("trigger"), what.get("shots"))
	var along: Variant = what.get("along")
	if not (along is float) or not is_finite(along):
		return "nowhere"
	# Never back to somewhere it has been.
	var at := clampf(along, _walk.along, _walk.path.size())
	var index := floori(at + 0.5)
	var waiting := _walk.watch.waiting(index).filter(func(id: int) -> bool: return _watcher(id).side == side)
	if what.kind == "pass":
		if waiting.is_empty():
			return "nobody to let it pass"
		_walk.along = at
		_walk_to(index)
		for id: int in waiting:
			_walk.passed[id] = true
		_walk.watch.let_pass(index, waiting)
		_set_limit()
		_tell_all({"kind": "pace", "watch": _walk.watch.tiles})
		return ""

	var watcher := _unit_of(side, what.get("unit"))
	if watcher == null:
		return "no reaction"
	if what.has("blade"):
		return _bladestorm(watcher, at, index, waiting, what.blade, what.get("chance"))
	if not _could_react(watcher) or not waiting.has(watcher.id):
		return "no reaction"
	var mover := _walk.unit
	var line_of_sight := LineOfSight.new(board)
	mover.pinned = board.tile_position(_walk.tile(index))
	var shot: Variant = line_of_sight.find_shot(watcher, mover, false)
	var estimate: HitChance.Estimate = HitChance.for_shot(line_of_sight, watcher, shot, true) if shot != null else null
	mover.pinned = null
	if shot == null:
		return "no line of sight"
	if not (what.get("odds") is PackedInt32Array) or estimate.odds != what.odds:
		return "the odds have changed"
	_shoot_at_walk(watcher, shot, estimate, at, index)
	return ""


## [param watcher] spends a reaction on [param shot] at whoever is walking, [param at] tiles along the walk and so on the
## [param index]th of them.
func _shoot_at_walk(
	watcher: Combatant, shot: LineOfSight.Shot, estimate: HitChance.Estimate, at: float, index: int
) -> void:
	var mover := _walk.unit
	_walk.along = at
	_walk_to(index)
	# Shot at where it is, between two tiles.
	var behind := floori(at)
	mover.position = board.tile_position(_walk.tile(behind)).lerp(
		board.tile_position(_walk.tile(behind + 1)), at - behind)
	watcher.spend_reaction()
	var deed := _deed(watcher, "shot", mover, shot.gun)
	deed.reaction = true
	deed.more = {"along": at}
	deed.does = _fire_reaction.bind(watcher, shot, estimate, deed.more, _reacted.bind(index))
	deed.can_still = _could_still_fire.bind(watcher, shot)
	deed.then = _reacted.bind(index)
	_about_to(deed)


## No player has a word on the walk, or none any more. What is left of it is walked, but for a unit of the computer's on
## overwatch that fires at it on the way: nobody waits for those, as each knows at once whether it does, and where
## ([method EnemyAI.choose_reaction]). The players are told of the shot as they are of any other, and this is asked again once it
## is over.
func _go_on_walking() -> void:
	var reaction := _reaction_of_computer()
	if reaction == null:
		_finish_walk()
	else:
		_shoot_at_walk(reaction.unit, reaction.shot, reaction.estimate, reaction.at, reaction.at)


## The first shot any of the computer's units on overwatch takes at what is left of the walk, or null for none. It is as
## a player's is, at whoever is seen where they stand.
func _reaction_of_computer() -> EnemyAI.ReactionShot:
	var first: EnemyAI.ReactionShot = null
	var mover := _walk.unit
	if _given_up or not mover.is_up():
		return first
	var line_of_sight := LineOfSight.new(board)
	for unit in board.combatants:
		if (
			unit.side == mover.side or not sides[unit.side].ai or unit.ai == null or not unit.is_up()
			or not _is_watching(unit)
		):
			continue
		var shots: Array[EnemyAI.ReactionShot] = []
		# Nobody is fired at for being about to set off.
		for at in range(maxi(_walk.reached, 1), _walk.path.size() + 1):
			mover.pinned = board.tile_position(_walk.tile(at))
			var shot: Variant = line_of_sight.find_shot(unit, mover, false)
			if shot != null:
				var option := EnemyAI.ReactionShot.new()
				option.unit = unit
				option.at = at
				option.shot = shot
				option.estimate = HitChance.for_shot(line_of_sight, unit, shot, true)
				shots.append(option)
		mover.pinned = null
		var choice := unit.ai.choose_reaction(shots)
		if choice != null and (first == null or choice.at < first.at):
			first = choice
	return first


## [param watcher] strikes whoever is walking with the weapon at [param blade], [param at] tiles along the
## walk and so on the [param index]th of them, one of the [param waiting] for them there. It is a strike
## like any other, made at whoever is there: they are taken to be on that tile, not between two.
func _bladestorm(
	watcher: Combatant, at: float, index: int, waiting: Array, blade: Variant, chance: Variant
) -> String:
	if not _could_storm(watcher) or not waiting.has(-watcher.id) or not _has_blade(watcher, blade):
		return "no reaction"
	var mover := _walk.unit
	var line_of_sight := LineOfSight.new(board)
	mover.pinned = board.tile_position(_walk.tile(index))
	var reaches := _is_in_reach(watcher, line_of_sight)
	var estimate := HitChance.for_strike(line_of_sight, watcher, mover, blade)
	mover.pinned = null
	if not reaches:
		return "out of reach"
	if not (chance is int) or estimate.chance != chance:
		return "the odds have changed"
	# On to the tile, unless they are past the middle of it already.
	_walk.along = maxf(at, index)
	_walk_to(index)
	mover.position = board.tile_position(_walk.tile(index))
	watcher.spend_reaction()
	var deed := _deed(watcher, "strike", mover, blade)
	deed.reaction = true
	deed.more = {"along": _walk.along}
	deed.does = _strike.bind(watcher, mover, blade, estimate, deed.more, _reacted.bind(index), true)
	deed.can_still = _could_still_strike.bind(watcher, mover)
	deed.then = _reacted.bind(index)
	_about_to(deed)
	return ""


## A shot or a strike at whoever is walking is over, made at them on the [param index]th tile of the
## walk: it goes on from there, or ends with them, or where they have been knocked to.
func _reacted(index: int) -> void:
	var mover := _walk.unit
	if not mover.is_up() or _walk.cut_short:
		_finish_walk()
		_after_action()
		return
	mover.position = board.tile_position(_walk.tile(index))
	# Who sees it now: whoever fired has done, and cover may have been shot away.
	_find_watchers()
	_set_limit(SHOT_GRACE * _walk.attacks)
	_walk.attacks = 0
	_tell_all({"kind": "pace", "watch": _walk.watch.tiles})
	if _walk.deciding.is_empty():
		# Whoever was watching it dropped out while the attack was held, or is the computer's.
		_go_on_walking()
		_after_action()


## [param side]'s game says that its player's time to choose has started: whoever is
## walking is told, to count the same seconds. It changes nothing, and is nothing to
## play out, so it has no [code]seq[/code].
func _pass_on_choosing(side: int, trigger: Variant, shots: Variant) -> String:
	if not (trigger is int) or not (shots is int):
		return "nothing to choose"
	for other in sides.size():
		if other != side and not sides[other].ai and not sides[other].away:
			told.emit(other, {"kind": "choosing", "window": [_walk.number, trigger, shots]})
	return ""


## Brings the walk on to its [param index]th tile: through any window on the way,
## over any coins. Whoever let it pass and no longer sees it may react if they see it
## again.
func _walk_to(index: int) -> void:
	while _walk.reached < index:
		var before := _walk.tile(_walk.reached)
		_walk.reached += 1
		var tile := _walk.tile(_walk.reached)
		_walk.unit.position = board.tile_position(tile)
		if not sides[_walk.unit.side].ai:
			sides[_walk.unit.side].looked.append(LineOfSight.new(board).eyes_of(_walk.unit).facts())
		terrain.pass_through(before, tile)
		_take_coins(_walk.unit, tile)
		for side in sides:
			if side.intel != null:
				side.intel.look()
		for id: int in _walk.passed.keys():
			if not (_walk.seen.get(_walk.reached, []) as Array).has(id):
				_walk.passed.erase(id)


## Ends a walk whose watchers have had all the time it could take them to say what
## they make of it, counted from when they had seen everything before it.
func _wait_for_walk(delta: float) -> void:
	if not hurried:
		return
	for side: int in _walk.deciding:
		for seq: int in sides[side].unplayed:
			if seq < _walk.deciding[side]:
				return
	_walk.waited += delta
	if _walk.waited >= _walk.limit:
		_walk.deciding.clear()
		_go_on_walking()
		_after_action()


## Walks what is left of the walk, says it is over, and strikes whoever it was made to strike
## ([method _order_charge]). If they are not to be struck from where it ends, that was a move and no
## more: it costs what a move does, whatever the strike would have, and the weapon has not been used.
func _finish_walk() -> void:
	var walk := _walk
	var unit := walk.unit
	if unit.is_up() and not walk.cut_short:
		_walk_to(walk.path.size())
	if unit.is_up() and board.occupied_tiles(unit).has(board.tile_at(unit.position)):
		# Stopped on the way over somebody lying there, or somebody has come down where it was going.
		unit.position = board.tile_position(_last_free_tile(walk))
	_lay_down_walker()
	_walk = null
	# The ground may have gone from where it was going.
	_drop_stranded()
	var charge := walk.charge
	var strikes := (
		charge != null and unit.is_up() and charge.target.is_up() and _next_to(unit, charge.target)
		and LineOfSight.new(board).is_revealed(charge.target, unit.side)
	)
	if charge != null and not strikes and unit.is_up():
		_take_back_charge(unit, charge)
	_tell_all({"kind": "walked", "unit": unit.id, "goes_on": strikes})
	if strikes:
		var deed := _deed(unit, "strike", charge.target, charge.blade)
		deed.does = _strike.bind(unit, charge.target, charge.blade, charge.estimate)
		deed.can_still = _could_still_strike.bind(unit, charge.target)
		deed.takes_back = _take_back_charge.bind(unit, charge)
		_about_to(deed)


## [param charge] of [param unit]'s was a move and no more: that is what it costs.
func _take_back_charge(unit: Combatant, charge: Charge) -> void:
	unit.take_back_strike(charge.blade)
	unit.actions += charge.cost
	unit.moves -= 1
	unit.spend_moves(1)


# --- Turns -----------------------------------------------------------------


## [param dug] are those who have hunkered down as the one before it ended ([method _dig_in]). Everyone of
## [param side]'s who is down is a step nearer to dying, and those for whom that is one too many are dead. It never decides
## the battle: they were not standing before it either.
func _begin_turn(side: int, dug: Array[int] = []) -> void:
	turn = side
	turns += 1
	time_left = turn_seconds
	_clock_running = false
	sides[side].report.turns += 1
	_waiting.clear()
	_done = 0
	_thought = null
	var died: Array[int] = []
	for unit in board.combatants:
		unit.turn_over()
		unit.lose_marks_of(side)
		if unit.side == side and unit.is_down():
			unit.lie_through_turn()
			if unit.is_dead():
				_note_death(unit)
				died.append(unit.id)
		if unit.side == side and unit.is_up():
			unit.start_turn()
			if sides[side].ai:
				_waiting.append(unit)
	_tell_all({
		"kind": "turn", "side": side, "number": turns, "coins": terrain.coin_list(), "dug_in": dug, "died": died,
	})


func _next_turn() -> void:
	var dug := _dig_in()
	for step in range(1, sides.size() + 1):
		var next := (turn + step) % sides.size()
		if board.combatants.any(func(unit: Combatant) -> bool: return unit.side == next and unit.is_up()):
			_begin_turn(next, dug)
			return


## Once an action is over: ends the battle if it decided it, or the turn if a
## player's side has no action left, nor a move or a shot that takes none.
func _after_action() -> void:
	if _is_waiting() or is_over():
		return
	if _someone_fell:
		_someone_fell = false
		_decide()
		if is_over():
			return
	if sides[turn].ai:
		return
	for unit in board.combatants:
		if unit.side == turn and unit.is_up() and (unit.moves_left() > 0 or _has_free_shot(unit)):
			return
	_next_turn()


## Whether [param unit] has a shot at anybody that takes no action ([constant Abilities.QUICKDRAW]).
func _has_free_shot(unit: Combatant) -> bool:
	for which in unit.guns.size():
		if unit.shoot_cost(which) == 0 and unit.can_fire(which) and (
				not LineOfSight.new(board).find_shots(unit, _foes_of(unit), which).is_empty()):
			return true
	return false


## Has the computer's next unit take its next action: one at a time, each played
## out by everyone before the next is thought of, which may take more than one call.
func _play_computer() -> void:
	while not _waiting.is_empty():
		var unit := _waiting[0]
		var action: AIAction = null
		if unit.is_up() and unit.actions > 0 and unit.ai != null and _done < MOST_DEEDS:
			if _thought == null:
				_thought = unit.ai.think(Tactics.new(unit, board, sides[turn].intel))
			if not _thought.is_done():
				_thought.go_on(thinking_usec)
				if not _thought.is_done():
					return
			action = _thought.action
			_thought = null
		if action != null and not action.is_end() and _carry_out(unit, action):
			_done += 1
			return
		var idle := _done == 0 and unit.is_up() and unit.ai != null
		_waiting.pop_front()
		_done = 0
		if idle:
			_tell_all({"kind": "idle", "unit": unit.id})
			return
	_next_turn()


## Has [param unit], the computer's, do [param action], by the same order a player would give for it, checked as theirs is.
## One that is refused is the computer's mistake: it does nothing more this turn.
func _carry_out(unit: Combatant, action: AIAction) -> bool:
	var what := action.order.duplicate()
	what["unit"] = unit.id
	var refused := _act(unit.side, what.kind, what)
	if not refused.is_empty():
		push_warning("Battle: %s would not be let %s: %s." % [unit.display_name, what.kind, refused])
	return refused.is_empty()


func _foes_of(unit: Combatant) -> Array[Combatant]:
	var foes: Array[Combatant] = []
	for other in board.combatants:
		if other.is_up() and other.side != unit.side:
			foes.append(other)
	return foes


## Ends the battle if no more than one side is left standing, the downed no more so than the dead. With none, whoever
## fought the computer has beaten it, and two players have beaten each other.
func _decide() -> void:
	var standing := {}
	for unit in board.combatants:
		if unit.is_up():
			standing[unit.side] = true
	if standing.size() > 1:
		return
	var computer := sides.any(func(side: Team) -> bool: return side.ai)
	var results: Array[Outcome] = []
	for side in sides.size():
		if not standing.is_empty():
			results.append(Outcome.WON if standing.has(side) else Outcome.LOST)
		elif computer:
			results.append(Outcome.LOST if sides[side].ai else Outcome.WON)
		else:
			results.append(Outcome.DRAWN)
	_end(results)


## What a side is paid for a battle that came to [param result] for it, over and above all it found and did in it.
static func gold_for(result: Outcome) -> int:
	match result:
		Outcome.WON:
			return VICTORY_GOLD
		Outcome.LOST, Outcome.DRAWN:
			return DEFEAT_GOLD
	return 0


## Pays out and tells everyone how it went. Whoever is left of a side that did not
## give up earns the experience for it and the gold their skills find. A win earns the
## victory's gold and every coin still on the map, a loss or a draw less gold, and giving up none.
func _end(results: Array[Outcome]) -> void:
	outcomes = results
	var gave_up := range(sides.size()).filter(func(side: int) -> bool: return results[side] == Outcome.FORFEITED)
	for side in sides.size():
		var result := results[side]
		var report := sides[side].report
		var found := {}
		for unit in board.combatants:
			if unit.side != side:
				report.enemies_killed += 0 if unit.is_up() else 1
				continue
			_tally(unit).health = unit.health
			_tally(unit).max_health = unit.max_health
			_tally(unit).dying = unit.dying
			if result == Outcome.FORFEITED or unit.who == null or not unit.is_up():
				continue
			_earn(unit, SURVIVAL_EXPERIENCE)
			var gold := unit.who.combat_gold()
			if gold > 0:
				found[unit.id] = gold
				report.skill_gold += gold
				sides[side].purse += gold
		var swept := []
		if result == Outcome.WON:
			swept = terrain.coin_list()
			_pay_for(side, swept.size())
		report.outcome_gold = gold_for(result)
		sides[side].purse += report.outcome_gold
		sides[side].over = {
			"kind": "over", "outcome": result, "swept": swept, "found": found,
			"report": report.facts(), "gave_up": gave_up,
		}
		_tell(side, sides[side].over.duplicate())
	ended.emit()


# --- Telling the players ---------------------------------------------------


## Notes that [param side]'s game has played what it says it has. A walk its units
## were watching is over once it has seen the end of it.
func _on_played(side: int, what: Dictionary) -> String:
	var seq: Variant = what.get("seq")
	if not (seq is int):
		return "played nothing"
	sides[side].unplayed.erase(seq)
	sides[side].waited = 0.0
	if sides[side].unplayed.is_empty():
		sides[side].looked.clear()
	if _held != null and _held.deciding.get(side, -1) == seq:
		# Seen to the end with nothing said: a game with nobody on its map to ask.
		_take_it(side)
	if _again != null and _again.unit.side == side and _again.asked == seq:
		# Likewise.
		_let_it_be()
		_after_action()
	if not _deeds.is_empty() and _deeds.back().deciding.get(side, -1) == seq:
		# Likewise.
		_go_ahead(_deeds.back())
		_after_action()
	if _walk != null and _walk.deciding.get(side, -1) == seq:
		_walk.deciding.erase(side)
		# A shot at it that is being held, or is about to be fired, comes before it goes any further.
		if _walk.deciding.is_empty() and _held == null and _again == null and _deeds.is_empty():
			_go_on_walking()
			_after_action()
	return ""


func _everyone_has_played() -> bool:
	return sides.all(func(side: Team) -> bool: return side.unplayed.is_empty())


## Stops waiting for a player who has been too long playing something out. A walk
## they have a word on has its own limit ([method _wait_for_walk]).
func _lose_patience(delta: float) -> void:
	if not hurried:
		return
	for side in sides.size():
		var player := sides[side]
		player.waited = 0.0 if player.unplayed.is_empty() else player.waited + delta
		var most := LOADING_PATIENCE if player.unplayed.has(player.told_whole) else PATIENCE
		if player.waited < most:
			continue
		player.waited = 0.0
		for seq: int in player.unplayed.keys():
			if _walk == null or not _walk.deciding.has(side) or seq < _walk.deciding[side]:
				player.unplayed.erase(seq)


## Tells every player [param message], and with it what kills have just given anybody back
## ([method _reward_kill]) or paid their side ([method _loot]).
func _tell_all(message: Dictionary) -> void:
	if not _regained.is_empty():
		message["regained"] = _regained
		_regained = {}
	if not _looted.is_empty():
		message["looted"] = _looted
		_looted = {}
	for side in sides.size():
		_tell(side, message.duplicate())
		if sides[side].intel != null:
			sides[side].intel.hear(message, turns)


## Tells [param side]'s player [param message], with how every unit stands that has
## changed since they were last told anything, whoever's it is. Everything a player is
## told comes through here, or [method _tell_state].
func _tell(side: int, message: Dictionary) -> void:
	var to := sides[side]
	if to.ai or to.away:
		return
	var changed := {}
	for unit in board.combatants:
		var standing := _standing_of(unit)
		if to.known.get(unit.id) != standing:
			to.known[unit.id] = standing
			changed[unit.id] = standing
	message["changed"] = changed
	message["purse"] = to.purse
	if side == _answering and _answer != 0:
		message["answers"] = _answer
		_answer = 0
	_send(side, message)


func _send(side: int, message: Dictionary) -> void:
	var to := sides[side]
	to.seq += 1
	message["seq"] = to.seq
	to.unplayed[to.seq] = true
	told.emit(side, message)


## What of [param unit] changes in a battle, as it now is.
func _standing_of(unit: Combatant) -> Dictionary:
	var tally := _tally(unit)
	return {
		"position": unit.position, "health": unit.health, "dying": unit.dying, "hunkered": unit.hunkered,
		"shield_raised": unit.shield_raised, "shredded": unit.shredded, "stunned": unit.stunned,
		"overwatching": unit.overwatching, "slipped": unit.slipped, "has_shot": unit.has_shot,
		"attacked": unit.attacked, "aiming": unit.aiming, "all_out": unit.all_out, "doubling": unit.doubling,
		"marks": unit.marks.duplicate(), "grudges": unit.grudges.duplicate(), "inspired": unit.inspired,
		"has_inspired": unit.has_inspired, "devotion": unit.devotion, "fed": unit.fed, "refused": unit.refused,
		"actions": unit.actions, "moves": unit.moves, "free_moves": unit.free_moves,
		"fired": unit.fired.duplicate(), "struck": unit.struck.duplicate(),
		"loads": unit.loads.duplicate(), "gun": unit.drawn, "blade": unit.drawn_blade,
		"reactions": unit.reactions, "medkits_used": unit.medkits_used.duplicate(),
		"grenades_used": unit.grenades_used.duplicate(), "unleashed": unit.unleashed,
		"tally": [tally.damage_taken, tally.damage_dealt, tally.kills], "experience": tally.experience,
	}


## Tells [param side]'s player everything, as the battle starts or as they come back
## to it.
func _tell_state(side: int) -> void:
	var to := sides[side]
	if to.ai or to.away:
		return
	var units := []
	var fallen := []
	for unit in board.combatants:
		to.known[unit.id] = _standing_of(unit)
		if not unit.is_dead():
			var facts := unit.facts(unit.side == side)
			facts.merge(to.known[unit.id])
			units.append(facts)
		elif unit.side == side:
			fallen.append(unit.character)
	_send(side, {
		"kind": "start", "map": map_path, "layout": layout, "side": side, "hour": hour, "units": units, "fallen": fallen,
		"sides": sides.map(func(each: Team) -> Dictionary: return {"name": each.name, "ai": each.ai}),
		"coins": terrain.coin_list(), "gone": terrain.gone, "remains": board.volume.remains(),
		"purse": to.purse, "turn": turn, "number": turns, "time_left": time_left, "turn_seconds": turn_seconds,
		"reaction_seconds": reaction_seconds, "fog": board.fog, "looked": to.looked,
	})
	to.told_whole = to.seq


## Tells every player how long is left of this turn and whether it is running out,
## for their games to count down themselves. It is nothing to play out, so it has
## no [code]seq[/code].
func _tell_clock() -> void:
	for side in sides.size():
		if not sides[side].ai and not sides[side].away:
			told.emit(side, {"kind": "clock", "side": turn, "left": time_left, "running": _clock_running})
