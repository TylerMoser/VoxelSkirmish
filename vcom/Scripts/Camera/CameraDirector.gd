## The camera down among the units: over the shoulder of whoever is lining up a shot or a
## strike, and close on an attack as it plays out, as in XCOM 2. A node in each combat map,
## after its [CameraRig], environment and [TimeOfDay], and the [PlayerSquad], which finds
## out whether the battle is fought in the fog of war.
##
## The tactical view stays the [CameraRig]'s. This has a camera of its own, which takes the
## screen for as long as there is something to see from close to and always gives it back:
## the rig goes on out of sight meanwhile, gliding and following as ever, only deaf to the
## player ([member CameraRig.held]), and the view goes back to wherever it is by then.
##
## [b]Lining up[/b] ([method line_up_shot], [method line_up_strike]), while
## [member targeting]: the view goes down behind the shoulder of whoever is acting, swings
## to each target in turn, and stays there as the attack plays out.
##
## [b]An attack[/b], anyone's, may be filmed, as [member often] says: it opens close on
## whoever makes it and cuts to whoever it was made on as it lands. Whether it opens so is
## rolled before anything is seen, and never by what comes of it, which it would give away.
## A kill, which is anybody going down as well as dying, is always shown close, at the moment it lands, and slowly. A reaction's shot is
## slow too, wherever it is seen from. What it is all found by is the [CameraScout]: with
## no place to see it from, an attack is seen from above as it always was.
##
## Whoever plays an attack says how far it has got: [method roll] as it is taken up,
## [method open_shot] (or [method open_strike], [method open_throw]) as it starts to be
## seen, [method before_trigger], [method landing], and [method wrap] once it is over. Any
## key, click or button then skips the rest of the filming, never what happens
## ([method skip]).
##
## Only for show. Nothing in the rules reads it, it draws on a generator of its own, and it
## holds a battle up only as any other animation does.
class_name CameraDirector
extends Node

## The camera has come down among the units, gone back, or begun or ended filming.
signal changed

## How many attacks are filmed, the player's choice: none, every kill and nothing else, every
## kill and that share of the other attacks, or all of them.
enum Often { NEVER, KILLS, QUARTER, HALF, ALL }
enum State {
	## The tactical view has the screen.
	AWAY,
	## Over the shoulder of whoever is lining up an attack, until they make it.
	LINED_UP,
	## On an attack playing out.
	FILMING,
	## On its way back up to the tactical view, which already hears the player.
	COMING_BACK,
}

## The chance an attack is filmed from the start, for each [enum Often], and what each is
## called where the player chooses: by that number, so there is nothing to guess at.
const CHANCES: Array[float] = [0.0, 0.0, 0.25, 0.5, 1.0]
const OFTEN_NAMES: Array[String] = ["Off", "Downs Only", "Downs + 25%", "Downs + 50%", "100%"]
const OFTEN_TIP := (
	"How many attacks the camera shows from close to: none, only those that down somebody, all of those and 25% or 50%"
	+ " of the other attacks, or all of them. Any key skips one.")
const TARGETING_TIP := (
	"Shots and strikes are lined up from over the shoulder of whoever makes them. Off, they are lined up"
	+ " from above.")
## The visual layer of what only the tactical view shows: the highlights on the ground,
## the gamepad's cursor, the markers over another player's units.
const TACTICAL_LAYER := 1 << 17

## Seconds the view takes down to a shoulder, from one target to the next, and back up.
const DOWN_SECONDS := 0.65
const ACROSS_SECONDS := 0.4
const BACK_SECONDS := 0.6
## Seconds an attack is looked at before it goes off, once the view has cut to it: the
## player's own, which they have been looking at already, and anyone else's.
const BEAT := 0.6
const LONG_BEAT := 0.8
## How long, in real seconds, and at what pace what came of it is looked at after, a part
## at a time: a kill by a shot, a blow or a blast, a reaction's shot and a kill by one, an
## attack filmed from the start, and one only watched from the shoulder.
const SHOT_KILL := [[0.45, 1.3], [1.0, 0.45]]
const BLOW_KILL := [[0.12, 0.5], [0.55, 0.75], [1.0, 0.5]]
const BLAST_KILL := [[0.5, 1.1], [1.0, 0.8]]
const REACTION := [[0.5, 0.7], [1.0, 0.2]]
const REACTION_KILL := [[0.35, 1.3], [1.0, 0.45]]
const FILMED := [[1.0, 1.0]]
const WATCHED := [[1.0, 0.75]]
## The pace of a reaction's shot from the trigger until it lands.
const REACTION_PACE := 0.5
## How hard the view is knocked by a round, a blow and a blast, how long that lasts, and
## how far it goes, in degrees.
const JOLT_SHOT := 0.6
const JOLT_BLOW := 0.8
const JOLT_BLAST := 1.0
const JOLT_SECONDS := 0.35
const JOLT_DEGREES := 0.9
## How far the view drifts, in degrees, while an attack is filmed, as if held in the hand.
const SWAY := Vector3(0.25, 0.18, 0.2)
## How slowly the view closes in on what it is held on: metres a second and at most, and
## for a lens over the shoulder, degrees at most and how soon.
const PUSH := 0.12
const PUSH_MOST := 0.3
const CREEP := 3.0
const CREEP_RATE := 0.25
## Seconds before a grenade arrives that the view cuts to where it will go off.
const BLAST_AHEAD := 0.25
## Seconds after it leaves the hand that the view goes after it, and how long that takes.
const CHASE_AFTER := 0.12
const CHASE_SECONDS := 0.3

## The haze down among the units, which ends the view short of what the squad does not see:
## only in the fog of war, for with none there is nothing to keep from the player. Where it
## starts and is thickest, in metres, and its colours by day, at dusk and at night. It comes
## in as the camera comes down from the first height to the second. Whoever the view shows is
## only a little faint in it at [constant HAZE_REACH] metres, and for anyone further off it
## starts and ends as many times further, so that nobody who can be shot at is lost in it.
const HAZE_FROM := 12.0
const HAZE_TO := 46.0
const HAZE_REACH := 20.0
const HAZE_CURVE := 0.8
const HAZE_HEIGHTS := Vector2(8.0, 3.4)
const HAZE_COLORS: Array[Color] = [Color(0.66, 0.77, 0.9), Color(0.42, 0.27, 0.27), Color(0.045, 0.06, 0.12)]

## Whether attacks are lined up over the shoulder, and how many are filmed. The player's
## settings (the [code]Settings[/code] autoload saves them), read as each attack comes; one
## lined up already goes over to the other view as the first is switched.
static var targeting := true
static var often := Often.QUARTER

@export var camera_rig_path: NodePath = ^"../CameraRig"
@export var grid_path: NodePath = ^"../CombatGrid"
@export var environment_path: NodePath = ^"../WorldEnvironment"
@export var time_of_day_path: NodePath = ^"../TimeOfDay"

var state := State.AWAY

var _rig: CameraRig
var _grid: CombatGrid
var _camera: Camera3D
var _scout: CameraScout
var _rng := RandomNumberGenerator.new()

## The view it is going from and to, the one it has now, and how far along it is, in real
## seconds. One held on closes in slowly: by moving, or by its lens.
var _from: CameraShot
var _to: CameraShot
var _pose: CameraShot
var _time := 0.0
var _seconds := 0.0
var _pushes := false
## How high the ground is under what it is looking at, for the haze; and the side of the
## last view, which the next keeps to if it can.
var _ground := 0.0
var _side := 0.0
var _sway := 0.0
var _jolt := 0.0
var _clock := 0.0
## Whoever is faded for standing in the way.
var _faded: Array[Unit] = []

## The attack playing out, or null: none, or one with nothing to be filmed.
var _film: Film
## Whether another shot out of the same magazine is still to come, seen as the last was ([method wrap]), and whether the
## view has cut since it was lined up.
var _stays := false
var _has_cut := false
## Real seconds left before it may go off.
var _beat := 0.0
## What is left of the time given to looking at what came of it: a pace and the real
## seconds for it, one after the other.
var _moment: Array = []
## The pace the battle is to go at now, which a menu that stops it puts off.
var _pace := 1.0
## Whether the attack is stopped as it is about to land, for a shield to be raised against it
## ([method hold]), and the pace it had.
var _holding := false
var _held_pace := 1.0


## An attack as it is filmed.
class Film:
	var kind := ""
	## Whether it is a reaction's shot, to be slow from the trigger on. With only kills
	## filmed none is, or its pace would tell of a kill before the round lands.
	var reacting := false
	## Whether it is filmed from the start, and whether it kills somebody.
	var opens := false
	var kills := false
	## Where whoever makes it stands, or steps out to; whom it is made on, or where it
	## goes off; and which way they face.
	var stand := Vector3.ZERO
	var at := Vector3.ZERO
	var facing := Vector3.ZERO
	var party: Array[Unit] = []
	var landed := false
	var skipped := false
	## Whether the view is on where a grenade goes off already, ahead of it.
	var on_blast := false
	## Whether the view has cut since it was lined up, so that it cuts back as well.
	var has_cut := false
	## The grenade on its way, its arc, how long it takes and has taken, in the game's own
	## seconds, and the side it is followed on, 0 for one only watched from where it was
	## thrown.
	var grenade: Node3D
	var throw: Throwing.Throw
	var flight := 0.0
	var flown := 0.0
	var chased_on := 0.0


func _ready() -> void:
	_rng.randomize()
	_rig = get_node_or_null(camera_rig_path) as CameraRig
	_grid = get_node_or_null(grid_path) as CombatGrid
	if _rig == null or _grid == null or _grid.board == null:
		push_error("CameraDirector: no CameraRig or CombatGrid, so the battle is only seen from above.")
		set_process(false)
		set_process_input(false)
		return
	_scout = CameraScout.new(_grid.board)
	_camera = Camera3D.new()
	_camera.name = "Close"
	_camera.near = _rig.camera().near
	_camera.far = _rig.camera().far
	# With no fog of war it sees the map as the tactical camera does.
	if _grid.board.fog:
		_camera.environment = _make_haze()
	add_child(_camera)
	# Sounds are heard from the tactical view's place, whichever camera has the screen: a
	# cut must not throw every sound in the battle to the other ear.
	var ear := AudioListener3D.new()
	ear.name = "Ear"
	_rig.camera().add_child(ear)
	ear.make_current()


func _exit_tree() -> void:
	SlowMotion.run_at(1.0)


func _notification(what: int) -> void:
	# Behind the pause menu nothing moves, and the menu is not to be slow.
	if what == NOTIFICATION_PAUSED:
		SlowMotion.run_at(1.0)
	elif what == NOTIFICATION_UNPAUSED:
		SlowMotion.run_at(_pace)


func _input(event: InputEvent) -> void:
	if state != State.FILMING or _holding or InputDevice.menu_up or not _is_press(event):
		return
	# Whatever is pressed is only that: nothing in the battle or its HUD hears it, nor
	# does [InputDevice], which is told here.
	InputDevice.use_gamepad(event is InputEventJoypadButton)
	get_viewport().set_input_as_handled()
	skip()


func _process(delta: float) -> void:
	var real := SlowMotion.unslowed(delta)
	_beat = maxf(_beat - real, 0.0)
	_run_moment(real)
	if state == State.AWAY:
		return
	_clock += real
	_time += real
	if _film != null and _film.grenade != null:
		_follow_grenade(delta)

	var goal := _tactical() if state == State.COMING_BACK else _to
	var share := _eased(_time / _seconds) if _time < _seconds else 1.0
	if state == State.COMING_BACK and share >= 1.0:
		_hand_back()
		return
	if share < 1.0:
		_pose = _from.toward(goal, share)
	else:
		_pose = _closing_in(goal, _time - _seconds)
	_put(real)
	if share >= 0.5:
		_show_tactical_things(state == State.COMING_BACK)
	_show_whole_level(share)


# --- Lining an attack up -----------------------------------------------------


## Goes behind the shoulder of [param shooter] lining up [param shot], from the tactical
## view or from the target before. Returns whether it did: false with
## [member targeting] off, or with no place there from which the target is seen, when the
## tactical view has the screen, or is given it back.
func line_up_shot(shooter: Unit, shot: LineOfSight.Shot) -> bool:
	if not targeting or _camera == null:
		let_go()
		return false
	var target := Unit.of(shot.target)
	var stand := _grid.tile_position(shot.from)
	_say_screen()
	return _line_up(
		_scout.over_shoulder(stand, target.global_position + target.lean(), [shooter, target], _side_now()), stand)


## The same for [param striker] squaring up to [param target] beside them.
func line_up_strike(striker: Unit, target: Unit) -> bool:
	if not targeting or _camera == null:
		let_go()
		return false
	var stand := striker.global_position
	_say_screen()
	return _line_up(_scout.over_blow(stand, target.global_position, [striker, target], _side_now()), stand)


## Nothing is lined up any more: gives the view back, unless what was lined up is playing
## out.
func let_go() -> void:
	if state == State.LINED_UP or (_stays and state == State.FILMING):
		_go_back(BACK_SECONDS)
	_stays = false


## Gives the view back at once, whatever it is on, and everything its usual pace: the
## battle has been stopped.
func finish() -> void:
	_holding = false
	_moment.clear()
	_beat = 0.0
	_film = null
	_run_at(1.0)
	if state != State.AWAY:
		_hand_back()


## Whether the view is down among the units, or on its way there: over somebody's shoulder
## or on an attack.
func is_close() -> bool:
	return state == State.LINED_UP or state == State.FILMING


## Whether an attack is being lined up over the shoulder.
func is_aiming() -> bool:
	return state == State.LINED_UP


## Whether the view is on an attack playing out, which any key skips.
func is_filming() -> bool:
	return state == State.FILMING


## The camera it sees by.
func camera() -> Camera3D:
	return _camera


# --- Filming an attack -------------------------------------------------------


## Takes up the attack [param event] tells of, before any of it is seen, and settles how
## much of it is filmed. [param reacting] says it is a reaction to a walk. One that goes on from another out of the same
## magazine is seen from wherever that was, and opens with nothing new.
func roll(event: Dictionary, reacting := false) -> void:
	var goes_on := _stays
	_stays = false
	_film = null
	_moment.clear()
	if _camera == null or not event.kind in ["shot", "strike", "throw"]:
		return
	var film := Film.new()
	film.kind = event.kind
	film.reacting = reacting and often > Often.KILLS
	film.opens = not goes_on and _rng.randf() < CHANCES[often]
	film.kills = _is_kill(event)
	if state == State.LINED_UP:
		state = State.FILMING
		changed.emit()
	elif goes_on and state == State.FILMING:
		film.has_cut = _has_cut
	elif not film.opens and not film.kills and not film.reacting and not event.has("held"):
		return
	_film = film


## [param shooter] is about to take [param shot], their target leaning out if it is to be.
func open_shot(shooter: Unit, shot: LineOfSight.Shot, lined_up: bool) -> void:
	if _film == null:
		return
	var target := Unit.of(shot.target)
	_film.stand = _grid.tile_position(shot.from)
	if target != null:
		_film.at = target.global_position + target.lean()
		_film.facing = target.model.global_basis.z if target.model != null else Vector3.ZERO
		_film.party = [shooter, target]
	else:
		# Fired at where somebody stood ([Assist]).
		_film.at = _grid.tile_position(shot.seen_at)
		_film.party = [shooter]
	if not _film.opens:
		return
	_say_screen()
	if lined_up:
		_open(_scout.on_shooter(_film.stand, _film.at, _film.party, _side_now(), _rng.randf()), BEAT)
	else:
		_open(_scout.over_shoulder(_film.stand, _film.at, _film.party), LONG_BEAT)


## [param striker] is about to strike [param target].
func open_strike(striker: Unit, target: Unit) -> void:
	if _film == null:
		return
	_film.stand = striker.global_position
	_film.at = target.global_position
	_film.facing = target.model.global_basis.z if target.model != null else Vector3.ZERO
	_film.party = [striker, target]
	if _film.opens:
		_say_screen()
		_open(_scout.on_blow(_film.stand, _film.at, _film.party, _side_now()), 0.25)


## [param thrower] is about to make [param throw].
func open_throw(thrower: Unit, throw: Throwing.Throw) -> void:
	if _film == null:
		return
	_film.stand = thrower.global_position
	_film.at = throw.end
	_film.throw = throw
	_film.party = [thrower]
	if _film.opens:
		_say_screen()
		_open(_scout.on_throw(_film.stand, _film.at, _film.party), 0.45)


## Holds an attack until it has been looked at for long enough. Await it before it goes
## off.
func before_trigger() -> void:
	while _beat > 0.0 and is_inside_tree():
		await get_tree().process_frame
	if _film != null and _film.reacting and not _film.skipped:
		_run_at(REACTION_PACE)


## [param grenade] is on its way along the throw being filmed, for [param seconds].
func flying(grenade: Node3D, seconds: float) -> void:
	if _film == null or _film.skipped or not _film.opens or _film.throw == null:
		return
	_film.grenade = grenade
	_film.flight = seconds
	_film.chased_on = _scout.can_chase(_film.throw)


## The attack is stopped just before it lands, for a shield to be raised against it
## ([ShieldReactions]), and everything goes at [param pace] until [method release]. If the
## player is [param asked], their keys are for that, not to skip with, and whoever they are
## asked of is seen: the view cuts to them now, or for a blast, which may be several, is the
## tactical one.
func hold(pace: float, asked: bool) -> void:
	_held_pace = _pace
	_holding = true
	_moment.clear()
	_run_at(pace)
	if not asked or _film == null or state != State.FILMING:
		return
	if _film.kind == "throw":
		_film.skipped = true
		_film.grenade = null
		_go_back(0.0)
	else:
		_film.landed = true
		_cut_to_landing()


func run_held_at(pace: float) -> void:
	_run_at(pace)


## It lands after all, as [param event] tells by now: whether that kills is only known here.
func release(event: Dictionary) -> void:
	_holding = false
	_run_at(_held_pace)
	if _film != null:
		_film.kills = _is_kill(event)


## The attack lands now, and [param hit] says whether it does any harm: called just before
## that is seen. A shot of several rounds lands as many times, [param last] saying whether
## this is the last of them, and [param fatal] whether it is the one that kills, if the shot
## does. One filmed from the start cuts to its target at the first, whatever that does, so
## the cut says nothing of what is to come; one filmed only for its kill, at the kill.
func landing(hit: bool, fatal := true, last := true) -> void:
	if _film == null:
		return
	var first := not _film.landed
	_film.landed = true
	_film.grenade = null
	if _film.skipped:
		return
	fatal = fatal and _film.kills
	if (first and _film.opens) or (fatal and not _film.opens):
		_cut_to_landing()
	if hit and state == State.FILMING:
		_jolt = {"shot": JOLT_SHOT, "strike": JOLT_BLOW}.get(_film.kind, JOLT_BLAST)
	if _film.kills and (state == State.FILMING or not fatal):
		# Slow from the round that kills, and none before or after it.
		if not fatal:
			return
		if _film.kind == "throw":
			_moment = BLAST_KILL.duplicate(true)
		elif _film.kind == "strike":
			_moment = BLOW_KILL.duplicate(true)
		else:
			_moment = (REACTION_KILL if _film.reacting else SHOT_KILL).duplicate(true)
	elif not last:
		return
	elif _film.reacting:
		_moment = REACTION.duplicate(true)
	elif state == State.FILMING:
		_moment = (FILMED if _film.opens else WATCHED).duplicate(true)
	if not _moment.is_empty():
		_run_at(_moment[0][0])


## The attack has played out: holds on what came of it for as long as it is given, then
## starts back to the tactical view and returns, that already hearing the player. With another shot to come out of the same
## magazine the view [param stays] where it is for that, close or from above.
func wrap(stays := false) -> void:
	_stays = stays
	if _film == null:
		return
	while not _moment.is_empty() and is_inside_tree():
		await get_tree().process_frame
	if not is_inside_tree() or _film == null:
		return
	var film := _film
	_film = null
	_run_at(1.0)
	_has_cut = film.has_cut
	if state == State.FILMING and not _stays:
		_go_back(0.0 if film.has_cut else BACK_SECONDS)


## Ends the filming there and then: the tactical view again, at the usual pace. The rest of
## the attack still plays out.
func skip() -> void:
	if _film != null:
		_film.skipped = true
		_film.grenade = null
	_moment.clear()
	_beat = 0.0
	_run_at(1.0)
	_go_back(0.0)


# --- The views ---------------------------------------------------------------


func _line_up(found: CameraScout.Found, stand: Vector3) -> bool:
	if found == null:
		let_go()
		return false
	var before := state
	_ground = stand.y
	_go(found, ACROSS_SECONDS if before == State.LINED_UP else DOWN_SECONDS)
	_pushes = false
	if before != State.LINED_UP:
		state = State.LINED_UP
		changed.emit()
	return true


## Cuts to [param found], where the attack is first seen from, to be looked at for
## [param beat] seconds before it goes off. With nowhere to see it from it is not filmed
## from the start after all.
func _open(found: CameraScout.Found, beat: float) -> void:
	if found == null:
		_film.opens = false
		return
	_ground = _film.stand.y
	_cut(found)
	_beat = beat


## Cuts to what came of the attack, if there is somewhere to see it from: close, or for a
## shot at least past the shooter again. If not, and the view is on whoever made it, that is
## the tactical view.
func _cut_to_landing() -> void:
	var found: CameraScout.Found = null
	_say_screen()
	match _film.kind:
		"strike":
			# Beside the two of them from the start, it stays.
			if _film.opens:
				return
			found = _scout.on_blow(_film.stand, _film.at, _film.party, _side_now())
		"throw":
			if _film.on_blast:
				return
			found = _scout.on_blast(_film.stand, _film.at, _side_now())
		_:
			found = _scout.on_victim(_film.stand, _film.at, _film.facing, _film.party, _side_now())
			if found == null:
				found = _scout.over_shoulder(_film.stand, _film.at, _film.party, _side_now())
	if found == null:
		if _film.opens and state == State.FILMING:
			_go_back(0.0)
		return
	_ground = _film.at.y
	_cut(found)


func _cut(found: CameraScout.Found) -> void:
	_go(found, 0.0)
	_pushes = true
	_film.has_cut = true
	if state != State.FILMING:
		state = State.FILMING
		changed.emit()


## Goes to [param found] over [param seconds], or cuts there, from whatever is on the
## screen; cuts there as well if the way would take it through something.
func _go(found: CameraScout.Found, seconds: float) -> void:
	if state == State.AWAY:
		_pose = _tactical()
	if seconds > 0.0 and not _scout.is_way_open(_pose, found.shot, _cut_away()):
		seconds = 0.0
	_side = found.side
	_from = _pose
	_to = found.shot
	_time = 0.0
	_seconds = seconds
	_fade(found.in_way)
	_rig.held = true
	if seconds <= 0.0:
		_pose = _to
		_put(0.0)
		_show_tactical_things(false)
		_grid.level.show_whole(true)
	elif state == State.AWAY:
		_put(0.0)
		_show_tactical_things(true)
	_camera.make_current()


## Starts back to the tactical view, over [param seconds], or cuts to it: with none given, or
## with the way back not open. That view is the player's again from now on, and this returns
## to it wherever it goes meanwhile.
func _go_back(seconds: float) -> void:
	if state == State.AWAY or state == State.COMING_BACK:
		return
	_fade([])
	_rig.held = false
	_grid.level.show_whole(false)
	if seconds <= 0.0 or not _scout.is_way_open(_pose, _tactical(), _cut_away()):
		_hand_back()
		return
	_from = _pose
	_time = 0.0
	_seconds = seconds
	state = State.COMING_BACK
	changed.emit()


func _hand_back() -> void:
	_fade([])
	_rig.held = false
	_grid.level.show_whole(false)
	_rig.camera().make_current()
	_side = 0.0
	_sway = 0.0
	_jolt = 0.0
	state = State.AWAY
	changed.emit()


## The pieces of the level that are cut away from the view now, by their index.
func _cut_away() -> Dictionary:
	var cutaway := _grid.level.cutaway
	return cutaway.pieces if cutaway != null else {}


## The tactical view as it is now.
func _tactical() -> CameraShot:
	var camera := _rig.camera()
	return CameraShot.of(camera, camera.position.length())


## [param shot] once it has been held on for [param held] seconds.
func _closing_in(shot: CameraShot, held: float) -> CameraShot:
	var way := shot.look - shot.at
	var closer := CameraShot.new(shot.at, shot.look, shot.lens, shot.about)
	closer.far = shot.far
	if _pushes:
		closer.at += way.normalized() * minf(PUSH * held, PUSH_MOST)
	elif state != State.COMING_BACK:
		closer.lens -= CREEP * (1.0 - exp(-CREEP_RATE * held))
	return closer


## Puts the camera where it is to be this frame, with the sway of a hand holding it and the
## knock of whatever has just landed.
func _put(real: float) -> void:
	_pose.put(_camera)
	_sway = move_toward(_sway, 1.0 if _pushes and state == State.FILMING else 0.0, real * 2.0)
	_jolt = move_toward(_jolt, 0.0, real / JOLT_SECONDS)
	var turn := Vector3(sin(1.7 * _clock), sin(2.3 * _clock + 1.0), sin(1.3 * _clock)) * SWAY * _sway
	turn += Vector3(sin(71.0 * _clock), sin(83.0 * _clock + 2.0), 0.0) * _jolt * _jolt * JOLT_DEGREES
	if not turn.is_zero_approx():
		_camera.basis *= Basis.from_euler(turn * (PI / 180.0))
	var haze := _camera.environment
	if haze != null:
		var further := maxf(_pose.far / HAZE_REACH, 1.0)
		haze.fog_depth_begin = HAZE_FROM * further
		haze.fog_depth_end = HAZE_TO * further
		haze.fog_density = smoothstep(HAZE_HEIGHTS.x, HAZE_HEIGHTS.y, _pose.at.y - _ground)


## Follows the grenade on its way, or watches it go, then cuts to where it goes off just
## before it does.
func _follow_grenade(delta: float) -> void:
	var film := _film
	film.flown += delta
	if not is_instance_valid(film.grenade):
		film.grenade = null
		return
	if film.flown >= film.flight - BLAST_AHEAD:
		film.grenade = null
		film.on_blast = true
		_say_screen()
		var found := _scout.on_blast(film.stand, film.at, _side_now())
		if found != null:
			_ground = film.at.y
			_cut(found)
		else:
			# Nothing to see it by down here, so it is seen from above.
			_go_back(0.0)
		return
	if film.chased_on == 0.0:
		_to = CameraShot.new(
			_to.at, _to.look.lerp(film.grenade.global_position, 1.0 - exp(-6.0 * delta)), _to.lens, _to.about)
		return
	if film.flown < CHASE_AFTER:
		return
	var goal := CameraScout.behind(film.throw, film.grenade.global_position, film.chased_on)
	if _seconds != CHASE_SECONDS:
		if not _scout.is_way_open(_pose, goal, {}):
			film.chased_on = 0.0
			return
		_from = _pose
		_time = 0.0
		_seconds = CHASE_SECONDS
		_pushes = false
	_to = goal


## How far along a move is at [param share] of its time: quick to start and slow to end.
static func _eased(share: float) -> float:
	return lerpf(share * share * (3.0 - 2.0 * share), 1.0 - pow(1.0 - share, 3.0), share)


## The side the last view was on, if this one has to keep to it.
func _side_now() -> float:
	return _side if is_close() else 0.0


func _say_screen() -> void:
	var size := get_viewport().get_visible_rect().size
	_scout.set_aspect(size.x / maxf(size.y, 1.0))


# --- What it shows -----------------------------------------------------------


## Shows what only the tactical view does, or leaves it out: they go halfway down and are
## back halfway up, and nowhere else, or they would blink as the view goes from one place
## down there to the next, or turns round on its way.
func _show_tactical_things(shown: bool) -> void:
	_camera.set_cull_mask_value(18, shown)


## Puts the roofs back that the floor selector has cut away, once the camera is under them:
## as it arrives, or passes below where they start.
func _show_whole_level(share: float) -> void:
	if state == State.COMING_BACK or _grid.level.is_shown_whole():
		return
	var cut := _grid.level.cut_level()
	if share >= 1.0 or cut == VoxelLevel.UNCUT or _pose.at.y < _grid.level.global_position.y + cut:
		_grid.level.show_whole(true)


## Fades [param units], who are in the way, and nobody else.
func _fade(units: Array[Unit]) -> void:
	for unit: Variant in _faded:
		if is_instance_valid(unit) and not unit in units:
			(unit as Unit).set_see_through(false)
	for unit in units:
		unit.set_see_through(true)
	_faded = units


## The map's environment with haze in it, for this camera alone, clear until it comes down.
func _make_haze() -> Environment:
	var holder := get_node_or_null(environment_path) as WorldEnvironment
	if holder == null or holder.environment == null:
		return null
	var hour := get_node_or_null(time_of_day_path) as TimeOfDay
	var haze := holder.environment.duplicate() as Environment
	haze.fog_enabled = true
	haze.fog_mode = Environment.FOG_MODE_DEPTH
	haze.fog_depth_begin = HAZE_FROM
	haze.fog_depth_end = HAZE_TO
	haze.fog_depth_curve = HAZE_CURVE
	haze.fog_sky_affect = 0.0
	haze.fog_light_color = HAZE_COLORS[hour.time if hour != null else TimeOfDay.Period.DAY]
	haze.fog_density = 0.0
	return haze


# --- Pace --------------------------------------------------------------------


func _run_at(pace: float) -> void:
	_pace = pace
	SlowMotion.run_at(pace)


func _run_moment(real: float) -> void:
	if _moment.is_empty():
		return
	_moment[0][1] -= real
	if _moment[0][1] > 0.0:
		return
	_moment.pop_front()
	_run_at(_moment[0][0] if not _moment.is_empty() else 1.0)


## Whether [param event] kills somebody, and that is to be filmed.
static func _is_kill(event: Dictionary) -> bool:
	return often != Often.NEVER and _kills_anyone(event)


## Whether anyone [param event] was done to does not live through it.
static func _kills_anyone(event: Dictionary) -> bool:
	var changed: Dictionary = event.get("changed", {})
	var struck: Array = []
	match event.kind:
		"shot":
			struck.append(event.shot.target)
		"strike":
			struck.append(event.target)
			for entry: Array in event.cleaved:
				struck.append(entry[0])
		"throw":
			for entry: Array in event.caught:
				struck.append(entry[0])
	return struck.any(func(id: int) -> bool: return changed.has(id) and changed[id].get("health", 1) <= 0)


## Whether [param event] is a key, a mouse button or a gamepad button going down: not one
## held, let go or the wheel turning.
static func _is_press(event: InputEvent) -> bool:
	if not event.is_pressed() or event.is_echo():
		return false
	if event is InputEventMouseButton:
		return not (event as InputEventMouseButton).button_index in [
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT,
		]
	return event is InputEventKey or event is InputEventJoypadButton
