## What a computer-controlled unit has to go by in choosing what it does next, and the sums it
## chooses with: where it can get to, who it takes its enemies to be up against and where, what it could do to them from any
## tile, and what they could do to it there.
##
## These are the building blocks that every kind of enemy, and every [AIBehavior] and [AIConsideration], shares. They know
## the unit's own side as it is, and the other side only as the side knows it ([Intel]). To ask the rules what
## comes of somebody standing somewhere, they are imagined there ([method imagine], [method stand_at]), so every answer is
## the rules' own ([LineOfSight], [HitChance], [Blow]), about the battle as the unit believes it to be. Whoever
## imagines has to come to again ([method come_to]) before anything else is done.
##
## A new one is made for every decision, so what it has worked out holds for as long as it is there.
##
## Everything is reckoned in points of health: an attack is worth the damage it may be expected to do, and a place is as bad as what may
## be expected to be done to somebody in it. What they make of the two is the unit's [member temper].
class_name Tactics
extends RefCounted

## How many steps a search for the way somewhere looks ahead: enough to cross any map.
const ACROSS_THE_MAP := 400
## How far off, in tiles across the ground, anybody is still reckoned with as somebody to attack or be attacked by.
const REACH_OF_MIND := 40.0
## What part of the damage somebody could do to the unit if they had it in sight is reckoned with where they have not, and
## within how many tiles: they may move too. And what part of what they could do with a melee weapon after walking
## up to it.
const LURKING := 0.3
const LURKING_REACH := 14.0
const CHARGING := 0.7
## The chance to hit that is taken for a shot at somebody nobody has in sight.
const USUAL_CHANCE := 0.5

## The unit deciding.
var unit: Combatant
## What sort of fighter it is, in numbers: its [EnemyAI]'s to say.
var temper := Temperament.new()
var board: Board
var sight: LineOfSight
var intel: Intel
## The tile it stands on, and everywhere it can walk to this turn, round everybody its side sees.
var here: Vector3i
var reach: Board.Reach
## Its enemies who are up, as far as its side knows, and the others of its own side: those up, and those down.
var contacts: Array[Intel.Contact] = []
var friends: Array[Combatant] = []
var fallen: Array[Combatant] = []

## What has been worked out already, each by what it was worked out for.
var _shots := {}
var _hurts := {}
var _threats := {}
var _fire := {}
var _steps := {}
var _best_range := -1
var _recalled := {}


## A shot the unit would have from somewhere, and its odds there.
class Attack:
	var shot: LineOfSight.Shot
	var estimate: HitChance.Estimate


func _init(deciding: Combatant, on: Board, known: Intel) -> void:
	unit = deciding
	board = on
	intel = known
	sight = LineOfSight.new(board)
	here = board.tile_at(unit.position)
	contacts = intel.standing()
	for other in board.combatants:
		if other == unit or other.side != unit.side or other.is_dead():
			continue
		if other.is_up():
			friends.append(other)
		else:
			fallen.append(other)
	reach = board.find_reachable(
		here, unit.tiles_for(unit.moves_left()), sight.known_obstacles(unit), sight.known_bodies(unit))


## Whether units on [param a] and [param b] stand next to each other: one tile
## apart across the ground in any of the eight directions, and no more than a
## level up or down.
static func is_next_to(a: Vector3i, b: Vector3i) -> bool:
	var across := maxi(absi(a.x - b.x), absi(a.z - b.z))
	return across == 1 and absi(a.y - b.y) <= 1


## The tiles somebody would be next to one on [param center] from, whether or not anyone can stand there.
static func tiles_next_to(center: Vector3i) -> Array[Vector3i]:
	var tiles: Array[Vector3i] = []
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx != 0 or dz != 0:
					tiles.append(center + Vector3i(dx, dy, dz))
	return tiles


## How far apart two tiles are across the ground.
static func distance(a: Vector3i, b: Vector3i) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Imagining -------------------------------------------------------------


## Takes every enemy to be where the unit's side believes it to be, until [method come_to].
func imagine() -> void:
	for contact in contacts:
		contact.foe.pinned = board.tile_position(contact.tile)


## Takes the unit to stand on [param tile] as well.
func stand_at(tile: Vector3i) -> void:
	unit.pinned = board.tile_position(tile)


## Everybody is where they are again.
func come_to() -> void:
	unit.pinned = null
	for contact in contacts:
		contact.foe.pinned = null


# --- Getting about ---------------------------------------------------------


## The actions it takes the unit to walk to [param tile], which is in its [member reach].
func cost_of_going_to(tile: Vector3i) -> int:
	return maxi(unit.moves_for(reach.steps[tile]) - unit.free_moves, 0)


## How many steps it is from where [param contact] is taken to be to [param tile]; [constant ACROSS_THE_MAP] if
## there is no way.
func steps_from(contact: Intel.Contact, tile: Vector3i) -> int:
	if not _steps.has(contact.tile):
		_steps[contact.tile] = board.find_reachable(contact.tile, ACROSS_THE_MAP).steps
	return _steps[contact.tile].get(tile, ACROSS_THE_MAP)


## Whoever is the fewest steps from [param tile] of those the side sees, or of everybody if it sees nobody; or null.
func nearest_to(tile: Vector3i) -> Intel.Contact:
	var nearest: Intel.Contact = null
	var least := INF
	var seen_alone := intel.sees_anyone()
	for contact in contacts:
		if seen_alone and not contact.is_seen:
			continue
		var steps := steps_from(contact, tile)
		if steps < least:
			least = steps
			nearest = contact
	return nearest


## How far off its enemies the unit is at its best, in tiles: as far as it still does nearly as much damage a turn
## as anywhere, with whatever it carries.
func best_range() -> int:
	if _best_range < 0:
		_best_range = 1
		var output := PackedFloat32Array()
		for tiles in range(1, temper.longest_range + 1):
			output.append(_output_at(tiles))
		var most := Array(output).max() as float
		for index in output.size():
			if output[index] >= most * temper.range_tolerance:
				_best_range = index + 1
	return _best_range


## The damage the unit may be expected to do in a turn to somebody in half cover [param tiles] off.
func _output_at(tiles: int) -> float:
	var most := 0.0
	for which in unit.guns.size():
		var gun := unit.guns[which]
		var chance := unit.aim - HitChance.HALF_COVER - floori(float(tiles) / Weapon.DISTANCE_STEP) * gun.aim_drop
		var hits := 0.0
		for index in gun.rounds:
			hits += clampi(chance - HitChance.BURST[index], 0, 100) / 100.0
		most = maxf(most, hits * gun.damage_at(tiles) * attacks_a_turn(unit, gun))
	if tiles == 1:
		for blade in unit.blades:
			var chance := clampi(unit.melee_accuracy + blade.strike_bonus, 0, 100) / 100.0
			most = maxf(most, chance * (blade.damage + unit.strength) * attacks_a_turn(unit, blade))
	return most


## How many attacks with [param weapon] somebody has the actions for in a turn of nothing else.
static func attacks_a_turn(who: Combatant, weapon: Weapon) -> int:
	var first := weapon.shoot if weapon.has_tag(Item.GUN) else weapon.strike
	if who.actions_per_turn < first:
		return 0
	@warning_ignore("integer_division")
	return 1 + (who.actions_per_turn - first) / maxi(first + weapon.additional_attack_actions, 1)


# --- Weighing things -------------------------------------------------------


## How willing it still is to bide its time, from 1 down to 0: less, the longer nobody has been hurt, so that
## two sides waiting for each other round a corner do not wait for good.
func patience() -> float:
	# Its own turns are every other one.
	@warning_ignore("integer_division")
	var quiet := maxi(intel.quiet_for() / 2 - 1, 0)
	return maxf(1.0 - quiet * temper.impatience, 0.0)


## How much it makes of a point of damage it may be done.
func caution() -> float:
	return temper.caution * patience()


## What [param work_out] comes to, worked out once for [param whom] however often it is asked for: for something that is the
## same from every tile.
func recall(whom: Object, work_out: Callable) -> Variant:
	if not _recalled.has(whom):
		_recalled[whom] = work_out.call()
	return _recalled[whom]


# --- What the unit could do ------------------------------------------------


## The shot the unit would have at [param contact] from [param tile] with the gun at [param gun] of its own, as an
## [Attack], or null for none. It takes no notice of the rounds or the actions it has for it.
func shot_from(tile: Vector3i, contact: Intel.Contact, gun: int) -> Attack:
	var key := [tile, contact.foe.id, gun]
	if not _shots.has(key):
		_shots[key] = null
		if distance(tile, contact.tile) <= REACH_OF_MIND:
			stand_at(tile)
			var shot: Variant = sight.find_shot(unit, contact.foe, true, gun)
			if shot != null:
				var attack := Attack.new()
				attack.shot = shot
				attack.estimate = HitChance.for_shot(sight, unit, shot)
				_shots[key] = attack
	return _shots[key]


## What [param times] shots like [param shot] of [param shooter]'s, at the odds in [param estimate], may come to.
static func prospect_of_shot(
	shooter: Combatant, shot: LineOfSight.Shot, estimate: HitChance.Estimate, times := 1
) -> Prospect:
	return Prospect.new(shot.target.health, hits_of_shot(shooter, shot, estimate, times))


## Every round of them, as a [Prospect] takes them.
static func hits_of_shot(
	shooter: Combatant, shot: LineOfSight.Shot, estimate: HitChance.Estimate, times := 1
) -> Array:
	var hits := []
	# What the first round may do and what each after it may, which no skill adds to: [plain, critical] each.
	var first := _rolls_of_round(shooter, shot, false)
	var later := _rolls_of_round(shooter, shot, true) if estimate.odds.size() > 1 else first
	for time in times:
		for number in estimate.odds.size():
			var may_do := first if number == 0 else later
			_add_hit(hits, estimate.odds[number] / 100.0, estimate.critical / 100.0, may_do[0], may_do[1])
	return hits


static func _rolls_of_round(shooter: Combatant, shot: LineOfSight.Shot, is_later: bool) -> Array[PackedInt32Array]:
	return [
		Prospect.rolls(Blow.of_shot(shooter, shot, false, 0, is_later), shot.target),
		Prospect.rolls(Blow.of_shot(shooter, shot, true, 0, is_later), shot.target),
	]


## What [param times] strikes at [param contact] from [param tile], next to them, with the melee weapon at [param blade] of
## the unit's may come to, and the odds of each, as [code][prospect, estimate][/code].
func strike_from(tile: Vector3i, contact: Intel.Contact, blade: int, times := 1) -> Array:
	stand_at(tile)
	var foe := contact.foe
	var estimate := HitChance.for_strike(sight, unit, foe, blade)
	var slams := false
	if unit.blades[blade].push:
		slams = Striking.new(board).pushed_to(unit, foe, board.occupied_tiles()) == null
	var plain := Prospect.rolls(Blow.of_strike(unit, blade, foe, slams), foe)
	var critical := Prospect.rolls(Blow.of_strike(unit, blade, foe, slams, true), foe)
	var chance := estimate.chance / 100.0
	var hits := []
	for time in times:
		_add_hit(hits, chance, estimate.critical / 100.0, plain, critical)
		if unit.blades[blade].graze:
			# Either it hits or it grazes: near enough, taken as another hit.
			hits.append([1.0 - chance, Prospect.rolls(Blow.of_graze(unit, blade, foe), foe)])
	return [Prospect.new(foe.health, hits), estimate]


static func _add_hit(
	hits: Array, chance: float, is_critical: float, plain: PackedInt32Array, critical: PackedInt32Array
) -> void:
	# The two never come together, but are as good as apart at the odds there are of a critical hit.
	hits.append([chance * (1.0 - is_critical), plain])
	if is_critical > 0.0:
		hits.append([chance * is_critical, critical])


## What [param prospect] on [param contact] is worth: the damage, what downing them is worth on top of that and what hitting
## them at all is, as far as they can be counted on to be there.
func worth_of(prospect: Prospect, contact: Intel.Contact) -> float:
	var worth := prospect.damage + prospect.downs * temper.kill_worth + prospect.lands * temper.spite
	return worth * trust(contact)


## How far the unit goes by where [param contact] is taken to be.
func trust(contact: Intel.Contact) -> float:
	return intel.trust_in(contact)


# --- What could be done to it ----------------------------------------------


## The damage its enemies may be expected to do to the unit in their next turn if it ends its own on [param tile],
## [param hunkered] down there or not. Each of them is taken to do its worst, from where it is or from nearby.
func threat_at(tile: Vector3i, hunkered := false) -> float:
	var key := [tile, hunkered]
	if not _threats.has(key):
		var sum := 0.0
		for contact in contacts:
			sum += _threat_from(contact, tile, hunkered) * trust(contact)
		_threats[key] = sum
	return _threats[key]


func _threat_from(contact: Intel.Contact, tile: Vector3i, hunkered: bool) -> float:
	var foe := contact.foe
	var far := distance(tile, contact.tile)
	if far > REACH_OF_MIND:
		return 0.0
	stand_at(tile)
	var was := unit.hunkered
	unit.hunkered = hunkered
	var worst := 0.0
	for which in foe.guns.size():
		var gun := foe.guns[which]
		var times := attacks_a_turn(foe, gun)
		if times == 0:
			continue
		var shot: Variant = sight.find_shot(foe, unit, true, which)
		if shot != null:
			worst = maxf(worst, _hurt_by_shot(foe, shot, HitChance.for_shot(sight, foe, shot)) * times)
		elif far <= LURKING_REACH and far < gun.reach():
			worst = maxf(worst, _hurt_by_gun(foe, which) * gun.rounds * USUAL_CHANCE * LURKING * times)
	for which in foe.blades.size():
		var blade := foe.blades[which]
		# What it has left to strike with once it has walked up to the unit, or more.
		var walk := steps_from(contact, tile) - 1
		var moves := foe.actions_per_turn - blade.strike
		if moves >= 0 and walk <= moves * foe.move_range:
			var chance := clampi(foe.melee_accuracy + blade.strike_bonus - unit.evasion, 0, 100) / 100.0
			worst = maxf(worst, chance * _hurt_by_blade(foe, which) * (1.0 if walk <= 0 else CHARGING))
	unit.hunkered = was
	return worst


## What [param shot], one of [param foe]'s at the unit, takes off it on average, at the odds in [param estimate].
func _hurt_by_shot(foe: Combatant, shot: LineOfSight.Shot, estimate: HitChance.Estimate) -> float:
	var hurts := 0.0
	for number in estimate.odds.size():
		hurts += estimate.odds[number] / 100.0 * _hurt_by_round(foe, shot, number > 0)
	return hurts


## What a round of it that hits does: its first, or one that [param is_later] in a burst.
func _hurt_by_round(foe: Combatant, shot: LineOfSight.Shot, is_later: bool) -> float:
	var key := [
		foe.id, shot.gun, floori(shot.distance / Weapon.DISTANCE_STEP), shot.flanked, shot.levels_above(), is_later]
	if not _hurts.has(key):
		_hurts[key] = Prospect.average(Prospect.rolls(Blow.of_shot(foe, shot, false, 0, is_later), unit))
	return _hurts[key]


## What a round of the gun at [param which] of [param foe]'s does from near by.
func _hurt_by_gun(foe: Combatant, which: int) -> float:
	var key := [foe.id, which]
	if not _hurts.has(key):
		_hurts[key] = Prospect.average(Prospect.rolls(Blow.of_round(foe.guns[which]), unit))
	return _hurts[key]


func _hurt_by_blade(foe: Combatant, which: int) -> float:
	var key := [foe.id, "blade", which]
	if not _hurts.has(key):
		_hurts[key] = Prospect.average(Prospect.rolls(Blow.of_strike(foe, which, unit), unit))
	return _hurts[key]


## What enemies who were last seen on overwatch may be expected to do to the unit as it walks to [param tile]: each one
## shot, at the first place on the way they see.
func fire_on_the_way_to(tile: Vector3i) -> float:
	var sum := 0.0
	var path: Array[Vector3i] = []
	for contact in contacts:
		if not contact.watching or not contact.foe.can_fire():
			continue
		if path.is_empty():
			path = reach.path_to(tile)
		for step in path:
			var does := _fire_at(step, contact)
			if does > 0.0:
				sum += does * trust(contact)
				break
	return sum


## What [param contact]'s overwatch shot may be expected to do to the unit as it comes to [param step]. Many ways lead
## over the same tiles, so each is worked out once.
func _fire_at(step: Vector3i, contact: Intel.Contact) -> float:
	var key := [step, contact.foe.id]
	if not _fire.has(key):
		_fire[key] = 0.0
		if distance(step, contact.tile) <= REACH_OF_MIND:
			stand_at(step)
			var shot: Variant = sight.find_shot(contact.foe, unit, false)
			if shot != null:
				_fire[key] = _hurt_by_shot(contact.foe, shot, HitChance.for_shot(sight, contact.foe, shot, true))
	return _fire[key]
