## Walks, and the squad's reactions to an enemy on one.
##
## Every walk the [Battle] tells of is played here ([method walk]). Reactions never
## go off on their own. While an enemy walks where squad members on overwatch can
## see it, a reaction window is open: the walk drops to [constant Battle.SLOW] of
## its speed, the camera pulls up to look down on the enemy, the rest of its walk
## and everyone who could fire at it on the way, and each of them with a shot now
## gets a prompt with the odds of it. The player picks their moment, or lets it
## pass:
##
##   Fire     - 1 to 4: the squad member in that place on the squad panel.
##   Continue - 0: the walk carries on at normal speed, no one fires.
##
## With the gamepad one of the prompts is picked out, the first in squad panel
## order to start with:
##
##   Fire     - A: the one picked out.
##   Choose   - LB / RB: pick out the one before or after it.
##   Continue - B.
##
## Firing spends that member's reaction. The enemy is held where it stands
## while the shot plays out, then the walk carries on. Prompts come and go as
## the enemy moves in and out of sight, and the window closes when no one has
## a shot left or the walk ends. Each walk is a new trigger, so letting one go
## by does not let the next go by: the player can hold their fire for a
## better moment.
##
## The view is framed once, as the window opens: who could fire is worked out
## for every tile left of the walk, so the camera need not move again as the
## enemy goes. After that it only ever widens, for someone with a shot it could
## not foresee (cover shot away on the way). Once the window has stayed shut
## [member release_delay] seconds, or the walk is over, the camera goes back to
## following the enemy, or to where it was looking ([method release_view]).
##
## Whoever the view frames is seen as far as the floor allows: as the prompts
## go up or change, the floor changes if it must for the enemy and everyone who
## could fire to be seen, none hidden with what the floor selector has cut away
## or lost inside a house, and again for both ends of each shot as it is fired
## ([method CombatGrid.show_floor_of], [method CombatGrid.show_shot]).
##
## Who has a shot, and at what odds, is worked out here, by the same rules on the
## same ground as the battle has, so a prompt never waits on the line to it. The
## choice is only asked for: the battle is told who fires and how far along the walk
## ([code]react[/code]), or that the player lets it pass ([code]pass[/code]), checks
## it, and says what came of it.
##
## In a battle with another player it goes the other way as well: a squad member
## walking in sight of their overwatch slows just as much, on the tiles the battle
## says ([member _slow]), while they make up their mind, and is held still when they
## fire.
class_name Reactions
extends Node

## The keys that fire, in squad panel order. Squad members past the last one
## cannot react.
const FIRE_ACTIONS: Array[StringName] = [
	&"reaction_1", &"reaction_2", &"reaction_3", &"reaction_4",
]

## Whether someone else is making up their mind about a walk of the squad's.
signal deciding_changed(someone: bool)

## How far below horizontal the camera looks down while a window is open, in
## degrees.
@export var camera_pitch := 62.0
## Seconds the view holds after a window shuts while the walk goes on, so a
## tile out of sight does not send the camera away and straight back.
@export var release_delay := 0.5
## Seconds a squad member takes to lean out of cover to fire, and back.
@export var step_out_seconds := 0.15
## How long a reaction shot's sight line and odds hang before it goes off.
@export var aim_seconds := 0.4

@export_group("Nodes")
@export var squad_path: NodePath = ^"../PlayerSquad"
@export var grid_path: NodePath = ^"../CombatGrid"
@export var camera_rig_path: NodePath = ^"../CameraRig"
@export var overlay_path: NodePath = ^"../HUD/ShotOverlay"
@export var prompts_path: NodePath = ^"../HUD/ReactionPrompts"


## A shot a squad member could take as a reaction, and its odds. The odds are
## worked out once, when the enemy reaches the tile: they are what the prompt shows,
## and what the battle has to agree to before it rolls them.
class Offer:
	var shot: LineOfSight.Shot
	var estimate: HitChance.Estimate

	func _init(offer_shot: LineOfSight.Shot, offer_estimate: HitChance.Estimate) -> void:
		shot = offer_shot
		estimate = offer_estimate


var _squad: PlayerSquad
var _grid: CombatGrid
var _camera_rig: CameraRig
var _prompts: ReactionPrompts
## The squad's reactions, and other players' to the squad.
var _shots: ShotPlayback
var _incoming: ShotPlayback

## The match the walk is told by, and what puts units right once a shot at it has
## been played. Set by whoever plays the walk ([method walk]).
var _match: MatchClient
var _playback: Playback
## Whoever is walking, the tween walking it, and the tiles it walks through, the one
## it set off from first. Null and empty between walks.
var _mover: Unit
var _walk: Tween
var _tiles: Array[Vector3i] = []
## The number of the message that told of the walk, which a reaction to it goes by.
var _told_by := 0
## Whether it is one of the squad.
var _ours := false
## The tiles another player may react to a squad member's walk on, by how many along
## it they are, as a set.
var _slow := {}
## Whether anyone is making up their mind about it, as last said.
var _deciding := false
## Whether the battle has said how the walk ends: there is no more reacting to it.
var _decided := false
## Whether the walk is stopped where it is, the walker's player having dropped out in
## the middle of it: the battle takes no reaction to it until they are back, and it
## must not get past anyone meanwhile.
var _held := false
## Squad member (Unit) -> [Offer], for everyone who could fire at the mover
## where it stands right now.
var _offers := {}
## The tile the offers were worked out for, by how many along the walk it is. -1 to
## work them out again.
var _offers_at := -1
## Whether the window is open: the walk slowed and the prompts up.
var _open := false
## Squad members the player let go by with 0 during this walk, as a set. The
## window only opens again for someone new coming into sight.
var _passed := {}
## True from the moment a squad member is told to fire until the shot has played out,
## or the battle has refused it.
var _firing := false
## The order to fire, and the odds it was given at.
var _asked := 0
var _asked_odds: HitChance.Estimate
## Whether the camera is on the reaction view, and so needs handing back.
var _viewing := false
## Every point the view has framed since the camera took it up, as a set: it is
## framed again only when a point is added, so it only ever widens.
var _framed := {}
## Seconds the window has been shut while the camera still holds the view.
var _shut_for := 0.0
## The squad member whose prompt the gamepad has picked out: A fires them.
var _focus: Unit


func _ready() -> void:
	_squad = get_node_or_null(squad_path) as PlayerSquad
	_grid = get_node_or_null(grid_path) as CombatGrid
	if _squad == null or _grid == null:
		push_error("Reactions: missing PlayerSquad or CombatGrid.")
		set_process_unhandled_input(false)
		return
	# The rest only show the window. Without them the reactions still work.
	_camera_rig = get_node_or_null(camera_rig_path) as CameraRig
	if _camera_rig == null:
		push_error("Reactions: no CameraRig at '%s'." % camera_rig_path)
	_prompts = get_node_or_null(prompts_path) as ReactionPrompts
	if _prompts == null:
		push_error("Reactions: no ReactionPrompts at '%s'." % prompts_path)
	var overlay := get_node_or_null(overlay_path) as ShotOverlay
	if overlay == null:
		push_error("Reactions: no ShotOverlay at '%s'." % overlay_path)

	_shots = ShotPlayback.new(_grid, overlay)
	_shots.step_out_seconds = step_out_seconds
	_shots.aim_seconds = aim_seconds
	_shots.player_fire = true
	_incoming = ShotPlayback.new(_grid, overlay)
	_incoming.step_out_seconds = step_out_seconds
	_incoming.aim_seconds = aim_seconds


func _unhandled_input(event: InputEvent) -> void:
	if not _open or _firing:
		return
	if event.is_action_pressed(&"reaction_continue"):
		get_viewport().set_input_as_handled()
		_passed.merge(_offers)
		_match.order({"kind": "pass", "walk": _told_by, "along": _along()})
		_set_open(false)
		return
	if event.is_action_pressed(&"reaction_next") or event.is_action_pressed(&"reaction_previous"):
		get_viewport().set_input_as_handled()
		_move_focus(1 if event.is_action_pressed(&"reaction_next") else -1)
		return
	if event.is_action_pressed(&"reaction_fire"):
		get_viewport().set_input_as_handled()
		if _offers.has(_focus):
			_fire(_focus)
		return
	for index in FIRE_ACTIONS.size():
		if event.is_action_pressed(FIRE_ACTIONS[index]):
			get_viewport().set_input_as_handled()
			if index < _squad.members.size() and _offers.has(_squad.members[index]):
				_fire(_squad.members[index])
			return


## Plays out the walk [param event] tells of, giving the squad the chance to react
## to an enemy's on the way. Await it: it returns once the walk is over and the
## battle has said so, or once the mover has fallen to a reaction and the shot that
## felled it has played out, with the camera let go. What is said of the walk while
## it goes on, each shot at it and each change in who may react, is taken from
## [param from_match] and played here, up to the message that it is over, which is
## left for the [TurnManager].
func walk(event: Dictionary, from_match: MatchClient, playback: Playback) -> void:
	_match = from_match
	_playback = playback
	_mover = _grid.unit(event.unit)
	if _mover == null:
		return
	_ours = _squad != null and _mover in _squad.members
	_tiles = [_grid.tile_at(_mover.global_position)]
	for tile: Vector3i in event.path:
		_tiles.append(tile)
	var points: Array[Vector3] = []
	for tile in _tiles.slice(1):
		points.append(_grid.tile_position(tile))
	_told_by = event.seq
	_offers_at = -1
	_passed.clear()
	_decided = false
	_held = false
	_firing = false
	_take_slow(event.slow)
	_walk = _mover.start_walk(
		points, Battle.STEP_SECONDS, false, _grid.vaults_along(_tiles[0], _tiles.slice(1)))
	if not _match.order_refused.is_connected(_on_refused):
		_match.order_refused.connect(_on_refused)

	# Polled rather than awaited: the tween never finishes if a reaction kills
	# the mover, and a shot in flight has to land before the walk is over.
	var said_over := false
	while true:
		await _hear()
		if _decided and not _is_walking():
			break
		_hold(_match.is_held() and not _decided)
		if _held:
			pass
		elif _is_walking():
			_refresh()
			_release_when_shut()
		elif not said_over and not _firing:
			# Seen to the end: there is no more this player could do about it.
			said_over = true
			_set_open(false)
			_match.played(event.seq)
		await get_tree().process_frame

	_set_open(false)
	_set_deciding(false)
	_offers.clear()
	if is_instance_valid(_mover):
		_mover.state.pinned = null
	_mover = null
	_walk = null
	_tiles = []
	release_view()


## Plays what the battle has said about the walk so far: shots at it, who may still
## react to it, and that it is over.
func _hear() -> void:
	while _match.has_event() and not _decided:
		var event := _match.next_event()
		if event.kind == "shot" and event.has("along"):
			_match.take_event()
			await _play_reaction(event)
			_match.played(event.seq)
		elif event.kind == "pace":
			_match.take_event()
			_take_slow(event.slow)
			await _playback.settle(event, _mover if is_instance_valid(_mover) else null)
			_match.played(event.seq)
		else:
			# "walked", or something that means there will be no such thing.
			_decided = true
			_firing = false
			_set_open(false)
			_set_deciding(false)
			_apply_speed()


## A reaction to the walk: the mover is held where it stood when it was fired at,
## until the shot has played out.
func _play_reaction(event: Dictionary) -> void:
	var shooter := _grid.unit(event.unit)
	var changed: Dictionary = event.get("changed", {})
	# Another player may have fired at it further on than it is seen to have got.
	while _is_walking() and _along() < event.along - 0.01:
		_walk.set_speed_scale(1.0)
		await get_tree().process_frame
	_firing = true
	_apply_speed()
	if _prompts != null:
		_prompts.clear()
	_set_deciding(false)
	if shooter != null and is_instance_valid(_mover):
		if changed.has(shooter.id):
			shooter.take_actions(changed[shooter.id])
		shooter.overwatching = false
		_offers.erase(shooter)
		_mover.state.pinned = null
		var shot := _playback.shot_of(event)
		if shot != null:
			var ours := shooter in _squad.members
			await (_shots if ours else _incoming).play(
				shooter, shot, Ballistics.Outcome.told(event), _asked_odds if ours else null)
	await _playback.settle(event, _mover if is_instance_valid(_mover) else null)
	_firing = false
	_asked = 0
	_asked_odds = null
	# A mover the shot felled is gone: the window closes now, not when the walk
	# next looks, so nothing is fired at it in between.
	if not is_instance_valid(_mover) or _mover.health <= 0:
		_set_open(false)
		_offers.clear()
		return
	# Everything is worked out again from scratch: whoever fired has only just
	# settled back into cover.
	_offers_at = -1
	_apply_speed()


## The battle would not have the reaction asked for: the walk goes on, and the
## prompts with it.
func _on_refused(number: int, _why: String) -> void:
	if _asked != 0 and (number == _asked or number == 0):
		_asked = 0
		_firing = false
		_offers_at = -1
		_apply_speed()


func _hold(held: bool) -> void:
	if _held == held:
		return
	_held = held
	if held:
		_set_open(false)
		_set_deciding(false)
	# Whoever had a shot has it still.
	_offers_at = -1
	_apply_speed()


## Whether the mover is still on its way.
func _is_walking() -> bool:
	return is_instance_valid(_mover) and _mover.health > 0 and _walk != null and _walk.is_running()


## How far along the walk the mover is, in tiles.
func _along() -> float:
	var length := float(_tiles.size() - 1)
	return clampf(_walk.get_total_elapsed_time() / Battle.STEP_SECONDS, 0.0, length) if _is_walking() else length


## The tile of the walk the mover is nearest, by how many along it that is.
func _at() -> int:
	return clampi(floori(_along() + 0.5), 0, _tiles.size() - 1)


func _take_slow(tiles: Variant) -> void:
	_slow.clear()
	for at: int in tiles:
		_slow[at] = true


func _set_deciding(someone: bool) -> void:
	if _deciding != someone:
		_deciding = someone
		deciding_changed.emit(someone)


## Puts the camera back the way it was, if a reaction window moved it: back to
## following the enemy, or to where it was looking before.
func release_view() -> void:
	_framed.clear()
	_shut_for = 0.0
	if not _viewing:
		return
	_viewing = false
	if _camera_rig != null:
		_camera_rig.release_frame()


## Whether a reaction window is open.
func is_open() -> bool:
	return _open


## Works out the offers again once the mover reaches a new tile, and opens or
## closes the window to match. A squad member's own walk slows where the battle says
## another player may react to it.
func _refresh() -> void:
	if _ours or _decided or _firing:
		_set_deciding(_ours and not _decided and not _firing and _slow.has(_at()))
		_apply_speed()
		return
	var at := _at()
	if at == _offers_at:
		return
	_offers_at = at
	_offers = _find_offers()

	if _offers.is_empty():
		_set_open(false)
	elif not _open:
		for member: Unit in _offers:
			if not _passed.has(member):
				_set_open(true)
				break
	if _open:
		_show_offers()


## Lets the view go once the window has been shut [member release_delay]
## seconds with the walk still going, which a tile out of sight is not.
func _release_when_shut() -> void:
	if not _viewing or _open:
		_shut_for = 0.0
		return
	_shut_for += get_process_delta_time()
	if _shut_for >= release_delay:
		release_view()


## Everyone who could fire at the mover from where they are, holding their
## reaction for it. They have to see it where it stands: it is on the move,
## not leaning out of anything. It is taken to stand on the tile it is nearest, as
## the battle takes it.
func _find_offers() -> Dictionary:
	var offers := {}
	var line_of_sight := LineOfSight.new(_grid.board)
	_mover.state.pinned = _grid.tile_position(_tiles[_at()])
	for member in _ready_to_react():
		var shot: Variant = line_of_sight.find_shot(member.state, _mover.state, false)
		if shot != null:
			var aimed := shot as LineOfSight.Shot
			offers[member] = Offer.new(aimed, HitChance.for_shot(member.state, aimed, true))
	_mover.state.pinned = null
	return offers


## The squad members who would fire at the mover if they saw it: on overwatch,
## holding their reaction, with a round, and with a key to fire them.
func _ready_to_react() -> Array[Unit]:
	var reacting: Array[Unit] = []
	for index in mini(_squad.members.size(), FIRE_ACTIONS.size()):
		var member := _squad.members[index]
		if member.overwatching and member.reaction_available and member.can_fire():
			reacting.append(member)
	return reacting


## Puts up a prompt for every offer, and frames them and the mover.
func _show_offers() -> void:
	var prompts: Array[ReactionPrompts.Prompt] = []
	var offered := _offered()
	# The one picked out may have died since: a typed array will not take it.
	if not is_instance_valid(_focus) or not offered.has(_focus):
		_focus = offered[0] if not offered.is_empty() else null
	for member: Unit in _offers:
		var key := str(_squad.members.find(member) + 1)
		var offer: Offer = _offers[member]
		var prompt := ReactionPrompts.Prompt.new(member, key, offer.estimate.chance)
		prompt.focused = member == _focus
		prompts.append(prompt)

	if _prompts != null:
		_prompts.show_prompts(prompts)
	# Everyone in it seen, as far as one floor can show them all: the mover,
	# everyone with a prompt, and, as the view first opens, whoever could fire
	# further along the walk ([method CombatGrid.show_floor_of]).
	var seen: Array[Vector3] = [_mover.global_position]
	for member: Unit in _offers:
		seen.append(member.global_position)
	if not _viewing:
		for member in _watchers(_rest_of_walk()):
			seen.append(member.global_position)
	_grid.show_floor_of(seen)
	_frame_view()


## Frames the mover, the rest of its walk and everyone who could fire at it
## on the way, once, as the camera takes up the view; then frames it again only
## to take in someone with a shot it did not foresee, so it only ever widens.
func _frame_view() -> void:
	if _camera_rig == null:
		return
	var wanted: Array[Vector3] = []
	for member: Unit in _offers:
		wanted.append_array(_body_points(member))
	if not _viewing:
		var rest := _rest_of_walk()
		for point in rest:
			wanted.append_array(CameraRig.standing(point))
		for member in _watchers(rest):
			wanted.append_array(_body_points(member))
	var grew := false
	for point in wanted:
		if not _framed.has(point):
			_framed[point] = true
			grew = true
	if not grew:
		return
	var points: Array[Vector3] = []
	points.assign(_framed.keys())
	_camera_rig.frame(points, camera_pitch)
	_viewing = true


## Where the mover is, and every point of its walk still ahead of it.
func _rest_of_walk() -> Array[Vector3]:
	var rest: Array[Vector3] = [_mover.global_position]
	for tile in _tiles.slice(maxi(_at(), 1)):
		rest.append(_grid.tile_position(tile))
	return rest


## Everyone ready to react who will see the mover on one of [param rest], the
## rest of its walk, where [method _find_offers] will find them a shot.
func _watchers(rest: Array[Vector3]) -> Array[Unit]:
	var line_of_sight := LineOfSight.new(_grid.board)
	var watchers: Array[Unit] = []
	for member in _ready_to_react():
		for point in rest:
			if line_of_sight.watches(member.state, _grid.tile_at(point)):
				watchers.append(member)
				break
	return watchers


## Everyone with a shot on offer, in squad panel order: the order the gamepad
## moves its pick through.
func _offered() -> Array[Unit]:
	var offered: Array[Unit] = []
	for member in _squad.members:
		if _offers.has(member):
			offered.append(member)
	return offered


## Picks out the prompt [param step] along from the one picked out, wrapping
## round.
func _move_focus(step: int) -> void:
	var offered := _offered()
	if offered.is_empty():
		return
	var at := offered.find(_focus) if is_instance_valid(_focus) else -1
	_focus = offered[posmod(at + step, offered.size())] if at >= 0 else offered[0]
	_show_offers()


## Opens or closes the window: the walk's speed and the prompts.
func _set_open(open: bool) -> void:
	if _open == open:
		return
	_open = open
	if not open and _prompts != null:
		_prompts.clear()
	_apply_speed()


## Sets the walk's speed for the state the window is in: held still while a
## shot plays out, slowed while the window is open.
func _apply_speed() -> void:
	if _walk == null or not _walk.is_valid():
		return
	if _firing or _held:
		_walk.set_speed_scale(0.0)
	elif _open or (_ours and not _decided and _slow.has(_at())):
		_walk.set_speed_scale(Battle.SLOW)
	else:
		_walk.set_speed_scale(1.0)


## Has [param member] take its offered shot at the mover, at the odds its prompt
## shows. The mover is held still until the shot has played out
## ([method _play_reaction]), or the battle will not have it.
func _fire(member: Unit) -> void:
	var offer: Offer = _offers[member]
	_firing = true
	_apply_speed()
	_asked_odds = offer.estimate
	_asked = _match.order({
		"kind": "react", "walk": _told_by, "unit": member.id, "along": _along(), "chance": offer.estimate.chance,
	})
	# The prompts are no use while the shot plays out: nothing else can fire.
	if _prompts != null:
		_prompts.clear()


## Points spanning [param unit] from its feet to the top of its head, for
## framing the whole of it.
func _body_points(unit: Unit) -> Array[Vector3]:
	return CameraRig.standing(unit.global_position)
