## Runs a match: takes players in, starts their [Battle] once whoever leads says
## so, passes their orders to it and what it tells them back, and waits for anyone
## who drops out. It has the last word on everything; a player's game only asks.
##
## It is a piece of its own: no scene, no input, no autoload. A player who hosts
## runs one inside their game and is joined to it by a [LocalLink], with no say or
## knowledge the other player has not; a battle against the computer is run the
## same way ([method play]); and [DedicatedServer] is one on its own, with nobody
## playing on the machine. Whoever has it calls [method poll].
##
## [b]Messages[/b], besides the battle's own ([Battle]):
##
## From a player: [code]hello[/code] (version, build, name and squad, or the token
## of the seat they had), [code]fog[/code] (whether the battle is to be fought in the
## fog of war), [code]begin[/code] and [code]kick[/code] (whoever leads),
## [code]order[/code], [code]remember[/code] (the ground their squad has seen, for the
## server to keep), [code]forfeit[/code] and [code]leave[/code].
##
## To a player: [code]welcome[/code] (their token), [code]turned_away[/code] (why;
## the line then goes), [code]lobby[/code] (who is here, who leads, and the fog),
## [code]loading[/code], [code]refused[/code] (an order, by its number),
## [code]waiting[/code] and [code]resumed[/code] (someone has dropped out, and is
## back), and [code]remembered[/code] (what they had kept here, as they are back).
class_name MatchServer
extends RefCounted

enum Stage { LOBBY, LOADING, BATTLE, OVER }

## Raised whenever what is said, or a rule both ends have to agree on, changes.
const VERSION := 34
const SEATS := 2
## The most characters a player brings: every plot has a start for each ([SquadStart]).
const MOST_IN_SQUAD := 6
## Seconds a player has to say who they are.
const HELLO_SECONDS := 10.0
## Seconds between telling everyone the map is loading and loading it, which holds
## everything up.
const LOADING_SECONDS := 0.25


## A player in the match.
class Seat:
	var name := ""
	## Theirs alone: what they show to take their seat again.
	var token := ""
	var squad: Array[Character] = []
	## Null while they are gone.
	var link: Link
	## Their side in the battle.
	var side := -1
	## Seconds they have been gone, all told.
	var gone_for := 0.0
	## Whether they left of their own accord, and so are not coming back.
	var has_left := false
	## Whether their game may be loading the map, and not a word is expected of it.
	var is_loading := false
	## The ground their squad has seen, as their game last said it: kept for it alone, should
	## it have been closed and come back knowing nothing. Nothing here looks inside it.
	var remembered := PackedByteArray()


var stage := Stage.LOBBY
var battle: Battle
var seats: Array[Seat] = []
## Whether the battle is to be fought in the fog of war ([member Board.fog]): whoever
## leads says, until it begins.
var fog := true
## Seconds a player may be gone in a battle, all told, before it is given up for
## them.
var patience := 180.0
var turn_seconds := 120.0

var _hubs: Array[PeerHub] = []
## Lines whose player has not said who they are, with the seconds they have had.
var _guests := {}
var _loading_for := 0.0

static var _build := 0


## Which game this is a copy of, as far as two copies have to agree to fight: the
## same rules and the same map. Worked out once: anyone at all may ask to join.
static func build() -> int:
	if _build == 0:
		_build = hash([VERSION, MapSet.current().fingerprint()])
	return _build


## Takes in whoever joins over [param hub].
func add_hub(hub: PeerHub) -> void:
	_hubs.append(hub)
	hub.joined.connect(add_line)


## Takes in the player at the other end of [param link], once they say who they
## are.
func add_line(link: Link) -> void:
	_guests[link] = 0.0
	link.received.connect(_on_received.bind(link))
	link.closed.connect(_on_closed.bind(link))


## Runs [param fought], a battle against the computer, for the player at the other
## end of [param link], who fights for side [param side] of it. There is nobody to
## wait for: it starts at once, that side first.
func play(fought: Battle, link: Link, side: int) -> void:
	var seat := Seat.new()
	seat.side = side
	seat.link = link
	seats.append(seat)
	link.received.connect(_on_received.bind(link))
	link.closed.connect(_on_closed.bind(link))
	_take_up(fought)
	battle.start(side)


func poll(delta: float) -> void:
	for hub in _hubs:
		hub.poll()
	for link: Link in _guests.keys():
		link.poll()
		if _guests.has(link):
			_guests[link] += delta
			if _guests[link] > HELLO_SECONDS:
				_turn_away(link, "Nothing was heard from your game.")
	for seat: Seat in seats.duplicate():
		if seat.link != null:
			seat.link.poll()
	match stage:
		Stage.LOADING:
			_loading_for += delta
			if _loading_for >= LOADING_SECONDS:
				_begin()
		Stage.BATTLE:
			battle.tick(delta)
			_wait_for_the_gone(delta)


## Whether its battle is over and nobody is coming back to hear how it ended: they
## have all left, or been gone too long.
func is_done() -> bool:
	return stage == Stage.OVER and seats.all(func(seat: Seat) -> bool:
		return seat.link == null and (seat.has_left or seat.gone_for >= patience))


## Ends it for everyone, saying [param why] to whoever is still here.
func close(why: String) -> void:
	for link: Link in _guests.keys():
		_turn_away(link, why)
	for seat in seats:
		if seat.link != null:
			_let_go(seat.link, why)
	seats.clear()
	for hub in _hubs:
		Lingering.keep(hub)
	_hubs.clear()


# --- Lines -----------------------------------------------------------------


func _on_received(message: Dictionary, link: Link) -> void:
	if _guests.has(link):
		if message.get("kind") == "hello":
			_greet(link, message)
		return
	var seat := _seat_of(link)
	if seat == null:
		return
	match message.kind:
		"order":
			_order(seat, message.get("order"))
		"begin":
			if seat == seats[0] and seats.size() == SEATS and stage == Stage.LOBBY:
				stage = Stage.LOADING
				_loading_for = 0.0
				_tell_everyone({"kind": "loading"})
				for each in seats:
					_expect_loading(each, true)
		"fog":
			var on: Variant = message.get("on")
			if seat == seats[0] and stage == Stage.LOBBY and on is bool:
				fog = on
				_tell_lobby()
		"kick":
			_kick(seat, message.get("seat"))
		"remember":
			var ground: Variant = message.get("ground")
			if ground is PackedByteArray:
				seat.remembered = ground
		"forfeit":
			_forfeit(seat)
		"leave":
			_forfeit(seat)
			link.close()
			seat.has_left = true
			_vacate(seat)


func _on_closed(link: Link) -> void:
	_guests.erase(link)
	var seat := _seat_of(link)
	if seat != null:
		_vacate(seat)


func _seat_of(link: Link) -> Seat:
	for seat in seats:
		if seat.link == link:
			return seat
	return null


## Whoever [param link] leads to says who they are: someone new, or someone back
## for their seat.
func _greet(link: Link, hello: Dictionary) -> void:
	# In arrays, since a stranger may send anything: a word is no error to compare with
	# a number there.
	if [hello.get("version"), hello.get("build")] != [VERSION, build()]:
		_turn_away(link, "You and the host have different versions of the game.")
		return
	var token: Variant = hello.get("token")
	if token is String and not token.is_empty():
		for seat in seats:
			if seat.token == token:
				_seat_again(seat, link)
				return
		_turn_away(link, "That match is over.")
		return
	if stage != Stage.LOBBY:
		_turn_away(link, "That match has already started.")
		return
	if seats.size() >= SEATS:
		_turn_away(link, "That match is full.")
		return
	var squad := SquadWire.read(hello.get("squad"), MOST_IN_SQUAD)
	if squad.is_empty():
		_turn_away(link, "The host could not make sense of your squad.")
		return
	var seat := Seat.new()
	seat.name = SquadWire.clean_name(hello.get("name"))
	seat.token = Crypto.new().generate_random_bytes(16).hex_encode()
	seat.squad = squad
	seat.link = link
	_guests.erase(link)
	seats.append(seat)
	link.send({"kind": "welcome", "token": seat.token})
	_tell_lobby()


## [param seat]'s player is back: they are told how everything stands, and how the
## battle ended if it has.
func _seat_again(seat: Seat, link: Link) -> void:
	_guests.erase(link)
	# Their game has made a new line before this end knew the old one had gone.
	if seat.link != null:
		var old := seat.link
		seat.link = null
		old.close()
	seat.link = link
	link.send({"kind": "welcome", "token": seat.token})
	if battle == null:
		_tell_lobby()
		return
	_expect_loading(seat, true)
	# Before the battle, which has them open the map.
	link.send({"kind": "remembered", "ground": seat.remembered})
	battle.leave(seat.side)
	battle.welcome_back(seat.side)
	if stage != Stage.BATTLE:
		return
	for other in seats:
		if other == seat:
			continue
		_tell(other, {"kind": "resumed", "side": seat.side})
		if other.link == null:
			_tell(seat, _waiting(other))


## [param seat]'s player has gone: for good before the battle, or for now in one.
func _vacate(seat: Seat) -> void:
	seat.link = null
	if stage == Stage.BATTLE:
		battle.leave(seat.side)
		_tell_waiting(seat)
	elif stage != Stage.OVER:
		# Whoever leads next has not turned the fog off.
		if seat == seats[0]:
			fog = true
		seats.erase(seat)
		stage = Stage.LOBBY
		_tell_lobby()


func _kick(by: Seat, at: Variant) -> void:
	if by != seats[0] or stage != Stage.LOBBY or not (at is int) or at < 1 or at >= seats.size():
		return
	var seat := seats[at]
	seats.remove_at(at)
	_let_go(seat.link, "The host turned you away.")
	_tell_lobby()


func _turn_away(link: Link, why: String) -> void:
	_guests.erase(link)
	_let_go(link, why)


func _let_go(link: Link, why: String) -> void:
	link.send({"kind": "turned_away", "why": why})
	link.close()


# --- The battle ------------------------------------------------------------


## Lays the map out and starts the battle: who starts at which end, and who goes
## first, drawn by lot.
func _begin() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var map := BattleMap.from_layout(BattleLayout.roll(rng))
	if map.level.count() == 0 or map.starts.size() < SEATS:
		push_error("MatchServer: the plot drawn has nowhere for %d players to start." % SEATS)
		close("The host could not load the map.")
		stage = Stage.LOBBY
		return
	var fought := Battle.new(map.make_board(), rng.randi())
	fought.map_path = map.path
	fought.layout = map.layout
	fought.board.fog = fog
	fought.hurried = true
	fought.turn_seconds = turn_seconds
	var turned := rng.randi_range(0, 1) == 1
	for at in seats.size():
		seats[at].side = fought.add_side(seats[at].name)
		fought.add_squad(seats[at].squad, seats[at].side, map.starts[1 - at if turned else at])
	_take_up(fought)
	battle.start()


func _take_up(fought: Battle) -> void:
	battle = fought
	stage = Stage.BATTLE
	battle.told.connect(_on_told)
	battle.ended.connect(_on_ended)


func _on_told(side: int, message: Dictionary) -> void:
	for seat in seats:
		if seat.side == side:
			_tell(seat, message)


func _on_ended() -> void:
	stage = Stage.OVER


func _order(seat: Seat, what: Variant) -> void:
	if battle == null or not (what is Dictionary):
		return
	# Nothing is ordered, nor played, but on the map.
	if seat.is_loading:
		_expect_loading(seat, false)
	var why := battle.order(seat.side, what)
	if not why.is_empty() and what.get("n") is int:
		_tell(seat, {"kind": "refused", "answers": what.n, "why": why})


func _forfeit(seat: Seat) -> void:
	if stage == Stage.BATTLE:
		battle.forfeit(seat.side)


## Whether [param seat]'s game may go quiet, loading the map.
func _expect_loading(seat: Seat, loading: bool) -> void:
	seat.is_loading = loading
	if seat.link != null:
		seat.link.be_patient(loading)


## Gives the battle up for a player who has been gone too long.
func _wait_for_the_gone(delta: float) -> void:
	for seat in seats:
		if seat.link != null:
			continue
		seat.gone_for += delta
		if seat.gone_for >= patience:
			_forfeit(seat)
			return


# --- Telling ---------------------------------------------------------------


func _tell(seat: Seat, message: Dictionary) -> void:
	if seat.link != null:
		seat.link.send(message)


func _tell_everyone(message: Dictionary) -> void:
	for seat in seats:
		_tell(seat, message)


func _tell_lobby() -> void:
	var names := seats.map(func(seat: Seat) -> String: return seat.name)
	for at in seats.size():
		_tell(seats[at], {"kind": "lobby", "names": names, "you": at, "seats": SEATS, "fog": fog})


func _tell_waiting(gone: Seat) -> void:
	for seat in seats:
		if seat != gone:
			_tell(seat, _waiting(gone))


func _waiting(gone: Seat) -> Dictionary:
	return {"kind": "waiting", "side": gone.side, "left": maxf(patience - gone.gone_for, 0.0)}
