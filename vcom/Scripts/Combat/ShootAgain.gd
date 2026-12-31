## A shot taken again there and then by somebody who has just missed, for a reaction: what the skill Second Barrel lets a
## unit do ([constant Abilities.SECOND_BARREL]; Docs/SHOOTING.md, "Shooting again").
##
## The [Battle] says who has missed whom and may shoot again ([code]again[/code]), with the odds. They keep their gun up,
## everything goes slowly, and if they are the player's there is a prompt:
##
##   Shoot again - 1 to 4: the squad member's place on the squad panel. Or click their odds.
##   Let it be   - 0, or click it.
##
## With the gamepad: A, and B to let it be. It is laid out and counted down as a reaction to a walk is ([Reactions], whose
## prompts and notice these are): [constant Battle.REACTION_SECONDS] in real seconds, and then it is let be. For another
## player's, theirs are counted down here.
##
## What comes of it the battle says next: the shot, played as any other that is a reaction, or that it is let be
## ([code]undone[/code]), and either way whatever the shot that missed led to after that. It may come of a shot on the
## player's own turn, of one fired as a reaction to a walk, of one asked for by somebody else ([Assist]) or of one fired
## first ([FirstFire]): whoever plays that has this play the asking.
class_name ShootAgain
extends Node

## How fast everything goes while somebody is choosing.
const PACE := 0.35
const TITLE := "Shoot again?"
const LET_BE_TEXT := "Let it be"

var _squad: PlayerSquad
var _grid: CombatGrid
var _camera_rig: CameraRig
var _director: CameraDirector
var _prompts: ReactionPrompts
var _notice: ReactionNotice
var _match: MatchClient
var _playback: Playback

## The number of the message being answered; who may shoot again, and at whom; and the odds of it, worked out once.
var _asked_in := 0
var _shooter: Unit
var _target: Unit
var _estimate: HitChance.Estimate
## The number of the order the player has answered with, or 0.
var _answer := 0
var _left := 0.0
var _open := false


func _init() -> void:
	name = &"ShootAgain"


## Whether [param event] is one of those played here.
static func is_for(event: Dictionary) -> bool:
	return event.kind == "again" or (event.kind == "undone" and event.deed == "again")


## Takes what it shows itself with, from the [Reactions] it belongs to, once that has it. Without a camera,
## prompts or a notice it still works.
func set_up(
	squad: PlayerSquad, grid: CombatGrid, rig: CameraRig, director: CameraDirector, prompts: ReactionPrompts,
	notice: ReactionNotice
) -> void:
	_squad = squad
	_grid = grid
	_camera_rig = rig
	_director = director
	_prompts = prompts
	_notice = notice
	if _prompts != null:
		_prompts.picked.connect(_on_prompt_picked)
		_prompts.passed.connect(_on_prompt_passed)


## Takes [param from] to be the match the battle is told by, and answered to, and [param playback] what plays the rest of it.
func listen(from: MatchClient, playback: Playback) -> void:
	_match = from
	_playback = playback
	_match.order_refused.connect(_on_refused)


## Whether somebody is choosing whether to shoot again.
func is_open() -> bool:
	return _open


## The odds the player was shown for the shot [param event] tells of, if it is one they have just had taken here;
## else null.
func odds_shown(event: Dictionary) -> HitChance.Estimate:
	var shown := _estimate if event.get("again", false) and _shooter in _squad.members else null
	return shown if shown != null and is_instance_valid(_shooter) and _shooter.id == event.unit else null


## Plays [param event], one of those [method is_for]. Await it; how everyone stands after is left to whoever called it to
## settle.
func play(event: Dictionary) -> void:
	if event.kind == "again":
		await _choose(event)
		return
	var unit := _grid.unit(event.unit)
	if unit != null:
		unit.stand_easy()
	_playback.let_back()


## Shows whoever has missed with their gun up still, and waits until the battle has said what comes of it, the player
## choosing meanwhile, or another.
func _choose(event: Dictionary) -> void:
	_shooter = _grid.unit(event.unit)
	_target = _grid.unit(event.target)
	var shot := _playback.shot_of(event)
	if _shooter == null or shot == null:
		return
	_asked_in = event.seq
	_answer = 0
	_estimate = HitChance.for_shot(LineOfSight.new(_grid.board), _shooter.state, shot)
	if _estimate.odds != event.odds:
		# Never seen to happen: the battle and the map would have to disagree.
		push_warning("ShootAgain: the battle has other odds for shooting again than there are here.")
		_estimate.odds = event.odds
		_estimate.chance = event.odds[0]
	_playback.bring_out({"kind": "shot", "unit": event.unit, "shot": event.shot})
	_shooter.show_gun(shot.gun)
	_shooter.aim_at(_shooter.aim_point(_target, _grid))
	_open = true
	_left = _match.start.reaction_seconds
	if _director != null:
		# From over whose shoulder it was, who chooses is not to be seen.
		_director.let_go()
		_director.hold(PACE, false)
	else:
		SlowMotion.run_at(PACE)
	if _is_ours():
		_ask()
	var framed := false
	if _camera_rig != null:
		var points := _playback.ends_of(_shooter, shot)
		_grid.show_shot(_shooter, shot)
		framed = not _camera_rig.is_framing() and not _camera_rig.will_be_in_view(points)
		if framed or _camera_rig.is_framing():
			_camera_rig.bring_all_into_view(points)

	while not _match.has_event() and _match.stage == MatchClient.Stage.BATTLE:
		if not get_tree().paused and not _match.is_held():
			_count_down(get_process_delta_time())
		await get_tree().process_frame
	_open = false
	_put_away()
	if _director != null:
		_director.release(event)
	else:
		SlowMotion.run_at(1.0)
	if framed:
		_camera_rig.release_frame(false)


func _is_ours() -> bool:
	return is_instance_valid(_shooter) and _shooter in _squad.members


## Shows the player who they have to choose for, and starts their time.
func _ask() -> void:
	Sounds.play(&"reaction_open")
	if _match.is_online:
		# As for a walk ([Reactions]): nothing stops for a menu there.
		PauseMenu.close()
		if UnitInfoScreen.showing != null:
			UnitInfoScreen.showing.close()
		_match.order({"kind": "choosing", "asked": _asked_in})
	_show_prompt()


func _count_down(delta: float) -> void:
	var total: float = _match.start.reaction_seconds
	if _is_ours():
		if _answer != 0:
			return
		_left = maxf(_left - SlowMotion.unslowed(delta), 0.0)
		if _left <= 0.0:
			_let_it_be()
		elif _notice != null:
			_notice.show_ours(
				_left, total, TITLE, "%s missed %s: a reaction and a round for another shot" % [
					_shooter.display_name, _target.display_name])
	else:
		if _match.choosing == ["again", _asked_in]:
			_left = maxf(_left - SlowMotion.unslowed(delta), 0.0)
		if _notice != null:
			_notice.show_theirs(
				_match.start.sides[_shooter.state.side].name, _left, total,
				"%s missed, and may shoot again" % _shooter.display_name)


func _show_prompt() -> void:
	if _prompts == null:
		return
	var place := _squad.members.find(_shooter)
	var prompt := ReactionPrompts.Prompt.new(_shooter, 0, ReactionPrompts.key_of(place, 0), _estimate)
	prompt.before = "Again"
	prompt.after = _estimate.ruled_out
	prompt.focused = true
	_prompts.show_prompts([prompt] as Array[ReactionPrompts.Prompt], LET_BE_TEXT, "")


func _put_away() -> void:
	if _prompts != null:
		_prompts.clear()
	if _notice != null:
		_notice.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not _can_choose():
		return
	if event.is_action_pressed(&"reaction_continue"):
		get_viewport().set_input_as_handled()
		_let_it_be()
	elif event.is_action_pressed(&"reaction_fire"):
		get_viewport().set_input_as_handled()
		_shoot()
	elif event.is_action_pressed(&"reaction_next") or event.is_action_pressed(&"reaction_previous"):
		# There is only the one to pick.
		get_viewport().set_input_as_handled()
	else:
		var key := ReactionPrompts.pressed(event)
		if key.x >= 0:
			get_viewport().set_input_as_handled()
			if key == Vector2i(_squad.members.find(_shooter), 0):
				_shoot()


func _can_choose() -> bool:
	return _open and _is_ours() and _answer == 0 and not _match.is_held()


func _on_prompt_picked(unit: Unit, _option: int) -> void:
	if _can_choose() and unit == _shooter:
		_shoot()


func _on_prompt_passed() -> void:
	if _can_choose():
		_let_it_be()


## Has them shoot again, at the odds the prompt shows.
func _shoot() -> void:
	_say({"kind": "again", "asked": _asked_in, "odds": _estimate.odds})


func _let_it_be() -> void:
	_say({"kind": "pass", "asked": _asked_in})


func _say(what: Dictionary) -> void:
	_answer = _match.order(what)
	_put_away()


## The battle would not have it: they have yet to say after all, with the time that is left.
func _on_refused(number: int, _why: String) -> void:
	if not _open or _answer == 0 or (number != _answer and number != 0):
		return
	_answer = 0
	_left = maxf(_left, 1.0)
	_show_prompt()
