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
## critical hit does half as much again as the whole of that, doubled first if it is to be. Halves are rounded down.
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
## near it add to a shot of this kind ([constant Abilities.CROSSFIRE]).
static func of_shot(shooter: Combatant, shot: LineOfSight.Shot, is_critical := false, from_others := 0) -> Blow:
	var blow := of_round(shooter.gun(shot.gun), shot.distance)
	blow.added = (
		shooter.firepower(shooter.gun(shot.gun)) + flanking_on(shooter, shot) + plunging_on(shooter, shot) + from_others)
	blow.critical = is_critical
	return blow


## What [param shooter]'s skills add to every round of [param shot] for its target being
## flanked: having cover, and none of it in the way. One in the open is not.
static func flanking_on(shooter: Combatant, shot: LineOfSight.Shot) -> int:
	return shooter.ability_amount(Abilities.FLANKER) if shot.flanked else 0


## What [param shooter]'s skills add to every round of [param shot] for being fired from higher up than its target
## stands: half a point for each of them ([constant Abilities.PLUNGING_FIRE]) a level, the whole of it rounded down.
## With a sniper rifle alone, as [constant Abilities.HIGH_GROUND] is.
static func plunging_on(shooter: Combatant, shot: LineOfSight.Shot) -> int:
	if not shooter.gun(shot.gun).has_tag(Item.SNIPER):
		return 0
	return floori(shot.levels_above() * shooter.ability_amount(Abilities.PLUNGING_FIRE) / 2.0)


## What [param grenade]'s blast does to each of those in it, thrown by [param thrower], or by nobody in particular.
static func of_blast(grenade: Grenade, thrower: Combatant = null) -> Blow:
	var blow := Blow.new(grenade.damage, 0, grenade.spread)
	blow.added = thrower.firepower(grenade) if thrower != null else 0
	return blow


## A strike of [param striker]'s with the melee weapon at [param which] of its
## [member Combatant.blades], whoever it is on: the weapon's damage and the striker's strength, twice over if they have
## thrown everything into it.
static func of_blade(striker: Combatant, which: int) -> Blow:
	var blade := striker.blade(which)
	var blow := Blow.new(blade.damage, blade.armor_piercing, blade.spread)
	blow.added = striker.strength
	blow.doubled = striker.doubling
	return blow


## A strike of [param striker]'s that lands on [param target], with the melee weapon at
## [param which] of its [member Combatant.blades]: the weapon's damage, the striker's
## strength, and what its rules add against this target. [param slammed] says there is
## nowhere for it to push them ([method Striking.pushed_to]).
static func of_strike(
	striker: Combatant, which: int, target: Combatant, slammed := false, is_critical := false
) -> Blow:
	var blade := striker.blade(which)
	var blow := of_blade(striker, which)
	blow.added += puncture_on(blade, target)
	if slammed:
		blow.added += Battle.SLAM_DAMAGE
	blow.blunt = blunt_on(blade, target)
	blow.critical = is_critical
	return blow


## What a strike of [param striker]'s that misses does all the same, with a weapon that
## grazes ([member Weapon.graze]): half of what it would without any of its other rules.
static func of_graze(striker: Combatant, which: int) -> Blow:
	var blow := of_blade(striker, which)
	blow.half = true
	return blow


## What [param blade]'s Puncture is worth against [param target]: all of it if they wear
## armor that it goes right through, however little is left of that, and nothing otherwise.
static func puncture_on(blade: Weapon, target: Combatant) -> int:
	return blade.puncture if target.armor() != null and blade.armor_piercing >= target.armor_value() else 0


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
		whole += floori(whole / 2.0)
	return floori(whole / 2.0) if half else whole


## Half of it, for whoever else an axe cleaves through: of the same hit, but with a roll of
## its own, and a shield of theirs does nothing about what it had for being blunt.
func halved() -> Blow:
	var blow := told(facts())
	blow.added += blow.blunt
	blow.blunt = 0
	blow.half = true
	return blow


## The same hit as it lands on somebody, its damage rolled with [param rng].
func rolled(rng: RandomNumberGenerator) -> Blow:
	return _with(rng.randi_range(-spread, spread))


## The same hit with the lowest roll there is, and with the highest.
func least() -> Blow:
	return _with(-spread)


func most() -> Blow:
	return _with(spread)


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
		"doubled": doubled, "critical": critical, "half": half,
	}


static func told(of: Dictionary) -> Blow:
	var blow := Blow.new(of.damage, of.piercing, of.spread)
	blow.added = of.added
	blow.blunt = of.blunt
	blow.doubled = of.doubled
	blow.critical = of.critical
	blow.half = of.half
	return blow
