## Plays out on the map what a [Battle] says a unit has done: a shot, a strike, a
## grenade, a medkit, an ally stabilized, a reload, taking aim, going all out, going on overwatch or hunkering down, and what
## factions' skills have units do. Whoever's unit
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
## Walks are [Reactions]', which may have to be answered on the way, what comes of overwatch fired before
## something is done [FirstFire]'s, asking whether to shoot again [ShootAgain]'s, and turns and the order things are played in are [TurnManager]'s.
class_name Playback
extends RefCounted

## Seconds a throw holds on once its blast has gone off, so it is seen before
## anything else happens.
const AFTERMATH_SECONDS := 0.5
## Seconds a unit the player did not order squares up to whoever it strikes or
## treats before it does.
const SQUARE_UP_SECONDS := 0.35
## Seconds a unit that takes aim is looked at with its gun up.
const AIM_SECONDS := 0.5
## Seconds one that goes all out is, with its weapon up.
const ALL_OUT_SECONDS := 0.7
## Seconds one that inspires the rest cheers before they take heart and after.
const RALLY_SECONDS := [0.35, 0.55]

## The player's own shots, lined up on the action bar.
var _lined_up: ShotPlayback
## Everyone else's.
var _incoming: ShotPlayback

var _grid: CombatGrid
var _overlay: ShotOverlay
## Where a grenade in flight and its explosion are put: the map.
var _effects: Node
## Where an attack is seen from. Null in a scene without one: from above.
var _director: CameraDirector
## Meets attacks with whatever shields are raised against them, and has them parried. Null in a scene without it.
var _shields: ShieldReactions
## Whoever has parried a strike, their weapons still up to strike back with.
var _parriers: Array[Unit] = []
## Whoever has been shot at since the player lined something up for them, and has it all to do again.
var _disturbed: Unit


func _init(grid: CombatGrid, overlay: ShotOverlay, effects: Node, director: CameraDirector = null) -> void:
	_grid = grid
	_overlay = overlay
	_effects = effects
	_director = director
	_lined_up = ShotPlayback.new(grid, overlay, director)
	_lined_up.step_out_seconds = 0.15
	_lined_up.player_fire = true
	_incoming = ShotPlayback.new(grid, overlay, director)
	_incoming.step_out_seconds = Battle.STEP_SECONDS


## How long the sight line of someone else's shot hangs before it goes off.
func set_aim_seconds(seconds: float) -> void:
	_incoming.aim_seconds = seconds


## Has attacks met with shields by [param shields].
func use_shields(shields: ShieldReactions) -> void:
	_shields = shields
	_lined_up.shields = shields
	_incoming.shields = shields


## What is left of an attack that was held as it landed, told in [param event] to a player
## who has come back to the battle meanwhile, as that attack for them to see made: their map
## opened with it already under way.
func whole(event: Dictionary) -> Dictionary:
	var attack := event.duplicate()
	attack.kind = event.of
	var unit := _grid.unit(event.unit)
	if attack.kind == "shot" and unit != null and unit.has_magazine():
		# Spent already, and about to be seen to be.
		unit.state.drawn = event.shot.gun
		unit.rounds += 1
	return attack


## Tells whoever goes down in [param event], which is about to be played on [param grid]'s map, where they come to lie
## ([member Unit.falls_to]): they may be between two tiles as they are struck, or on ground that is about to go.
static func foretell(event: Dictionary, grid: CombatGrid) -> void:
	var changed: Dictionary = event.get("changed", {})
	for id: int in changed:
		var unit := grid.unit(id)
		if unit != null and unit.is_up() and changed[id].health <= 0:
			unit.falls_to = changed[id].position


## Plays out [param event], something [param unit] has done. [param ours] says the
## player ordered it, having lined it up. Await it: it returns once it is all over.
func play(event: Dictionary, unit: Unit, ours: bool) -> void:
	var lined_up := ours and unit != _disturbed
	match event.kind:
		"shot":
			var shot := shot_of(event)
			if shot != null:
				var playing := _lined_up if ours else _incoming
				await playing.play(unit, shot, Ballistics.Outcome.told(event), null, lined_up)
		"strike":
			# One made as a reaction was never lined up, whoever's it is.
			await _strike(event, unit, lined_up and not event.reaction)
		"throw":
			await _throw(event, unit)
		"heal":
			await _heal(event, unit, lined_up)
		"stabilize":
			await _stabilize(event, unit, lined_up)
		"mark":
			await _mark(event, unit, ours)
		"reload":
			unit.draw_gun(event.gun)
			await unit.reload()
			if is_instance_valid(unit):
				await unit.recover()
		"overwatch":
			unit.draw_gun(event.gun)
			unit.overwatching = true
		"hunker":
			unit.hunkered = true
		"aim":
			await _aim(unit)
		"all_out":
			await _go_all_out(unit)
		"lend":
			await _lend(event, unit, ours)
		"inspire":
			await _inspire(event, unit)
		"devote":
			await _devote(event, unit)
		"debt":
			await _name_debt(event, unit, ours)
	# Still so for the shots that follow it out of the same magazine.
	if not (event.has("unleashed") and event.get("goes_on", false)):
		_disturbed = null


## [param unit] has been shot at before it did what it was about to, or null, nobody has: what the player had lined up
## for it is no longer, and it gets ready again as anyone else's would. If it was in the middle of emptying a magazine it is
## back in its cover once this returns.
func disturb(unit: Unit) -> void:
	_disturbed = unit
	await _lined_up.break_off()
	await _incoming.break_off()


## Shows whoever attacks and whoever they shoot at, strike or cleave through in [param event], out of the
## fog of war if that is where they are. Nothing else a unit does gives it away.
func bring_out(event: Dictionary) -> void:
	if _grid.fog == null or not event.kind in ["shot", "strike", "throw"]:
		return
	var ids: Array[int] = [event.unit]
	if event.kind == "shot":
		ids.append(event.shot.target)
	elif event.kind == "strike":
		ids.append(event.target)
		for entry: Array in event.cleaved:
			ids.append(entry[0])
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


## The shot [param event] tells of, or null if whoever it was at is not there. But one that somebody else asked for
## ([Assist]) is fired at where they stood all the same: it is at somebody nobody sees, who only says where that is.
func shot_of(event: Dictionary) -> LineOfSight.Shot:
	var target := _grid.board.combatant(event.shot.target)
	if Unit.of(target) != null:
		return LineOfSight.Shot.told(event.shot, target)
	if not event.has("assists"):
		return null
	var gone := Combatant.new()
	gone.id = event.shot.target
	gone.health = 0
	gone.position = _grid.tile_position(event.shot.target_tile)
	return LineOfSight.Shot.told(event.shot, gone)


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
			var free := unit.free_moves
			# Read now: one that this is the end of is gone by then.
			var over := _eye_over(unit)
			var news := unit.settle(changed[id])
			if unit.free_moves > free:
				news.append("Free Move")
			for words in news if _overlay != null and _grid.shows(unit) else ([] as Array[String]):
				_overlay.flash_pickup(over, words, GrudgeBadge.COLOR if words.contains("Grudge") else ShotOverlay.GOLD_COLOR)
	_call_loot(event)
	for id: int in changed:
		var unit := _grid.unit(id)
		if unit != null and unit != walking:
			unit.stand_in_place()
	look_about()


## Calls the gold the player's own have earned with kills, over each of them ([code]looted[/code]).
func _call_loot(event: Dictionary) -> void:
	var looted: Dictionary = event.get("looted", {})
	for id: int in looted:
		var unit := _grid.unit(id)
		if unit == null or not unit.is_in_group(BattleMap.PLAYERS):
			continue
		Sounds.play_at(&"coin_pickup", _eye_over(unit))
		if _overlay != null:
			_overlay.flash_pickup(_eye_over(unit), "+%d Gold" % looted[id])


## Has everyone on the map look whether they are near an enemy whose presence tells on them ([method Unit.look_about]), as
## anybody's being somewhere else may have changed that.
func look_about() -> void:
	var sight := LineOfSight.new(_grid.board)
	for each in _grid.board.combatants:
		var unit := Unit.of(each)
		if unit != null:
			unit.look_about(sight)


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
	unit.draw_blade(event.blade)
	if _director != null:
		_director.open_strike(unit, target)
	if not ours:
		unit.ready_strike(target.global_position)
		await _wait(SQUARE_UP_SECONDS)
	var landing := Callable()
	if _director != null:
		await _director.before_trigger()
		landing = func() -> void: _director.landing(event.damage != null)
	# Where to call what it does to anyone it cleaves through, likewise, or whoever may yet parry it.
	var marks := {event.target: mark}
	for id: int in (event.cleaved as Array).map(func(entry: Array) -> int: return entry[0]) + event.get("held", {}).keys():
		var other := _grid.unit(id)
		if other != null:
			marks[id] = _eye_over(other)
	var meeting := Callable()
	if _shields != null and Shield.may_meet(event):
		meeting = _meet_blow.bind(event, unit)
	await unit.strike(target, event, _grid, landing, meeting)
	if _overlay != null:
		_overlay.flash_results(results_of(event, marks), ours)
	await unit.recover()
	if not ours and is_instance_valid(unit):
		unit.stand_easy()
	for id: int in event.parried:
		var parrier := _grid.unit(id)
		if parrier != null:
			_parriers.append(parrier)
	if not event.get("goes_on", false):
		await ease_parriers()


## Has everyone who has parried a strike lower their weapons, there being nobody left to strike back.
func ease_parriers() -> void:
	for parrier in _parriers.duplicate():
		if is_instance_valid(parrier):
			await parrier.recover()
			parrier.stand_easy()
	_parriers.clear()


## What to call over everyone a strike reached, for [method ShotOverlay.flash_results], each
## where [param marks] has them by id: the damage, and in a word whatever else came of it
## for its target.
static func results_of(event: Dictionary, marks: Dictionary) -> Array:
	var results := []
	for id: int in event.parried:
		if marks.has(id):
			results.append([marks[id], "PARRIED", false])
	if event.damage == null and not event.parried.has(event.target):
		return [[marks[event.target], "MISS", false]]
	for entry: Array in event.cleaved:
		if marks.has(entry[0]):
			results.append([marks[entry[0]], "%d%s" % [entry[1], "\nStunned" if entry[2] else ""], true])
	if event.damage == null:
		return results
	var words := "%d" % event.damage
	if not event.hit:
		words = "GRAZE %d" % event.damage
	elif event.critical:
		words = "CRITICAL %d" % event.damage
	var more: Array[String] = []
	if event.stunned:
		more.append("Stunned")
	if event.shredded > 0:
		more.append("-%d Armor" % event.shredded)
	if event.slammed:
		more.append("Slammed")
	results.append([marks[event.target], words + ("" if more.is_empty() else "\n" + ", ".join(more)), event.hit])
	return results


## Stops the blow of [param unit]'s that [param event] tells of, for a shield to be raised
## against it.
func _meet_blow(event: Dictionary, unit: Unit) -> void:
	await _shields.meet(event, unit.global_position, func(share: float) -> void:
		if unit.model != null:
			unit.model.go_at(share))


func _throw(event: Dictionary, unit: Unit) -> void:
	var grenade := Combatant.item_at(event.grenade) as Grenade
	if grenade == null:
		return
	# The arc is the same worked out here as where it was thrown.
	var throw := Throwing.new(_grid.board).plan(_grid.tile_at(unit.global_position), event.tile)
	if _director != null:
		_director.open_throw(unit, throw)
		await _director.before_trigger()
	var landed: Array = await unit.throw_at(throw, grenade, _grid, _fly.bind(event))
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
## [param grenade] going off at the end of it, on those [param event] says it caught, who
## are not shown before if nobody sees them. Handed to [method Unit.throw_at], which holds
## the blast until it returns, as the grenade arrives, with what comes of it: a
## [code][unit, damage][/code] pair for everyone caught, and its [Toll].
func _fly(throw: Throwing.Throw, grenade: Grenade, release: Vector3, event: Dictionary) -> Array:
	var meeting := Callable()
	if _shields != null and Shield.may_meet(event):
		meeting = func(go_at: Callable) -> void: await _shields.meet(event, throw.end, go_at)
	if _effects != null:
		var flying := ThrownGrenade.new()
		flying.show_model(grenade.model)
		_effects.add_child(flying)
		if _director != null:
			_director.flying(flying, ThrownGrenade.flight_seconds(throw))
		await flying.fly(throw, release, meeting)
		if _director != null:
			_director.landing(true)
		Explosion.go_off(_effects, throw.end, grenade.blast_size)
	var caught := []
	var in_blast: Array[Unit] = []
	for entry: Array in event.caught:
		var hurt := _grid.unit(entry[0])
		if hurt != null:
			caught.append([hurt, entry[1]])
			in_blast.append(hurt)
	if _grid.fog != null:
		_grid.fog.bring_out(in_blast)
	return [caught, Toll.told(event.toll) if event.toll != null else Toll.none()]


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
	var in_reach := target == unit or Tactics.is_next_to(
		_grid.tile_at(unit.global_position), _grid.tile_at(target.global_position))
	await unit.use_medkit(target, from, kit, event.gained, Callable() if in_reach else _toss.bind(kit))
	if _overlay != null and _grid.shows(target):
		_overlay.flash_heal(mark, "+%d HP" % event.gained, ours)
	await unit.recover()
	await target.rise()
	if not ours:
		unit.stand_easy()


## Shows [param unit] stabilizing an ally who is down: it kneels to them, and they get up. Only as much of it as is not in the
## fog of war.
func _stabilize(event: Dictionary, unit: Unit, ours: bool) -> void:
	var target := _grid.unit(event.target)
	if target == null:
		return
	var mark := _eye_over(target)
	var seen: Array[Vector3] = []
	for each: Unit in [unit, target]:
		if _grid.shows(each):
			seen.append(each.global_position)
	_grid.show_floor_of(seen)
	if not ours:
		unit.attend(target)
		await _wait(SQUARE_UP_SECONDS)
	await unit.stabilize(target, event.gained)
	if _overlay != null and _grid.shows(target):
		_overlay.flash_heal(mark, "Stabilized", ours)
	await unit.recover()
	await target.rise()
	if not ours:
		unit.stand_easy()


## Shows [param kit] in flight from the hand at [param from] to the ally at [param to], and returns as it
## gets there. No grenade, so it breaks no glass on its way.
func _toss(from: Vector3, to: Vector3, kit: Medkit) -> void:
	if _effects == null:
		return
	var flying := ThrownGrenade.new()
	flying.remove_from_group(ThrownGrenade.GROUP)
	flying.show_model(kit.model)
	_effects.add_child(flying)
	await flying.fly(Throwing.toss(from, to))


## Shows [param unit] mark an enemy: it points them out, and they are marked. Only as much of it as is not in
## the fog of war.
func _mark(event: Dictionary, unit: Unit, ours: bool) -> void:
	var target := _grid.unit(event.target)
	if target == null:
		return
	var seen: Array[Vector3] = []
	for each: Unit in [unit, target]:
		if _grid.shows(each):
			seen.append(each.global_position)
	_grid.show_floor_of(seen)
	if not ours:
		unit.attend(target)
		await _wait(SQUARE_UP_SECONDS)
	await unit.point_out(target, event.changed[event.target].marks)
	if _overlay != null and _grid.shows(target):
		_overlay.flash_mark(_eye_over(target), ours)
	await unit.recover()
	if not ours:
		unit.stand_easy()


## Shows [param unit] taking aim: its gun up for a moment, at the nearest enemy the player is shown, or as it faces.
func _aim(unit: Unit) -> void:
	var nearest := _nearest_foe(unit)
	await unit.take_aim(unit.aim_point(nearest, _grid) if nearest != null else null)
	if _overlay != null and _grid.shows(unit):
		_overlay.flash_pickup(_eye_over(unit), "Aiming", AimBadge.COLOR)
	await _wait(AIM_SECONDS)
	unit.stand_easy()


## Shows [param unit] throwing everything into its attacks: out from behind its cover with its weapon up for a moment, at
## the nearest enemy the player is shown, or as it faces.
func _go_all_out(unit: Unit) -> void:
	var nearest := _nearest_foe(unit)
	unit.go_all_out(nearest.global_position if nearest != null else null)
	if _overlay != null and _grid.shows(unit):
		_overlay.flash_pickup(_eye_over(unit), "All Out!", AllOutBadge.COLOR)
	await _wait(ALL_OUT_SECONDS)
	unit.stand_easy()


## Shows [param unit] handing one of its actions to somebody else on its side: it waves them on.
func _lend(event: Dictionary, unit: Unit, ours: bool) -> void:
	var target := _grid.unit(event.target)
	if target == null:
		return
	await _beckon(unit, target, ours)
	if is_instance_valid(target):
		target._sound(&"mark")
		target.actions_remaining += 1
		if _overlay != null and _grid.shows(target):
			_overlay.flash_results([[_eye_over(target), "+1 Action", true, LendAction.COLOR]], ours)
	await _ease_off(unit, ours)


## Shows [param unit] naming what an enemy owes: it points them out, and there is one Grudge Mark more on them.
func _name_debt(event: Dictionary, unit: Unit, ours: bool) -> void:
	var target := _grid.unit(event.target)
	if target == null:
		return
	await _beckon(unit, target, ours)
	if is_instance_valid(target):
		target._sound(&"mark")
		var told: Dictionary = event.changed[target.id]
		var more: int = told.grudges[unit.state.side] - target.state.grudge_of(unit.state.side)
		target.take_faction_facts(told)
		if _overlay != null and _grid.shows(target):
			_overlay.flash_results(
				[[_eye_over(target), "+%s" % GrudgeBadge.words(more), true, GrudgeBadge.COLOR]], ours)
	await _ease_off(unit, ours)


## Has [param unit] turn to [param target], unless it has already, being [param ours], and point at them: as much of it as
## is not in the fog of war. Returns with its arm out.
func _beckon(unit: Unit, target: Unit, ours: bool) -> void:
	var seen: Array[Vector3] = []
	for each: Unit in [unit, target]:
		if _grid.shows(each):
			seen.append(each.global_position)
	_grid.show_floor_of(seen)
	if not ours:
		unit.attend(target)
		await _wait(SQUARE_UP_SECONDS)
	await unit.point_at(target)


func _ease_off(unit: Unit, ours: bool) -> void:
	await unit.recover()
	if not ours:
		unit.stand_easy()


## Shows [param unit] inspiring everyone it reached: it cheers, they take heart, and those who are hurt mend a little.
func _inspire(event: Dictionary, unit: Unit) -> void:
	unit.celebrate()
	unit._sound(&"all_out")
	await _wait(RALLY_SECONDS[0])
	var called := []
	for entry: Array in event.reached:
		var ally := _grid.unit(entry[0])
		if ally == null:
			continue
		ally.take_faction_facts(event.changed[entry[0]])
		var words := "Inspired"
		if entry[1] > 0:
			ally._sound(&"medkit_heal")
			ally.health += entry[1]
			words += "\n+%d HP" % entry[1]
		if _grid.shows(ally):
			called.append([_eye_over(ally), words, true, FactionBadges.INSPIRED_COLOR])
	if _overlay != null and not called.is_empty():
		_overlay.flash_results(called, false)
	await _wait(RALLY_SECONDS[1])
	unit.stand_easy()


## Shows [param unit] taking up a Devotion, which is its own from the moment its hand is up to the sky.
func _devote(event: Dictionary, unit: Unit) -> void:
	await unit.devote()
	if not is_instance_valid(unit):
		return
	unit._sound(&"all_out")
	unit.take_faction_facts(event.changed[unit.id])
	if _overlay != null and _grid.shows(unit):
		_overlay.flash_pickup(_eye_over(unit), FactionBadges.devotion_words(event.to), FactionBadges.DEVOTION_COLOR)
	await unit.recover()
	if is_instance_valid(unit):
		unit.stand_easy()


## The enemy of [param unit]'s nearest to it that the player is shown, or null.
func _nearest_foe(unit: Unit) -> Unit:
	var nearest: Unit = null
	var here := unit.global_position
	for each in _grid.board.combatants:
		var foe := Unit.of(each)
		if foe == null or each.side == unit.state.side or not each.is_up() or not _grid.shows(foe):
			continue
		if nearest == null or here.distance_squared_to(foe.global_position) < here.distance_squared_to(nearest.global_position):
			nearest = foe
	return nearest


## Where a result is called over [param unit]: at its eye.
func _eye_over(unit: Unit) -> Vector3:
	return _grid.cell_center(LineOfSight.eye_cell(_grid.tile_at(unit.global_position)))


func _wait(seconds: float) -> void:
	await _grid.get_tree().create_timer(seconds, false).timeout
