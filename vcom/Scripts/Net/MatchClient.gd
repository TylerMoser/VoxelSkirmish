## A player's side of a match: their line to the [MatchServer], which may be in
## this same game, and what it has told them so far. It sends the orders their game
## gives and keeps the battle's messages in order until each is played out
## ([TurnManager]).
##
## If the line drops in a battle it makes another and takes its seat again, for as
## long as [member patience] lasts; the battle is then told anew, whole, and the map
## has to be opened again ([signal begun]). If it never gets through, whoever is
## left has won ([signal abandoned]): the server has gone, and nobody else is there
## to say so.
##
## It needs no scene and no autoload. Whoever has it calls [method poll].
class_name MatchClient
extends RefCounted

enum Stage { JOINING, LOBBY, LOADING, BATTLE, OVER, CLOSED }

## Anything shown about the match has changed: its stage, who is here, who is away.
signal changed
## Out of the match before its battle came to anything, and why.
signal turned_away(why: String)
## The battle is told whole, as it begins or as the player is back in it: the map is
## to be opened and what [member start] says put on it.
signal begun
## Something of the battle has been told, before it is played out.
signal told(message: Dictionary)
## The server would not carry out the order numbered [param number].
signal order_refused(number: int, why: String)
## The server has been gone too long.
signal abandoned

## Seconds one try at making a line is given, and between one and the next.
const TRY_SECONDS := 6.0
const AGAIN_SECONDS := 2.0

var stage := Stage.JOINING
## Whether anyone else is on the other end, so nothing may stop for this player.
var is_online := false
## The players in the lobby, and which of them this is. The first leads.
var names: Array = []
var seat := 0
var seats := 0
## Whether the battle is to be fought in the fog of war, as whoever leads has it.
var fog := true
## The battle as it was last told whole, and which side of it is this player's.
var start := {}
var side := 0
## Every unit that has been in the battle, by id, the dead included, as it was when
## first told of.
var units := {}
## How each unit stands, whoever's it is, by id, as last told
## ([method Battle._standing_of]); and how many turns this side has begun.
var known := {}
var turns_begun := 0
## The number of the turn being shown, which may be behind the one being taken. Every
## order says it was given in this one.
var turn := 0
## All the ground this player's squad has seen, as [FogOfWar] keeps it, for the map to be
## opened again with if the line drops. Only their own game works it out, so the server has
## it to keep as well ([method remember]): one closed in the middle of the battle comes back
## with nothing.
var remembered := PackedByteArray()
## How the battle ended, as soon as it is known, though what came before may still
## be playing out.
var result := {}
## Whether this player has given the battle up.
var has_given_up := false
## Whether it was the server that would not have them, not a line that never got
## through to it.
var was_refused := false
## The player waited for, as a side of the battle, or -1; and seconds until they
## have been waited for long enough.
var waiting_for := -1
var waiting_left := 0.0
## Whether this player's own line has dropped, and is being made again.
var is_cut_off := false
## Seconds this player may be cut off, all told, before the battle is taken for
## over.
var patience := 180.0

## The clock of the turn being taken, as last told, run on since.
var clock_side := -1
var clock_left := 0.0
var clock_running := false

## The last reaction window another player's time to choose is known to have started
## in: which walk's, by its number, which trigger's and after how many shots at it
## ([Reactions]).
var choosing: Array = []

var _link: Link
## Makes a new line to the server: a callable giving a [Link], or null.
var _reach := Callable()
var _hello := {}
var _token := ""
## The battle's messages yet to be played, and the number of the last order.
var _events: Array[Dictionary] = []
var _orders := 0
var _trying_for := 0.0
var _cut_off_for := 0.0
var _said_hello := false


## A player already joined to a server in this game over [param link]: for a battle
## against the computer.
static func of(link: Link) -> MatchClient:
	var client := MatchClient.new()
	client._take_up(link)
	client._said_hello = true
	client.stage = Stage.BATTLE
	return client


## Joins the match [param reach] makes lines to, as a player called
## [param as_name] with [param squad].
func join(reach: Callable, as_name: String, squad: Array[Character], livery: Dictionary[int, Color] = {}) -> void:
	is_online = true
	_reach = reach
	_hello = {
		"kind": "hello", "version": MatchServer.VERSION, "build": MatchServer.build(), "name": as_name, "squad":
		SquadWire.write(squad, livery),
	}
	_try()


## Takes the seat [param token] is of again, in the match [param reach] makes lines
## to: for a game closed in the middle of a battle.
func join_again(reach: Callable, token: String) -> void:
	is_online = true
	_reach = reach
	_token = token
	_try()


func token() -> String:
	return _token


func poll(delta: float) -> void:
	if clock_running and not is_held():
		clock_left = maxf(clock_left - delta, 0.0)
	if waiting_for >= 0:
		waiting_left = maxf(waiting_left - delta, 0.0)
	if _link != null:
		_link.poll()
	if _link != null and _link.is_open and not _said_hello:
		_said_hello = true
		if _token.is_empty():
			_link.send(_hello)
		else:
			_link.send({
				"kind": "hello", "version": MatchServer.VERSION, "build": MatchServer.build(), "token": _token,
			})
	if stage == Stage.JOINING and not _said_hello:
		_trying_for += delta
		if _trying_for > TRY_SECONDS:
			_leave_for_good("No match answered there.")
	elif is_cut_off:
		_try_again(delta)


## Whether the battle is stopped, for this player or another to be back.
func is_held() -> bool:
	return is_cut_off or waiting_for >= 0


func is_leader() -> bool:
	return stage == Stage.LOBBY and seat == 0


## Has the match begin. Whoever leads says so, once everyone is here.
func begin() -> void:
	_send({"kind": "begin"})


## Has the battle fought in the fog of war, or not ([param on]). Whoever leads says so,
## before it begins.
func set_fog(on: bool) -> void:
	_send({"kind": "fog", "on": on})


## Sends the player in seat [param at] away. Only whoever leads can.
func kick(at: int) -> void:
	_send({"kind": "kick", "seat": at})


## Gives the battle [param what] to do ([constant Battle.ORDERS]), and returns the
## number its answer goes by.
func order(what: Dictionary) -> int:
	_orders += 1
	var numbered := what.duplicate()
	numbered["n"] = _orders
	numbered["turn"] = turn
	_send({"kind": "order", "order": numbered})
	return _orders


## Says that the message numbered [param seq] has been played out.
func played(seq: int) -> void:
	_send({"kind": "order", "order": {"kind": "played", "seq": seq}})


## Takes [param ground] to be all the ground the squad has seen, and has the server keep it.
func remember(ground: PackedByteArray) -> void:
	remembered = ground
	if is_online:
		_send({"kind": "remember", "ground": ground})


## Gives the battle up. [member result] says when the server has heard.
func forfeit() -> void:
	has_given_up = true
	_send({"kind": "forfeit"})


## Leaves the match, giving up a battle not yet over.
func leave() -> void:
	if stage == Stage.CLOSED:
		return
	stage = Stage.CLOSED
	if _link != null:
		_link.send({"kind": "leave"})
		_link.close()
	_link = null


func has_event() -> bool:
	return not _events.is_empty()


## The next message to play out, left where it is. Empty with none.
func next_event() -> Dictionary:
	return _events[0] if not _events.is_empty() else {}


func take_event() -> Dictionary:
	var event: Dictionary = _events.pop_front() if not _events.is_empty() else {}
	if event.get("kind") == "turn":
		turn = event.number
	return event


# --- The line --------------------------------------------------------------


func _try() -> void:
	_trying_for = 0.0
	_said_hello = false
	var link := _reach.call() as Link
	if link == null:
		if stage == Stage.JOINING:
			_leave_for_good("That is not an address a match can be at.")
		return
	_take_up(link)


func _take_up(link: Link) -> void:
	_link = link
	link.received.connect(_on_received)
	link.closed.connect(_on_closed)


func _send(message: Dictionary) -> void:
	if _link != null:
		_link.send(message)


func _on_closed() -> void:
	_link = null
	match stage:
		Stage.JOINING:
			_leave_for_good("No match answered there.")
		Stage.LOBBY, Stage.LOADING:
			_leave_for_good("The host has gone.")
		Stage.BATTLE:
			if not is_cut_off:
				is_cut_off = true
				clock_running = false
				_trying_for = AGAIN_SECONDS
				_refuse_everything()
				changed.emit()


## While cut off: makes one line after another until the server answers on one, or
## there is no more point.
func _try_again(delta: float) -> void:
	_cut_off_for += delta
	waiting_left = maxf(patience - _cut_off_for, 0.0)
	_trying_for += delta
	if _cut_off_for >= patience:
		_give_up_waiting()
	elif _link == null and _trying_for >= AGAIN_SECONDS:
		_try()
	elif _link != null and _trying_for >= TRY_SECONDS:
		_drop_line()


func _give_up_waiting() -> void:
	_drop_line()
	is_cut_off = false
	waiting_for = -1
	stage = Stage.OVER
	abandoned.emit()
	changed.emit()


func _drop_line() -> void:
	if _link != null:
		_link.close()
		_link = null
		_trying_for = 0.0


func _leave_for_good(why: String) -> void:
	_drop_line()
	stage = Stage.CLOSED
	turned_away.emit(why)
	changed.emit()


## No answer is coming to any order sent over a line that has gone.
func _refuse_everything() -> void:
	order_refused.emit(0, "cut off")


# --- What the server says --------------------------------------------------


func _on_received(message: Dictionary) -> void:
	if message.is_empty():
		return
	match message.kind:
		"welcome":
			_token = str(message.get("token", ""))
			if stage == Stage.JOINING:
				stage = Stage.LOBBY
			changed.emit()
		"lobby":
			stage = Stage.LOBBY
			names = message.names
			seat = message.you
			seats = message.seats
			fog = message.fog
			changed.emit()
		"loading":
			stage = Stage.LOADING
			_link.be_patient(true)
			changed.emit()
		"turned_away":
			_on_turned_away(str(message.get("why", "")))
		"refused":
			order_refused.emit(message.answers, message.why)
		"waiting":
			waiting_for = message.side
			waiting_left = message.left
			changed.emit()
		"resumed":
			waiting_for = -1
			changed.emit()
		"clock":
			# Whoever's machine the server is on has its own map open by now.
			_link.be_patient(false)
			clock_side = message.side
			clock_left = message.left
			clock_running = message.running
		"choosing":
			choosing = message.window
		"remembered":
			# A game that has been on the map has all of that, and may have seen more
			# while the line was down.
			if remembered.is_empty():
				remembered = message.ground
		"start":
			_on_start(message)
		_:
			_on_event(message)


func _on_turned_away(why: String) -> void:
	was_refused = true
	if stage == Stage.BATTLE:
		# Someone else's match is there now, so nobody is fighting this one.
		_give_up_waiting()
	elif stage != Stage.OVER:
		_leave_for_good(why)


func _on_start(message: Dictionary) -> void:
	start = message
	side = message.side
	var here := {}
	for unit: Dictionary in message.units:
		here[unit.id] = true
		if not units.has(unit.id):
			units[unit.id] = unit
		known[unit.id] = unit
	# The dead are not told of again, though the downed are: whoever is left out died while this player was
	# away.
	for id: int in units:
		if not here.has(id):
			known[id] = (known[id] as Dictionary).merged({"health": 0, "dying": Character.DYING_LIMIT + 1}, true)
	# Turns go round, so this side has begun half of them, and the odd one if it is
	# the one being taken.
	turns_begun = message.number / 2 + (message.number % 2 if message.turn == side else 0)
	_events.clear()
	choosing = []
	turn = message.number
	is_cut_off = false
	waiting_for = -1
	clock_side = message.turn
	clock_left = message.time_left
	clock_running = false
	stage = Stage.BATTLE
	# About to open the map.
	_link.be_patient(true)
	told.emit(message)
	begun.emit()
	changed.emit()


func _on_event(message: Dictionary) -> void:
	if not message.has("seq"):
		return
	_events.append(message)
	known.merge(message.get("changed", {}), true)
	match message.kind:
		"turn":
			clock_side = message.side
			clock_left = start.get("turn_seconds", 0.0)
			clock_running = false
			turns_begun += 1 if message.side == side else 0
		"over":
			result = message
			stage = Stage.OVER
			waiting_for = -1
	told.emit(message)
	if message.kind == "over":
		changed.emit()
