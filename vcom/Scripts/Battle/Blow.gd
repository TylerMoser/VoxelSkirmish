## One hit that is about to land: how hard it comes down, and how much of its target's
## armor it goes through. What that takes off them is theirs to say
## ([method Combatant.damage_from]), after their Armor and their Defense.
##
## Every hit there is goes by one of these: a round of a shot, a melee strike, a sword's
## graze, those an axe cleaves through and a grenade's blast. The [Battle] lands them, and
## the panels that tell a player what an attack would do make the same ones by the same
## methods, so they cannot say anything else. It says nothing of whether the attack hits:
## that is [HitChance]'s.
##
## The weapon's own damage is not one number but any from its [member spread] below to as
## much above, each as likely, and it is rolled only as the hit lands ([method rolled]), for
## everyone it lands on apart. So until then nobody knows more of it than its least and its
## most, not the battle either, and a player asked to raise a shield against it is told those.
##
## Everything else a hit has to add comes on to it here, before anything is taken off, and a
## critical hit does half as much again as the whole of that, or as much, doubled first if it is to be. Halves are rounded
## down.
class_name Blow
extends RefCounted

## The weapon's own damage, in the middle of what may be rolled, and how far to either side of
## that the roll may come out ([member Weapon.spread]). However low, what does any damage
## at all does at least 1 before armor and defense.
var damage := 0
var spread := 0
## What was rolled, from [member spread] below 0 to as much above it; 0 until it has been.
var roll := 0
## What it does on top of the weapon's own, whatever its target does about it: the striker's
## strength and the rules of the weapon.
var added := 0
## The points of its target's Armor it goes through ([member Weapon.armor_piercing]).
## Defense is no armor, and stops as much of it as of any other.
var piercing := 0
## What it does on top of that unless a shield is up against it ([member Weapon.blunt]).
var blunt := 0
## Whether it does twice all of that: a strike of somebody's who has thrown everything into it
## ([member Combatant.doubling]).
var doubled := false
## Whether it is a critical hit.
var critical := false
## Whether a critical hit does twice as much rather than half as much again ([constant Abilities.DOUBLE_ENTRY]).
var ruthless := false
## The sides that hold any Grudge Marks against whoever it comes from ([member Combatant.grudges]): the skills of some of
## those it may land on go by that.
var resented: Array = []
## Whether it does only half of all that: a graze, or an axe going on through somebody.
var half := false


func _init(how_much := 0, through := 0, either_way := 0) -> void:
	damage = how_much
	piercing = through
	spread = either_way


## A round of [param gun]'s that lands on somebody [param distance] tiles off.
static func of_round(gun: Weapon, distance := 0.0) -> Blow:
	return Blow.new(gun.damage_at(distance), gun.armor_piercing, gun.spread)


## A round of [param shot], [param shooter]'s, that lands: the gun's own damage that far off,
## what the shooter's skills add, with this gun and against this target, and [param from_others], what those of somebody
## near it add to a shot of this kind ([constant Abilities.CROSSFIRE]). Skills add to the first round of a burst alone
## (the user's, 2027-01-01), or they would count five times over for a machine gun: one that [param is_later] does no more
## than the gun itself.
static func of_shot(
	shooter: Combatant, shot: LineOfSight.Shot, is_critical := false, from_others := 0, is_later := false
) -> Blow:
	var blow := of_round(shooter.gun(shot.gun), shot.distance)
	if not is_later:
		blow.added = Combatant.total_of(added_to_shot(shooter, shot)) + from_others
	blow.critical = is_critical
	return blow._dealt_by(shooter, shot.target)


## Each thing that adds to the damage of [param shot], [param shooter]'s, or of the first round of it for a gun that fires
## several ([method of_shot]), as a [code][name, points][/code] pair.
static func added_to_shot(shooter: Combatant, shot: LineOfSight.Shot) -> Array:
	return Combatant.worth_naming([
		["Firepower", shooter.firepower(shooter.gun(shot.gun))],
		["Flanker", flanking_on(shooter, shot)],
		["Plunging Fire", plunging_on(shooter, shot)],
		["Inspired", shooter.inspired.y],
		["Paid in Lead", paid_in_lead_on(shooter, shot.target)],
	])


## What [param shooter]'s skill for that adds to a shot at somebody its side holds a grudge against.
static func paid_in_lead_on(shooter: Combatant, target: Combatant) -> int:
	return shooter.ability_amount(Abilities.PAID_IN_LEAD) if target.grudge_of(shooter.side) > 0 else 0


## The same hit, as one of [param dealer]'s on [param target], or on nobody in particular: with what grudges, theirs and
## those against them, make of it.
func _dealt_by(dealer: Combatant, target: Combatant = null) -> Blow:
	resented = dealer.grudges.keys()
	ruthless = (
		target != null and target.grudge_of(dealer.side) > 0 and dealer.ability_level(Abilities.DOUBLE_ENTRY) > 0)
	return self


## Whether [param side] holds a grudge against whoever it comes from.
func is_resented_by(side: int) -> bool:
	return resented.has(side)


## What [param shooter]'s skills add to [param shot] for its target being
## flanked: having cover, and none of it in the way. One in the open is not.
static func flanking_on(shooter: Combatant, shot: LineOfSight.Shot) -> int:
	return shooter.ability_amount(Abilities.FLANKER) if shot.flanked else 0


## What [param shooter]'s skills add to [param shot] for being fired from higher up than its target
## stands: half a point for each of them ([constant Abilities.PLUNGING_FIRE]) a level, the whole of it rounded down.
## With a sniper rifle alone, as [constant Abilities.HIGH_GROUND] is.
static func plunging_on(shooter: Combatant, shot: LineOfSight.Shot) -> int:
	if not shooter.gun(shot.gun).has_tag(Item.SNIPER):
		return 0
	return floori(shot.levels_above() * shooter.ability_amount(Abilities.PLUNGING_FIRE) / 2.0)


## What [param grenade]'s blast does to each of those in it, thrown by [param thrower], or by nobody in particular.
static func of_blast(grenade: Grenade, thrower: Combatant = null) -> Blow:
	var blow := Blow.new(grenade.damage, 0, grenade.spread)
	if thrower == null:
		return blow
	blow.added = thrower.firepower(grenade)
	return blow._dealt_by(thrower)


## A strike of [param striker]'s with the melee weapon at [param which] of its
## [member Combatant.blades]: the weapon's damage and the striker's strength, as it is against [param target] if it is on
## anyone in particular ([method strength_of]), twice over if they have thrown everything into it.
static func of_blade(striker: Combatant, which: int, target: Combatant = null) -> Blow:
	var blade := striker.blade(which)
	var blow := Blow.new(blade.damage, blade.armor_piercing, blade.spread)
	blow.added = Combatant.total_of(strength_of(striker, target))
	blow.doubled = striker.doubling
	return blow._dealt_by(striker, target)


## Each thing that makes up the Strength [param striker] strikes [param target] with, or anyone at all with none given, as
## a [code][name, points][/code] pair. Near an enemy with the skill for it, it is all taken off again, wherever it comes
## from ([constant Abilities.SAPPING_PRESENCE]).
static func strength_of(striker: Combatant, target: Combatant = null) -> Array:
	var parts := [
		["Strength", striker.strength],
		["Devotion to Blood", striker.devoted_amount(Abilities.DEVOTION_TO_BLOOD, Abilities.DEVOTION_TO_BLOOD)],
		["Inspired", striker.inspired.y],
		["Fed by Pain", striker.fed],
	]
	var sight := LineOfSight.new(striker.on) if striker.on != null else null
	if target != null:
		var marks := target.grudge_of(striker.side)
		parts.append(
			["Settle the Score", 1 if marks > 0 and striker.ability_level(Abilities.SETTLE_THE_SCORE) > 0 else 0])
		parts.append(["Mounting Anger", mini(marks, striker.ability_amount(Abilities.MOUNTING_ANGER))])
		if sight != null:
			parts.append(["Gang Up", ganging_up(sight, striker, target)])
	var strength := Combatant.total_of(parts)
	if strength > 0 and sight != null and sight.is_sapped(striker):
		parts.append(["Sapping Presence", -strength])
	return Combatant.worth_naming(parts)


## The points of Strength [param striker]'s skill for that gives it in striking [param target], for everyone else on its
## side who is next to them ([constant Abilities.GANG_UP]).
static func ganging_up(sight: LineOfSight, striker: Combatant, target: Combatant) -> int:
	var each := striker.ability_level(Abilities.GANG_UP)
	return each * sight.allies_next_to(striker, sight.tile_of(target)) if each > 0 else 0


## A strike of [param striker]'s that lands on [param target], with the melee weapon at
## [param which] of its [member Combatant.blades]: the weapon's damage, the striker's
## strength, and what its rules add against this target. [param slammed] says there is
## nowhere for it to push them ([method Striking.pushed_to]).
static func of_strike(
	striker: Combatant, which: int, target: Combatant, slammed := false, is_critical := false
) -> Blow:
	var blade := striker.blade(which)
	var blow := of_blade(striker, which, target)
	blow.added += puncture_on(blow, blade, target)
	if slammed:
		blow.added += Battle.SLAM_DAMAGE
	blow.blunt = blunt_on(blade, target)
	blow.critical = is_critical
	return blow


## What a strike of [param striker]'s that misses does all the same, with a weapon that
## grazes ([member Weapon.graze]): half of what it would without any of its other rules.
static func of_graze(striker: Combatant, which: int, target: Combatant = null) -> Blow:
	var blow := of_blade(striker, which, target)
	blow.half = true
	return blow


## What [param blade]'s Puncture is worth against [param target] in [param blow], a strike with it: all of it if they wear
## armor that it goes right through, however little is left of that, and nothing otherwise.
static func puncture_on(blow: Blow, blade: Weapon, target: Combatant) -> int:
	return blade.puncture if target.armor() != null and target.piercing_of(blow) >= target.armor_value() else 0


## What [param blade]'s Blunt is worth against [param target], if they raise no shield:
## all of it if they wear no armor.
static func blunt_on(blade: Weapon, target: Combatant) -> int:
	return blade.blunt if target.armor() == null else 0


## How hard it comes down on somebody, before their armor and defense, with their shield
## [param shield_up] against it or not.
func worth(shield_up := false) -> int:
	var whole := maxi(damage + roll, mini(damage, 1)) + added + (0 if shield_up else blunt)
	if doubled:
		whole *= 2
	if critical:
		whole += whole if ruthless else floori(whole / 2.0)
	return floori(whole / 2.0) if half else whole


## Half of it, for whoever else an axe cleaves through: of the same hit, but with a roll of
## its own, and a shield of theirs does nothing about what it had for being blunt.
func halved() -> Blow:
	var blow := told(facts())
	blow.added += blow.blunt
	blow.blunt = 0
	blow.half = true
	return blow


## What [param striker]'s strike does to [param other], whom an axe goes on through having hit [param target] with this:
## half of it, as [method halved] has it, but with the Strength it has against them, and what grudges make of it.
func cleaving(striker: Combatant, target: Combatant, other: Combatant) -> Blow:
	var blow := halved()
	blow.added += Combatant.total_of(strength_of(striker, other)) - Combatant.total_of(strength_of(striker, target))
	return blow._dealt_by(striker, other)


## The same hit as it lands on somebody, its damage rolled with [param rng].
func rolled(rng: RandomNumberGenerator) -> Blow:
	return _with(rng.randi_range(-spread, spread))


## The same hit with the lowest roll there is, and with the highest.
func least() -> Blow:
	return _with(-spread)


func most() -> Blow:
	return _with(spread)


## The same hit with every roll there is, each of them as likely.
func every_roll() -> Array[Blow]:
	var every: Array[Blow] = []
	for each in range(-spread, spread + 1):
		every.append(_with(each))
	return every


func _with(this_roll: int) -> Blow:
	var blow := told(facts())
	blow.roll = this_roll
	return blow


## The least and the most it may be worth, before anybody's armor and defense.
func span() -> Vector2i:
	return Vector2i(least().worth(), most().worth())


## [param between], the least and the most of something, in words: "3–5", or "4" if they are
## the same.
static func words(between: Vector2i) -> String:
	return "%d" % between.x if between.x == between.y else "%d–%d" % [between.x, between.y]


## All of it as plain values, to send, but for what has been rolled: it is only sent to those
## who have yet to say what they do about it, and are not to know.
func facts() -> Dictionary:
	return {
		"damage": damage, "spread": spread, "added": added, "piercing": piercing, "blunt": blunt,
		"doubled": doubled, "critical": critical, "half": half, "ruthless": ruthless, "resented": resented,
	}


static func told(of: Dictionary) -> Blow:
	var blow := Blow.new(of.damage, of.piercing, of.spread)
	blow.added = of.added
	blow.blunt = of.blunt
	blow.doubled = of.doubled
	blow.critical = of.critical
	blow.half = of.half
	blow.ruthless = of.ruthless
	blow.resented = of.resented
	return blow
