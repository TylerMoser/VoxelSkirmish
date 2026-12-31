## Plays out a shot the [Battle] says was taken, anyone's. The shooter turns to its
## target with its gun up, leans out of cover if the shot needs it, still facing
## the target, the sight line hangs long enough to be seen, the round flies to
## where the battle says it went, the result is called over the target as it lands,
## and the shooter settles back into cover and lowers its gun. A target the
## shot only sees where it leans out of its own cover is seen leaning out there
## from the moment the shooter turns to it until the shooter is back in cover.
## Stepping out changes nothing of who sees whom: that is worked out from where a unit
## could lean out to already ([LineOfSight]), so to that it stays on its tile.
##
## A shot the player lined up on the action bar has had all of that already, its shooter's
## figure having stepped out as it was, so it goes off at once.
##
## One of those that empty a magazine, with another still to come ([method Battle._unleash]), leaves the shooter out there with
## its gun up, and the next goes off from there at once. Should something else come first, [method break_off] has it go back.
##
## Where it is seen from, close to or from above, is the [CameraDirector]'s to say, told
## as each part of it comes.
##
## One that somebody else asked for ([Assist]) may be at somebody who has gone down since, or been knocked off the map: it
## is fired at where they stood.
##
## The shot itself is [method Unit.shoot_at], whoever takes it. As the shooter
## turns to its target, the floor changes if it must for both of them to be seen,
## as for every shot ([method CombatGrid.show_shot]).
class_name ShotPlayback
extends RefCounted

## Seconds the shooter takes to lean out of cover, and to settle back in.
var step_out_seconds := 0.2
## How long the sight line hangs before the shot goes off.
var aim_seconds := 0.45
## Seconds between one shot and the next of those that empty a magazine, over what the gun itself takes: each is an attack
## of its own, and is to be seen to be.
var between_seconds := 0.3
## True for the squad's own fire. It is drawn as the player's aim, reticle and
## odds, rather than as the paler line of fire coming in.
var player_fire := false
## Meets a shot with whatever shields are raised against it. Null in a scene without it.
var shields: ShieldReactions

var _grid: CombatGrid
## Null in a scene without one: the shot still happens, it just is not drawn.
var _overlay: ShotOverlay
## Null in a scene without one: every shot is seen from above.
var _director: CameraDirector
## Whoever is still up with another shot of the same magazine to come, or null; and whoever it is at, if they were
## made to lean out for it.
var _still_up: Unit
var _leaning: Unit


func _init(grid: CombatGrid, overlay: ShotOverlay, director: CameraDirector = null) -> void:
	_grid = grid
	_overlay = overlay
	_director = director


## [param shooter] takes [param shot], which came to [param outcome]. [param estimate]
## is the odds it was taken at, drawn with the squad's own fire; [param lined_up] says
## the player had it lined up already.
## Await it to wait until the shooter is back in cover.
func play(
	shooter: Unit, shot: LineOfSight.Shot, outcome: Ballistics.Outcome, estimate: HitChance.Estimate = null,
	lined_up := false
) -> void:
	# Null once they are gone.
	var target := Unit.of(shot.target)
	_grid.show_shot(shooter, shot)
	var still_up := _still_up == shooter
	_still_up = null
	var cover: Vector3 = shooter.state.pinned if still_up and shooter.state.pinned != null else shooter.global_position
	var eye := _grid.cell_center(LineOfSight.eye_cell(shot.from))
	# Before the aim, which is taken at where the target leans out to.
	if shot.leaning and not lined_up and target != null:
		target.lean_out(shot.seen_at, eye, _grid)
	# Read where to call the result now: a target that dies is gone by then.
	var mark := (
		_grid.cell_center(LineOfSight.eye_cell(shot.target_tile)) + target.lean() if target != null
		else _grid.cell_center(LineOfSight.eye_cell(shot.seen_at)))
	if _director != null:
		_director.open_shot(shooter, shot, lined_up)

	if not lined_up:
		shooter.show_gun(shot.gun)
		shooter.aim_at(shooter.aim_point(target, _grid) if target != null else mark)
	if not shot.stepped_out:
		# From behind it after all, with the target somewhere else since the last.
		await shooter.come_back(step_out_seconds)
	else:
		shooter.state.pinned = cover
		# As far as its figure has stepped out already, lining the shot up.
		shooter.take_up_step()
		var out := _grid.tile_position(shot.from)
		var left := shooter.global_position.distance_to(out)
		if left > 0.01:
			await shooter.walk([out], step_out_seconds * minf(left, 1.0), true)
	if _overlay != null and not lined_up and not still_up:
		if player_fire and estimate != null and target != null:
			_overlay.show_shot(eye, mark, shot, estimate)
		elif not player_fire or target == null:
			_overlay.show_incoming(eye, mark)
		await _grid.get_tree().create_timer(aim_seconds, false).timeout
		# The round takes over from the sight line once it is fired.
		_overlay.clear()
	if _director != null:
		await _director.before_trigger()

	if outcome.message.get("marked", false) and target != null:
		target.be_marked(outcome.message.changed[target.state.id].marks)
		if _overlay != null:
			_overlay.call_mark(mark)
	var landing := _Landing.new(shot, outcome, mark)
	await shooter.shoot_at(shot, outcome, _grid, _show_round, _land_round.bind(landing), _meet.bind(shooter, outcome))
	# A pump worked after the shot, before anything else is done with the gun.
	await shooter.recover()

	if outcome.message.has("unleashed") and outcome.message.get("goes_on", false):
		_still_up = shooter
		if shot.leaning and not lined_up:
			_leaning = target
		await _grid.get_tree().create_timer(between_seconds, false).timeout
		return
	await shooter.come_back(step_out_seconds)
	if lined_up:
		return
	shooter.stand_easy()
	if shot.leaning:
		_leaning = target
	_let_lean_back()


## Whoever was left with another shot to come has something else happen first, or never takes it: they are back in their
## cover once this returns, whoever they were shooting at behind theirs again.
func break_off() -> void:
	_let_lean_back()
	if is_instance_valid(_still_up):
		var shooter := _still_up
		_still_up = null
		await shooter.come_back(step_out_seconds)
	_still_up = null


func _let_lean_back() -> void:
	if is_instance_valid(_leaning):
		_leaning.lean_back()
	_leaning = null


## Draws [param fired] on its way, and returns how many seconds it takes to land.
func _show_round(fired: Ballistics.Round) -> float:
	return _overlay.show_round(fired) if _overlay != null else 0.0


## Stops [param outcome], a shot of [param shooter]'s about to hit, for a shield to be raised
## against it.
func _meet(shooter: Unit, outcome: Ballistics.Outcome) -> void:
	if shields == null:
		return
	await shields.meet(outcome.message, shooter.global_position, func(share: float) -> void:
		if _overlay != null:
			_overlay.rounds_go_at = share)
	if outcome.message.has("held"):
		outcome.go_on()


## [param arrived] lands now, one of the rounds of [param shot]: what follows is what it does
## there, which the view may cut to first. What the shot has come to so far is called over
## the target, each hit adding to the last; that every round missed, only once the last has. The shots
## that follow the one that brings them down, out of the same magazine, are nothing to call.
func _land_round(arrived: Ballistics.Round, shot: _Landing) -> void:
	shot.landed += 1
	shot.damage += arrived.damage
	shot.hits += int(arrived.hit)
	shot.criticals += int(arrived.critical)
	var rounds := floori(float(shot.outcome.rounds.size()) / shot.outcome.message.get("shots", 1))
	if shot.landed > rounds:
		return
	var last := shot.landed == rounds
	if _director != null:
		_director.landing(arrived.hit, arrived.hit and shot.target.health <= arrived.damage, last)
	if _overlay == null or not (arrived.hit or last):
		return
	var text := "%d" % shot.damage if shot.hits > 0 else "MISS"
	if shot.criticals > 0:
		text = "CRITICAL " + text
	if last and rounds > 1 and shot.hits > 0:
		text += " (%d of %d hit)" % [shot.hits, rounds]
	if last and shot.outcome.message.get("stunned", false):
		text += "\nStunned"
	# Under the target when the odds panel held the space over it.
	_overlay.flash_result(shot.mark, text, shot.hits > 0, player_fire)


## How a shot is going as its rounds land: how many have, how many of them hit, critically
## and for how much, and where that is called.
class _Landing:
	var outcome: Ballistics.Outcome
	var target: Combatant
	var mark: Vector3
	var landed := 0
	var hits := 0
	var criticals := 0
	var damage := 0

	func _init(shot: LineOfSight.Shot, came_to: Ballistics.Outcome, at: Vector3) -> void:
		outcome = came_to
		target = shot.target
		mark = at
