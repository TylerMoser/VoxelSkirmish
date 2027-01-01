## Walks, and reactions to them: the squad's to an enemy's, and another player's to
## the squad's.
##
## Every walk the [Battle] tells of is played here ([method walk]). Reactions never
## go off on their own. While an enemy walks where squad members on overwatch can
## see it, or next to one with Bladestorm ([method Combatant.can_bladestorm]), a reaction window
## is open: the walk drops to [constant Battle.SLOW] of
## its speed, the camera pulls up to look down on the enemy, the rest of its walk
## and everyone who could fire at it or strike it on the way, and each of them who may now
## gets a prompt with the odds of it. The player picks their moment, or lets it
## pass:
##
##   Fire     - 1 to 6: the squad member in that place on the squad panel. Or click their
##              odds. 7, 8, 9, -, = and Backspace for the strike of one who may do either.
##   Continue - 0, or click it: the walk carries on at normal speed, no one fires.
##
## With the gamepad one of the prompts is picked out, the first in squad panel
## order to start with:
##
##   Fire     - A: the one picked out.
##   Choose   - LB / RB: pick out the one before or after it.
##   Continue - B.
##
## [b]There are only so many seconds to choose[/b], [constant Battle.REACTION_SECONDS],
## counted down by a [ReactionNotice]; once they are up it is let pass, as if with 0.
## They start as the window opens, and start again when someone else gets a shot, and
## for whoever is left once a reaction has been fired. And the player always gets all
## of them: a walk about to leave the sight of anyone who has yet to say, or to end
## there, stops just short of it until they have, or the time is up
## ([method ReactionWatch.stops_at]).
##
## Firing or striking spends one of that member's reactions: with another left they may do
## it again. The enemy is held where it stands while it plays out, then the walk
## carries on, unless they were knocked off it. Whoever lets it pass gets no other
## chance at that walk while they go on seeing it, but does if it leaves their sight and
## comes back, and at the next one: the player can hold their fire for a better moment.
## The window closes when no one is left with anything to say.
##
## The view is framed once, as the window opens: who could fire is known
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
## Who may react on which tile the battle says as the walk starts ([ReactionWatch]). The
## shot they have there, and its odds, are worked out here, by the same rules on the
## same ground as the battle has, so a prompt never waits on the line to it. The
## choice is only asked for: the battle is told who fires and how far along the walk
## ([code]react[/code]), or that the player lets it pass ([code]pass[/code]), checks
## it, and says what came of it.
##
## [b]In a battle with another player it goes the other way as well[/b]: a squad member
## walking in sight of their overwatch slows and stops at just the same places, by the
## same [ReactionWatch], with the notice saying that they are choosing. Their game may
## be a little behind, so it says as each of their windows opens ([code]choosing[/code]),
## and only then are the seconds counted here. Nothing is let pass when the time is up:
## it is theirs to say, and the walk goes no further than it may until the battle passes
## it on.
##
## [b]In the fog of war[/b] an enemy's walk is only watched where the squad sees it
## ([method part_seen]): up to where it comes into view it is walked at once
## ([method skip]), and so is all of it past where it was last in view. Nobody reacts to
## it there, since whoever has a shot sees it. Another player's unit that fires at the
## squad from out of the fog is shown while it does ([method Playback.bring_out]).
##
## [b]None of it goes by whose turn it is[/b]. Anything that has an enemy walk on the
## player's own turn opens the same window, whatever they were lining up put away for as
## long as it takes ([member ActionController.interrupted]).
##
## The walk is moved here, a frame at a time ([method _advance]), and not left to its
## tween: a slow frame would carry it past the end of a window, or over a short one
## whole.
class_name Reactions
extends Node

## How far short of the last tile anyone waits on a walk stops for them, in tiles.
const STOP_SHORT := 0.01
## Seconds an enemy who fired out of the fog of war is there to be looked at after.
const LINGER_SECONDS := 0.35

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
@export var director_path: NodePath = ^"../CameraDirector"


## A shot or a strike a squad member could make as a reaction, and its odds. The odds are
## worked out once, when the enemy reaches the tile: they are what the prompt shows,
## and what the battle has to agree to before it rolls them.
class Offer:
	## Who it is of in the walk's watch: the member's id, or below zero for a strike.
	var id := 0
	var unit: Unit
	## The shot, or null for a strike, with the melee weapon at [member blade].
	var shot: LineOfSight.Shot
	var blade := 0
	var estimate: HitChance.Estimate
	## Which of the member's own offers it is, 0 for the first or the only one.
	var option := 0

	func is_strike() -> bool:
		return id < 0


var _squad: PlayerSquad
var _grid: CombatGrid
var _camera_rig: CameraRig
var _prompts: ReactionPrompts
var _notice: ReactionNotice
## The other reactions there are, sharing the prompts and the notice: to an attack as it lands, to what somebody
## is about to do, and to one's own shot having missed.
var shields := ShieldReactions.new()
var first := FirstFire.new()
var again := ShootAgain.new()
## Shows a reaction's shot from close to. Null in a scene without one.
var _director: CameraDirector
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
## How far along them it is, in tiles, and the one it is on: the nearest, as the battle
## takes it.
var _along := 0.0
var _tile := 0
## The last of them the player is shown it on: past there it is walked at once.
var _last_seen := 0
## The number of the message that told of the walk, which a reaction to it goes by.
var _told_by := 0
## Whether it ends sooner than it was to, someone having been knocked into its way
## ([method _end_walk_at]).
var _ends_early := false
## Whether it is one of the squad, so that it is someone else who may react.
var _ours := false
## Who may yet react to it on each tile, and that as the battle last said, for when it
## will not have what the player said since.
var _watch := ReactionWatch.new()
var _told_watch := ReactionWatch.new()
## Those the window has been up for, by id, as a set, and seconds left for them to
## choose. Anyone else turning up starts it again.
var _choosing := {}
var _left := 0.0
## Which window it is, as both games know it ([member MatchClient.choosing]): the walk's
## number, the tile whoever was new to it saw the walk come to, or -1 for whoever was
## left after a shot, and how many shots there have been at it.
var _number := 0
var _trigger := 0
var _shot_at := 0
var _after_shot := false
## The number of the last thing the player said about the walk, until the battle has
## answered it. What it says of an earlier one is out of date.
var _asked := 0
## Whether the battle has yet to say who may react after a shot: nothing moves until it
## has.
var _untold := false
## Whether the battle has said how the walk ends: there is no more reacting to it.
var _decided := false
## Whether the walk is stopped where it is, the walker's player having dropped out in
## the middle of it: the battle takes no reaction to it until they are back, and it
## must not get past anyone meanwhile.
var _held := false
## Every reaction the squad could make to the mover where it stands right now, in squad panel
## order, a member's shot before their strike.
var _offers: Array[Offer] = []
## The tile they were worked out for and whose they are, so it is done once for each.
## Empty to do it again.
var _offers_for := []
## Whether the window is open: the walk slowed, and the player, or another, choosing.
var _open := false
## True from the moment a squad member is told to fire until the shot has played out,
## or the battle has refused it.
var _firing := false
## The odds it was told to at.
var _asked_odds: HitChance.Estimate
## Whether the camera is on the reaction view, and so needs handing back.
var _viewing := false
## Every point the view has framed since the camera took it up, as a set: it is
## framed again only when a point is added, so it only ever widens.
var _framed := {}
## Seconds the window has been shut while the camera still holds the view.
var _shut_for := 0.0
## The offer the gamepad has picked out, by its [member Offer.id], or 0: A takes it.
var _focus := 0
var _overlay: ShotOverlay


# There from the first: the [TurnManager] readies ahead of this and hands them on.
func _init() -> void:
	add_child(shields)
	add_child(first)
	add_child(again)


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
	else:
		_prompts.picked.connect(_on_prompt_picked)
		_prompts.passed.connect(_on_prompt_passed)
		_notice = ReactionNotice.new()
		# The HUD is still adding its own children.
		_prompts.get_parent().add_child.call_deferred(_notice)
	_overlay = get_node_or_null(overlay_path) as ShotOverlay
	if _overlay == null:
		push_error("Reactions: no ShotOverlay at '%s'." % overlay_path)

	_director = get_node_or_null(director_path) as CameraDirector
	if _director == null:
		push_error("Reactions: no CameraDirector at '%s'." % director_path)
	_shots = ShotPlayback.new(_grid, _overlay, _director)
	_shots.step_out_seconds = step_out_seconds
	_shots.aim_seconds = aim_seconds
	_shots.player_fire = true
	_incoming = ShotPlayback.new(_grid, _overlay, _director)
	_incoming.step_out_seconds = step_out_seconds
	_incoming.aim_seconds = aim_seconds
	shields.set_up(_squad, _grid, _camera_rig, _director, _prompts, _notice)
	first.set_up(_squad, _grid, _camera_rig, _director, _prompts, _notice, _overlay, play_shot)
	again.set_up(_squad, _grid, _camera_rig, _director, _prompts, _notice)
	_shots.shields = shields
	_incoming.shields = shields


func _unhandled_input(event: InputEvent) -> void:
	if not _can_choose():
		return
	if event.is_action_pressed(&"reaction_continue"):
		get_viewport().set_input_as_handled()
		_let_pass()
		return
	if event.is_action_pressed(&"reaction_next") or event.is_action_pressed(&"reaction_previous"):
		get_viewport().set_input_as_handled()
		_move_focus(1 if event.is_action_pressed(&"reaction_next") else -1)
		return
	if event.is_action_pressed(&"reaction_fire"):
		get_viewport().set_input_as_handled()
		for offer in _offers:
			if offer.id == _focus:
				_fire(offer)
				return
		return
	var key := ReactionPrompts.pressed(event)
	if key.x >= 0:
		get_viewport().set_input_as_handled()
		if key.x < _squad.members.size():
			_fire_with(_squad.members[key.x], key.y)


## Whether there is a reaction for the player to choose: not another player's to the
## squad's walk, nor while one they chose is on its way or playing out.
func _can_choose() -> bool:
	return _open and not _ours and not _firing and not _untold


func _on_prompt_picked(unit: Unit, option: int) -> void:
	if _can_choose():
		_fire_with(unit, option)


## Takes the [param option]th of what [param unit] has on offer, if there is such a one.
func _fire_with(unit: Unit, option: int) -> void:
	for offer in _offers:
		if offer.unit == unit and offer.option == option:
			_fire(offer)
			return


func _on_prompt_passed() -> void:
	if _can_choose():
		_let_pass()


## Plays out the walk [param event] tells of, giving the squad the chance to react
## to an enemy's on the way, and another player theirs to the squad's. Await it: it
## returns once the walk is over and the battle has said so, or once the mover has
## fallen to a reaction and the shot that felled it has played out, with the camera let
## go. What is said of the walk while it goes on, each shot at it and each change in who
## may react, is taken from [param from_match] and played here, up to the message that
## it is over, which is left for the [TurnManager].
func walk(event: Dictionary, from_match: MatchClient, playback: Playback) -> void:
	_match = from_match
	_playback = playback
	_mover = _grid.unit(event.unit)
	if _mover == null:
		return
	_ours = _mover in _squad.members
	_tiles = [event.from]
	for tile: Vector3i in event.path:
		_tiles.append(tile)
	# Part of the way already, for a player just back in the battle.
	_tile = event.along
	_along = event.along
	var points: Array[Vector3] = []
	for tile in _tiles.slice(_tile + 1):
		points.append(_grid.tile_position(tile))
	_take_to_stand()
	_told_by = event.seq
	_number = event.number
	_ends_early = false
	_shot_at = 0
	_after_shot = false
	_decided = false
	_held = false
	_firing = false
	_untold = false
	_asked = 0
	_focus = 0
	_choosing.clear()
	_take_told(event.watch)
	_watch = _told_watch.copy()
	_last_seen = part_seen(event).y
	_walk = _mover.start_walk(
		points, Battle.STEP_SECONDS, false, _grid.vaults_along(_tiles[_tile], _tiles.slice(_tile + 1)))
	if _walk != null:
		_walk.set_speed_scale(0.0)
	if not _match.order_refused.is_connected(_on_refused):
		_match.order_refused.connect(_on_refused)

	# Polled rather than awaited: the tween never finishes if a reaction kills
	# the mover, and a shot in flight has to land before the walk is over.
	var said_over := false
	while true:
		await _hear()
		# With the server gone for good, nothing more will be said.
		if not _match.has_event() and _match.stage != MatchClient.Stage.BATTLE:
			_decide()
		if _decided and not _is_walking():
			break
		_hold(_match.is_held() and not _decided)
		if _held or get_tree().paused:
			pass
		elif _is_walking():
			_refresh()
			_count_down(get_process_delta_time())
			_advance(get_process_delta_time())
			_release_when_shut()
		elif not said_over and not _firing:
			# Seen to the end: there is no more this player could do about it.
			said_over = true
			_set_open(false)
			_match.played(event.seq)
		await get_tree().process_frame

	_set_open(false)
	_offers.clear()
	if is_instance_valid(_mover):
		_mover.state.pinned = null
	_mover = null
	_walk = null
	_tiles = []
	release_view()


## Which of the tiles of the walk [param event] tells of, the one it sets off from
## counted as the first, the player is shown whoever is walking on: the first and the
## last from where it has got to, all of them with no fog of war, or (-1, -1) for none.
func part_seen(event: Dictionary) -> Vector2i:
	var mover := _grid.unit(event.unit)
	var last: int = event.path.size()
	if _grid.fog == null or mover == null:
		return Vector2i(event.along, last)
	var seen := Vector2i(-1, -1)
	for at in range(event.along, last + 1):
		if _grid.fog.would_show(mover, event.path[at - 1] if at > 0 else event.from):
			seen = Vector2i(seen.x if seen.x >= 0 else at, at)
	return seen


## Has whoever walks in [param event] at tile [param at] of the way already, as nobody
## sees it get there, and returns what is left of the walk.
func skip(event: Dictionary, at: int) -> Dictionary:
	var way: Array = [event.from] + event.path
	for passed in range(event.along, at):
		_pass_glass(way[passed], way[passed + 1], false)
	_grid.unit(event.unit).global_position = _grid.tile_position(way[at])
	var left := event.duplicate()
	left.along = at
	return left


## Breaks the glass of any window between two tiles of a walk. Told of every one the
## walk crosses, and not left to be seen a frame at a time: the battle's ground loses it
## whoever is looking, and the map's has to be the same. Silent unless [param heard]:
## the sound of a walk the player is not shown would tell them of it.
func _pass_glass(from: Vector3i, to: Vector3i, heard: bool) -> void:
	if _grid.voxels != null:
		_grid.voxels.shatter_passing(from, to, heard)


## Plays what the battle has said about the walk so far: shots and strikes at it, who may still
## react to it, and that it is over.
func _hear() -> void:
	while _match.has_event() and not _decided:
		var event := _match.next_event()
		if event.has("along"):
			Playback.foretell(event, _grid)
		if FirstFire.is_for(event) and event.has("along"):
			_match.take_event()
			await _play_first(event if event.kind != "landed" else _playback.whole(event))
			_match.played(event.seq)
		elif ShootAgain.is_for(event) and event.has("along"):
			_match.take_event()
			await _play_again(event)
			_match.played(event.seq)
		elif event.kind in ["shot", "strike", "landed"] and event.has("along"):
			_match.take_event()
			# On its own, it is what is left of an attack made while this player was away.
			await _play_reaction(event if event.kind != "landed" else _playback.whole(event))
			_match.played(event.seq)
		elif event.kind == "pace":
			_match.take_event()
			_untold = false
			_take_told(event.watch)
			# Said of something the player has since said more about, it would open a
			# window again that they have already let go by.
			if _asked == 0 or event.get("answers", 0) == _asked:
				_asked = 0
				_watch = _told_watch.copy()
			await _playback.settle(event, _mover if is_instance_valid(_mover) else null)
			_match.played(event.seq)
		else:
			# "walked", or something that means there will be no such thing.
			_decide()


## There is no more reacting to the walk: what is left of it is walked.
func _decide() -> void:
	_decided = true
	_firing = false
	_untold = false
	_set_open(false)


## A reaction to the walk, or the mover's own to that, parrying a strike and striking back: the mover is
## held where it stood when it was attacked, until it has played out.
func _play_reaction(event: Dictionary) -> void:
	var attacker := _grid.unit(event.unit)
	var changed: Dictionary = event.get("changed", {})
	await _stop_at(event.along)
	first.release_view()
	var framed := false
	if attacker != null and is_instance_valid(_mover):
		if changed.has(attacker.id):
			attacker.start_reacting(
				changed[attacker.id], event.get("regained", {}).get(attacker.id, Vector2i.ZERO))
		_offers.assign(_offers.filter(func(offer: Offer) -> bool: return offer.unit != attacker))
		var ours := attacker in _squad.members
		var shot := _playback.shot_of(event) if event.kind == "shot" else null
		var target := _grid.unit(event.target if event.kind == "strike" else event.shot.target)
		if shot != null or (event.kind == "strike" and target != null):
			_playback.bring_out(event)
			if not ours and _camera_rig != null:
				framed = await _camera_rig.bring_all_into_view(
					_playback.ends_of(attacker, shot) if shot != null
					else _body_points(attacker) + _body_points(target))
			if shot != null:
				await play_shot(event, attacker, shot, _odds_shown(event) if ours else null)
			else:
				if _director != null:
					_director.roll(event, true)
				_mover.halt(true)
				await _playback.play(event, attacker, false)
				if is_instance_valid(_mover):
					_mover.halt(false)
				if _director != null:
					await _director.wrap()
	if event.kind == "strike" and event.pushed != null and is_instance_valid(_mover) and event.target == _mover.id:
		# Knocked off its way: that is as far as it gets.
		_mover.state.pinned = null
		_walk = null
	elif event.has("walk_ends") and is_instance_valid(_mover):
		_end_walk_at(event.walk_ends)
	await _playback.settle(event, _mover if _is_walking() else null)
	await _playback.let_back(LINGER_SECONDS)
	if framed:
		_camera_rig.release_frame()
	_asked_odds = null
	_go_on_after_attack()


## The odds the player had the shot [param event] tells of taken at.
func _odds_shown(event: Dictionary) -> HitChance.Estimate:
	return again.odds_shown(event) if event.get("again", false) else _asked_odds


## Has the walk stop [param along] its way, where somebody is about to do something about it, or has: what the player
## was asked of it is put away.
func _stop_at(along: float) -> void:
	if _prompts != null:
		_prompts.clear()
	if _notice != null:
		_notice.hide()
	# Another player may have fired at it further on than it is seen to have got.
	while _is_walking() and _along < along - 0.001:
		if not get_tree().paused:
			_step_to(minf(_along + get_process_delta_time() / Battle.STEP_SECONDS, along))
		await get_tree().process_frame
	_firing = true


## Plays a shot fired as a reaction, by [param shooter] as [param event] tells, at the odds in [param estimate], if the
## player was shown any.
func play_shot(event: Dictionary, shooter: Unit, shot: LineOfSight.Shot, estimate: HitChance.Estimate) -> void:
	if _director != null:
		_director.roll(event, true)
	var over := _grid.cell_center(LineOfSight.eye_cell(shot.target_tile))
	await (_shots if shooter in _squad.members else _incoming).play(
		shooter, shot, Ballistics.Outcome.told(event), estimate)
	if event.get("slipped", false) and _overlay != null:
		_overlay.flash_pickup(over, "Lightning Reflexes")
	if _director != null:
		await _director.wrap()


## Somebody is about to do something about the walk, or was, whom somebody else may shoot at first, or has
## ([FirstFire]): the walk is held where it is until it is known what comes of that.
func _play_first(event: Dictionary) -> void:
	await _stop_at(event.along)
	# What the player said of the walk last has been answered by this.
	_asked = 0
	await first.play(event, _mover if is_instance_valid(_mover) else null)
	await _playback.settle(event, _mover if _is_walking() else null)
	if event.kind == "undone":
		first.release_view()
		# As after an attack on it that came to nothing: the battle says next who may react now.
		if not event.goes_on:
			_go_on_after_attack()
	elif not is_instance_valid(_mover) or _mover.health <= 0:
		_set_open(false)
		_offers.clear()


## Whoever has missed the walker may shoot again there and then, or lets it be ([ShootAgain]): the walk is held where it is
## until it is known what comes of that.
func _play_again(event: Dictionary) -> void:
	await _stop_at(event.along)
	_asked = 0
	await again.play(event)
	await _playback.settle(event, _mover if _is_walking() else null)
	if event.kind == "undone":
		_go_on_after_attack()


## An attack on whoever is walking is over: the walk is over too, or goes on once the battle has said who may react to it
## now.
func _go_on_after_attack() -> void:
	_firing = false
	_asked = 0
	# A mover the shot felled goes no further: the window closes now, not when the walk
	# next looks, so nothing is fired at it in between.
	if not is_instance_valid(_mover) or _mover.health <= 0:
		_set_open(false)
		_offers.clear()
		return
	if _walk == null:
		_set_open(false)
		_offers.clear()
		_untold = true
		return
	# Everything is worked out again from scratch, once the battle has said who may
	# react now: whoever fired has only just settled back into cover. Whoever is left
	# has all their time again.
	_untold = true
	_choosing.clear()
	_shot_at += 1
	_after_shot = true
	_offers_for = []
	# The shot may have brought down what it was going to walk behind.
	_last_seen = part_seen({
		"unit": _mover.state.id, "from": _tiles[0], "path": _tiles.slice(1), "along": _tile,
	}).y


## The battle would not have what the player said last: the window is as it was, with
## the time that was left.
func _on_refused(number: int, _why: String) -> void:
	if _asked == 0 or (number != _asked and number != 0):
		return
	_asked = 0
	_firing = false
	_watch = _told_watch.copy()
	_offers_for = []


func _hold(held: bool) -> void:
	if _held == held:
		return
	_held = held
	if held:
		_set_open(false)
		# Whoever had a shot has it still, and all their time again.
		_choosing.clear()


## Whether the mover is still on its way.
func _is_walking() -> bool:
	return is_instance_valid(_mover) and _mover.health > 0 and _walk != null and _along < _tiles.size() - 1


## Takes what the battle says of who may yet react on which tile. For the squad's own
## reactions, only those with a key to fire them: nobody else can be asked.
func _take_told(tiles: Dictionary) -> void:
	_told_watch = ReactionWatch.new(tiles, _tiles.size() - 1)
	if not _ours:
		var able := _ready_to_react()
		for at: int in _told_watch.tiles.keys():
			_told_watch.let_pass(at, _told_watch.waiting(at).filter(func(id: int) -> bool: return not able.has(id)))


# --- Moving the walk on ----------------------------------------------------


## Moves the walk on by [param delta] seconds: slowly while the window is open, looking
## again at who may react on every tile it comes to, however short a frame it is there
## for, and stopping where it has to wait for them. Past the last tile the player sees it
## on, all of the rest at once.
func _advance(delta: float) -> void:
	while delta > 0.0 and _is_walking() and not _firing and not _untold:
		var last := _tiles.size() - 1
		# Where the next tile starts being the nearest, or the walk ends.
		var next := minf(_tile + 0.5, last)
		var stops := _open and _watch.stops_at(_tile)
		if stops:
			next -= STOP_SHORT
		var pace := (Battle.SLOW if _open else 1.0) / Battle.STEP_SECONDS
		if _tile > _last_seen:
			pace = INF
			if _camera_rig != null:
				_camera_rig.stop_following()
		if _along + delta * pace < next:
			_step_to(_along + delta * pace)
			return
		delta -= maxf(next - _along, 0.0) / pace
		_step_to(maxf(next, _along))
		if stops:
			return
		_refresh()


## Moves the mover to [param along] the walk.
func _step_to(along: float) -> void:
	var seconds := (along - _along) * Battle.STEP_SECONDS
	_along = along
	var was_on := _tile
	_tile = clampi(floori(along + 0.5), 0, _tiles.size() - 1)
	if _tile != was_on:
		_take_to_stand()
	for passed in range(was_on, _tile):
		_pass_glass(_tiles[passed], _tiles[passed + 1], _grid.shows(_mover))
	var over := not _is_walking()
	if over and not _ends_early:
		# To the end, and past any rounding: the tween has to finish.
		seconds += Battle.STEP_SECONDS
	_walk.set_speed_scale(1.0)
	_walk.custom_step(seconds)
	if over and _ends_early:
		# It has the rest of the way in it still.
		_walk.kill()
	if _walk.is_valid():
		# It moves nowhere but by this.
		_walk.set_speed_scale(0.0)


## The walk goes no further than its [param last]th tile: the mover has knocked whoever was striking at them
## on to the one after. If it has got there already, that is it.
func _end_walk_at(last: int) -> void:
	if last >= _tiles.size() - 1:
		return
	_tiles.resize(last + 1)
	_ends_early = true
	if _along < last:
		return
	# Between the two, it goes back to the one it is on.
	_mover.state.pinned = null
	if _walk != null:
		_walk.kill()
	_walk = null


## Has everything on the map take the mover to stand on the tile of the walk it is
## nearest, as the battle does, all the while it walks: halfway up a step its feet are in
## a cell it never stands in, and what sees it from there, or what it sees, is nothing to
## go by.
func _take_to_stand() -> void:
	_mover.state.pinned = _grid.tile_position(_tiles[_tile])


## Runs down the time there is to choose. The player's own runs out here, and lets the
## walk pass; another's is theirs to say, however late it is heard.
func _count_down(delta: float) -> void:
	if not _open or _firing or _untold:
		return
	if _ours and _match.choosing != [_number, _trigger, _shot_at]:
		# They have yet to get to it.
		return
	# In real seconds, as the battle counts them, however slowly anything is being shown.
	_left = maxf(_left - SlowMotion.unslowed(delta), 0.0)
	if _left <= 0.0 and not _ours:
		_let_pass()
	else:
		_show_time()


func _show_time() -> void:
	if _notice == null:
		return
	var total: float = _match.start.reaction_seconds
	if not _ours:
		var strikes := _offers.filter(func(offer: Offer) -> bool: return offer.is_strike()).size()
		_notice.show_ours(
			_left, total, "Choose a reaction",
			"%s, or let the enemy go by" % (
				"Fire" if strikes == 0 else "Strike" if strikes == _offers.size() else "Fire or strike"))
		return
	var choosing := _grid.board.combatant(absi(_choosing.keys()[0]))
	if choosing != null:
		_notice.show_theirs(_match.start.sides[choosing.side].name, _left, total)


## The player lets the walk pass, or has run out of time to do anything else: for all
## who might have fired, for as long as they go on seeing it.
func _let_pass() -> void:
	_asked = _match.order({"kind": "pass", "walk": _told_by, "along": _along})
	_watch.let_pass(_tile, _watch.waiting(_tile))
	_refresh()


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


## Whether a reaction window is open, or anything else is held for somebody to choose what they do about it.
func is_open() -> bool:
	return _open or shields.is_open() or first.is_open() or again.is_open()


## Opens or closes the window to match who may react where the mover is, and starts the
## time to choose again if anyone new may. For the squad's own reactions, works out the
## shots they have.
func _refresh() -> void:
	if _decided or _firing or _untold:
		return
	var offers_changed := not _ours and _find_offers()
	var waiting := _watch.waiting(_tile)
	if waiting.is_empty():
		_choosing.clear()
		_set_open(false)
		return
	var anyone_new := waiting.any(func(id: int) -> bool: return not _choosing.has(id))
	_choosing.clear()
	for id: int in waiting:
		_choosing[id] = true
	if anyone_new:
		_left = _match.start.reaction_seconds
		_trigger = -1 if _after_shot else _tile
		if not _ours and _match.is_online:
			_match.order({"kind": "choosing", "walk": _told_by, "trigger": _trigger, "shots": _shot_at})
	_after_shot = false
	_set_open(true)
	_show_time()
	if offers_changed:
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


## Works out the shot or the strike, and its odds, of everyone who may react to the mover where it is,
## and returns whether it had to: not if they were for this tile and these squad
## members already. They have to see it where it stands: it is on the move, not leaning
## out of anything.
func _find_offers() -> bool:
	var waiting := _watch.waiting(_tile).duplicate()
	if _offers_for == [_tile, waiting]:
		return false
	_offers_for = [_tile, waiting]
	_offers.clear()
	var line_of_sight := LineOfSight.new(_grid.board)
	for member in _squad.members:
		for id: int in [member.id, -member.id]:
			if not waiting.has(id):
				continue
			waiting.erase(id)
			var offer := _offer_of(id, member, line_of_sight)
			if offer != null:
				offer.option = 1 if not _offers.is_empty() and _offers[-1].unit == member else 0
				_offers.append(offer)
			else:
				_let_go_of(id)
	for id: int in waiting:
		_let_go_of(id)
	return true


## The battle says [param id] may react to the mover where it is, and there is nothing they could do here.
## Never seen to happen: the battle and the map would have to disagree.
func _let_go_of(id: int) -> void:
	push_warning("Reactions: the battle says unit %d may react, but it has nothing to do it with." % id)
	_watch.let_pass(_tile, [id])


## What [param member] has to offer against the mover where it is, as [param id] in the walk's watch:
## a shot, or a strike with the melee weapon in its hands. Null for none.
func _offer_of(id: int, member: Unit, line_of_sight: LineOfSight) -> Offer:
	var offer := Offer.new()
	offer.id = id
	offer.unit = member
	if offer.is_strike():
		if not Tactics.is_next_to(_grid.board.tile_at(member.state.position), _tiles[_tile]):
			return null
		offer.blade = member.state.drawn_blade
		offer.estimate = HitChance.for_strike(line_of_sight, member.state, _mover.state, offer.blade)
		return offer
	offer.shot = line_of_sight.find_shot(member.state, _mover.state, false)
	if offer.shot == null:
		return null
	offer.estimate = HitChance.for_shot(line_of_sight, member.state, offer.shot, true)
	return offer


## The squad members who would react to the mover if they could, as the walk's watch has them: on overwatch,
## holding a reaction, with a round, or ready to strike whoever comes next to them; and with a key to do it.
func _ready_to_react() -> Array[int]:
	var ready: Array[int] = []
	for index in mini(_squad.members.size(), ReactionPrompts.KEYS.size()):
		var member := _squad.members[index]
		if member.overwatching and member.reactions > 0 and member.can_fire():
			ready.append(member.id)
		if member.state.can_bladestorm():
			ready.append(-member.id)
	return ready


## Puts up a prompt for every offer, and frames them and the mover.
func _show_offers() -> void:
	var prompts: Array[ReactionPrompts.Prompt] = []
	if not _offers.any(func(offer: Offer) -> bool: return offer.id == _focus):
		_focus = _offers[0].id if not _offers.is_empty() else 0
	for offer in _offers:
		var prompt := ReactionPrompts.Prompt.new(
			offer.unit, offer.option, ReactionPrompts.key_of(_squad.members.find(offer.unit), offer.option),
			offer.estimate)
		var has_both := _offers.any(func(other: Offer) -> bool: return other.id == -offer.id)
		prompt.before = "Strike" if offer.is_strike() else "Shoot" if has_both else ""
		prompt.after = offer.estimate.ruled_out
		prompt.focused = offer.id == _focus
		prompts.append(prompt)

	if _prompts != null:
		_prompts.show_prompts(prompts)
	# Everyone in it seen, as far as one floor can show them all: the mover,
	# everyone with a prompt, and, as the view first opens, whoever could fire
	# further along the walk ([method CombatGrid.show_floor_of]).
	var seen: Array[Vector3] = [_mover.global_position]
	for offer in _offers:
		seen.append(offer.unit.global_position)
	if not _viewing:
		for member in _yet_to_react():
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
	for offer in _offers:
		wanted.append_array(_body_points(offer.unit))
	if not _viewing:
		for point in _rest_of_walk():
			wanted.append_array(CameraRig.standing(point))
		for member in _yet_to_react():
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


## Where the mover is, and every point of its walk still ahead of it, as far as the
## player sees it go.
func _rest_of_walk() -> Array[Vector3]:
	var rest: Array[Vector3] = [_mover.global_position]
	for tile in _tiles.slice(maxi(_tile, 1), _last_seen + 1):
		rest.append(_grid.tile_position(tile))
	return rest


## Everyone who may react to the mover on what is left of its walk, this tile included.
func _yet_to_react() -> Array[Unit]:
	var units: Array[Unit] = []
	for id: int in _watch.still_to_come(_tile):
		var member := _grid.unit(absi(id))
		if member != null and not units.has(member):
			units.append(member)
	return units


## Picks out the prompt [param step] along from the one picked out, wrapping
## round.
func _move_focus(step: int) -> void:
	if _offers.is_empty():
		return
	var ids := _offers.map(func(offer: Offer) -> int: return offer.id)
	_focus = ids[posmod(maxi(ids.find(_focus), 0) + step, ids.size())]
	_show_offers()


## Opens or closes the window: the prompts, and the notice with the time left.
func _set_open(open: bool) -> void:
	if _open == open:
		return
	_open = open
	if not open:
		_offers_for = []
		if _prompts != null:
			_prompts.clear()
		if _notice != null:
			_notice.hide()
		return
	if _ours:
		return
	Sounds.play(&"reaction_open")
	if _match.is_online:
		# Nothing stops for a menu there, and the choice would be gone unseen behind it.
		PauseMenu.close()
		if UnitInfoScreen.showing != null:
			UnitInfoScreen.showing.close()


## Has [param offer] made at the mover, at the odds its prompt
## shows. The mover is held still until it has played out
## ([method _play_reaction]), or the battle will not have it.
func _fire(offer: Offer) -> void:
	_firing = true
	_asked_odds = offer.estimate
	var order := {"kind": "react", "walk": _told_by, "unit": offer.unit.id, "along": _along}
	if offer.is_strike():
		order["blade"] = offer.blade
		order["chance"] = offer.estimate.chance
	else:
		order["odds"] = offer.estimate.odds
	_asked = _match.order(order)
	# Neither is any use while the shot plays out: nothing else can fire.
	if _prompts != null:
		_prompts.clear()
	if _notice != null:
		_notice.hide()


## Points spanning [param unit] from its feet to the top of its head, for
## framing the whole of it.
func _body_points(unit: Unit) -> Array[Vector3]:
	return CameraRig.standing(unit.global_position)
