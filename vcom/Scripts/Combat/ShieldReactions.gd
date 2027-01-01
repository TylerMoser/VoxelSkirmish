## Shields raised against an attack as it lands, and strikes parried: the squad's, another player's and,
## for shields, the computer's (Docs/SHIELDS.md; Docs/MELEE.md, "Parry").
##
## Whoever shows an attack stops it a moment before a hit of it lands ([constant Shield.AHEAD]) on
## anyone who may meet it with a shield or their own weapon, and has it met here ([method meet]). Everything goes
## slowly, the attack hangs in the air, and those of the player's who may do something about it each
## get a prompt with what that would do for them:
##
##   Raise, or parry - 1 to 6: the squad member in that place on the squad panel. Or click their
##                     prompt. 7, 8, 9, -, = and Backspace to raise the shield of one who may do either.
##   Take it         - 0, or click it: nobody else does anything.
##
## With the gamepad: A for the one picked out, LB / RB to pick, B to take it. It is laid out
## and counted down as a reaction to a walk is ([Reactions], whose prompts and notice these
## are): [constant Battle.REACTION_SECONDS] for all of them, in real seconds, and then the
## hit is taken. For another player's, theirs are counted down here.
##
## What comes of it is the [Battle]'s to say ([code]landed[/code]), and put into the message
## being played, which had none of that yet. Then every shield raised and weapon parried with goes up, the attack goes
## on, and lands. Whoever parried it strikes back after: the battle tells of that by itself. The computer's units have raised theirs already as an attack is told of:
## there is nothing to wait for, and they are only shown to.
class_name ShieldReactions
extends Node

## How much of [constant Shield.AHEAD] an attack still creeps through, slower and slower,
## while it waits.
const CREEP := 0.04
const CREEP_SHARE := 0.3
## How fast everything goes meanwhile, and as the shields go up.
const PACE := 0.12
const RAISE_PACE := 0.7

## What the notice says, by whether those asked may raise a shield, parry, or some of each.
const TITLES := {&"raise": "Raise a shield?", &"parry": "Parry?", &"either": "Raise a shield, or parry?"}
const WORDS := {
	&"raise": "Raise it, or take the hit", &"parry": "Parry it, or take the hit",
	&"either": "Do either, or take the hit",
}
const THEIR_WORDS := {
	&"raise": "They may raise a shield", &"parry": "They may parry it",
	&"either": "They may raise a shield, or parry it",
}
const TAKE_TEXT := "Take the hit"
const PICK_TEXT := "Choose who answers"


## One thing a squad member may do about the attack.
class Choice:
	var unit: Unit
	## Whether it is to parry it, with the melee weapon in hand, and strike back at [member estimate], or
	## to raise a shield.
	var parries := false
	var estimate: HitChance.Estimate
	## Which of the member's own it is, 0 for the first or the only one.
	var option := 0

var _squad: PlayerSquad
var _grid: CombatGrid
var _camera_rig: CameraRig
var _director: CameraDirector
var _prompts: ReactionPrompts
var _notice: ReactionNotice
var _match: MatchClient

## The number of the message telling of the attack, which an answer to it goes by.
var _attack := 0
## Those of the player's who have yet to say, each with what is about to hit them and what they may do
## about it, as the battle told it, and those who have asked to do it, by the number of the order.
var _asking := {}
var _asked := {}
## What they may do, in squad panel order; who strikes, or null for no strike; and which of
## [constant TITLES] it comes to, for the player's and for another's.
var _choices: Array[Choice] = []
var _striker: Unit
var _asks_for := &"raise"
## Another player who has yet to say, as a side; -1 without one.
var _theirs := -1
var _left := 0.0
## Whether an attack is being held, and how it is slowed: a callable given a share of its
## speed.
var _open := false
var _go_at := Callable()
var _crept := 0.0
## The choice the gamepad has picked out: its place in [member _choices].
var _focus := 0
var _framed := false


func _init() -> void:
	name = &"ShieldReactions"


## Takes what it shows itself with, from the [Reactions] it belongs to, once that has it.
## Without a camera, prompts or a notice it still works.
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


## Takes [param from] to be the match the attacks are told by, and answered to.
func listen(from: MatchClient) -> void:
	_match = from
	_match.order_refused.connect(_on_refused)


## Whether an attack is being held for somebody to choose.
func is_open() -> bool:
	return _open


## Has the attack [param event] tells of, stopped as it is about to land, met with whatever
## shields are raised and weapons brought up against it, coming from [param from] in the world, and returns once it
## may land, everything that comes of it in [param event] by then. [param go_at] is called
## with how fast the attack alone is to go, as a share of its speed: 1 as this returns.
func meet(event: Dictionary, from: Vector3, go_at: Callable) -> void:
	_go_at = go_at
	if event.has("held"):
		await _choose(event)
	else:
		_slow_down(RAISE_PACE, false)
	var raised: Array = event.get("raised", [])
	var parried: Array = event.get("parried", [])
	if not raised.is_empty() or not parried.is_empty():
		_run_at(RAISE_PACE)
		_go_at.call(0.0)
		var going_up := {"left": 0}
		for id: int in raised + parried:
			var unit := _grid.unit(id)
			if unit != null:
				going_up.left += 1
				_bring_up(unit, parried.has(id), from, going_up)
		while going_up.left > 0:
			await get_tree().process_frame
	_go_at.call(1.0)
	_go_at = Callable()
	if _director != null:
		_director.release(event)
	else:
		SlowMotion.run_at(1.0)
	if _framed:
		_framed = false
		_camera_rig.release_frame(false)


func _bring_up(unit: Unit, parries: bool, from: Vector3, going_up: Dictionary) -> void:
	if parries:
		await unit.parry(from)
	else:
		await unit.raise_shield(from)
	going_up.left -= 1


## Holds the attack until the battle has said what comes of it, the player choosing
## meanwhile, or another.
func _choose(event: Dictionary) -> void:
	_attack = event.seq
	_asking.clear()
	_asked.clear()
	_theirs = -1
	_crept = 0.0
	_focus = 0
	_striker = _grid.unit(event.unit) if event.kind == "strike" else null
	var ours := {}
	var others := {}
	for id: int in event.held:
		var unit := _grid.unit(id)
		if unit == null:
			continue
		var may := ours if unit in _squad.members else others
		for what: String in ["raise", "parry"]:
			if event.held[id][what]:
				may[StringName(what)] = true
		if unit in _squad.members:
			_asking[unit] = event.held[id]
		else:
			_theirs = unit.state.side
	# The player is told of their own first, while there are any.
	var asks_for := ours if not ours.is_empty() else others
	_asks_for = &"either" if asks_for.size() > 1 else asks_for.keys()[0] if not asks_for.is_empty() else &"raise"
	_open = true
	_left = _match.start.reaction_seconds
	_slow_down(PACE, not _asking.is_empty())
	if not _asking.is_empty():
		_ask()

	while true:
		if _match.has_event():
			# Nothing else is told of while it is held: anything but this, and it never lands.
			if _match.next_event().kind == "landed":
				_take_in(event, _match.take_event())
			break
		if _match.stage != MatchClient.Stage.BATTLE:
			break
		if not get_tree().paused and not _match.is_held():
			_count_down(get_process_delta_time())
		await get_tree().process_frame
	_open = false
	_asking.clear()
	_asked.clear()
	_put_away()


## What the battle says came of it, in [param landed], becomes part of [param event].
func _take_in(event: Dictionary, landed: Dictionary) -> void:
	var changed: Dictionary = event.get("changed", {})
	changed.merge(landed.get("changed", {}), true)
	var kept := {"kind": event.kind, "seq": event.seq, "changed": changed}
	if event.has("answers"):
		kept["answers"] = event.answers
	# The first of its rounds is the one that was held, and those before it have landed.
	if landed.has("rounds"):
		kept["rounds"] = (event.rounds as Array).slice(0, -1) + (landed.rounds as Array)
	event.merge(landed, true)
	event.merge(kept, true)
	Playback.foretell(event, _grid)
	_match.played(landed.seq)


## Shows the player who they have to choose for, and starts their time.
func _ask() -> void:
	Sounds.play(&"reaction_open")
	if _match.is_online:
		# As for a walk ([Reactions]): nothing stops for a menu there.
		PauseMenu.close()
		if UnitInfoScreen.showing != null:
			UnitInfoScreen.showing.close()
		_match.order({"kind": "choosing", "attack": _attack})
	_show_prompts()
	if _director != null and _director.is_close():
		return
	var feet: Array[Vector3] = []
	var points: Array[Vector3] = []
	for unit: Unit in _asking:
		feet.append(unit.global_position)
		points.append_array(CameraRig.standing(unit.global_position))
	_grid.show_floor_of(feet)
	if _camera_rig != null:
		_bring_into_view(points)


func _bring_into_view(points: Array[Vector3]) -> void:
	if await _camera_rig.bring_all_into_view(points):
		_framed = true
		if not _open and _go_at.is_null():
			# It is over already.
			_framed = false
			_camera_rig.release_frame(false)


## Has everything go at [param pace], and the player able to answer if they are [param asked].
func _slow_down(pace: float, asked: bool) -> void:
	if _director != null:
		_director.hold(pace, asked)
	else:
		SlowMotion.run_at(pace)


func _run_at(pace: float) -> void:
	if _director != null:
		_director.run_held_at(pace)
	else:
		SlowMotion.run_at(pace)


func _count_down(delta: float) -> void:
	var share := CREEP_SHARE * maxf(1.0 - _crept / CREEP, 0.0)
	_go_at.call(share)
	_crept += share * delta
	var total: float = _match.start.reaction_seconds
	if not _asking.is_empty():
		_left = maxf(_left - SlowMotion.unslowed(delta), 0.0)
		if _left <= 0.0:
			_take_hit()
		elif _notice != null:
			_notice.show_ours(_left, total, TITLES[_asks_for], WORDS[_asks_for])
	elif _theirs >= 0:
		if _match.choosing == ["attack", _attack]:
			_left = maxf(_left - SlowMotion.unslowed(delta), 0.0)
		if _notice != null:
			_notice.show_theirs(_match.start.sides[_theirs].name, _left, total, THEIR_WORDS[_asks_for])


func _show_prompts() -> void:
	if _prompts == null:
		return
	_find_choices()
	if _choices.is_empty():
		_put_away()
		return
	_focus = mini(_focus, _choices.size() - 1)
	var prompts: Array[ReactionPrompts.Prompt] = []
	for at in _choices.size():
		var choice := _choices[at]
		var prompt := ReactionPrompts.Prompt.new(
			choice.unit, choice.option,
			ReactionPrompts.key_of(_squad.members.find(choice.unit), choice.option))
		var blow := Blow.told(_asking[choice.unit])
		prompt.text = (
			parry_words(choice.unit.state, blow, choice.estimate) if choice.parries
			else words_for(choice.unit.state, blow))
		prompt.focused = at == _focus
		prompts.append(prompt)
	_prompts.show_prompts(prompts, TAKE_TEXT, PICK_TEXT if _choices.size() > 1 else "")


## What a prompt says of [param unit] raising its shield against [param blow]: the least and
## the most it may take either way, as how much the hit does is not rolled until it lands.
static func words_for(unit: Combatant, blow: Blow) -> String:
	var behind := unit.damage_range_behind_shield(blow)
	var without := unit.damage_range(blow)
	var text := "Raise %s: take %s, not %s" % [unit.shield().display_name, Blow.words(behind), Blow.words(without)]
	if behind == without:
		text = "Raise %s: take %s either way" % [unit.shield().display_name, Blow.words(behind)]
	if blow.critical:
		text = "Critical hit! " + text
	return text + (", overwatch ends" if unit.is_last_of_overwatch() else "")


## What a prompt says of [param unit] parrying [param blow] and striking back at [param estimate].
static func parry_words(unit: Combatant, blow: Blow, estimate: HitChance.Estimate) -> String:
	return "%sParry: take nothing, not %s, and strike back at %d%%%s" % [
		"Critical hit! " if blow.critical else "", Blow.words(unit.damage_range(blow)),
		estimate.chance, ", overwatch ends" if unit.is_last_of_overwatch() else ""]


## Works out what those of the player's who have yet to say may do, in squad panel order: to parry
## first, for one who may do either.
func _find_choices() -> void:
	_choices.clear()
	for member in _squad.members:
		if not _asking.has(member):
			continue
		var may: Dictionary = _asking[member]
		if may.parry and is_instance_valid(_striker):
			var choice := Choice.new()
			choice.unit = member
			choice.parries = true
			choice.estimate = HitChance.for_strike(
				LineOfSight.new(_grid.board), member.state, _striker.state, member.state.drawn_blade)
			_choices.append(choice)
		if may.raise:
			var choice := Choice.new()
			choice.unit = member
			choice.option = 1 if not _choices.is_empty() and _choices[-1].unit == member else 0
			_choices.append(choice)


func _put_away() -> void:
	if _prompts != null:
		_prompts.clear()
	if _notice != null:
		_notice.hide()


# --- Choosing ----------------------------------------------------------------


func _unhandled_input(event: InputEvent) -> void:
	if not _can_choose():
		return
	if event.is_action_pressed(&"reaction_continue"):
		get_viewport().set_input_as_handled()
		_take_hit()
	elif event.is_action_pressed(&"reaction_next") or event.is_action_pressed(&"reaction_previous"):
		get_viewport().set_input_as_handled()
		var step := 1 if event.is_action_pressed(&"reaction_next") else -1
		_focus = posmod(_focus + step, maxi(_choices.size(), 1))
		_show_prompts()
	elif event.is_action_pressed(&"reaction_fire"):
		get_viewport().set_input_as_handled()
		if _focus < _choices.size():
			_ask_for(_choices[_focus])
	else:
		var key := ReactionPrompts.pressed(event)
		if key.x >= 0:
			get_viewport().set_input_as_handled()
			if key.x < _squad.members.size():
				_on_prompt_picked(_squad.members[key.x], key.y)


func _can_choose() -> bool:
	return _open and not _asking.is_empty() and not _match.is_held()


func _on_prompt_picked(unit: Unit, option: int) -> void:
	if not _can_choose():
		return
	for choice in _choices:
		if choice.unit == unit and choice.option == option:
			_ask_for(choice)
			return


func _on_prompt_passed() -> void:
	if _can_choose():
		_take_hit()


## Has what [param choice] says done.
func _ask_for(choice: Choice) -> void:
	var unit := choice.unit
	if not _asking.has(unit):
		return
	var order := {"kind": "raise", "attack": _attack, "unit": unit.state.id}
	if choice.parries:
		order.kind = "parry"
		order["blade"] = unit.state.drawn_blade
		order["chance"] = choice.estimate.chance
	var number := _match.order(order)
	_asked[number] = {unit: _asking[unit]}
	_asking.erase(unit)
	_show_prompts()


## Nobody else does anything about it.
func _take_hit() -> void:
	var number := _match.order({"kind": "take", "attack": _attack})
	_asked[number] = _asking.duplicate()
	_asking.clear()
	_show_prompts()


## The battle would not have it: they have yet to say after all, with the time that is left.
func _on_refused(number: int, _why: String) -> void:
	if not _open:
		return
	for asked: int in _asked.keys():
		if number == asked or number == 0:
			_asking.merge(_asked[asked])
			_asked.erase(asked)
	if not _asking.is_empty():
		_left = maxf(_left, 1.0)
		_show_prompts()
