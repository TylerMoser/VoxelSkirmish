## Plays the battle out on the map: takes what the [Battle] says has happened, one
## message at a time and in the order it says it ([MatchClient]), and shows each
## before the next, whether it was the player's doing, the computer's or another
## player's. It decides nothing. The battle may be in this same game, or across a
## network; there is no difference here but how long an answer takes.
##
## The player's turn ends once every squad member has spent all their
## actions, or early by holding Shift for [member end_turn_hold_time]
## seconds, or, in a battle with another player, once its time is up.
## On anyone else's turn their units act one at a time, the camera bringing each
## into view before it acts, keeping it there as it walks, and showing both ends of
## each of its shots, as XCOM 2's does: it moves only for an enemy, a walk or a
## shot not in view already ([method CameraRig.bring_into_view],
## [method CameraRig.follow], [method CameraRig.bring_all_into_view]). A turn
## that opens with a shot is brought into view by framing the shot, in one move.
## An enemy is seen before it acts, wherever it walks or steps out to shoot from,
## and so is the squad member it shoots at, and the one selected as the player's
## turn starts: the floor changed to show any hidden with what is cut away or
## lost inside a house ([method CombatGrid.show_floor_of]).
##
## In the fog of war ([FogOfWar]) only what the squad sees of all that is shown, and the
## camera goes nowhere the player sees nothing: what an enemy does out of sight takes no
## time at all, and of a walk only the part in sight is watched, from where the enemy
## comes into view ([method Reactions.part_seen]). An attack is the exception, as it is
## in XCOM 2: whoever makes it is shown while it plays out, wherever they are, and gone
## again after ([method Playback.bring_out]).
##
## Walks go through [Reactions], which gives squad members on overwatch their
## chance to fire at an enemy on the way, and everything else a unit does through
## [Playback]. An action the player takes waits until what came of it has been
## played ([method ActionController.carry_out]), and so does the battle before the
## computer's next one: it is told as each message is over
## ([method MatchClient.played]). The camera is handed back from any reaction view
## once each enemy's turn is over.
##
## The battle says when it is over and what it came to: won, lost, drawn or given
## up. "Victory" or "Defeat" is then announced, the gold the survivors' skills found
## called over their heads and every coin a win pays for taken up
## ([method Coins.sweep]), what the battle came to shown ([BattleReportScreen]),
## and the game goes back to the main menu the battle was started from (see
## [method Campaign.end_battle]). The side left standing cheers while the banner is
## up. A battle opened on its own stays open, over. A forfeited battle pays
## nothing and stops at once, and is left once its report has been seen; one the
## game is closed on is simply left. If the server goes for good in the middle of
## it, whoever is left has won.
##
##   End turn - hold Shift, or View on the gamepad. Letting go, or pressing
##              any other key or button, cancels.
class_name TurnManager
extends Node

enum Side { PLAYER, ENEMY }

signal turn_started(side: Side)
## Progress of the end-turn hold, from 0 to 1. 0 also means not holding.
signal end_turn_hold_changed(progress: float)

const BANNERS := {
	Battle.Outcome.WON: "Victory", Battle.Outcome.LOST: "Defeat", Battle.Outcome.DRAWN: "Draw",
	Battle.Outcome.FORFEITED: "Forfeited",
}

## Seconds those who die where they lie are looked at, going to pieces, and the color of how near to that the rest are.
const DEATH_SECONDS := 1.1
## How many tiles ahead of the squad the camera starts over ([method _look_from_our_end]).
const LOOK_AHEAD := 5.0
const DYING_COLOR := Color(1.0, 0.42, 0.36)

@export var enemy_group := &"enemies"
@export var end_turn_hold_time := 1.0

@export_group("Enemy pacing")
## Pause after the camera arrives on an enemy and after each of its actions.
@export var enemy_action_pause := 0.35
## How long an enemy's sight line hangs there before its shot goes off, so
## the player can see where the fire is coming from.
@export var enemy_aim_seconds := 0.45

@export_group("Nodes")
@export var squad_path: NodePath = ^"../PlayerSquad"
@export var controller_path: NodePath = ^"../ActionController"
@export var grid_path: NodePath = ^"../CombatGrid"
@export var camera_rig_path: NodePath = ^"../CameraRig"
@export var banner_path: NodePath = ^"../HUD/TurnBanner"
@export var overlay_path: NodePath = ^"../HUD/ShotOverlay"
@export var reactions_path: NodePath = ^"../Reactions"
@export var coins_path: NodePath = ^"../Coins"
@export var hud_path: NodePath = ^"../HUD"
@export var director_path: NodePath = ^"../CameraDirector"

var side := Side.PLAYER
## How the battle went, once that has been played. No turn starts or ends after
## it is decided.
var outcome := Battle.Outcome.UNDECIDED

var _match: MatchClient
var _squad: PlayerSquad
var _controller: ActionController
var _grid: CombatGrid
var _camera_rig: CameraRig
var _banner: TurnBanner
var _reactions: Reactions
var _coins: Coins
var _playback: Playback
var _overlay: ShotOverlay
## Shows attacks from close to. Null in a scene without one: all is seen from above.
var _director: CameraDirector
## Whether a message is being played out.
var _playing := false
## The enemy acting, by its id; 0 between them.
var _acting := 0
## The number of the order that what is being played answers, until there is no more of it to come: a
## walk goes on until the battle says it is over, or the strike at the end of it has been struck, and
## a strike that is parried until whoever did has struck back.
var _answering := 0
## Whether the camera is framing the shots that followed from one ([method _play_following]).
var _framed_for_more := false
## Whether anything of the walk being played was seen.
var _walk_seen := false
## Whether the player has been shown what the battle came to.
var _reported := false

var _hold := 0.0
## Set when another key is pressed during a hold, so Shift+Tab and the like
## never end the turn, and once a hold has ended one: still held as the next
## begins, it would end that too. Cleared once Shift is released.
var _hold_spoiled := false


func _ready() -> void:
	_squad = get_node_or_null(squad_path) as PlayerSquad
	_controller = get_node_or_null(controller_path) as ActionController
	_grid = get_node_or_null(grid_path) as CombatGrid
	_camera_rig = get_node_or_null(camera_rig_path) as CameraRig
	_banner = get_node_or_null(banner_path) as TurnBanner
	# The overlay only draws enemy fire and calls gold found, so a scene
	# without one still plays.
	_overlay = get_node_or_null(overlay_path) as ShotOverlay
	if _overlay == null:
		push_error("TurnManager: no ShotOverlay at '%s'." % overlay_path)
	_reactions = get_node_or_null(reactions_path) as Reactions
	_coins = get_node_or_null(coins_path) as Coins
	if _coins == null:
		push_error("TurnManager: no Coins at '%s'." % coins_path)
	_match = _squad.client if _squad != null else null
	if (
		_match == null or _controller == null or _grid == null or _camera_rig == null or _banner == null
		or _reactions == null
	):
		push_error("TurnManager: missing a node it depends on, or a battle to play.")
		set_process(false)
		return

	_director = get_node_or_null(director_path) as CameraDirector
	if _director == null:
		push_error("TurnManager: no CameraDirector at '%s'." % director_path)
	_playback = Playback.new(_grid, _overlay, get_parent(), _director)
	_playback.set_aim_seconds(enemy_aim_seconds)
	_playback.use_shields(_reactions.shields)
	_reactions.shields.listen(_match)
	_reactions.first.listen(_match, _playback)
	_reactions.again.listen(_match, _playback)
	_match.order_refused.connect(_controller.on_refused)
	_match.abandoned.connect(_on_abandoned)
	# Until a turn is played, nobody can act.
	_controller.enabled = false
	var ground := get_parent() as Battlefield
	if _match.is_online or (ground != null and ground.layout != null):
		_look_from_our_end()
	if _match.is_online:
		var hud := get_node_or_null(hud_path)
		if hud != null:
			hud.add_child(MatchStatus.new(_match, _reactions))
	_match.played(_match.start.seq)
	if _match.start.turn >= 0 and _match.result.is_empty():
		# Back in a battle already begun: its turn is not told again.
		_take_up_turn.call_deferred()


## A battle is on while the turn manager is in the tree, so the pause menu
## holds equipment still (see [member Campaign.in_mission]). As it leaves,
## however the battle went, what is left of the roster is mended and saved.
func _enter_tree() -> void:
	Campaign.in_mission = true


func _exit_tree() -> void:
	Campaign.in_mission = false
	Campaign.settle_battle()


func _input(event: InputEvent) -> void:
	# Any other key or gamepad button pressed during the hold spoils it.
	var pressed := (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed()
	if pressed and not event.is_echo() and not event.is_action(&"end_turn"):
		if Input.is_action_pressed(&"end_turn"):
			_hold_spoiled = true


func _process(delta: float) -> void:
	if not Input.is_action_pressed(&"end_turn"):
		_hold_spoiled = false
	var holding := (
		side == Side.PLAYER
		and not is_over()
		and Input.is_action_pressed(&"end_turn")
		and not _hold_spoiled
		and not InputDevice.menu_up
		and not _controller.is_closed()
	)
	_set_hold(_hold + delta if holding else 0.0)
	if _hold >= end_turn_hold_time:
		_hold_spoiled = true
		end_player_turn()

	if _match.has_given_up and not _match.result.is_empty():
		_stop_here(_match.result)
	elif not _playing and not is_over() and _match.has_event():
		_play_next()


## Ends the player's turn: the battle says whose is next.
func end_player_turn() -> void:
	if side != Side.PLAYER or _controller.busy or _controller.interrupted or is_over():
		return
	_set_hold(0.0)
	_controller.deactivate()
	await _controller.carry_out({"kind": "end_turn"})
	_controller.busy = false


## Whether the battle has been decided, one way or the other.
func is_over() -> bool:
	return outcome != Battle.Outcome.UNDECIDED


# --- Playing the battle out ------------------------------------------------


func _play_next() -> void:
	_playing = true
	var event := _match.take_event()
	if event.kind == "landed":
		event = _playback.whole(event)
	var answers: int = event.get("answers", 0)
	_controller.interrupted = _cuts_in(event)
	if event.kind == "turn":
		# Refused already, or about to be: an order given as its time ran out.
		while _controller.busy and answers == 0:
			await get_tree().process_frame
	else:
		# What it cost is spent as it starts to be seen.
		var changed: Dictionary = event.get("changed", {})
		var regained: Dictionary = event.get("regained", {})
		for id: int in changed:
			var unit := _grid.unit(id)
			if unit != null:
				unit.take_actions(changed[id], regained.get(id, Vector2i.ZERO))
		Playback.foretell(event, _grid)
	_controller.on_begun(answers)
	if not FirstFire.is_for(event) and not ShootAgain.is_for(event):
		_reactions.first.release_view(side == Side.PLAYER)
	match event.kind:
		"turn":
			await _play_turn(event)
		"over":
			_play_over(event)
			return
		"pace":
			# Of a walk that was on its way as the player came back to the battle.
			await _playback.settle(event)
		"walked":
			await _playback.settle(event)
			if _grid.unit(event.unit) != null and event.unit == _acting and _walk_seen:
				await _pause()
		_:
			if FirstFire.is_for(event):
				await _play_first(event)
			elif ShootAgain.is_for(event):
				await _play_again(event)
			else:
				await _play_deed(event)
	_match.played(event.seq)
	if _controller.awaits(answers):
		_answering = answers
	if not event.get("goes_on", event.kind == "walk"):
		if _framed_for_more:
			_framed_for_more = false
			_camera_rig.release_frame(side == Side.PLAYER)
		_controller.interrupted = false
		_controller.on_played(_answering)
		_answering = 0
	_playing = false


## Whether [param event] is something happening on the player's own turn that they did
## not order: an enemy's doing, or a walk of their own they are back in the middle of.
## They can do nothing else until it is over, but react.
func _cuts_in(event: Dictionary) -> bool:
	if not _controller.enabled or not event.has("unit"):
		return false
	var unit := _grid.unit(event.unit)
	return not _controller.busy or (unit != null and not unit in _squad.members)


## Somebody is about to do something, or was, before which somebody else may fire, or has ([FirstFire]).
func _play_first(event: Dictionary) -> void:
	var unit := _grid.unit(event.unit)
	if event.kind == "about" and unit != null and not unit in _squad.members:
		# The camera comes to them now, and has no need to again as they do it.
		_reactions.release_view()
		_acting = event.unit
	await _reactions.first.play(event)
	await _playback.settle(event)
	if event.kind != "undone":
		return
	_reactions.first.release_view(side == Side.PLAYER)
	if not event.goes_on:
		if side != Side.PLAYER:
			await _pause()
		_playback.let_back()


## Somebody has missed, and may shoot again there and then, or lets it be ([ShootAgain]).
func _play_again(event: Dictionary) -> void:
	await _reactions.again.play(event)
	await _playback.settle(event)
	if event.kind == "undone" and not event.goes_on and side != Side.PLAYER:
		await _pause()


## A shot that follows from another: by somebody it was asked of ([Assist]), or by whoever missed with that one
## ([ShootAgain]). It is a reaction in all but there being no walk, whoever's it is, and seen as one: both ends of it are
## framed, and that is let go only once there is no more to follow.
func _play_following(event: Dictionary, unit: Unit) -> void:
	var shot := _playback.shot_of(event)
	if shot != null:
		if _director != null:
			# From over the shoulder of whoever asked.
			_director.let_go()
		if event.changed.has(unit.id):
			unit.start_reacting(event.changed[unit.id], event.get("regained", {}).get(unit.id, Vector2i.ZERO))
		_framed_for_more = await _camera_rig.bring_all_into_view(_playback.ends_of(unit, shot)) or _framed_for_more
		var ours := unit in _squad.members
		await _reactions.play_shot(event, unit, shot, HitChance.Estimate.told(event.odds) if ours else null)
	await _playback.settle(event)
	if not event.get("goes_on", false):
		if side != Side.PLAYER:
			await _pause()
		await _playback.let_back(enemy_action_pause if side == Side.PLAYER else 0.0)


## Something a unit has done: the player's own played as they lined it up, anyone
## else's as something to watch.
func _play_deed(event: Dictionary) -> void:
	var unit := _grid.unit(event.unit)
	if unit == null:
		await _playback.settle(event)
		return
	# Before the camera goes to them.
	_playback.bring_out(event)
	if event.kind == "shot" and (event.has("assists") or event.has("again")):
		await _play_following(event, unit)
		return
	if event.get("reaction", false):
		# Struck back at somebody they have just parried, all in view already.
		await _play_filmed(event, unit, false)
		await _playback.settle(event)
		if not event.goes_on:
			await _pause()
			_playback.let_back()
		return
	if unit in _squad.members:
		if event.kind == "walk":
			_camera_rig.go_up_to(_grid.tile_position(event.path.back()))
			await _reactions.walk(event, _match, _playback)
		else:
			await _play_filmed(event, unit, true)
			await _playback.settle(event)
			if not event.get("goes_on", false):
				await _playback.let_back(enemy_action_pause)
		return

	# What the camera goes to, and whether there is anything there yet.
	var watched := unit
	var comes_into_view := false
	if event.kind == "walk":
		var seen := _reactions.part_seen(event)
		_walk_seen = seen.y >= 0
		if not _walk_seen:
			await _reactions.walk(event, _match, _playback)
			return
		comes_into_view = seen.x > event.along
		if comes_into_view:
			event = _reactions.skip(event, seen.x - 1)
	elif not _grid.shows(unit):
		watched = _seen_of(event)
		if watched == null:
			await _playback.settle(event)
			return

	var opens: bool = event.unit != _acting
	if opens:
		_reactions.release_view()
		_acting = event.unit
	# An enemy acting is seen before the camera comes to it: on the floor it is
	# on, if it is hidden with what is cut away or inside a house.
	if event.kind != "idle" and not comes_into_view:
		_grid.show_floor_of([watched.global_position])
	# A turn that opens with a shot is shown by framing the shot, which has the
	# enemy in it: one camera move, where bringing the enemy into view and then
	# framing its shot would send the camera toward the enemy and then off to the
	# shot.
	if comes_into_view:
		# There before it is.
		await _bring_into_view(unit)
	elif opens and event.kind != "shot":
		await _bring_into_view(watched)
		await _pause()
	match event.kind:
		"idle":
			return
		"walk":
			await _play_enemy_walk(event, unit)
			# A reaction on the way may have finished it, and the node with it. The
			# pause comes once the battle has said the walk is over.
			return
		"shot":
			var shot := _playback.shot_of(event)
			if shot != null:
				# The enemy, where it steps out to shoot from, and the squad member it
				# shoots at, all at once, so a floor showing one never hides another:
				# before the camera frames them.
				_grid.show_shot(unit, shot)
				var framed := await _camera_rig.bring_all_into_view(_playback.ends_of(unit, shot))
				if opens:
					# The pause any enemy gets once the camera arrives on it.
					await _pause()
				await _play_filmed(event, unit, false)
				if framed:
					_camera_rig.release_frame(false)
		_:
			await _play_filmed(event, unit, false)
	await _playback.settle(event)
	if not event.get("goes_on", false):
		await _pause()
		_playback.let_back()


## Whoever the player is shown that [param event], done by somebody in the fog of war, is done to; or null.
func _seen_of(event: Dictionary) -> Unit:
	var done_to: Array = []
	if event.kind in ["heal", "stabilize", "mark", "lend", "debt"]:
		done_to.append(event.target)
	elif event.kind == "inspire":
		done_to = event.reached.map(func(entry: Array) -> int: return entry[0])
	for id: int in done_to:
		var unit := _grid.unit(id)
		if unit != null and _grid.shows(unit):
			return unit
	return null


## Plays [param event] out, seen from close to as far as the [CameraDirector] has it, and
## returns with the tactical view on its way back, or never gone.
func _play_filmed(event: Dictionary, unit: Unit, ours: bool) -> void:
	if _director != null:
		_director.roll(event)
	await _playback.play(event, unit, ours)
	if _director != null:
		await _director.wrap(event.has("unleashed") and event.get("goes_on", false))


## Walks [param enemy] as [param event] says, through [Reactions] so the squad
## can answer.
func _play_enemy_walk(event: Dictionary, enemy: Unit) -> void:
	# As far as the squad sees it go, and no further, or the camera would tell the
	# player where it went.
	var points: Array[Vector3] = []
	for tile: Vector3i in event.path.slice(event.along, _reactions.part_seen(event).y):
		points.append(_grid.tile_position(tile))
	# Where it stands and every tile it walks are shown before it sets off, so
	# it is never lost from sight on the way, as far as one floor can show them.
	var seen: Array[Vector3] = [enemy.global_position]
	seen.append_array(points)
	_grid.show_floor_of(seen)
	# The camera stays put if the whole walk is in view, and follows it if
	# not, unless a reaction view is holding it.
	_camera_rig.follow(enemy, points)
	await _reactions.walk(event, _match, _playback)
	_camera_rig.stop_following()


func _play_turn(event: Dictionary) -> void:
	_reactions.release_view()
	_acting = 0
	for each in _grid.board.combatants:
		# Whoever's turn it was that is over.
		var unit := Unit.of(each)
		if unit != null:
			unit.turn_over()
			unit.lose_marks_of(event.side)
	for unit in _units_of(event.side):
		if unit.stunned and _grid.shows(unit):
			_call_over(unit, "Stunned: %d Action" % -Battle.STUN_ACTIONS)
		unit.start_turn()
	await _play_deaths(event.died)
	# Those still lying there are each a turn nearer to it.
	var lying := _units_of(event.side, false).filter(func(unit: Unit) -> bool: return _grid.shows(unit))
	await _playback.settle(event)
	for unit: Unit in lying:
		_call_over(unit, unit.state.dying_words(), DYING_COLOR)
	for id: int in event.dug_in:
		var unit := _grid.unit(id)
		if unit != null and _grid.shows(unit):
			_call_over(unit, "Hunkered Down")
	if _coins != null:
		_coins.lay_out(event.coins)
	if event.side == _match.side:
		# In a battle with another player, the first turn says who won the toss.
		var opening: bool = _match.is_online and event.number == 1
		Sounds.play(&"match_start" if event.number == 1 else &"turn_yours")
		_start_player_turn(event.number > 1, "You Go First" if opening else "Player Turn")
		return
	side = Side.ENEMY
	_set_hold(0.0)
	_controller.enabled = false
	turn_started.emit(side)
	Sounds.play(&"match_start" if event.number == 1 else &"turn_enemy")
	var whose := "Enemy Turn"
	if not _match.start.sides[event.side].ai:
		whose = ("%s Goes First" if event.number == 1 else "%s's Turn") % _match.start.sides[event.side].name
	await _banner.announce(whose)


func _start_player_turn(focus_camera: bool, words: String) -> void:
	side = Side.PLAYER
	if _squad.selected != null:
		# The squad member the turn starts on is seen, inside a house or not.
		_grid.show_floor_of([_squad.selected.global_position])
	if focus_camera and _squad.selected != null:
		_camera_rig.focus_on(_squad.selected.global_position)
	_controller.enabled = true
	turn_started.emit(side)
	_banner.announce(words)


## Carries on with the turn being taken, by whoever's it is, back in a battle the
## line to had dropped.
func _take_up_turn() -> void:
	_playback.look_about()
	Sounds.play(&"turn_yours" if _match.start.turn == _match.side else &"turn_enemy")
	if _match.start.turn == _match.side:
		_start_player_turn(true, "Player Turn")
	else:
		side = Side.ENEMY
		turn_started.emit(side)
		_banner.announce("%s's Turn" % _match.start.sides[_match.start.turn].name)


## Shows those of [param died], by id, dying where they lie, having lain there too long: all at once, with the camera on them
## first and a while after, as many of them as the player is shown.
func _play_deaths(died: Array) -> void:
	var units: Array[Unit] = []
	var feet: Array[Vector3] = []
	var points: Array[Vector3] = []
	for id: int in died:
		var unit := _grid.unit(id)
		if unit == null:
			continue
		units.append(unit)
		if _grid.shows(unit):
			feet.append(unit.global_position)
			points.append_array(CameraRig.standing(unit.global_position))
	var framed := false
	if not feet.is_empty():
		_grid.show_floor_of(feet)
		framed = await _camera_rig.bring_all_into_view(points)
		await get_tree().create_timer(enemy_action_pause, false).timeout
	for unit in units:
		if is_instance_valid(unit):
			unit.bleed_out()
	if not feet.is_empty():
		await get_tree().create_timer(DEATH_SECONDS, false).timeout
	if framed:
		_camera_rig.release_frame(false)


## Every unit on the map of side [param of], those who are up or, with [param up] false, those who are down.
func _units_of(of: int, up := true) -> Array[Unit]:
	var units: Array[Unit] = []
	for each in _grid.board.combatants:
		var unit := Unit.of(each)
		if unit != null and each.side == of and (each.is_up() if up else each.is_down()):
			units.append(unit)
	return units


## Calls [param words] over the head of [param unit], in gold unless [param color] says otherwise, whatever else is being called.
func _call_over(unit: Unit, words: String, color := ShotOverlay.GOLD_COLOR) -> void:
	if _overlay != null:
		_overlay.flash_pickup(
			_grid.cell_center(LineOfSight.eye_cell(_grid.tile_at(unit.global_position))), words, color)


## The pause after the camera arrives on an enemy and after each thing it does,
## unless the battle has gone on without waiting, and there is more to see.
func _pause() -> void:
	if not _match.has_event():
		await get_tree().create_timer(enemy_action_pause, false).timeout


# --- The camera ------------------------------------------------------------


## Has the camera bring [param unit] into view, as XCOM 2's does before a unit
## acts, and returns once it is in view: inside the framing margins, though the
## camera may still be gliding the rest of the way. A unit in view already, or
## in the view the camera is settling on, is not moved to. The player taking
## the camera back mid-glide ends the wait as well.
func _bring_into_view(unit: Unit) -> void:
	_camera_rig.bring_into_view(unit)
	while is_instance_valid(unit) and _camera_rig.is_gliding() and not _camera_rig.has_in_view(unit):
		await get_tree().process_frame


## Has the camera start just ahead of the squad, looking across the map from behind them,
## whichever end they start at: the map's own camera is behind one side's starts.
func _look_from_our_end() -> void:
	var middle := Vector3.ZERO
	for member in _squad.members:
		middle += member.global_position / _squad.members.size()
	var far_end := middle.z < _grid.map_bounds().get_center().z
	# The forest behind them is nothing to look at.
	middle.z += LOOK_AHEAD if far_end else -LOOK_AHEAD
	_camera_rig.start_at(middle, far_end)


# --- The end ---------------------------------------------------------------


## The battle is over: lifts the fog of war, calls what it paid, announces how it went,
## shows the report, then goes back to the main menu it was started from.
func _play_over(event: Dictionary) -> void:
	outcome = event.outcome
	_play_result_music()
	if _director != null and _director.is_close():
		_director.finish()
	if _grid.fog != null:
		_grid.fog.lift()
	_reactions.release_view()
	_set_hold(0.0)
	_controller.enabled = false
	await _playback.settle(event)
	for id: int in event.found:
		var unit := _grid.unit(id)
		if unit != null:
			_call_over(unit, "+%d Gold" % event.found[id])
	if _coins != null and not event.swept.is_empty():
		_coins.sweep()
	if outcome == Battle.Outcome.WON or outcome == Battle.Outcome.LOST:
		for node in get_tree().get_nodes_in_group(&"players" if outcome == Battle.Outcome.WON else enemy_group):
			if (node as Unit).is_up():
				(node as Unit).celebrate()
	_match.played(event.get("seq", 0))
	await _banner.announce(BANNERS[outcome])
	if _reported:
		return
	await _show_report(event)
	Campaign.end_battle()


## Once through, over the banner and the report after it: a draw or a forfeit is no
## victory.
func _play_result_music() -> void:
	Sounds.play_music(Sounds.VICTORY_MUSIC if outcome == Battle.Outcome.WON else Sounds.DEFEAT_MUSIC, false)


## Shows the player what the battle came to, once, and returns when they have
## seen it. The game is paused meanwhile, so nothing more comes of the battle.
func _show_report(event: Dictionary) -> void:
	_reported = true
	# Open over a battle that went on behind it, if at all.
	PauseMenu.close()
	if UnitInfoScreen.showing != null:
		UnitInfoScreen.showing.close()
	var screen := BattleReportScreen.new(
		BattleReport.told(event.report), BANNERS[outcome], outcome == Battle.Outcome.WON)
	add_child(screen)
	screen.open()
	await screen.closed
	screen.queue_free()


## The player has given the battle up: stops it where it is, for good, and leaves
## it once its report has been seen. One already decided, given up while the banner
## is still up, stays as it was decided.
func _stop_here(event: Dictionary) -> void:
	if _reported:
		return
	set_process(false)
	if not is_over():
		outcome = event.outcome
	_play_result_music()
	if _director != null:
		_director.finish()
	if _grid.fog != null:
		_grid.fog.lift()
	_set_hold(0.0)
	_controller.enabled = false
	await _show_report(event)
	Campaign.leave_battle()


## The server has been gone too long to come back: whoever is left has won.
func _on_abandoned() -> void:
	if is_over():
		return
	_playing = true
	_play_over(Campaign.claim_battle(_coins.list() if _coins != null else []))


func _set_hold(seconds: float) -> void:
	if is_equal_approx(seconds, _hold):
		return
	_hold = seconds
	end_turn_hold_changed.emit(clampf(_hold / end_turn_hold_time, 0.0, 1.0))
