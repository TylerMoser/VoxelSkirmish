## What one of the computer's sides knows of its enemies: whom it sees, where those it
## does not were last seen, and, once they are found to have gone from there, where they
## are taken to be.
##
## [b]It is all an [EnemyAI] is ever told of where anybody is[/b] ([Tactics]), so that
## breaking contact, coming round where nobody is looking and lying in wait work against
## the computer as they do against a player. It goes by the one question the fog of war
## asks of everyone ([method LineOfSight.is_revealed]): with no fog, every enemy is seen all
## the time and none of the rest of this matters.
##
## The [Battle] keeps one for each of the computer's sides, and has it look again whenever
## anything has happened ([method look]), on every tile of a walk as well, so somebody who
## crosses a gap is known to have gone that way. Whoever attacks gives away where they are,
## wherever they are ([method hear]), as they are shown to a player while they do it.
##
## Before anybody has been seen, the enemy is taken to be where it started, which anyone who
## knows the map knows. When somebody is looked for and is not there, they are taken to be at
## the nearest place to it that nobody has looked at lately ([method guess_again]). That is how
## a side goes looking: from one guess to the next, and never by what it cannot know.
class_name Intel
extends RefCounted

## How much a sighting is still worth a turn later, one of either side's, and the least it ever
## is; and what the guess that someone never seen is where they started is worth.
const FADING := 0.75
const LEAST_TRUST := 0.1
## How many steps further off than another a place may be, and be the likelier one all the same,
## for every turn longer that nobody has looked at it; and how many turns are counted.
const STEPS_PER_TURN := 4
const MOST_TURNS := 6
## How many places are looked at, at most, to find one that nobody sees.
const TRIES := 16
## The kinds of message that give whoever they are of away.
const ATTACKS: Array[String] = ["shot", "strike", "throw", "landed"]


## What is known of one enemy.
class Contact:
	var foe: Combatant
	## Where it is: for certain while it [member is_seen], where it was last seen, or a guess.
	var tile := Vector3i.ZERO
	var is_seen := false
	## The turn of the battle it was last seen in; 0 for never.
	var turn := 0
	## Whether it was on overwatch when it was.
	var watching := false
	## Whether it is known not to be there any more, and no guess has been made yet at where it
	## has gone ([method Intel.guess_again]).
	var is_lost := false


var side := 0
## Everyone on any other side, by id.
var contacts := {}
## The battle's turn, as it was last told, and the one anybody was last hurt in.
var turn := 0
var last_harm := 0

var _board: Board
var _sight: LineOfSight
## The turn each tile was last looked at in, by tile.
var _looked := {}
## The health of everybody there is, all told.
var _health := 0


func _init(board: Board, whose: int) -> void:
	_board = board
	_sight = LineOfSight.new(board)
	side = whose
	for unit in board.combatants:
		if unit.side != side:
			var contact := Contact.new()
			contact.foe = unit
			contact.tile = board.tile_at(unit.position)
			contacts[unit.id] = contact


## Everyone of them who is up, as far as is known.
func standing() -> Array[Contact]:
	var up: Array[Contact] = []
	for contact: Contact in contacts.values():
		if contact.foe.is_up():
			up.append(contact)
	return up


## Whether anybody is seen now.
func sees_anyone() -> bool:
	return standing().any(func(contact: Contact) -> bool: return contact.is_seen)


## How far to go by where [param contact] is taken to be, from 0 to 1, for one who is seen.
func trust_in(contact: Contact) -> float:
	if contact.is_seen:
		return 1.0
	return maxf(pow(FADING, turn - contact.turn), LEAST_TRUST) if contact.turn > 0 else LEAST_TRUST


## How many turns, of either side's, it has been since anybody was hurt.
func quiet_for() -> int:
	return turn - last_harm


## Takes in what [param message] of the battle's says, which every player is told too, in turn [param now]:
## whoever attacks is seen to, wherever from. Then looks again at how things stand.
func hear(message: Dictionary, now: int) -> void:
	turn = now
	var health := 0
	for unit in _board.combatants:
		health += unit.health
	if health < _health:
		last_harm = now
	_health = health
	if message.kind in ATTACKS and message.has("unit"):
		var contact: Contact = contacts.get(message.unit)
		if contact != null:
			_note(contact)
	look()


## Looks again at where everybody is, from where the side's units stand now.
func look() -> void:
	var eyes: Array[LineOfSight.Eyes] = []
	for contact: Contact in contacts.values():
		contact.is_seen = contact.foe.is_up() and _sight.is_revealed(contact.foe, side)
		if contact.is_seen:
			_note(contact)
		elif contact.foe.is_up() and not contact.is_lost:
			if eyes.is_empty():
				eyes = _sight.eyes_of_side(side)
			contact.is_lost = _is_in_view(eyes, contact.tile)


func _note(contact: Contact) -> void:
	contact.tile = _board.tile_at(contact.foe.position)
	contact.turn = turn
	contact.watching = contact.foe.overwatching
	contact.is_lost = false


func _is_in_view(eyes: Array[LineOfSight.Eyes], tile: Vector3i) -> bool:
	return eyes.any(func(each: LineOfSight.Eyes) -> bool: return _sight.sees_tile(each, tile))


## Notes which of [param tiles] are in view of whoever looks with [param eyes].
func look_over(eyes: LineOfSight.Eyes, tiles: Array[Vector3i]) -> void:
	for tile in tiles:
		if _looked.get(tile, 0) < turn and _sight.sees_tile(eyes, tile):
			_looked[tile] = turn


## Takes everyone who has gone from where they were to be somewhere else: as near to it as can be walked, going by how
## long it is since anybody looked there, out of sight, and nobody in the same place as another. With nowhere
## left that is, they are taken to be where they were.
func guess_again() -> void:
	var eyes: Array[LineOfSight.Eyes] = []
	for contact in standing():
		if not contact.is_lost:
			continue
		if eyes.is_empty():
			eyes = _sight.eyes_of_side(side)
		contact.is_lost = false
		contact.tile = _likeliest(contact, eyes)


func _likeliest(contact: Contact, eyes: Array[LineOfSight.Eyes]) -> Vector3i:
	var taken := {}
	for other in standing():
		if other != contact:
			taken[other.tile] = true
	var steps := _board.find_reachable(contact.tile, Tactics.ACROSS_THE_MAP).steps
	for attempt in TRIES:
		var best: Variant = null
		var least := INF
		for tile: Vector3i in steps:
			var seen: int = _looked.get(tile, -MOST_TURNS)
			if seen >= turn or taken.has(tile):
				continue
			var far: float = steps[tile] - mini(turn - seen, MOST_TURNS) * STEPS_PER_TURN
			if far < least:
				least = far
				best = tile
		if best == null:
			break
		if not _is_in_view(eyes, best):
			return best
		_looked[best] = turn
	return contact.tile
