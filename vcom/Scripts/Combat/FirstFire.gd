## Overwatch fired at somebody who is about to do something, before they do it: what the skill Hair Trigger lets
## a unit do ([constant Abilities.HAIR_TRIGGER]; Docs/SHOOTING.md, "Firing first").
##
## The [Battle] says who is about to do what ([code]about[/code]) and who may shoot at them for it. They are seen to
## get ready, everything goes slowly, and each of the player's who may gets a prompt with the odds of it:
##
##   Fire      - 1 to 4: the squad member in that place on the squad panel. Or click their odds.
##   Hold fire - 0, or click it: they go ahead, and nobody fires.
##
## With the gamepad: A for the one picked out, LB / RB to pick, B to hold. It is laid out and counted down as a
## reaction to a walk is ([Reactions], whose prompts and notice these are): [constant Battle.REACTION_SECONDS]
## for all of them, in real seconds, and then nobody fires. For another player's, theirs are counted down here.
##
## What comes of it the battle says next, and is played here as well: the shot fired first (one that
## [code]interrupts[/code]), after which whoever is left may be asked again; and, if what was about to be done
## no longer can be, that it is not ([code]undone[/code]). If it is done after all, that is told and played as it
## always is. A shot fired first may itself be fired before, and so on.
##
## Any of it may come in the middle of a walk, about a reaction to that: then it is [Reactions] that has it played,
## the walk held where it is, and otherwise the [TurnManager].
class_name FirstFire
extends Node

## How fast everything goes while somebody is choosing: whoever is about to shoot is still raising their gun.
const PACE := 0.25
const LET_GO_TEXT := "Hold fire"
const TITLE := "Fire first?"
## What is called over somebody who does not do it after all, by what it was.
const CALLED_OFF := {
	"shot": "Shot Called Off", "strike": "Strike Called Off", "throw": "Throw Called Off", "heal": "Medkit Not Used",
	"stabilize": "Not Stabilized",
}
const CALLED_OFF_COLOR := Color(0.9, 0.91, 0.95)
## Seconds somebody shown in the fog of war only by such a shot is there to be looked at after.
const LINGER_SECONDS := 0.35


## A shot one of the player's could fire first, and its odds, worked out once.
class Choice:
	var unit: Unit
	var estimate: HitChance.Estimate


var _squad: PlayerSquad
var _grid: CombatGrid
var _camera_rig: CameraRig
var _director: CameraDirector
var _prompts: ReactionPrompts
var _notice: ReactionNotice
var _overlay: ShotOverlay
var _match: MatchClient
var _playback: Playback
## Plays a reaction's shot: [method Reactions.play_shot].
var _play_shot := Callable()

## The number of the message being answered; whoever is about to do what it says, what that is, in words; and the shots the
## player may fire first, in squad panel order, empty once they have said.
var _about := 0
var _doer: Unit
var _doing := ""
var _choices: Array[Choice] = []
## Those as they were asked for last, by the number of the order, and the odds of the one that was.
var _asked := {}
var _asked_odds: HitChance.Estimate
## Another player who has yet to say, as a side; -1 without one.
var _theirs := -1
var _left := 0.0
var _open := false
## The choice the gamepad has picked out: its place in [member _choices].
var _focus := 0
## Whether the camera is framing it, to be let go ([method release_view]).
var _framed := false


func _init() -> void:
	name = &"FirstFire"


## Whether [param event] is one of those played here.
static func is_for(event: Dictionary) -> bool:
	return not ShootAgain.is_for(event) and (event.kind in ["about", "undone"] or event.get("interrupts", false))


## Takes what it shows itself with, from the [Reactions] it belongs to, once that has it. Without a camera,
## prompts or a notice it still works.
func set_up(
	squad: PlayerSquad, grid: CombatGrid, rig: CameraRig, director: CameraDirector, prompts: ReactionPrompts,
	notice: ReactionNotice, overlay: ShotOverlay, play_shot: Callable
) -> void:
	_squad = squad
	_grid = grid
	_camera_rig = rig
	_director = director
	_prompts = prompts
	_notice = notice
	_overlay = overlay
	_play_shot = play_shot
	if _prompts != null:
		_prompts.picked.connect(_on_prompt_picked)
		_prompts.passed.connect(_on_prompt_passed)


## Takes [param from] to be the match the battle is told by, and answered to, and [param playback] what plays the rest of it.
func listen(from: MatchClient, playback: Playback) -> void:
	_match = from
	_playback = playback
	_match.order_refused.connect(_on_refused)


## Whether somebody is choosing whether to fire first.
func is_open() -> bool:
	return _open


## Plays [param event], one of those [method is_for]. [param walker] is whoever is walking meanwhile, held where
## they are, if anyone is. Await it; how everyone stands after is left to whoever called it to settle.
func play(event: Dictionary, walker: Unit = null) -> void:
	match event.kind:
		"about":
			await _choose(event, walker)
		"undone":
			await _call_off(event)
		"shot":
			await _fire_first(event)


## Has the camera go back to what it was doing, if it was framing somebody being fired at first: to where it was, or
## with [param back] false on to whatever is shown next.
func release_view(back := true) -> void:
	if _framed and _camera_rig != null:
		_camera_rig.release_frame(back)
	_framed = false


# --- What the battle says ----------------------------------------------------


## Shows whoever is about to do something getting ready to, and waits until the battle has said what comes of it, the
## player choosing meanwhile, or another.
func _choose(event: Dictionary, walker: Unit) -> void:
	_doer = _grid.unit(event.unit)
	if _doer == null:
		return
	_about = event.seq
	_asked.clear()
	_asked_odds = null
	_focus = 0
	_theirs = -1
	_doing = _words_for(event)
	_get_ready(event, walker)
	_find_choices(event.watch, walker)
	if _choices.is_empty() and _theirs < 0:
		# Never seen to happen: the battle and the map would have to disagree.
		push_warning("FirstFire: the battle says somebody may fire first, but nobody has a shot here.")
		_match.order({"kind": "pass", "about": _about})
	_open = true
	_left = _match.start.reaction_seconds
	if _director != null:
		_director.hold(PACE, false)
	else:
		SlowMotion.run_at(PACE)
	if not _choices.is_empty():
		_ask(event)

	while not _match.has_event() and _match.stage == MatchClient.Stage.BATTLE:
		if not get_tree().paused and not _match.is_held():
			_count_down(get_process_delta_time())
		await get_tree().process_frame
	_open = false
	_choices.clear()
	_asked.clear()
	_doer = null
	_put_away()
	if _director != null:
		_director.release(event)
	else:
		SlowMotion.run_at(1.0)


## Has the figure of whoever is about to do what [param event] says get ready to, unless the player had them ready
## for it as they lined it up.
func _get_ready(event: Dictionary, walker: Unit) -> void:
	if _doer == walker:
		# Stopped in the middle of its walk.
		_doer.halt(true)
	if _doer in _squad.members and _doer.model != null and _doer.model.readiness != CharacterModel.Readiness.NONE:
		return
	var target := _grid.unit(event.target)
	match event.deed:
		"shot":
			if target != null:
				_doer.show_gun(event.arm)
				_doer.aim_at(_doer.aim_point(target, _grid))
		"strike":
			if target != null:
				_doer.show_blade(event.arm)
				_doer.ready_strike(target.global_position)
		"throw":
			_doer.ready_throw(_grid.tile_position(event.tile))
		"heal", "stabilize":
			if target != null:
				_doer.attend(target)


## What [param event] says somebody is about to do, in words, naming nobody the player is not shown.
func _words_for(event: Dictionary) -> String:
	var target := _grid.unit(event.target)
	var whom := " %s" % target.display_name if target != null and target != _doer and _grid.shows(target) else ""
	match event.deed:
		"shot":
			return "shoot" + whom
		"strike":
			return "strike" + whom
		"throw":
			return "throw a grenade"
		"stabilize":
			return "stabilize" + (whom if not whom.is_empty() else " an ally")
	return "heal" + whom if not whom.is_empty() else "use a medkit"


## Works out the shots of those of [param watch], by id, who are the player's, in squad panel order, and whose the
## others are. The battle has them see whoever it is as it does: leaning out of their cover, unless they are
## [param walker], on their way.
func _find_choices(watch: Array, walker: Unit) -> void:
	_choices.clear()
	var line_of_sight := LineOfSight.new(_grid.board)
	for index in _squad.members.size():
		var member := _squad.members[index]
		if not watch.has(member.id) or index >= ReactionPrompts.KEYS.size():
			continue
		var shot: Variant = line_of_sight.find_shot(member.state, _doer.state, _doer != walker)
		if shot == null:
			continue
		var choice := Choice.new()
		choice.unit = member
		choice.estimate = HitChance.for_shot(line_of_sight, member.state, shot, true)
		_choices.append(choice)
	for id: int in watch:
		var other := _grid.board.combatant(id)
		if other != null and other.side != _match.side:
			_theirs = other.side


## Shows the player who they have to choose for, and starts their time.
func _ask(event: Dictionary) -> void:
	Sounds.play(&"reaction_open")
	if _match.is_online:
		# As for a walk ([Reactions]): nothing stops for a menu there.
		PauseMenu.close()
		if UnitInfoScreen.showing != null:
			UnitInfoScreen.showing.close()
		_match.order({"kind": "choosing", "about": _about})
	_show_prompts()
	if _director != null:
		# From over the shoulder of somebody who was lining something up, who chooses is not to be seen.
		_director.let_go()
	var seen: Array[Unit] = [_doer]
	for choice in _choices:
		seen.append(choice.unit)
	var target := _grid.unit(event.target)
	if target != null and _grid.shows(target):
		seen.append(target)
	var feet: Array[Vector3] = []
	var points: Array[Vector3] = []
	for unit in seen:
		feet.append(unit.global_position)
		points.append_array(CameraRig.standing(unit.global_position))
	_grid.show_floor_of(feet)
	_frame(points)


## Has the camera frame [param points] if they are not all in view, until [method release_view]: a view that is held
## already, a reaction window's, is only moved on, and let go by whoever holds it.
func _frame(points: Array[Vector3]) -> void:
	if _camera_rig == null:
		return
	# Known now: by the time it is there, something else may be playing.
	if not _camera_rig.is_framing() and not _camera_rig.will_be_in_view(points):
		_framed = true
	await _camera_rig.bring_all_into_view(points)


## One of those who may has fired first, as [param event] tells, at somebody who then goes on with what they were about
## to do only if they still can.
func _fire_first(event: Dictionary) -> void:
	var shooter := _grid.unit(event.unit)
	var shot := _playback.shot_of(event)
	if shooter == null or shot == null:
		return
	var target := Unit.of(shot.target)
	_playback.bring_out(event)
	if _director != null:
		_director.let_go()
	# Whatever they had lined up, they are shot at behind their cover, or leaning out of it.
	await _playback.disturb(target)
	target.step_back()
	if shot.leaning:
		target.stand_easy()
	while is_instance_valid(target) and target.model != null and target.model.is_stepping():
		await get_tree().process_frame
	if event.changed.has(shooter.id):
		shooter.start_reacting(event.changed[shooter.id], event.get("regained", {}).get(shooter.id, Vector2i.ZERO))
	if not shooter in _squad.members:
		await _frame(_playback.ends_of(shooter, shot))
	await _play_shot.call(event, shooter, shot, _odds_shown(event) if shooter in _squad.members else null)
	_asked_odds = null
	await _playback.let_back(LINGER_SECONDS)


## The odds the player had the shot [param event] tells of taken at. If it is one taken again, having missed, they saw those
## elsewhere, and there is only the chance to say.
func _odds_shown(event: Dictionary) -> HitChance.Estimate:
	return HitChance.Estimate.told(event.odds) if event.get("again", false) else _asked_odds


## Whoever was about to do what [param event] says does not, being dead, or unable to any more.
func _call_off(event: Dictionary) -> void:
	await _playback.disturb(null)
	if _director != null:
		_director.let_go()
	var unit := _grid.unit(event.unit)
	if unit != null and unit.health > 0:
		unit.halt(false)
		unit.step_back()
		unit.stand_easy()
		if _overlay != null and _grid.shows(unit):
			_overlay.flash_pickup(
				_grid.cell_center(LineOfSight.eye_cell(_grid.tile_at(unit.global_position))),
				CALLED_OFF[event.deed], CALLED_OFF_COLOR)
	if not event.goes_on:
		await _playback.ease_parriers()


# --- Choosing ----------------------------------------------------------------


func _count_down(delta: float) -> void:
	var total: float = _match.start.reaction_seconds
	if not _choices.is_empty():
		_left = maxf(_left - SlowMotion.unslowed(delta), 0.0)
		if _left <= 0.0:
			_hold_fire()
		elif _notice != null:
			_notice.show_ours(_left, total, TITLE, "%s is about to %s" % [_doer.display_name, _doing])
	elif _theirs >= 0:
		if _match.choosing == ["about", _about]:
			_left = maxf(_left - SlowMotion.unslowed(delta), 0.0)
		if _notice != null:
			_notice.show_theirs(
				_match.start.sides[_theirs].name, _left, total, "They may fire at %s first" % _doer.display_name)


func _show_prompts() -> void:
	if _prompts == null:
		return
	if _choices.is_empty():
		_put_away()
		return
	_focus = mini(_focus, _choices.size() - 1)
	var prompts: Array[ReactionPrompts.Prompt] = []
	for at in _choices.size():
		var choice := _choices[at]
		var prompt := ReactionPrompts.Prompt.new(
			choice.unit, 0, ReactionPrompts.key_of(_squad.members.find(choice.unit), 0), choice.estimate)
		prompt.after = choice.estimate.ruled_out
		prompt.focused = at == _focus
		prompts.append(prompt)
	_prompts.show_prompts(prompts, LET_GO_TEXT, ReactionPrompts.PICK_TEXT if _choices.size() > 1 else "")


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
		_hold_fire()
	elif event.is_action_pressed(&"reaction_next") or event.is_action_pressed(&"reaction_previous"):
		get_viewport().set_input_as_handled()
		_focus = posmod(_focus + (1 if event.is_action_pressed(&"reaction_next") else -1), _choices.size())
		_show_prompts()
	elif event.is_action_pressed(&"reaction_fire"):
		get_viewport().set_input_as_handled()
		_fire(_choices[_focus])
	else:
		var key := ReactionPrompts.pressed(event)
		if key.x >= 0:
			get_viewport().set_input_as_handled()
			if key.x < _squad.members.size():
				_on_prompt_picked(_squad.members[key.x], key.y)


func _can_choose() -> bool:
	return _open and not _choices.is_empty() and not _match.is_held()


func _on_prompt_picked(unit: Unit, option: int) -> void:
	if not _can_choose() or option != 0:
		return
	for choice in _choices:
		if choice.unit == unit:
			_fire(choice)
			return


func _on_prompt_passed() -> void:
	if _can_choose():
		_hold_fire()


## Has [param choice] fired, at the odds its prompt shows. Whoever else might have may be asked again once it has
## been.
func _fire(choice: Choice) -> void:
	_asked_odds = choice.estimate
	_said({"kind": "interrupt", "about": _about, "unit": choice.unit.id, "odds": choice.estimate.odds})


## Nobody fires.
func _hold_fire() -> void:
	_said({"kind": "pass", "about": _about})


func _said(what: Dictionary) -> void:
	_asked[_match.order(what)] = _choices.duplicate()
	_choices.clear()
	_put_away()


## The battle would not have it: they have yet to say after all, with the time that is left.
func _on_refused(number: int, _why: String) -> void:
	if not _open:
		return
	for asked: int in _asked.keys():
		if number == asked or number == 0:
			_choices.assign(_asked[asked])
			_asked.erase(asked)
	if not _choices.is_empty():
		_left = maxf(_left, 1.0)
		_show_prompts()
