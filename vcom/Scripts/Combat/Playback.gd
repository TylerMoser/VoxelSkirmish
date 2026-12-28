## Plays out on the map what a [Battle] says a unit has done: a shot, a strike, a
## grenade, a medkit, a reload, going on overwatch or hunkering down. Whoever's unit
## it is, the player's own, the computer's or another player's, it is played by the
## same code from the same message, and only for show: what came of it was settled
## before it was told.
##
## It changes what this game knows of the units as each thing is seen to happen, and
## once it has ([method settle]) puts right anything that still differs from what
## the battle says.
##
## Whoever has a part in an attack is shown while it plays out, wherever in the fog of
## war they are ([method bring_out]), as XCOM 2 shows an enemy it has fire from the fog:
## from before the camera goes to them until whoever plays it lets them back
## ([method let_back]). Anyone caught in a blast is only shown as it goes off.
##
## Walks are [Reactions]', which may have to be answered on the way, and turns and
## the order things are played in are [TurnManager]'s.
class_name Playback
extends RefCounted

## Seconds a throw holds on once its blast has gone off, so it is seen before
## anything else happens.
const AFTERMATH_SECONDS := 0.5
## Seconds a unit the player did not order squares up to whoever it strikes or
## treats before it does.
const SQUARE_UP_SECONDS := 0.35

## The player's own shots, lined up on the action bar.
var _lined_up: ShotPlayback
## Everyone else's.
var _incoming: ShotPlayback

var _grid: CombatGrid
var _overlay: ShotOverlay
## Where a grenade in flight and its explosion are put: the map.
var _effects: Node


func _init(grid: CombatGrid, overlay: ShotOverlay, effects: Node) -> void:
	_grid = grid
	_overlay = overlay
	_effects = effects
	_lined_up = ShotPlayback.new(grid, overlay)
	_lined_up.step_out_seconds = 0.15
	_lined_up.player_fire = true
	_incoming = ShotPlayback.new(grid, overlay)
	_incoming.step_out_seconds = Battle.STEP_SECONDS


## How long the sight line of someone else's shot hangs before it goes off.
func set_aim_seconds(seconds: float) -> void:
	_incoming.aim_seconds = seconds


## Plays out [param event], something [param unit] has done. [param ours] says the
## player ordered it, having lined it up. Await it: it returns once it is all over.
func play(event: Dictionary, unit: Unit, ours: bool) -> void:
	match event.kind:
		"shot":
			var shot := shot_of(event)
			if shot != null:
				var playing := _lined_up if ours else _incoming
				await playing.play(unit, shot, Ballistics.Outcome.told(event), null, ours)
		"strike":
			await _strike(event, unit, ours)
		"throw":
			await _throw(event, unit)
		"heal":
			await _heal(event, unit, ours)
		"reload":
			await unit.reload()
			if is_instance_valid(unit):
				await unit.recover()
		"overwatch":
			unit.overwatching = true
		"hunker":
			unit.hunkered = true


## Shows whoever attacks and whoever they shoot at or strike in [param event], out of the
## fog of war if that is where they are. Nothing else a unit does gives it away.
func bring_out(event: Dictionary) -> void:
	if _grid.fog == null or not event.kind in ["shot", "strike", "throw"]:
		return
	var ids: Array[int] = [event.unit]
	if event.kind == "shot":
		ids.append(event.shot.target)
	elif event.kind == "strike":
		ids.append(event.target)
	var units: Array[Unit] = []
	for id in ids:
		var unit := _grid.unit(id)
		if unit != null:
			units.append(unit)
	_grid.fog.bring_out(units)


## Lets everyone shown for an attack back into the fog of war, those the squad does not
## see. [param linger] is how many seconds they are given to be looked at first, if
## there is anyone who only that attack showed.
func let_back(linger := 0.0) -> void:
	if _grid.fog == null:
		return
	if linger > 0.0 and _grid.fog.has_brought_out():
		await _wait(linger)
	_grid.fog.let_back()


## Where a shot's two ends stand, for the camera to have in view: [param shooter] where
## it is and where it steps out to, and its target where it is and where it is seen
## leaning out.
func ends_of(shooter: Unit, shot: LineOfSight.Shot) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for feet: Vector3 in [
		shooter.global_position, _grid.tile_position(shot.from), shot.target.position, _grid.tile_position(shot.seen_at),
	]:
		points.append_array(CameraRig.standing(feet))
	return points


## The shot [param event] tells of, or null if whoever it was at is not there.
func shot_of(event: Dictionary) -> LineOfSight.Shot:
	var target := _grid.board.combatant(event.shot.target)
	return LineOfSight.Shot.told(event.shot, target) if Unit.of(target) != null else null


## Puts everyone as [param event] says they now stand, once it has been played out,
## waiting for anyone dropping as the ground gives way under them. [param walking],
## if anyone, is still on their way and is left where they are.
func settle(event: Dictionary, walking: Unit = null) -> void:
	while anyone_falling(walking):
		await _grid.get_tree().process_frame
	var changed: Dictionary = event.get("changed", {})
	for id: int in changed:
		var unit := _grid.unit(id)
		if unit != null:
			unit.settle(changed[id])
	for id: int in changed:
		var unit := _grid.unit(id)
		if unit != null and unit != walking:
			unit.stand_in_place()


## Whether anyone but [param walking] is on the move, as a unit whose floor a blast
## broke is while it drops to the ground below.
func anyone_falling(walking: Unit = null) -> bool:
	for node in _grid.get_tree().get_nodes_in_group(Unit.GROUP):
		if node != walking and (node as Unit).is_moving():
			return true
	return false


func _strike(event: Dictionary, unit: Unit, ours: bool) -> void:
	var target := _grid.unit(event.target)
	if target == null:
		return
	# Read where to call the result now: a target that dies is gone by then.
	var mark := _eye_over(target)
	# Both seen as the blow is struck, as both ends of a shot are as it fires.
	_grid.show_floor_of([unit.global_position, target.global_position])
	if not ours:
		unit.ready_strike(target.global_position)
		await _wait(SQUARE_UP_SECONDS)
	await unit.strike(target, event.damage)
	if _overlay != null:
		var hit: bool = event.damage != null
		_overlay.flash_result(mark, "%d" % event.damage if hit else "MISS", hit, ours)
	await unit.recover()
	if not ours:
		unit.stand_easy()


func _throw(event: Dictionary, unit: Unit) -> void:
	var grenade := Combatant.item_at(event.grenade) as Grenade
	if grenade == null:
		return
	# The arc is the same worked out here as where it was thrown.
	var throw := Throwing.new(_grid.board).plan(_grid.tile_at(unit.global_position), event.tile)
	var caught := []
	var in_blast: Array[Unit] = []
	for entry: Array in event.caught:
		var hurt := _grid.unit(entry[0])
		if hurt != null:
			caught.append([hurt, entry[1]])
			in_blast.append(hurt)
	var landed: Array = await unit.throw_at(
		throw, grenade, caught, Toll.told(event.toll), _grid, _fly.bind(in_blast))
	if _overlay != null and not landed.is_empty():
		var results := []
		for entry: Array in landed:
			results.append([entry[0], "%d" % entry[1], true])
		# Over the heads: no panel holds the space above them.
		_overlay.flash_results(results, false)
	# Hold on while the blast plays out, so whatever comes next is worked out on the
	# ground as it now stands; [method settle] waits for anyone knocked off it.
	await _wait(AFTERMATH_SECONDS)


## Shows [param throw] in flight from [param release], the thrower's hand, and
## [param grenade] going off at the end of it, on [param in_blast], who are not shown
## before if nobody sees them. Handed to [method Unit.throw_at], which holds the blast
## until it returns, as the grenade arrives.
func _fly(throw: Throwing.Throw, grenade: Grenade, release: Vector3, in_blast: Array[Unit]) -> void:
	if _effects != null:
		var flying := ThrownGrenade.new()
		flying.show_model(grenade.model)
		_effects.add_child(flying)
		await flying.fly(throw, release)
		Explosion.go_off(_effects, throw.end, grenade.blast_size)
	if _grid.fog != null:
		_grid.fog.bring_out(in_blast)


func _heal(event: Dictionary, unit: Unit, ours: bool) -> void:
	var target := _grid.unit(event.target)
	var from := _grid.unit(event.from)
	var kit := Combatant.item_at(event.kit) as Medkit
	if target == null or from == null or kit == null:
		return
	var mark := _eye_over(target)
	# Either may be in the fog of war, where the floor they are on is nobody's to know.
	var seen: Array[Vector3] = []
	for each: Unit in [unit, target]:
		if _grid.shows(each):
			seen.append(each.global_position)
	_grid.show_floor_of(seen)
	if not ours:
		unit.attend(target)
		await _wait(SQUARE_UP_SECONDS)
	await unit.use_medkit(target, from, kit, event.gained)
	if _overlay != null and _grid.shows(target):
		_overlay.flash_heal(mark, "+%d HP" % event.gained, ours)
	await unit.recover()
	if not ours:
		unit.stand_easy()


## Where a result is called over [param unit]: at its eye.
func _eye_over(unit: Unit) -> Vector3:
	return _grid.cell_center(LineOfSight.eye_cell(_grid.tile_at(unit.global_position)))


func _wait(seconds: float) -> void:
	await _grid.get_tree().create_timer(seconds, false).timeout
