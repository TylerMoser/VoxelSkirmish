## The odds a shot lands, worked out from the shooter, the target and the
## ground between them:
##
##   Aim + Aiming - Evasion - Cover - Hunkered + Flanking + Height - Distance - Reaction
##
## Every term is whole percentage points, and the total is held between 0 and
## 100. The terms are kept so the HUD can show its working rather than a bare
## number the player has to take on faith.
##
## Everything about the shot is measured from where it is actually taken:
## a unit leaning out of cover shoots from the tile it leans out to. It is
## measured to the tile the target stands on, even for a shot that only sees
## the target where it leans out of its own cover: that cover still counts.
##
## The distance term is the gun's to say: [member Weapon.aim_drop] for every whole
## [constant Weapon.DISTANCE_STEP] tiles.
##
## A machine gun fires several rounds a shot, each with odds of its own
## ([member Estimate.odds]): the sum above for the first, and less for those after it
## ([constant BURST]), none ever under [constant BURST_LEAST].
##
## A melee strike's odds are the same sum with the striker's melee accuracy
## for its aim, what it strikes with, and nothing about the ground counting (see
## [method for_strike]):
##
##   Melee Accuracy + Weapon - Evasion
##
## Skills have terms of their own among these, under their own names: those that go by how many enemies
## somebody sees ([method LineOfSight.enemies_seen]) or how far above the target the shooter is, those that
## make more or less of its cover, and the one that makes an overwatch shot sure to miss
## ([method Estimate.rule_out]). Aiming is an action of its own, with a skill ([method Combatant.aim_bonus]).
##
## Whether a hit is a critical one is no part of the sum: it is rolled on its own once
## the attack has hit, at [member Estimate.critical].
class_name HitChance
extends RefCounted

## Aim the target's cover takes off the shot.
const HALF_COVER := 20
const FULL_COVER := 40
## Aim a target that has hunkered down ([member Combatant.hunkered]) takes off a
## shot on top of its cover's, for as long as its cover counts against the
## shot: flanked, or with its cover shot away, it has nothing to hunker behind.
const HUNKER := 20
## Aim gained for catching a target whose cover faces the wrong way.
const FLANKING := 20
## Aim a reaction shot, such as overwatch fire, gives up for being snapped
## off at a moving target rather than lined up.
const REACTION_PENALTY := 15
## Aim each round of a burst gives up, in the order they are fired, as the gun climbs:
## as many as the most a [member Weapon.rounds] may be. And the least chance any round
## of a burst has, whatever is against it: with so much lead in the air some of it
## tells.
const BURST: Array[int] = [0, 25, 50, 50, 50]
const BURST_LEAST := 10


## One named part of the sum.
class Term:
	var label: String
	var value: int

	func _init(term_label: String, term_value: int) -> void:
		label = term_label
		value = term_value


## A worked-out chance to hit, and how it was arrived at.
class Estimate:
	## The parts that went into it, in the order they apply. Parts worth
	## nothing are left out, so the breakdown only lists what mattered.
	var terms: Array[Term] = []
	## The terms added up, before being held to 0..100.
	var raw := 0
	## The chance the shot lands, as a percentage: of a burst, its first round's.
	var chance := 0
	## The chance of each round it fires, first to last. What a shot is rolled at, and
	## what an order to take one says its player was shown.
	var odds := PackedInt32Array([0])
	## How likely each hit is to be a critical one, as a percentage: the weapon's own
	## chance ([member Weapon.crit_chance]) and what the attacker's skills, and any mark on its
	## target, add.
	var critical := 0
	## What makes it a sure miss, whatever else counts for it, or nothing.
	var ruled_out := ""

	## An estimate for a shot of [param rounds].
	func _init(rounds := 1) -> void:
		odds.resize(rounds)

	## Adds [param value] percentage points under [param label].
	func add(label: String, value: int) -> void:
		raw += value
		var least := BURST_LEAST if odds.size() > 1 else 0
		for index in odds.size():
			# Off the chance the first is shown to have, so a sum of over 100 is no help
			# to the rest.
			odds[index] = maxi(clampi(raw, 0, 100) - BURST[index], least)
		chance = odds[0]
		if value != 0:
			terms.append(Term.new(label, value))

	## Makes it a sure miss, whatever else counts for it, every round of a burst with it:
	## [param label] is what does that, and takes off all there was.
	func rule_out(label: String) -> void:
		if raw > 0:
			terms.append(Term.new(label, -raw))
		ruled_out = label
		raw = 0
		chance = 0
		odds.fill(0)

	## The odds of the rounds after the first, in words; empty for a shot of one.
	func later_odds() -> String:
		return ", ".join(Array(odds).slice(1).map(func(each: int) -> String: return "%d%%" % each))


## The chance [param shooter] lands [param shot], with the gun it is taken with. [param reaction] marks a
## shot taken as a reaction, out of the shooter's own turn. [param sight] is the board's they
## are both on, for who sees whom.
static func for_shot(
	sight: LineOfSight, shooter: Combatant, shot: LineOfSight.Shot, reaction := false
) -> Estimate:
	var gun := shooter.gun(shot.gun)
	var estimate := Estimate.new(gun.rounds)
	var mark := shot.target.mark_from(shooter.side)
	if shooter.marks_by_shooting():
		# It is marked before the shot is fired, which is the first to gain by it.
		mark = mark.max(shooter.mark_of_its())
	estimate.critical = clampi(
		gun.crit_chance + _for_each_seen(sight, shooter, Abilities.OPPORTUNIST) + mark.y, 0, 100)
	estimate.add("Aim", shooter.aim)
	estimate.add("Aiming", shooter.aim_bonus())
	estimate.add("Target Rich", _for_each_seen(sight, shooter, Abilities.TARGET_RICH))
	estimate.add("Marked", mark.x)
	estimate.add("Evasion", -shot.target.evasion_value())
	estimate.add("Elusive", -_elusive(sight, shot.target))
	estimate.add("Cover", -(HALF_COVER if shot.low_profile else cover_penalty(shot.cover)))
	estimate.add("Low Profile", HALF_COVER - FULL_COVER if shot.low_profile else 0)
	var hunkering := hunker_penalty(shot.target, shot.cover)
	estimate.add("Hunkered", -hunkering)
	# Hunkering down is part of the cover it is done behind, and never more is ignored than the two are worth.
	estimate.add("Keen Eye", mini(shooter.ability_amount(Abilities.KEEN_EYE), cover_penalty(shot.cover) + hunkering))
	estimate.add("Flanking", FLANKING if shot.flanked else 0)
	# Height tells both ways: shooting uphill costs as much as shooting down
	# gains.
	estimate.add("Height", (shot.from.y - shot.target_tile.y) * shooter.height_bonus)
	estimate.add("High Ground", _high_ground(shooter, shot, gun))
	# Only whole steps count, so the number holds still while the player
	# shuffles about within a step.
	estimate.add("Distance", -floori(shot.distance / Weapon.DISTANCE_STEP) * gun.aim_drop)
	estimate.add("Reaction", -reaction_penalty(sight, shooter) if reaction else 0)
	if reaction and shot.target.slips_overwatch():
		estimate.rule_out("Lightning Reflexes")
	return estimate


## What an overwatch shot of [param shooter]'s gives up from where it stands: less with somebody near
## it who has the skill for that ([constant Abilities.COVERING_FIRE]).
static func reaction_penalty(sight: LineOfSight, shooter: Combatant) -> int:
	return maxi(REACTION_PENALTY - sight.help_near(shooter, Abilities.COVERING_FIRE), 0)


## What [param shooter]'s skills give [param shot] for the levels it is above its target, over what anybody has
## for them: with a sniper rifle, and no other gun ([constant Abilities.HIGH_GROUND]).
static func _high_ground(shooter: Combatant, shot: LineOfSight.Shot, gun: Weapon) -> int:
	return shot.levels_above() * shooter.ability_amount(Abilities.HIGH_GROUND) if gun.has_tag(Item.SNIPER) else 0


## The evasion [param target]'s skill for that gives it, for every enemy it sees: none while it is
## [member Combatant.all_out], as of its own.
static func _elusive(sight: LineOfSight, target: Combatant) -> int:
	return _for_each_seen(sight, target, Abilities.ELUSIVE) if not target.all_out else 0


## What [param unit]'s skills give it of [param ability], one that counts for each enemy it sees.
static func _for_each_seen(sight: LineOfSight, unit: Combatant, ability: StringName) -> int:
	# Few have any, and looking for whom it sees takes a while.
	var each := unit.ability_amount(ability)
	return each * sight.enemies_seen(unit) if each != 0 else 0


## The chance [param striker] lands a melee strike on [param target], standing
## next to it, with the weapon at [param which] of its [member Combatant.blades]. The
## shot's sum, with [member Combatant.melee_accuracy] for [member Combatant.aim] and the
## weapon's own [member Weapon.strike_bonus]: the target's evasion counts as it does
## against a shot, but for now cover, flanking, height and distance are worth nothing in
## melee, so they are left out as any term worth nothing is, and so is a
## hunkered target's cover ([method hunker_penalty]). A strike made as a reaction gives nothing up
## for it, as a shot does: it is as good as any other.
static func for_strike(sight: LineOfSight, striker: Combatant, target: Combatant, which: int) -> Estimate:
	var blade := striker.blade(which)
	var estimate := Estimate.new()
	var mark := target.mark_from(striker.side)
	estimate.critical = clampi(blade.crit_chance + mark.y, 0, 100)
	estimate.add("Melee Accuracy", striker.melee_accuracy)
	estimate.add(blade.display_name, blade.strike_bonus)
	estimate.add("Marked", mark.x)
	estimate.add("Evasion", -target.evasion_value())
	estimate.add("Elusive", -_elusive(sight, target))
	return estimate


## The aim [param cover] takes off a shot.
static func cover_penalty(cover: LineOfSight.Cover) -> int:
	match cover:
		LineOfSight.Cover.HIGH:
			return FULL_COVER
		LineOfSight.Cover.LOW:
			return HALF_COVER
		_:
			return 0


## The aim [param target] takes off a shot for having hunkered down, when
## [param cover] is what it has against the shot: [constant HUNKER] behind
## cover of either height, nothing in the open. Melee counts no cover, so
## [method for_strike] counts no hunkering either.
static func hunker_penalty(target: Combatant, cover: LineOfSight.Cover) -> int:
	return HUNKER if target.hunkered and cover != LineOfSight.Cover.NONE else 0


## Whether a shot with [param chance] of landing does, rolled on [param rng]: the
## [Battle]'s own, as nothing else ever rolls one.
static func roll(chance: int, rng: RandomNumberGenerator) -> bool:
	return rng.randi_range(1, 100) <= chance
